import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class PerformanceStatsScreen extends StatefulWidget {
  const PerformanceStatsScreen({super.key});

  @override
  State<PerformanceStatsScreen> createState() => _PerformanceStatsScreenState();
}

class _PerformanceStatsScreenState extends State<PerformanceStatsScreen> {
  int _selectedTab = 0; // 0: Today, 1: Week, 2: Month

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
          'Performance Stats',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Card
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: context.isDark ? Color(0xFF121212) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.isDark ? Color(0xFF262626) : Color(0xFFE5E7EB), width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: context.amoraliv.ink, width: 2),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Go Live and earn diamonds to\nprogress!',
                      style: TextStyle(
                        color: context.amoraliv.ink,
                        fontSize: 15,
                        fontFamily: 'Roboto',
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 24),
            
            // Date
            Text(
              'September 22, 2026',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 16,
                fontFamily: 'Roboto',
              ),
            ),
            
            SizedBox(height: 16),
            
            // Tab Bar
            Container(
              height: 48,
              decoration: BoxDecoration(
                color: context.isDark ? Color(0xFF121212) : Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  _buildTab(0, 'Today'),
                  _buildTab(1, 'Week'),
                  _buildTab(2, 'Month'),
                ],
              ),
            ),
            
            SizedBox(height: 32),
            
            // Stats List
            _buildStatItem(
              icon: LucideIcons.gem,
              title: 'Earning',
              value: '1,234',
              chartHeights: [4, 8, 14, 18, 16, 10],
            ),
            _buildStatItem(
              icon: LucideIcons.clock,
              title: 'Stream Time',
              value: '12.5h',
              chartHeights: [6, 10, 16, 18, 14, 12],
            ),
            _buildStatItem(
              icon: LucideIcons.eye,
              title: 'Total Viewers',
              value: '5,678',
              chartHeights: [4, 6, 10, 14, 12, 10],
            ),
            _buildStatItem(
              icon: LucideIcons.userPlus,
              title: 'New Followers',
              value: '234',
              chartHeights: [2, 4, 8, 12, 10, 8],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(int index, String title) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = index;
          });
        },
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? Color(0xFFFA22CC) : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : Color(0xFF9CA3AF),
              fontSize: 15,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              fontFamily: 'Roboto',
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String title,
    required String value,
    required List<double> chartHeights,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 32),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 22,
            color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
          ),
          SizedBox(width: 16),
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
                SizedBox(height: 1),
                Text(
                  value,
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Roboto',
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          // Chart & Chevron
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: chartHeights.map((height) {
                  return Container(
                    width: 5,
                    height: height,
                    margin: EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: Color(0xFFFA22CC),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  );
                }).toList(),
              ),
              SizedBox(width: 12),
              Padding(
                padding: EdgeInsets.only(bottom: 2),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFD1D5DB),
                  size: 24,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
