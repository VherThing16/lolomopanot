import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import '../models/user_model.dart';

class FollowService {
  static final FollowService _instance = FollowService._internal();
  factory FollowService() => _instance;
  FollowService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;

  // Follow a user
  Future<FollowResult> followUser(String targetUserId) async {
    try {
      auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return FollowResult(
          success: false,
          error: 'User not authenticated',
        );
      }

      if (currentUser.uid == targetUserId) {
        return FollowResult(
          success: false,
          error: 'You cannot follow yourself',
        );
      }

      // Check if already following
      bool isFollowing = await _isFollowing(currentUser.uid, targetUserId);
      if (isFollowing) {
        return FollowResult(
          success: false,
          error: 'You are already following this user',
        );
      }

      // Get target user data
      DocumentSnapshot targetUserDoc = await _firestore.collection('users').doc(targetUserId).get();
      if (!targetUserDoc.exists) {
        return FollowResult(
          success: false,
          error: 'User not found',
        );
      }

      User targetUser = User.fromJson(targetUserDoc.data() as Map<String, dynamic>);

      // Check if target user has blocked current user
      if (targetUser.isBlocking(currentUser.uid)) {
        return FollowResult(
          success: false,
          error: 'Cannot follow this user',
        );
      }

      // Check if target user is private
      if (targetUser.isPrivate) {
        // Create follow request
        await _firestore.collection('follow_requests').add({
          'requesterId': currentUser.uid,
          'targetUserId': targetUserId,
          'createdAt': DateTime.now(),
          'status': 'pending',
        });

        return FollowResult(
          success: true,
          isRequestSent: true,
          message: 'Follow request sent',
        );
      }

      // Perform follow operation in a transaction
      await _firestore.runTransaction((transaction) async {
        // Update current user's following list
        DocumentReference currentUserRef = _firestore.collection('users').doc(currentUser.uid);
        DocumentSnapshot currentUserDoc = await transaction.get(currentUserRef);
        
        if (currentUserDoc.exists) {
          User currentUserData = User.fromJson(currentUserDoc.data() as Map<String, dynamic>);
          List<String> newFollowing = List.from(currentUserData.following);
          newFollowing.add(targetUserId);
          
          transaction.update(currentUserRef, {
            'following': newFollowing,
            'followingCount': newFollowing.length,
            'lastActiveAt': DateTime.now(),
          });
        }

        // Update target user's followers list
        DocumentReference targetUserRef = _firestore.collection('users').doc(targetUserId);
        DocumentSnapshot targetUserDocSnapshot = await transaction.get(targetUserRef);
        
        if (targetUserDocSnapshot.exists) {
          User targetUserData = User.fromJson(targetUserDocSnapshot.data() as Map<String, dynamic>);
          List<String> newFollowers = List.from(targetUserData.followers);
          newFollowers.add(currentUser.uid);
          
          transaction.update(targetUserRef, {
            'followers': newFollowers,
            'followersCount': newFollowers.length,
          });
        }

        // Create follow relationship document
        await _firestore.collection('follows').add({
          'followerId': currentUser.uid,
          'followingId': targetUserId,
          'createdAt': DateTime.now(),
        });
      });

      // Send notification to target user
      await _sendFollowNotification(currentUser.uid, targetUserId);

      return FollowResult(
        success: true,
        isFollowing: true,
        message: 'Successfully followed user',
      );
    } catch (e) {
      return FollowResult(
        success: false,
        error: 'Failed to follow user: $e',
      );
    }
  }

  // Unfollow a user
  Future<FollowResult> unfollowUser(String targetUserId) async {
    try {
      auth.User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        return FollowResult(
          success: false,
          error: 'User not authenticated',
        );
      }

      // Check if following
      bool isFollowing = await _isFollowing(currentUser.uid, targetUserId);
      if (!isFollowing) {
        return FollowResult(
          success: false,
          error: 'You are not following this user',
        );
      }

      // Perform unfollow operation in a transaction
      await _firestore.runTransaction((transaction) async {
        // Update current user's following list
        DocumentReference currentUserRef = _firestore.collection('users').doc(currentUser.uid);
        DocumentSnapshot currentUserDoc = await transaction.get(currentUserRef);
        
        if (currentUserDoc.exists) {
          User currentUserData = User.fromJson(currentUserDoc.data() as Map<String, dynamic>);
          List<String> newFollowing = List.from(currentUserData.following);
          newFollowing.remove(targetUserId);
          
          transaction.update(currentUserRef, {
            'following': newFollowing,
            'followingCount': newFollowing.length,
            'lastActiveAt': DateTime.now(),
          });
        }

        // Update target user's followers list
        DocumentReference targetUserRef = _firestore.collection('users').doc(targetUserId);
        DocumentSnapshot targetUserDocSnapshot = await transaction.get(targetUserRef);
        
        if (targetUserDocSnapshot.exists) {
          User targetUserData = User.fromJson(targetUserDocSnapshot.data() as Map<String, dynamic>);
          List<String> newFollowers = List.from(targetUserData.followers);
          newFollowers.remove(currentUser.uid);
          
          transaction.update(targetUserRef, {
            'followers': newFollowers,
            'followersCount': newFollowers.length,
          });
        }

        // Remove follow relationship document
        QuerySnapshot followDocs = await _firestore
            .collection('follows')
            .where('followerId', isEqualTo: currentUser.uid)
            .where('followingId', isEqualTo: targetUserId)
            .get();
        
        for (DocumentSnapshot doc in followDocs.docs) {
          transaction.delete(doc.reference);
        }
      });

      return FollowResult(
        success: true,
        isFollowing: false,
        message: 'Successfully unfollowed user',
      );
    } catch (e) {
      return FollowResult(
        success: false,
        error: 'Failed to unfollow user: $e',
      );
    }
  }

  // Check if current user is following target user
  Future<bool> isFollowing(String targetUserId) async {
    auth.User? currentUser = _auth.currentUser;
    if (currentUser == null) return false;
    return await _isFollowing(currentUser.uid, targetUserId);
  }

  // Internal method to check follow status
  Future<bool> _isFollowing(String followerId, String followingId) async {
    QuerySnapshot followDoc = await _firestore
        .collection('follows')
        .where('followerId', isEqualTo: followerId)
        .where('followingId', isEqualTo: followingId)
        .limit(1)
        .get();
    
    return followDoc.docs.isNotEmpty;
  }

  // Get followers list
  Stream<List<User>> getFollowers(String userId) {
    return _firestore
        .collection('follows')
        .where('followingId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      List<String> followerIds = snapshot.docs.map((doc) => doc['followerId'] as String).toList();
      
      if (followerIds.isEmpty) return [];
      
      QuerySnapshot usersSnapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: followerIds)
          .get();
      
      return usersSnapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return User.fromJson(data);
      }).toList();
    });
  }

  // Get following list
  Stream<List<User>> getFollowing(String userId) {
    return _firestore
        .collection('follows')
        .where('followerId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      List<String> followingIds = snapshot.docs.map((doc) => doc['followingId'] as String).toList();
      
      if (followingIds.isEmpty) return [];
      
      QuerySnapshot usersSnapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereIn: followingIds)
          .get();
      
      return usersSnapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return User.fromJson(data);
      }).toList();
    });
  }

  // Get follow requests
  Stream<List<FollowRequest>> getFollowRequests(String userId) {
    return _firestore
        .collection('follow_requests')
        .where('targetUserId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      List<FollowRequest> requests = [];
      
      for (DocumentSnapshot doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String requesterId = data['requesterId'];
        
        // Get requester user data
        DocumentSnapshot requesterDoc = await _firestore.collection('users').doc(requesterId).get();
        if (requesterDoc.exists) {
          User requester = User.fromJson(requesterDoc.data() as Map<String, dynamic>);
          
          requests.add(FollowRequest(
            id: doc.id,
            requesterId: requesterId,
            targetUserId: data['targetUserId'],
            requester: requester,
            createdAt: (data['createdAt'] as Timestamp).toDate(),
            status: data['status'],
          ));
        }
      }
      
      return requests;
    });
  }

  // Accept follow request
  Future<FollowResult> acceptFollowRequest(String requestId) async {
    try {
      DocumentSnapshot requestDoc = await _firestore.collection('follow_requests').doc(requestId).get();
      
      if (!requestDoc.exists) {
        return FollowResult(
          success: false,
          error: 'Follow request not found',
        );
      }

      Map<String, dynamic> requestData = requestDoc.data() as Map<String, dynamic>;
      String requesterId = requestData['requesterId'];
      String targetUserId = requestData['targetUserId'];

      // Update request status
      await _firestore.collection('follow_requests').doc(requestId).update({
        'status': 'accepted',
        'respondedAt': DateTime.now(),
      });

      // Perform follow operation
      await _firestore.runTransaction((transaction) async {
        // Update requester's following list
        DocumentReference requesterRef = _firestore.collection('users').doc(requesterId);
        DocumentSnapshot requesterDoc = await transaction.get(requesterRef);
        
        if (requesterDoc.exists) {
          User requesterData = User.fromJson(requesterDoc.data() as Map<String, dynamic>);
          List<String> newFollowing = List.from(requesterData.following);
          newFollowing.add(targetUserId);
          
          transaction.update(requesterRef, {
            'following': newFollowing,
            'followingCount': newFollowing.length,
          });
        }

        // Update target user's followers list
        DocumentReference targetUserRef = _firestore.collection('users').doc(targetUserId);
        DocumentSnapshot targetUserDoc = await transaction.get(targetUserRef);
        
        if (targetUserDoc.exists) {
          User targetUserData = User.fromJson(targetUserDoc.data() as Map<String, dynamic>);
          List<String> newFollowers = List.from(targetUserData.followers);
          newFollowers.add(requesterId);
          
          transaction.update(targetUserRef, {
            'followers': newFollowers,
            'followersCount': newFollowers.length,
          });
        }

        // Create follow relationship document
        await _firestore.collection('follows').add({
          'followerId': requesterId,
          'followingId': targetUserId,
          'createdAt': DateTime.now(),
        });
      });

      return FollowResult(
        success: true,
        message: 'Follow request accepted',
      );
    } catch (e) {
      return FollowResult(
        success: false,
        error: 'Failed to accept follow request: $e',
      );
    }
  }

  // Decline follow request
  Future<FollowResult> declineFollowRequest(String requestId) async {
    try {
      await _firestore.collection('follow_requests').doc(requestId).update({
        'status': 'declined',
        'respondedAt': DateTime.now(),
      });

      return FollowResult(
        success: true,
        message: 'Follow request declined',
      );
    } catch (e) {
      return FollowResult(
        success: false,
        error: 'Failed to decline follow request: $e',
      );
    }
  }

  // Send follow notification
  Future<void> _sendFollowNotification(String followerId, String targetUserId) async {
    try {
      // Get follower user data
      DocumentSnapshot followerDoc = await _firestore.collection('users').doc(followerId).get();
      if (!followerDoc.exists) return;

      User follower = User.fromJson(followerDoc.data() as Map<String, dynamic>);

      // Create notification
      await _firestore.collection('notifications').add({
        'userId': targetUserId,
        'type': 'follow',
        'title': 'New Follower',
        'body': '${follower.fullName} started following you',
        'data': {
          'followerId': followerId,
          'followerName': follower.fullName,
          'followerUsername': follower.username,
          'followerAvatar': follower.avatarUrl,
        },
        'createdAt': DateTime.now(),
        'isRead': false,
      });
    } catch (e) {
      print('Failed to send follow notification: $e');
    }
  }

  // Get follow suggestions
  Future<List<User>> getFollowSuggestions(String userId, {int limit = 10}) async {
    try {
      // Get users that current user is not following
      QuerySnapshot followingDocs = await _firestore
          .collection('follows')
          .where('followerId', isEqualTo: userId)
          .get();
      
      List<String> followingIds = followingDocs.docs.map((doc) => doc['followingId'] as String).toList();
      followingIds.add(userId); // Add current user to exclude

      QuerySnapshot suggestionDocs = await _firestore
          .collection('users')
          .where(FieldPath.documentId, whereNotIn: followingIds.isEmpty ? [''] : followingIds)
          .orderBy('followersCount', descending: true)
          .limit(limit)
          .get();

      return suggestionDocs.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return User.fromJson(data);
      }).toList();
    } catch (e) {
      print('Failed to get follow suggestions: $e');
      return [];
    }
  }
}

class FollowResult {
  final bool success;
  final bool? isFollowing;
  final bool? isRequestSent;
  final String? error;
  final String? message;

  FollowResult({
    required this.success,
    this.isFollowing,
    this.isRequestSent,
    this.error,
    this.message,
  });
}

class FollowRequest {
  final String id;
  final String requesterId;
  final String targetUserId;
  final User requester;
  final DateTime createdAt;
  final String status;

  FollowRequest({
    required this.id,
    required this.requesterId,
    required this.targetUserId,
    required this.requester,
    required this.createdAt,
    required this.status,
  });
}
