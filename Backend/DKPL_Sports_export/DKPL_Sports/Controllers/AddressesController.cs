using DKPL_Sports.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/addresses")]
[Authorize]
public class AddressesController : ControllerBase
{
    private readonly DbDkplSportContext _context;

    public AddressesController(DbDkplSportContext context)
    {
        _context = context;
    }

    [HttpGet("user/{userId}")]
    public async Task<IActionResult> GetByUser(string userId)
    {
        var items = await _context.Addresses
            .AsNoTracking()
            .Where(x => x.UserId == userId)
            .OrderByDescending(x => x.IsDefault)
            .ToListAsync();

        return Ok(items);
    }

    [HttpGet("user/{userId}/default")]
    public async Task<IActionResult> GetDefault(string userId)
    {
        var item = await _context.Addresses
            .AsNoTracking()
            .FirstOrDefaultAsync(x => x.UserId == userId && x.IsDefault == true);
        if (item == null) return NotFound();
        return Ok(item);
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] Address request)
    {
        request.Id = string.IsNullOrWhiteSpace(request.Id) ? Guid.NewGuid().ToString("N") : request.Id;
        _context.Addresses.Add(request);
        await _context.SaveChangesAsync();
        return Ok(request);
    }

    [HttpPut("{id}")]
    public async Task<IActionResult> Update(string id, [FromBody] Address request)
    {
        var address = await _context.Addresses.FirstOrDefaultAsync(x => x.Id == id);
        if (address == null) return NotFound();

        address.FullName = request.FullName;
        address.Phone = request.Phone;
        address.Detail = request.Detail;
        address.IsDefault = request.IsDefault;

        await _context.SaveChangesAsync();
        return Ok(address);
    }

    [HttpPut("user/{userId}/default/{addressId}")]
    public async Task<IActionResult> SetDefault(string userId, string addressId)
    {
        var addresses = await _context.Addresses.Where(x => x.UserId == userId).ToListAsync();
        foreach (var item in addresses)
        {
            item.IsDefault = item.Id == addressId;
        }

        await _context.SaveChangesAsync();
        return Ok(new { success = true });
    }
}

