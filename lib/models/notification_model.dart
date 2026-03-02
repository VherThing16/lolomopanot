import 'package:json_annotation/json_annotation.dart';

part 'notification_model.g.dart';

enum NotificationType {
  like,
  comment,
  follow,
  mention,
  message,
  post,
  story,
  follow_request,
  follow_accepted,
  system,
}

@JsonSerializable()
class AppNotification {
  final String id;
  final String userId;
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic>? data;
  final DateTime createdAt;
  final DateTime? readAt;
  final bool isRead;
  final String? imageUrl;
  final String? actionUrl;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.data,
    required this.createdAt,
    this.readAt,
    this.isRead = false,
    this.imageUrl,
    this.actionUrl,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => _$AppNotificationFromJson(json);
  Map<String, dynamic> toJson() => _$AppNotificationToJson(this);

  AppNotification copyWith({
    String? id,
    String? userId,
    NotificationType? type,
    String? title,
    String? body,
    Map<String, dynamic>? data,
    DateTime? createdAt,
    DateTime? readAt,
    bool? isRead,
    String? imageUrl,
    String? actionUrl,
  }) {
    return AppNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      data: data ?? this.data,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt ?? this.readAt,
      isRead: isRead ?? this.isRead,
      imageUrl: imageUrl ?? this.imageUrl,
      actionUrl: actionUrl ?? this.actionUrl,
    );
  }

  // Get notification icon based on type
  String get icon {
    switch (type) {
      case NotificationType.like:
        return '❤️';
      case NotificationType.comment:
        return '💬';
      case NotificationType.follow:
        return '👤';
      case NotificationType.mention:
        return '@';
      case NotificationType.message:
        return '✉️';
      case NotificationType.post:
        return '📝';
      case NotificationType.story:
        return '📸';
      case NotificationType.follow_request:
        return '⏳';
      case NotificationType.follow_accepted:
        return '✅';
      case NotificationType.system:
        return '⚙️';
    }
  }

  // Get notification color based on type
  String get colorHex {
    switch (type) {
      case NotificationType.like:
        return '#FF6B9D';
      case NotificationType.comment:
        return '#4A90E2';
      case NotificationType.follow:
        return '#7B68EE';
      case NotificationType.mention:
        return '#FFA500';
      case NotificationType.message:
        return '#32CD32';
      case NotificationType.post:
        return '#9370DB';
      case NotificationType.story:
        return '#FF1493';
      case NotificationType.follow_request:
        return '#FFD700';
      case NotificationType.follow_accepted:
        return '#00CED1';
      case NotificationType.system:
        return '#808080';
    }
  }
}
