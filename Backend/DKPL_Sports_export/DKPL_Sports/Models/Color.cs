using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Color
{
    public string Id { get; set; } = null!;

    public string? Name { get; set; }

    public virtual ICollection<ProductVariant> ProductVariants { get; set; } = new List<ProductVariant>();
}
