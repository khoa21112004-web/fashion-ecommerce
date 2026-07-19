using DKPL_Sports.Hubs;
using DKPL_Sports.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

// API quản lý đơn hàng admin
[ApiController]
[Route("api/admin/orders")]
public class DonHangAdminApiController : ControllerBase
{
    private readonly DbDkplSportContext _ctx;
    private readonly IHubContext<NotificationHub> _notifHub;

    public DonHangAdminApiController(
        DbDkplSportContext ctx,
        IHubContext<NotificationHub> notifHub)
    {
        _ctx = ctx;
        _notifHub = notifHub;
    }

    // GET api/admin/orders
    [HttpGet]
    public async Task<IActionResult> GetAll([FromQuery] string? status = null)
    {
        var query = _ctx.Orders
            .AsNoTracking()
            .Include(o => o.User)
            .Include(o => o.Address)
            .Include(o => o.OrderItems)
                .ThenInclude(i => i.Variant)
                    .ThenInclude(v => v!.Product)
            .AsQueryable();

        if (!string.IsNullOrEmpty(status))
            query = query.Where(o => o.Status == status);

        var orders = await query.OrderByDescending(o => o.CreatedAt).ToListAsync();
        var orderIds = orders.Select(o => o.Id).ToList();
        var voucherByOrder = await _ctx.OrderVouchers
            .AsNoTracking()
            .Include(ov => ov.Voucher)
            .Where(ov => ov.OrderId != null && orderIds.Contains(ov.OrderId))
            .ToDictionaryAsync(ov => ov.OrderId!, ov => ov.Voucher);

        var result = orders.Select(o => new
        {
            o.Id,
            o.UserId,
            tenKhachHang = o.User?.FullName ?? "Khách vãng lai",
            phone = o.User?.Phone,
            o.Total,
            o.Status,
            o.PaymentMethod,
            o.ExpectedDelivery,
            o.CreatedAt,
            diaChiGiao = o.Address?.Detail,
            soSanPham = o.OrderItems.Count,
            voucher = voucherByOrder.TryGetValue(o.Id, out var voucher) && voucher != null
                ? new
                {
                    voucher.Id,
                    voucher.Code,
                    voucher.Discount,
                    voucher.MinOrder,
                    voucher.MaxDiscount
                }
                : null,
            items = o.OrderItems.Select(i => new
            {
                i.Id,
                i.VariantId,
                tenSanPham = i.Variant?.Product?.Name,
                size = i.Variant?.Size,
                color = i.Variant?.Color,
                i.Quantity,
                i.Price
            })
        });

        return Ok(result);
    }

    // GET api/admin/orders/{id}
    [HttpGet("{id}")]
    public async Task<IActionResult> GetById(string id)
    {
        var o = await _ctx.Orders
            .AsNoTracking()
            .Include(o => o.User)
            .Include(o => o.Address)
            .Include(o => o.OrderItems)
                .ThenInclude(i => i.Variant)
                    .ThenInclude(v => v!.Product)
            .FirstOrDefaultAsync(o => o.Id == id);

        if (o == null) return NotFound();

        var orderVoucher = await _ctx.OrderVouchers
            .AsNoTracking()
            .Include(ov => ov.Voucher)
            .FirstOrDefaultAsync(ov => ov.OrderId == id);

        return Ok(new
        {
            o.Id,
            o.UserId,
            tenKhachHang = o.User?.FullName,
            phone = o.User?.Phone,
            email = o.User?.Email,
            o.Total,
            o.Status,
            o.PaymentMethod,
            o.ExpectedDelivery,
            o.CreatedAt,
            diaChiGiao = o.Address?.Detail,
            voucher = orderVoucher?.Voucher == null
                ? null
                : new
                {
                    orderVoucher.Voucher.Id,
                    orderVoucher.Voucher.Code,
                    orderVoucher.Voucher.Discount,
                    orderVoucher.Voucher.MinOrder,
                    orderVoucher.Voucher.MaxDiscount
                },
            items = o.OrderItems.Select(i => new
            {
                i.Id,
                tenSanPham = i.Variant?.Product?.Name,
                size = i.Variant?.Size,
                color = i.Variant?.Color,
                i.Quantity,
                i.Price,
                thanhTien = (i.Quantity ?? 0) * (i.Price ?? 0)
            })
        });
    }

