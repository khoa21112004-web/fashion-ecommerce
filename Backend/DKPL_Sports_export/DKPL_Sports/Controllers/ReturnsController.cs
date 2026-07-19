using System.Security.Claims;
using System.Text.Json;
using DKPL_Sports.Hubs;
using DKPL_Sports.Models;
using DKPL_Sports.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/returns")]
[Authorize]
public class ReturnsController : ControllerBase
{
    private readonly DbDkplSportContext _context;
    private readonly IHubContext<NotificationHub> _notifHub;

    public ReturnsController(DbDkplSportContext context, IHubContext<NotificationHub> notifHub)
    {
        _context = context;
        _notifHub = notifHub;
    }

    // GET /api/returns/me
    [HttpGet("me")]
    public async Task<IActionResult> MyReturns()
    {
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        var returns = await _context.Returns
            .Where(r => r.Order != null && r.Order.UserId == userId)
            .Include(r => r.Order)
                .ThenInclude(o => o!.OrderItems)
                    .ThenInclude(i => i.Variant)
                        .ThenInclude(v => v!.Product)
            .OrderByDescending(r => r.CreatedAt)
            .Select(r => new
            {
                r.Id,
                r.OrderId,
                r.ReturnType,
                r.Reason,
                r.Images,
                r.Status,
                r.AdminNote,
                r.CreatedAt,
                r.UpdatedAt,
                orderTotal = r.Order != null ? r.Order.Total : null,
                orderStatus = r.Order != null ? r.Order.Status : null,
                items = r.Order != null ? r.Order.OrderItems.Select(i => new {
                    tenSanPham = i.Variant != null && i.Variant.Product != null ? i.Variant.Product.Name : null,
                    i.Quantity,
                    i.Price,
                    size = i.Variant != null ? i.Variant.Size : null,
                }) : null,
            })
            .ToListAsync();

        return Ok(ApiResult<object>.Ok(returns));
    }

