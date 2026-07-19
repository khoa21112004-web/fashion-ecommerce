using DKPL_Sports.Models;
using DKPL_Sports.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.SignalR;
namespace DKPL_Sports.Controllers;

// API Controller
[ApiController]
[Route("api/cskh")]
public class CSKHApiController : ControllerBase
{
    private readonly DbDkplSportContext _ctx;
    private readonly JwtService _jwt;
    private readonly Microsoft.AspNetCore.SignalR.IHubContext<DKPL_Sports.Hubs.ChatHub> _hubContext;

    public CSKHApiController(DbDkplSportContext ctx, JwtService jwt, Microsoft.AspNetCore.SignalR.IHubContext<DKPL_Sports.Hubs.ChatHub> hubContext)
    {
        _ctx = ctx;
        _jwt = jwt;
        _hubContext = hubContext;
    }

    // GET /api/cskh/staff-token — cấp JWT với role admin cho admin page dùng SignalR
    [HttpGet("staff-token")]
    public IActionResult GetStaffToken()
    {
        var token = _jwt.GenerateAccessToken("staff", "admin");
        return Ok(new { token });
    }

    // GET api/cskh/conversations — danh sách khách + tin nhắn cuối, sắp xếp theo mới nhất
    [HttpGet("conversations")]
    public async Task<IActionResult> GetConversations()
    {
        var messages = await _ctx.ChatMessages
            .AsNoTracking()
            .ToListAsync();

        // Lấy tất cả userId của khách (không phải staff)
        var userIds = messages
            .Select(m => m.SenderId == "staff" ? m.ReceiverId : m.SenderId)
            .Where(id => id != "staff" && id != null)
            .Distinct()
            .ToList();

        var users = await _ctx.Users
            .AsNoTracking()
            .Where(u => userIds.Contains(u.Id))
            .ToDictionaryAsync(u => u.Id);

        var result = userIds.Select(userId =>
        {
            var conv = messages
                .Where(m => m.SenderId == userId || m.ReceiverId == userId)
                .OrderByDescending(m => m.CreatedAt)
                .ToList();

            var last = conv.FirstOrDefault();
            users.TryGetValue(userId!, out var user);

            return new
            {
                userId,
                fullName = user?.FullName ?? "Khách vãng lai",
                phone = user?.Phone,
                email = user?.Email,
                tinNhanCuoi = last?.Content,
                thoiGianCuoi = last?.CreatedAt,
                soChuaDoc = conv.Count(m => !m.IsRead && m.SenderId == userId && m.ReceiverId == "staff"),
                dangOnline = userId != null && DKPL_Sports.Hubs.ChatHub.OnlineUsers.ContainsKey(userId)
            };
        })
        .OrderByDescending(c => c.thoiGianCuoi)
        .ToList();

        return Ok(result);
    }

    // GET api/cskh/messages/{userId} — lịch sử chat
    [HttpGet("messages/{userId}")]
    public async Task<IActionResult> GetMessages(string userId)
    {
        var msgs = await _ctx.ChatMessages
            .AsNoTracking()
            .Where(m => m.SenderId == userId || m.ReceiverId == userId)
            .OrderBy(m => m.CreatedAt)
            .Select(m => new
            {
                m.Id,
                m.SenderId,
                m.ReceiverId,
                m.Content,
                m.MessageType,
                m.CreatedAt,
                isFromStaff = m.SenderId == "staff"
            })
            .ToListAsync();

        var user = await _ctx.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId);

        return Ok(new
        {
            userId,
            fullName = user?.FullName ?? "Khách vãng lai",
            phone = user?.Phone,
            email = user?.Email,
            messages = msgs
        });
    }

    // POST api/cskh/send — staff gửi tin (fallback khi không dùng SignalR)
    [HttpPost("send")]
    public async Task<IActionResult> Send([FromBody] SendMsgRequest req)
    {
        var msg = new ChatMessage
        {
            Id = Guid.NewGuid().ToString("N"),
            SenderId = "staff",
            ReceiverId = req.UserId,
            Content = req.Content,
            MessageType = "text",
            ConversationId = req.UserId,
            CreatedAt = DateTime.Now
        };
        _ctx.ChatMessages.Add(msg);
        await _ctx.SaveChangesAsync();

        // Phát qua SignalR để các bên nhận được ngay
        await _hubContext.Clients.Group($"user_{req.UserId}").SendAsync("ReceiveMessage", new
        {
            id = msg.Id,
            senderId = "staff",
            receiverId = req.UserId,
            content = msg.Content,
            messageType = msg.MessageType,
            conversationId = req.UserId,
            isFromStaff = true,
            createdAt = msg.CreatedAt
        });
        await _hubContext.Clients.Group("StaffGroup").SendAsync("ReceiveMessage", new
        {
            id = msg.Id,
            senderId = "staff",
            receiverId = req.UserId,
            content = msg.Content,
            messageType = msg.MessageType,
            conversationId = req.UserId,
            isFromStaff = true,
            createdAt = msg.CreatedAt
        });

        return Ok(new { msg.Id, msg.CreatedAt });
    }

    public class SendMsgRequest
    {
        public string UserId { get; set; } = "";
        public string Content { get; set; } = "";
    }
}

// MVC Controller phục vụ View
[Route("Admin/CSKH")]
public class CSKHController : Controller
{
    [HttpGet("")]
    [HttpGet("Index")]
    public IActionResult Index() => View("~/Views/Admin/CSKH/Index.cshtml");
}
