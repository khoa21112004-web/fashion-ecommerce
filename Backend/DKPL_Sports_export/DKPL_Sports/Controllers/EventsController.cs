using System.Security.Claims;
using DKPL_Sports.Models;
using DKPL_Sports.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/events")]
public class EventsController : ControllerBase
{
    private readonly DbDkplSportContext _context;
    private readonly IHubContext<DKPL_Sports.Hubs.ChatHub> _hubContext;

    public EventsController(DbDkplSportContext context, IHubContext<DKPL_Sports.Hubs.ChatHub> hubContext)
    {
        _context = context;
        _hubContext = hubContext;
    }

    // ─── GET /api/events ────────────────────────────────────────────────────────
    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        try
        {
            var events = await _context.Events
                .AsNoTracking()
                .OrderByDescending(e => e.StartDate)
                .Select(e => new
                {
                    e.Id,
                    e.Name,
                    e.StartDate,
                    e.EndDate,
                    e.DiscountPercent
                })
                .ToListAsync();

            var eventIds = events.Select(e => e.Id).ToList();

            var eventProducts = await _context.EventProducts
                .AsNoTracking()
                .Where(ep => ep.EventId != null && eventIds.Contains(ep.EventId))
                .Join(
                    _context.Products.AsNoTracking(),
                    ep => ep.ProductId,
                    p => p.Id,
                    (ep, p) => new
                    {
                        EventId = ep.EventId!,
                        ProductId = ep.ProductId,
                        Product = new
                        {
                            p.Id,
                            p.Name
                        }
                    })
                .ToListAsync();

            var data = events.Select(e => new
            {
                e.Id,
                e.Name,
                e.StartDate,
                e.EndDate,
                EventProducts = eventProducts
                    .Where(x => x.EventId == e.Id)
                    .Select(x => new
                    {
                        x.ProductId,
                        x.Product
                    })
                    .ToList()
            }).ToList();

            return Ok(ApiResult<object>.Ok(data));
        }
        catch (Exception ex)
        {
            return StatusCode(500, ApiResult<string>.Fail("Lỗi tải danh sách sự kiện", ex.Message));
        }
    }

    // ─── GET /api/events/{id} ────────────────────────────────────────────────────
    [HttpGet("{id}")]
    public async Task<IActionResult> GetById(string id)
    {
        var ev = await _context.Events
            .Include(e => e.EventProducts)
                .ThenInclude(ep => ep.Product)
            .FirstOrDefaultAsync(e => e.Id == id);

        if (ev == null) return NotFound(ApiResult<string>.Fail("Không tìm thấy sự kiện"));
        return Ok(ApiResult<object>.Ok(ev));
    }

    // ─── POST /api/events ────────────────────────────────────────────────────────
    // Body: { name, startDate, endDate, productIds?, notifyUsers? }
    [HttpPost]
    [Authorize(Roles = "admin,staff")]
    public async Task<IActionResult> Create([FromBody] CreateEventRequest req)
    {
        if (string.IsNullOrWhiteSpace(req.Name))
            return BadRequest(ApiResult<string>.Fail("Tên sự kiện không được để trống"));

        if (req.EndDate.HasValue && req.StartDate.HasValue && req.EndDate <= req.StartDate)
            return BadRequest(ApiResult<string>.Fail("Ngày kết thúc phải sau ngày bắt đầu"));

        if (req.DiscountPercent.HasValue &&
            (req.DiscountPercent.Value <= 0 || req.DiscountPercent.Value > 100))
            return BadRequest(ApiResult<string>.Fail("Mức giảm phải từ 1 đến 100%"));

        // 1. Tạo Event
        var ev = new Event
        {
            Id = Guid.NewGuid().ToString("N"),
            Name = req.Name.Trim(),
            StartDate = req.StartDate,
            EndDate = req.EndDate,
            DiscountPercent = req.DiscountPercent
        };

        _context.Events.Add(ev);

        // 2. Gán sản phẩm nếu có
        if (req.ProductIds is { Count: > 0 })
        {
            var validIds = await _context.Products
                .Where(p => req.ProductIds.Contains(p.Id))
                .Select(p => p.Id)
                .ToListAsync();

            foreach (var pid in validIds)
            {
                _context.EventProducts.Add(new EventProduct
                {
                    EventId = ev.Id,
                    ProductId = pid
                });
            }
        }

        await _context.SaveChangesAsync();

        // 3. Gửi thông báo cho tất cả user nếu được yêu cầu
        if (req.NotifyUsers == true)
        {
            var title = req.NotifTitle ?? $"{ev.Name}";
            var body = req.NotifBody ?? $"Sự kiện \"{ev.Name}\" đã bắt đầu! Đừng bỏ lỡ ưu đãi hấp dẫn.";

            await PushNotificationToAllAsync(ev.Id, title, body);
        }

        return Ok(ApiResult<object>.Ok(new { ev.Id, ev.Name, ev.StartDate, ev.EndDate }));
    }

    // ─── POST /api/events/{id}/products ──────────────────────────────────────────
    [HttpPost("{id}/products")]
    [Authorize(Roles = "admin,staff")]
    public async Task<IActionResult> AddProduct(string id, [FromBody] AddProductRequest req)
    {
        var ev = await _context.Events.FindAsync(id);
        if (ev == null) return NotFound(ApiResult<string>.Fail("Không tìm thấy sự kiện"));

        var product = await _context.Products.FindAsync(req.ProductId);
        if (product == null) return NotFound(ApiResult<string>.Fail("Không tìm thấy sản phẩm"));

        var exists = await _context.EventProducts
            .AnyAsync(ep => ep.EventId == id && ep.ProductId == req.ProductId);

        if (!exists)
        {
            _context.EventProducts.Add(new EventProduct { EventId = id, ProductId = req.ProductId });
            await _context.SaveChangesAsync();
        }

        return Ok(ApiResult<string>.Ok("ok"));
    }

    // ─── DELETE /api/events/{id}/products/{productId} ────────────────────────────
    [HttpDelete("{id}/products/{productId}")]
    [Authorize(Roles = "admin,staff")]
    public async Task<IActionResult> RemoveProduct(string id, string productId)
    {
        var ep = await _context.EventProducts
            .FirstOrDefaultAsync(x => x.EventId == id && x.ProductId == productId);

        if (ep == null) return NotFound(ApiResult<string>.Fail("Liên kết không tồn tại"));

        _context.EventProducts.Remove(ep);
        await _context.SaveChangesAsync();
        return Ok(ApiResult<string>.Ok("ok"));
    }

    // ─── PUT /api/events/{id} ────────────────────────────────────────────────────
    [HttpPut("{id}")]
    [Authorize(Roles = "admin,staff")]
    public async Task<IActionResult> Update(string id, [FromBody] UpdateEventRequest req)
    {
        var ev = await _context.Events.FindAsync(id);
        if (ev == null) return NotFound(ApiResult<string>.Fail("Không tìm thấy sự kiện"));

        if (!string.IsNullOrWhiteSpace(req.Name)) ev.Name = req.Name.Trim();
        if (req.StartDate.HasValue) ev.StartDate = req.StartDate;
        if (req.EndDate.HasValue) ev.EndDate = req.EndDate;

        if (ev.EndDate.HasValue && ev.StartDate.HasValue && ev.EndDate <= ev.StartDate)
            return BadRequest(ApiResult<string>.Fail("Ngày kết thúc phải sau ngày bắt đầu"));

        await _context.SaveChangesAsync();
        return Ok(ApiResult<object>.Ok(new { ev.Id, ev.Name, ev.StartDate, ev.EndDate }));
    }

    // ─── DELETE /api/events/{id} ─────────────────────────────────────────────────
    [HttpDelete("{id}")]
    [Authorize(Roles = "admin,staff")]
    public async Task<IActionResult> Delete(string id)
    {
        try
        {
            var exists = await _context.Events.AnyAsync(e => e.Id == id);
            if (!exists) return NotFound(ApiResult<string>.Fail("Không tìm thấy sự kiện"));

            await using var tx = await _context.Database.BeginTransactionAsync();

            // Xóa liên kết sản phẩm trước để tránh lỗi FK
            await _context.Database.ExecuteSqlInterpolatedAsync(
                $"DELETE FROM event_products WHERE eventId = {id}");

            // Xóa sự kiện
            await _context.Database.ExecuteSqlInterpolatedAsync(
                $"DELETE FROM events WHERE id = {id}");

            await tx.CommitAsync();

            return Ok(ApiResult<string>.Ok("ok"));
        }
        catch (Exception ex)
        {
            return StatusCode(500, ApiResult<string>.Fail(
                "Xóa sự kiện thất bại",
                ex.InnerException?.Message ?? ex.Message
            ));
        }
    }

    // ─── POST /api/events/{id}/notify ────────────────────────────────────────────
    [HttpPost("{id}/notify")]
    [Authorize(Roles = "admin")]
    public async Task<IActionResult> Notify(string id, [FromBody] NotifyRequest req)
    {
        var ev = await _context.Events.FindAsync(id);
        if (ev == null) return NotFound(ApiResult<string>.Fail("Không tìm thấy sự kiện"));

        var title = req.Title ?? $"🎉 {ev.Name}";
        var body = req.Body ?? $"Sự kiện \"{ev.Name}\" đang diễn ra! Khám phá ngay.";

        var sent = await PushNotificationToAllAsync(ev.Id, title, body);
        return Ok(ApiResult<object>.Ok(new { sent }));
    }

    // ─── PRIVATE HELPER ──────────────────────────────────────────────────────────
    private async Task<int> PushNotificationToAllAsync(string eventId, string title, string body)
    {
        var userIds = await _context.Users
            .Where(u => u.IsActive == true)
            .Select(u => u.Id)
            .ToListAsync();

        var now = DateTime.Now;
        var notifications = userIds.Select(uid => new Notification
        {
            Id = Guid.NewGuid().ToString("N"),
            UserId = uid,
            Type = "event",
            Title = title,
            Body = body,
            Data = System.Text.Json.JsonSerializer.Serialize(new { eventId, type = "discount_event" }),
            IsRead = false,
            CreatedAt = now
        }).ToList();

        _context.Notifications.AddRange(notifications);
        await _context.SaveChangesAsync();

        // Gửi real-time qua SignalR
        foreach (var n in notifications)
        {
            await _hubContext.Clients
                .Group($"user_{n.UserId}")
                .SendAsync("ReceiveNotification", new
                {
                    n.Id,
                    n.Type,
                    n.Title,
                    n.Body,
                    n.Data,
                    n.CreatedAt
                });
        }

        return notifications.Count;
    }

    // ─── REQUEST DTOs ─────────────────────────────────────────────────────────────
    public class CreateEventRequest
    {
        public string? Name { get; set; }
        public DateTime? StartDate { get; set; }
        public DateTime? EndDate { get; set; }
        public int? DiscountPercent { get; set; }
        public List<string>? ProductIds { get; set; }
        public bool? NotifyUsers { get; set; }
        public string? NotifTitle { get; set; }
        public string? NotifBody { get; set; }
    }

    public class UpdateEventRequest
    {
        public string? Name { get; set; }
        public DateTime? StartDate { get; set; }
        public DateTime? EndDate { get; set; }
    }

    public class AddProductRequest
    {
        public string ProductId { get; set; } = null!;
    }

    public class NotifyRequest
    {
        public string? Title { get; set; }
        public string? Body { get; set; }
    }
}

// ─── MVC View Controller ──────────────────────────────────────────────────────
[Route("Admin/Events")]
public class EventsViewController : Controller
{
    [HttpGet("")]
    [HttpGet("Index")]
    public IActionResult Index() => View("~/Views/Admin/Events/Index.cshtml");
}
