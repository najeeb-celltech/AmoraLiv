import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

class LiveNotificationsScreen extends StatefulWidget {
  const LiveNotificationsScreen({super.key});

  @override
  State<LiveNotificationsScreen> createState() => _LiveNotificationsScreenState();
}

class _LiveNotificationsScreenState extends State<LiveNotificationsScreen> {
  // Demo friends data
  final List<Map<String, dynamic>> _friends = [
    {
      'name': 'Amora',
      'username': '@amora',
      'imageUrl': 'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=200&auto=format&fit=crop&q=80',
      'enabled': true,
    },
    {
      'name': 'Frank',
      'username': '@frankie',
      'imageUrl': 'https://images.unsplash.com/photo-1513836279014-a89f7a76ae86?w=200&auto=format&fit=crop&q=80',
      'enabled': true,
    },
    {
      'name': 'Grace',
      'username': '@grace_spark',
      'imageUrl': 'https://images.unsplash.com/photo-1518895949257-7621c3c786d7?w=200&auto=format&fit=crop&q=80',
      'enabled': false,
    },
    {
      'name': 'Hank',
      'username': '@hank.p',
      'imageUrl': 'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?w=200&auto=format&fit=crop&q=80',
      'enabled': true,
    },
    {
      'name': 'Ivy',
      'username': '@ivy_leaves',
      'imageUrl': 'https://images.unsplash.com/photo-1509316975850-ff9c5deb0cd9?w=200&auto=format&fit=crop&q=80',
      'enabled': false,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.isDark ? Theme.of(context).scaffoldBackgroundColor : Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Color(0xFFFA22CC),
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Text(
          'Live Notifications',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: false,
      ),
      body: _friends.isEmpty
          ? Center(
              child: Text(
                'No friends are available',
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 16,
                  color: Color(0xFF9CA3AF),
                ),
              ),
            )
          : ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              itemCount: _friends.length,
              separatorBuilder: (context, index) => SizedBox(height: 16),
              itemBuilder: (context, index) {
                final friend = _friends[index];
                final isEnabled = friend['enabled'] as bool;
                
                return Row(
                  children: [
                    // Avatar
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        image: DecorationImage(
                          image: NetworkImage(friend['imageUrl'] as String),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    // Name and username
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            friend['name'] as String,
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                              height: 1.15,
                            ),
                          ),
                          SizedBox(height: 1),
                          Text(
                            friend['username'] as String,
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 13.5,
                              color: Color(0xFF9CA3AF),
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    // Custom Toggle Switch
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _friends[index]['enabled'] = !isEnabled;
                        });
                      },
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 200),
                        width: 52,
                        height: 30,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          color: isEnabled ? Color(0xFFFA22CC) : Color(0xFFD1D5DB),
                        ),
                        child: Stack(
                          children: [
                            AnimatedPositioned(
                              duration: Duration(milliseconds: 200),
                              curve: Curves.easeInOut,
                              top: 2,
                              left: isEnabled ? 24 : 2,
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black12,
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
