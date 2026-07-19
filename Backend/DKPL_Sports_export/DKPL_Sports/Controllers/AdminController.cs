using Microsoft.AspNetCore.Mvc;

namespace DKPL_Sports.Controllers
{
    public class AdminController : Controller
    {
        [HttpGet("/Admin/Login")]
        public IActionResult Login()
        {
            return View("~/Views/Admin/Auth/Login.cshtml");
        }
    }

    [Route("Admin/DoiTra")]
    public class DoiTraAdminController : Controller
    {
        [HttpGet("")]
        [HttpGet("Index")]
        public IActionResult Index() => View("~/Views/Admin/DoiTra/Index.cshtml");
    }
}
