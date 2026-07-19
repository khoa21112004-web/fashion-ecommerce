import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/user_session.dart';
import '../../core/widgets/product_image.dart';
import '../../models/model_utils.dart';
import '../../models/product_model.dart';
import '../../models/chat_message_model.dart';
import '../../services/chat_service.dart';

class ChatScreen extends StatefulWidget {
  final ProductModel? product;
  final String title;

  const ChatScreen({super.key, this.product, this.title = 'DKPL Shop'});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final _session = UserSession();
  final _chat = ChatService.instance;

  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isStaffTyping = false;
  bool _isSending = false;
  bool _isUploadingImage = false;
  bool _connectFailed = false;
  bool _hasInjectedProductContext = false;
  Timer? _typingTimer;
  String get _conversationId => _session.uid ?? 'guest';

  StreamSubscription<ChatMessage>? _msgSub;
  StreamSubscription<({String userId, bool isTyping})>? _typingSub;
  StreamSubscription<String>? _readSub;
  StreamSubscription<String>? _endedSub;

  @override
  void initState() {
    super.initState();
    ChatService.instance.isChatScreenActive = true;
    _init();
  }

  Future<void> _init() async {
    _subscribe();
    await _loadHistory(); // load history trước để tránh race condition
    final connected = await _connectRealtime(); // rồi mới connect SignalR
    if (mounted) {
      setState(() => _connectFailed = !connected);
    }
  }