    // POST /api/returns
    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateReturnRequest req)
    {
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);

        var order = await _context.Orders.FindAsync(req.OrderId);
        if (order == null || order.UserId != userId)
            return NotFound(ApiResult<string>.Fail("Không tìm thấy đơn hàng"));

        if (order.Status != "delivered")
            return BadRequest(ApiResult<string>.Fail("Chỉ có thể yêu cầu trả/đổi hàng cho đơn đã giao"));

        var existing = await _context.Returns.AnyAsync(r => r.OrderId == req.OrderId);
        if (existing)
            return Conflict(ApiResult<string>.Fail("Đơn hàng này đã có yêu cầu đổi/trả hàng"));

        var returnType = string.IsNullOrWhiteSpace(req.ReturnType) ? "return" : req.ReturnType.Trim().ToLower();
        if (returnType != "return" && returnType != "exchange")
            returnType = "return";

        var ret = new Return
        {
            Id = Guid.NewGuid().ToString("N"),
            OrderId = req.OrderId,
            ReturnType = returnType,
            Reason = req.Reason?.Trim(),
            Images = req.Images != null && req.Images.Count > 0
                ? JsonSerializer.Serialize(req.Images)
                : null,
            Status = "pending",
            CreatedAt = DateTime.Now,
        };

        _context.Returns.Add(ret);
        await _context.SaveChangesAsync();

        return Ok(ApiResult<object>.Ok(new
        {
            ret.Id,
            ret.OrderId,
            ret.ReturnType,
            ret.Status,
            ret.CreatedAt
        }));
    }

    // POST /api/returns/upload - upload ảnh minh chứng
    [HttpPost("upload")]
    public async Task<IActionResult> UploadImage(IFormFile file)
    {
        if (file == null || file.Length == 0)
            return BadRequest(ApiResult<string>.Fail("Không có file"));

        var ext = Path.GetExtension(file.FileName).ToLowerInvariant();
        var allowedExt = new[] { ".jpg", ".jpeg", ".png", ".gif", ".webp" };
        var allowedTypes = new[] { "image/jpeg", "image/jpg", "image/png", "image/gif", "image/webp" };
        if (!allowedExt.Contains(ext) && !allowedTypes.Contains((file.ContentType ?? "").ToLowerInvariant()))
            return BadRequest(ApiResult<string>.Fail("Chỉ chấp nhận file ảnh (jpg, png, gif, webp)"));

        if (file.Length > 5 * 1024 * 1024)
            return BadRequest(ApiResult<string>.Fail("File không được vượt quá 5MB"));

        var fileName = $"{Guid.NewGuid():N}{ext}";
        var savePath = Path.Combine("Data", "returns", fileName);
        Directory.CreateDirectory(Path.Combine("Data", "returns"));

        await using var stream = System.IO.File.Create(savePath);
        await file.CopyToAsync(stream);

        return Ok(ApiResult<object>.Ok(new { url = $"/Data/returns/{fileName}" }));
    }

    // PUT /api/returns/{id}/status  (admin panel only)
    [HttpPut("{id}/status")]
    [AllowAnonymous]
    public async Task<IActionResult> UpdateStatus(string id, [FromBody] UpdateStatusRequest req)
    {
        var ret = await _context.Returns
            .Include(r => r.Order)
            .FirstOrDefaultAsync(r => r.Id == id);

        if (ret == null)
            return NotFound(ApiResult<string>.Fail("Không tìm thấy yêu cầu đổi/trả hàng"));

        var oldStatus = ret.Status;
        ret.Status = req.Status;
        ret.UpdatedAt = DateTime.Now;
        if (!string.IsNullOrWhiteSpace(req.AdminNote))
            ret.AdminNote = req.AdminNote.Trim();

        // Nếu approved: cập nhật trạng thái đơn hàng thành "returning"
        if (req.Status == "approved" && ret.Order != null)
        {
            ret.Order.Status = "returning";
        }

        // Nếu completed (hoàn tiền/đổi hàng xong): cập nhật đơn về "returned"
        if (req.Status == "completed" && ret.Order != null)
        {
            ret.Order.Status = "returned";
        }

        // Gửi notification cho khách
        if (ret.Order?.UserId != null)
        {
            var (title, body) = GetReturnNotification(req.Status, id, ret.ReturnType);
            _context.Notifications.Add(new Notification
            {
                Id = Guid.NewGuid().ToString("N"),
                UserId = ret.Order.UserId,
                Type = "return_status",
                Title = title,
                Body = body,
                Data = $"{{\"returnId\":\"{id}\"}}",
                IsRead = false,
                CreatedAt = DateTime.Now,
            });

            await _notifHub.Clients
                .Group($"user_{ret.Order.UserId}")
                .SendAsync("ReceiveNotification", new { title, body, type = "return_status" });
        }

        await _context.SaveChangesAsync();

        return Ok(ApiResult<object>.Ok(new { ret.Id, ret.Status, ret.AdminNote, ret.UpdatedAt }));
    }

    // GET /api/admin/returns - lấy danh sách yêu cầu đổi/trả (admin panel)
    [HttpGet("/api/admin/returns")]
    [AllowAnonymous]
    public async Task<IActionResult> AdminGetAll([FromQuery] string? status = null)
    {
        var query = _context.Returns
            .AsNoTracking()
            .Include(r => r.Order)
                .ThenInclude(o => o!.User)
            .Include(r => r.Order)
                .ThenInclude(o => o!.OrderItems)
                    .ThenInclude(i => i.Variant)
                        .ThenInclude(v => v!.Product)
            .AsQueryable();

        if (!string.IsNullOrEmpty(status))
            query = query.Where(r => r.Status == status);

        var returns = await query
            .OrderByDescending(r => r.CreatedAt)
            .Select(r => new
            {
                r.Id,
                r.OrderId,
                r.ReturnType,
                r.Reason,
                r.Images,
                r.Status,
                r.AdminNote,
                r.CreatedAt,
                r.UpdatedAt,
                tenKhachHang = r.Order != null && r.Order.User != null ? r.Order.User.FullName : "Khách vãng lai",
                phone = r.Order != null && r.Order.User != null ? r.Order.User.Phone : null,
                orderTotal = r.Order != null ? r.Order.Total : null,
                items = r.Order != null ? r.Order.OrderItems.Select(i => new {
                    tenSanPham = i.Variant != null && i.Variant.Product != null ? i.Variant.Product.Name : null,
                    i.Quantity,
                    i.Price,
                    size = i.Variant != null ? i.Variant.Size : null,
                }) : null,
            })
            .ToListAsync();

        return Ok(returns);
    }

    private static (string title, string body) GetReturnNotification(string status, string returnId, string? returnType)
    {
        var shortId = returnId.Length >= 8 ? returnId[..8].ToUpper() : returnId.ToUpper();
        var typeLabel = returnType == "exchange" ? "đổi hàng" : "trả hàng";
        return status switch
        {
            "approved" => ($"Yêu cầu {typeLabel} được duyệt", $"Yêu cầu #{shortId} đã được chấp nhận. Chúng tôi sẽ liên hệ hướng dẫn tiếp theo."),
            "rejected" => ($"Yêu cầu {typeLabel} bị từ chối", $"Yêu cầu #{shortId} không được duyệt. Vui lòng liên hệ CSKH để biết thêm chi tiết."),
            "completed" => ($"Hoàn tất {typeLabel}", $"Yêu cầu #{shortId} đã hoàn tất. Cảm ơn bạn đã tin tưởng DKPL Sports!"),
            _ => ($"Cập nhật yêu cầu {typeLabel}", $"Yêu cầu #{shortId} vừa được cập nhật trạng thái."),
        };
    }

    public class CreateReturnRequest
    {
        public string OrderId { get; set; } = string.Empty;
        public string? ReturnType { get; set; }
        public string? Reason { get; set; }
        public List<string>? Images { get; set; }
    }

    public class UpdateStatusRequest
    {
        public string Status { get; set; } = string.Empty;
        public string? AdminNote { get; set; }
    }
}
