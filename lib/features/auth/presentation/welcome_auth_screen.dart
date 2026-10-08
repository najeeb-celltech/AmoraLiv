import 'package:flutter/material.dart';

import 'live_auth_widgets.dart';
import 'live_rooms_marquee.dart';
import 'live_stage_shell.dart';
import 'boot_splash_screen.dart';

class WelcomeAuthScreen extends StatelessWidget {
  final VoidCallback onSignIn;
  final VoidCallback onCreateAccount;
  final VoidCallback? onGuest;

  const WelcomeAuthScreen({
    super.key,
    required this.onSignIn,
    required this.onCreateAccount,
    this.onGuest,
  });

  @override
  Widget build(BuildContext context) {
    return LiveStageShell(
      child: Stack(
        children: [
          LiveStageFloaters(count: 10),
          SafeArea(
            child: Column(
              children: [
                SizedBox(height: 16),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Center(
                    child: GestureDetector(
                      onTap: onGuest,
                      child: LiveWordmark(height: 34),
                    ),
                  ),
                ),
                SizedBox(height: 22),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 28),
                  child: LiveHeroTitle(
                    leading: 'Go ',
                    accent: 'Live',
                    trailing: '.\nWatch the room.',
                  ),
                ),
                SizedBox(height: 10),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 36),
                  child: Text(
                    'Jump into live rooms, send gifts, chat, comment, and share — or start your own stage tonight.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.62),
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: 18),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: LiveRoomsMarquee(),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(24, 8, 24, 18),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Container(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      child: Column(
                        children: [
                          LiveGradientButton(label: 'Sign In', onPressed: onSignIn),
                          SizedBox(height: 12),
                          LiveGhostButton(
                            label: 'Create Account',
                            onPressed: onCreateAccount,
                          ),
                          if (onGuest != null) ...[
                            SizedBox(height: 10),
                            GestureDetector(
                              onTap: onGuest,
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 4),
                                child: Text(
                                  'Explore as Guest',
                                  style: TextStyle(
                                    fontFamily: 'Roboto',
                                    color: Colors.white.withValues(alpha: 0.75),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
