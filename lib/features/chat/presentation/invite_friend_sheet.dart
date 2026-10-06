import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';

Future<void> shareInviteFriends([BuildContext? context]) async {
  const text =
      'Hey! Join me on AmoraLiv to chat, watch live streams, and connect with awesome creators! https://amoraliv.app/invite';
  try {
    await SharePlus.instance.share(ShareParams(text: text));
  } catch (_) {
    await Clipboard.setData(
      const ClipboardData(text: 'https://amoraliv.app/invite'),
    );
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invite link copied to clipboard!'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

Future<void> showInviteFriendSheet(BuildContext context) => shareInviteFriends(context);

class InviteFriendSheet extends StatefulWidget {
  const InviteFriendSheet({super.key});

  @override
  State<InviteFriendSheet> createState() => _InviteFriendSheetState();
}

class _InviteFriendSheetState extends State<InviteFriendSheet> {
  static const String _inviteUrl = 'https://amoraliv.app/invite?ref=user';
  static const String _shareText =
      'Hey! Join me on AmoraLiv to video chat, watch live streams, and connect with awesome creators! Download here: https://amoraliv.app/invite?ref=user';

  bool _copied = false;

  Future<void> _copyLink() async {
    await Clipboard.setData(const ClipboardData(text: _inviteUrl));
    if (!mounted) return;
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Invite link copied to clipboard!'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _shareNative([String? channel]) async {
    try {
      await SharePlus.instance.share(ShareParams(text: _shareText));
    } catch (_) {
      // Fallback copy if share sheet cannot open
      _copyLink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Container(
      decoration: BoxDecoration(
        color: vox.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: vox.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 16),

            // Header Icon Badge
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.brandPink, AppColors.brandIndigo],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandPink.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                LucideIcons.userPlus,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),

            // Title & Subtitle
            Text(
              'Invite Friends',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: vox.ink,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Share your invite link with friends to chat, watch live streams, and hang out on AmoraLiv!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: vox.muted,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Link copy box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: vox.inputFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: vox.border),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.link, size: 18, color: vox.muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _inviteUrl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: vox.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: _copyLink,
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.brandPink.withValues(alpha: 0.12),
                      foregroundColor: AppColors.brandPink,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: Icon(_copied ? LucideIcons.check : LucideIcons.copy, size: 15),
                    label: Text(
                      _copied ? 'Copied' : 'Copy',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Social apps row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _socialAction(
                  label: 'WhatsApp',
                  icon: LucideIcons.messageCircle,
                  color: const Color(0xFF25D366),
                  onTap: () => _shareNative('whatsapp'),
                ),
                _socialAction(
                  label: 'Telegram',
                  icon: LucideIcons.send,
                  color: const Color(0xFF0088CC),
                  onTap: () => _shareNative('telegram'),
                ),
                _socialAction(
                  label: 'Messages',
                  icon: LucideIcons.messageSquare,
                  color: const Color(0xFF00C853),
                  onTap: () => _shareNative('sms'),
                ),
                _socialAction(
                  label: 'Copy Link',
                  icon: LucideIcons.copy,
                  color: AppColors.brandIndigo,
                  onTap: _copyLink,
                ),
                _socialAction(
                  label: 'More',
                  icon: LucideIcons.share2,
                  color: AppColors.brandPink,
                  onTap: () => _shareNative('more'),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Big Gradient Share Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brandPink.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _shareNative();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  icon: const Icon(LucideIcons.share2, color: Colors.white, size: 18),
                  label: const Text(
                    'Share Invite Link',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _socialAction({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final vox = context.amoraliv;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.25), width: 1.2),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: vox.ink,
            ),
          ),
        ],
      ),
    );
  }
}
