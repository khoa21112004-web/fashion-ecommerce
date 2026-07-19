using DKPL_Sports.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/khohang")]
public class KhoHangApiController : ControllerBase
{
    private readonly DbDkplSportContext _ctx;
    public KhoHangApiController(DbDkplSportContext ctx) => _ctx = ctx;

    // GET api/khohang/products — danh sách sản phẩm + tồn kho
    [HttpGet("products")]
    public async Task<IActionResult> GetProducts()
    {
        var products = await _ctx.Products
            .AsNoTracking()
            .Where(p => p.IsActive == true)
            .Include(p => p.Brand)
            .Include(p => p.Category)
            .Include(p => p.ProductImages)
            .Include(p => p.ProductVariants)
                .ThenInclude(v => v.Inventory)
            .ToListAsync();

        var result = products.Select(p => new
        {
            p.Id,
            p.Name,
            p.Description,
            brandName = p.Brand?.Name,
            categoryName = p.Category?.Name,
            firstImage = p.ProductImages.FirstOrDefault()?.ImageUrl,
            tongTonKho = p.ProductVariants.Sum(v => v.Inventory?.Quantity ?? 0),
            sooBienThe = p.ProductVariants.Count,
            coSapHet = p.ProductVariants.Any(v => (v.Inventory?.Quantity ?? 0) < 10 && (v.Inventory?.Quantity ?? 0) >= 0)
        });

        return Ok(result);
    }

    // GET api/khohang/products/{id} — chi tiết + biến thể
    [HttpGet("products/{id}")]
    public async Task<IActionResult> GetProduct(string id)
    {
        var p = await _ctx.Products
            .AsNoTracking()
            .Include(p => p.Brand)
            .Include(p => p.Category)
            .Include(p => p.ProductImages)
            .Include(p => p.ProductVariants)
                .ThenInclude(v => v.Inventory)
            .Include(p => p.ProductVariants)
                .ThenInclude(v => v.ColorNavigation)
            .FirstOrDefaultAsync(p => p.Id == id);

        if (p == null) return NotFound();

        return Ok(new
        {
            p.Id,
            p.Name,
            p.Description,
            brandName = p.Brand?.Name,
            categoryName = p.Category?.Name,
            images = p.ProductImages.Select(i => i.ImageUrl),
            tongTonKho = p.ProductVariants.Sum(v => v.Inventory?.Quantity ?? 0),
            bienThe = p.ProductVariants.Select(v => new
            {
                v.Id,
                v.Size,
                v.Color,
                v.Price,
                soLuongTon = v.Inventory?.Quantity ?? 0,
                inventoryId = v.Inventory?.Id,
                sapHet = (v.Inventory?.Quantity ?? 0) < 10
            })
        });
    }

    // GET api/khohang/sap-het — biến thể tồn < 10
    [HttpGet("sap-het")]
    public async Task<IActionResult> GetSapHet([FromQuery] int nguong = 10)
    {
        var items = await _ctx.Inventories
            .AsNoTracking()
            .Where(i => i.Quantity < nguong && i.Quantity >= 0)
            .Include(i => i.Variant)
                .ThenInclude(v => v!.Product)
            .OrderBy(i => i.Quantity)
            .Select(i => new
            {
                inventoryId = i.Id,
                variantId = i.VariantId,
                size = i.Variant!.Size,
                color = i.Variant.Color,
                soLuong = i.Quantity,
                productId = i.Variant.Product!.Id,
                tenSanPham = i.Variant.Product.Name
            })
            .ToListAsync();

        return Ok(items);
    }

