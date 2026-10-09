import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';

/// Own-profile only: referral code with compact Copy + Share icon buttons.
class InviteFriendsCard extends StatelessWidget {
  final String referralCode;

  const InviteFriendsCard({super.key, required this.referralCode});

  String get _shareText =>
      'Join me on AmoraLiv! Use my invite code $referralCode when you sign up.';

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: referralCode));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Referral code copied')),
    );
  }

  Future<void> _share() async {
    await SharePlus.instance.share(ShareParams(text: _shareText));
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    if (referralCode.isEmpty) return SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Invite friends',
          style: TextStyle(
            color: vox.ink,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.brandIndigo.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(CupertinoIcons.gift_fill, size: 18, color: AppColors.brandIndigo),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your referral code',
                      style: TextStyle(
                        color: vox.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      referralCode,
                      style: TextStyle(
                        color: vox.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              _iconBtn(
                tooltip: 'Copy',
                icon: LucideIcons.copy,
                color: AppColors.brandIndigo,
                onTap: () => _copy(context),
              ),
              SizedBox(width: 4),
              _iconBtn(
                tooltip: 'Share',
                icon: LucideIcons.share2,
                color: AppColors.brandPink,
                onTap: _share,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _iconBtn({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.12),
        shape: CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: CircleBorder(),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 16, color: color),
          ),
        ),
      ),
    );
  }
}