  Future<bool> _connectRealtime() async {
    for (var attempt = 0; attempt < 2; attempt++) {
      final connected = await _chat.connect();
      if (connected) return true;
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
    return false;
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final history = await _chat.loadHistory(_conversationId);
    if (mounted) {
      setState(() {
        _messages = history;
        _isLoading = false;
      });
    }
    _scrollToBottom();
    await _chat.markAsRead(_conversationId);
  }

  void _subscribe() {
    _msgSub = _chat.onMessage.listen((msg) {
      if (msg.conversationId != _conversationId) return;
      if (mounted) {
        setState(() {
          _upsertMessage(msg);
          _isStaffTyping = false;
        });
        _scrollToBottom();
        _chat.markAsRead(_conversationId);
      }
    });

    _typingSub = _chat.onTyping.listen((event) {
      if (event.userId == 'staff' || event.userId != _session.uid) {
        if (mounted) {
          setState(() => _isStaffTyping = event.isTyping);
        }
      }
    });

    _readSub = _chat.onMessagesRead.listen((convId) {
      if (convId == _conversationId && mounted) {
        setState(() {
          for (var i = 0; i < _messages.length; i++) {
            if (!_messages[i].isRead) {
              _messages[i] = ChatMessage(
                id: _messages[i].id,
                senderId: _messages[i].senderId,
                receiverId: _messages[i].receiverId,
                content: _messages[i].content,
                conversationId: _messages[i].conversationId,
                messageType: _messages[i].messageType,
                isFromStaff: _messages[i].isFromStaff,
                isRead: true,
                createdAt: _messages[i].createdAt,
              );
            }
          }
        });
      }
    });

    _endedSub = _chat.onConversationEnded.listen((convId) {
      if (convId != _conversationId || !mounted) return;
      setState(() {
        _messages.clear();
        _isStaffTyping = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cuộc trò chuyện đã được kết thúc.')),
      );
    });
  }

  void _onTypingChanged(String text) {
    _chat.sendTyping(_conversationId, true);
    _typingTimer?.cancel();
    _typingTimer = Timer(
      const Duration(seconds: 2),
      () => _chat.sendTyping(_conversationId, false),
    );
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;
    _controller.clear();
    _typingTimer?.cancel();
    _chat.sendTyping(_conversationId, false);

    setState(() => _isSending = true);
    try {
      final outbound = _attachProductContextIfNeeded(text);
      final sent = await _chat.sendMessage(outbound, _conversationId);
      if (sent != null && mounted) {
        setState(() => _upsertMessage(sent));
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gửi thất bại: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  String _attachProductContextIfNeeded(String userText) {
    final product = widget.product;
    if (product == null || _hasInjectedProductContext) return userText;

    _hasInjectedProductContext = true;
    final productUrl = '${ApiConfig.baseUrl}/products/${product.id}';
    return '''
[San pham quan tam]
- ID: ${product.id}
- Ten: ${product.name}
- Gia hien tai: ${ModelUtils.formatVnd(product.price)}
- Link: $productUrl

[Cau hoi]
$userText
''';
  }

  Future<void> _pickAndSendImage() async {
    if (_isSending || _isUploadingImage) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _isUploadingImage = true);
      final uploadedUrl = await _chat.uploadImage(File(picked.path));
      final sent = await _chat.sendMessage(
        uploadedUrl,
        _conversationId,
        messageType: 'image',
      );

      if (sent != null && mounted) {
        setState(() => _upsertMessage(sent));
        _scrollToBottom();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gui anh that bai: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _upsertMessage(ChatMessage msg) {
    final existingIndex = _messages.indexWhere((m) => _isSameMessage(m, msg));
    if (existingIndex >= 0) {
      _messages[existingIndex] = msg;
    } else {
      _messages.add(msg);
    }
    _messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  bool _isSameMessage(ChatMessage a, ChatMessage b) {
    if (a.id.isNotEmpty && b.id.isNotEmpty) return a.id == b.id;
    return a.conversationId == b.conversationId &&
        a.senderId == b.senderId &&
        a.messageType.trim().toLowerCase() ==
            b.messageType.trim().toLowerCase() &&
        a.content.trim() == b.content.trim() &&
        a.createdAt.difference(b.createdAt).abs() < const Duration(seconds: 5);
  }

  @override
  void dispose() {
    ChatService.instance.isChatScreenActive = false;
    _msgSub?.cancel();
    _typingSub?.cancel();
    _readSub?.cancel();
    _endedSub?.cancel();
    _typingTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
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
            CircleAvatar(
              radius: 18,
              child: const Icon(
                Icons.support_agent,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  _isStaffTyping
                      ? 'Đang nhập...'
                      : (_chat.isConnected
                            ? 'Đang hoạt động'
                            : 'Đang kết nối...'),
                  style: TextStyle(
                    color: _isStaffTyping
                        ? AppColors.primaryBlue
                        : AppColors.textLight,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_connectFailed)
            Material(
              color: Colors.orange.shade100,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off, color: Colors.orange, size: 16),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Mất kết nối realtime. Tin nhắn có thể bị chậm.',
                        style: TextStyle(fontSize: 12, color: Colors.orange),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        setState(() => _connectFailed = false);
                        final ok = await _connectRealtime();
                        if (!ok && mounted) {
                          setState(() => _connectFailed = true);
                        }
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                      ),
                      child: const Text(
                        'Thử lại',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (widget.product != null) _buildProductPreview(widget.product!),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_isStaffTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) return _typingIndicator();
                      final msg = _messages[index];
                      return _bubble(msg: msg);
                    },
                  ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _typingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          '...',
          style: TextStyle(
            color: AppColors.textLight,
            fontSize: 18,
            letterSpacing: 3,
          ),
        ),
      ),
    );
  }

  Widget _buildProductPreview(ProductModel product) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ProductImage(src: product.image, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  ModelUtils.formatVnd(product.price),
                  style: const TextStyle(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withOpacity(.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Đang hỏi',
              style: TextStyle(
                color: AppColors.primaryBlue,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: _isUploadingImage
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.photo_library_outlined,
                      color: AppColors.primaryBlue,
                    ),
              onPressed: _isUploadingImage ? null : _pickAndSendImage,
            ),
            Expanded(
              child: TextField(
                controller: _controller,
                onChanged: _onTypingChanged,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Nhắn tin cho shop...',
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _isSending
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : IconButton(
                    icon: const Icon(Icons.send, color: AppColors.primaryBlue),
                    onPressed: _sendMessage,
                  ),
          ],
        ),
      ),
    );
  }

  Widget _bubble({required ChatMessage msg}) {
    final isMe = !msg.isFromStaff;
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildMessageContent(msg, isMe),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(msg.createdAt),
                  style: TextStyle(
                    color: isMe ? Colors.white70 : AppColors.textLight,
                    fontSize: 10,
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    msg.isRead ? Icons.done_all : Icons.done,
                    size: 12,
                    color: msg.isRead ? Colors.lightBlueAccent : Colors.white70,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageContent(ChatMessage msg, bool isMe) {
    final normalizedType = msg.messageType.trim().toLowerCase();
    if (normalizedType != 'image') {
      return Text(
        msg.content,
        style: TextStyle(
          color: isMe ? Colors.white : AppColors.textDark,
          fontSize: 13,
        ),
      );
    }

    final imageUrl = ApiConfig.resolveUrl(msg.content.trim());
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220, maxHeight: 260),
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: Colors.black12,
            padding: const EdgeInsets.all(10),
            child: Text(
              'Khong tai duoc anh',
              style: TextStyle(
                color: isMe ? Colors.white : AppColors.textDark,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    dt = dt.toLocal();
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final time =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    if (isToday) return time;
    return '$time ${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}';
  }
}
