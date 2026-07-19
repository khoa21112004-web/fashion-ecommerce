using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Inventory
{
    public string Id { get; set; } = null!;

    public string? VariantId { get; set; }

    public int? Quantity { get; set; }

    public virtual ProductVariant? Variant { get; set; }
}
