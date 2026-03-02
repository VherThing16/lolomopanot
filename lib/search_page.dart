import 'package:flutter/material.dart';

class SearchPage extends StatefulWidget {
  @override
  _SearchPageState createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  List<String> _categories = [
    'K-Pop', 'TWICE', 'LE SSERAFIM', 'Music', 'Dance', 'Fashion', 'News', 'Trending'
  ];

  List<UserSuggestion> _userSuggestions = [
    UserSuggestion(
      username: 'twice_official',
      fullName: 'TWICE Official',
      followers: '12.5M',
      avatar: 'https://picsum.photos/seed/twice_official_group/56/56.jpg',
      isVerified: true,
    ),
    UserSuggestion(
      username: 'le_sserafim',
      fullName: 'LE SSERAFIM',
      followers: '8.2M',
      avatar: 'https://picsum.photos/seed/le_sserafim_group/56/56.jpg',
      isVerified: true,
    ),
    UserSuggestion(
      username: 'nayeon_twice',
      fullName: 'Nayeon',
      followers: '5.8M',
      avatar: 'https://picsum.photos/seed/nayeon_im_nayeon/56/56.jpg',
      isVerified: true,
    ),
    UserSuggestion(
      username: 'chaewon_le',
      fullName: 'Kim Chaewon',
      followers: '4.2M',
      avatar: 'https://picsum.photos/seed/kim_chaewon/56/56.jpg',
      isVerified: true,
    ),
    UserSuggestion(
      username: 'kpop_news',
      fullName: 'K-Pop News',
      followers: '2.1M',
      avatar: 'https://picsum.photos/seed/kpop_news_hub/56/56.jpg',
      isVerified: false,
    ),
    UserSuggestion(
      username: 'twice_fanpage',
      fullName: 'TWICE Fan Page',
      followers: '987K',
      avatar: 'https://picsum.photos/seed/twice_fan_community/56/56.jpg',
      isVerified: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Search',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar
            Container(
              margin: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[900]!,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                style: TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search',
                  hintStyle: TextStyle(color: Colors.grey[600]),
                  prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),

            // Category Bubbles
            Container(
              margin: EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categories.map((category) {
                  return Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[900]!,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      category,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            SizedBox(height: 24),

            // Follow Suggestions Header
            Container(
              margin: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Follow suggestions',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            SizedBox(height: 16),

            // User Suggestions List
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: _userSuggestions.length,
              itemBuilder: (context, index) {
                final user = _userSuggestions[index];
                return Container(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundImage: NetworkImage(user.avatar),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  user.username,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (user.isVerified) ...[
                                  SizedBox(width: 4),
                                  Icon(
                                    Icons.verified,
                                    color: Colors.blue,
                                    size: 16,
                                  ),
                                ],
                              ],
                            ),
                            SizedBox(height: 2),
                            Text(
                              user.fullName,
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              '${user.followers} followers',
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          // Handle follow action
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Following ${user.fullName}!'),
                              duration: Duration(seconds: 2),
                              backgroundColor: Colors.black,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        ),
                        child: Text(
                          'Follow',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class UserSuggestion {
  final String username;
  final String fullName;
  final String followers;
  final String avatar;
  final bool isVerified;

  UserSuggestion({
    required this.username,
    required this.fullName,
    required this.followers,
    required this.avatar,
    required this.isVerified,
  });
}
