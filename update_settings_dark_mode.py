import re

file_path = r'lib\features\profile\presentation\settings_screen.dart'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Add import
if 'dark_mode_screen.dart' not in content:
    content = content.replace("import 'package:flutter_riverpod/flutter_riverpod.dart';", "import 'package:flutter_riverpod/flutter_riverpod.dart';\nimport 'dark_mode_screen.dart';")

# Change the Appearance onTap behavior back to Navigator.push
appearance_pattern = re.compile(r"showModalBottomSheet\(.*?\}\s*,\s*\);", re.DOTALL)
content = appearance_pattern.sub(
    "Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const DarkModeScreen()),\n              );",
    content
)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Updated settings_screen.dart for DarkModeScreen")
