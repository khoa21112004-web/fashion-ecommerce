using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class ImportItem
{
    public string Id { get; set; } = null!;

    public string? ImportId { get; set; }

    public string? VariantId { get; set; }

    public int? Quantity { get; set; }

    public virtual ImportRequest? Import { get; set; }

    public virtual ProductVariant? Variant { get; set; }
}
