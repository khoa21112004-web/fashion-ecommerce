using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Order
{
    public string Id { get; set; } = null!;

    public string? UserId { get; set; }

    public string? AddressId { get; set; }

    public double? Total { get; set; }

    public string? Status { get; set; }

    public string? PaymentMethod { get; set; }

    public DateTime? ExpectedDelivery { get; set; }

    public DateTime? CreatedAt { get; set; }

    public virtual Address? Address { get; set; }

    public virtual ICollection<OrderItem> OrderItems { get; set; } = new List<OrderItem>();

    public virtual ICollection<Return> Returns { get; set; } = new List<Return>();

    public virtual User? User { get; set; }
}
