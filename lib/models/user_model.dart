import 'package:json_annotation/json_annotation.dart';

part 'user_model.g.dart';

@JsonSerializable()
class User {
  final String id;
  final String username;
  final String email;
  final String fullName;
  final String bio;
  final String avatarUrl;
  final String? coverImageUrl;
  final bool isVerified;
  final bool isPrivate;
  final List<String> followers;
  final List<String> following;
  final List<String> blockedUsers;
  final List<String> mutedUsers;
  final DateTime createdAt;
  final DateTime lastActiveAt;
  final Map<String, dynamic> preferences;
  final int postsCount;
  final int followersCount;
  final int followingCount;

  const User({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    this.bio = '',
    this.avatarUrl = '',
    this.coverImageUrl,
    this.isVerified = false,
    this.isPrivate = false,
    this.followers = const [],
    this.following = const [],
    this.blockedUsers = const [],
    this.mutedUsers = const [],
    required this.createdAt,
    required this.lastActiveAt,
    this.preferences = const {},
    this.postsCount = 0,
    this.followersCount = 0,
    this.followingCount = 0,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  Map<String, dynamic> toJson() => _$UserToJson(this);

  User copyWith({
    String? id,
    String? username,
    String? email,
    String? fullName,
    String? bio,
    String? avatarUrl,
    String? coverImageUrl,
    bool? isVerified,
    bool? isPrivate,
    List<String>? followers,
    List<String>? following,
    List<String>? blockedUsers,
    List<String>? mutedUsers,
    DateTime? createdAt,
    DateTime? lastActiveAt,
    Map<String, dynamic>? preferences,
    int? postsCount,
    int? followersCount,
    int? followingCount,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      isVerified: isVerified ?? this.isVerified,
      isPrivate: isPrivate ?? this.isPrivate,
      followers: followers ?? this.followers,
      following: following ?? this.following,
      blockedUsers: blockedUsers ?? this.blockedUsers,
      mutedUsers: mutedUsers ?? this.mutedUsers,
      createdAt: createdAt ?? this.createdAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      preferences: preferences ?? this.preferences,
      postsCount: postsCount ?? this.postsCount,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
    );
  }

  bool isFollowing(String userId) {
    return following.contains(userId);
  }

  bool isBlocking(String userId) {
    return blockedUsers.contains(userId);
  }

  bool isMuted(String userId) {
    return mutedUsers.contains(userId);
  }
}
