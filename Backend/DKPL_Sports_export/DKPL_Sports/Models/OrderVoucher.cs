using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class OrderVoucher
{
    public string? OrderId { get; set; }

    public string? VoucherId { get; set; }

    public virtual Order? Order { get; set; }

    public virtual Voucher? Voucher { get; set; }
}
