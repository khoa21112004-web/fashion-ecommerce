using System.Security.Claims;
using System.Text;
using System.Security.Cryptography;
using DKPL_Sports.Models;
using DKPL_Sports.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DKPL_Sports.Controllers;

[ApiController]
[Route("api/payments")]
public class PaymentsController : ControllerBase
{
    private readonly DbDkplSportContext _context;
    private readonly IConfiguration _config;

    public PaymentsController(DbDkplSportContext context, IConfiguration config)
    {
        _context = context;
        _config = config;
    }

    // POST /api/payments/create
    [HttpPost("create")]
    [Authorize]
    public async Task<IActionResult> Create([FromBody] CreatePaymentRequest req)
    {
        var userId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        var order = await _context.Orders.FindAsync(req.OrderId);

        if (order == null || order.UserId != userId)
            return NotFound(ApiResult<string>.Fail("Không tìm thấy đơn hàng"));

        var existing = await _context.Payments.FirstOrDefaultAsync(p => p.OrderId == req.OrderId && p.Status == "pending");
        if (existing != null)
            return Ok(ApiResult<object>.Ok(new { paymentId = existing.Id, paymentUrl = (string?)null, provider = existing.Provider }));

        var payment = new Payment
        {
            Id = Guid.NewGuid().ToString("N"),
            OrderId = req.OrderId,
            Provider = req.Provider?.ToLower() ?? "cod",
            Status = "pending",
            Amount = (decimal)(order.Total ?? 0),
            CreatedAt = DateTime.Now,
        };

        string? paymentUrl = null;

        if (payment.Provider == "cod")
        {
            payment.Status = "success";
            order.PaymentMethod = "COD";
        }
        // VNPay hoặc MoMo: tạo URL redirect
        else if (payment.Provider == "vnpay")
        {
            paymentUrl = BuildVnpayUrl(payment, req.ReturnUrl);
        }
        else if (payment.Provider == "momo")
        {
            paymentUrl = BuildMomoUrl(payment, req.ReturnUrl);
        }

        _context.Payments.Add(payment);
        await _context.SaveChangesAsync();

        return Ok(ApiResult<object>.Ok(new { paymentId = payment.Id, paymentUrl, provider = payment.Provider }));
    }

    // GET /api/payments/callback/vnpay  (VNPay redirect sau thanh toán)
    [HttpGet("callback/vnpay")]
    public async Task<IActionResult> VnpayCallback([FromQuery] Dictionary<string, string> queryParams)
    {
        var vnpTxnRef = queryParams.GetValueOrDefault("vnp_TxnRef", "");
        var vnpResponseCode = queryParams.GetValueOrDefault("vnp_ResponseCode", "");

        var payment = await _context.Payments.FirstOrDefaultAsync(p => p.Id == vnpTxnRef);
        if (payment == null)
            return BadRequest("Không tìm thấy giao dịch");

        payment.Status = vnpResponseCode == "00" ? "success" : "failed";
        payment.TransactionId = queryParams.GetValueOrDefault("vnp_TransactionNo");
        payment.RawResponse = System.Text.Json.JsonSerializer.Serialize(queryParams);
        payment.UpdatedAt = DateTime.Now;

        if (payment.Status == "success")
        {
            var order = await _context.Orders.FindAsync(payment.OrderId);
            if (order != null) order.PaymentMethod = "VNPay";
        }

        await _context.SaveChangesAsync();
        return Redirect($"/payment-result?success={payment.Status == "success"}");
    }

