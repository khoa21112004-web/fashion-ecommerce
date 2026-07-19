using System;

namespace DKPL_Sports.Models;

public class Notification
{
    public string Id { get; set; } = null!;

    public string? UserId { get; set; }

    public string? Type { get; set; }

    public string? Title { get; set; }

    public string? Body { get; set; }

    public string? Data { get; set; }

    public bool IsRead { get; set; }

    public DateTime? CreatedAt { get; set; }

    public virtual User? User { get; set; }
}
