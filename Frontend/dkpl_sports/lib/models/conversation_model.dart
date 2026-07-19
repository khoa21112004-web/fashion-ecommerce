class ConversationItem {
  final String conversationId;
  final String title;
  final String lastMessage;
  final String time;
  final int unread;

  ConversationItem({
    required this.conversationId,
    required this.title,
    required this.lastMessage,
    required this.time,
    required this.unread,
  });

  factory ConversationItem.defaultItem(String? uid) => ConversationItem(
    conversationId: uid ?? 'guest',
    title: 'DKPL Shop',
    lastMessage: 'Chào bạn! Mình có thể hỗ trợ gì?',
    time: '',
    unread: 0,
  );

  factory ConversationItem.fromHistory(
    String? uid,
    List<Map<String, dynamic>> history,
  ) {
    if (history.isEmpty) return ConversationItem.defaultItem(uid);

    final last = history.last;
    final unreadCount = history
        .where((m) => m['isRead'] == false && m['isFromStaff'] == true)
        .length;

    return ConversationItem(
      conversationId: uid ?? 'guest',
      title: 'DKPL Shop',
      lastMessage: (last['content'] ?? '').toString(),
      time: formatTime(last['createdAt']?.toString()),
      unread: unreadCount,
    );
  }

  ConversationItem copyWith({String? lastMessage, String? time, int? unread}) {
    return ConversationItem(
      conversationId: conversationId,
      title: title,
      lastMessage: lastMessage ?? this.lastMessage,
      time: time ?? this.time,
      unread: unread ?? this.unread,
    );
  }

  static String formatTime(String? iso) {
    if (iso == null) return '';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return '';
    final dt = parsed.isUtc ? parsed.toLocal() : parsed;
    final now = DateTime.now();
    final isToday =
        dt.day == now.day && dt.month == now.month && dt.year == now.year;
    final time =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return isToday
        ? time
        : '$time ${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}';
  }
}
