import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:firebase_storage/firebase_storage.dart';
import '../models/message_model.dart';
import '../models/user_model.dart' as user;

class MessageService {
  static final MessageService _instance = MessageService._internal();
  factory MessageService() => _instance;
  MessageService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String?> resolveUserIdByUsername(String usernameLowercase) async {
    final snapshot = await _firestore
        .collection('users')
        .where('username', isEqualTo: usernameLowercase)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return snapshot.docs.first.id;
  }

  // Get all chats for current user
  Stream<List<Chat>> getChats() {
    auth.User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('chats')
        .where('participantIds', arrayContains: currentUser.uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      List<Chat> chats = [];
      
      for (DocumentSnapshot doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        
        // Get last message if exists
        if (data['lastMessageId'] != null) {
          DocumentSnapshot messageDoc = await _firestore
              .collection('chats')
              .doc(doc.id)
              .collection('messages')
              .doc(data['lastMessageId'])
              .get();
          
          if (messageDoc.exists) {
            Map<String, dynamic> messageData = messageDoc.data() as Map<String, dynamic>;
            messageData['id'] = messageDoc.id;
            data['lastMessage'] = Message.fromJson(messageData);
          }
        }
        
        chats.add(Chat.fromJson(data));
      }
      
      return chats;
    });
  }

  // Get messages for a specific chat
  Stream<List<Message>> getMessages(String chatId) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('isDeleted', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final Map<String, dynamic> json = Map<String, dynamic>.from(doc.data());
        json['id'] = doc.id;
        return Message.fromJson(json);
      }).toList();
    });
  }

  // Create or get existing chat between two users
  Future<ChatResult> getOrCreateChat(String otherUserId) async {
    try {
      auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return ChatResult(
          success: false,
          error: 'User not authenticated',
        );
      }

      // Check if chat already exists
      QuerySnapshot existingChats = await _firestore
          .collection('chats')
          .where('participantIds', arrayContains: currentUser.uid)
          .where('participantIds', arrayContains: otherUserId)
          .get();

      for (DocumentSnapshot doc in existingChats.docs) {
        final Map<String, dynamic> chatData = doc.data() as Map<String, dynamic>;
        chatData['id'] = doc.id;
        Chat chat = Chat.fromJson(chatData);
        if (chat.participantIds.length == 2 && 
            chat.participantIds.contains(currentUser.uid) && 
            chat.participantIds.contains(otherUserId)) {
          return ChatResult(
            success: true,
            chat: chat,
          );
        }
      }

      // Create new chat
      String chatId = _firestore.collection('chats').doc().id;
      
      Chat newChat = Chat(
        id: chatId,
        participantIds: [currentUser.uid, otherUserId],
        lastMessageAt: DateTime.now(),
        createdAt: DateTime.now(),
        unreadCounts: {
          currentUser.uid: 0,
          otherUserId: 0,
        },
      );

      await _firestore.collection('chats').doc(chatId).set(newChat.toJson());

      return ChatResult(
        success: true,
        chat: newChat,
      );
    } catch (e) {
      return ChatResult(
        success: false,
        error: 'Failed to create chat: $e',
      );
    }
  }

  // Send a message
  Future<MessageResult> sendMessage({
    required String chatId,
    required String content,
    MessageType type = MessageType.text,
    String? mediaUrl,
    Map<String, dynamic>? metadata,
    String? replyToMessageId,
  }) async {
    try {
      auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return MessageResult(
          success: false,
          error: 'User not authenticated',
        );
      }

      String messageId = _firestore.collection('chats').doc(chatId).collection('messages').doc().id;

      // Get chat details to determine receiver
      DocumentSnapshot chatDoc = await _firestore.collection('chats').doc(chatId).get();
      if (!chatDoc.exists) {
        return MessageResult(
          success: false,
          error: 'Chat not found',
        );
      }

      Chat chat = Chat.fromJson(chatDoc.data() as Map<String, dynamic>..['id'] = chatDoc.id);
      String receiverId = chat.participantIds.firstWhere((id) => id != currentUser.uid);

      // Get reply message if exists
      Message? replyToMessage;
      if (replyToMessageId != null) {
        DocumentSnapshot replyDoc = await _firestore
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .doc(replyToMessageId)
            .get();
        
        if (replyDoc.exists) {
          Map<String, dynamic> replyData = replyDoc.data() as Map<String, dynamic>;
          replyData['id'] = replyDoc.id;
          replyToMessage = Message.fromJson(replyData);
        }
      }

      Message message = Message(
        id: messageId,
        chatId: chatId,
        senderId: currentUser.uid,
        receiverId: receiverId,
        type: type,
        content: content,
        mediaUrl: mediaUrl,
        metadata: metadata,
        createdAt: DateTime.now(),
        status: MessageStatus.sending,
        replyToMessageId: replyToMessageId,
        replyToMessage: replyToMessage,
      );

      // Add message to chat
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .set(message.toJson());

      // Update chat with last message
      await _firestore.collection('chats').doc(chatId).update({
        'lastMessageId': messageId,
        'lastMessageAt': DateTime.now(),
        'unreadCounts.${receiverId}': FieldValue.increment(1),
      });

      // Update message status to sent
      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({'status': 'sent'});

      Message updatedMessage = message.copyWith(status: MessageStatus.sent);

      // Send notification to receiver
      await _sendMessageNotification(receiverId, updatedMessage);

      return MessageResult(
        success: true,
        message: updatedMessage,
      );
    } catch (e) {
      return MessageResult(
        success: false,
        error: 'Failed to send message: $e',
      );
    }
  }

  // Edit a message
  Future<MessageResult> editMessage({
    required String chatId,
    required String messageId,
    required String newContent,
  }) async {
    try {
      auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return MessageResult(
          success: false,
          error: 'User not authenticated',
        );
      }

      DocumentSnapshot messageDoc = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        return MessageResult(
          success: false,
          error: 'Message not found',
        );
      }

      Message message = Message.fromJson(messageDoc.data() as Map<String, dynamic>..['id'] = messageDoc.id);
      
      if (message.senderId != currentUser.uid) {
        return MessageResult(
          success: false,
          error: 'You can only edit your own messages',
        );
      }

      Message updatedMessage = message.copyWith(
        content: newContent,
        editedAt: DateTime.now(),
        isEdited: true,
      );

      await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update(updatedMessage.toJson());

      return MessageResult(
        success: true,
        message: updatedMessage,
      );
    } catch (e) {
      return MessageResult(
        success: false,
        error: 'Failed to edit message: $e',
      );
    }
  }

  // Delete a message
  Future<MessageResult> deleteMessage({
    required String chatId,
    required String messageId,
    bool forEveryone = true,
  }) async {
    try {
      auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return MessageResult(
          success: false,
          error: 'User not authenticated',
        );
      }

      DocumentSnapshot messageDoc = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        return MessageResult(
          success: false,
          error: 'Message not found',
        );
      }

      Message message = Message.fromJson(messageDoc.data() as Map<String, dynamic>..['id'] = messageDoc.id);
      
      if (message.senderId != currentUser.uid && forEveryone) {
        return MessageResult(
          success: false,
          error: 'You can only delete your own messages',
        );
      }

      if (forEveryone) {
        // Soft delete for everyone
        await _firestore
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .doc(messageId)
            .update({'isDeleted': true});
      } else {
        // Delete only for current user (implement user-specific deletion)
        // This would require a separate collection for user-specific deletions
        await _firestore
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .doc(messageId)
            .delete();
      }

      return MessageResult(
        success: true,
        messageText: 'Message deleted',
      );
    } catch (e) {
      return MessageResult(
        success: false,
        error: 'Failed to delete message: $e',
      );
    }
  }

  // Mark messages as read
  Future<MessageResult> markMessagesAsRead(String chatId) async {
    try {
      auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return MessageResult(
          success: false,
          error: 'User not authenticated',
        );
      }

      // Get unread messages
      QuerySnapshot unreadMessages = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('receiverId', isEqualTo: currentUser.uid)
          .where('status', isNotEqualTo: 'read')
          .get();

      // Update all messages to read status
      WriteBatch batch = _firestore.batch();
      for (DocumentSnapshot doc in unreadMessages.docs) {
        batch.update(doc.reference, {
          'status': 'read',
          'readAt': DateTime.now(),
        });
      }

      await batch.commit();

      // Reset unread count for current user
      await _firestore.collection('chats').doc(chatId).update({
        'unreadCounts.${currentUser.uid}': 0,
      });

      return MessageResult(
        success: true,
        messageText: 'Messages marked as read',
      );
    } catch (e) {
      return MessageResult(
        success: false,
        error: 'Failed to mark messages as read: $e',
      );
    }
  }

  // Upload media file
  Future<String?> uploadMediaFile(String chatId, String filePath, String fileName) async {
    try {
      Reference ref = _storage.ref().child('chats/$chatId/$fileName');
      UploadTask uploadTask = ref.putFile(File(filePath));
      
      TaskSnapshot snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      print('Failed to upload media: $e');
      return null;
    }
  }

  // Send message notification
  Future<void> _sendMessageNotification(String receiverId, Message message) async {
    try {
      // Get sender info
      DocumentSnapshot senderDoc = await _firestore.collection('users').doc(message.senderId).get();
      if (!senderDoc.exists) return;

      user.User sender = user.User.fromJson(senderDoc.data() as Map<String, dynamic>);

      // Create notification
      await _firestore.collection('notifications').add({
        'userId': receiverId,
        'type': 'message',
        'title': 'New Message',
        'body': '${sender.fullName}: ${message.displayContent}',
        'data': {
          'senderId': message.senderId,
          'senderName': sender.fullName,
          'senderUsername': sender.username,
          'senderAvatar': sender.avatarUrl,
          'chatId': message.chatId,
          'messageId': message.id,
          'messageContent': message.content,
        },
        'createdAt': DateTime.now(),
        'isRead': false,
        'imageUrl': sender.avatarUrl,
        'actionUrl': '/messages/${message.chatId}',
      });
    } catch (e) {
      print('Failed to send message notification: $e');
    }
  }

  // Search messages
  Future<List<Message>> searchMessages(String chatId, String query) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .where('content', isGreaterThanOrEqualTo: query)
          .where('content', isLessThanOrEqualTo: query + '\uf8ff')
          .where('isDeleted', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Message.fromJson(data);
      }).toList();
    } catch (e) {
      print('Failed to search messages: $e');
      return [];
    }
  }

  // Archive chat
  Future<ChatResult> archiveChat(String chatId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'isArchived': true,
      });

      return ChatResult(
        success: true,
        message: 'Chat archived',
      );
    } catch (e) {
      return ChatResult(
        success: false,
        error: 'Failed to archive chat: $e',
      );
    }
  }

  // Unarchive chat
  Future<ChatResult> unarchiveChat(String chatId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'isArchived': false,
      });

      return ChatResult(
        success: true,
        message: 'Chat unarchived',
      );
    } catch (e) {
      return ChatResult(
        success: false,
        error: 'Failed to unarchive chat: $e',
      );
    }
  }

  // Mute chat
  Future<ChatResult> muteChat(String chatId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'isMuted': true,
      });

      return ChatResult(
        success: true,
        message: 'Chat muted',
      );
    } catch (e) {
      return ChatResult(
        success: false,
        error: 'Failed to mute chat: $e',
      );
    }
  }

  // Unmute chat
  Future<ChatResult> unmuteChat(String chatId) async {
    try {
      await _firestore.collection('chats').doc(chatId).update({
        'isMuted': false,
      });

      return ChatResult(
        success: true,
        message: 'Chat unmuted',
      );
    } catch (e) {
      return ChatResult(
        success: false,
        error: 'Failed to unmute chat: $e',
      );
    }
  }
}

class ChatResult {
  final bool success;
  final Chat? chat;
  final String? error;
  final String? message;

  ChatResult({
    required this.success,
    this.chat,
    this.error,
    this.message,
  });
}

class MessageResult {
  final bool success;
  final Message? message;
  final String? error;
  final String? messageText;

  MessageResult({
    required this.success,
    this.message,
    this.error,
    this.messageText,
  });
}
