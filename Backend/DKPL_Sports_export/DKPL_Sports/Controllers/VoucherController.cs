using DKPL_Sports.Models;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System;
using System.Linq;
using System.Threading.Tasks;

namespace DKPL_Sports.Controllers
{
    [Route("api/[controller]")]
    [ApiController]
    public class VoucherController : Controller
    {
        private readonly DbDkplSportContext _context;

        public VoucherController(DbDkplSportContext context)
        {
            _context = context;
        }

        [HttpGet("/Admin/Voucher")] // THÊM DẤU / Ở ĐẦU ĐỂ GHI ĐÈ ROUTE API
        public ActionResult Index()
        {
            return View("~/Views/Admin/Voucher/Index.cshtml");
        }

        // 1. API cho Flutter (Lấy danh sách các Voucher đang hoạt động)
        [HttpGet]
        public async Task<IActionResult> GetVouchers()
        {
            try
            {
                var vouchers = await _context.Vouchers
                    .Where(v => v.IsActive == true && (v.UsageLimit == null || v.UsedCount < v.UsageLimit))
                    .ToListAsync();

                var result = vouchers.Select(v => new {
                        v.Id,
                        v.Code,
                        Discount = NormalizeDiscountForResponse(v.Discount),
                        v.MinOrder,
                        v.MaxDiscount,
                        v.UsageLimit,
                        v.UsedCount
                    });

                return Ok(new { success = true, data = result });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { success = false, message = "Lỗi server: " + ex.Message });
            }
        }

        [HttpGet("all")]
        public async Task<IActionResult> GetAllVouchers()
        {
            try
            {
                // Lấy toàn bộ danh sách, sắp xếp cái mới nhất lên đầu
                var vouchers = await _context.Vouchers
                    .OrderByDescending(v => v.Id)
                    .ToListAsync();
                var result = vouchers.Select(v => new {
                    v.Id,
                    v.Code,
                    Discount = NormalizeDiscountForResponse(v.Discount),
                    v.MinOrder,
                    v.MaxDiscount,
                    v.UsageLimit,
                    v.UsedCount,
                    v.IsActive
                });
                return Ok(new { success = true, data = result });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { success = false, message = ex.Message });
            }
        }

        // 2. API cho Web Admin (Tạo mới Voucher)
        [HttpPost]
        public async Task<IActionResult> CreateVoucher([FromBody] Voucher model)
        {
            try
            {
                if (string.IsNullOrEmpty(model.Code))
                    return BadRequest(new { success = false, message = "Mã không được để trống" });

                var exists = await _context.Vouchers.AnyAsync(v => v.Code == model.Code);
                if (exists)
                    return BadRequest(new { success = false, message = "Mã này đã tồn tại" });

                // Gán ID mới vì DB yêu cầu Id không null
                model.Id = Guid.NewGuid().ToString();
                model.Discount = NormalizeDiscountForStorage(model.Discount);

                // Đảm bảo các giá trị số không bị null nếu DB không cho phép
                model.UsedCount = 0;
                model.IsActive = model.IsActive ?? true;

                _context.Vouchers.Add(model);
                await _context.SaveChangesAsync();

                return Ok(new { success = true });
            }
            catch (Exception ex)
            {
                // Trả về lỗi chi tiết để bạn dễ sửa
                return BadRequest(new { success = false, message = ex.InnerException?.Message ?? ex.Message });
            }
        }

        private static double? NormalizeDiscountForResponse(double? discount)
        {
            if (discount is > 0 and < 1)
            {
                return discount * 100;
            }

            return discount;
        }

        private static double? NormalizeDiscountForStorage(double? discount)
        {
            if (discount is > 0 and < 1)
            {
                return discount * 100;
            }

            return discount;
        }
    }
}
