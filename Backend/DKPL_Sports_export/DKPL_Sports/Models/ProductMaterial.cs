using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class ProductMaterial
{
    public string? ProductId { get; set; }

    public string? MaterialId { get; set; }

    public virtual Material? Material { get; set; }

    public virtual Product? Product { get; set; }
}
