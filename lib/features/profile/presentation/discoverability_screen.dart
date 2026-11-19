import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';

import 'hide_countries_screen.dart';

class DiscoverabilityScreen extends StatefulWidget {
  const DiscoverabilityScreen({super.key});

  @override
  State<DiscoverabilityScreen> createState() => _DiscoverabilityScreenState();
}

class _DiscoverabilityScreenState extends State<DiscoverabilityScreen> {
  bool _hideLocation = false;
  bool _hideAge = false;
  String _livePartySetting = 'Everyone';
  String _audioRoomSetting = 'Everyone';
  String _liveChatSetting = 'Everyone';
  String _familiesSetting = 'Everyone';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.isDark
          ? Theme.of(context).scaffoldBackgroundColor
          : Color(0xFFF9FAFB), // Consistent background
      appBar: AppBar(
        backgroundColor: Color(0xFFFA22CC), // App theme primary
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        centerTitle: false,
        title: Text(
          'Discoverability',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          _buildItem(
            title: 'Live Party',
            subtitle: 'Who can invite me to Live Parties',
            trailingText: _livePartySetting,
            onTap: () {
              _showSelectionSheet(
                title: 'WHO CAN INVITE ME TO LIVE PARTIES',
                currentValue: _livePartySetting,
                onSave: (val) {
                  setState(() => _livePartySetting = val);
                },
              );
            },
          ),
          SizedBox(height: 24),
          _buildItem(
            title: 'Audio Room',
            subtitle: 'Who can invite me to Audio Room',
            trailingText: _audioRoomSetting,
            onTap: () {
              _showSelectionSheet(
                title: 'WHO CAN INVITE ME TO AUDIO ROOM',
                currentValue: _audioRoomSetting,
                onSave: (val) {
                  setState(() => _audioRoomSetting = val);
                },
              );
            },
          ),
          SizedBox(height: 24),
          _buildItem(
            title: 'Live Chat',
            subtitle: 'Who can chat',
            trailingText: _liveChatSetting,
            onTap: () {
              _showSelectionSheet(
                title: 'WHO CAN CHAT',
                currentValue: _liveChatSetting,
                options: ['Everyone', 'Followers'],
                onSave: (val) {
                  setState(() => _liveChatSetting = val);
                },
              );
            },
          ),
          SizedBox(height: 24),
          _buildItem(
            title: 'Families',
            subtitle: 'Who can Invite me to Families',
            trailingText: _familiesSetting,
            onTap: () {
              _showSelectionSheet(
                title: 'WHO CAN INVITE ME TO FAMILIES',
                currentValue: _familiesSetting,
                options: ['Everyone', 'My Network', 'No One'],
                onSave: (val) {
                  setState(() => _familiesSetting = val);
                },
              );
            },
          ),
          SizedBox(height: 32),
          _buildToggleItem(
            title: 'Hide Location',
            value: _hideLocation,
            onChanged: (val) => setState(() => _hideLocation = val),
          ),
          SizedBox(height: 32),
          _buildToggleItem(
            title: 'Hide Age In Profile',
            value: _hideAge,
            onChanged: (val) => setState(() => _hideAge = val),
          ),
          SizedBox(height: 32),
          _buildItem(
            title: 'Hide Countries',
            subtitle:
                'Hide your profile & Lives from viewers in selected\ncountries',
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => HideCountriesScreen()));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildItem({
    required String title,
    String? subtitle,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'Roboto',
                    height: 1.15,
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 14,
                      fontFamily: 'Roboto',
                      height: 1.2,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 16),
          if (trailingText != null) ...[
            Text(
              trailingText,
              style: TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 16,
                fontWeight: FontWeight.normal,
                fontFamily: 'Roboto',
              ),
            ),
            SizedBox(width: 8),
          ],
          Icon(Icons.chevron_right_rounded, color: Color(0xFF9CA3AF), size: 24),
        ],
      ),
    );
  }

  Widget _buildToggleItem({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
              fontSize: 16,
              fontWeight: FontWeight.w400,
              fontFamily: 'Roboto',
            ),
          ),
        ),
        SizedBox(width: 16),
        GestureDetector(
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: Duration(milliseconds: 200),
            width: 52,
            height: 30,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: value ? Color(0xFFFA22CC) : Color(0xFFD1D5DB),
            ),
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  top: 2,
                  left: value ? 24 : 2,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showSelectionSheet({
    required String title,
    required String currentValue,
    required ValueChanged<String> onSave,
    List<String> options = const ['Everyone', 'My Network'],
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.isDark
          ? context.amoraliv.card
          : Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _SelectionSheet(
        title: title,
        initialValue: currentValue,
        options: options,
        onSave: onSave,
      ),
    );
  }
}

class _SelectionSheet extends StatefulWidget {
  final String title;
  final String initialValue;
  final ValueChanged<String> onSave;
  final List<String> options;

  const _SelectionSheet({
    required this.title,
    required this.initialValue,
    required this.onSave,
    required this.options,
  });

  @override
  State<_SelectionSheet> createState() => _SelectionSheetState();
}

class _SelectionSheetState extends State<_SelectionSheet> {
  late String _selectedValue;

  @override
  void initState() {
    super.initState();
    _selectedValue = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.amoraliv.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 24),
            Text(
              widget.title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto',
                color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 32),
            ...widget.options.map(
              (option) => Padding(
                padding: EdgeInsets.only(bottom: 24),
                child: _buildRadioOption(option),
              ),
            ),
            SizedBox(height: 16),
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFA22CC),
                    Color(0xFF936CE0),
                    Color(0xFF34ACEA),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () {
                  widget.onSave(_selectedValue);
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: Text(
                  'Save',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRadioOption(String value) {
    final isSelected = _selectedValue == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedValue = value;
        });
      },
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontFamily: 'Roboto',
              color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
            ),
          ),
          if (isSelected)
            Icon(Icons.check_circle, color: Color(0xFFFA22CC), size: 24)
          else
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: context.amoraliv.muted, width: 2),
              ),
            ),
        ],
      ),
    );
  }
}
