import re

# Fix Logout Button Color
file_path_1 = r'lib\features\profile\presentation\account_settings_screen.dart'
with open(file_path_1, 'r', encoding='utf-8') as f:
    content1 = f.read()

content1 = content1.replace(
    'colors: [Color(0xFFFF4D67), Color(0xFFFC206C)]',
    'colors: [Color(0xFF4E457F), Color(0xFFFF3E6C)]'
)

with open(file_path_1, 'w', encoding='utf-8') as f:
    f.write(content1)

# Fix Appearance Header
file_path_2 = r'lib\features\profile\presentation\dark_mode_screen.dart'
with open(file_path_2, 'r', encoding='utf-8') as f:
    content2 = f.read()

header_old = '''      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Dark Mode',
          style: TextStyle(
            color: Colors.black,
            fontFamily: 'Outfit',
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        titleSpacing: 0,
      ),'''

header_new = '''      appBar: AppBar(
        backgroundColor: const Color(0xFFFC4B77),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Appearance',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Outfit',
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        titleSpacing: 0,
      ),'''

content2 = content2.replace(header_old, header_new)

with open(file_path_2, 'w', encoding='utf-8') as f:
    f.write(content2)

print("Fixed colors and headers.")
