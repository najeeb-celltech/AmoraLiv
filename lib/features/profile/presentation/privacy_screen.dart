import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import 'blocked_users_screen.dart';
import 'content_preferences_screen.dart';
import 'discoverability_screen.dart';
import 'posts_privacy_screen.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  bool _emailNewsletter = false;
  bool _audioRoomNotif = false;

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
          'Privacy',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: false,
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          _buildItem(
            icon: Icons.search,
            title: 'Discoverability',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => DiscoverabilityScreen(),
                ),
              );
            },
          ),
          _buildItem(
            icon: Icons.video_library_outlined,
            title: 'Posts',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PostsPrivacyScreen(),
                ),
              );
            },
          ),
          _buildItem(
            icon: Icons.settings_applications_outlined,
            title: 'Content Preference',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ContentPreferencesScreen(),
                ),
              );
            },
          ),
          _buildItem(
            icon: Icons.lock_outline_rounded,
            title: 'Passcode Lock',
            onTap: () {
              _showPasscodeLockSheet();
            },
          ),
          
          SizedBox(height: 16),
          
          Text(
            'Other',
            style: TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto',
            ),
          ),
          SizedBox(height: 24),
          
          _buildItem(
            title: 'Blocked Users',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BlockedUsersScreen(),
                ),
              );
            },
          ),
          
          _buildToggleItem(
            title: 'Email Newsletter',
            value: _emailNewsletter,
            onChanged: (val) => setState(() => _emailNewsletter = val),
          ),
          _buildToggleItem(
            title: 'Audio Room Notifications',
            subtitle: 'Notify your Followers when you join an Audio Room',
            value: _audioRoomNotif,
            onChanged: (val) => setState(() => _audioRoomNotif = val),
          ),
        ],
      ),
    );
  }

  Widget _buildItem({
    IconData? icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.only(bottom: 32),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: context.isDark ? Colors.white : Color(0xFF1E1E1E), size: 24),
              SizedBox(width: 16),
            ],
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFFD1D5DB),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleItem({
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 32),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'Roboto',
                    height: 1.15,
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 14,
                      fontFamily: 'Roboto',
                      height: 1.2,
                    ),
                  ),
                ]
              ],
            ),
          ),
          SizedBox(width: 16),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: AnimatedContainer(
              duration: Duration(milliseconds: 200),
              width: 52,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: value ? Color(0xFFFA22CC) : Color(0xFFD1D5DB),
              ),
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    top: 2,
                    left: value ? 24 : 2,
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
      ),
    );
  }

  void _showPasscodeLockSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.isDark
          ? context.amoraliv.card
          : Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.amoraliv.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 32),
              Icon(
                Icons.lock_outline_rounded,
                size: 64,
                color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
              ),
              SizedBox(height: 24),
              Text(
                'Passcode Lock',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                  color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                ),
              ),
              SizedBox(height: 12),
              Text(
                'When a passcode is set, a secure lock screen will appear each time you enter Tango app.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontFamily: 'Roboto',
                  color: context.isDark ? const Color(0xFFB0B0B5) : Color(0xFF1E1E1E),
                  height: 1.4,
                ),
              ),
              SizedBox(height: 32),
              Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.of(context).pop();
                    final LocalAuthentication auth = LocalAuthentication();
                    try {
                      final bool didAuthenticate = await auth.authenticate(
                        localizedReason: 'Set up Passcode Lock for Tango App',
                        biometricOnly: false,
                        persistAcrossBackgrounding: true,
                      );
                      if (didAuthenticate && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Passcode successfully set!'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    } catch (e) {
                      debugPrint('Local auth error: $e');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: Text(
                    'Set Up',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
