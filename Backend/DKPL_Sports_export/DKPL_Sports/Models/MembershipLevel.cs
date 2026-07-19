using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class MembershipLevel
{
    public string Id { get; set; } = null!;

    public string? Name { get; set; }

    public int? MinPoints { get; set; }
}
