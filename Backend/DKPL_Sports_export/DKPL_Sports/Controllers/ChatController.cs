using System.Security.Claims;
using DKPL_Sports.Hubs;
using DKPL_Sports.Models;
using DKPL_Sports.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/chat")]
[Authorize]
public class ChatController : ControllerBase
{
    private readonly DbDkplSportContext _context;
    private readonly IHubContext<ChatHub> _hub;

    public ChatController(DbDkplSportContext context, IHubContext<ChatHub> hub)
    {
        _context = context;
        _hub = hub;
    }

    // GET /api/chat/history/{conversationId}?before=<messageId>&take=30
    [HttpGet("history/{conversationId}")]
    public async Task<IActionResult> GetHistory(string conversationId, [FromQuery] string? before = null, [FromQuery] int take = 30)
    {
        take = Math.Clamp(take, 1, 100);
        var query = _context.ChatMessages
            .Where(m => m.ConversationId == conversationId)
            .OrderByDescending(m => m.CreatedAt);

        if (!string.IsNullOrEmpty(before))
        {
            var pivot = await _context.ChatMessages.FindAsync(before);
            if (pivot != null)
                query = (IOrderedQueryable<ChatMessage>)query.Where(m => m.CreatedAt < pivot.CreatedAt);
        }

        var messages = await query.Take(take)
            .Select(m => new
            {
                m.Id,
                m.SenderId,
                m.ReceiverId,
                m.Content,
                m.ConversationId,
                m.MessageType,
                m.IsRead,
                m.ReadAt,
                m.CreatedAt,
                isFromStaff = m.SenderId == "staff" || m.ReceiverId != "staff" && m.SenderId != m.ConversationId
            })
            .ToListAsync();

        return Ok(ApiResult<object>.Ok(messages.AsEnumerable().Reverse().ToList()));
    }

    // GET /api/chat/conversations  (dĂ nh cho staff)
    [HttpGet("conversations")]
    [Authorize(Roles = "admin,cskh,staff")]
    public async Task<IActionResult> GetConversations()
    {
        var conversations = await _context.ChatMessages
            .GroupBy(m => m.ConversationId)
            .Select(g => new
            {
                conversationId = g.Key,
                lastMessage = g.OrderByDescending(m => m.CreatedAt).Select(m => m.Content).FirstOrDefault(),
                lastTime = g.Max(m => m.CreatedAt),
                unreadCount = g.Count(m => !m.IsRead && m.ReceiverId == "staff")
            })
            .OrderByDescending(c => c.lastTime)
            .ToListAsync();

        return Ok(ApiResult<object>.Ok(conversations));
    }

    // POST /api/chat/messages
    [HttpPost("messages")]
    public async Task<IActionResult> SendMessage([FromBody] SendChatMessageRequest request)
    {
        var senderId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrWhiteSpace(senderId))
            return Unauthorized(ApiResult<string>.Fail("Token khong hop le"));

        var messageType = string.IsNullOrWhiteSpace(request.MessageType)
            ? "text"
            : request.MessageType.Trim().ToLowerInvariant();
        if (messageType != "text" && messageType != "image")
            return BadRequest(ApiResult<string>.Fail("Loai tin nhan khong hop le"));

        if (string.IsNullOrWhiteSpace(request.Message))
            return BadRequest(ApiResult<string>.Fail("Tin nhan khong duoc de trong"));

        var isStaff =
            User.IsInRole("admin") ||
            User.IsInRole("cskh") ||
            User.IsInRole("staff");

        var receiverId = isStaff
            ? request.ReceiverId?.Trim()
            : "staff";

        if (string.IsNullOrWhiteSpace(receiverId))
            return BadRequest(ApiResult<string>.Fail("Thieu nguoi nhan"));

        var conversationId = string.IsNullOrWhiteSpace(request.ConversationId)
            ? (isStaff ? receiverId : senderId)
            : request.ConversationId.Trim();

        var msg = new ChatMessage
        {
            Id = Guid.NewGuid().ToString("N"),
            SenderId = senderId,
            ReceiverId = receiverId,
            Content = request.Message.Trim(),
            ConversationId = conversationId,
            MessageType = messageType,
            IsRead = false,
            CreatedAt = DateTime.Now
        };

        _context.ChatMessages.Add(msg);
        await _context.SaveChangesAsync();

        var payload = BuildPayload(msg, isFromStaff: isStaff);
        if (isStaff)
        {
            await _hub.Clients.Group($"user_{receiverId}").SendAsync("ReceiveMessage", payload);
            await _hub.Clients.Group("StaffGroup").SendAsync("ReceiveMessage", payload);
        }
        else
        {
            await _hub.Clients.Group("StaffGroup").SendAsync("ReceiveMessage", payload);
            await _hub.Clients.Group($"user_{senderId}").SendAsync("ReceiveMessage", payload);
        }

