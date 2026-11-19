import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';

class LinkedDevicesScreen extends StatefulWidget {
  const LinkedDevicesScreen({super.key});

  @override
  State<LinkedDevicesScreen> createState() => _LinkedDevicesScreenState();
}

class _LinkedDevicesScreenState extends State<LinkedDevicesScreen> {
  String _deviceName = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadDeviceName();
  }

  Future<void> _loadDeviceName() async {
    final deviceInfo = DeviceInfoPlugin();
    String name = 'Current Device';
    try {
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        name = '${androidInfo.brand} ${androidInfo.model}'.trim();
        if (name.isNotEmpty) {
          // Capitalize first letter of brand
          name = name[0].toUpperCase() + name.substring(1);
        }
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        name = iosInfo.name;
      } else if (Platform.isMacOS) {
        final macInfo = await deviceInfo.macOsInfo;
        name = macInfo.computerName;
      } else if (Platform.isWindows) {
        name = 'Windows PC';
      }
    } catch (e) {
      name = 'Current Device';
    }
    
    if (mounted) {
      setState(() {
        _deviceName = name;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.isDark ? Theme.of(context).scaffoldBackgroundColor : Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Color(0xFFFA22CC),
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        centerTitle: false,
        title: Text(
          'Linked Devices',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Device',
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto',
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.isDark ? Color(0xFF121212) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.isDark ? Color(0xFF262626) : Color(0xFFE5E7EB)),
                boxShadow: [
                  BoxShadow(
                    color: context.amoraliv.ink.withValues(alpha: 0.02),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Color(0xFFFA22CC).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.smartphone_rounded,
                      color: Color(0xFFFA22CC),
                      size: 24,
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _deviceName,
                          style: TextStyle(
                            color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            fontFamily: 'Roboto',
                            height: 1.15,
                          ),
                        ),
                        SizedBox(height: 1),
                        Text(
                          'Active now',
                          style: TextStyle(
                            color: Color(0xFF10B981), // Emerald green for active
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Roboto',
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 32),
            Text(
              'Other Devices',
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto',
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 16),
            Center(
              child: Padding(
                padding: EdgeInsets.only(top: 32),
                child: Column(
                  children: [
                    Icon(
                      Icons.devices_rounded,
                      color: context.amoraliv.border,
                      size: 64,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No other devices linked',
                      style: TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 15,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
