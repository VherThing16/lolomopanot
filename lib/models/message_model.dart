import 'package:json_annotation/json_annotation.dart';

part 'message_model.g.dart';

enum MessageType {
  text,
  image,
  video,
  audio,
  file,
  location,
  contact,
  system,
}

enum MessageStatus {
  sending,
  sent,
  delivered,
  read,
  failed,
}

@JsonSerializable()
class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String receiverId;
  final MessageType type;
  final String content;
  final String? mediaUrl;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime? editedAt;
  final MessageStatus status;
  final bool isEdited;
  final bool isDeleted;
  final String? replyToMessageId;
  final Message? replyToMessage;

  const Message({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.receiverId,
    required this.type,
    required this.content,
    this.mediaUrl,
    this.metadata,
    required this.createdAt,
    this.editedAt,
    this.status = MessageStatus.sending,
    this.isEdited = false,
    this.isDeleted = false,
    this.replyToMessageId,
    this.replyToMessage,
  });

  factory Message.fromJson(Map<String, dynamic> json) => _$MessageFromJson(json);
  Map<String, dynamic> toJson() => _$MessageToJson(this);

  Message copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? receiverId,
    MessageType? type,
    String? content,
    String? mediaUrl,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    DateTime? editedAt,
    MessageStatus? status,
    bool? isEdited,
    bool? isDeleted,
    String? replyToMessageId,
    Message? replyToMessage,
  }) {
    return Message(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      type: type ?? this.type,
      content: content ?? this.content,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      editedAt: editedAt ?? this.editedAt,
      status: status ?? this.status,
      isEdited: isEdited ?? this.isEdited,
      isDeleted: isDeleted ?? this.isDeleted,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      replyToMessage: replyToMessage ?? this.replyToMessage,
    );
  }

  String get displayContent {
    if (isDeleted) {
      return '[deleted]';
    }
    
    switch (type) {
      case MessageType.text:
        return content;
      case MessageType.image:
        return '📷 Image';
      case MessageType.video:
        return '🎥 Video';
      case MessageType.audio:
        return '🎵 Audio';
      case MessageType.file:
        return '📎 File';
      case MessageType.location:
        return '📍 Location';
      case MessageType.contact:
        return '👤 Contact';
      case MessageType.system:
        return content;
    }
  }

  bool get isFromMe {
    // This would be set based on current user
    return false;
  }
}

@JsonSerializable()
class Chat {
  final String id;
  final List<String> participantIds;
  final String? lastMessageId;
  final Message? lastMessage;
  final DateTime lastMessageAt;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final Map<String, int> unreadCounts;
  final bool isArchived;
  final bool isMuted;
  final String? chatName;
  final String? chatAvatar;

  const Chat({
    required this.id,
    required this.participantIds,
    this.lastMessageId,
    this.lastMessage,
    required this.lastMessageAt,
    this.metadata = const {},
    required this.createdAt,
    this.unreadCounts = const {},
    this.isArchived = false,
    this.isMuted = false,
    this.chatName,
    this.chatAvatar,
  });

  factory Chat.fromJson(Map<String, dynamic> json) => _$ChatFromJson(json);
  Map<String, dynamic> toJson() => _$ChatToJson(this);

  Chat copyWith({
    String? id,
    List<String>? participantIds,
    String? lastMessageId,
    Message? lastMessage,
    DateTime? lastMessageAt,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
    Map<String, int>? unreadCounts,
    bool? isArchived,
    bool? isMuted,
    String? chatName,
    String? chatAvatar,
  }) {
    return Chat(
      id: id ?? this.id,
      participantIds: participantIds ?? this.participantIds,
      lastMessageId: lastMessageId ?? this.lastMessageId,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      unreadCounts: unreadCounts ?? this.unreadCounts,
      isArchived: isArchived ?? this.isArchived,
      isMuted: isMuted ?? this.isMuted,
      chatName: chatName ?? this.chatName,
      chatAvatar: chatAvatar ?? this.chatAvatar,
    );
  }

  bool get isGroupChat => participantIds.length > 2;
  
  int get totalUnreadCount {
    return unreadCounts.values.fold(0, (sum, count) => sum + count);
  }
}
