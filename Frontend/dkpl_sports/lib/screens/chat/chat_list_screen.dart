import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/user_session.dart';
import '../../models/chat_message_model.dart';
import '../../models/conversation_model.dart';
import '../../services/api_client.dart';
import '../../services/chat_service.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _session = UserSession();
  List<ConversationItem> _conversations = [];
  bool _isLoading = true;
  StreamSubscription? _msgSub;

  @override
  void initState() {
    super.initState();
    _load();
    _msgSub = ChatService.instance.onMessage.listen((msg) {
      if (mounted) _updateListWithNewMessage(msg);
    });
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_session.uid == null) {
      setState(() {
        _isLoading = false;
        _conversations = [ConversationItem.defaultItem(_session.uid)];
      });
      return;
    }

    try {
      final raw = await ApiClient.instance.getMap('/api/chat/history/${_session.uid}', query: {'take': '1'});
      final data = raw['data'];
      final List<Map<String, dynamic>> history = (data is List) ? data.cast<Map<String, dynamic>>() : [];
      
      if (mounted) {
        setState(() {
          _isLoading = false;
          _conversations = history.isNotEmpty 
              ? [ConversationItem.fromHistory(_session.uid, history)] 
              : [ConversationItem.defaultItem(_session.uid)];
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _conversations = [ConversationItem.defaultItem(_session.uid)];
        });
      }
    }
  }

  void _updateListWithNewMessage(ChatMessage msg) {
    setState(() {
      for (var i = 0; i < _conversations.length; i++) {
        if (_conversations[i].conversationId == msg.conversationId) {
          _conversations[i] = _conversations[i].copyWith(
            lastMessage: msg.content,
            time: ConversationItem.formatTime(msg.createdAt.toIso8601String()),
            unread: msg.isFromStaff ? _conversations[i].unread + 1 : _conversations[i].unread,
          );
          break;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Tin nhắn', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _conversations.isEmpty
                  ? const Center(child: Text('Không có hội thoại nào'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _conversations.length,
                      itemBuilder: (context, index) => _ChatListTile(
                        item: _conversations[index],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ChatScreen(title: _conversations[index].title)),
                        ).then((_) => _load()),
                      ),
                    ),
            ),
    );
  }
}

class _ChatListTile extends StatelessWidget {
  final ConversationItem item;
  final VoidCallback onTap;

  const _ChatListTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(.03), blurRadius: 10, offset: const Offset(0, 4))
            ],
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.background,
                child: Icon(Icons.support_agent, color: AppColors.primaryBlue, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(
                      item.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: item.unread > 0 ? AppColors.textDark : AppColors.textLight,
                        fontSize: 13,
                        fontWeight: item.unread > 0 ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (item.time.isNotEmpty)
                    Text(item.time, style: const TextStyle(color: AppColors.textLight, fontSize: 11)),
                  const SizedBox(height: 8),
                  if (item.unread > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        '${item.unread}',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
