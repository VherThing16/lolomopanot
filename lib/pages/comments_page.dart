import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../models/comment_model.dart';
import '../services/comment_service.dart';

class CommentsPage extends StatefulWidget {
  final String postId;
  final String postAuthorId;

  const CommentsPage({
    required this.postId,
    required this.postAuthorId,
  });

  @override
  _CommentsPageState createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  final CommentService _commentService = CommentService();
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  bool _isLoading = false;
  bool _isReplying = false;
  String? _replyingToCommentId;
  String? _replyingToUsername;

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _addComment({String? parentCommentId}) async {
    if (_commentController.text.trim().isEmpty) return;

    auth.User? currentUser = auth.FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    setState(() => _isLoading = true);

    try {
      CommentResult result = await _commentService.addComment(
        postId: widget.postId,
        content: _commentController.text,
        parentCommentId: parentCommentId,
        currentUser: currentUser,
      );

      if (result.success) {
        _commentController.clear();
        setState(() {
          _isReplying = false;
          _replyingToCommentId = null;
          _replyingToUsername = null;
        });
        
        // Scroll to bottom
        Future.delayed(Duration(milliseconds: 100), () {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.error ?? 'Failed to add comment')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _startReply(Comment comment) {
    setState(() {
      _isReplying = true;
      _replyingToCommentId = comment.id;
      _replyingToUsername = comment.authorUsername;
      _commentController.text = '@${comment.authorUsername} ';
    });
    
    FocusScope.of(context).requestFocus(FocusNode());
  }

  void _cancelReply() {
    setState(() {
      _isReplying = false;
      _replyingToCommentId = null;
      _replyingToUsername = null;
      _commentController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('Comments'),
        actions: [
          IconButton(
            icon: Icon(Icons.sort, color: Colors.white),
            onPressed: () {
              // TODO: Show sort options
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Comments list
          Expanded(
            child: StreamBuilder<List<Comment>>(
              stream: _commentService.getComments(widget.postId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(color: Color(0xFFFF6B9D)),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading comments',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }

                List<Comment> comments = snapshot.data ?? [];

                if (comments.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.comment_outlined,
                          size: 64,
                          color: Colors.grey[600],
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No comments yet',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Be the first to comment!',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.symmetric(vertical: 8),
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    return CommentWidget(
                      comment: comments[index],
                      postId: widget.postId,
                      onReply: _startReply,
                      isReplyingTo: _replyingToCommentId == comments[index].id,
                    );
                  },
                );
              },
            ),
          ),

          // Reply indicator
          if (_isReplying)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                border: Border(top: BorderSide(color: Colors.grey[800]!)),
              ),
              child: Row(
                children: [
                  Icon(Icons.reply, color: Color(0xFFFF6B9D), size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Replying to @$_replyingToUsername',
                      style: TextStyle(color: Color(0xFFFF6B9D)),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.grey[400], size: 20),
                    onPressed: _cancelReply,
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                ],
              ),
            ),

          // Comment input
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black,
              border: Border(top: BorderSide(color: Colors.grey[800]!)),
            ),
            child: Row(
              children: [
                // User avatar
                CircleAvatar(
                  radius: 20,
                  backgroundImage: CachedNetworkImageProvider(
                    auth.FirebaseAuth.instance.currentUser?.photoURL ?? 
                    'https://picsum.photos/seed/user/40/40.jpg',
                  ),
                ),
                SizedBox(width: 12),

                // Text input
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    style: TextStyle(color: Colors.white),
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(
                      hintText: _isReplying ? 'Add a reply...' : 'Add a comment...',
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),

                SizedBox(width: 8),

                // Send button
                IconButton(
                  onPressed: _isLoading ? null : () {
                    if (_isReplying) {
                      _addComment(parentCommentId: _replyingToCommentId);
                    } else {
                      _addComment();
                    }
                  },
                  icon: _isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Color(0xFFFF6B9D),
                            strokeWidth: 2,
                          ),
                        )
                      : Icon(
                          Icons.send,
                          color: Color(0xFFFF6B9D),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CommentWidget extends StatefulWidget {
  final Comment comment;
  final String postId;
  final Function(Comment) onReply;
  final bool isReplyingTo;

  const CommentWidget({
    required this.comment,
    required this.postId,
    required this.onReply,
    this.isReplyingTo = false,
  });

  @override
  _CommentWidgetState createState() => _CommentWidgetState();
}

class _CommentWidgetState extends State<CommentWidget> {
  final CommentService _commentService = CommentService();
  bool _showReplies = false;
  bool _isEditing = false;
  final TextEditingController _editController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _editController.text = widget.comment.content;
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  Future<void> _toggleLike() async {
    auth.User? currentUser = auth.FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    CommentResult result = await _commentService.toggleLike(
      postId: widget.postId,
      commentId: widget.comment.id,
      currentUser: currentUser,
    );

    if (!result.success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Failed to toggle like')),
      );
    }
  }

  Future<void> _deleteComment() async {
    final bool confirm = (await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Comment'),
        content: Text('Are you sure you want to delete this comment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    )) ?? false;

    if (confirm != true) return;

    auth.User? currentUser = auth.FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    CommentResult result = await _commentService.deleteComment(
      postId: widget.postId,
      commentId: widget.comment.id,
      currentUser: currentUser,
    );

    if (!result.success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Failed to delete comment')),
      );
    }
  }

  Future<void> _saveEdit() async {
    if (_editController.text.trim().isEmpty) return;

    auth.User? currentUser = auth.FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    CommentResult result = await _commentService.editComment(
      postId: widget.postId,
      commentId: widget.comment.id,
      newContent: _editController.text,
      currentUser: currentUser,
    );

    if (result.success) {
      setState(() => _isEditing = false);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Failed to edit comment')),
      );
    }
  }

  void _showMoreOptions() {
    auth.User? currentUser = auth.FirebaseAuth.instance.currentUser;
    bool isAuthor = (currentUser?.uid == widget.comment.authorId) ?? false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.reply, color: Colors.white),
            title: Text('Reply', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              widget.onReply(widget.comment);
            },
          ),
          if (isAuthor) ...[
            ListTile(
              leading: Icon(Icons.edit, color: Colors.white),
              title: Text('Edit', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                setState(() => _isEditing = true);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete, color: Colors.red),
              title: Text('Delete', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _deleteComment();
              },
            ),
          ],
          ListTile(
            leading: Icon(Icons.flag, color: Colors.white),
            title: Text('Report', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              // TODO: Implement report dialog
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    auth.User? currentUser = auth.FirebaseAuth.instance.currentUser;
    bool isAuthor = (currentUser?.uid == widget.comment.authorId) ?? false;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: widget.isReplyingTo ? Colors.grey[900] : Colors.grey[800]?.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: widget.isReplyingTo 
            ? Border.all(color: Color(0xFFFF6B9D), width: 1)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Comment header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Author avatar
              CircleAvatar(
                radius: 20,
                backgroundImage: CachedNetworkImageProvider(widget.comment.authorAvatar),
              ),
              SizedBox(width: 12),

              // Comment content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Author info
                    Row(
                      children: [
                        Text(
                          widget.comment.authorName,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(width: 4),
                        Text(
                          '@${widget.comment.authorUsername}',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          '·',
                          style: TextStyle(color: Colors.grey[400]),
                        ),
                        SizedBox(width: 8),
                        Text(
                          timeago.format(widget.comment.createdAt),
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                        if (widget.comment.isEdited) ...[
                          SizedBox(width: 4),
                          Text(
                            '(edited)',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),

                    SizedBox(height: 4),

                    // Comment text
                    if (_isEditing)
                      TextField(
                        controller: _editController,
                        style: TextStyle(color: Colors.white),
                        maxLines: 3,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderSide: BorderSide(color: Color(0xFFFF6B9D)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(color: Color(0xFFFF6B9D)),
                          ),
                        ),
                      )
                    else
                      Text(
                        widget.comment.displayContent,
                        style: TextStyle(
                          color: widget.comment.isDeleted ? Colors.grey[500] : Colors.white,
                          fontSize: 14,
                        ),
                      ),

                    if (_isEditing) ...[
                      SizedBox(height: 8),
                      Row(
                        children: [
                          TextButton(
                            onPressed: _saveEdit,
                            child: Text('Save', style: TextStyle(color: Color(0xFFFF6B9D))),
                          ),
                          SizedBox(width: 8),
                          TextButton(
                            onPressed: () {
                              setState(() => _isEditing = false);
                              _editController.text = widget.comment.content;
                            },
                            child: Text('Cancel', style: TextStyle(color: Colors.grey[400])),
                          ),
                        ],
                      ),
                    ],

                    SizedBox(height: 8),

                    // Comment actions
                    Row(
                      children: [
                        // Like button
                        GestureDetector(
                          onTap: _toggleLike,
                          child: Row(
                            children: [
                              Icon(
                                widget.comment.isLikedBy(currentUser?.uid ?? '')
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: widget.comment.isLikedBy(currentUser?.uid ?? '')
                                    ? Colors.red
                                    : Colors.grey[400],
                                size: 16,
                              ),
                              SizedBox(width: 4),
                              Text(
                                widget.comment.likes.toString(),
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(width: 16),

                        // Reply button
                        GestureDetector(
                          onTap: () => widget.onReply(widget.comment),
                          child: Text(
                            'Reply',
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 12,
                            ),
                          ),
                        ),

                        Spacer(),

                        // More options
                        GestureDetector(
                          onTap: _showMoreOptions,
                          child: Icon(
                            Icons.more_horiz,
                            color: Colors.grey[400],
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Replies section
          if (widget.comment.hasReplies) ...[
            SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                setState(() => _showReplies = !_showReplies);
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey[800]?.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showReplies ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      color: Color(0xFFFF6B9D),
                      size: 16,
                    ),
                    SizedBox(width: 4),
                    Text(
                      '${widget.comment.totalReplies} ${widget.comment.totalReplies == 1 ? 'reply' : 'replies'}',
                      style: TextStyle(
                        color: Color(0xFFFF6B9D),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_showReplies)
              StreamBuilder<List<Comment>>(
                stream: _commentService.getReplies(widget.postId, widget.comment.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Padding(
                      padding: EdgeInsets.only(left: 52, top: 8),
                      child: CircularProgressIndicator(color: Color(0xFFFF6B9D), strokeWidth: 2),
                    );
                  }

                  List<Comment> replies = snapshot.data ?? [];

                  return Column(
                    children: replies.map((reply) {
                      return Padding(
                        padding: EdgeInsets.only(left: 52, top: 8),
                        child: CommentWidget(
                          comment: reply,
                          postId: widget.postId,
                          onReply: widget.onReply,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}
