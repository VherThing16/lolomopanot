import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'search_page.dart';
import 'kpop_logo.dart';
import 'fullscreen_image_page.dart';
import 'video_player_page.dart';
import 'pages/auth_page.dart';
import 'pages/profile_page.dart';
import 'pages/comments_page.dart';
import 'pages/messages_page.dart';
import 'package:provider/provider.dart';
import 'providers/auth_wrapper.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(KPopThreadsApp());
}

class KPopThreadsApp extends StatelessWidget {
  const KPopThreadsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: MaterialApp(
        title: 'K-Pop Threads - TWICE & LE SSERAFIM',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: Colors.black,
          appBarTheme: AppBarTheme(
            backgroundColor: Colors.black.withOpacity(0.95),
            elevation: 0,
          ),
          cardColor: Colors.black,
          textTheme: TextTheme(
            bodyLarge: TextStyle(color: Colors.white),
            bodyMedium: TextStyle(color: Colors.white),
          ),
        ),
        home: AuthWrapper(),
        routes: {
          '/auth': (context) => AuthPage(),
          '/home': (context) => ThreadsHomePage(),
          '/profile': (context) => ProfilePage(isCurrentUser: true),
        },
      ),
    );
  }
}

class ThreadsHomePage extends StatefulWidget {
  const ThreadsHomePage({super.key});

  @override
  _ThreadsHomePageState createState() => _ThreadsHomePageState();
}

class _ThreadsHomePageState extends State<ThreadsHomePage> {
  final TextEditingController _postController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  List<Post> _posts = [];
  final List<Post> _likedPosts = [];
  final List<Post> _savedPosts = [];
  List<Post> _followingPosts = [];
  List<Post> _recentlyLikedPosts = [];
  File? _selectedMedia;
  bool _isVideo = false;
  String _currentSection = 'For you';
  bool _showLikes = false;
  bool _showSaved = false;

  @override
  void initState() {
    super.initState();
    _loadSamplePosts();
  }

