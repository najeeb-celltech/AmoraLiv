import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';

/// Shows a bottom modal sheet to enter a 6-character referral code and join an agency.
Future<void> showJoinAgencySheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    enableDrag: true,
    backgroundColor: context.isDark
        ? context.amoraliv.card
        : Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const JoinAgencySheet(),
  );
}

class JoinAgencySheet extends StatefulWidget {
  const JoinAgencySheet({super.key});

  @override
  State<JoinAgencySheet> createState() => _JoinAgencySheetState();
}

class _JoinAgencySheetState extends State<JoinAgencySheet> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _codeController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _codeController.removeListener(_onTextChanged);
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;
    final code = _codeController.text.trim();
    final isValid = code.length == 6;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + keyboardInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top drag grabber
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: vox.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title row with close icon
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
                          color: vox.ink,
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Icon(
                      Icons.close_rounded,
                      color: vox.muted,
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Subtitle instructions
              Text(
                'Enter the 6-character referral code from your inviter to join their Agency.',
                style: TextStyle(
                  fontSize: 14.5,
                  color: vox.subtle,
                  fontFamily: 'Roboto',
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 20),

              // Referral Code Input
              TextField(
                controller: _codeController,
                autofocus: true,
                maxLength: 6,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(6),
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                ],
                style: TextStyle(
                  color: vox.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto',
                  letterSpacing: 2.0,
                ),
                decoration: InputDecoration(
                  hintText: 'Enter your referral code',
                  counterText: '',
                  hintStyle: TextStyle(
                    color: vox.muted,
                    fontSize: 14,
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight.w400,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  filled: true,
                  fillColor: vox.inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: vox.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: vox.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: Color(0xFFFA22CC),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Join Agency Button
              // When less than 6 chars: little light / dimmed gradient
              // When 6 chars entered: full vibrant original color
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: isValid
                      ? const LinearGradient(
                          colors: [
                            Color(0xFFFA22CC),
                            Color(0xFF936CE0),
                            Color(0xFF34ACEA),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : LinearGradient(
                          colors: [
                            const Color(0xFFFA22CC).withValues(alpha: 0.35),
                            const Color(0xFF936CE0).withValues(alpha: 0.35),
                            const Color(0xFF34ACEA).withValues(alpha: 0.35),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                  boxShadow: isValid
                      ? [
                          BoxShadow(
                            color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : const [],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(26),
                    onTap: isValid
                        ? () {
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Joined agency with code $code'),
                                backgroundColor: context.isDark
                                    ? const Color(0xFF121212)
                                    : const Color(0xFF1E1E28),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          }
                        : null,
                    child: Center(
                      child: Text(
                        'Join Agency',
                        style: TextStyle(
                          color: isValid
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.65),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
