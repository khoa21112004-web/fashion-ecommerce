using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Event
{
    public string Id { get; set; } = null!;

    public string? Name { get; set; }

    public DateTime? StartDate { get; set; }

    public DateTime? EndDate { get; set; }

    public int? DiscountPercent { get; set; }
}
