class ChatMessage {
  final String id;
  final String senderId;
  final String receiverId;
  final String content;
  final String conversationId;
  final String messageType;
  final bool isFromStaff;
  final bool isRead;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.content,
    required this.conversationId,
    required this.messageType,
    required this.isFromStaff,
    required this.isRead,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: (json['id'] ?? '').toString(),
    senderId: (json['senderId'] ?? '').toString(),
    receiverId: (json['receiverId'] ?? '').toString(),
    content: (json['content'] ?? '').toString(),
    conversationId: (json['conversationId'] ?? '').toString(),
    messageType: (json['messageType'] ?? 'text').toString(),
    isFromStaff: json['isFromStaff'] == true,
    isRead: json['isRead'] == true,
    createdAt: _parseLocalDateTime(json['createdAt']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'senderId': senderId,
    'receiverId': receiverId,
    'content': content,
    'conversationId': conversationId,
    'messageType': messageType,
    'isFromStaff': isFromStaff,
    'isRead': isRead,
    'createdAt': createdAt.toIso8601String(),
  };
}

DateTime _parseLocalDateTime(dynamic value) {
  if (value == null) return DateTime.now();
  final parsed = DateTime.tryParse(value.toString());
  if (parsed == null) return DateTime.now();
  return parsed.isUtc ? parsed.toLocal() : parsed;
}

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final String? data;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.data,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: (json['id'] ?? '').toString(),
        type: (json['type'] ?? 'general').toString(),
        title: (json['title'] ?? '').toString(),
        body: (json['body'] ?? '').toString(),
        data: json['data']?.toString(),
        createdAt: _parseLocalDateTime(json['createdAt']),
      );
}
