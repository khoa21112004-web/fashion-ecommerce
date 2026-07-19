using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class ProductNeckStyle
{
    public string? ProductId { get; set; }

    public string? NeckStyleId { get; set; }

    public virtual NeckStyle? NeckStyle { get; set; }

    public virtual Product? Product { get; set; }
}
