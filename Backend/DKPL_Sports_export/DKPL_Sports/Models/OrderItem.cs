using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class OrderItem
{
    public string Id { get; set; } = null!;

    public string? OrderId { get; set; }

    public string? VariantId { get; set; }

    public int? Quantity { get; set; }

    public double? Price { get; set; }

    public virtual Order? Order { get; set; }

    public virtual ProductVariant? Variant { get; set; }
}
