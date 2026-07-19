using DKPL_Sports.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.AspNetCore.Hosting;
using DKPL_Sports.Dtos;
using DKPL_Sports.Dtos.DKPL_Sports.Dtos;

namespace DKPL_Sports.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class ProductsController : Controller
    {
        private readonly DbDkplSportContext _context;
        private readonly IWebHostEnvironment _env;

        public ProductsController(DbDkplSportContext context, IWebHostEnvironment env)
        {
            _context = context;
            _env = env;
        }

        [HttpGet("/")]
        [HttpGet("/Product")]
        public ActionResult Index()
        {
            return View("~/Views/Admin/Product/Index.cshtml");
        }

        [HttpGet]
        public async Task<IActionResult> GetAll()
        {
            try
            {
                var saleMap = await GetActiveSalePercentByProductAsync();

                var products = await _context.Products
            .Select(p => new ProductDetailDto
            {
                Id = p.Id,
                Name = p.Name,
                Description = p.Description,

                CategoryId = p.CategoryId,
                CategoryName = p.Category != null ? p.Category.Name : null,

                BrandId = p.BrandId,
                BrandName = p.Brand != null ? p.Brand.Name : null,

                SportId = p.SportId,
                SportName = p.Sport != null ? p.Sport.Name : null,

                MaterialName = _context.ProductMaterials
                    .Where(pm => pm.ProductId == p.Id)
                    .Select(pm => pm.Material.Name)
                    .FirstOrDefault(),

                NeckStyleName = _context.ProductNeckStyles
                    .Where(pn => pn.ProductId == p.Id)
                    .Select(pn => pn.NeckStyle.Name)
                    .FirstOrDefault(),

                SleeveStyleName = _context.ProductSleeveStyles
                    .Where(ps => ps.ProductId == p.Id)
                    .Select(ps => ps.SleeveStyle.Name)
                    .FirstOrDefault(),

                IsActive = p.IsActive,
                Rating = _context.Reviews
                    .Where(rv => rv.ProductId == p.Id)
                    .Average(rv => (double?)rv.Rating) ?? 0,
                RatingCount = _context.Reviews.Count(rv => rv.ProductId == p.Id),
                Sold = _context.OrderItems
                .Where(oi => oi.Variant != null && oi.Variant.ProductId == p.Id)
                .Sum(oi => oi.Quantity) ?? 0,

                // Map thẳng danh sách Ảnh vào DTO
                ProductImages = p.ProductImages.Select(img => new ProductImageDto
                {
                    Id = img.Id,
                    ProductId = img.ProductId,
                    ImageUrl = img.ImageUrl
                }).ToList(),

                // Map thẳng danh sách Biến thể vào DTO
                ProductVariants = p.ProductVariants.Select(v => new ProductVariantDto
                {
                    Id = v.Id,
                    ProductId = v.ProductId,
                    Size = v.Size,
                    ColorId = v.ColorId,
                    Color = v.Color,
                    Price = v.Price,
                    Quantity = v.Inventory != null ? (v.Inventory.Quantity ?? 0) : 0
                }).ToList()
            })
            .ToListAsync();

                foreach (var dto in products)
                {
                    ApplySaleToDto(dto, saleMap);
                }

                return Ok(products);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    error = ex.Message,
                    inner = ex.InnerException?.Message
                });
            }
        }

        [HttpGet("{id}")]
        public async Task<IActionResult> GetById(string id)
        {
            try
            {
                var saleMap = await GetActiveSalePercentByProductAsync();
                var p = await _context.Products
                    .Include(p => p.ProductImages)
                    .Include(p => p.ProductVariants)
                        .ThenInclude(v => v.Inventory)
                    .FirstOrDefaultAsync(p => p.Id == id);

                if (p == null)
                    return NotFound();

                var materialName = await _context.ProductMaterials
                    .Where(x => x.ProductId == id)
                    .Select(x => x.Material.Name)
                    .FirstOrDefaultAsync();

                var neckStyleName = await _context.ProductNeckStyles
                    .Where(x => x.ProductId == id)
                    .Select(x => x.NeckStyle.Name)
                    .FirstOrDefaultAsync();

                var sleeveStyleName = await _context.ProductSleeveStyles
                    .Where(x => x.ProductId == id)
                    .Select(x => x.SleeveStyle.Name)
                    .FirstOrDefaultAsync();



                var dto = new ProductDetailDto
                {
                    Id = p.Id,
                    Name = p.Name,
                    Description = p.Description,
                    CategoryId = p.CategoryId,
                    BrandId = p.BrandId,
                    SportId = p.SportId,
                    MaterialName = materialName,
                    NeckStyleName = neckStyleName,
                    SleeveStyleName = sleeveStyleName,
                    IsActive = p.IsActive,
                    Rating = _context.Reviews
                        .Where(rv => rv.ProductId == p.Id)
                        .Average(rv => (double?)rv.Rating) ?? 0,
                    RatingCount = _context.Reviews.Count(rv => rv.ProductId == p.Id),
                    Sold = _context.OrderItems
                .Where(oi => oi.Variant != null && oi.Variant.ProductId == p.Id)
                .Sum(oi => oi.Quantity) ?? 0,
                    ProductImages = p.ProductImages.Select(img => new ProductImageDto
                    {
                        Id = img.Id,
                        ProductId = img.ProductId,
                        ImageUrl = img.ImageUrl
                    }).ToList(),

                    ProductVariants = p.ProductVariants.Select(v => new ProductVariantDto
                    {
                        Id = v.Id,
                        ProductId = v.ProductId,
                        Size = v.Size,
                        ColorId = v.ColorId,
                        Color = v.Color,
                        Price = v.Price,
                        Quantity = v.Inventory?.Quantity ?? 0
                    }).ToList()
                };

                ApplySaleToDto(dto, saleMap);

                return Ok(dto);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    error = ex.Message,
                    inner = ex.InnerException?.Message
                });
            }
        }

        private async Task<Dictionary<string, int>> GetActiveSalePercentByProductAsync()
        {
            var now = DateTime.Now;
            var saleRows = await (
                from ep in _context.EventProducts.AsNoTracking()
                join e in _context.Events.AsNoTracking() on ep.EventId equals e.Id
                where ep.ProductId != null
                      && e.StartDate != null
                      && e.EndDate != null
                      && e.StartDate <= now
                      && e.EndDate >= now
                      && e.DiscountPercent != null
                      && e.DiscountPercent > 0
                select new
                {
                    ProductId = ep.ProductId!,
                    Discount = e.DiscountPercent!.Value
                })
                .ToListAsync();

            return saleRows
                .GroupBy(x => x.ProductId)
                .ToDictionary(g => g.Key, g => g.Max(x => x.Discount));
        }

        private static void ApplySaleToDto(ProductDetailDto dto, Dictionary<string, int> saleMap)
        {
            dto.IsEvent = false;

            if (!saleMap.TryGetValue(dto.Id, out var salePercent) || salePercent <= 0)
                return;

            var prices = dto.ProductVariants
                .Select(v => v.Price ?? 0)
                .Where(p => p > 0)
                .ToList();
            if (prices.Count == 0) return;

            var original = prices.Min();
            var sale = Math.Round(original * (100 - salePercent) / 100.0, 0);

            dto.IsEvent = true;
            dto.SalePercent = salePercent;
            dto.OriginalPrice = original;
            dto.SalePrice = sale;
        }

        [HttpPost]
        public async Task<IActionResult> Create([FromForm] string? Name,
            [FromForm] string? Description,
            [FromForm] string? CategoryId,
            [FromForm] string? BrandId,
            [FromForm] string? SportId,

            [FromForm] string? MaterialId,
            [FromForm] string? NeckStyleId,
            [FromForm] string? SleeveStyleId,

            [FromForm] bool? IsActive,
            [FromForm] List<IFormFile>? uploadImages)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(Name))
                    return BadRequest(new { error = "Tên sản phẩm không được để trống" });

                var product = new Product
                {
                    Id = "P" + DateTime.Now.ToString("yyMMddHHmmss"),
                    Name = Name.Trim(),
                    Description = Description,
                    CategoryId = string.IsNullOrEmpty(CategoryId) ? null : CategoryId,
                    BrandId = string.IsNullOrEmpty(BrandId) ? null : BrandId,
                    SportId = string.IsNullOrEmpty(SportId) ? null : SportId,
                    IsActive = IsActive ?? true
                };

                // Bước 1: Thêm sản phẩm vào Context
                _context.Products.Add(product);
                // Bước 2: Lưu để sản phẩm tồn tại trong DB trước khi lưu ảnh (tránh lỗi khóa ngoại)
                // ===== MATERIAL =====
                if (!string.IsNullOrEmpty(MaterialId))
                {
                    _context.ProductMaterials.Add(new ProductMaterial
                    {
                        ProductId = product.Id,
                        MaterialId = MaterialId
                    });
                }

                // ===== NECK STYLE =====
                if (!string.IsNullOrEmpty(NeckStyleId))
                {
                    _context.ProductNeckStyles.Add(new ProductNeckStyle
                    {
                        ProductId = product.Id,
                        NeckStyleId = NeckStyleId
                    });
                }

                // ===== SLEEVE STYLE =====
                if (!string.IsNullOrEmpty(SleeveStyleId))
                {
                    _context.ProductSleeveStyles.Add(new ProductSleeveStyle
                    {
                        ProductId = product.Id,
                        SleeveStyleId = SleeveStyleId
                    });
                }

                await _context.SaveChangesAsync();



                // Bước 3: Lưu ảnh vào thư mục Data
                if (uploadImages != null && uploadImages.Count > 0)
                {
                    await SaveImagesAsync(product.Id, uploadImages);
                    await _context.SaveChangesAsync(); // Lưu thông tin ảnh vào DB
                }

                return Ok(new { product.Id, product.Name });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { error = ex.Message, inner = ex.InnerException?.Message });
            }
        }

        private async Task SaveImagesAsync(string productId, List<IFormFile>? images)
        {
            if (images == null || images.Count == 0) return;

            // 1. Trỏ vào thư mục Data và tạo thêm thư mục con mang tên productId
            string productFolder = Path.Combine(_env.ContentRootPath, "Data", productId);

            // Nếu thư mục của sản phẩm này chưa có thì tạo mới
            if (!Directory.Exists(productFolder))
                Directory.CreateDirectory(productFolder);

            foreach (var file in images)
            {
                if (file.Length == 0) continue;

                string uniqueFileName = Guid.NewGuid().ToString("N") + Path.GetExtension(file.FileName);

                // 2. Lưu file vào bên trong thư mục của sản phẩm đó
                string filePath = Path.Combine(productFolder, uniqueFileName);

                using (var fileStream = new FileStream(filePath, FileMode.Create))
                {
                    await file.CopyToAsync(fileStream);
                }

                // 3. Lưu ImageUrl theo cấu trúc /Data/{productId}/tên-ảnh.jpg
                _context.ProductImages.Add(new ProductImage
                {
                    Id = Guid.NewGuid().ToString("N").Substring(0, 8),
                    ProductId = productId,
                    ImageUrl = $"/Data/{productId}/{uniqueFileName}"
                });
            }
        }

        [HttpPut("{id}")]
        public async Task<IActionResult> Update(string id,
            [FromForm] string? Name, [FromForm] string? Description,
            [FromForm] string? CategoryId, [FromForm] string? BrandId, [FromForm] string? SportId,
            [FromForm] bool? IsActive, [FromForm] List<IFormFile>? uploadImages, [FromForm] string? MaterialId,
            [FromForm] string? NeckStyleId,
            [FromForm] string? SleeveStyleId)
        {
            try
            {
                // Toggle status (gửi JSON từ toggleStatus())
                if (Request.HasJsonContentType())
                {
                    var body = await Request.ReadFromJsonAsync<Dictionary<string, object>>();
                    var existing2 = await _context.Products.FindAsync(id);
                    if (existing2 == null) return NotFound();
                    if (body != null && body.ContainsKey("isActive"))
                        existing2.IsActive = bool.Parse(body["isActive"].ToString()!);
                    await _context.SaveChangesAsync();
                    return Ok();
                }

                var existing = await _context.Products.FindAsync(id);
                if (existing == null) return NotFound(new { error = "Không tìm thấy sản phẩm" });

                if (!string.IsNullOrWhiteSpace(Name)) existing.Name = Name.Trim();
                existing.Description = Description;
                existing.CategoryId = string.IsNullOrEmpty(CategoryId) ? null : CategoryId;
                existing.BrandId = string.IsNullOrEmpty(BrandId) ? null : BrandId;
                existing.SportId = string.IsNullOrEmpty(SportId) ? null : SportId;

                if (IsActive.HasValue) existing.IsActive = IsActive.Value;

                await SaveImagesAsync(id, uploadImages);
                // ===== MATERIAL =====
                var oldMaterial = _context.ProductMaterials
                    .FirstOrDefault(x => x.ProductId == id);

                if (oldMaterial != null)
                    _context.ProductMaterials.Remove(oldMaterial);

                if (!string.IsNullOrEmpty(MaterialId))
                {
                    _context.ProductMaterials.Add(new ProductMaterial
                    {
                        ProductId = id,
                        MaterialId = MaterialId
                    });
                }

                // ===== NECK STYLE =====
                var oldNeck = _context.ProductNeckStyles
                    .FirstOrDefault(x => x.ProductId == id);

                if (oldNeck != null)
                    _context.ProductNeckStyles.Remove(oldNeck);

                if (!string.IsNullOrEmpty(NeckStyleId))
                {
                    _context.ProductNeckStyles.Add(new ProductNeckStyle
                    {
                        ProductId = id,
                        NeckStyleId = NeckStyleId
                    });
                }

                // ===== SLEEVE STYLE =====
                var oldSleeve = _context.ProductSleeveStyles
                    .FirstOrDefault(x => x.ProductId == id);

                if (oldSleeve != null)
                    _context.ProductSleeveStyles.Remove(oldSleeve);

                if (!string.IsNullOrEmpty(SleeveStyleId))
                {
                    _context.ProductSleeveStyles.Add(new ProductSleeveStyle
                    {
                        ProductId = id,
                        SleeveStyleId = SleeveStyleId
                    });
                }
                await _context.SaveChangesAsync();
                return Ok(new { existing.Id, existing.Name });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { error = ex.Message, inner = ex.InnerException?.Message, stack = ex.StackTrace?.Split('\n').Take(5) });
            }
        }

        [HttpDelete("{id}")]
        public async Task<IActionResult> Delete(string id)
        {
            try
            {
                // 1. Lấy thông tin sản phẩm và các bảng con đã được EF Core nhận diện
                var product = await _context.Products
                    .Include(x => x.ProductImages)
                    .Include(x => x.ProductVariants)
                    // .Include(x => x.ProductSpecs) // Mở comment nếu file Product.cs của bạn có bảng này
                    .FirstOrDefaultAsync(x => x.Id == id);

                if (product == null) return NotFound();

                // 2. Xóa hình ảnh
                if (product.ProductImages.Any())
                {
                    _context.ProductImages.RemoveRange(product.ProductImages);
                }

                // 3. XÓA BIẾN THỂ VÀ KHO HÀNG (Sửa lỗi khóa ngoại Inventory)
                if (product.ProductVariants.Any())
                {
                    // Lấy ra danh sách các mã ID của biến thể thuộc sản phẩm này
                    var variantIds = product.ProductVariants.Select(v => v.Id).ToList();

                    // Xóa Inventory trước
                    var inventories = await _context.Set<Inventory>()
                        .Where(i => variantIds.Contains(i.VariantId))
                        .ToListAsync();
                    if (inventories.Any()) _context.Set<Inventory>().RemoveRange(inventories);

                    // Xóa biến thể sau
                    _context.ProductVariants.RemoveRange(product.ProductVariants);
                }

                // 4. XÓA CÁC BẢNG LIÊN KẾT BẰNG CÁCH TRUY VẤN TRỰC TIẾP
                // Xóa ProductMaterials
                var materials = await _context.Set<ProductMaterial>().Where(m => m.ProductId == id).ToListAsync();
                if (materials.Any()) _context.Set<ProductMaterial>().RemoveRange(materials);

                // Xóa ProductSleeveStyles
                var sleeveStyles = await _context.Set<ProductSleeveStyle>().Where(s => s.ProductId == id).ToListAsync();
                if (sleeveStyles.Any()) _context.Set<ProductSleeveStyle>().RemoveRange(sleeveStyles);

                // Xóa ProductNeckStyles
                var neckStyles = await _context.Set<ProductNeckStyle>().Where(n => n.ProductId == id).ToListAsync();
                if (neckStyles.Any()) _context.Set<ProductNeckStyle>().RemoveRange(neckStyles);

                // 5. CÁC BẢNG CON ĐÃ SẠCH SẼ, TIẾN HÀNH XÓA SẢN PHẨM CHA
                _context.Products.Remove(product);
                await _context.SaveChangesAsync(); // Lưu thay đổi vào Database

                // 6. Dọn dẹp ổ cứng (Xóa thư mục ảnh của sản phẩm)
                try
                {
                    string productFolder = Path.Combine(_env.ContentRootPath, "Data", id);
                    if (Directory.Exists(productFolder))
                    {
                        Directory.Delete(productFolder, true); // true = xóa luôn cả file bên trong
                    }
                }
                catch (Exception fileEx)
                {
                    Console.WriteLine("Lỗi xóa thư mục vật lý: " + fileEx.Message);
                }

                return Ok();
            }
            catch (Exception ex)
            {
                // Bắt lỗi chi tiết trả về Frontend
                return StatusCode(500, new { error = ex.Message, inner = ex.InnerException?.Message });
            }
        }

    }
}
