import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class ManageAdminsScreen extends StatefulWidget {
  const ManageAdminsScreen({super.key});

  @override
  State<ManageAdminsScreen> createState() => _ManageAdminsScreenState();
}

class _AdminItem {
  final String id;
  final String name;
  final String avatarAsset;
  bool isShieldActive;

  _AdminItem({
    required this.id,
    required this.name,
    required this.avatarAsset,
  }) : isShieldActive = true;
}

class _ManageAdminsScreenState extends State<ManageAdminsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final List<_AdminItem> _allAdmins = [
    _AdminItem(
      id: '1',
      name: 'Admin1',
      avatarAsset: 'assets/images/admin_1.png',
    ),
    _AdminItem(
      id: '2',
      name: 'Admin2',
      avatarAsset: 'assets/images/admin_2.png',
    ),
    _AdminItem(
      id: '3',
      name: 'Admin3',
      avatarAsset: 'assets/images/admin_3.png',
    ),
    _AdminItem(
      id: '4',
      name: 'Admin4',
      avatarAsset: 'assets/images/admin_4.png',
    ),
    _AdminItem(
      id: '5',
      name: 'Admin5',
      avatarAsset: 'assets/images/admin_5.png',
    ),
  ];

  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<_AdminItem> get _filteredAdmins {
    if (_searchQuery.trim().isEmpty) return _allAdmins;
    return _allAdmins
        .where((admin) =>
            admin.name.toLowerCase().contains(_searchQuery.trim().toLowerCase()))
        .toList();
  }

  void _toggleAdmin(_AdminItem admin) {
    HapticFeedback.lightImpact();
    setState(() {
      admin.isShieldActive = !admin.isShieldActive;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: Duration(seconds: 2),
        content: Text(
          admin.isShieldActive
              ? '${admin.name} assigned as Room Admin'
              : '${admin.name} removed from Admins',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const brandPink = Color(0xFFFA22CC);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: brandPink,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: brandPink,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Colors.white,
            size: 24,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Manage Admins',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Search Input Row
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: context.isDark ? Color(0xFF2C2C2E) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.isDark ? Color(0xFF3A3A3C) : Color(0xFFE5E7EB)),
                ),
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(Icons.search, color: Color(0xFF9CA3AF), size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        textAlignVertical: TextAlignVertical.center,
                        onChanged: (val) {
                          setState(() {
                            _searchQuery = val;
                          });
                        },
                        style: TextStyle(
                          fontSize: 16,
                          fontFamily: 'Roboto',
                          color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search',
                          hintStyle: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontFamily: 'Roboto',
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: Color(0xFF9E9E9E),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Admin List
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                itemCount: _filteredAdmins.length,
                itemBuilder: (context, index) {
                  final admin = _filteredAdmins[index];
                  return _buildAdminRow(admin);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminRow(_AdminItem admin) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          // Circular Avatar (width 58)
          ClipOval(
            child: SizedBox(
              width: 58,
              height: 58,
              child: Image.asset(
                admin.avatarAsset,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: context.amoraliv.border,
                  alignment: Alignment.center,
                  child: Text(
                    admin.name.isNotEmpty ? admin.name[0] : 'A',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: Color(0xFF666666),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: 18),

          // Admin Name
          Expanded(
            child: Text(
              admin.name,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
              ),
            ),
          ),

          // Shield Action Button - Real Lucide vector icon matching the design
          GestureDetector(
            onTap: () => _toggleAdmin(admin),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: Duration(milliseconds: 200),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: admin.isShieldActive
                    ? const LinearGradient(
                        colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      )
                    : null,
                color: admin.isShieldActive ? null : Colors.grey.shade400,
              ),
              alignment: Alignment.center,
              child: Icon(
                LucideIcons.shieldPlus,
                size: 20,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
