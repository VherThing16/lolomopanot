import 'package:flutter/material.dart';

import '../models/message_model.dart';
import '../services/message_service.dart';
import 'chat_page.dart';

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});

  Future<void> _showNewMessageDialog(BuildContext context) async {
    final usernameController = TextEditingController();
    final userIdController = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    final String? otherUserId = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text('New message', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: usernameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Username (optional)',
                  hintStyle: TextStyle(color: Colors.grey[500]),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.grey[700]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Colors.white),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: userIdController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'User id',
                        hintStyle: TextStyle(color: Colors.grey[500]),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.grey[700]!),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Colors.white),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () async {
                      final username = usernameController.text.trim().toLowerCase();
                      if (username.isEmpty) return;
                      try {
                        final uid = await MessageService().resolveUserIdByUsername(username);
                        if (uid == null) {
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Username not found')),
                          );
                          return;
                        }
                        userIdController.text = uid;
                      } catch (e) {
                        messenger.showSnackBar(
                          SnackBar(content: Text('Search failed: $e')),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('Search'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: Colors.grey[300])),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, userIdController.text.trim()),
              child: const Text('Create', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (otherUserId == null || otherUserId.trim().isEmpty) return;

    final result = await MessageService().getOrCreateChat(otherUserId.trim());
    if (!context.mounted) return;

    if (!result.success || result.chat == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Failed to create chat')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ChatPage(chat: result.chat!)),
    );
  }

  void _openChat(BuildContext context, Chat chat) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ChatPage(chat: chat)),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Text(
        'No messages yet',
        style: TextStyle(color: Colors.grey[400]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text('Messages', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: () => _showNewMessageDialog(context),
            icon: const Icon(Icons.edit_square, color: Colors.white),
            tooltip: 'New message',
          ),
        ],
      ),
      body: StreamBuilder<List<Chat>>(
        stream: MessageService().getChats(),
        builder: (context, snapshot) {
          final chats = snapshot.data ?? const <Chat>[];

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }

          if (chats.isEmpty) {
            return _emptyState();
          }

          return ListView.separated(
            itemCount: chats.length,
            separatorBuilder: (context, index) => Divider(
              height: 1,
              color: Colors.grey[900],
            ),
            itemBuilder: (context, index) {
              final chat = chats[index];

              final title = chat.chatName?.trim().isNotEmpty == true
                  ? chat.chatName!
                  : (chat.isGroupChat ? 'Group chat' : 'Chat');

              final subtitle = chat.lastMessage?.displayContent ?? 'Say hi 👋';

              final unread = chat.totalUnreadCount;

              return ListTile(
                onTap: () => _openChat(context, chat),
                leading: CircleAvatar(
                  backgroundColor: Colors.grey[800],
                  child: const Icon(Icons.person, color: Colors.white),
                ),
                title: Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  subtitle,
                  style: TextStyle(color: Colors.grey[400]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: unread > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          unread.toString(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      )
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}
