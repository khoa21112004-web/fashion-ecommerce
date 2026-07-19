using DKPL_Sports.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/orders")]
[Authorize]
public class OrdersController : ControllerBase
{
    private readonly DbDkplSportContext _context;

    public OrdersController(DbDkplSportContext context)
    {
        _context = context;
    }

    [HttpGet("user/{userId}")]
    public async Task<IActionResult> GetByUser(string userId)
    {
        try
        {
            // 1. Lấy danh sách đơn hàng kèm theo tất cả các bảng liên quan đến sản phẩm và ảnh
            var orders = await _context.Orders
                .AsNoTracking()
                .Include(o => o.OrderItems)
                    .ThenInclude(oi => oi.Variant)
                        .ThenInclude(v => v.Product)
                            .ThenInclude(p => p.ProductImages) // Chọc vào bảng chứa ảnh
                .Where(o => o.UserId == userId)
                .OrderByDescending(o => o.CreatedAt)
                .ToListAsync();

            // 2. Lấy danh sách địa chỉ của user để map nhanh vào kết quả
            var addresses = await _context.Addresses
                .AsNoTracking()
                .Where(a => a.UserId == userId)
                .ToDictionaryAsync(a => a.Id, a => a.Detail ?? "");

            var reviewedSet = (await _context.Reviews
                    .AsNoTracking()
                    .Where(r => r.UserId == userId && r.OrderId != null && r.ProductId != null)
                    .Select(r => new { r.OrderId, r.ProductId })
                    .ToListAsync())
                .Select(r => $"{r.OrderId}|{r.ProductId}")
                .ToHashSet();

            // 3. Map dữ liệu sang cấu trúc JSON mà Flutter mong đợi
            var result = orders.Select(o => new
            {
                o.Id,
                o.UserId,
                o.AddressId,
                o.Total,
                o.Status,
                o.PaymentMethod,
                o.ExpectedDelivery,
                o.CreatedAt,

                // Trả về chuỗi địa chỉ thay vì chỉ ID để Flutter hiển thị ngay
                Address = (o.AddressId != null && addresses.TryGetValue(o.AddressId, out var detail))
                        ? detail
                        : "Địa chỉ không xác định",

                // ẢNH ĐẠI DIỆN ĐƠN HÀNG: Lấy ảnh đầu tiên của sản phẩm đầu tiên trong đơn
                Image = o.OrderItems
                         .FirstOrDefault()?.Variant?.Product?.ProductImages
                         .OrderBy(img => img.Id)
                         .FirstOrDefault()?.ImageUrl,

                // CHI TIẾT TỪNG MÓN TRONG ĐƠN
                Items = o.OrderItems.Select(oi => new
                {
                    oi.Id,
                    oi.VariantId,
                    ProductId = oi.Variant?.ProductId,
                    oi.Quantity,
                    oi.Price,
                    ProductName = oi.Variant?.Product?.Name,
                    Size = oi.Variant?.Size,
                    IsReviewed = oi.Variant?.ProductId != null &&
                                 reviewedSet.Contains($"{o.Id}|{oi.Variant.ProductId}"),
                    // Lấy ảnh riêng cho từng item để hiển thị trong OrderStatusScreen
                    Image = oi.Variant?.Product?.ProductImages
                              .OrderBy(img => img.Id)
                              .FirstOrDefault()?.ImageUrl
                }).ToList()
            });

            return Ok(result);
        }
        catch (Exception ex)
        {
            return BadRequest(new { message = "Lỗi khi lấy dữ liệu đơn hàng", detail = ex.Message });
        }
    }

