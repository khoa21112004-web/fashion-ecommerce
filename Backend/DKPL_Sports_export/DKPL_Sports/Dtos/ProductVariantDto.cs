namespace DKPL_Sports.Dtos
{
    public class ProductVariantDto
    {
        public string Id { get; set; } = null!;
        public string? ProductId { get; set; }
        public string? Size { get; set; }
        public string? ColorId { get; set; }
        public string? Color { get; set; }
        public double? Price { get; set; }
        public int Quantity { get; set; }
    }
}
