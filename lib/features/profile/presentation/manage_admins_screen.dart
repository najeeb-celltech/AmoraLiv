import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../data/managed_admins_provider.dart';

class ManageAdminsScreen extends ConsumerStatefulWidget {
  const ManageAdminsScreen({super.key});

  @override
  ConsumerState<ManageAdminsScreen> createState() => _ManageAdminsScreenState();
}

class _ManageAdminsScreenState extends ConsumerState<ManageAdminsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<ManagedAdmin> _getFilteredAdmins(List<ManagedAdmin> allAdmins) {
    if (_searchQuery.trim().isEmpty) return allAdmins;
    final query = _searchQuery.trim().toLowerCase();
    return allAdmins.where((admin) {
      final matchesName = admin.name.toLowerCase().contains(query);
      final matchesHandle =
          admin.handle?.toLowerCase().contains(query) ?? false;
      return matchesName || matchesHandle;
    }).toList();
  }

  void _toggleAdmin(ManagedAdmin admin) {
    HapticFeedback.lightImpact();
    ref.read(managedAdminsProvider.notifier).toggleShield(admin.id);

    final nextActive = !admin.isShieldActive;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          nextActive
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
    final allAdmins = ref.watch(managedAdminsProvider);
    final filteredAdmins = _getFilteredAdmins(allAdmins);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: brandPink,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: brandPink,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Manage Admins',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 18,
            fontWeight: FontWeight.w500,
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: context.isDark
                      ? const Color(0xFF121212)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: context.isDark
                        ? const Color(0xFF262626)
                        : const Color(0xFFE5E7EB),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search,
                      color: Color(0xFF9CA3AF),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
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
                          color: context.isDark
                              ? Colors.white
                              : const Color(0xFF1E1E1E),
                        ),
                        decoration: const InputDecoration(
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
                        child: const Icon(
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
              child: filteredAdmins.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.admin_panel_settings_outlined,
                            size: 48,
                            color: Colors.grey.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No admins found'
                                : 'No admins yet',
                            style: TextStyle(
                              color: context.isDark
                                  ? Colors.white70
                                  : Colors.black54,
                              fontSize: 15,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      itemCount: filteredAdmins.length,
                      itemBuilder: (context, index) {
                        final admin = filteredAdmins[index];
                        return _buildAdminRow(admin);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminRow(ManagedAdmin admin) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          // Circular Avatar (width 58)
          ClipOval(
            child: SizedBox(width: 58, height: 58, child: _buildAvatar(admin)),
          ),
          const SizedBox(width: 18),

          // Admin Name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  admin.name,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    color: context.isDark
                        ? Colors.white
                        : const Color(0xFF1E1E1E),
                    height: 1.15,
                  ),
                ),
                if (admin.handle != null && admin.handle!.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    admin.handle!,
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 12.5,
                      color: context.isDark
                          ? Colors.white54
                          : const Color(0xFF6B7280),
                      height: 1.2,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Shield Action Button - Real Lucide vector icon matching the design
          GestureDetector(
            onTap: () => _toggleAdmin(admin),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: admin.isShieldActive
                    ? const LinearGradient(
                        colors: [
                          Color(0xFFFA22CC),
                          Color(0xFF936CE0),
                          Color(0xFF34ACEA),
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      )
                    : null,
                color: admin.isShieldActive ? null : Colors.grey.shade400,
              ),
              alignment: Alignment.center,
              child: const Icon(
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

  Widget _buildAvatar(ManagedAdmin admin) {
    if (admin.avatarAsset.startsWith('http')) {
      return Image.network(
        admin.avatarAsset,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _buildFallbackInitial(admin),
      );
    }
    return Image.asset(
      admin.avatarAsset,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          _buildFallbackInitial(admin),
    );
  }

  Widget _buildFallbackInitial(ManagedAdmin admin) {
    return Container(
      color: context.amoraliv.border,
      alignment: Alignment.center,
      child: Text(
        admin.name.isNotEmpty ? admin.name[0] : 'A',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 20,
          color: Color(0xFF666666),
        ),
      ),
    );
  }
}
