import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../services/api_client.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  List<_NotifItem> _items = [];
  bool _isLoading = true;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final raw = await ApiClient.instance.getMap('/api/notifications', query: {'pageSize': '30'});
      final data = raw['data'] is Map ? raw['data'] as Map<String, dynamic> : raw;
      final itemsList = data['items'] as List? ?? [];
      setState(() {
        _items = itemsList.map((e) => _NotifItem.fromJson(e as Map<String, dynamic>)).toList();
        _unreadCount = (data['unreadCount'] as int?) ?? 0;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markRead(String id) async {
    try {
      await ApiClient.instance.put('/api/notifications/$id/read', {});
      setState(() {
        final idx = _items.indexWhere((n) => n.id == id);
        if (idx >= 0) {
          _items[idx] = _items[idx].copyWith(isRead: true);
          if (_unreadCount > 0) _unreadCount--;
        }
      });
    } catch (_) {}
  }

  Future<void> _markAllRead() async {
    try {
      await ApiClient.instance.put('/api/notifications/read-all', {});
      setState(() {
        _items = _items.map((n) => n.copyWith(isRead: true)).toList();
        _unreadCount = 0;
      });
    } catch (_) {}
  }

  IconData _iconForType(String? type) {
    switch (type) {
      case 'order': return Icons.local_shipping_outlined;
      case 'voucher': return Icons.local_offer_outlined;
      case 'promotion': return Icons.campaign_outlined;
      default: return Icons.notifications_outlined;
    }
  }

  Color _colorForType(String? type) {
    switch (type) {
      case 'order': return AppColors.primaryBlue;
      case 'voucher': return Colors.green;
      case 'promotion': return Colors.orange;
      default: return AppColors.textLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            const Text('Thông báo', style: TextStyle(color: AppColors.textDark)),
            if (_unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
                child: Text('$_unreadCount', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
        iconTheme: const IconThemeData(color: AppColors.textDark),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Đọc tất cả', style: TextStyle(color: AppColors.primaryBlue, fontSize: 13)),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Column(
                          children: [
                            Icon(Icons.notifications_none, size: 64, color: AppColors.textLight),
                            SizedBox(height: 16),
                            Text('Chưa có thông báo nào', style: TextStyle(color: AppColors.textLight)),
                          ],
                        )),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return GestureDetector(
                          onTap: () { if (!item.isRead) _markRead(item.id); },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: item.isRead ? Colors.white : AppColors.primaryBlue.withOpacity(.05),
                              borderRadius: BorderRadius.circular(14),
                              border: item.isRead ? null : Border.all(color: AppColors.primaryBlue.withOpacity(.2)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _colorForType(item.type).withOpacity(.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(_iconForType(item.type), color: _colorForType(item.type), size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (item.title != null)
                                        Text(item.title!, style: TextStyle(
                                          fontWeight: item.isRead ? FontWeight.normal : FontWeight.bold, fontSize: 14)),
                                      if (item.body != null) ...[
                                        const SizedBox(height: 4),
                                        Text(item.body!, style: const TextStyle(color: AppColors.textLight, fontSize: 13)),
                                      ],
                                      const SizedBox(height: 6),
                                      Text(_formatTime(item.createdAt), style: const TextStyle(color: AppColors.textLight, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                if (!item.isRead)
                                  Container(
                                    width: 8, height: 8,
                                    decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  String _formatTime(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    if (diff.inDays < 7) return '${diff.inDays} ngày trước';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

class _NotifItem {
  final String id;
  final String? type;
  final String? title;
  final String? body;
  final bool isRead;
  final String? createdAt;

  const _NotifItem({required this.id, this.type, this.title, this.body, required this.isRead, this.createdAt});

  factory _NotifItem.fromJson(Map<String, dynamic> json) => _NotifItem(
    id: (json['id'] ?? '').toString(),
    type: json['type']?.toString(),
    title: json['title']?.toString(),
    body: json['body']?.toString(),
    isRead: json['isRead'] == true,
    createdAt: json['createdAt']?.toString(),
  );

  _NotifItem copyWith({bool? isRead}) => _NotifItem(
    id: id, type: type, title: title, body: body,
    isRead: isRead ?? this.isRead, createdAt: createdAt,
  );
}
