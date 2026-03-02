import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification_model.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get notifications stream for current user
  Stream<List<AppNotification>> getNotifications({int limit = 50}) {
    User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: currentUser.uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data();
        data['id'] = doc.id;
        return AppNotification.fromJson(data);
      }).toList();
    });
  }

  // Get unread notifications count
  Stream<int> getUnreadCount() {
    User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      return Stream.value(0);
    }

    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: currentUser.uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // Create a notification
  Future<NotificationResult> createNotification({
    required String userId,
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
    String? imageUrl,
    String? actionUrl,
  }) async {
    try {
      String notificationId = _firestore.collection('notifications').doc().id;

      AppNotification notification = AppNotification(
        id: notificationId,
        userId: userId,
        type: type,
        title: title,
        body: body,
        data: data,
        createdAt: DateTime.now(),
        imageUrl: imageUrl,
        actionUrl: actionUrl,
      );

      await _firestore
          .collection('notifications')
          .doc(notificationId)
          .set(notification.toJson());

      // Send push notification (if implemented)
      await _sendPushNotification(notification);

      return NotificationResult(
        success: true,
        notification: notification,
      );
    } catch (e) {
      return NotificationResult(
        success: false,
        error: 'Failed to create notification: $e',
      );
    }
  }

  // Mark notification as read
  Future<NotificationResult> markAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
        'readAt': DateTime.now(),
      });

      return NotificationResult(
        success: true,
        message: 'Notification marked as read',
      );
    } catch (e) {
      return NotificationResult(
        success: false,
        error: 'Failed to mark notification as read: $e',
      );
    }
  }

  // Mark all notifications as read
  Future<NotificationResult> markAllAsRead() async {
    try {
      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return NotificationResult(
          success: false,
          error: 'User not authenticated',
        );
      }

      QuerySnapshot unreadNotifications = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: currentUser.uid)
          .where('isRead', isEqualTo: false)
          .get();

      WriteBatch batch = _firestore.batch();
      for (DocumentSnapshot doc in unreadNotifications.docs) {
        batch.update(doc.reference, {
          'isRead': true,
          'readAt': DateTime.now(),
        });
      }

      await batch.commit();

      return NotificationResult(
        success: true,
        message: 'All notifications marked as read',
      );
    } catch (e) {
      return NotificationResult(
        success: false,
        error: 'Failed to mark all notifications as read: $e',
      );
    }
  }

  // Delete notification
  Future<NotificationResult> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();

      return NotificationResult(
        success: true,
        message: 'Notification deleted',
      );
    } catch (e) {
      return NotificationResult(
        success: false,
        error: 'Failed to delete notification: $e',
      );
    }
  }

  // Clear all notifications
  Future<NotificationResult> clearAllNotifications() async {
    try {
      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return NotificationResult(
          success: false,
          error: 'User not authenticated',
        );
      }

      QuerySnapshot allNotifications = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: currentUser.uid)
          .get();

      WriteBatch batch = _firestore.batch();
      for (DocumentSnapshot doc in allNotifications.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      return NotificationResult(
        success: true,
        message: 'All notifications cleared',
      );
    } catch (e) {
      return NotificationResult(
        success: false,
        error: 'Failed to clear notifications: $e',
      );
    }
  }

  // Convenience methods for different notification types

  // Like notification
  Future<NotificationResult> sendLikeNotification({
    required String userId,
    required String likerName,
    required String likerUsername,
    required String likerAvatar,
    required String postId,
    required String postContent,
  }) async {
    return await createNotification(
      userId: userId,
      type: NotificationType.like,
      title: 'New Like',
      body: '$likerName liked your post',
      data: {
        'likerName': likerName,
        'likerUsername': likerUsername,
        'likerAvatar': likerAvatar,
        'postId': postId,
        'postContent': postContent,
      },
      imageUrl: likerAvatar,
      actionUrl: '/post/$postId',
    );
  }

  // Comment notification
  Future<NotificationResult> sendCommentNotification({
    required String userId,
    required String commenterName,
    required String commenterUsername,
    required String commenterAvatar,
    required String postId,
    required String postContent,
    required String commentContent,
  }) async {
    return await createNotification(
      userId: userId,
      type: NotificationType.comment,
      title: 'New Comment',
      body: '$commenterName commented: "$commentContent"',
      data: {
        'commenterName': commenterName,
        'commenterUsername': commenterUsername,
        'commenterAvatar': commenterAvatar,
        'postId': postId,
        'postContent': postContent,
        'commentContent': commentContent,
      },
      imageUrl: commenterAvatar,
      actionUrl: '/post/$postId',
    );
  }

  // Follow notification
  Future<NotificationResult> sendFollowNotification({
    required String userId,
    required String followerName,
    required String followerUsername,
    required String followerAvatar,
  }) async {
    return await createNotification(
      userId: userId,
      type: NotificationType.follow,
      title: 'New Follower',
      body: '$followerName started following you',
      data: {
        'followerName': followerName,
        'followerUsername': followerUsername,
        'followerAvatar': followerAvatar,
      },
      imageUrl: followerAvatar,
      actionUrl: '/profile/${followerUsername}',
    );
  }

  // Mention notification
  Future<NotificationResult> sendMentionNotification({
    required String userId,
    required String mentionerName,
    required String mentionerUsername,
    required String mentionerAvatar,
    required String postId,
    required String postContent,
  }) async {
    return await createNotification(
      userId: userId,
      type: NotificationType.mention,
      title: 'You were mentioned',
      body: '$mentionerName mentioned you in a post',
      data: {
        'mentionerName': mentionerName,
        'mentionerUsername': mentionerUsername,
        'mentionerAvatar': mentionerAvatar,
        'postId': postId,
        'postContent': postContent,
      },
      imageUrl: mentionerAvatar,
      actionUrl: '/post/$postId',
    );
  }

  // Message notification
  Future<NotificationResult> sendMessageNotification({
    required String userId,
    required String senderName,
    required String senderUsername,
    required String senderAvatar,
    required String messageId,
    required String messageContent,
  }) async {
    return await createNotification(
      userId: userId,
      type: NotificationType.message,
      title: 'New Message',
      body: '$senderName: "$messageContent"',
      data: {
        'senderName': senderName,
        'senderUsername': senderUsername,
        'senderAvatar': senderAvatar,
        'messageId': messageId,
        'messageContent': messageContent,
      },
      imageUrl: senderAvatar,
      actionUrl: '/messages/$messageId',
    );
  }

  // Follow request notification
  Future<NotificationResult> sendFollowRequestNotification({
    required String userId,
    required String requesterName,
    required String requesterUsername,
    required String requesterAvatar,
    required String requestId,
  }) async {
    return await createNotification(
      userId: userId,
      type: NotificationType.follow_request,
      title: 'Follow Request',
      body: '$requesterName requested to follow you',
      data: {
        'requesterName': requesterName,
        'requesterUsername': requesterUsername,
        'requesterAvatar': requesterAvatar,
        'requestId': requestId,
      },
      imageUrl: requesterAvatar,
      actionUrl: '/follow-requests',
    );
  }

  // Follow accepted notification
  Future<NotificationResult> sendFollowAcceptedNotification({
    required String userId,
    required String acceptedByName,
    required String acceptedByUsername,
    required String acceptedByAvatar,
  }) async {
    return await createNotification(
      userId: userId,
      type: NotificationType.follow_accepted,
      title: 'Follow Request Accepted',
      body: '$acceptedByName accepted your follow request',
      data: {
        'acceptedByName': acceptedByName,
        'acceptedByUsername': acceptedByUsername,
        'acceptedByAvatar': acceptedByAvatar,
      },
      imageUrl: acceptedByAvatar,
      actionUrl: '/profile/${acceptedByUsername}',
    );
  }

  // System notification
  Future<NotificationResult> sendSystemNotification({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    return await createNotification(
      userId: userId,
      type: NotificationType.system,
      title: title,
      body: body,
      data: data,
    );
  }

  // Send push notification (placeholder for future implementation)
  Future<void> _sendPushNotification(AppNotification notification) async {
    // TODO: Implement push notification service
    // This would integrate with Firebase Cloud Messaging (FCM)
    print('Push notification sent: ${notification.title} - ${notification.body}');
  }

  // Get notification settings for user
  Future<Map<String, bool>> getNotificationSettings(String userId) async {
    try {
      DocumentSnapshot settingsDoc = await _firestore
          .collection('notification_settings')
          .doc(userId)
          .get();

      if (settingsDoc.exists) {
        return Map<String, bool>.from(settingsDoc.data() as Map);
      }

      // Return default settings
      return {
        'likes': true,
        'comments': true,
        'follows': true,
        'mentions': true,
        'messages': true,
        'follow_requests': true,
        'system': true,
      };
    } catch (e) {
      print('Error getting notification settings: $e');
      return {};
    }
  }

  // Update notification settings
  Future<NotificationResult> updateNotificationSettings(
    String userId,
    Map<String, bool> settings,
  ) async {
    try {
      await _firestore
          .collection('notification_settings')
          .doc(userId)
          .set(settings);

      return NotificationResult(
        success: true,
        message: 'Notification settings updated',
      );
    } catch (e) {
      return NotificationResult(
        success: false,
        error: 'Failed to update notification settings: $e',
      );
    }
  }
}

class NotificationResult {
  final bool success;
  final AppNotification? notification;
  final String? error;
  final String? message;

  NotificationResult({
    required this.success,
    this.notification,
    this.error,
    this.message,
  });
}
