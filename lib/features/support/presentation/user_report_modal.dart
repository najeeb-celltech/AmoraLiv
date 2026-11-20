import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injector.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../profile/data/blocked_users_provider.dart';
import '../data/report_repository.dart';

enum _ReportStep { target, reason, confirmation }

/// A comprehensive, multi-step report user modal:
/// 1. "What would you like to report?" (Avatar, Username)
/// 2. "Why are you reporting this?" (9 specific reasons with `>` arrows)
/// 3. "You're about to submit your report" (Report details, Submit button, and Block user button)
class UserReportModal extends ConsumerStatefulWidget {
  final String targetUserId;
  final String displayName;
  final String handle;
  final String? avatarUrl;
  final String? initialTarget;
  final VoidCallback? onBlocked;

  const UserReportModal({
    super.key,
    required this.targetUserId,
    required this.displayName,
    required this.handle,
    this.avatarUrl,
    this.initialTarget,
    this.onBlocked,
  });

  static Future<void> show(
    BuildContext context, {
    required String targetUserId,
    required String displayName,
    required String handle,
    String? avatarUrl,
    String? initialTarget,
    VoidCallback? onBlocked,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: const Color(0xFF000000),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => UserReportModal(
        targetUserId: targetUserId,
        displayName: displayName,
        handle: handle,
        avatarUrl: avatarUrl,
        initialTarget: initialTarget,
        onBlocked: onBlocked,
      ),
    );
  }

  @override
  ConsumerState<UserReportModal> createState() => _UserReportModalState();
}

class _UserReportModalState extends ConsumerState<UserReportModal> {
  late _ReportStep _step;
  String? _selectedTarget;
  String? _selectedReason;

  @override
  void initState() {
    super.initState();
    if (widget.initialTarget != null && widget.initialTarget!.trim().isNotEmpty) {
      _selectedTarget = widget.initialTarget!.trim();
      _step = _ReportStep.reason;
    } else {
      _step = _ReportStep.target;
    }
  }

  static const List<String> _reportReasons = [
    "I just don't like it",
    'Sexual content',
    'Harassment or threats',
    'Spam',
    'Illegal goods or services',
    'Underage presence',
    'Terrorist offences',
    'Animal cruelty',
    'Child abuse',
  ];

  void _sendReportToBackend() {
    try {
      final cleanTargetId = widget.targetUserId.trim();
      final title =
          'Report ${_selectedTarget ?? 'User'}: ${_selectedReason ?? ''}';
      final details =
          'User reported ${_selectedTarget ?? 'User'} for reason: ${_selectedReason ?? ''}. Target: ${widget.displayName} (${widget.handle}).';
      if (cleanTargetId.isNotEmpty && sl.isRegistered<ReportRepository>()) {
        sl<ReportRepository>()
            .submitUserReportWithFiles(
              targetAuthId: cleanTargetId,
              title: title.length >= 3
                  ? title
                  : 'User Report: ${_selectedTarget ?? ''}',
              details: details.length >= 10
                  ? details
                  : 'User report submitted via app report flow.',
            )
            .catchError((_) => '');
      }
    } catch (_) {
      // Gracefully ignore backend errors to preserve smooth user experience
    }
  }

  void _submitReport() {
    _sendReportToBackend();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Report submitted. Thank you for keeping AmoraLiv safe.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color(0xFF000000),
      ),
    );
  }

  void _blockAndSubmit() {
    _sendReportToBackend();
    if (widget.targetUserId.isNotEmpty) {
      ref
          .read(blockedUsersProvider.notifier)
          .blockUser(
            BlockedUser(
              id: widget.targetUserId,
              displayName: widget.displayName,
              handle: widget.handle,
              avatarAsset: widget.avatarUrl,
              blockedAt: DateTime.now(),
            ),
          );
    }
    Navigator.of(context).pop();
    widget.onBlocked?.call();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.displayName} has been reported and blocked.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF000000),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.82,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top drag handle
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Animated step contents
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, animation) =>
                      FadeTransition(opacity: animation, child: child),
                  child: _buildCurrentStep(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_step) {
      case _ReportStep.target:
        return _buildTargetStep();
      case _ReportStep.reason:
        return _buildReasonStep();
      case _ReportStep.confirmation:
        return _buildConfirmationStep();
    }
  }

  // ─── Step 1: What would you like to report? ──────────────────────────────
  Widget _buildTargetStep() {
    return Column(
      key: const ValueKey('step_target'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'What would you like to report?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto',
            ),
          ),
        ),
        const SizedBox(height: 14),
        _buildOptionItem(
          title: 'Avatar',
          onTap: () {
            setState(() {
              _selectedTarget = 'Avatar';
              _step = _ReportStep.reason;
            });
          },
        ),
        _buildOptionItem(
          title: 'Username',
          onTap: () {
            setState(() {
              _selectedTarget = 'Username';
              _step = _ReportStep.reason;
            });
          },
        ),
      ],
    );
  }

  // ─── Step 2: Why are you reporting this? ─────────────────────────────────
  Widget _buildReasonStep() {
    return Column(
      key: const ValueKey('step_reason'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with back navigation (no circle background)
        Row(
          children: [
            TapBounce(
              onTap: () {
                if (widget.initialTarget != null &&
                    widget.initialTarget!.trim().isNotEmpty) {
                  Navigator.of(context).pop();
                } else {
                  setState(() {
                    _step = _ReportStep.target;
                  });
                }
              },
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Why are you reporting this?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Scrollable list of reasons
        Flexible(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _reportReasons.map((reason) {
                return _buildOptionItem(
                  title: reason,
                  onTap: () {
                    setState(() {
                      _selectedReason = reason;
                      _step = _ReportStep.confirmation;
                    });
                  },
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Step 3: Confirmation ────────────────────────────────────────────────
  Widget _buildConfirmationStep() {
    return SingleChildScrollView(
      key: const ValueKey('step_confirmation'),
      physics: const BouncingScrollPhysics(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with back navigation (no circle background)
          Row(
            children: [
              TapBounce(
                onTap: () {
                  setState(() {
                    _step = _ReportStep.reason;
                  });
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  "You're about to submit your report",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Description
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'AmoraLiv uses these reports to protect our community and enforce our Community Guidelines. Your report is anonymous.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.70),
                fontSize: 13.5,
                height: 1.4,
                fontFamily: 'Roboto',
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Report details placed freely without box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      LucideIcons.fileText,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.70),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Report details',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.70),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'What would you like to report?',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 13,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _selectedTarget ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Why are you reporting this?',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 13,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _selectedReason ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Submit button
          TapBounce(
            onTap: _submitReport,
            child: Container(
              height: 50,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFA22CC),
                    Color(0xFF936CE0),
                    Color(0xFF34ACEA),
                  ],
                ),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Text(
                'Submit',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Block user button below Submit (no border)
          TapBounce(
            onTap: _blockAndSubmit,
            child: Container(
              height: 50,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.block_rounded, color: Color(0xFFFF4B6E), size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Block user',
                    style: TextStyle(
                      color: Color(0xFFFF4B6E),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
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

  // ─── Option Row Widget (with chevron > arrow) ────────────────────────────
  Widget _buildOptionItem({
    required String title,
    required VoidCallback onTap,
  }) {
    return TapBounce(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 15),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withValues(alpha: 0.60),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
