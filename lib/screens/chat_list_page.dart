import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/conversation_service.dart';
import '../widgets/menu.dart';
import 'chat_page.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  List<dynamic> _conversations = [];
  bool _loading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadConversations();
    // Auto-refresh every 5 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _loadConversations();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadConversations() async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (!auth.isLoggedIn) {
        setState(() => _loading = false);
        return;
      }

      final service = ConversationService(token: auth.token!);
      final data = await service.getConversations();
      
      if (mounted) {
        setState(() {
          _conversations = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  int _getUnreadCount(dynamic convo, int currentUserId) {
    int count = 0;
    if (convo['messages'] != null && convo['messages'] is List) {
      for (var msg in convo['messages']) {
        if (msg['sender_id'] != currentUserId && msg['is_read'] == 0) {
          count++;
        }
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = auth.userId ?? 0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        key: _scaffoldKey,
        drawer: const Menu(),
        body: SafeArea(
          child: Column(
            children: [
              // 🔍 Search & menu header
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(color: Colors.orange, width: 2.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(25),
                          child: TextField(
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Theme.of(context).colorScheme.surface,
                              hintText: 'بحث...',
                              hintStyle: const TextStyle(color: Colors.grey),
                              prefixIcon: const Icon(Icons.search, color: Colors.orange),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      onPressed: () {
                        _scaffoldKey.currentState?.openDrawer();
                      },
                      icon: const Icon(Icons.menu, color: Colors.orange, size: 30),
                    ),
                  ],
                ),
              ),

              // 💬 Chat List
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _conversations.isEmpty
                        ? const Center(child: Text("لا توجد محادثات بعد."))
                        : RefreshIndicator(
                            onRefresh: _loadConversations,
                            child: ListView.separated(
                              itemCount: _conversations.length,
                              separatorBuilder: (context, index) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final convo = _conversations[index];
                                final product = convo['product'];
                                final productName = product?['title'] ?? 'منتج غير معروف';
                                final imageUrl = product?['image'] != null
                                    ? "http://192.168.1.70:8000/storage/${product['image']}"
                                    : null;

                                // Get unread count
                                final unreadCount = _getUnreadCount(convo, currentUserId);
                                final hasUnread = unreadCount > 0;

                                // Get last message
                                String lastMessage = 'لا توجد رسائل بعد';
                                if (convo['messages'] != null && convo['messages'].isNotEmpty) {
                                  final lastMsg = convo['messages'][0];
                                  if (lastMsg['message'] != null && lastMsg['message'].toString().isNotEmpty) {
                                    lastMessage = lastMsg['message'];
                                  } else if (lastMsg['image'] != null) {
                                    lastMessage = '📷 صورة';
                                  }
                                }

                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  leading: CircleAvatar(
                                    radius: 30,
                                    backgroundColor: Colors.grey[300],
                                    backgroundImage: imageUrl != null
                                        ? NetworkImage(imageUrl)
                                        : null,
                                    child: imageUrl == null
                                        ? Icon(Icons.image, color: Colors.grey[600], size: 30)
                                        : null,
                                  ),
                                  title: Text(
                                    productName,
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                          fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                                        ),
                                  ),
                                  subtitle: Text(
                                    lastMessage,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          color: Colors.grey[600],
                                          fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
                                        ),
                                  ),
                                  trailing: hasUnread
                                      ? Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: const BoxDecoration(
                                            color: Colors.orange,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            unreadCount.toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      : null,
                                  onTap: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => ChatPage(),
                                        settings: RouteSettings(
                                          arguments: ChatPageArgs(
                                            conversationId: convo['id'],
                                            vendorId: convo['vendor_id'],
                                            productId: product?['id'] ?? 0,
                                            productName: productName,
                                            productImageUrl:
                                                imageUrl ?? 'https://via.placeholder.com/150',
                                          ),
                                        ),
                                      ),
                                    );
                                    
                                    // Refresh list when returning from chat
                                    if (result == true || mounted) {
                                      _loadConversations();
                                    }
                                  },
                                );
                              },
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}