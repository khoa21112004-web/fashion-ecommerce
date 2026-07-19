import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:signalr_netcore/signalr_client.dart';

import '../core/constants/api_config.dart';
import '../models/chat_message_model.dart';
import 'api_client.dart';
import 'notification_service.dart';
import 'secure_storage_service.dart';

Map<String, dynamic> _toStringMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return raw.map((k, v) => MapEntry(k.toString(), v));
  return {};
}

class ChatService {
  ChatService._();
  static final ChatService instance = ChatService._();

  static const _networkTimeout = Duration(seconds: 20);

  HubConnection? _connection;
  Future<bool>? _pendingConnect;

  final _messageController = StreamController<ChatMessage>.broadcast();
  final _typingController =
      StreamController<({String userId, bool isTyping})>.broadcast();
  final _readController = StreamController<String>.broadcast();
  final _conversationEndedController = StreamController<String>.broadcast();
  final _onlineController =
      StreamController<({String userId, bool online})>.broadcast();
  final _notifController = StreamController<ChatMessage>.broadcast();
  final _notifGeneralController = StreamController<AppNotification>.broadcast();

  Stream<ChatMessage> get onMessage => _messageController.stream;
  Stream<({String userId, bool isTyping})> get onTyping =>
      _typingController.stream;
  Stream<String> get onMessagesRead => _readController.stream;
  Stream<String> get onConversationEnded => _conversationEndedController.stream;
  Stream<({String userId, bool online})> get onOnlineStatus =>
      _onlineController.stream;
  Stream<ChatMessage> get onNewMessageAlert => _notifController.stream;
  Stream<AppNotification> get onNewNotification =>
      _notifGeneralController.stream;

  bool isChatScreenActive = false;
  bool isAppActive = true;

  bool get isConnected => _connection?.state == HubConnectionState.Connected;

  Future<bool> connect() async {
    if (isConnected) return true;
    return _pendingConnect ??= _doConnect().whenComplete(
      () => _pendingConnect = null,
    );
  }

  Future<bool> _doConnect() async {
    final token = await SecureStorageService.instance.getAccessToken();
    if (token == null || token.isEmpty) return false;

    final old = _connection;
    _connection = null;
    try {
      await old?.stop();
    } catch (_) {}

    try {
      final hubUrl = '${ApiConfig.baseUrl}/chatHub?access_token=$token';
      final conn = HubConnectionBuilder()
          .withUrl(
            hubUrl,
            options: HttpConnectionOptions(
              accessTokenFactory: () async =>
                  await SecureStorageService.instance.getAccessToken() ?? '',
              skipNegotiation: false,
            ),
          )
          .withAutomaticReconnect(retryDelays: [0, 2000, 5000, 10000, 30000])
          .build();

      conn.on('ReceiveMessage', (args) {
        if (args == null || args.isEmpty) return;
        try {
          final data = args[0];
          final json = _toStringMap(data);
          final msg = ChatMessage.fromJson(json);

          _messageController.add(msg);
          if (msg.isFromStaff && !isChatScreenActive) {
            _notifController.add(msg);
            if (!isAppActive) {
              NotificationService.instance.showNotification(
                id: Random().nextInt(100000),
                title: 'Tin nhan tu nhan vien',
                body: msg.content,
                payload: 'chat',
              );
            }
          }
        } catch (_) {}
      });

      conn.on('Typing', (args) {
        if (args == null || args.length < 2) return;
        _typingController.add((
          userId: args[0]?.toString() ?? '',
          isTyping: args[1] == true,
        ));
      });

      conn.on('MessagesRead', (args) {
        if (args == null || args.isEmpty || args[0] == null) return;
        _readController.add(args[0].toString());
      });

      conn.on('ConversationEnded', (args) {
        if (args == null || args.isEmpty || args[0] == null) return;
        _conversationEndedController.add(args[0].toString());
      });

      conn.on('UserOnline', (args) {
        if (args == null || args.isEmpty || args[0] == null) return;
        _onlineController.add((userId: args[0].toString(), online: true));
      });

      conn.on('UserOffline', (args) {
        if (args == null || args.isEmpty || args[0] == null) return;
        _onlineController.add((userId: args[0].toString(), online: false));
      });

      conn.on('ReceiveNotification', (args) {
        if (args == null || args.isEmpty || args[0] == null) return;
        try {
          final data = _toStringMap(args[0]);
          if (data.isEmpty) return;
          final notif = AppNotification.fromJson(data);
          _notifGeneralController.add(notif);
          NotificationService.instance.showNotification(
            id: Random().nextInt(100000),
            title: notif.title,
            body: notif.body,
            payload: notif.type,
          );
        } catch (_) {}
      });

      await conn.start()!.timeout(_networkTimeout);
      _connection = conn;
      return true;
    } catch (e) {
      debugPrint('Chat SignalR connect failed: $e');
      _connection = null;
      return false;
    }
  }

