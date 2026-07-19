using DKPL_Sports.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class MaterialsController : ControllerBase
    {
        private readonly DbDkplSportContext _context;
        public MaterialsController(DbDkplSportContext context) => _context = context;

        public class NameDto { public string? Name { get; set; } }

        [HttpGet]
        public async Task<IActionResult> GetAll()
        {
            try
            {
                var list = await _context.Materials.OrderBy(x => x.Name).ToListAsync();
                return Ok(list);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { error = ex.Message });
            }
        }

        [HttpGet("{id}")]
        public async Task<IActionResult> GetById(string id)
        {
            var item = await _context.Materials.FindAsync(id);
            return item == null ? NotFound() : Ok(item);
        }

        [HttpPost]
        public async Task<IActionResult> Create([FromBody] NameDto dto)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(dto?.Name))
                    return BadRequest(new { error = "Ten khong duoc de trong" });

                var item = new Material
                {
                    Id = "M" + DateTime.Now.ToString("yyMMddHHmmss"),
                    Name = dto.Name.Trim()
                };
                _context.Materials.Add(item);
                await _context.SaveChangesAsync();
                return Ok(item);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { error = ex.Message, inner = ex.InnerException?.Message });
            }
        }

        [HttpPut("{id}")]
        public async Task<IActionResult> Update(string id, [FromBody] NameDto dto)
        {
            try
            {
                var existing = await _context.Materials.FindAsync(id);
                if (existing == null) return NotFound();
                existing.Name = dto.Name?.Trim();
                await _context.SaveChangesAsync();
                return Ok(existing);
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { error = ex.Message });
            }
        }

        [HttpDelete("{id}")]
        public async Task<IActionResult> Delete(string id)
        {
            try
            {
                var item = await _context.Materials.FindAsync(id);
                if (item == null) return NotFound();
                _context.Materials.Remove(item);
                await _context.SaveChangesAsync();
                return Ok();
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { error = ex.Message });
            }
        }
    }
}
