using System;
using System.Collections.Generic;

namespace DKPL_Sports.Models;

public partial class Product
{
    public string Id { get; set; } = null!;

    public string? Name { get; set; }

    public string? Description { get; set; }

    public string? CategoryId { get; set; }

    public string? BrandId { get; set; }

    public string? SportId { get; set; }

    public bool? IsActive { get; set; }

    public virtual Brand? Brand { get; set; }

    public virtual Category? Category { get; set; }

    public virtual ICollection<ProductImage> ProductImages { get; set; } = new List<ProductImage>();

    public virtual ICollection<ProductSpec> ProductSpecs { get; set; } = new List<ProductSpec>();

    public virtual ICollection<ProductVariant> ProductVariants { get; set; } = new List<ProductVariant>();

    public virtual Sport? Sport { get; set; }
}
