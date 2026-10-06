import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';

/// Static info page (Privacy / Terms / About) — theme-aware for light & dark.
class InfoPage extends StatelessWidget {
  final String title;
  final String accentWord;
  final Color accentColor;
  final IconData icon;
  final String subtitle;
  final List<InfoSection> sections;
  final DateTime? lastUpdated;

  const InfoPage({
    super.key,
    required this.title,
    required this.accentWord,
    required this.accentColor,
    required this.icon,
    required this.subtitle,
    required this.sections,
    this.lastUpdated,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final scaffold = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: scaffold,
      appBar: AppBar(
        backgroundColor: scaffold,
        elevation: 0,
        foregroundColor: vox.ink,
        leadingWidth: amoraAppBarLeadingWidth(context),
        leading: const AmoraLivBackButton(),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: accentColor, size: 26),
                ),
              ],
            ),
            const SizedBox(height: 14),
            RichText(
              text: TextSpan(
                style: TextStyle(
                  color: vox.ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                  letterSpacing: -0.5,
                ),
                children: [
                  TextSpan(text: title),
                  const TextSpan(text: ' '),
                  TextSpan(
                      text: accentWord, style: TextStyle(color: accentColor)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                color: vox.subtle,
                fontSize: 15,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (lastUpdated != null) ...[
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.clock, size: 12, color: accentColor),
                    const SizedBox(width: 6),
                    Text(
                      'Last updated · ${lastUpdated!.toLocal().toString().split(" ").first}',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            for (final s in sections) ...[
              _sectionCard(context, s),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionCard(BuildContext context, InfoSection s) {
    final vox = context.amoraliv;
    return AmoraLivCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(s.icon ?? LucideIcons.circleDot,
                    size: 15, color: accentColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.title,
                  style: TextStyle(
                    color: vox.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final p in s.paragraphs) ...[
            Text(
              p,
              style: TextStyle(
                color: vox.subtle,
                fontSize: 14.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
          ],
          for (final b in s.bullets) ...[
            _bullet(context, b),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }

  Widget _bullet(BuildContext context, String text) {
    final vox = context.amoraliv;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Container(
            width: 5,
            height: 5,
            decoration:
                BoxDecoration(color: accentColor, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: vox.subtle,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class InfoSection {
  final String title;
  final IconData? icon;
  final List<String> paragraphs;
  final List<String> bullets;
  const InfoSection({
    required this.title,
    this.icon,
    this.paragraphs = const [],
    this.bullets = const [],
  });
}
