using DKPL_Sports.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class SleeveStylesController : ControllerBase
    {
        private readonly DbDkplSportContext _context;
        public SleeveStylesController(DbDkplSportContext context) => _context = context;

        public class NameDto { public string? Name { get; set; } }

        [HttpGet]
        public async Task<IActionResult> GetAll()
        {
            try
            {
                var list = await _context.SleeveStyles.OrderBy(x => x.Name).ToListAsync();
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
            var item = await _context.SleeveStyles.FindAsync(id);
            return item == null ? NotFound() : Ok(item);
        }

        [HttpPost]
        public async Task<IActionResult> Create([FromBody] NameDto dto)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(dto?.Name))
                    return BadRequest(new { error = "Ten khong duoc de trong" });

                var item = new SleeveStyle
                {
                    Id = "SS" + DateTime.Now.ToString("yyMMddHHmmss"),
                    Name = dto.Name.Trim()
                };
                _context.SleeveStyles.Add(item);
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
                var existing = await _context.SleeveStyles.FindAsync(id);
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
                var item = await _context.SleeveStyles.FindAsync(id);
                if (item == null) return NotFound();
                _context.SleeveStyles.Remove(item);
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
