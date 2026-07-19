using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class ProductSpec
{
    public string Id { get; set; } = null!;

    public string? ProductId { get; set; }

    public string? SpecKey { get; set; }

    public string? SpecValue { get; set; }

    public virtual Product? Product { get; set; }
}
