import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import '../models/comment_model.dart';

class CommentService {
  static final CommentService _instance = CommentService._internal();
  factory CommentService() => _instance;
  CommentService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get comments for a post
  Stream<List<Comment>> getComments(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .where('isDeleted', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return Comment.fromJson(data);
      }).toList();
    });
  }

  // Get replies for a comment
  Stream<List<Comment>> getReplies(String postId, String parentCommentId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .where('parentCommentId', isEqualTo: parentCommentId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data();
        data['id'] = doc.id;
        return Comment.fromJson(data);
      }).toList();
    });
  }

  // Add a comment
  Future<CommentResult> addComment({
    required String postId,
    required String content,
    String? parentCommentId,
    required auth.User currentUser,
  }) async {
    try {
      if (content.trim().isEmpty) {
        return CommentResult(
          success: false,
          error: 'Comment cannot be empty',
        );
      }

      // Extract mentions from content
      List<String> mentions = _extractMentions(content);

      String commentId = _firestore.collection('posts').doc(postId).collection('comments').doc().id;

      Comment comment = Comment(
        id: commentId,
        postId: postId,
        authorId: currentUser.uid,
        authorName: currentUser.displayName ?? 'Anonymous',
        authorUsername: currentUser.email?.split('@')[0] ?? 'anonymous',
        authorAvatar: currentUser.photoURL ?? 'https://picsum.photos/seed/${currentUser.uid}/40/40.jpg',
        content: content.trim(),
        mentions: mentions,
        createdAt: DateTime.now(),
        parentCommentId: parentCommentId,
      );

      await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .set(comment.toJson());

      // Update post comment count
      await _updatePostCommentCount(postId, 1);

      // Send notifications for mentions
      if (mentions.isNotEmpty) {
        await _sendMentionNotifications(postId, commentId, mentions, currentUser);
      }

      return CommentResult(
        success: true,
        comment: comment,
      );
    } catch (e) {
      return CommentResult(
        success: false,
        error: 'Failed to add comment: $e',
      );
    }
  }

  // Edit a comment
  Future<CommentResult> editComment({
    required String postId,
    required String commentId,
    required String newContent,
    required auth.User currentUser,
  }) async {
    try {
      if (newContent.trim().isEmpty) {
        return CommentResult(
          success: false,
          error: 'Comment cannot be empty',
        );
      }

      DocumentSnapshot commentDoc = await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .get();

      if (!commentDoc.exists) {
        return CommentResult(
          success: false,
          error: 'Comment not found',
        );
      }

      Comment comment = Comment.fromJson(commentDoc.data() as Map<String, dynamic>);
      
      if (comment.authorId != currentUser.uid) {
        return CommentResult(
          success: false,
          error: 'You can only edit your own comments',
        );
      }

      // Extract mentions from new content
      List<String> mentions = _extractMentions(newContent);

      Comment updatedComment = comment.copyWith(
        content: newContent.trim(),
        mentions: mentions,
        updatedAt: DateTime.now(),
        isEdited: true,
      );

      await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .update(updatedComment.toJson());

      return CommentResult(
        success: true,
        comment: updatedComment,
      );
    } catch (e) {
      return CommentResult(
        success: false,
        error: 'Failed to edit comment: $e',
      );
    }
  }

  // Delete a comment
  Future<CommentResult> deleteComment({
    required String postId,
    required String commentId,
    required auth.User currentUser,
  }) async {
    try {
      DocumentSnapshot commentDoc = await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .get();

      if (!commentDoc.exists) {
        return CommentResult(
          success: false,
          error: 'Comment not found',
        );
      }

      Comment comment = Comment.fromJson(commentDoc.data() as Map<String, dynamic>);
      
      if (comment.authorId != currentUser.uid) {
        return CommentResult(
          success: false,
          error: 'You can only delete your own comments',
        );
      }

      // Soft delete
      await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .update({'isDeleted': true});

      // Update post comment count
      await _updatePostCommentCount(postId, -1);

      return CommentResult(
        success: true,
        message: 'Comment deleted successfully',
      );
    } catch (e) {
      return CommentResult(
        success: false,
        error: 'Failed to delete comment: $e',
      );
    }
  }

  // Like/unlike a comment
  Future<CommentResult> toggleLike({
    required String postId,
    required String commentId,
    required auth.User currentUser,
  }) async {
    try {
      DocumentSnapshot commentDoc = await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .get();

      if (!commentDoc.exists) {
        return CommentResult(
          success: false,
          error: 'Comment not found',
        );
      }

      Comment comment = Comment.fromJson(commentDoc.data() as Map<String, dynamic>);
      List<String> likedBy = List.from(comment.likedBy);
      bool isLiked = likedBy.contains(currentUser.uid);

      if (isLiked) {
        likedBy.remove(currentUser.uid);
      } else {
        likedBy.add(currentUser.uid);
      }

      Comment updatedComment = comment.copyWith(
        likedBy: likedBy,
        likes: likedBy.length,
      );

      await _firestore
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .doc(commentId)
          .update(updatedComment.toJson());

      return CommentResult(
        success: true,
        comment: updatedComment,
        message: isLiked ? 'Comment unliked' : 'Comment liked',
      );
    } catch (e) {
      return CommentResult(
        success: false,
        error: 'Failed to toggle like: $e',
      );
    }
  }

  // Extract @mentions from content
  List<String> _extractMentions(String content) {
    RegExp mentionRegex = RegExp(r'@(\w+)');
    Iterable<Match> matches = mentionRegex.allMatches(content);
    return matches.map((match) => match.group(1)!).toList();
  }

  // Update post comment count
  Future<void> _updatePostCommentCount(String postId, int change) async {
    try {
      DocumentReference postRef = _firestore.collection('posts').doc(postId);
      await _firestore.runTransaction((transaction) async {
        DocumentSnapshot postDoc = await transaction.get(postRef);
        if (postDoc.exists) {
          int currentCount = postDoc.get('comments') ?? 0;
          transaction.update(postRef, {'comments': currentCount + change});
        }
      });
    } catch (e) {
      print('Failed to update comment count: $e');
    }
  }

  // Send mention notifications
  Future<void> _sendMentionNotifications(
    String postId,
    String commentId,
    List<String> mentions,
    auth.User currentUser,
  ) async {
    // TODO: Implement notification system
    for (String username in mentions) {
      // Find user by username and send notification
      print('Sending mention notification to @$username');
    }
  }

  // Report a comment
  Future<CommentResult> reportComment({
    required String postId,
    required String commentId,
    required String reason,
    required auth.User currentUser,
  }) async {
    try {
      await _firestore.collection('reports').add({
        'type': 'comment',
        'itemId': commentId,
        'postId': postId,
        'reporterId': currentUser.uid,
        'reason': reason,
        'createdAt': DateTime.now(),
        'status': 'pending',
      });

      return CommentResult(
        success: true,
        message: 'Comment reported successfully',
      );
    } catch (e) {
      return CommentResult(
        success: false,
        error: 'Failed to report comment: $e',
      );
    }
  }
}

class CommentResult {
  final bool success;
  final Comment? comment;
  final String? error;
  final String? message;

  CommentResult({
    required this.success,
    this.comment,
    this.error,
    this.message,
  });
}