    // PATCH api/admin/orders/{id}/status
    [HttpPatch("{id}/status")]
    public async Task<IActionResult> UpdateStatus(string id, [FromBody] UpdateStatusRequest req)
    {
        var order = await _ctx.Orders
            .Include(o => o.OrderItems)
                .ThenInclude(i => i.Variant)
                    .ThenInclude(v => v!.Product)
            .FirstOrDefaultAsync(o => o.Id == id);
        if (order == null) return NotFound();

        {
            var currentStatus = NormalizeStatus(order.Status);
            var targetStatus = NormalizeStatus(req.Status);

            if (!IsKnownStatus(targetStatus))
            {
                return BadRequest(new { success = false, message = "Trạng thái không hợp lệ" });
            }

            if (currentStatus == targetStatus)
            {
                return Ok(new { success = true, status = order.Status });
            }

            if (!CanTransition(currentStatus, targetStatus))
            {
                return BadRequest(new
                {
                    success = false,
                    message = $"Không thể chuyển trạng thái từ {currentStatus} sang {targetStatus}. Trình tự hợp lệ: pending -> confirmed -> shipping -> delivered."
                });
            }

            await using var tx = await _ctx.Database.BeginTransactionAsync();

            try
            {
                var stockWasReserved = currentStatus == "confirmed" || currentStatus == "shipping";

                if (targetStatus == "confirmed" && currentStatus == "pending")
                {
                    var stockError = await ReserveStockForOrder(order);
                    if (stockError != null)
                    {
                        await tx.RollbackAsync();
                        return BadRequest(new { success = false, message = stockError });
                    }
                    stockWasReserved = true;
                }

                if (targetStatus == "cancelled" && stockWasReserved)
                {
                    await RestoreStockForOrder(order);
                }

                order.Status = targetStatus;

                if (targetStatus == "delivered" && currentStatus != "delivered" && order.UserId != null)
                {
                    var user = await _ctx.Users.FindAsync(order.UserId);
                    if (user != null)
                    {
                        user.RewardPoints = (user.RewardPoints ?? 0) + 10;
                        var pts = user.RewardPoints.Value;
                        user.MembershipTier = pts >= 1000 ? "VIP"
                                            : pts >= 500 ? "Vàng"
                                            : pts >= 100 ? "Bạc"
                                            : "Đồng";
                    }
                }

                Notification? notification = null;
                if (order.UserId != null)
                {
                    var (title, body) = GetNotificationContent(targetStatus, id, req.LyDoHuy, req.MessageKhach);
                    notification = new Notification
                    {
                        Id = Guid.NewGuid().ToString("N"),
                        UserId = order.UserId,
                        Type = "order_status",
                        Title = title,
                        Body = body,
                        Data = $"{{\"orderId\":\"{id}\",\"status\":\"{targetStatus}\"}}",
                        IsRead = false,
                        CreatedAt = DateTime.Now,
                    };

                    _ctx.Notifications.Add(notification);
                }

                await _ctx.SaveChangesAsync();
                await tx.CommitAsync();

                if (notification != null && order.UserId != null)
                {
                    await _notifHub.Clients
                        .Group($"user_{order.UserId}")
                        .SendAsync("ReceiveNotification", new
                        {
                            notification.Id,
                            notification.Type,
                            notification.Title,
                            notification.Body,
                            notification.Data,
                            notification.CreatedAt
                        });
                }

                return Ok(new { success = true, status = order.Status });
            }
            catch (Exception ex)
            {
                await tx.RollbackAsync();
                return StatusCode(500, new
                {
                    success = false,
                    message = "Lỗi khi cập nhật DB",
                    errorDetail = ex.InnerException?.Message ?? ex.Message
                });
            }
        }
    }