    // GET /api/payments/callback/momo
    [HttpGet("callback/momo")]
    public async Task<IActionResult> MomoCallback([FromQuery] Dictionary<string, string> queryParams)
    {
        var orderId = queryParams.GetValueOrDefault("orderId", "");
        var resultCode = queryParams.GetValueOrDefault("resultCode", "99");

        var payment = await _context.Payments.FirstOrDefaultAsync(p => p.Id == orderId);
        if (payment == null)
            return BadRequest("Không tìm thấy giao dịch");

        payment.Status = resultCode == "0" ? "success" : "failed";
        payment.TransactionId = queryParams.GetValueOrDefault("transId");
        payment.RawResponse = System.Text.Json.JsonSerializer.Serialize(queryParams);
        payment.UpdatedAt = DateTime.Now;

        if (payment.Status == "success")
        {
            var order = await _context.Orders.FindAsync(payment.OrderId);
            if (order != null) order.PaymentMethod = "MoMo";
        }

        await _context.SaveChangesAsync();
        return Redirect($"/payment-result?success={payment.Status == "success"}");
    }

    // GET /api/payments/{paymentId}/status
    [HttpGet("{paymentId}/status")]
    [Authorize]
    public async Task<IActionResult> GetStatus(string paymentId)
    {
        var payment = await _context.Payments.FindAsync(paymentId);
        if (payment == null)
            return NotFound(ApiResult<string>.Fail("Không tìm thấy thanh toán"));

        return Ok(ApiResult<object>.Ok(new { payment.Id, payment.Status, payment.Provider, payment.Amount, payment.UpdatedAt }));
    }

    private string BuildVnpayUrl(Payment payment, string? returnUrl)
    {
        var vnpUrl = _config["VNPay:Url"] ?? "https://sandbox.vnpayment.vn/paymentv2/vpcpay.html";
        var tmnCode = _config["VNPay:TmnCode"] ?? "DKPL0001";
        var hashSecret = _config["VNPay:HashSecret"] ?? "DKPLSECRET";

        var now = DateTime.Now;
        var expiry = now.AddMinutes(15);
        var amount = (long)(payment.Amount * 100);

        var queryDict = new SortedDictionary<string, string>
        {
            ["vnp_Version"] = "2.1.0",
            ["vnp_Command"] = "pay",
            ["vnp_TmnCode"] = tmnCode,
            ["vnp_Amount"] = amount.ToString(),
            ["vnp_CurrCode"] = "VND",
            ["vnp_TxnRef"] = payment.Id,
            ["vnp_OrderInfo"] = $"Thanh toan don hang {payment.OrderId}",
            ["vnp_OrderType"] = "other",
            ["vnp_Locale"] = "vn",
            ["vnp_ReturnUrl"] = returnUrl ?? $"{Request.Scheme}://{Request.Host}/api/payments/callback/vnpay",
            ["vnp_IpAddr"] = HttpContext.Connection.RemoteIpAddress?.ToString() ?? "127.0.0.1",
            ["vnp_CreateDate"] = now.ToString("yyyyMMddHHmmss"),
            ["vnp_ExpireDate"] = expiry.ToString("yyyyMMddHHmmss"),
        };

        var query = string.Join("&", queryDict.Select(kv => $"{kv.Key}={Uri.EscapeDataString(kv.Value)}"));
        var rawData = string.Join("&", queryDict.Select(kv => $"{kv.Key}={kv.Value}"));

        using var hmac = new HMACSHA512(Encoding.UTF8.GetBytes(hashSecret));
        var hash = BitConverter.ToString(hmac.ComputeHash(Encoding.UTF8.GetBytes(rawData))).Replace("-", "").ToLower();

        return $"{vnpUrl}?{query}&vnp_SecureHash={hash}";
    }

    private string BuildMomoUrl(Payment payment, string? returnUrl)
    {
        // Placeholder — tích hợp MoMo API thực tế cần accessKey + secretKey từ config
        var endpoint = _config["MoMo:Endpoint"] ?? "https://test-payment.momo.vn/v2/gateway/api/create";
        return $"{endpoint}?orderId={payment.Id}&amount={payment.Amount}";
    }

    public class CreatePaymentRequest
    {
        public string OrderId { get; set; } = string.Empty;
        public string? Provider { get; set; }
        public string? ReturnUrl { get; set; }
    }
}
