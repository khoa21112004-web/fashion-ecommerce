using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Address
{
    public string Id { get; set; } = null!;

    public string? UserId { get; set; }

    public string? FullName { get; set; }

    public string? Phone { get; set; }

    public string? Detail { get; set; }

    public bool? IsDefault { get; set; }

    public virtual ICollection<Order> Orders { get; set; } = new List<Order>();

    public virtual User? User { get; set; }
}
