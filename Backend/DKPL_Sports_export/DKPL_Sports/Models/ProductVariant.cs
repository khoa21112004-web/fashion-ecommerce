using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class ProductVariant
{
    public string Id { get; set; } = null!;

    public string? ProductId { get; set; }

    public string? Size { get; set; }

    public string? ColorId { get; set; }

    public string? Color { get; set; }

    public double? Price { get; set; }

    public virtual ICollection<CartItem> CartItems { get; set; } = new List<CartItem>();

    public virtual Color? ColorNavigation { get; set; }

    public virtual ICollection<ImportItem> ImportItems { get; set; } = new List<ImportItem>();

    public virtual Inventory? Inventory { get; set; }

    public virtual ICollection<OrderItem> OrderItems { get; set; } = new List<OrderItem>();

    public virtual Product? Product { get; set; }
}
