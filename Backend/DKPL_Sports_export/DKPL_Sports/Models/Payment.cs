using System;

namespace DKPL_Sports.Models;

public class Payment
{
    public string Id { get; set; } = null!;

    public string? OrderId { get; set; }

    public string? Provider { get; set; }

    public string? TransactionId { get; set; }

    public string? Status { get; set; }

    public decimal Amount { get; set; }

    public string? RawResponse { get; set; }

    public DateTime? CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public virtual Order? Order { get; set; }
}
