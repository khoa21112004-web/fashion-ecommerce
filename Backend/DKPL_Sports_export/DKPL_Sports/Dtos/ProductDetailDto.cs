namespace DKPL_Sports.Dtos
{
    namespace DKPL_Sports.Dtos
    {
        public class ProductDetailDto
        {
            public string Id { get; set; } = null!;
            public string? Name { get; set; }
            public string? Description { get; set; }

            public string? CategoryId { get; set; }
            public string? CategoryName { get; set; }

            public string? BrandId { get; set; }
            public string? BrandName { get; set; }

            public string? SportId { get; set; }
            public string? SportName { get; set; }

            public string? MaterialName { get; set; }
            public string? NeckStyleName { get; set; }
            public string? SleeveStyleName { get; set; }

            public bool? IsActive { get; set; }
            public double Rating { get; set; }
            public int RatingCount { get; set; }
            public int Sold { get; set; }
            public bool IsEvent { get; set; }
            public int? SalePercent { get; set; }
            public double? OriginalPrice { get; set; }
            public double? SalePrice { get; set; }

            public List<ProductImageDto> ProductImages { get; set; } = new();
            public List<ProductVariantDto> ProductVariants { get; set; } = new();
        }
    }
}