        return Ok(ApiResult<object>.Ok(payload));
    }

    // GET /api/chat/unread-count
    [HttpGet("unread-count")]
    [Authorize]
    public async Task<IActionResult> GetUnreadCount()
    {
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrWhiteSpace(userId)) return Unauthorized();

        var count = await _context.ChatMessages
            .CountAsync(m => m.ReceiverId == userId && !m.IsRead);

        return Ok(new { count });
    }

    // DELETE /api/chat/conversation/{conversationId}
    [HttpDelete("conversation/{conversationId}")]
    [Authorize]
    public async Task<IActionResult> DeleteConversation(string conversationId)
    {
        var userId = conversationId.Trim();
        // XĂ³a táº¥t cáº£ tin nháº¯n liĂªn quan Ä‘áº¿n userId nĂ y (cáº£ khi Ä‘Ă³ng vai trĂ² conversationId, sender hoáº·c receiver)
        var messages = await _context.ChatMessages
            .Where(m => m.ConversationId == userId || m.SenderId == userId || m.ReceiverId == userId)
            .ToListAsync();

        if (messages.Any())
        {
            _context.ChatMessages.RemoveRange(messages);
            await _context.SaveChangesAsync();
        }

        await _hub.Clients.Group($"user_{userId}").SendAsync("ConversationEnded", userId);
        await _hub.Clients.Group("StaffGroup").SendAsync("ConversationEnded", userId);

        return Ok(ApiResult<bool>.Ok(true));
    }

    // POST /api/chat/read/{conversationId}
    [HttpPost("read/{conversationId}")]
    [Authorize]
    public async Task<IActionResult> MarkAsRead(string conversationId)
    {
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (string.IsNullOrWhiteSpace(userId)) return Unauthorized();

        var unread = await _context.ChatMessages
            .Where(m => m.ConversationId == conversationId && m.ReceiverId == userId && !m.IsRead)
            .ToListAsync();

        if (unread.Any())
        {
            foreach (var m in unread)
            {
                m.IsRead = true;
                m.ReadAt = DateTime.Now;
            }
            await _context.SaveChangesAsync();

            // Náº¿u staff Ä‘á»c, bĂ¡o cho user biáº¿t. NgÆ°á»£c láº¡i bĂ¡o cho staff.
            var isStaff = User.IsInRole("admin") || User.IsInRole("cskh") || User.IsInRole("staff");
            if (isStaff)
                await _hub.Clients.Group($"user_{conversationId}").SendAsync("MessagesRead", conversationId);
            else
                await _hub.Clients.Group("StaffGroup").SendAsync("MessagesRead", conversationId);
        }

        return Ok(ApiResult<bool>.Ok(true));
    }

    // POST /api/chat/upload  â€” upload áº£nh Ä‘Ă­nh kĂ¨m
    [HttpPost("upload")]
    public async Task<IActionResult> Upload(IFormFile file)
    {
        if (file == null || file.Length == 0)
            return BadRequest(ApiResult<string>.Fail("Khong co file"));

        var ext = Path.GetExtension(file.FileName).ToLowerInvariant();
        var allowedExt = new[] { ".jpg", ".jpeg", ".png", ".gif", ".webp" };
        var allowedTypes = new[] { "image/jpeg", "image/jpg", "image/png", "image/gif", "image/webp" };
        var byExt = allowedExt.Contains(ext);
        var byMime = allowedTypes.Contains((file.ContentType ?? string.Empty).ToLowerInvariant());
        if (!byExt && !byMime)
            return BadRequest(ApiResult<string>.Fail("Chi chap nhan file anh (jpg, png, gif, webp)"));

        if (file.Length > 5 * 1024 * 1024)
            return BadRequest(ApiResult<string>.Fail("File khong duoc vuot qua 5MB"));

        var fileName = $"{Guid.NewGuid():N}{ext}";
        var savePath = Path.Combine("Data", "chat", fileName);
        Directory.CreateDirectory(Path.Combine("Data", "chat"));

        using var stream = System.IO.File.Create(savePath);
        await file.CopyToAsync(stream);

        return Ok(ApiResult<object>.Ok(new { url = $"/Data/chat/{fileName}" }));
    }

    private static object BuildPayload(ChatMessage msg, bool isFromStaff) => new
    {
        id = msg.Id,
        senderId = msg.SenderId,
        receiverId = msg.ReceiverId,
        content = msg.Content,
        conversationId = msg.ConversationId,
        messageType = msg.MessageType,
        isFromStaff,
        isRead = msg.IsRead,
        createdAt = msg.CreatedAt,
    };

    public class SendChatMessageRequest
    {
        public string Message { get; set; } = string.Empty;
        public string? MessageType { get; set; }
        public string? ConversationId { get; set; }
        public string? ReceiverId { get; set; }
    }
}
