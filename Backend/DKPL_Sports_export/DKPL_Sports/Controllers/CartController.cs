using DKPL_Sports.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/cart")]
[Authorize]
public class CartController : ControllerBase
{
    private readonly DbDkplSportContext _context;

    public CartController(DbDkplSportContext context)
    {
        _context = context;
    }

    [HttpGet("{userId}")]
    public async Task<IActionResult> GetCart(string userId)
    {
        var cart = await EnsureCart(userId);
        var items = await _context.CartItems
            .AsNoTracking()
            .Where(x => x.CartId == cart.Id)
            .ToListAsync();

        return Ok(new { cartId = cart.Id, items });
    }

    [HttpPost("{userId}/items")]
    public async Task<IActionResult> AddItem(string userId, [FromBody] AddCartItemRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.VariantId) || request.Quantity <= 0)
        {
            return BadRequest("variantId và quantity không hợp lệ");
        }

        var cart = await EnsureCart(userId);
        var itemId = $"{cart.Id}_{request.VariantId}";

        var item = await _context.CartItems.FirstOrDefaultAsync(x => x.Id == itemId);
        if (item == null)
        {
            item = new CartItem
            {
                Id = itemId,
                CartId = cart.Id,
                VariantId = request.VariantId,
                Quantity = request.Quantity,
            };
            _context.CartItems.Add(item);
        }
        else
        {
            item.Quantity = (item.Quantity ?? 0) + request.Quantity;
        }

        await _context.SaveChangesAsync();
        return Ok(item);
    }

    [HttpPut("{userId}/items/{variantId}")]
    public async Task<IActionResult> UpdateItemQuantity(string userId, string variantId, [FromBody] UpdateCartItemRequest request)
    {
        var cart = await EnsureCart(userId);
        var itemId = $"{cart.Id}_{variantId}";
        var item = await _context.CartItems.FirstOrDefaultAsync(x => x.Id == itemId);
        if (item == null) return NotFound();

        if (request.Quantity <= 0)
        {
            _context.CartItems.Remove(item);
        }
        else
        {
            item.Quantity = request.Quantity;
        }

        await _context.SaveChangesAsync();
        return Ok(new { success = true });
    }

    [HttpDelete("{userId}/items/{variantId}")]
    public async Task<IActionResult> RemoveItem(string userId, string variantId)
    {
        var cart = await EnsureCart(userId);
        var itemId = $"{cart.Id}_{variantId}";
        var item = await _context.CartItems.FirstOrDefaultAsync(x => x.Id == itemId);
        if (item == null) return NotFound();

        _context.CartItems.Remove(item);
        await _context.SaveChangesAsync();
        return Ok(new { success = true });
    }

    [HttpDelete("{userId}/items")]
    public async Task<IActionResult> ClearCart(string userId)
    {
        var cart = await EnsureCart(userId);
        var items = await _context.CartItems.Where(x => x.CartId == cart.Id).ToListAsync();
        _context.CartItems.RemoveRange(items);
        await _context.SaveChangesAsync();
        return Ok(new { success = true });
    }

    private async Task<Cart> EnsureCart(string userId)
    {
        var cart = await _context.Carts.FirstOrDefaultAsync(x => x.UserId == userId);
        if (cart != null) return cart;

        cart = new Cart
        {
            Id = userId,
            UserId = userId,
        };

        _context.Carts.Add(cart);
        await _context.SaveChangesAsync();
        return cart;
    }

    public class AddCartItemRequest
    {
        public string VariantId { get; set; } = string.Empty;
        public int Quantity { get; set; } = 1;
    }

    public class UpdateCartItemRequest
    {
        public int Quantity { get; set; }
    }
}

