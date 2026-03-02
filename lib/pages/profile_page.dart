import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart' as auth;
import '../models/user_model.dart';
import '../services/auth_service.dart';

class ProfilePage extends StatefulWidget {
  final String? userId;
  final bool isCurrentUser;

  ProfilePage({this.userId, this.isCurrentUser = false}) : assert(userId != null || isCurrentUser);

  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AuthService _authService = AuthService();
  final ImagePicker _imagePicker = ImagePicker();
  
  User? _user;
  bool _isLoading = true;
  bool _isFollowing = false;
  bool _isEditingProfile = false;
  int _postsCount = 0;
  int _followersCount = 0;
  int _followingCount = 0;

  // Edit profile controllers
  final _bioController = TextEditingController();
  final _fullNameController = TextEditingController();

  User _fallbackUserFromAuth(auth.User firebaseUser) {
    final username = (firebaseUser.email ?? 'user').split('@').first;
    final now = DateTime.now();
    return User(
      id: firebaseUser.uid,
      username: username,
      fullName: firebaseUser.displayName ?? username,
      email: firebaseUser.email ?? '',
      bio: '',
      avatarUrl: firebaseUser.photoURL ?? '',
      coverImageUrl: '',
      followersCount: 0,
      followingCount: 0,
      postsCount: 0,
      isVerified: false,
      createdAt: now,
      lastActiveAt: now,
    );
  }

