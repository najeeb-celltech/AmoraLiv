import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/theme_mode_provider.dart';

class DarkModeScreen extends ConsumerWidget {
  const DarkModeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final platformBrightness = MediaQuery.of(context).platformBrightness;
    final isSystem = themeMode == ThemeMode.system;

    bool isLightSelected = false;
    bool isDarkSelected = false;

    if (isSystem) {
      isLightSelected = platformBrightness == Brightness.light;
      isDarkSelected = platformBrightness == Brightness.dark;
    } else {
      isLightSelected = themeMode == ThemeMode.light;
      isDarkSelected = themeMode == ThemeMode.dark;
    }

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
        title: Text(
          'Appearance',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        titleSpacing: 0,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Use Device Settings',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          fontFamily: 'Roboto',
                          color: context.amoraliv.ink,
                          height: 1.15,
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        'AmoraLiv App will use mode based on your device settings.',
                        style: TextStyle(
                          fontSize: 13,
                          color: context.amoraliv.muted,
                          fontFamily: 'Roboto',
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 16),
                GestureDetector(
                  onTap: () {
                    final val = !isSystem;
                    if (val) {
                      ref.read(themeModeProvider.notifier).setMode(ThemeMode.system);
                    } else {
                      ref.read(themeModeProvider.notifier).setMode(
                        platformBrightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light
                      );
                    }
                  },
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    width: 52,
                    height: 30,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      color: isSystem ? Color(0xFFFA22CC) : Color(0xFFD1D5DB),
                    ),
                    child: Stack(
                      children: [
                        AnimatedPositioned(
                          duration: Duration(milliseconds: 200),
                          curve: Curves.easeInOut,
                          top: 2,
                          left: isSystem ? 24 : 2,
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
            SizedBox(height: 48),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildModeOption(
                  context: context,
                  title: 'Light',
                  isSelected: isLightSelected,
                  isDark: false,
                  onTap: () {
                    ref.read(themeModeProvider.notifier).setMode(ThemeMode.light);
                  },
                ),
                _buildModeOption(
                  context: context,
                  title: 'Dark',
                  isSelected: isDarkSelected,
                  isDark: true,
                  onTap: () {
                    ref.read(themeModeProvider.notifier).setMode(ThemeMode.dark);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeOption({
    required BuildContext context,
    required String title,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final screenColor = isDark ? Color(0xFFC4C4C4) : Color(0xFFF3F4F6);
    final barColor = isDark ? Color(0xFFA3A3A3) : Colors.white;
    final dotColor = isDark ? Color(0xFF737373) : Color(0xFFE5E7EB);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          // Device Mockup
          Container(
            width: 110,
            height: 200,
            decoration: BoxDecoration(
              color: screenColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                // Mockup Header
                Container(
                  height: 24,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Row(
                    children: [
                      SizedBox(width: 8),
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                      Spacer(),
                      Container(width: 6, height: 6, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                      SizedBox(width: 4),
                      Container(width: 6, height: 6, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                      SizedBox(width: 4),
                      Container(width: 6, height: 6, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                      SizedBox(width: 8),
                    ],
                  ),
                ),
                Spacer(),
                // Mockup Content / Button
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Color(0xFFFFC0CB), // Light pinkish
                    shape: BoxShape.circle,
                  ),
                ),
                Spacer(),
                // Mockup Footer
                Container(
                  height: 24,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(5, (index) => Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                    )),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontFamily: 'Roboto',
              color: isSelected
                  ? (context.isDark ? Colors.white : Colors.black87)
                  : Colors.grey.shade400,
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 12),
          // Checkbox / Radio
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? Color(0xFFFA22CC) : Colors.transparent,
              border: Border.all(
                color: isSelected ? Color(0xFFFA22CC) : Colors.grey.shade300,
                width: 2,
              ),
            ),
            child: isSelected
                ? Icon(Icons.check, color: Colors.white, size: 16)
                : null,
          ),
        ],
      ),
    );
  }
}
