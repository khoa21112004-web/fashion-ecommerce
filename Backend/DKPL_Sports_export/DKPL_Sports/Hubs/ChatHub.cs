using System.Security.Claims;
using DKPL_Sports.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Hubs;

[Authorize]
public class ChatHub : Hub
{
    private readonly DbDkplSportContext _context;

    // userId -> connectionId
    public static readonly Dictionary<string, string> OnlineUsers = new();
    private static readonly object _lock = new();

    public ChatHub(DbDkplSportContext context)
    {
        _context = context;
    }

    private string CurrentUserId =>
        Context.User?.FindFirstValue(ClaimTypes.NameIdentifier) ?? string.Empty;

    private bool IsStaff =>
        Context.User?.IsInRole("admin") == true ||
        Context.User?.IsInRole("cskh") == true ||
        Context.User?.IsInRole("staff") == true;

    public override async Task OnConnectedAsync()
    {
        var userId = CurrentUserId;
        if (string.IsNullOrEmpty(userId)) return;

        lock (_lock) { OnlineUsers[userId] = Context.ConnectionId; }

        if (IsStaff)
        {
            await Groups.AddToGroupAsync(Context.ConnectionId, "StaffGroup");
            await SendOnlineCountToStaff();
        }
        else
        {
            await Groups.AddToGroupAsync(Context.ConnectionId, $"user_{userId}");
            await Clients.Group("StaffGroup").SendAsync("UserOnline", userId);
            await SendOnlineCountToStaff();
        }

        await base.OnConnectedAsync();
    }

    // Khách gửi tin nhắn đến staff
    public async Task SendMessageToStaff(string message, string? conversationId = null)
    {
        var senderId = CurrentUserId;
        if (string.IsNullOrEmpty(senderId)) return;

        var convId = conversationId ?? senderId;
        var msg = new ChatMessage
        {
            Id = Guid.NewGuid().ToString("N"),
            SenderId = senderId,
            ReceiverId = "staff",
            Content = message,
            ConversationId = convId,
            CreatedAt = DateTime.Now
        };
        _context.ChatMessages.Add(msg);
        await _context.SaveChangesAsync();

        var payload = BuildPayload(msg, isFromStaff: false);
        await Clients.Group("StaffGroup").SendAsync("ReceiveMessage", payload);
        await Clients.Group($"user_{senderId}").SendAsync("ReceiveMessage", payload);
    }

    // Staff gửi tin cho khách
    public async Task SendMessageToClient(string receiverId, string message, string? conversationId = null)
    {
        try
        {
            if (!IsStaff) return;

            var staffId = CurrentUserId;
            var msg = new ChatMessage
            {
                Id = Guid.NewGuid().ToString("N"),
                SenderId = staffId,
                ReceiverId = receiverId,
                Content = message,
                ConversationId = conversationId ?? receiverId,
                CreatedAt = DateTime.Now
            };
            _context.ChatMessages.Add(msg);
            await _context.SaveChangesAsync();

            var payload = BuildPayload(msg, isFromStaff: true);
            await Clients.Group($"user_{receiverId}").SendAsync("ReceiveMessage", payload);
            await Clients.Group("StaffGroup").SendAsync("ReceiveMessage", payload);
        }
        catch (Exception ex)
        {
            throw new HubException("Lỗi lưu DB: " + (ex.InnerException?.Message ?? ex.Message));
        }
    }

    // Đánh dấu tin đã đọc
    public async Task MarkAsRead(string conversationId)
    {
        var userId = CurrentUserId;
        var unread = await _context.ChatMessages
            .Where(m => m.ConversationId == conversationId && m.ReceiverId == userId && !m.IsRead)
            .ToListAsync();

        foreach (var m in unread)
        {
            m.IsRead = true;
            m.ReadAt = DateTime.Now;
        }
        await _context.SaveChangesAsync();

        // Thông báo cho đầu kia biết tin đã được đọc
        var otherParty = IsStaff ? conversationId : "staff";
        if (IsStaff)
            await Clients.Group($"user_{conversationId}").SendAsync("MessagesRead", conversationId);
        else
            await Clients.Group("StaffGroup").SendAsync("MessagesRead", conversationId);
    }

    // Thông báo đang nhập
    public async Task Typing(string conversationId, bool isTyping)
    {
        var userId = CurrentUserId;
        if (IsStaff)
            await Clients.Group($"user_{conversationId}").SendAsync("Typing", userId, isTyping);
        else
            await Clients.Group("StaffGroup").SendAsync("Typing", userId, isTyping);
    }

    public override async Task OnDisconnectedAsync(Exception? exception)
    {
        var userId = CurrentUserId;
        if (!string.IsNullOrEmpty(userId))
        {
            lock (_lock) { OnlineUsers.Remove(userId); }
            if (!IsStaff)
            {
                await Clients.Group("StaffGroup").SendAsync("UserOffline", userId);
            }
            await SendOnlineCountToStaff();
        }
        await base.OnDisconnectedAsync(exception);
    }

    private async Task SendOnlineCountToStaff()
    {
        var count = OnlineUsers.Count(x => x.Key != "staff"); // Chỉ đếm khách
        await Clients.Group("StaffGroup").SendAsync("UpdateOnlineCount", count);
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
}
