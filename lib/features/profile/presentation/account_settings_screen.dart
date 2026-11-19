import 'package:appwrite/models.dart' as models;
import 'package:flutter/cupertino.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import 'package:flutter/material.dart';
import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/current_user_avatar.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../social/presentation/social_providers.dart';
import '../data/profile_providers.dart';
import '../data/profile_repository.dart';
import 'partner_programs_screen.dart';
import 'qr_code_screen.dart';
import 'manage_admins_screen.dart';
import 'my_fans_screen.dart';
import 'top_gifters_screen.dart';
import 'performance_stats_screen.dart';
import 'privacy_screen.dart';
import 'notifications_screen.dart';
import 'chats_settings_screen.dart';
import 'vip_rewards_screen.dart';
import 'settings_screen.dart';
import 'my_profile_screen.dart';
import 'edit_profile_screen.dart';
import 'account_management_screen.dart';
import 'my_accounts_sheet.dart';
import '../../../app.dart';
import '../../../main.dart' show navigatorKey;
import '../../wallet/presentation/wallet_providers.dart' show homeTabIndexProvider;

class AccountSettingsScreen extends ConsumerWidget {
  final models.Document? profile;
  const AccountSettingsScreen({super.key, this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final liveProfile = ref.watch(myProfileProvider) ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null) ??
        profile;
    final displayName = (liveProfile?.data['displayName'] as String?)?.trim();
    final nameToDisplay = (displayName != null && displayName.isNotEmpty)
        ? displayName
        : 'AmoraLiv User';

    // username usually starts with @ or we add it
    final rawUsername =
        (liveProfile?.data['username'] as String?)?.trim() ?? 'amoraliv_user';
    final handleToDisplay = rawUsername.startsWith('@')
        ? rawUsername
        : '@$rawUsername';

    final email =
        (liveProfile?.data['email'] as String?)?.trim() ?? 'No email provided';

    final social = ref.read(socialRepositoryProvider);
    final avatarUrl = liveProfile == null
        ? ''
        : social.avatarUrl(liveProfile.data['avatarFileId'] as String?);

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
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'My Account',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.qr_code_scanner, color: Colors.white),
            onPressed: () {
              final refCode = (liveProfile?.data['amoraCode'] as String?)?.trim() ?? '';
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => QrCodeScreen(
                    profile: liveProfile,
                    referralCode: refCode,
                  ),
                ),
              );
            },
          ),
          SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          // Top Card
          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => MyProfileScreen(profile: liveProfile)),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.amoraliv.border),
              ),
              child: Row(
                children: [
                SizedBox(
                  width: 68,
                  height: 74.5,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Positioned(
                        top: 3.15,
                        left: 3.15,
                        child: CurrentUserAvatar(
                          size: 61.7,
                          showBorder: false,
                          profile: liveProfile,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MyProfileScreen(profile: liveProfile),
                              ),
                            );
                          },
                        ),
                      ),
                      IgnorePointer(
                        child: Image.asset(
                          'assets/images/vip_avatar_frame_rookie.png',
                          width: 68,
                          height: 74.5,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              nameToDisplay,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                fontFamily: 'Roboto',
                                color: context.amoraliv.ink,
                                height: 1.15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.verified, color: Colors.blue, size: 18),
                        ],
                      ),
                      SizedBox(height: 1),
                      Text(
                        handleToDisplay,
                        style: TextStyle(
                          color: context.amoraliv.muted,
                          fontSize: 14,
                          fontFamily: 'Roboto',
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => EditProfileScreen(profile: liveProfile),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: context.isDark
                            ? const Color(0xFF121212)
                            : Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.camera_alt,
                        color: context.amoraliv.ink,
                        size: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Icon(Icons.arrow_forward_ios, color: context.amoraliv.muted, size: 16),
              ],
            ),
          ),
          ),
          SizedBox(height: 24),
          
          // Special Program
          _buildSectionHeader(context, 'Special Program'),
          _buildNewItem(
            context: context,
            icon: Icons.group_outlined,
            title: 'Family',
            onTap: () {},
          ),
          _buildNewItem(
            context: context,
            icon: Icons.hexagon_outlined,
            title: 'Agency Program',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PartnerProgramsScreen()),
              );
            },
          ),
          _buildNewItem(
            context: context,
            icon: Icons.star_border,
            title: 'VIP Loyalty Rewards',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => VipRewardsScreen()),
              );
            },
          ),
          SizedBox(height: 16),

          // Settings
          _buildSectionHeader(context, 'Settings'),
          _buildNewItem(
            context: context,
            icon: Icons.account_circle_outlined,
            title: 'Accounts',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AccountManagementScreen(
                    profile: profile,
                    email: email,
                    onEmailTap: () => _showEmailSheet(context, email),
                    onGoogleTap: () => _showGoogleAccountSheet(context, email),
                    onDeleteTap: () => _showDeleteAccountStep1(context),
                    onLogOut: () => _showLogOutSheet(context, ref, avatarUrl),
                  ),
                ),
              );
            },
          ),
          _buildNewItem(
            context: context,
            iconWidget: LiveCommentIcon(
              size: 26,
              color: context.amoraliv.ink,
            ),
            title: 'Chats',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ChatsSettingsScreen()),
              );
            },
          ),
          _buildNewItem(
            context: context,
            icon: Icons.notifications_none,
            title: 'Notifications',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => NotificationsScreen()),
              );
            },
          ),
          _buildNewItem(
            context: context,
            icon: Icons.lock_outline,
            title: 'Privacy',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PrivacyScreen()),
              );
            },
          ),
          _buildNewItem(
            context: context,
            icon: Icons.settings_outlined,
            title: 'General',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => SettingsScreen()),
              );
            },
          ),
          SizedBox(height: 16),

          // Creator Tools
          _buildSectionHeader(context, 'Creator Tools'),
          _buildNewItem(
            context: context,
            icon: Icons.trending_up,
            title: 'Statistics',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PerformanceStatsScreen()),
              );
            },
          ),
          _buildNewItem(
            context: context,
            icon: CupertinoIcons.gift_fill,
            title: 'Top Gifters',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => TopGiftersScreen()),
              );
            },
          ),
          _buildNewItem(
            context: context,
            icon: Icons.favorite_border,
            title: 'My Fans',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => MyFansScreen()),
              );
            },
          ),
          _buildNewItem(
            context: context,
            icon: Icons.people_outline,
            title: 'Manage Admins',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ManageAdminsScreen()),
              );
            },
          ),
          SizedBox(height: 16),

          // Logins
          _buildSectionHeader(context, 'Logins'),
          _buildNewItem(
            context: context,
            icon: Icons.sync,
            title: 'Switch Account',
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: context.amoraliv.card,
                isScrollControlled: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (ctx) => MyAccountsSheet(
                  nameToDisplay: nameToDisplay,
                  handleToDisplay: handleToDisplay,
                  profile: liveProfile,
                  onLogOut: () {
                    _showLogOutSheet(context, ref, avatarUrl);
                  },
                ),
              );
            },
          ),
          _buildNewItem(
            context: context,
            icon: Icons.logout,
            title: 'Log Out',
            onTap: () {
              _showLogOutSheet(context, ref, avatarUrl);
            },
          ),
        ],
      ),
    );
  }



  Widget _buildNewItem({
    required BuildContext context,
    IconData? icon,
    Widget? iconWidget,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 16.0),
        child: Row(
          children: [
            iconWidget ?? (icon != null ? Icon(icon, color: context.amoraliv.ink, size: 26) : const SizedBox(width: 26, height: 26)),
            SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  fontFamily: 'Roboto',
                  color: context.amoraliv.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          color: context.amoraliv.muted,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFamily: 'Roboto',
        ),
      ),
    );
  }


  void _showEmailSheet(BuildContext context, String email) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.amoraliv.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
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
                SizedBox(height: 16),
                Text(
                  'Email',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                    color: context.amoraliv.ink,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  email,
                  style: TextStyle(
                    color: context.amoraliv.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Roboto',
                  ),
                ),
                SizedBox(height: 12),
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 14,
                      color: context.amoraliv.subtle,
                      fontFamily: 'Roboto',
                      height: 1.4,
                    ),
                    children: [
                      TextSpan(
                        text:
                            'Used only to contact you for special promotions and support.\n',
                      ),
                      TextSpan(
                        text: 'Not visible',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: context.amoraliv.ink,
                        ),
                      ),
                      TextSpan(text: ' to anyone in AmoraLiv.'),
                    ],
                  ),
                ),
                SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      side: BorderSide(
                        color: context.amoraliv.border,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      'Change',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                        color: context.amoraliv.ink,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: Text(
                    'Remove',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showGoogleAccountSheet(BuildContext context, String email) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.amoraliv.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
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
                SizedBox(height: 16),
                Text(
                  'Google Account',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                    color: context.amoraliv.ink,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  email,
                  style: TextStyle(
                    color: context.amoraliv.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Roboto',
                  ),
                ),
                SizedBox(height: 12),
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 14,
                      color: context.amoraliv.subtle,
                      fontFamily: 'Roboto',
                      height: 1.4,
                    ),
                    children: [
                      TextSpan(
                        text:
                            'Used only to access your AmoraLiv account. It is ',
                      ),
                      TextSpan(
                        text: 'not visible',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: context.amoraliv.ink,
                        ),
                      ),
                      TextSpan(text: ' to anyone in AmoraLiv.'),
                    ],
                  ),
                ),
                SizedBox(height: 24),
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
                    onPressed: () {
                      Navigator.of(ctx).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: Text(
                      'OK',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                      side: BorderSide(
                        color: context.amoraliv.border,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      'Change',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                        color: context.amoraliv.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDeleteAccountStep1(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.amoraliv.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(top: 12, bottom: 32, left: 24, right: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Grabber
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.amoraliv.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 24),
              Text(
                'Delete Account',
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: context.amoraliv.ink,
                ),
              ),
              SizedBox(height: 24),
              // Secure Mode Option
              InkWell(
                onTap: () {},
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.amoraliv.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.amoraliv.muted,
                        size: 24,
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Enable Secure Mode',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: context.amoraliv.ink,
                                height: 1.15,
                              ),
                            ),
                            SizedBox(height: 1),
                            Text(
                              'Access AmoraLiv via passcode and secure your app notifications. This feature can be turned on or off at any time.',
                              style: TextStyle(
                                fontSize: 13,
                                color: context.amoraliv.muted,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.amoraliv.muted,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),
              // Delete Account Option
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  _showDeleteAccountStep2(context);
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.amoraliv.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Color(0xFFFF3B30)),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Delete Account',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFFF3B30),
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: context.amoraliv.muted,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteAccountStep2(BuildContext context) {
    int? selectedReason;
    final reasons = [
      'I want to use a different account',
      'I encountered inappropriate or abusive users.',
      'Not satisfied with the app behaviour',
      'I no longer have an interest in using AmoraLiv',
      'Other reason',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: context.amoraliv.card,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                top: 12,
                bottom: MediaQuery.of(context).padding.bottom + 24,
                left: 24,
                right: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Grabber
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.amoraliv.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  SizedBox(height: 24),
                  Text(
                    'Why did you choose to leave AmoraLiv?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: context.amoraliv.ink,
                    ),
                  ),
                  SizedBox(height: 24),
                  ...List.generate(reasons.length, (index) {
                    return InkWell(
                      onTap: () => setState(() => selectedReason = index),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Icon(
                              selectedReason == index
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color: selectedReason == index
                                  ? Color(0xFFFA22CC)
                                  : context.amoraliv.subtle,
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                reasons[index],
                                style: TextStyle(
                                  color: context.amoraliv.ink,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w300,
                                  fontFamily: 'Roboto',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  SizedBox(height: 32),
                  // Delete Account Button
                  Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(27),
                      color: selectedReason == null
                          ? context.amoraliv.border
                          : null,
                      gradient: selectedReason != null
                          ? const LinearGradient(
                              colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            )
                          : null,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(27),
                        onTap: selectedReason != null
                            ? () {
                                Navigator.pop(context); // Close bottom sheet
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Account scheduled for deletion. You can reactivate by logging in within 60 days.',
                                    ),
                                    backgroundColor: context.amoraliv.ink,
                                    behavior: SnackBarBehavior.floating,
                                    duration: Duration(seconds: 4),
                                  ),
                                );
                                Navigator.of(
                                  context,
                                ).popUntil((route) => route.isFirst);
                              }
                            : null, // Disabled state
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.delete_outline,
                              color: selectedReason != null
                                  ? Colors.white
                                  : context.amoraliv.muted,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Delete Account',
                              style: TextStyle(
                                color: selectedReason != null
                                    ? Colors.white
                                    : context.amoraliv.muted,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  // Cancel Button
                  Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(27),
                      border: Border.all(color: context.amoraliv.border),
                      color: Colors.white,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(27),
                        onTap: () => Navigator.pop(context),
                        child: Center(
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              color: context.amoraliv.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _JoinAgencySheet extends StatefulWidget {
  const _JoinAgencySheet();

  @override
  State<_JoinAgencySheet> createState() => _JoinAgencySheetState();
}

class _JoinAgencySheetState extends State<_JoinAgencySheet> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.amoraliv.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Center(
                    child: Text(
                      'Enter Referral Code',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                        color: context.amoraliv.ink,
                      ),
                    ),
                  ),
                ),
                Icon(Icons.info_outline_rounded, color: Colors.grey.shade800),
              ],
            ),
            SizedBox(height: 16),
            Text(
              'Enter the 6-character code from your inviter to join their Agency.',
              style: TextStyle(
                fontSize: 15,
                color: context.amoraliv.subtle,
                fontFamily: 'Roboto',
              ),
            ),
            SizedBox(height: 20),
            TextField(
              controller: _codeController,
              decoration: InputDecoration(
                hintText: 'Enter your referral code',
                hintStyle: TextStyle(
                  color: context.amoraliv.muted,
                  fontFamily: 'Roboto',
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.amoraliv.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.amoraliv.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Color(0xFFFA22CC), width: 1.5),
                ),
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
                onPressed: () {
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: Text(
                  'Join Agency',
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
    );
  }
}

class _MyAccountsSheet extends ConsumerStatefulWidget {
  final String name;
  final String handle;

  const _MyAccountsSheet({
    required this.name,
    required this.handle,
  });

  @override
  ConsumerState<_MyAccountsSheet> createState() => _MyAccountsSheetState();
}

class _MyAccountsSheetState extends ConsumerState<_MyAccountsSheet> {
  bool _isEditing = false;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isEditing ? 'Log out' : 'My Accounts',
                  style: TextStyle(
                    color: context.amoraliv.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Roboto',
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isEditing = !_isEditing;
                    });
                  },
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size(50, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    _isEditing ? 'Cancel' : 'Edit',
                    style: TextStyle(
                      color: context.amoraliv.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 24),
            Row(
              children: [
                CurrentUserAvatar(
                  size: 48,
                  showBorder: false,
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.name,
                        style: TextStyle(
                          color: context.amoraliv.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Roboto',
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        widget.handle,
                        style: TextStyle(
                          color: context.amoraliv.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isEditing)
                  ElevatedButton(
                    onPressed: () {
                      // Action for logout
                      _showLogOutSheet(context, ref, null);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.amoraliv.card,
                      foregroundColor: Color(0xFFEF4444), // Red text
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Color(0xFFEF4444)),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      minimumSize: Size(0, 36),
                    ),
                    child: Text(
                      'Log out',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.radio_button_checked,
                    color: Color(0xFFFA22CC),
                    size: 24,
                  ),
              ],
            ),
            if (!_isEditing) ...[
              SizedBox(height: 24),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: context.isDark ? Color(0xFF121212) : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: context.amoraliv.border,
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: context.amoraliv.muted,
                      size: 24,
                    ),
                  ),
                  SizedBox(width: 16),
                  Text(
                    'Add New Account',
                    style: TextStyle(
                      fontSize: 16,
                      fontFamily: 'Roboto',
                      color: context.amoraliv.ink,
                    ),
                  ),
                ],
              ),
            ],
            SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}


void _showLogOutSheet(BuildContext context, WidgetRef ref, String? avatarUrl) {
  showModalBottomSheet(
    context: context,
    backgroundColor: context.isDark
        ? context.amoraliv.card
        : Theme.of(context).scaffoldBackgroundColor,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.amoraliv.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: 24),
              // Header
              Text(
                'Log Out',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                  color: context.amoraliv.ink,
                ),
              ),
              SizedBox(height: 24),
              // Subtitle
              Text(
                'Are you sure you want to log out of\nAmoraLiv?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontFamily: 'Roboto',
                  color: context.amoraliv.ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 32),
              // Log Out Button
              GestureDetector(
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await ref.read(authRepositoryProvider).signOut();
                  ref.read(isAuthenticatedProvider.notifier).clear();
                  ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.none);
                  ref.read(homeTabIndexProvider.notifier).state = 0;
                  final nav = navigatorKey.currentState;
                  if (nav != null) {
                    nav.popUntil((route) => route.isFirst);
                  } else if (context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(27),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Log Out',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16),
              // Cancel Button
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: TextButton.styleFrom(
                  minimumSize: Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(27),
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: context.amoraliv.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Roboto',
                  ),
                ),
              ),
              SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}
