using DKPL_Sports.Dtos;
using DKPL_Sports.Models;
using DKPL_Sports.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using System.Net.Mail;
using System.Security.Cryptography;
using System.Text.RegularExpressions;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController : ControllerBase
{
    private readonly DbDkplSportContext _context;
    private readonly JwtService _jwt;
    private readonly IConfiguration _config;
    private readonly EmailService _emailService;
    private readonly IMemoryCache _cache;

    public AuthController(
        DbDkplSportContext context,
        JwtService jwt,
        IConfiguration config,
        EmailService emailService,
        IMemoryCache cache)
    {
        _context = context;
        _jwt = jwt;
        _config = config;
        _emailService = emailService;
        _cache = cache;
    }

    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginRequest request)
    {
        var email = request.Email.Trim().ToLower();
        var user = await _context.Users.FirstOrDefaultAsync(u => u.Email != null && u.Email.ToLower() == email);

        if (user == null)
            return Unauthorized(new { success = false, message = "Email hoặc mật khẩu không chính xác" });

        // Backward compat: nếu chưa có hash, kiểm tra plaintext rồi tự migrate
        if (string.IsNullOrEmpty(user.PasswordHash))
        {
            if (user.Password != request.Password)
                return Unauthorized(new { success = false, message = "Email hoặc mật khẩu không chính xác" });
            user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.Password);
            await _context.SaveChangesAsync();
        }
        else
        {
            if (!BCrypt.Net.BCrypt.Verify(request.Password, user.PasswordHash))
                return Unauthorized(new { success = false, message = "Email hoặc mật khẩu không chính xác" });
        }

        if (user.IsActive == false)
            return BadRequest(new { success = false, message = "Tài khoản đã bị khóa" });

        var (accessToken, refreshToken) = await IssueTokens(user.Id, "customer");

        return Ok(new
        {
            success = true,
            message = "Đăng nhập thành công",
            accessToken,
            refreshToken,
            user = new UserDto(user)
        });
    }

    [HttpPost("register")]
    public async Task<IActionResult> Register([FromBody] RegisterRequest request)
    {
        var email = request.Email.Trim().ToLower();
        if (!IsValidEmail(email))
            return BadRequest(new { success = false, message = "Email không đúng định dạng" });

        var phone = request.Phone.Trim();
        if (!Regex.IsMatch(phone, @"^\d{10}$"))
            return BadRequest(new { success = false, message = "SĐT không hợp lệ" });

        var existed = await _context.Users.AnyAsync(u => u.Email != null && u.Email.ToLower() == email);
        if (existed)
            return Conflict(new { success = false, message = "Email đã được sử dụng" });

        var user = new User
        {
            Id = Guid.NewGuid().ToString("N"),
            FullName = request.FullName,
            Email = email,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.Password),
            Phone = phone,
            Avatar = "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRD0Y5uEmFetc0Xb25SAiiO4ZwYE8g7r8HBug&s",
            Gender = "",
            IsActive = true,
            RewardPoints = 0,
            MembershipTier = "bronze",
            CreatedAt = DateTime.Now,
        };

        _context.Users.Add(user);
        await _context.SaveChangesAsync();

        var (accessToken, refreshToken) = await IssueTokens(user.Id, "customer");

        return Ok(new
        {
            success = true,
            message = "Đăng ký thành công",
            accessToken,
            refreshToken,
            user = new UserDto(user)
        });
    }

    [HttpPost("refresh")]
    public async Task<IActionResult> Refresh([FromBody] RefreshRequest request)
    {
        var stored = await _context.RefreshTokens
            .Include(t => t.User)
            .FirstOrDefaultAsync(t => t.Token == request.RefreshToken);

        if (stored == null || !stored.IsActive)
            return Unauthorized(new { success = false, message = "Refresh token không hợp lệ hoặc đã hết hạn" });

        var principal = _jwt.ValidateToken(request.AccessToken);
        if (principal == null)
            return Unauthorized(new { success = false, message = "Access token không hợp lệ" });

        // Thu hồi token cũ và cấp mới
        stored.RevokedAt = DateTime.Now;
        var newRefreshToken = _jwt.GenerateRefreshToken();
        stored.ReplacedByToken = newRefreshToken;

        var expireDays = int.Parse(_config["Jwt:RefreshExpireDays"] ?? "14");
        _context.RefreshTokens.Add(new RefreshToken
        {
            Id = Guid.NewGuid().ToString("N"),
            UserId = stored.UserId,
            Token = newRefreshToken,
            ExpiresAt = DateTime.Now.AddDays(expireDays),
        });
        await _context.SaveChangesAsync();

        var newAccessToken = _jwt.GenerateAccessToken(stored.UserId, "customer");

        return Ok(new
        {
            success = true,
            accessToken = newAccessToken,
            refreshToken = newRefreshToken
        });
    }

    [HttpPost("logout")]
    public async Task<IActionResult> Logout([FromBody] LogoutRequest? request)
    {
        if (!string.IsNullOrEmpty(request?.RefreshToken))
        {
            var token = await _context.RefreshTokens.FirstOrDefaultAsync(t => t.Token == request.RefreshToken);
            if (token != null)
            {
                token.RevokedAt = DateTime.Now;
                await _context.SaveChangesAsync();
            }
        }
        return Ok(new { success = true, message = "Đăng xuất thành công" });
    }

    [HttpPost("forgot-password")]
    public async Task<IActionResult> ForgotPassword([FromBody] ForgotPasswordRequest request)
    {
        var email = request.Email.Trim().ToLower();
        if (string.IsNullOrWhiteSpace(email))
            return BadRequest(new { success = false, message = "Vui lòng nhập email." });

        var user = await _context.Users.FirstOrDefaultAsync(u =>
            u.Email != null && u.Email.ToLower() == email);

        if (user == null)
            return BadRequest(new { success = false, message = "Email không tồn tại trong hệ thống." });

        if (user.IsActive == false)
            return BadRequest(new { success = false, message = "Tài khoản đã bị khóa." });

        var code = RandomNumberGenerator.GetInt32(100000, 999999).ToString();
        _cache.Set(ResetPasswordCacheKey(email), code, TimeSpan.FromMinutes(10));

        try
        {
            await _emailService.SendPasswordResetCodeAsync(email, code);
        }
        catch (InvalidOperationException ex)
        {
            _cache.Remove(ResetPasswordCacheKey(email));
            return BadRequest(new { success = false, message = ex.Message });
        }
        catch
        {
            _cache.Remove(ResetPasswordCacheKey(email));
            return StatusCode(500, new
            {
                success = false,
                message = "Không gửi được mã xác nhận. Vui lòng kiểm tra Gmail App Password và cấu hình SMTP."
            });
        }

        return Ok(new
        {
            success = true,
            message = "Mã xác nhận đã được gửi đến email của bạn. Mã có hiệu lực trong 10 phút."
        });
    }

    [HttpPost("verify-reset-code")]
    public IActionResult VerifyResetCode([FromBody] VerifyResetCodeRequest request)
    {
        var email = request.Email.Trim().ToLower();
        var code = request.Code.Trim();

        if (!IsValidResetCode(email, code))
            return BadRequest(new { success = false, message = "Mã xác nhận không đúng hoặc đã hết hạn." });

        return Ok(new { success = true, message = "Mã xác nhận hợp lệ." });
    }

    [HttpPost("reset-password")]
    public async Task<IActionResult> ResetPassword([FromBody] ResetPasswordRequest request)
    {
        var email = request.Email.Trim().ToLower();
        var code = request.Code.Trim();
        var newPassword = request.NewPassword.Trim();

        if (newPassword.Length < 6)
            return BadRequest(new { success = false, message = "Mật khẩu mới phải có ít nhất 6 ký tự." });

        if (!IsValidResetCode(email, code))
            return BadRequest(new { success = false, message = "Mã xác nhận không đúng hoặc đã hết hạn." });

        var user = await _context.Users.FirstOrDefaultAsync(u =>
            u.Email != null && u.Email.ToLower() == email);

        if (user == null)
            return BadRequest(new { success = false, message = "Email không tồn tại trong hệ thống." });

        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(newPassword);
        user.Password = null;
        _cache.Remove(ResetPasswordCacheKey(email));
        await _context.SaveChangesAsync();

        return Ok(new { success = true, message = "Đặt lại mật khẩu thành công. Vui lòng đăng nhập lại." });
    }

    [HttpPost("staff-login")]
    public async Task<IActionResult> StaffLogin([FromBody] LoginRequest request)
    {
        var email = request.Email.Trim().ToLower();
        var staff = await _context.Staff
            .Where(s => s.Email != null && s.Email.ToLower() == email)
            .Select(s => new Staff
            {
                Id = s.Id,
                FullName = s.FullName,
                Email = s.Email,
                Password = s.Password,
                Phone = s.Phone,
                Address = s.Address,
                Cccd = s.Cccd,
                RoleId = s.RoleId,
                CreatedAt = s.CreatedAt,
                Role = s.Role == null ? null : new Role
                {
                    Id = s.Role.Id,
                    Name = s.Role.Name
                }
            })
            .FirstOrDefaultAsync();

        if (staff == null)
            return Unauthorized(new { success = false, message = "Email hoặc mật khẩu không chính xác" });

        if (string.IsNullOrEmpty(staff.PasswordHash))
        {
            if (staff.Password?.Trim() != request.Password.Trim())
                return Unauthorized(new { success = false, message = "Email hoặc mật khẩu không chính xác" });
            staff.PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.Password.Trim());
            await _context.SaveChangesAsync();
        }
        else
        {
            if (!BCrypt.Net.BCrypt.Verify(request.Password.Trim(), staff.PasswordHash))
                return Unauthorized(new { success = false, message = "Email hoặc mật khẩu không chính xác" });
        }

        var role = staff.Role?.Name?.ToLower() ?? "staff";
        var accessToken = _jwt.GenerateAccessToken(staff.Id, role);
        var refreshToken = _jwt.GenerateRefreshToken();

        return Ok(new
        {
            success = true,
            message = "Đăng nhập thành công",
            accessToken,
            refreshToken,
            user = new StaffDto(staff)
        });
    }

    [HttpPost("staff-reset-password")]
    public async Task<IActionResult> StaffResetPassword([FromBody] StaffResetPasswordRequest request)
    {
        var email = request.Email.Trim().ToLower();
        var staff = await _context.Staff.FirstOrDefaultAsync(s =>
            s.Email != null && s.Email.ToLower() == email && s.Phone == request.Phone.Trim());

        if (staff == null)
            return BadRequest(new { success = false, message = "Email hoặc Số điện thoại xác minh không chính xác." });

        staff.PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.NewPassword.Trim());
        staff.Password = null;
        await _context.SaveChangesAsync();

        return Ok(new { success = true, message = "Đặt lại mật khẩu thành công. Vui lòng đăng nhập lại!" });
    }

    private async Task<(string accessToken, string refreshToken)> IssueTokens(string userId, string role)
    {
        var accessToken = _jwt.GenerateAccessToken(userId, role);
        var refreshToken = _jwt.GenerateRefreshToken();
        var expireDays = int.Parse(_config["Jwt:RefreshExpireDays"] ?? "14");

        _context.RefreshTokens.Add(new RefreshToken
        {
            Id = Guid.NewGuid().ToString("N"),
            UserId = userId,
            Token = refreshToken,
            ExpiresAt = DateTime.Now.AddDays(expireDays),
        });
        await _context.SaveChangesAsync();

        return (accessToken, refreshToken);
    }

    private static string ResetPasswordCacheKey(string email) => $"reset-password:{email}";

    private static bool IsValidEmail(string email)
    {
        if (string.IsNullOrWhiteSpace(email)) return false;
        try
        {
            var address = new MailAddress(email);
            return address.Address.Equals(email, StringComparison.OrdinalIgnoreCase) &&
                   email.Contains('.') &&
                   !email.Contains(' ');
        }
        catch
        {
            return false;
        }
    }

    private bool IsValidResetCode(string email, string code)
    {
        return !string.IsNullOrWhiteSpace(email) &&
               !string.IsNullOrWhiteSpace(code) &&
               _cache.TryGetValue(ResetPasswordCacheKey(email), out string? storedCode) &&
               storedCode == code;
    }

    public class LoginRequest
    {
        public string Email { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
    }

    public class RegisterRequest
    {
        public string FullName { get; set; } = string.Empty;
        public string Email { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
        public string Phone { get; set; } = string.Empty;
    }

    public class RefreshRequest
    {
        public string AccessToken { get; set; } = string.Empty;
        public string RefreshToken { get; set; } = string.Empty;
    }

    public class LogoutRequest
    {
        public string? RefreshToken { get; set; }
    }

    public class ForgotPasswordRequest
    {
        public string Email { get; set; } = string.Empty;
    }

    public class VerifyResetCodeRequest
    {
        public string Email { get; set; } = string.Empty;
        public string Code { get; set; } = string.Empty;
    }

    public class ResetPasswordRequest
    {
        public string Email { get; set; } = string.Empty;
        public string Code { get; set; } = string.Empty;
        public string NewPassword { get; set; } = string.Empty;
    }

    public class StaffResetPasswordRequest
    {
        public string Email { get; set; } = string.Empty;
        public string Phone { get; set; } = string.Empty;
        public string NewPassword { get; set; } = string.Empty;
    }
}
