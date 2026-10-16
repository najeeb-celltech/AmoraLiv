import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class MyAccountsSheet extends StatefulWidget {
  final String nameToDisplay;
  final String handleToDisplay;
  final VoidCallback onLogOut;

  const MyAccountsSheet({
    super.key,
    required this.nameToDisplay,
    required this.handleToDisplay,
    required this.onLogOut,
  });

  @override
  State<MyAccountsSheet> createState() => _MyAccountsSheetState();
}

class _MyAccountsSheetState extends State<MyAccountsSheet> {
  bool _isEditing = false;

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24, left: 24, right: 24, top: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Grabber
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
            SizedBox(height: 24),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isEditing ? 'Log out' : 'My Accounts',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Roboto',
                    color: vox.ink,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isEditing = !_isEditing;
                    });
                  },
                  child: Text(
                    _isEditing ? 'Cancel' : 'Edit',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                      color: vox.muted,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 24),

            // Account Row
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: context.isDark ? Color(0xFF2C2C2E) : Color(0xFFEEEEEE),
                  child: Icon(Icons.person, color: Color(0xFF9E9E9E), size: 28),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.nameToDisplay,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          fontFamily: 'Roboto',
                          color: vox.ink,
                          height: 1.15,
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        widget.handleToDisplay,
                        style: TextStyle(
                          fontSize: 14,
                          color: vox.muted,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isEditing)
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).pop();
                      widget.onLogOut();
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                      child: const Text(
                        'Log out',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Color(0xFFFA22CC), width: 6),
                      color: context.isDark ? Theme.of(context).scaffoldBackgroundColor : Colors.white,
                    ),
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
                      shape: BoxShape.circle,
                      border: Border.all(color: vox.border, width: 1.5),
                    ),
                    child: Icon(Icons.add, color: vox.ink, size: 24),
                  ),
                  SizedBox(width: 16),
                  Text(
                    'Add New Account',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'Roboto',
                      color: vox.ink,
                    ),
                  ),
                ],
              ),
            ],
            SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
