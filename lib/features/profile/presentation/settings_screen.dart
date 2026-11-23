import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../data/app_cache_service.dart';
import 'dark_mode_screen.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../live/presentation/pip_permission_service.dart';
import '../../live/presentation/live_mini_player_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final String? profileDocId;
  const SettingsScreen({super.key, this.profileDocId});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  static const String _pipPrefKey = 'pip_mode_enabled';

  bool _pipMode = false;
  bool _oneClickGifting = false;
  bool _incognitoPremium = false;
  bool _effectRecommendations = false;
  bool _isClearingSpace = false;
  bool _isSpaceCleared = false;
  int? _cacheSizeBytes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initPipState();
    _loadCacheSize();
  }

  Future<void> _loadCacheSize() async {
    try {
      final bytes = await AppCacheService.getCacheSizeBytes();
      if (mounted) {
        setState(() {
          _cacheSizeBytes = bytes;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _cacheSizeBytes = 0;
        });
      }
    }
  }

  Future<void> _initPipState() async {
    try {
      final granted = await PipPermissionService.isPipPermissionGranted();
      final prefs = await SharedPreferences.getInstance();
      final userPref = prefs.getBool(_pipPrefKey) ?? false;
      final effective = userPref && granted;
      if (mounted) {
        setState(() {
          _pipMode = effective;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPipPermissionWithRetry();
    }
  }

  Future<void> _checkPipPermissionWithRetry() async {
    await _checkPipPermission();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _checkPipPermission();
    });
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _checkPipPermission();
    });
  }

  Future<void> _checkPipPermission() async {
    try {
      final granted = await PipPermissionService.isPipPermissionGranted();
      final prefs = await SharedPreferences.getInstance();
      final userPref = prefs.getBool(_pipPrefKey) ?? false;
      final effective = userPref && granted;
      if (mounted) {
        setState(() {
          _pipMode = effective;
        });
      }
      await prefs.setBool(_pipPrefKey, effective);
      await PipPermissionService.updateNativePipState();
    } catch (_) {}
  }

  Future<void> _freeUpSpace() async {
    if (_isClearingSpace || _isSpaceCleared) return;
    setState(() {
      _isClearingSpace = true;
    });

    final result = await AppCacheService.clearAppCache();

    if (!mounted) return;
    setState(() {
      _cacheSizeBytes = result.remainingBytes;
      _isClearingSpace = false;
      _isSpaceCleared = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      backgroundColor: context.isDark ? Theme.of(context).scaffoldBackgroundColor : Color(0xFFF9FAFB), // Very light gray background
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
          'General',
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
          // Section: Live Settings
          Text(
            'Live Settings',
            style: TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto',
            ),
          ),
          SizedBox(height: 16),
          
          _buildToggleItem(
            title: 'Picture-in-Picture mode',
            value: _pipMode,
            onChanged: (val) async {
              if (val) {
                // When enabling: no in-app modal! Directly goes to the phone's default permission screen
                // so users can enable the permission from there
                setState(() => _pipMode = true);
                try {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool(_pipPrefKey, true);
                } catch (_) {}
                await PipPermissionService.updateNativePipState();
                await PipPermissionService.openPipSettings();
              } else {
                // When disabling: directly off in app, closes mini player, disables from phone,
                // and opens phone's permission screen so user can disable the permission from the phone too
                setState(() => _pipMode = false);
                try {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool(_pipPrefKey, false);
                } catch (_) {}
                LiveMiniPlayerService.instance.close();
                await PipPermissionService.updateNativePipState();
                await PipPermissionService.openPipSettings();
              }
            },
          ),
          _buildToggleItem(
            title: 'One-Click Gifting',
            subtitle: 'Automatically send gifts on First click',
            value: _oneClickGifting,
            onChanged: (val) => setState(() => _oneClickGifting = val),
          ),
          _buildToggleItem(
            title: 'Incognito in Premium',
            subtitle: 'Allow viewers to privately enter Premium as Incognito',
            value: _incognitoPremium,
            onChanged: (val) => setState(() => _incognitoPremium = val),
          ),
          _buildToggleItem(
            title: 'Effect Recommendations',
            subtitle: 'Suggest masks and seffects automatically',
            value: _effectRecommendations,
            onChanged: (val) => setState(() => _effectRecommendations = val),
          ),
          
          SizedBox(height: 32),
          
          // Section: Other
          Text(
            'Other',
            style: TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto',
            ),
          ),
          SizedBox(height: 16),
          
          _buildNavigatableItem(
            title: 'Appearance',
            trailingText: themeMode == ThemeMode.light ? 'Light' : themeMode == ThemeMode.dark ? 'Dark' : 'System',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => DarkModeScreen()),
              );
            },
          ),
          _buildNavigatableItem(
            title: 'Free Up Space',
            subtitle: _isClearingSpace
                ? 'Clearing...'
                : (_isSpaceCleared
                    ? 'Cleared'
                    : (_cacheSizeBytes == null
                        ? 'Calculating...'
                        : 'Clearable space: ${AppCacheService.formatBytes(_cacheSizeBytes!)}')),
            showChevron: false,
            onTap: _freeUpSpace,
          ),
          _buildNavigatableItem(
            title: 'Support',
            onTap: () {},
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
      padding: EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: subtitle != null ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(!value),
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

  Widget _buildNavigatableItem({
    required String title,
    String? subtitle,
    String? trailingText,
    bool showChevron = true,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.only(bottom: 24),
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
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: TextStyle(
                  color: Color(0xFFD1D5DB),
                  fontSize: 16,
                  fontFamily: 'Roboto',
                ),
              ),
              SizedBox(width: 4),
            ],
            if (showChevron)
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
}