    [HttpGet("user/{userId}/status-counts")]
    public async Task<IActionResult> GetStatusCounts(string userId)
    {
        var orders = await _context.Orders
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .Select(x => x.Status ?? string.Empty)
            .ToListAsync();

        var response = new
        {
            pending = orders.Count(s => s == "pending"),
            shipping = orders.Count(s => s == "shipping"),
            delivered = orders.Count(s => s == "delivered"),
            review = orders.Count(s => s == "review"),
        };

        return Ok(response);
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateOrderRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.UserId) ||
            request.Items.Count == 0)
        {
            return BadRequest("Thiếu userId hoặc items");
        }

        if (!string.IsNullOrWhiteSpace(request.Id))
        {
            var existingByRequestId = await _context.Orders.FindAsync(request.Id);
            if (existingByRequestId != null)
                return Ok(new { success = true, orderId = existingByRequestId.Id });
        }

        var user = await _context.Users.FirstOrDefaultAsync(u => u.Id == request.UserId);
        if (user == null)
            return BadRequest("Không tìm thấy tài khoản");

        if (user.IsActive == false)
            return StatusCode(403, new { success = false, message = "Tài khoản đã bị khóa" });

        var now = DateTime.Now;
        var recentOrderCount = await _context.Orders
            .CountAsync(o =>
                o.UserId == request.UserId &&
                o.CreatedAt != null &&
                o.CreatedAt >= now.AddMinutes(-5));

        if (recentOrderCount >= 5)
        {
            user.IsActive = false;
            await _context.SaveChangesAsync();
            return StatusCode(403, new
            {
                success = false,
                message = "Tài khoản đã bị khóa do đặt hơn 5 đơn trong vòng 5 phút"
            });
        }

        var itemsSubtotal = request.Items.Sum(i => i.Price * i.Quantity);
        var voucherEligibilityTotal = itemsSubtotal > 0 ? itemsSubtotal : request.Total;

        // =========================
        // CHECK VOUCHER
        // =========================
        Voucher? voucher = null;

        if (!string.IsNullOrWhiteSpace(request.VoucherCode))
        {
            voucher = await _context.Vouchers
                .FirstOrDefaultAsync(v =>
                    v.Code == request.VoucherCode &&
                    v.IsActive == true);

            if (voucher == null)
            {
                return BadRequest("Voucher không tồn tại");
            }

            // Check giới hạn dùng
            if (voucher.UsageLimit != null &&
                (voucher.UsedCount ?? 0) >= voucher.UsageLimit)
            {
                return BadRequest("Voucher đã hết lượt sử dụng");
            }

            // Check đơn tối thiểu
            if (voucherEligibilityTotal < (voucher.MinOrder ?? 0))
            {
                return BadRequest("Đơn chưa đạt giá trị tối thiểu");
            }
        }

        // =========================
        // TẠO ORDER
        // =========================
        var order = new Order
        {
            Id = string.IsNullOrWhiteSpace(request.Id)
                ? Guid.NewGuid().ToString("N")
                : request.Id,

            UserId = request.UserId,
            AddressId = request.AddressId,
            Total = request.Total,

            Status = string.IsNullOrWhiteSpace(request.Status)
                ? "pending"
                : request.Status,

            PaymentMethod = request.PaymentMethod,
            ExpectedDelivery = request.ExpectedDelivery,
            CreatedAt = request.CreatedAt ?? now,
        };

        await using var tx = await _context.Database.BeginTransactionAsync();

        try
        {
            _context.Orders.Add(order);
            await _context.SaveChangesAsync();

            // =========================
            // THÊM ORDER ITEMS
            // =========================
            foreach (var item in request.Items)
            {
                var entity = new OrderItem
                {
                    Id = string.IsNullOrWhiteSpace(item.Id)
                        ? $"{order.Id}_{item.VariantId}"
                        : item.Id,

                    OrderId = order.Id,
                    VariantId = item.VariantId,
                    Quantity = item.Quantity,
                    Price = item.Price,
                };

                _context.OrderItems.Add(entity);
            }

            // =========================
            // TĂNG USED COUNT VOUCHER
            // =========================
            if (voucher != null)
            {
                voucher.UsedCount = (voucher.UsedCount ?? 0) + 1;

                _context.Vouchers.Update(voucher);
                _context.OrderVouchers.Add(new OrderVoucher
                {
                    OrderId = order.Id,
                    VoucherId = voucher.Id
                });
            }

            await _context.SaveChangesAsync();

            await tx.CommitAsync();

            return Ok(new
            {
                success = true,
                orderId = order.Id
            });
        }
        catch (Exception ex)
        {
            await tx.RollbackAsync();

            return BadRequest(new
            {
                success = false,
                message = ex.Message
            });
        }
    }

    [HttpPatch("{id}/cancel")]
    public async Task<IActionResult> Cancel(string id, [FromBody] CancelOrderRequest request)
    {
        var order = await _context.Orders.FirstOrDefaultAsync(o => o.Id == id);
        if (order == null)
            return NotFound(new { success = false, message = "Không tìm thấy đơn hàng" });

        if (order.UserId != request.UserId)
            return Forbid();

        if (!string.Equals(order.Status, "pending", StringComparison.OrdinalIgnoreCase))
            return BadRequest(new { success = false, message = "Chỉ có thể hủy đơn khi còn ở trạng thái chờ xác nhận" });

        await using var tx = await _context.Database.BeginTransactionAsync();
        try
        {
            order.Status = "cancelled";

            var orderVoucher = await _context.OrderVouchers
                .FirstOrDefaultAsync(ov => ov.OrderId == order.Id);
            if (orderVoucher != null)
            {
                var voucher = await _context.Vouchers.FirstOrDefaultAsync(v => v.Id == orderVoucher.VoucherId);
                if (voucher != null && (voucher.UsedCount ?? 0) > 0)
                {
                    voucher.UsedCount = (voucher.UsedCount ?? 0) - 1;
                }
                _context.OrderVouchers.Remove(orderVoucher);
            }

            await _context.SaveChangesAsync();
            await tx.CommitAsync();

            return Ok(new { success = true, status = order.Status });
        }
        catch (Exception ex)
        {
            await tx.RollbackAsync();
            return BadRequest(new { success = false, message = ex.Message });
        }
    }

    // =========================
    // REQUEST MODEL
    // =========================

    public class CreateOrderRequest
    {
        public string? Id { get; set; }

        public string UserId { get; set; } = string.Empty;

        public string? AddressId { get; set; }

        public double Total { get; set; }

        public string? Status { get; set; }

        public string? PaymentMethod { get; set; }

        public DateTime? ExpectedDelivery { get; set; }

        public DateTime? CreatedAt { get; set; }

        // THÊM VOUCHER CODE
        public string? VoucherCode { get; set; }

        public List<CreateOrderItemRequest> Items { get; set; } = new();
    }

    public class CreateOrderItemRequest
    {
        public string? Id { get; set; }

        public string VariantId { get; set; } = string.Empty;

        public int Quantity { get; set; }

        public double Price { get; set; }
    }

    public class CancelOrderRequest
    {
        public string UserId { get; set; } = string.Empty;
    }
}
