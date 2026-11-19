import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import 'connect_phone_screen.dart';
import 'linked_devices_screen.dart';
import 'join_agency_sheet.dart';
import 'my_accounts_sheet.dart';
import 'my_profile_screen.dart';

class AccountManagementScreen extends ConsumerWidget {
  final models.Document? profile;
  final String email;
  final VoidCallback onEmailTap;
  final VoidCallback onGoogleTap;
  final VoidCallback onDeleteTap;
  final VoidCallback onLogOut;

  const AccountManagementScreen({
    super.key,
    required this.profile,
    required this.email,
    required this.onEmailTap,
    required this.onGoogleTap,
    required this.onDeleteTap,
    required this.onLogOut,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayName = (profile?.data['displayName'] as String?)?.trim();
    final nameToDisplay = (displayName != null && displayName.isNotEmpty)
        ? displayName
        : 'AmoraLiv User';

    final rawUsername =
        (profile?.data['username'] as String?)?.trim() ?? 'amoraliv_user';
    final handleToDisplay = rawUsername.startsWith('@')
        ? rawUsername
        : '@$rawUsername';

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final vox = context.amoraliv;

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
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Account',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          // Top profile switcher card
          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MyProfileScreen(profile: profile),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: vox.border, width: 1.5),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: isDark ? Color(0xFF1C1C1C) : Color(0xFFD6DBDF),
                    child: Text(
                      nameToDisplay.characters.first.toUpperCase(),
                      style: TextStyle(
                        color: vox.ink,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nameToDisplay,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            fontFamily: 'Roboto',
                            color: vox.ink,
                            height: 1.15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 1),
                        Text(
                          handleToDisplay,
                          style: TextStyle(
                            color: vox.muted,
                            fontSize: 13,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildCircleBtn(Icons.camera_alt, vox.ink, vox.border),
                  SizedBox(width: 8),
                  _buildCircleBtn(Icons.keyboard_arrow_down, vox.ink, vox.border, onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: context.isDark
                          ? context.amoraliv.card
                          : Theme.of(context).scaffoldBackgroundColor,
                      isScrollControlled: true,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      builder: (_) => MyAccountsSheet(
                        nameToDisplay: nameToDisplay,
                        handleToDisplay: handleToDisplay,
                        profile: profile,
                        onLogOut: onLogOut,
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          Text(
            'You can add upto 5 accounts by clicking the account selection button above.',
            style: TextStyle(color: vox.muted, fontSize: 13, height: 1.4),
          ),
          SizedBox(height: 32),

          // Personal Info Section
          _buildSectionTitle('Personal info', vox.muted),
          _buildListItem(
            title: 'Email',
            subtitle: email,
            ink: vox.ink,
            muted: vox.muted,
            onTap: onEmailTap,
          ),
          SizedBox(height: 24),

          // Login Methods Section
          _buildSectionTitle('Login Methods', vox.muted),
          _buildListItem(
            title: 'Google',
            subtitle: email,
            iconAsset:
                'assets/images/google_logo.png', // Fallback to an icon if asset doesn't exist
            iconWidget: _buildGoogleIcon(),
            ink: vox.ink,
            muted: vox.muted,
            onTap: onGoogleTap,
          ),
          _buildListItem(
            title: 'Phone Number',
            trailingText: 'Connect',
            iconWidget: Icon(Icons.phone_android, color: vox.ink, size: 24),
            ink: vox.ink,
            muted: vox.muted,
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => ConnectPhoneScreen()));
            },
          ),
          SizedBox(height: 24),

          // Other Section
          _buildSectionTitle('Other', vox.muted),
          _buildListItem(
            title: 'Join an Agency',
            ink: vox.ink,
            muted: vox.muted,
            onTap: () => showJoinAgencySheet(context),
          ),
          _buildListItem(
            title: 'Linked Devices',
            subtitle: 'See all devices connected to this account',
            ink: vox.ink,
            muted: vox.muted,
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => LinkedDevicesScreen()));
            },
          ),
          SizedBox(height: 8),
          InkWell(
            onTap: onDeleteTap,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Text(
                'Delete Account',
                style: TextStyle(
                  color: Color(0xFFD32F2F), // Red color for delete
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleBtn(
    IconData icon,
    Color iconColor,
    Color borderColor, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Center(child: Icon(icon, color: iconColor, size: 18)),
      ),
    );
  }

  Widget _buildSectionTitle(String title, Color mutedColor) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Text(
        title,
        style: TextStyle(
          color: mutedColor,
          fontSize: 15,
          fontWeight: FontWeight.bold,
          fontFamily: 'Roboto',
        ),
      ),
    );
  }

  Widget _buildListItem({
    required String title,
    String? subtitle,
    String? trailingText,
    String? iconAsset,
    Widget? iconWidget,
    required Color ink,
    required Color muted,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (iconWidget != null) ...[iconWidget, SizedBox(width: 16)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'Roboto',
                      color: ink,
                      height: 1.15,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: muted, height: 1.2),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: TextStyle(
                  color: muted.withValues(alpha: 0.6),
                  fontSize: 14,
                ),
              ),
              SizedBox(width: 8),
            ],
            Icon(
              Icons.arrow_forward_ios,
              color: muted.withValues(alpha: 0.5),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleIcon() {
    return Image.asset(
      'assets/branding/google_logo.png',
      width: 24,
      height: 24,
    );
  }
}
