using System.Security.Claims;
using DKPL_Sports.Models;
using DKPL_Sports.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/reviews")]
public class ReviewsController : ControllerBase
{
    private readonly DbDkplSportContext _context;

    public ReviewsController(DbDkplSportContext context)
    {
        _context = context;
    }

    // GET /api/reviews?productId=xxx&page=1&pageSize=10
    [HttpGet]
    public async Task<IActionResult> GetReviews([FromQuery] string? productId, [FromQuery] int page = 1, [FromQuery] int pageSize = 10)
    {
        pageSize = Math.Clamp(pageSize, 1, 50);
        var query = _context.Reviews.AsQueryable();

        if (!string.IsNullOrEmpty(productId))
            query = query.Where(r => r.ProductId == productId);

        var total = await query.CountAsync();
        var items = await query
            .OrderByDescending(r => r.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(r => new
            {
                r.Id, r.UserId, r.ProductId, r.OrderId,
                r.Rating, r.Content, r.CreatedAt,
                userName = r.User != null ? r.User.FullName : null,
                userAvatar = r.User != null ? r.User.Avatar : null,
            })
            .ToListAsync();

        var averageRating = await _context.Reviews
            .Where(r => r.ProductId == productId)
            .AverageAsync(r => (double?)r.Rating) ?? 0;

        return Ok(ApiResult<object>.Ok(new PagedResult<object>
        {
            Items = items.Cast<object>().ToList(),
            Total = total, Page = page, PageSize = pageSize
        }));
    }

    // POST /api/reviews
    [HttpPost]
    [Authorize]
    public async Task<IActionResult> Create([FromBody] CreateReviewRequest req)
    {
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);

        var alreadyReviewed = await _context.Reviews.AnyAsync(r =>
            r.UserId == userId && r.ProductId == req.ProductId && r.OrderId == req.OrderId);
        if (alreadyReviewed)
            return Conflict(ApiResult<string>.Fail("Bạn đã đánh giá sản phẩm này cho đơn hàng này rồi"));

        if (req.Rating < 1 || req.Rating > 5)
            return BadRequest(ApiResult<string>.Fail("Rating phải từ 1 đến 5"));

        var review = new Review
        {
            Id = Guid.NewGuid().ToString("N"),
            UserId = userId,
            ProductId = req.ProductId,
            OrderId = req.OrderId,
            Rating = req.Rating,
            Content = req.Content?.Trim(),
            CreatedAt = DateTime.Now,
        };

        _context.Reviews.Add(review);
        await _context.SaveChangesAsync();

        return Ok(ApiResult<object>.Ok(new { review.Id, review.Rating, review.Content, review.CreatedAt }));
    }

    public class CreateReviewRequest
    {
        public string ProductId { get; set; } = string.Empty;
        public string? OrderId { get; set; }
        public int Rating { get; set; }
        public string? Content { get; set; }
    }
}
