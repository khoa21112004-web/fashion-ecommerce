using System;

namespace DKPL_Sports.Models;

public class Review
{
    public string Id { get; set; } = null!;

    public string? UserId { get; set; }

    public string? ProductId { get; set; }

    public string? OrderId { get; set; }

    public int Rating { get; set; }

    public string? Content { get; set; }

    public DateTime? CreatedAt { get; set; }

    public virtual User? User { get; set; }

    public virtual Product? Product { get; set; }

    public virtual Order? Order { get; set; }
}
