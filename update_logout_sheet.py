import re

file_path = r'lib\features\profile\presentation\account_settings_screen.dart'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# The function to add at the end
logout_function = '''
void _showLogOutSheet(BuildContext context, WidgetRef ref, String? avatarUrl) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.grey.shade200,
                    backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                        ? CachedNetworkImageProvider(avatarUrl)
                        : null,
                    child: (avatarUrl == null || avatarUrl.isEmpty)
                        ? const Icon(Icons.person, color: Colors.grey)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Log Out',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Outfit',
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Subtitle
              const Text(
                'Are you sure you want to log out of\\nAmoraLiv?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontFamily: 'Outfit',
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 32),
              // Log Out Button
              GestureDetector(
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await ref.read(authRepositoryProvider).signOut();
                  if (context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF4D67), Color(0xFFFC206C)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(27),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Log Out',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Outfit',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Cancel Button
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: TextButton.styleFrom(
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(27),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Outfit',
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}
'''

# First replacement
old_dialog = '''              showDialog(
                context: context,
                builder: (BuildContext dialogContext) {
                  return AlertDialog(
                    title: const Text('Log Out', style: TextStyle(fontFamily: 'Outfit')),
                    content: const Text('Are you sure you want to log out?', style: TextStyle(fontFamily: 'Outfit')),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: const Text('Cancel', style: TextStyle(fontFamily: 'Outfit', color: Colors.black87)),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.of(dialogContext).pop(); // dismiss dialog
                          await ref.read(authRepositoryProvider).signOut();
                          if (context.mounted) {
                            Navigator.of(context).popUntil((route) => route.isFirst);
                          }
                        },
                        child: const Text('Log Out', style: TextStyle(fontFamily: 'Outfit', color: Colors.red, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  );
                },
              );'''

content = content.replace(old_dialog, "              _showLogOutSheet(context, ref, avatarUrl);")

# Second replacement
old_dialog_2 = '''                      showDialog(
                        context: context,
                        builder: (BuildContext dialogContext) {
                          return AlertDialog(
                            title: const Text('Log Out', style: TextStyle(fontFamily: 'Outfit')),
                            content: const Text('Are you sure you want to log out?', style: TextStyle(fontFamily: 'Outfit')),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(dialogContext).pop(),
                                child: const Text('Cancel', style: TextStyle(fontFamily: 'Outfit', color: Colors.black87)),
                              ),
                              TextButton(
                                onPressed: () async {
                                  Navigator.of(dialogContext).pop(); // dismiss dialog
                                  await ref.read(authRepositoryProvider).signOut();
                                  if (context.mounted) {
                                    Navigator.of(context).popUntil((route) => route.isFirst);
                                  }
                                },
                                child: const Text('Log Out', style: TextStyle(fontFamily: 'Outfit', color: Colors.red, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          );
                        },
                      );'''

content = content.replace(old_dialog_2, "                      _showLogOutSheet(context, ref, widget.avatarUrl);")

# Append function to end
content = content + "\n" + logout_function

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Logout sheet script executed.")
