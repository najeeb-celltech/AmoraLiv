import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Equal-width wallet tabs inside the shared pill chrome.
class WalletSegmentedTabs extends StatelessWidget {
  final TabController controller;
  final List<String> labels;
  final Color indicatorColor;

  const WalletSegmentedTabs({
    super.key,
    required this.controller,
    required this.labels,
    required this.indicatorColor,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final compact = labels.length >= 4;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        height: 44,
        padding: EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: isDark ? vox.inputFill : Color(0xFFF1F2F6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isDark ? vox.border : Color(0xFFE5E7EB)),
        ),
        child: TabBar(
          controller: controller,
          isScrollable: false,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelPadding: EdgeInsets.zero,
          padding: EdgeInsets.zero,
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStatePropertyAll(Colors.transparent),
          indicator: BoxDecoration(
            color: indicatorColor,
            borderRadius: BorderRadius.circular(11),
          ),
          labelColor: Colors.white,
          unselectedLabelColor: isDark ? vox.muted : Color(0xFF6B7280),
          labelStyle: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: compact ? 12 : 12.5,
          ),
          unselectedLabelStyle: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: compact ? 12 : 12.5,
          ),
          tabs: [
            for (final label in labels)
              Tab(
                height: 38,
                child: Align(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
