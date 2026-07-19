# DKPL Sports - Fashion E-commerce

DKPL Sports là hệ thống thương mại điện tử chuyên bán quần áo và phụ kiện thể thao. Dự án gồm ứng dụng mua sắm đa nền tảng dành cho khách hàng và hệ thống API/trang quản trị dành cho cửa hàng.

## Tính năng nổi bật

- Đăng ký, đăng nhập, quên mật khẩu và xác thực bằng JWT.
- Xem, tìm kiếm và phân loại sản phẩm theo môn thể thao, thương hiệu, chất liệu và kiểu dáng.
- Quản lý giỏ hàng, sản phẩm yêu thích, địa chỉ nhận hàng và voucher.
- Đặt hàng, theo dõi trạng thái đơn và hỗ trợ thanh toán VNPay/MoMo.
- Đánh giá sản phẩm, yêu cầu đổi trả và nhận thông báo thời gian thực.
- Chat hỗ trợ khách hàng qua SignalR.
- Trang quản trị sản phẩm, đơn hàng, kho, chương trình khuyến mãi và chăm sóc khách hàng.

## Công nghệ sử dụng

- **Frontend:** Flutter/Dart, hỗ trợ Android, iOS, Web, Windows và macOS.
- **Backend:** ASP.NET Core 8, Entity Framework Core, REST API, SignalR, Swagger.
- **Cơ sở dữ liệu:** Microsoft SQL Server.
- **Bảo mật:** JWT, BCrypt và Flutter Secure Storage.

## Cấu trúc dự án

```text
FashionStore/
├── Frontend/dkpl_sports/          # Ứng dụng Flutter cho khách hàng
└── Backend/DKPL_Sports_export/    # API và trang quản trị ASP.NET Core
```

## Yêu cầu môi trường

- Flutter SDK tương thích Dart `^3.10.7`.
- .NET SDK 8.0.
- Microsoft SQL Server.

## Cài đặt và chạy dự án

### 1. Backend

Thiết lập các biến môi trường sau (dùng cú pháp `__` cho cấu hình lồng nhau của ASP.NET Core):

```powershell
$env:ConnectionStrings__DefaultConnection="Server=localhost;Database=DB_Dkpl_Sports;User Id=sa;Password=<your-password>;TrustServerCertificate=True"
$env:Jwt__Key="<your-secret-key-at-least-32-characters>"
$env:Mail__Username="<your-email>"
$env:Mail__Password="<your-app-password>"
```

Sau đó chạy:

```powershell
cd Backend/DKPL_Sports_export/DKPL_Sports
dotnet restore
dotnet run
```

Swagger được bật trong môi trường Development tại `/swagger`.

### 2. Frontend

Cập nhật địa chỉ API trong `Frontend/dkpl_sports/lib/core/constants/api_config.dart` cho phù hợp với máy chạy backend, rồi chạy:

```powershell
cd Frontend/dkpl_sports
flutter pub get
flutter run
```

## Lưu ý bảo mật

Không commit chuỗi kết nối, khóa JWT, mật khẩu email hoặc thông tin bí mật lên repository. Hãy truyền các giá trị này qua biến môi trường hoặc secret manager khi triển khai.

## Tác giả

[khoa21112004-web](https://github.com/khoa21112004-web)
