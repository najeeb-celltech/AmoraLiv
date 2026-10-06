import re

file_path = r'lib\features\profile\presentation\account_settings_screen.dart'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Add import
import_str = "import 'edit_profile_screen.dart';\nimport 'qr_code_screen.dart';"
content = content.replace("import 'qr_code_screen.dart';", import_str)

old_card = '''          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: ['''

new_card = '''          InkWell(
            onTap: () {
              if (profile != null) {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => EditProfileScreen(profile: profile!)),
                );
              }
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: ['''

content = content.replace(old_card, new_card)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Replacement successful")
