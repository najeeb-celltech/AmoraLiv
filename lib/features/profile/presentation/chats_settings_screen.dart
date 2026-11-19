import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

class ChatsSettingsScreen extends StatefulWidget {
  const ChatsSettingsScreen({super.key});

  @override
  State<ChatsSettingsScreen> createState() => _ChatsSettingsScreenState();
}

class _ChatsSettingsScreenState extends State<ChatsSettingsScreen> {
  bool _lastTimeSeen = false;
  bool _readReceipts = false;
  bool _autoplayVideos = false;
  bool _recommendMe = false;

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
          'Chats',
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
          _buildToggleItem(
            title: 'Last Time Seen',
            subtitle: 'Others will see when you were last online',
            value: _lastTimeSeen,
            onChanged: (val) => setState(() => _lastTimeSeen = val),
          ),
          _buildToggleItem(
            title: 'Read Receipts',
            subtitle: 'Others will know when you read messages',
            value: _readReceipts,
            onChanged: (val) => setState(() => _readReceipts = val),
          ),
          _buildToggleItem(
            title: 'Autoplay Videos',
            value: _autoplayVideos,
            onChanged: (val) => setState(() => _autoplayVideos = val),
          ),
          _buildToggleItem(
            title: 'Recommend Me in Chat',
            value: _recommendMe,
            onChanged: (val) => setState(() => _recommendMe = val),
          ),
        ],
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
        crossAxisAlignment: subtitle != null ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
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
}