  Future<void> disconnect() async {
    _pendingConnect = null;
    final conn = _connection;
    _connection = null;
    try {
      await conn?.stop();
    } catch (_) {}
  }

  Future<ChatMessage?> sendMessage(
    String message,
    String conversationId, {
    String messageType = 'text',
  }) async {
    final normalizedType = messageType.trim().toLowerCase();
    if (normalizedType != 'text' && normalizedType != 'image') {
      throw Exception('Loai tin nhan khong hop le');
    }

    if (normalizedType != 'text') {
      return _sendMessageViaApi(
        message,
        conversationId,
        messageType: normalizedType,
      );
    }

    if (!isConnected) {
      final ok = await connect();
      if (!ok || !isConnected) {
        return _sendMessageViaApi(
          message,
          conversationId,
          messageType: normalizedType,
        );
      }
    }

    try {
      await _connection!
          .invoke('SendMessageToStaff', args: [message, conversationId])
          .timeout(_networkTimeout);
      return null;
    } catch (_) {
      return _sendMessageViaApi(
        message,
        conversationId,
        messageType: normalizedType,
      );
    }
  }

  Future<void> markAsRead(String conversationId) async {
    if (!isConnected) return;
    await _connection?.invoke('MarkAsRead', args: [conversationId]);
  }

  Future<void> sendTyping(String conversationId, bool isTyping) async {
    if (!isConnected) return;
    await _connection?.invoke('Typing', args: [conversationId, isTyping]);
  }

  Future<List<ChatMessage>> loadHistory(
    String conversationId, {
    String? before,
    int take = 30,
  }) async {
    try {
      final query = <String, String>{'take': take.toString()};
      if (before != null) query['before'] = before;

      final raw = await ApiClient.instance
          .getMap('/api/chat/history/$conversationId', query: query)
          .timeout(_networkTimeout);
      final list = raw['data'];
      if (list is! List) return [];
      return list
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<ChatMessage> _sendMessageViaApi(
    String message,
    String conversationId, {
    String messageType = 'text',
  }) async {
    final raw = await ApiClient.instance
        .post('/api/chat/messages', {
          'message': message,
          'messageType': messageType,
          'conversationId': conversationId,
        })
        .timeout(_networkTimeout);

    final data = (raw is Map<String, dynamic> && raw['data'] != null)
        ? raw['data']
        : raw;

    if (data is Map<String, dynamic>) {
      return ChatMessage.fromJson(data);
    }
    throw Exception('Du lieu phan hoi tu server khong hop le');
  }

  Future<String> uploadImage(File file) async {
    final token = await SecureStorageService.instance.getAccessToken();
    if (token == null || token.isEmpty) {
      throw Exception('Phien dang nhap da het han');
    }

    final req =
        http.MultipartRequest(
            'POST',
            Uri.parse('${ApiConfig.baseUrl}/api/chat/upload'),
          )
          ..headers['Authorization'] = 'Bearer $token'
          ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamed = await req.send().timeout(_networkTimeout);
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Upload anh that bai: ${res.statusCode} ${res.body}');
    }

    final parsed = jsonDecode(res.body);
    final map = _toStringMap(parsed);
    final data = _toStringMap(map['data']);
    final url = (data['url'] ?? '').toString();
    if (url.isEmpty) {
      throw Exception('Server khong tra ve URL anh hop le');
    }
    return url;
  }

  void dispose() {
    disconnect();
    _messageController.close();
    _typingController.close();
    _readController.close();
    _conversationEndedController.close();
    _onlineController.close();
    _notifController.close();
    _notifGeneralController.close();
  }
}
