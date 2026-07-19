using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Return
{
    public string Id { get; set; } = null!;

    public string? OrderId { get; set; }

    // return = trả hàng, exchange = đổi hàng
    public string? ReturnType { get; set; }

    public string? Reason { get; set; }

    // JSON array of image URLs
    public string? Images { get; set; }

    // pending | approved | rejected | completed
    public string? Status { get; set; }

    public string? AdminNote { get; set; }

    public DateTime? CreatedAt { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public virtual Order? Order { get; set; }
}
