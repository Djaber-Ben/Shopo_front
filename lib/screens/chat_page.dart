import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/conversation_service.dart';
import 'package:intl/intl.dart';

class ChatPageArgs {
  final int conversationId;
  final int vendorId;
  final int productId;
  final String productName;
  final String productImageUrl;

  ChatPageArgs({
    required this.conversationId,
    required this.vendorId,
    required this.productId,
    required this.productName,
    required this.productImageUrl,
  });
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late ChatPageArgs args;
  late ConversationService _service;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  final FocusNode _focusNode = FocusNode();

  List<dynamic> _messages = [];
  Timer? _refreshTimer;
  bool _loading = true;
  bool _sending = false;
  bool _isAtBottom = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    args = ModalRoute.of(context)!.settings.arguments as ChatPageArgs;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _service = ConversationService(token: auth.token!);
    _scrollController.addListener(_scrollListener);
    _loadMessages();
    _refreshTimer ??= Timer.periodic(const Duration(seconds: 3), (_) {
      _loadMessages();
    });
  }

  void _scrollListener() {
    if (_scrollController.hasClients) {
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.position.pixels;
      _isAtBottom = (maxScroll - currentScroll) < 100;
    }
  }

  Future<void> _loadMessages() async {
    try {
      final data = await _service.getMessages(args.conversationId);
      if (!mounted) return;
      setState(() {
        _messages = data;
        _loading = false;
      });
      if (_isAtBottom) _scrollToBottom();
    } catch (e) {
      // تجاهل الأخطاء
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showImageViewer(String imageUrl) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.zero,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image,
                      color: Colors.white,
                      size: 100,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 40,
                right: 20,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatTime(String? timestamp) {
    if (timestamp == null) return '';
    try {
      final date = DateTime.parse(timestamp);
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inDays == 0) {
        return DateFormat('HH:mm').format(date);
      } else if (diff.inDays == 1) {
        return 'أمس';
      } else if (diff.inDays < 7) {
        return DateFormat('EEEE', 'ar').format(date);
      } else {
        return DateFormat('dd MMM', 'ar').format(date);
      }
    } catch (e) {
      return '';
    }
  }

  Future<void> _sendMessage({File? imageFile}) async {
    final text = _textController.text.trim();
    if (text.isEmpty && imageFile == null) return;

    setState(() => _sending = true);
    try {
      final msg = await _service.sendMessage(
        conversationId: args.conversationId,
        message: text.isNotEmpty ? text : null,
        imageFile: imageFile,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(msg);
        _textController.clear();
        _sending = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('فشل في إرسال الرسالة'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) await _sendMessage(imageFile: File(picked.path));
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF2A2A2A)
          : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library, color: Colors.orange),
                  title: Text(
                    'اختيار من المعرض',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final myId = auth.userId;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, true);
        return false;
      },
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF5F5F5),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: isDark ? Colors.white : Colors.black87,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context, true),
          ),
          title: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.orange, width: 2),
                ),
                child: CircleAvatar(
                  backgroundImage: NetworkImage(args.productImageUrl),
                  radius: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  args.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: Colors.orange))
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final m = _messages[index];
                        final isMine = m['sender_id'] == myId;
                        final hasImage = m['image'] != null && m['image'].toString().isNotEmpty;
                        final hasText = m['message'] != null && m['message'].toString().isNotEmpty;
                        final isRead = m['is_read'] == 1 || m['is_read'] == true;
                        final timestamp = _formatTime(m['created_at']);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            mainAxisAlignment: isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (!isMine)
                                ...[
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: isDark ? Colors.orange.shade800 : Colors.orange.shade100,
                                    child: Icon(
                                      Icons.person,
                                      size: 18,
                                      color: isDark ? Colors.white : Colors.orange,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      constraints: BoxConstraints(
                                        maxWidth: MediaQuery.of(context).size.width * 0.7,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: isMine
                                            ? const LinearGradient(
                                                colors: [Color(0xFFFF9800), Color(0xFFFF6D00)],
                                              )
                                            : null,
                                        color: isMine
                                            ? null
                                            : isDark
                                                ? const Color(0xFF2A2A2A)
                                                : Colors.white,
                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(20),
                                          topRight: const Radius.circular(20),
                                          bottomLeft: Radius.circular(isMine ? 20 : 4),
                                          bottomRight: Radius.circular(isMine ? 4 : 20),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (hasImage)
                                            GestureDetector(
                                              onTap: () => _showImageViewer(
                                                'http://192.168.1.70:8000/storage/${m['image']}',
                                              ),
                                              child: Image.network(
                                                'http://192.168.1.70:8000/storage/${m['image']}',
                                                width: 250,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) => Container(
                                                  width: 250,
                                                  height: 150,
                                                  color: Colors.grey[300],
                                                  child: const Icon(Icons.broken_image, size: 50),
                                                ),
                                              ),
                                            ),
                                          if (hasText)
                                            Padding(
                                              padding: EdgeInsets.all(hasImage ? 12 : 16),
                                              child: Text(
                                                m['message'],
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  height: 1.4,
                                                  color: isMine
                                                      ? Colors.white
                                                      : isDark
                                                          ? Colors.white
                                                          : Colors.black87,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (timestamp.isNotEmpty)
                                          Text(
                                            timestamp,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        if (isMine)
                                          Padding(
                                            padding: const EdgeInsets.only(left: 6),
                                            child: Icon(
                                              isRead ? Icons.done_all : Icons.done,
                                              size: 16,
                                              color: isRead ? Colors.blue : Colors.grey[600],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (isMine)
                                ...[
                                  const SizedBox(width: 8),
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: Colors.orange,
                                    child: const Icon(Icons.person, size: 18, color: Colors.white),
                                  ),
                                ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withOpacity(0.3)
                        : Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.orange.shade900.withOpacity(0.3)
                              : Colors.orange.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.add_photo_alternate, color: Colors.orange, size: 24),
                          onPressed: _showImageOptions,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF3A3A3A) : Colors.grey[100],
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: TextField(
                            controller: _textController,
                            focusNode: _focusNode,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(),
                            maxLines: null,
                            style: TextStyle(
                              fontSize: 15,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                            decoration: InputDecoration(
                              hintText: 'اكتب رسالة...',
                              hintStyle: TextStyle(
                                color: isDark ? Colors.grey[500] : Colors.grey[600],
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFFF9800), Color(0xFFFF6D00)],
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: _sending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, color: Colors.white, size: 22),
                          onPressed: _sending ? null : _sendMessage,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
