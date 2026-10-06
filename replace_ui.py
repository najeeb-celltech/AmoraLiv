import re

file_path = r'lib\features\profile\presentation\account_settings_screen.dart'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Add import
import_str = "import '../../auth/data/auth_repository.dart';\nimport '../../social/presentation/social_providers.dart';"
content = content.replace("import '../../social/presentation/social_providers.dart';", import_str)

build_method_pattern = re.compile(r'  @override\n  Widget build\(BuildContext context, WidgetRef ref\) \{.*?\n  Widget _buildSectionTitle', re.DOTALL)

new_build_method = '''  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayName = (profile?.data['displayName'] as String?)?.trim();
    final nameToDisplay = (displayName != null && displayName.isNotEmpty)
        ? displayName
        : 'AmoraLiv User';

    // username usually starts with @ or we add it
    final rawUsername =
        (profile?.data['username'] as String?)?.trim() ?? 'amoraliv_user';
    final handleToDisplay = rawUsername.startsWith('@')
        ? rawUsername
        : '@\';

    final email =
        (profile?.data['email'] as String?)?.trim() ?? 'No email provided';

    final social = ref.read(socialRepositoryProvider);
    final avatarUrl = profile == null
        ? ''
        : social.avatarUrl(profile!.data['avatarFileId'] as String?);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFFFC4B77),
        elevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'My Account',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Outfit',
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
            onPressed: () {
              final refCode = (profile?.data['amoraCode'] as String?)?.trim() ?? '';
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => QrCodeScreen(
                    profile: profile,
                    referralCode: refCode,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          // Top Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFFFFE6ED),
                  backgroundImage: avatarUrl.isNotEmpty ? CachedNetworkImageProvider(avatarUrl) : null,
                  child: avatarUrl.isEmpty
                      ? Text(
                          nameToDisplay.characters.first.toUpperCase(),
                          style: const TextStyle(
                            color: Color(0xFFFC4B77),
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Outfit',
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              nameToDisplay,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Outfit',
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.verified, color: Colors.blue, size: 18),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        handleToDisplay,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 14,
                          fontFamily: 'Outfit',
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt, color: Colors.black87, size: 18),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.arrow_forward_ios, color: Colors.black54, size: 16),
              ],
            ),
          ),
          const SizedBox(height: 24),
          
          // Special Program
          _buildSectionHeader('Special Program'),
          _buildNewItem(
            icon: Icons.group_outlined,
            title: 'Family',
            onTap: () {},
          ),
          _buildNewItem(
            icon: Icons.hexagon_outlined,
            title: 'Agency Program',
            onTap: () => _showJoinAgencySheet(context),
          ),
          _buildNewItem(
            icon: Icons.star_border,
            title: 'VIP Loyalty Rewards',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PartnerProgramsScreen()),
              );
            },
          ),
          const SizedBox(height: 16),

          // Settings
          _buildSectionHeader('Settings'),
          _buildNewItem(
            icon: Icons.account_circle_outlined,
            title: 'Accounts',
            onTap: () => _showAccountsSettingsSheet(context, email),
          ),
          _buildNewItem(
            icon: Icons.chat_bubble_outline,
            title: 'Chats',
            onTap: () {},
          ),
          _buildNewItem(
            icon: Icons.notifications_none,
            title: 'Notifications',
            onTap: () {},
          ),
          _buildNewItem(
            icon: Icons.lock_outline,
            title: 'Privacy',
            onTap: () {},
          ),
          _buildNewItem(
            icon: Icons.settings_outlined,
            title: 'General',
            onTap: () {},
          ),
          const SizedBox(height: 16),

          // Creator Tools
          _buildSectionHeader('Creator Tools'),
          _buildNewItem(
            icon: Icons.trending_up,
            title: 'Statistics',
            onTap: () {},
          ),
          _buildNewItem(
            icon: Icons.card_giftcard,
            title: 'Top Gifters',
            onTap: () {},
          ),
          _buildNewItem(
            icon: Icons.favorite_border,
            title: 'My Fans',
            onTap: () {},
          ),
          _buildNewItem(
            icon: Icons.people_outline,
            title: 'Manage Admins',
            onTap: () {},
          ),
          const SizedBox(height: 16),

          // Logins
          _buildSectionHeader('Logins'),
          _buildNewItem(
            icon: Icons.sync,
            title: 'Switch Account',
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: context.amoraliv.card,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (ctx) => _MyAccountsSheet(
                  name: nameToDisplay,
                  handle: handleToDisplay,
                  avatarUrl: avatarUrl,
                ),
              );
            },
          ),
          _buildNewItem(
            icon: Icons.logout,
            title: 'Log Out',
            onTap: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
          ),
        ],
      ),
    );
  }

  void _showAccountsSettingsSheet(BuildContext context, String email) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.amoraliv.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Account Settings',
                style: TextStyle(
                  color: context.amoraliv.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Outfit',
                ),
              ),
              const SizedBox(height: 24),
              _buildItem(
                context,
                title: 'Email',
                subtitle: email,
                onTap: () {
                  Navigator.pop(ctx);
                  _showEmailSheet(context, email);
                },
              ),
              _buildItem(
                context,
                title: 'Google',
                subtitle: email,
                onTap: () {
                  Navigator.pop(ctx);
                  _showGoogleAccountSheet(context, email);
                },
              ),
              _buildItem(
                context,
                title: 'Phone Number',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ConnectPhoneScreen()),
                  );
                },
              ),
              _buildItem(
                context,
                title: 'Linked Devices',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LinkedDevicesScreen()),
                  );
                },
              ),
              _buildItem(
                context,
                title: 'Delete Account',
                titleColor: const Color(0xFFFF3B30),
                showChevron: false,
                onTap: () {
                  Navigator.pop(ctx);
                  _showDeleteAccountStep1(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNewItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        child: Row(
          children: [
            Icon(icon, color: Colors.black87, size: 26),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Outfit',
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.grey.shade400,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFamily: 'Outfit',
        ),
      ),
    );
  }

  Widget _buildSectionTitle'''

new_content = build_method_pattern.sub(new_build_method, content)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(new_content)

print("Replacement successful")
