using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class User
{
    public string Id { get; set; } = null!;

    public string? FullName { get; set; }

    public string? Email { get; set; }

    public string? Password { get; set; }

    public string? PasswordHash { get; set; }

    public string? Phone { get; set; }

    public string? Avatar { get; set; }

    public string? Gender { get; set; }

    public DateOnly? Dob { get; set; }

    public bool? IsActive { get; set; }

    public int? RewardPoints { get; set; }

    public string? MembershipTier { get; set; }

    public DateTime? CreatedAt { get; set; }

    public virtual ICollection<Address> Addresses { get; set; } = new List<Address>();

    public virtual Cart? Cart { get; set; }

    public virtual ICollection<Order> Orders { get; set; } = new List<Order>();
}
