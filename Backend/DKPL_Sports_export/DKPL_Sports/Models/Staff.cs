using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Staff
{
    public string Id { get; set; } = null!;

    public string? FullName { get; set; }

    public string? Email { get; set; }

    public string? Password { get; set; }

    public string? PasswordHash { get; set; }

    public string? Phone { get; set; }

    public string? Address { get; set; }

    public string? Cccd { get; set; }

    public string? RoleId { get; set; }

    public DateTime? CreatedAt { get; set; }

    public virtual ICollection<ImportRequest> ImportRequests { get; set; } = new List<ImportRequest>();

    public virtual Role? Role { get; set; }
}
