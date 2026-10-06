import re

file_path = r'lib\features\profile\presentation\account_settings_screen.dart'
with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Fix signatures
content = content.replace("Widget _buildNewItem({", "Widget _buildNewItem({\n    required BuildContext context,")
content = content.replace("Widget _buildSectionHeader(String title)", "Widget _buildSectionHeader(BuildContext context, String title)")

# Fix calls
content = content.replace("_buildNewItem(", "_buildNewItem(\n            context: context,")
content = content.replace("_buildSectionHeader('", "_buildSectionHeader(context, '")

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Fixed _buildNewItem and _buildSectionHeader in account_settings_screen.dart")
