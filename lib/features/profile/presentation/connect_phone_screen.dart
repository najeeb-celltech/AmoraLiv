import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';

class ConnectPhoneScreen extends StatefulWidget {
  final String? connectedPhone;

  const ConnectPhoneScreen({super.key, this.connectedPhone});

  @override
  State<ConnectPhoneScreen> createState() => _ConnectPhoneScreenState();
}

class _ConnectPhoneScreenState extends State<ConnectPhoneScreen> {
  final TextEditingController _phoneController = TextEditingController();
  bool _isValid = false;

  @override
  void initState() {
    super.initState();
    if (widget.connectedPhone != null && widget.connectedPhone!.isNotEmpty) {
      _phoneController.text = widget.connectedPhone!;
      _isValid = true;
    }
    _phoneController.addListener(() {
      setState(() {
        _isValid = _phoneController.text.length >= 8;
      });
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.amoraliv.card,
      appBar: AppBar(
        backgroundColor: context.amoraliv.card,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: context.isDark ? Brightness.light : Brightness.dark,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.amoraliv.ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.help_outline_rounded, color: context.amoraliv.ink),
            onPressed: () {},
          ),
          SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 16),
            Text(
              'Connect Phone Number',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                fontFamily: 'Outfit',
                color: context.amoraliv.ink,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'We\'ll send a verification code to this number.',
              style: TextStyle(
                fontSize: 16,
                color: context.amoraliv.subtle,
                fontFamily: 'Outfit',
              ),
            ),
            SizedBox(height: 32),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: context.amoraliv.ink, width: 1.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  // Country Code Dropdown (Mock)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Text('🇮🇳', style: TextStyle(fontSize: 20)),
                        SizedBox(width: 8),
                        Text(
                          '+91',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Outfit',
                            color: context.amoraliv.ink,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.keyboard_arrow_down_rounded, color: context.amoraliv.muted, size: 20),
                      ],
                    ),
                  ),
                  // Divider
                  Container(
                    width: 1,
                    height: 24,
                    color: context.amoraliv.border,
                  ),
                  // Text Field
                  Expanded(
                    child: TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: TextStyle(color: context.amoraliv.ink, fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'Outfit'),
                      decoration: InputDecoration(
                        hintText: 'Mobile number',
                        hintStyle: TextStyle(
                          fontSize: 16,
                          color: context.amoraliv.muted,
                          fontFamily: 'Outfit',
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                color: _isValid ? null : context.amoraliv.inputFill,
                gradient: _isValid
                    ? const LinearGradient(
                        colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      )
                    : null,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: _isValid ? () {} : null,
                  child: Center(
                    child: Text(
                      'Continue',
                      style: TextStyle(
                        color: _isValid ? Colors.white : context.amoraliv.muted,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Outfit',
                      ),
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
}