    private async Task<string?> ReserveStockForOrder(Order order)
    {
        var orderItems = order.OrderItems
            .Where(i => !string.IsNullOrWhiteSpace(i.VariantId) && (i.Quantity ?? 0) > 0)
            .GroupBy(i => i.VariantId!)
            .Select(g => new
            {
                VariantId = g.Key,
                Quantity = g.Sum(i => i.Quantity ?? 0),
                ProductName = g.First().Variant?.Product?.Name ?? g.Key
            })
            .ToList();

        var variantIds = orderItems.Select(i => i.VariantId).ToList();
        var inventories = await _ctx.Inventories
            .Where(inv => inv.VariantId != null && variantIds.Contains(inv.VariantId))
            .ToListAsync();

        foreach (var item in orderItems)
        {
            var inv = inventories.FirstOrDefault(i => i.VariantId == item.VariantId);
            var available = inv?.Quantity ?? 0;
            if (available < item.Quantity)
            {
                return $"Không đủ tồn kho cho {item.ProductName}. Còn {available}, khách đặt {item.Quantity}.";
            }
        }

        foreach (var item in orderItems)
        {
            var inv = inventories.First(i => i.VariantId == item.VariantId);
            inv.Quantity = (inv.Quantity ?? 0) - item.Quantity;
        }

        return null;
    }

    private async Task RestoreStockForOrder(Order order)
    {
        var orderItems = order.OrderItems
            .Where(i => !string.IsNullOrWhiteSpace(i.VariantId) && (i.Quantity ?? 0) > 0)
            .GroupBy(i => i.VariantId!)
            .Select(g => new { VariantId = g.Key, Quantity = g.Sum(i => i.Quantity ?? 0) })
            .ToList();

        var variantIds = orderItems.Select(i => i.VariantId).ToList();
        var inventories = await _ctx.Inventories
            .Where(inv => inv.VariantId != null && variantIds.Contains(inv.VariantId))
            .ToListAsync();

        foreach (var item in orderItems)
        {
            var inv = inventories.FirstOrDefault(i => i.VariantId == item.VariantId);
            if (inv == null)
            {
                _ctx.Inventories.Add(new Inventory
                {
                    Id = Guid.NewGuid().ToString("N"),
                    VariantId = item.VariantId,
                    Quantity = item.Quantity
                });
            }
            else
            {
                inv.Quantity = (inv.Quantity ?? 0) + item.Quantity;
            }
        }
    }

    private static string NormalizeStatus(string? status)
    {
        var value = (status ?? "pending").Trim().ToLowerInvariant();
        return string.IsNullOrWhiteSpace(value) ? "pending" : value;
    }

    private static bool IsKnownStatus(string status)
    {
        return status is "pending" or "confirmed" or "shipping" or "delivered" or "cancelled";
    }

    private static bool CanTransition(string oldStatus, string nextStatus)
    {
        if (nextStatus == "cancelled")
        {
            return oldStatus is "pending" or "confirmed" or "shipping";
        }

        return oldStatus switch
        {
            "pending" => nextStatus == "confirmed",
            "confirmed" => nextStatus == "shipping",
            "shipping" => nextStatus == "delivered",
            _ => false,
        };
    }

    private static (string title, string body) GetNotificationContent(
        string status,
        string orderId,
        string? cancelReason = null,
        string? customerMessage = null)
    {
        var shortId = orderId[..8].ToUpper();
        var cancelDetail = string.Join(" - ", new[] { cancelReason, customerMessage }
            .Where(x => !string.IsNullOrWhiteSpace(x)));
        return status switch
        {
            "confirmed" => ("Đơn hàng đã xác nhận", $"Đơn #{shortId} đã được xác nhận và đang chuẩn bị hàng."),
            "shipping" => ("Đơn hàng đang giao", $"Đơn #{shortId} đang trên đường giao đến bạn."),
            "delivered" => ("Giao hàng thành công", $"Đơn #{shortId} đã giao thành công. Bạn được +10 điểm thưởng!"),
            "cancelled" => ("Đơn hàng đã bị hủy", string.IsNullOrWhiteSpace(cancelDetail)
                ? $"Đơn #{shortId} đã bị hủy. Liên hệ CSKH nếu cần hỗ trợ."
                : $"Đơn #{shortId} đã bị hủy: {cancelDetail}"),
            _ => ("📦 Cập nhật đơn hàng", $"Đơn #{shortId} vừa được cập nhật trạng thái: {status}."),
        };
    }

    public class UpdateStatusRequest
    {
        public string Status { get; set; } = "";
        public string? LyDoHuy { get; set; }
        public string? MessageKhach { get; set; }
    }
}

// MVC Controller phục vụ View
[Route("Admin/DonHang")]
public class DonHangAdminController : Controller
{
    [HttpGet("")]
    [HttpGet("Index")]
    public IActionResult Index() => View("~/Views/Admin/DonHang/Index.cshtml");
}
