using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Voucher
{
    public string Id { get; set; } = null!;

    public string? Code { get; set; }

    public double? Discount { get; set; }

    public double? MinOrder { get; set; }

    public double? MaxDiscount { get; set; }

    public int? UsageLimit { get; set; }

    public int? UsedCount { get; set; }

    public bool? IsActive { get; set; }
}
