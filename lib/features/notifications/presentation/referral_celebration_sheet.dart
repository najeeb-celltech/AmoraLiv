import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';

enum ReferralCelebrationKind { referrerJoined, joinerWelcome }

/// Polished sheet encouraging wallet top-ups after a referral KYC join.
Future<bool> showReferralCelebrationSheet(
  BuildContext context, {
  required ReferralCelebrationKind kind,
  String title = '',
  String body = '',
  String? fromName,
  int coins = 0,
  int pct = 0,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ReferralCelebrationSheet(
      kind: kind,
      title: title,
      body: body,
      fromName: fromName,
      coins: coins,
      pct: pct,
    ),
  ).then((v) => v ?? false);
}

class _ReferralCelebrationSheet extends StatelessWidget {
  final ReferralCelebrationKind kind;
  final String title;
  final String body;
  final String? fromName;
  final int coins;
  final int pct;

  const _ReferralCelebrationSheet({
    required this.kind,
    required this.title,
    required this.body,
    required this.fromName,
    required this.coins,
    required this.pct,
  });

  bool get _isReferrer => kind == ReferralCelebrationKind.referrerJoined;

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final accent = _isReferrer ? AppColors.brandTeal : AppColors.brandIndigo;
    final name = (fromName ?? '').trim();
    final headline = title.trim().isNotEmpty
        ? title.trim()
        : (_isReferrer
            ? (name.isEmpty ? 'Someone joined with your invite' : '$name joined with your invite')
            : 'Add coins & unlock AmoraLiv');
    final copy = body.trim().isNotEmpty
        ? body.trim()
        : (_isReferrer
            ? (pct > 0
                ? 'Ask them to add coins to their wallet — you earn $pct% on every top-up.'
                : 'Ask them to add coins to their wallet so you can earn commission.')
            : (pct > 0
                ? 'Top up your wallet to send gifts and chat. Your friend earns $pct% when you recharge.'
                : 'Top up your wallet to send gifts and chat on AmoraLiv.'));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Material(
          color: vox.card,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                top: -40,
                right: -30,
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accent.withValues(alpha: 0.28),
                        accent.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -50,
                left: -20,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.brandPink.withValues(alpha: 0.16),
                        AppColors.brandPink.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(22, 16, 22, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: vox.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    SizedBox(height: 22),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            accent,
                            accent.withValues(alpha: 0.72),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.35),
                            blurRadius: 22,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        _isReferrer ? CupertinoIcons.gift_fill : LucideIcons.wallet,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    SizedBox(height: 18),
                    Text(
                      _isReferrer ? 'Referral win' : 'You\'re in',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        letterSpacing: 0.6,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      headline,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: vox.ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 22,
                        height: 1.2,
                        letterSpacing: -0.4,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      copy,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: vox.subtle,
                        fontSize: 15,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (_isReferrer && (coins > 0 || pct > 0)) ...[
                      SizedBox(height: 18),
                      Row(
                        children: [
                          if (coins > 0)
                            Expanded(
                              child: _StatChip(
                                label: 'Welcome bonus',
                                value: '+$coins',
                                color: AppColors.brandTeal,
                              ),
                            ),
                          if (coins > 0 && pct > 0) SizedBox(width: 10),
                          if (pct > 0)
                            Expanded(
                              child: _StatChip(
                                label: 'On top-ups',
                                value: '$pct%',
                                color: AppColors.brandIndigo,
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (!_isReferrer && pct > 0) ...[
                      SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          'Your invite friend earns $pct% whenever you add coins.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: vox.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: 22),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          _isReferrer ? 'Open wallet' : 'Add coins now',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(
                        'Maybe later',
                        style: TextStyle(
                          color: vox.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 20,
              letterSpacing: -0.3,
            ),
          ),
          SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: vox.muted,
              fontWeight: FontWeight.w700,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
