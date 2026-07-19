using MailKit.Net.Smtp;
using MailKit.Security;
using MimeKit;

namespace DKPL_Sports.Services;

public class EmailService
{
    private readonly IConfiguration _config;

    public EmailService(IConfiguration config)
    {
        _config = config;
    }

    public async Task SendPasswordResetCodeAsync(string toEmail, string code)
    {
        var host = _config["Mail:SmtpHost"]?.Trim();
        var username = _config["Mail:Username"]?.Trim();
        var password = _config["Mail:Password"]?.Replace(" ", "").Trim();
        var fromEmail = (_config["Mail:FromEmail"] ?? username)?.Trim();
        var fromName = _config["Mail:FromName"]?.Trim() ?? "DKPL Sports";
        var port = int.TryParse(_config["Mail:SmtpPort"], out var parsedPort) ? parsedPort : 587;

        if (string.IsNullOrWhiteSpace(host) ||
            string.IsNullOrWhiteSpace(username) ||
            string.IsNullOrWhiteSpace(password) ||
            string.IsNullOrWhiteSpace(fromEmail))
        {
            throw new InvalidOperationException("Chưa cấu hình SMTP trong appsettings.json.");
        }

        var message = new MimeMessage();
        message.From.Add(new MailboxAddress(fromName, fromEmail));
        message.To.Add(MailboxAddress.Parse(toEmail));
        message.Subject = "Mã xác nhận đặt lại mật khẩu DKPL Sports";
        message.Body = new BodyBuilder
        {
            HtmlBody = $"""
                <div style="font-family:Arial,sans-serif;line-height:1.6;color:#222">
                    <h2>Đặt lại mật khẩu DKPL Sports</h2>
                    <p>Mã xác nhận của bạn là:</p>
                    <p style="font-size:28px;font-weight:700;letter-spacing:6px;color:#1565C0">{code}</p>
                    <p>Mã có hiệu lực trong 10 phút. Nếu bạn không yêu cầu đặt lại mật khẩu, hãy bỏ qua email này.</p>
                </div>
                """,
            TextBody = $"Mã xác nhận đặt lại mật khẩu DKPL Sports của bạn là: {code}. Mã có hiệu lực trong 10 phút."
        }.ToMessageBody();

        using var client = new SmtpClient();
        var socketOptions = port == 465
            ? SecureSocketOptions.SslOnConnect
            : SecureSocketOptions.StartTls;

        await client.ConnectAsync(host, port, socketOptions);
        await client.AuthenticateAsync(username, password);
        await client.SendAsync(message);
        await client.DisconnectAsync(true);
    }
}
