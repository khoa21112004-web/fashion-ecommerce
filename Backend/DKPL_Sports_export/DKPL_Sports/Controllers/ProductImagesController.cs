using DKPL_Sports.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/productimages")]
public class ProductImagesController : ControllerBase
{
    private readonly DbDkplSportContext _context;

    public ProductImagesController(DbDkplSportContext context)
    {
        _context = context;
    }

    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        var items = await _context.ProductImages.AsNoTracking().ToListAsync();
        return Ok(items);
    }

    [HttpGet("product/{productId}")]
    public async Task<IActionResult> GetByProductId(string productId)
    {
        var images = await _context.ProductImages
            .Where(img => img.ProductId == productId)
            .AsNoTracking()
            .ToListAsync();

        // Trả về mảng rỗng nếu không có ảnh, để Flutter dễ xử lý hơn là trả về 404
        return Ok(images);
    }

    // Thêm hàm này vào dưới hàm GetAll() hiện tại của bạn
    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(string id)
    {
        var img = await _context.ProductImages.FindAsync(id);
        if (img == null) return NotFound();


        _context.ProductImages.Remove(img);
        await _context.SaveChangesAsync();
        return Ok();
    }
}