  Future<void> _ensureCurrentUserProfileExists() async {
    final firebaseUser = auth.FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return;

    final current = _user ?? _fallbackUserFromAuth(firebaseUser);
    final result = await _authService.updateProfile(
      fullName: current.fullName.isNotEmpty ? current.fullName : (firebaseUser.displayName ?? ''),
      bio: current.bio,
      avatarUrl: current.avatarUrl,
      coverImageUrl: current.coverImageUrl,
    );

    if (!mounted) return;
    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Failed to create profile')),
      );
      return;
    }

    await _loadUserData();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _bioController.dispose();
    _fullNameController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      User? user;
      if (widget.isCurrentUser) {
        user = _authService.currentUser;
        user ??= await _loadCurrentUserFromFirestore();
      } else {
        // TODO: Load user data from Firestore
        user = await _authService.getUserData(widget.userId!);
      }

      if (user != null) {
        final loadedUser = user;
        setState(() {
          _user = loadedUser;
          _postsCount = loadedUser.postsCount;
          _followersCount = loadedUser.followersCount;
          _followingCount = loadedUser.followingCount;
          _isFollowing = _authService.currentUser?.isFollowing(loadedUser.id) ?? false;
          _bioController.text = loadedUser.bio;
          _fullNameController.text = loadedUser.fullName;
        });
      } else if (widget.isCurrentUser) {
        final firebaseUser = auth.FirebaseAuth.instance.currentUser;
        if (firebaseUser != null) {
          final loadedUser = _fallbackUserFromAuth(firebaseUser);
          setState(() {
            _user = loadedUser;
            _postsCount = loadedUser.postsCount;
            _followersCount = loadedUser.followersCount;
            _followingCount = loadedUser.followingCount;
            _isFollowing = false;
            _bioController.text = loadedUser.bio;
            _fullNameController.text = loadedUser.fullName;
          });
        }
      }
    } catch (e) {
      print('Error loading user data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<User?> _loadCurrentUserFromFirestore() async {
    final uid = auth.FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return _authService.getUserData(uid);
  }

  Future<void> _pickCoverImage() async {
    if (kIsWeb) return;

    try {
      final XFile? image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image != null && _user != null) {
        // TODO: Upload image to Firebase Storage
        String coverImageUrl = 'https://picsum.photos/seed/cover_${_user!.id}/1200/400.jpg';
        
        AuthResult result = await _authService.updateProfile(coverImageUrl: coverImageUrl);
        if (result.success) {
          await _loadUserData();
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update cover image')),
      );
    }
  }

  Future<void> _pickProfileImage() async {
    if (kIsWeb) return;

    try {
      final XFile? image = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (image != null && _user != null) {
        // TODO: Upload image to Firebase Storage
        String avatarUrl = 'https://picsum.photos/seed/avatar_${_user!.id}/200/200.jpg';
        
        AuthResult result = await _authService.updateProfile(avatarUrl: avatarUrl);
        if (result.success) {
          await _loadUserData();
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update profile picture')),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (_user == null) return;

    try {
      AuthResult result = await _authService.updateProfile(
        fullName: _fullNameController.text.trim(),
        bio: _bioController.text.trim(),
      );

      if (result.success) {
        setState(() => _isEditingProfile = false);
        await _loadUserData();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile updated successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.error ?? 'Failed to update profile')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update profile')),
      );
    }
  }

  Future<void> _toggleFollow() async {
    if (_user == null || widget.isCurrentUser) return;

    try {
      // TODO: Implement follow/unfollow functionality
      setState(() {
        _isFollowing = !_isFollowing;
        if (_isFollowing) {
          _followersCount++;
        } else {
          _followersCount--;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isFollowing ? 'Following ${_user!.username}' : 'Unfollowed ${_user!.username}'),
        ),
      );
    } catch (e) {
      setState(() => _isFollowing = !_isFollowing);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to follow/unfollow')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFFF6B9D)),
        ),
      );
    }

    if (_user == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'User not found',
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 12),
                if (widget.isCurrentUser)
                  ElevatedButton(
                    onPressed: _ensureCurrentUserProfileExists,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFFFF6B9D),
                      foregroundColor: Colors.white,
                    ),
                    child: Text('Create my profile'),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollView(
        slivers: [
          // App bar
          SliverAppBar(
            backgroundColor: Colors.black,
            elevation: 0,
            pinned: true,
            actions: [
              if (widget.isCurrentUser) ...[
                IconButton(
                  icon: Icon(Icons.edit, color: Colors.white),
                  onPressed: () {
                    setState(() => _isEditingProfile = !_isEditingProfile);
                  },
                ),
                IconButton(
                  icon: Icon(Icons.settings, color: Colors.white),
                  onPressed: () {
                    // TODO: Navigate to settings
                  },
                ),
              ] else ...[
                IconButton(
                  icon: Icon(Icons.more_vert, color: Colors.white),
                  onPressed: () {
                    // TODO: Show more options
                  },
                ),
              ],
            ],
          ),

          // Profile header
          SliverToBoxAdapter(
            child: Column(
              children: [
                // Cover image
                Container(
                  height: 200,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      if (_user!.coverImageUrl != null && _user!.coverImageUrl!.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: _user!.coverImageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[900],
                            child: Center(
                              child: CircularProgressIndicator(color: Color(0xFFFF6B9D)),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[900],
                            child: Icon(Icons.image, color: Colors.grey[600], size: 50),
                          ),
                        )
                      else
                        Container(
                          color: Colors.grey[900],
                          child: Icon(Icons.image, color: Colors.grey[600], size: 50),
                        ),
                      
                      if (widget.isCurrentUser)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: _pickCoverImage,
                            child: Container(
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.camera_alt, color: Colors.white, size: 20),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Profile info
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Profile picture and edit button
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Profile picture
                          GestureDetector(
                            onTap: widget.isCurrentUser ? _pickProfileImage : null,
                            child: Stack(
                              children: [
                                Container(
                                  width: 100,
                                  height: 100,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 4),
                                  ),
                                  child: ClipOval(
                                    child: CachedNetworkImage(
                                      imageUrl: _user!.avatarUrl.isNotEmpty
                                          ? _user!.avatarUrl
                                          : 'https://picsum.photos/seed/default/100/100.jpg',
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        color: Colors.grey[800],
                                        child: Center(
                                          child: CircularProgressIndicator(color: Color(0xFFFF6B9D)),
                                        ),
                                      ),
                                      errorWidget: (context, url, error) => Container(
                                        color: Colors.grey[800],
                                        child: Icon(Icons.person, color: Colors.grey[600]),
                                      ),
                                    ),
                                  ),
                                ),
                                if (widget.isCurrentUser)
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      padding: EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Color(0xFFFF6B9D),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Icons.camera_alt, color: Colors.white, size: 16),
                                    ),
                                  ),
                              ],
                            ),
                          ),

                          SizedBox(width: 16),

                          // Stats
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _buildStat('Posts', _postsCount),
                                _buildStat('Followers', _followersCount),
                                _buildStat('Following', _followingCount),
                              ],
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 16),

                      // Name and username
                      if (_isEditingProfile) ...[
                        TextFormField(
                          controller: _fullNameController,
                          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            border: UnderlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFFFF6B9D)),
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFFFF6B9D)),
                            ),
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '@${_user!.username}',
                          style: TextStyle(color: Colors.grey[400], fontSize: 16),
                        ),
                      ] else ...[
                        Text(
                          _user!.fullName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '@${_user!.username}',
                          style: TextStyle(color: Colors.grey[400], fontSize: 16),
                        ),
                      ],

                      SizedBox(height: 12),

                      // Bio
                      if (_isEditingProfile) ...[
                        TextFormField(
                          controller: _bioController,
                          style: TextStyle(color: Colors.white),
                          maxLines: 3,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFFFF6B9D)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Color(0xFFFF6B9D)),
                            ),
                            hintText: 'Tell us about yourself...',
                            hintStyle: TextStyle(color: Colors.grey[600]),
                          ),
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            ElevatedButton(
                              onPressed: _saveProfile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFFFF6B9D),
                                foregroundColor: Colors.white,
                              ),
                              child: Text('Save'),
                            ),
                            SizedBox(width: 8),
                            TextButton(
                              onPressed: () {
                                setState(() => _isEditingProfile = false);
                                _bioController.text = _user!.bio;
                                _fullNameController.text = _user!.fullName;
                              },
                              child: Text('Cancel', style: TextStyle(color: Colors.grey[400])),
                            ),
                          ],
                        ),
                      ] else ...[
                        Text(
                          _user!.bio.isNotEmpty ? _user!.bio : 'No bio yet',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],

                      SizedBox(height: 16),

                      // Action buttons
                      if (!widget.isCurrentUser)
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _toggleFollow,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _isFollowing ? Colors.grey[800] : Color(0xFFFF6B9D),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text(_isFollowing ? 'Following' : 'Follow'),
                              ),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  // TODO: Navigate to messages
                                },
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: Colors.grey[700]!),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text('Message', style: TextStyle(color: Colors.white)),
                              ),
                            ),
                          ],
                        ),

                      SizedBox(height: 16),

                      // Verified badge
                      if (_user!.isVerified)
                        Row(
                          children: [
                            Icon(Icons.verified, color: Colors.blue, size: 16),
                            SizedBox(width: 4),
                            Text(
                              'Verified Account',
                              style: TextStyle(color: Colors.blue, fontSize: 14),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

                // Tab bar
                Container(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: Colors.grey[800]!)),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: Color(0xFFFF6B9D),
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.grey[600],
                    tabs: [
                      Tab(icon: Icon(Icons.grid_on)),
                      Tab(icon: Icon(Icons.video_library)),
                      Tab(icon: Icon(Icons.bookmark_border)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tab content
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildPostsGrid(),
                _buildVideosGrid(),
                _buildSavedGrid(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, int count) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildPostsGrid() {
    // TODO: Load user posts
    return GridView.builder(
      padding: EdgeInsets.all(1),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 1,
        mainAxisSpacing: 1,
      ),
      itemCount: 12, // Placeholder
      itemBuilder: (context, index) {
        return Container(
          color: Colors.grey[900],
          child: Center(
            child: Icon(Icons.image, color: Colors.grey[700]),
          ),
        );
      },
    );
  }

  Widget _buildVideosGrid() {
    // TODO: Load user videos
    return GridView.builder(
      padding: EdgeInsets.all(1),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 1,
        mainAxisSpacing: 1,
      ),
      itemCount: 6, // Placeholder
      itemBuilder: (context, index) {
        return Container(
          color: Colors.grey[900],
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.videocam, color: Colors.grey[700]),
              Positioned(
                bottom: 4,
                right: 4,
                child: Icon(Icons.play_circle, color: Colors.white, size: 16),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSavedGrid() {
    // TODO: Load saved posts
    return GridView.builder(
      padding: EdgeInsets.all(1),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 1,
        mainAxisSpacing: 1,
      ),
      itemCount: 8, // Placeholder
      itemBuilder: (context, index) {
        return Container(
          color: Colors.grey[900],
          child: Center(
            child: Icon(Icons.bookmark, color: Colors.grey[700]),
          ),
        );
      },
    );
  }
}
