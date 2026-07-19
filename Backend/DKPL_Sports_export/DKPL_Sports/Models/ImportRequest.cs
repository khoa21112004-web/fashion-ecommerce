using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class ImportRequest
{
    public string Id { get; set; } = null!;

    public string? StaffId { get; set; }

    public string? Status { get; set; }

    public DateTime? CreatedAt { get; set; }

    public virtual ICollection<ImportItem> ImportItems { get; set; } = new List<ImportItem>();

    public virtual Staff? Staff { get; set; }
}