  void _loadSamplePosts() {
    final allPosts = [
      Post(
        id: 'post_1',
        authorId: 'user_1',
        author: 'TWICE Fan',
        avatar: 'https://picsum.photos/seed/twice1/40/40.jpg',
        content: 'Nayeon\'s solo debut was absolutely amazing! The visuals, the vocals, everything was perfect! 🎵✨',
        time: '2h ago',
        likes: 342,
        comments: 28,
        imageUrl: 'https://th.bing.com/th/id/R.6150ed2475c059871a999ea9d6127d12?rik=9OXWVqzL4MjLtQ&pid=ImgRaw&r=0',
      ),
      Post(
        id: 'post_2',
        authorId: 'user_2',
        author: 'LE SSERAFIM Lover',
        avatar: 'https://picsum.photos/seed/le1/40/40.jpg',
        content: 'Eunchae\'s stage presence is incredible! She keeps getting better and better. Fearless indeed! 💪',
        time: '4h ago',
        likes: 256,
        comments: 15,
      ),
      Post(
        id: 'post_3',
        authorId: 'user_3',
        author: 'K-Pop Stan',
        avatar: 'https://picsum.photos/seed/stan1/40/40.jpg',
        content: 'TWICE and LE SSERAFIM collaboration when? Imagine the power! Both groups are legends in their own right 🌟',
        time: '6h ago',
        likes: 189,
        comments: 42,
        videoUrl: 'https://youtu.be/ljx19X1Y7v4',
      ),
      Post(
        id: 'post_4',
        authorId: 'user_4',
        author: 'ONCE Forever',
        avatar: 'https://picsum.photos/seed/once1/40/40.jpg',
        content: 'TWICE\'s latest comeback concept is everything! The synchronization, the choreography, the vocals... perfection! 💕',
        time: '8h ago',
        likes: 567,
        comments: 63,
        imageUrl: 'https://koreajoongangdaily.joins.com/data/photo/2025/06/26/3c27229c-2c20-4434-85ba-3f626b36e0a8.jpg',
      ),
      Post(
        id: 'post_5',
        authorId: 'user_5',
        author: 'FEARNOT',
        avatar: 'https://picsum.photos/seed/fearnot1/40/40.jpg',
        content: 'LE SSERAFIM\'s new album is on repeat! Sakura and Chaewon\'s vocals are so powerful 🔥',
        time: '12h ago',
        likes: 423,
        comments: 37,
      ),
      Post(
        id: 'post_6',
        authorId: 'user_6',
        author: 'Momo Fan',
        avatar: 'https://picsum.photos/seed/momo1/40/40.jpg',
        content: 'Momo\'s dancing skills are unmatched! Her performance in the latest showcase was insane! 💃🔥',
        time: '14h ago',
        likes: 298,
        comments: 31,
        imageUrl: 'https://th.bing.com/th/id/R.b7a4d1b6200150dcdaa6f5fe7bd7cf44?rik=pyBlJAtdLg86CQ&riu=http%3a%2f%2f67.media.tumblr.com%2f6f8d447f759b6c381062b4c9b7f03db7%2ftumblr_oavw47L6ZQ1t74ulyo3_400.gif&ehk=ZvfkqaNuJjHP%2f8z7nbSy3R%2fHOJiETBkrET%2bDJrgNQtM%3d&risl=&pid=ImgRaw&r=0',
      ),
      Post(
        id: 'post_7',
        authorId: 'user_7',
        author: 'Kazuha Stan',
        avatar: 'https://picsum.photos/seed/kazuha1/40/40.jpg',
        content: 'Kazuha\'s elegance and grace during performances is just breathtaking. She\'s truly a visual queen! 👑',
        time: '16h ago',
        likes: 412,
        comments: 29,
      ),
      Post(
        id: 'post_8',
        authorId: 'user_8',
        author: 'Sana Lover',
        avatar: 'https://picsum.photos/seed/sana1/40/40.jpg',
        content: 'Sana\'s "Shy Shy Shy" moment will forever be iconic! Her charm is just irresistible 😊💕',
        time: '18h ago',
        likes: 623,
        comments: 45,
        imageUrl: 'https://picsum.photos/seed/sana_shyshy/400/450.jpg',
      ),
      Post(
        id: 'post_9',
        authorId: 'user_9',
        author: 'Yunjin Fan',
        avatar: 'https://picsum.photos/seed/yunjin1/40/40.jpg',
        content: 'Yunjin\'s guitar skills and vocals are perfect combination! Rock star energy! 🎸🎤',
        time: '20h ago',
        likes: 345,
        comments: 27,
        videoUrl: 'https://sample-videos.com/zip/10/mp4/SampleVideo_1280x720_2mb.mp4',
      ),
      Post(
        id: 'post_10',
        authorId: 'user_10',
        author: 'Jihyo Stan',
        avatar: 'https://picsum.photos/seed/jihyo1/40/40.jpg',
        content: 'Jihyo\'s leadership and vocal power! TWICE wouldn\'t be complete without our amazing leader! 💜',
        time: '22h ago',
        likes: 512,
        comments: 38,
      ),
      Post(
        id: 'post_11',
        authorId: 'user_11',
        author: 'Chaewon Fan',
        avatar: 'https://picsum.photos/seed/chaewon1/40/40.jpg',
        content: 'Former IZ*ONE leader now LE SSERAFIM leader! Chaewon\'s growth journey is so inspiring! 🌟',
        time: '1d ago',
        likes: 389,
        comments: 33,
        imageUrl: 'https://picsum.photos/seed/chaewon_leader/400/400.jpg',
      ),
      Post(
        id: 'post_12',
        authorId: 'user_12',
        author: 'Mina Admirer',
        avatar: 'https://picsum.photos/seed/mina1/40/40.jpg',
        content: 'Mina\'s ballet background shows in every move. So graceful and elegant! 🩰✨',
        time: '1d ago',
        likes: 478,
        comments: 41,
      ),
      Post(
        id: 'post_13',
        authorId: 'user_13',
        author: 'Huh Yunjin',
        avatar: 'https://picsum.photos/seed/yunjin2/40/40.jpg',
        content: 'Yunjin\'s songwriting talent is incredible! She\'s not just a performer but a true artist! 🎼',
        time: '2d ago',
        likes: 267,
        comments: 22,
      ),
      Post(
        id: 'post_14',
        authorId: 'user_14',
        author: 'Dahyunie',
        avatar: 'https://picsum.photos/seed/dahyun1/40/40.jpg',
        content: 'Dahyun\'s energy is contagious! Her eagle dance lives rent-free in my head! 🦅😂',
        time: '2d ago',
        likes: 589,
        comments: 56,
        imageUrl: 'https://picsum.photos/seed/dahyun_eagle/400/380.jpg',
      ),
      Post(
        id: 'post_15',
        authorId: 'user_15',
        author: 'LE SSERAFIM',
        avatar: 'https://picsum.photos/seed/le_official/40/40.jpg',
        content: 'Thank you FEARNOTs for all your love and support! We\'ll continue to work hard! 💎',
        time: '3d ago',
        likes: 892,
        comments: 78,
        videoUrl: 'https://sample-videos.com/zip/10/mp4/SampleVideo_1280x720_3mb.mp4',
      ),
    ];
    
    setState(() {
      _posts = allPosts;
      _followingPosts = allPosts.take(3).toList();
      _recentlyLikedPosts = allPosts.take(2).toList();
    });
  }

