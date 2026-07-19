using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class ProductSleeveStyle
{
    public string? ProductId { get; set; }

    public string? SleeveStyleId { get; set; }

    public virtual Product? Product { get; set; }

    public virtual SleeveStyle? SleeveStyle { get; set; }
}
