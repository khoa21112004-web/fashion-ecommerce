using System.Security.Claims;
using DKPL_Sports.Models;
using DKPL_Sports.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.SignalR;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/notifications")]
[Authorize]
public class NotificationsController : ControllerBase
{
    private readonly DbDkplSportContext _context;
    private readonly Microsoft.AspNetCore.SignalR.IHubContext<DKPL_Sports.Hubs.ChatHub> _hubContext;

    public NotificationsController(DbDkplSportContext context, Microsoft.AspNetCore.SignalR.IHubContext<DKPL_Sports.Hubs.ChatHub> hubContext)
    {
        _context = context;
        _hubContext = hubContext;
    }

    // GET /api/notifications?page=1&pageSize=20
    [HttpGet]
    public async Task<IActionResult> GetNotifications([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        pageSize = Math.Clamp(pageSize, 1, 50);
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);

        var total = await _context.Notifications.CountAsync(n => n.UserId == userId);
        var items = await _context.Notifications
            .Where(n => n.UserId == userId)
            .OrderByDescending(n => n.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(n => new
            {
                n.Id,
                n.Type,
                n.Title,
                n.Body,
                n.Data,
                n.IsRead,
                n.CreatedAt
            })
            .ToListAsync();

        var unreadCount = await _context.Notifications.CountAsync(n => n.UserId == userId && !n.IsRead);

        return Ok(ApiResult<object>.Ok(new
        {
            items,
            total,
            page,
            pageSize,
            unreadCount
        }));
    }

    // PUT /api/notifications/{id}/read
    [HttpPut("{id}/read")]
    public async Task<IActionResult> MarkRead(string id)
    {
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        var notification = await _context.Notifications
            .FirstOrDefaultAsync(n => n.Id == id && n.UserId == userId);

        if (notification == null)
            return NotFound(ApiResult<string>.Fail("Không tìm thấy thông báo"));

        notification.IsRead = true;
        await _context.SaveChangesAsync();

        return Ok(ApiResult<string>.Ok("ok"));
    }

    // PUT /api/notifications/read-all
    [HttpPut("read-all")]
    public async Task<IActionResult> MarkAllRead()
    {
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        await _context.Notifications
            .Where(n => n.UserId == userId && !n.IsRead)
            .ExecuteUpdateAsync(s => s.SetProperty(n => n.IsRead, true));

        return Ok(ApiResult<string>.Ok("ok"));
    }

    // POST /api/notifications  (admin push notification)
    [HttpPost]
    [Authorize(Roles = "admin")]
    public async Task<IActionResult> Push([FromBody] PushRequest req)
    {
        if (string.IsNullOrEmpty(req.UserId) && string.IsNullOrEmpty(req.AllUsers))
            return BadRequest(ApiResult<string>.Fail("Cần chỉ định userId hoặc allUsers=true"));

        var userIds = new List<string>();
        if (req.AllUsers == "true")
            userIds = await _context.Users.Where(u => u.IsActive == true).Select(u => u.Id).ToListAsync();
        else if (!string.IsNullOrEmpty(req.UserId))
            userIds.Add(req.UserId);

        var notifications = userIds.Select(uid => new Notification
        {
            Id = Guid.NewGuid().ToString("N"),
            UserId = uid,
            Type = req.Type ?? "general",
            Title = req.Title,
            Body = req.Body,
            Data = req.Data,
            IsRead = false,
            CreatedAt = DateTime.Now,
        }).ToList();

        _context.Notifications.AddRange(notifications);
        await _context.SaveChangesAsync();

        // Gửi qua SignalR
        foreach (var n in notifications)
        {
            await _hubContext.Clients.Group($"user_{n.UserId}").SendAsync("ReceiveNotification", new
            {
                n.Id,
                n.Type,
                n.Title,
                n.Body,
                n.Data,
                n.CreatedAt
            });
        }

        return Ok(ApiResult<object>.Ok(new { sent = notifications.Count }));
    }

    public class PushRequest
    {
        public string? UserId { get; set; }
        public string? AllUsers { get; set; }
        public string? Type { get; set; }
        public string? Title { get; set; }
        public string? Body { get; set; }
        public string? Data { get; set; }
    }
}