  Future<void> _pickImage() async {
    if (kIsWeb) {
      // Web implementation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Image picker not available on web. Use desktop app for full functionality.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }
    
    final XFile? image = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _selectedMedia = File(image.path);
        _isVideo = false;
      });
    }
  }

  Future<void> _pickVideo() async {
    if (kIsWeb) {
      // Web implementation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Video picker not available on web. Use desktop app for full functionality.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }
    
    final XFile? video = await _imagePicker.pickVideo(source: ImageSource.gallery);
    if (video != null) {
      setState(() {
        _selectedMedia = File(video.path);
        _isVideo = true;
      });
    }
  }

  void _createPost() {
    if (_postController.text.trim().isEmpty && _selectedMedia == null) return;

    final newPost = Post(
      id: 'post_${DateTime.now().millisecondsSinceEpoch}',
      authorId: 'current_user',
      author: 'You',
      avatar: 'https://picsum.photos/seed/user1/40/40.jpg',
      content: _postController.text,
      time: 'now',
      likes: 0,
      comments: 0,
      mediaFile: _selectedMedia,
      isVideo: _isVideo,
    );

    setState(() {
      _posts.insert(0, newPost);
      _followingPosts.insert(0, newPost);
      _postController.clear();
      _selectedMedia = null;
      _isVideo = false;
    });

    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  List<Post> _getCurrentPosts() {
    switch (_currentSection) {
      case 'Likes':
        return _likedPosts;
      case 'Saved':
        return _savedPosts;
      case 'Following':
        return _followingPosts;
      case 'Recently liked':
        return _recentlyLikedPosts;
      default:
        return _posts;
    }
  }

  void _updateLikeStatus(Post post, bool isLiked) {
    setState(() {
      if (isLiked) {
        if (!_likedPosts.contains(post)) {
          _likedPosts.add(post);
        }
      } else {
        _likedPosts.remove(post);
      }
    });
  }

  void _savePost(Post post) {
    setState(() {
      if (_savedPosts.contains(post)) {
        _savedPosts.remove(post);
      } else {
        _savedPosts.add(post);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.black,
      appBar: _buildAppBar(),
      drawer: _buildDrawer(),
      body: Column(
        children: [
          Expanded(child: _buildFeed()),
        ],
      ),
      // floatingActionButton: _buildFloatingActionButton(),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.black,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.menu, color: Colors.white),
        onPressed: () {
          _scaffoldKey.currentState?.openDrawer();
        },
      ),
      title: SizedBox(
        height: 28,
        child: BadgeKPopLogo(size: 28),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: Icon(Icons.search, color: Colors.white),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => SearchPage()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: Colors.black,
      child: Column(
        children: [
          // Header with Feeds title
          Container(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  'Feeds',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Spacer(),
                IconButton(
                  icon: Icon(Icons.add, color: Colors.white),
                  onPressed: () {
                    // Add new feed functionality
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Add new feed feature coming soon!'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: Icon(Icons.edit, color: Colors.white),
                  onPressed: () {
                    // Edit feeds functionality
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Edit feeds feature coming soon!'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          
          // Toggle buttons for Likes and Saved
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildToggleButton(
                  'Likes',
                  Icons.favorite,
                  _showLikes,
                  () {
                    setState(() {
                      _showLikes = !_showLikes;
                      if (_showLikes) {
                        _currentSection = 'Likes';
                      }
                    });
                  },
                ),
                SizedBox(width: 12),
                _buildToggleButton(
                  'Saved',
                  Icons.bookmark,
                  _showSaved,
                  () {
                    setState(() {
                      _showSaved = !_showSaved;
                      if (_showSaved) {
                        _currentSection = 'Saved';
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          
          SizedBox(height: 24),
          
          // Menu items
          _buildMenuItem(
            'For you',
            Icons.home_outlined,
            _currentSection == 'For you',
            () {
              setState(() {
                _currentSection = 'For you';
                Navigator.pop(context);
              });
            },
          ),
          _buildMenuItem(
            'Following',
            Icons.people_outline,
            _currentSection == 'Following',
            () {
              setState(() {
                _currentSection = 'Following';
                Navigator.pop(context);
              });
            },
          ),
          _buildMenuItem(
            'Recently liked',
            Icons.favorite_outline,
            _currentSection == 'Recently liked',
            () {
              setState(() {
                _currentSection = 'Recently liked';
                Navigator.pop(context);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton(String title, IconData icon, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Colors.grey[800] : Colors.grey[900],
          borderRadius: BorderRadius.circular(20),
          border: isActive ? Border.all(color: Colors.white) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 16,
            ),
            SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(String title, IconData icon, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        color: isSelected ? Colors.grey[800] : Colors.transparent,
        child: Row(
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
            SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      color: Colors.black,
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          IconButton(
            icon: Icon(Icons.home, color: Colors.white, size: 30),
            onPressed: () {
              setState(() {
                _currentSection = 'For you';
              });
            },
          ),
          IconButton(
            icon: Icon(Icons.mail_outline, color: Colors.grey, size: 30),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MessagesPage()),
              );
            },
          ),
          GestureDetector(
            onTap: () {
              _showCreatePostDialog();
            },
            child: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[800],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.add, color: Colors.white, size: 30),
            ),
          ),
          IconButton(
            icon: Stack(
              children: [
                Icon(Icons.favorite_border, color: Colors.grey, size: 30),
                Positioned(
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            onPressed: () {
              setState(() {
                _currentSection = 'Likes';
              });
            },
          ),
          IconButton(
            icon: Icon(Icons.person_outline, color: Colors.grey, size: 30),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProfilePage(isCurrentUser: true),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFeed() {
    final currentPosts = _getCurrentPosts();
    
    if (currentPosts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _currentSection == 'Likes' ? Icons.favorite_border :
              _currentSection == 'Saved' ? Icons.bookmark_border :
              Icons.inbox_outlined,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'No ${_currentSection.toLowerCase()} yet',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 18,
              ),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      itemCount: currentPosts.length,
      itemBuilder: (context, index) {
        return PostWidget(
          post: currentPosts[index],
          onLike: () {
            setState(() {
              currentPosts[index].likes++;
              currentPosts[index].isLiked = !currentPosts[index].isLiked;
              _updateLikeStatus(currentPosts[index], currentPosts[index].isLiked);
            });
          },
          onComment: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CommentsPage(
                  postId: currentPosts[index].id,
                  postAuthorId: currentPosts[index].authorId,
                ),
              ),
            );
          },
          onSave: () {
            _savePost(currentPosts[index]);
          },
          onMediaTap: () {
            if (currentPosts[index].mediaFile != null) {
              if (currentPosts[index].isVideo) {
                _playVideoFile(context, currentPosts[index].mediaFile!);
              } else {
                _showFullScreenImage(context, currentPosts[index].mediaFile!);
              }
            } else if (currentPosts[index].imageUrl != null) {
              _showFullScreenNetworkImage(context, currentPosts[index].imageUrl!);
            } else if (currentPosts[index].videoUrl != null) {
              _playVideoFromUrl(context, currentPosts[index].videoUrl!);
            }
          },
        );
      },
    );
  }

  void _showCreatePostDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        child: Container(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: Colors.black),
                  ),
                  Spacer(),
                  Text(
                    'New thread',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  Spacer(),
                  ElevatedButton(
                    onPressed: _createPost,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text('Post'),
                  ),
                ],
              ),
              SizedBox(height: 20),
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: NetworkImage('https://picsum.photos/seed/user1/40/40.jpg'),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _postController,
                      maxLines: 8,
                      minLines: 1,
                      style: TextStyle(color: Colors.black),
                      decoration: InputDecoration(
                        hintText: 'Start a thread...',
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
              if (_selectedMedia != null) ...[
                SizedBox(height: 12),
                Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey[100],
                  ),
                  child: Stack(
                    children: [
                      _isVideo
                          ? Container(
                              child: Center(
                                child: Icon(Icons.play_circle_outline, size: 64, color: Colors.grey),
                              ),
                            )
                          : Image.file(_selectedMedia!, fit: BoxFit.cover),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedMedia = null;
                              _isVideo = false;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Media removed!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          child: Container(
                            padding: EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Icon(Icons.close, color: Colors.black, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 16),
              Row(
                children: [
                  IconButton(
                    onPressed: _pickImage,
                    icon: Icon(Icons.photo_camera_outlined, color: Colors.grey),
                  ),
                  IconButton(
                    onPressed: _pickVideo,
                    icon: Icon(Icons.videocam_outlined, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, File imageFile) {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Full-screen image view not available on web.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullScreenImagePage(
          imageFile: imageFile,
          isNetworkImage: false,
        ),
      ),
    );
  }

  void _showFullScreenNetworkImage(BuildContext context, String imageUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullScreenImagePage(
          imageUrl: imageUrl,
          isNetworkImage: true,
        ),
      ),
    );
  }

  void _playVideoFile(BuildContext context, File videoFile) {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Video player not available on web. Use desktop app for full functionality.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerPage(
          videoFile: videoFile,
          isNetworkVideo: false,
        ),
      ),
    );
  }

  void _playVideoFromUrl(BuildContext context, String videoUrl) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerPage(
          videoUrl: videoUrl,
          isNetworkVideo: true,
        ),
      ),
    );
  }

  Widget _buildMenuNavItem(String title, IconData icon) {
    final isSelected = _currentSection == title;
    return GestureDetector(
      onTap: () {
        setState(() {
          _currentSection = title;
        });
      },
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 8),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.grey[800] : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey[600],
              size: 20,
            ),
            SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[600],
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Post {
  final String id;
  final String authorId;
  String author;
  String avatar;
  String content;
  String time;
  int likes;
  int comments;
  String? imageUrl;
  String? videoUrl;
  File? mediaFile;
  bool isVideo;
  bool isLiked;

  Post({
    required this.id,
    required this.authorId,
    required this.author,
    required this.avatar,
    required this.content,
    required this.time,
    required this.likes,
    required this.comments,
    this.imageUrl,
    this.videoUrl,
    this.mediaFile,
    this.isVideo = false,
    this.isLiked = false,
  });
}

class PostWidget extends StatelessWidget {
  final Post post;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onSave;
  final VoidCallback? onMediaTap;

  const PostWidget({
    super.key,
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onSave,
    this.onMediaTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundImage: NetworkImage(post.avatar),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.author,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: Colors.black,
                        ),
                      ),
                      Text(
                        post.time,
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              post.content,
              style: TextStyle(fontSize: 16, height: 1.5, color: Colors.black),
            ),
          ),
          if (post.mediaFile != null) ...[
            SizedBox(height: 12),
            if (kIsWeb)
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        post.isVideo ? Icons.videocam_outlined : Icons.image_outlined,
                        size: 48,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 8),
                      Text(
                        post.isVideo ? 'Video (Web preview)' : 'Image (Web preview)',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              )
            else
              GestureDetector(
                onTap: onMediaTap,
                child: SizedBox(
                  width: double.infinity,
                  child: post.isVideo
                      ? Container(
                          height: 300,
                          color: Colors.grey[100],
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(
                                opacity: 0.7,
                                child: Image.file(post.mediaFile!, fit: BoxFit.cover),
                              ),
                              Icon(Icons.play_circle_outline, size: 64, color: Colors.black),
                            ],
                          ),
                        )
                      : Image.file(post.mediaFile!, fit: BoxFit.cover),
                ),
              ),
          ],

          if (post.imageUrl != null) ...[
            SizedBox(height: 12),
            GestureDetector(
              onTap: onMediaTap,
              child: Image.network(
                post.imageUrl!,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ]
          else if (post.videoUrl != null) ...[
            SizedBox(height: 12),
            GestureDetector(
              onTap: onMediaTap,
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(Icons.play_circle_outline, size: 64, color: Colors.grey),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Tap to play',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: onLike,
                  child: Row(
                    children: [
                      Icon(
                        post.isLiked ? Icons.favorite : Icons.favorite_border,
                        color: post.isLiked ? Colors.red : Colors.black,
                        size: 20,
                      ),
                      SizedBox(width: 6),
                      Text(
                        post.likes.toString(),
                        style: TextStyle(color: Colors.black, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 20),
                GestureDetector(
                  onTap: onComment,
                  child: Row(
                    children: [
                      Icon(
                        Icons.comment_outlined,
                        color: Colors.black,
                        size: 20,
                      ),
                      SizedBox(width: 6),
                      Text(
                        post.comments.toString(),
                        style: TextStyle(color: Colors.black, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 20),
                GestureDetector(
                  onTap: onSave,
                  child: Icon(
                    Icons.bookmark_border,
                    color: Colors.black,
                    size: 20,
                  ),
                ),
                Spacer(),
                Icon(
                  Icons.share_outlined,
                  color: Colors.black,
                  size: 20,
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey[300]!),
        ],
      ),
    );
  }
}

