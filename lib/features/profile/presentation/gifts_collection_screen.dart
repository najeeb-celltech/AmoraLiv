import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';

class GiftsCollectionScreen extends StatefulWidget {
  const GiftsCollectionScreen({super.key});

  @override
  State<GiftsCollectionScreen> createState() => _GiftsCollectionScreenState();
}

class _GiftsCollectionScreenState extends State<GiftsCollectionScreen> {
  int _selectedTab = 0; // 0: Received, 1: Sent

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: vox.ink, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Text(
          'Gifts Collection',
          style: TextStyle(
            color: vox.ink,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),

            // Segmented Pill Tab Switcher
            Center(
              child: Container(
                height: 38,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF121212)
                      : const Color(0xFFF2F3F7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildPillTab(
                      index: 0,
                      title: 'Received',
                      isSelected: _selectedTab == 0,
                      isDark: isDark,
                      vox: vox,
                    ),
                    _buildPillTab(
                      index: 1,
                      title: 'Sent',
                      isSelected: _selectedTab == 1,
                      isDark: isDark,
                      vox: vox,
                    ),
                  ],
                ),
              ),
            ),

            // Body Empty State
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      Text(
                        'No gifts in collection yet',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: vox.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Roboto',
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _selectedTab == 0
                            ? 'Gifts you receive from viewers during live streams will be shown here.'
                            : 'Gifts you send to streamers will be shown here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: vox.muted,
                          fontSize: 13.5,
                          height: 1.4,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPillTab({
    required int index,
    required String title,
    required bool isSelected,
    required bool isDark,
    required AmoraLivColors vox,
  }) {
    return GestureDetector(
      onTap: () {
        if (_selectedTab != index) {
          setState(() => _selectedTab = index);
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF242424) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          boxShadow: isSelected && !isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              color: isSelected ? vox.ink : vox.muted,
              fontSize: 13.5,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              fontFamily: 'Roboto',
            ),
          ),
        ),
      ),
    );
  }
}
