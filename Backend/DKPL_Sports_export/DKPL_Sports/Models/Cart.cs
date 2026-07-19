using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Cart
{
    public string Id { get; set; } = null!;

    public string? UserId { get; set; }

    public virtual ICollection<CartItem> CartItems { get; set; } = new List<CartItem>();

    public virtual User? User { get; set; }
}
