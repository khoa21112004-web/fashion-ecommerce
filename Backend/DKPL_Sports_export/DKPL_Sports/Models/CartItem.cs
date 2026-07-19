using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class CartItem
{
    public string Id { get; set; } = null!;

    public string? CartId { get; set; }

    public string? VariantId { get; set; }

    public int? Quantity { get; set; }

    public virtual Cart? Cart { get; set; }

    public virtual ProductVariant? Variant { get; set; }
}
