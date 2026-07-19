using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class EventProduct
{
    public string? EventId { get; set; }

    public string? ProductId { get; set; }

    public virtual Event? Event { get; set; }

    public virtual Product? Product { get; set; }
}