    // POST api/khohang/variants — tạo biến thể mới
    [HttpPost("variants")]
    public async Task<IActionResult> TaoBienThe([FromBody] TaoBienTheRequest req)
    {
        var product = await _ctx.Products.FindAsync(req.ProductId);
        if (product == null) return NotFound("Không tìm thấy sản phẩm");

        var variantId = Guid.NewGuid().ToString("N")[..12];
        var variant = new ProductVariant
        {
            Id = variantId,
            ProductId = req.ProductId,
            Size = req.Size,
            Color = req.Color,
            Price = req.Price
        };
        _ctx.ProductVariants.Add(variant);

        var inventory = new Inventory
        {
            Id = Guid.NewGuid().ToString("N")[..12],
            VariantId = variantId,
            Quantity = req.SoLuong
        };
        _ctx.Inventories.Add(inventory);

        await _ctx.SaveChangesAsync();

        return Ok(new
        {
            variant.Id,
            variant.Size,
            variant.Color,
            variant.Price,
            soLuongTon = inventory.Quantity,
            sapHet = inventory.Quantity < 10
        });
    }

    // POST api/khohang/import — nhập thêm hàng cho biến thể đã có
    [HttpPost("import")]
    public async Task<IActionResult> NhapHang([FromBody] NhapHangRequest req)
    {
        if (string.IsNullOrWhiteSpace(req.VariantId))
            return BadRequest(new { success = false, message = "Thiếu biến thể cần nhập." });

        if (req.SoLuong <= 0)
            return BadRequest(new { success = false, message = "Số lượng nhập phải lớn hơn 0." });

        var variant = await _ctx.ProductVariants
            .Include(v => v.Inventory)
            .FirstOrDefaultAsync(v => v.Id == req.VariantId);

        if (variant == null)
            return NotFound(new { success = false, message = "Không tìm thấy biến thể." });

        await using var tx = await _ctx.Database.BeginTransactionAsync();

        try
        {
            var import = new ImportRequest
            {
                Id = Guid.NewGuid().ToString("N")[..12],
                StaffId = string.IsNullOrWhiteSpace(req.StaffId) ? null : req.StaffId,
                Status = "completed",
                CreatedAt = DateTime.Now
            };

            _ctx.ImportRequests.Add(import);
            _ctx.ImportItems.Add(new ImportItem
            {
                Id = Guid.NewGuid().ToString("N")[..12],
                ImportId = import.Id,
                VariantId = variant.Id,
                Quantity = req.SoLuong
            });

            var inventory = variant.Inventory;
            if (inventory == null)
            {
                inventory = new Inventory
                {
                    Id = Guid.NewGuid().ToString("N")[..12],
                    VariantId = variant.Id,
                    Quantity = 0
                };
                _ctx.Inventories.Add(inventory);
            }

            inventory.Quantity = (inventory.Quantity ?? 0) + req.SoLuong;

            await _ctx.SaveChangesAsync();
            await tx.CommitAsync();

            return Ok(new
            {
                success = true,
                variant.Id,
                variant.Size,
                variant.Color,
                variant.Price,
                soLuongTon = inventory.Quantity,
                imported = req.SoLuong,
                importId = import.Id,
                sapHet = (inventory.Quantity ?? 0) < 10
            });
        }
        catch (Exception ex)
        {
            await tx.RollbackAsync();
            return StatusCode(500, new
            {
                success = false,
                message = "Lỗi khi nhập hàng.",
                detail = ex.InnerException?.Message ?? ex.Message
            });
        }
    }

    public class TaoBienTheRequest
    {
        public string ProductId { get; set; } = "";
        public string? Size { get; set; }
        public string? Color { get; set; }
        public double? Price { get; set; }
        public int SoLuong { get; set; }
    }

    public class NhapHangRequest
    {
        public string VariantId { get; set; } = "";
        public int SoLuong { get; set; }
        public string? StaffId { get; set; }
    }
}

// MVC Controller phục vụ View
[Route("Admin/KhoHang")]
public class KhoHangController : Controller
{
    [HttpGet("")]
    [HttpGet("Index")]
    public IActionResult Index() => View("~/Views/Admin/KhoHang/Index.cshtml");
}
