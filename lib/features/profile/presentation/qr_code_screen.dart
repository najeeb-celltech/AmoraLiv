import 'dart:async';

import 'package:appwrite/models.dart' as models;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/current_user_avatar.dart';
import '../data/profile_providers.dart';
import '../data/profile_repository.dart';

class QrCodeScreen extends ConsumerStatefulWidget {
  final models.Document? profile;
  final String referralCode;

  const QrCodeScreen({
    super.key,
    required this.profile,
    required this.referralCode,
  });

  @override
  ConsumerState<QrCodeScreen> createState() => _QrCodeScreenState();
}

class _QrCodeScreenState extends ConsumerState<QrCodeScreen>
    with WidgetsBindingObserver {
  static const MethodChannel _channel = MethodChannel('com.amoraliv.app/pip');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enableBrightMode();
    // Re-apply once the first frame / route transition has settled.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _enableBrightMode();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _enableBrightMode();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _restoreNormalBrightness();
    }
  }

  void _enableBrightMode() {
    unawaited(_setMaxBrightness());
    unawaited(_setWakelock(true));
  }

  void _restoreNormalBrightness() {
    unawaited(_restoreBrightness());
    unawaited(_setWakelock(false));
  }

  Future<void> _setMaxBrightness() async {
    try {
      await _channel.invokeMethod('setMaxBrightness');
    } catch (_) {}
  }

  Future<void> _restoreBrightness() async {
    try {
      await _channel.invokeMethod('restoreBrightness');
    } catch (_) {}
  }

  Future<void> _setWakelock(bool enable) async {
    try {
      if (enable) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _restoreNormalBrightness();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final liveProfile =
        ref.watch(myProfileProvider) ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null) ??
        widget.profile;

    final displayName =
        (liveProfile?.data['displayName'] as String?)?.trim() ??
        (liveProfile?.data['name'] as String?)?.trim();
    final nameToDisplay = (displayName != null && displayName.isNotEmpty)
        ? displayName
        : 'AmoraLiv User';

    final rawUsername =
        (liveProfile?.data['username'] as String?)?.trim() ??
        (liveProfile?.data['nickname'] as String?)?.trim() ??
        'amoraliv_user';
    final handleToDisplay = rawUsername.startsWith('@')
        ? rawUsername
        : '@$rawUsername';

    final activeCode =
        (liveProfile?.data['amoraCode'] as String?)?.trim() ??
        (liveProfile?.data['referralCode'] as String?)?.trim() ??
        widget.referralCode;

    // Using the username/handle to generate a unique QR code via qrserver API
    final qrData = Uri.encodeComponent('amoraliv://user/$rawUsername');
    final qrImageUrl =
        'https://api.qrserver.com/v1/create-qr-code/?size=250x250&data=$qrData&color=000000&bgcolor=FFFFFF';

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _restoreNormalBrightness();
        }
      },
      child: Scaffold(
        backgroundColor: context.isDark
            ? Theme.of(context).scaffoldBackgroundColor
            : Color(0xFFF9FAFB),
        appBar: AppBar(
          backgroundColor: Color(0xFFFA22CC),
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
          ),
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
            onPressed: () {
              _restoreNormalBrightness();
              Navigator.of(context).pop();
            },
          ),
          titleSpacing: 0,
          title: Text(
            'My Amora Code',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Roboto',
              fontSize: 20,
              fontWeight: FontWeight.w500,
            ),
          ),
          centerTitle: false,
          actions: [
            IconButton(
              icon: Transform.flip(
                flipX: true,
                child: const Icon(
                  Icons.reply_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              onPressed: () {
                SharePlus.instance.share(
                  ShareParams(
                    text:
                        'Scan my Amora Code or use my invite code $activeCode to join AmoraLiv!',
                  ),
                );
              },
            ),
          ],
        ),
        // Static (non-scrollable) page: content is centered and only scales
        // down on very small screens so it never overflows.
        body: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Friends can scan this to start a chat with you',
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Roboto',
                  ),
                ),
                SizedBox(height: 32),

                // QR Code Container
                Container(
                  width: 250,
                  height: 250,
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: context.amoraliv.ink.withValues(alpha: 0.04),
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: CachedNetworkImage(
                    imageUrl: qrImageUrl,
                    fit: BoxFit.contain,
                    placeholder: (context, url) => Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFFA22CC),
                      ),
                    ),
                    errorWidget: (context, url, error) => Center(
                      child: Icon(
                        Icons.qr_code_2_rounded,
                        size: 100,
                        color: Color(0xFFD1D5DB),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 48),

                // Profile Picture
                CurrentUserAvatar(
                  size: 80,
                  showBorder: false,
                  profile: liveProfile,
                  onTap: () {},
                ),

                SizedBox(height: 16),

                // Name
                Text(
                  nameToDisplay,
                  style: TextStyle(
                    color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                    height: 1.15,
                  ),
                ),

                SizedBox(height: 1),

                // Handle
                Text(
                  handleToDisplay,
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 16,
                    fontFamily: 'Roboto',
                    height: 1.2,
                  ),
                ),
                SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
