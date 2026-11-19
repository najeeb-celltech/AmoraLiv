import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../data/blocked_users_provider.dart';

class BlockedUsersScreen extends ConsumerWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedUsers = ref.watch(blockedUsersProvider);
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: isDark
          ? Theme.of(context).scaffoldBackgroundColor
          : const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFA22CC),
        elevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: const Text(
          'Blocked Users',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: false,
      ),
      body: blockedUsers.isEmpty
          ? _buildEmptyState(context, isDark)
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              itemCount: blockedUsers.length,
              separatorBuilder: (_, _) => Divider(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
                height: 16,
              ),
              itemBuilder: (context, index) {
                final user = blockedUsers[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      // Avatar
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? const Color(0xFF121212)
                              : const Color(0xFFE5E7EB),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: user.avatarAsset != null &&
                                user.avatarAsset!.isNotEmpty
                            ? Image.asset(
                                user.avatarAsset!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _buildInitial(user),
                              )
                            : _buildInitial(user),
                      ),
                      const SizedBox(width: 12),

                      // User Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.displayName,
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 16,
                                fontWeight: FontWeight.w400,
                                color: isDark ? Colors.white : Colors.black87,
                                height: 1.15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 1),
                            Text(
                              user.handle.isNotEmpty
                                  ? user.handle
                                  : '@${user.displayName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 13,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.55)
                                    : Colors.black54,
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Unblock Button
                      TapBounce(
                        onTap: () {
                          ref
                              .read(blockedUsersProvider.notifier)
                              .unblockUser(user.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Unblocked ${user.displayName}'),
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            boxShadow: [
                              AppStyles.glowShadow(const Color(0xFFFA22CC), blur: 8, alpha: 0.25),
                            ],
                          ),
                          child: const Text(
                            'Unblock',
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'Roboto',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildInitial(BlockedUser user) {
    final letter = user.displayName.trim().isNotEmpty
        ? user.displayName.trim()[0].toUpperCase()
        : 'U';
    return Center(
      child: Text(
        letter,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
          fontFamily: 'Roboto',
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: const [
              Icon(
                LucideIcons.smile,
                size: 64,
                color: Color(0xFF9CA3AF),
              ),
              Positioned(
                top: -8,
                left: -8,
                child: Icon(
                  Icons.star_border_rounded,
                  size: 12,
                  color: Color(0xFF9CA3AF),
                ),
              ),
              Positioned(
                top: -2,
                right: -12,
                child: Icon(
                  Icons.circle_outlined,
                  size: 8,
                  color: Color(0xFF9CA3AF),
                ),
              ),
              Positioned(
                bottom: -2,
                left: -12,
                child: Icon(
                  Icons.circle_outlined,
                  size: 8,
                  color: Color(0xFF9CA3AF),
                ),
              ),
              Positioned(
                bottom: -8,
                right: -8,
                child: Icon(
                  Icons.add,
                  size: 12,
                  color: Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'No blocked users',
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF1E1E1E),
            ),
          ),
          const SizedBox(height: 64),
        ],
      ),
    );
  }
}
