using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class ChatMessage
{
    public string Id { get; set; } = null!;

    public string? SenderId { get; set; }

    public string? ReceiverId { get; set; }

    public string? Content { get; set; }

    public DateTime? CreatedAt { get; set; }

    public bool IsRead { get; set; }

    public DateTime? ReadAt { get; set; }

    public string? ConversationId { get; set; }

    public string? MessageType { get; set; }
}
