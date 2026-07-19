using DKPL_Sports.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/users")]
[Authorize]
public class UsersController : ControllerBase
{
    private readonly DbDkplSportContext _context;
    private readonly IWebHostEnvironment _env;

    public UsersController(DbDkplSportContext context, IWebHostEnvironment env)
    {
        _context = context;
        _env = env;
    }

    [HttpGet("{id}")]
    public async Task<IActionResult> GetById(string id)
    {
        var user = await _context.Users.AsNoTracking().FirstOrDefaultAsync(x => x.Id == id);
        if (user == null) return NotFound();
        return Ok(user);
    }

    [HttpPut("{id}")]
    public async Task<IActionResult> Update(string id, [FromBody] UpdateUserRequest request)
    {
        var user = await _context.Users.FirstOrDefaultAsync(x => x.Id == id);
        if (user == null) return NotFound();

        if (request.FullName != null) user.FullName = request.FullName;
        if (request.Phone != null) user.Phone = request.Phone;
        if (request.Avatar != null) user.Avatar = request.Avatar;
        if (request.Gender != null) user.Gender = request.Gender;
        if (request.Email != null) user.Email = request.Email.Trim().ToLower();
        if (request.Password != null) user.Password = request.Password;
        if (request.MembershipTier != null) user.MembershipTier = request.MembershipTier;
        if (request.IsActive.HasValue) user.IsActive = request.IsActive.Value;
        if (request.RewardPoints.HasValue) user.RewardPoints = request.RewardPoints.Value;

        if (!string.IsNullOrWhiteSpace(request.Dob))
        {
            if (DateOnly.TryParse(request.Dob, out var dob))
            {
                user.Dob = dob;
            }
            else if (DateTime.TryParse(request.Dob, out var dt))
            {
                user.Dob = DateOnly.FromDateTime(dt);
            }
        }

        await _context.SaveChangesAsync();
        return Ok(user);
    }

    [HttpPost("{id}/avatar")]
    [RequestSizeLimit(10_000_000)]
    public async Task<IActionResult> UploadAvatar(string id, [FromForm] IFormFile? avatar)
    {
        try
        {
            if (avatar == null || avatar.Length == 0)
                return BadRequest(new { message = "Vui long chon anh avatar." });

            var uidFromToken =
                User.FindFirstValue(ClaimTypes.NameIdentifier) ??
                User.FindFirstValue("sub");

            if (!string.Equals(uidFromToken, id, StringComparison.OrdinalIgnoreCase))
                return Forbid();

            var user = await _context.Users.FirstOrDefaultAsync(x => x.Id == id);
            if (user == null) return NotFound(new { message = "Khong tim thay nguoi dung." });

            var ext = Path.GetExtension(avatar.FileName).ToLowerInvariant();
            var allowed = new[] { ".jpg", ".jpeg", ".png", ".webp" };
            if (!allowed.Contains(ext))
                return BadRequest(new { message = "Dinh dang anh khong hop le. Chi ho tro JPG, PNG, WEBP." });

            var avatarDir = Path.Combine(_env.ContentRootPath, "Data", "avatars", id);
            if (!Directory.Exists(avatarDir))
                Directory.CreateDirectory(avatarDir);

            foreach (var old in Directory.GetFiles(avatarDir))
            {
                try { System.IO.File.Delete(old); } catch { }
            }

            var fileName = $"{Guid.NewGuid():N}{ext}";
            var filePath = Path.Combine(avatarDir, fileName);

            await using (var stream = new FileStream(filePath, FileMode.Create))
            {
                await avatar.CopyToAsync(stream);
            }

            var avatarPath = $"/Data/avatars/{id}/{fileName}";
            var avatarUrl = $"{Request.Scheme}://{Request.Host}{avatarPath}";

            // Use relative path in DB to avoid potential truncation by long host names.
            user.Avatar = avatarPath;
            await _context.SaveChangesAsync();

            return Ok(new
            {
                avatar = avatarPath,
                avatarUrl,
                message = "Cap nhat avatar thanh cong."
            });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new
            {
                message = "Upload avatar that bai.",
                detail = ex.InnerException?.Message ?? ex.Message
            });
        }
    }

    public class UpdateUserRequest
    {
        public string? FullName { get; set; }
        public string? Email { get; set; }
        public string? Password { get; set; }
        public string? Phone { get; set; }
        public string? Avatar { get; set; }
        public string? Gender { get; set; }
        public string? Dob { get; set; }
        public bool? IsActive { get; set; }
        public int? RewardPoints { get; set; }
        public string? MembershipTier { get; set; }
    }
}

