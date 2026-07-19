import 'dart:async';
import 'package:signalr_netcore/signalr_client.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../core/constants/api_config.dart';
import 'secure_storage_service.dart';

class SignalRNotificationService {
  SignalRNotificationService._();
  static final SignalRNotificationService instance =
      SignalRNotificationService._();

  HubConnection? _hubConnection;
  final _localNotificationsPlugin = FlutterLocalNotificationsPlugin();

  // Tạo một luồng (Stream) để HomePage có thể lắng nghe và tự tăng số thông báo
  final _notificationController =
      StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get onNewNotification =>
      _notificationController.stream;

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    // Khởi tạo cài đặt cho Local Notification (Sử dụng chính icon app)
    const androidInit = AndroidInitializationSettings('@mipmap/launcher_icon');
    const iosInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
    );
    await _localNotificationsPlugin.initialize(initSettings);

    _isInitialized = true;
    await startConnection();
  }

  Future<void> startConnection() async {
    final token = await SecureStorageService.instance.getAccessToken();
    if (token == null) return;

    // TODO: Sửa endpoint '/hubs/notification' thành đường dẫn chính xác trên BE của bạn
    final url = '${ApiConfig.baseUrl}/hubs/notification';

    _hubConnection = HubConnectionBuilder()
        .withUrl(
          url,
          options: HttpConnectionOptions(accessTokenFactory: () async => token),
        )
        .withAutomaticReconnect()
        .build();

    // TODO: Đổi 'ReceiveNotification' thành tên method mà Backend gửi xuống
    _hubConnection?.on('ReceiveNotification', _handleNewNotification);

    try {
      if (_hubConnection?.state != HubConnectionState.Connected) {
        await _hubConnection?.start();
        print('Lắng nghe thông báo SignalR thành công');
      }
    } catch (e) {
      print('Lỗi SignalR: $e');
    }
  }

  void _handleNewNotification(List<dynamic>? args) {
    if (args != null && args.isNotEmpty) {
      // Giả sử BE truyền vào 2 tham số: args[0] = tiêu đề, args[1] = nội dung
      final title = args[0].toString();
      final message = args.length > 1
          ? args[1].toString()
          : 'Bạn có cập nhật đơn hàng mới';

      // Phát dữ liệu ra để HomePage có thể cập nhật icon chuông
      _notificationController.add({'title': title, 'message': message});

      // Đẩy Pop-up thông báo hệ thống ra ngoài màn hình đt
      _showSystemNotification(title, message);
    }
  }

  Future<void> _showSystemNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'order_status_channel',
      'Trạng thái đơn hàng',
      importance: Importance.max,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotificationsPlugin.show(
      DateTime.now().millisecond,
      title,
      body,
      details,
    );
  }

  void stopConnection() {
    _hubConnection?.stop();
  }
}
