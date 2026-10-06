import re

file_path = r'lib\features\profile\presentation\settings_screen.dart'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Add imports
content = content.replace("import 'package:flutter/services.dart';", "import 'package:flutter/services.dart';\nimport 'package:flutter_riverpod/flutter_riverpod.dart';\nimport '../../../core/theme/theme_mode_provider.dart';")

# Change StatefulWidget to ConsumerStatefulWidget
content = content.replace('class SettingsScreen extends StatefulWidget {', 'class SettingsScreen extends ConsumerStatefulWidget {')
content = content.replace('State<SettingsScreen> createState() => _SettingsScreenState();', 'ConsumerState<SettingsScreen> createState() => _SettingsScreenState();')
content = content.replace('class _SettingsScreenState extends State<SettingsScreen> {', 'class _SettingsScreenState extends ConsumerState<SettingsScreen> {')

# Find the build method to watch the themeMode
build_start = content.find('Widget build(BuildContext context) {')
if build_start != -1:
    content = content[:build_start+36] + '\n    final themeMode = ref.watch(themeModeProvider);\n' + content[build_start+36:]

# Change the Appearance item
appearance_old = "          _buildNavigatableItem(\n            title: 'Appearance',\n            trailingText: 'Light',\n            onTap: () {},\n          ),"
appearance_new = """          _buildNavigatableItem(
            title: 'Appearance',
            trailingText: themeMode == ThemeMode.light ? 'Light' : themeMode == ThemeMode.dark ? 'Dark' : 'System',
            onTap: () {
              showModalBottomSheet(
                context: context,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (context) {
                  return SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text(
                            'Appearance',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Outfit',
                            ),
                          ),
                        ),
                        ListTile(
                          title: const Text('System Default', style: TextStyle(fontFamily: 'Outfit')),
                          trailing: themeMode == ThemeMode.system ? const Icon(Icons.check, color: Color(0xFFFC4B77)) : null,
                          onTap: () {
                            ref.read(themeModeProvider.notifier).setMode(ThemeMode.system);
                            Navigator.pop(context);
                          },
                        ),
                        ListTile(
                          title: const Text('Light', style: TextStyle(fontFamily: 'Outfit')),
                          trailing: themeMode == ThemeMode.light ? const Icon(Icons.check, color: Color(0xFFFC4B77)) : null,
                          onTap: () {
                            ref.read(themeModeProvider.notifier).setMode(ThemeMode.light);
                            Navigator.pop(context);
                          },
                        ),
                        ListTile(
                          title: const Text('Dark', style: TextStyle(fontFamily: 'Outfit')),
                          trailing: themeMode == ThemeMode.dark ? const Icon(Icons.check, color: Color(0xFFFC4B77)) : null,
                          onTap: () {
                            ref.read(themeModeProvider.notifier).setMode(ThemeMode.dark);
                            Navigator.pop(context);
                          },
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),"""

content = content.replace(appearance_old, appearance_new)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Updated settings_screen.dart")
