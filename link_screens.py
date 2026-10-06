import re

file_path = r'lib\features\profile\presentation\account_settings_screen.dart'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Add imports
imports_to_add = '''import 'my_fans_screen.dart';
import 'top_gifters_screen.dart';
import 'performance_stats_screen.dart';
import 'privacy_screen.dart';
import 'notifications_screen.dart';
import 'chats_settings_screen.dart';
import 'vip_rewards_screen.dart';
import 'settings_screen.dart';'''

if 'my_fans_screen.dart' not in content:
    content = content.replace("import 'manage_admins_screen.dart';", f"import 'manage_admins_screen.dart';\n{imports_to_add}")

# Agency Program
content = re.sub(
    r"title: 'Agency Program',\s*onTap: \(\) => _showJoinAgencySheet\(context\),",
    r"title: 'Agency Program',\n            onTap: () {\n              Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const PartnerProgramsScreen()),\n              );\n            },",
    content
)

# VIP Loyalty Rewards
content = re.sub(
    r"title: 'VIP Loyalty Rewards',\s*onTap: \(\) \{\s*Navigator.of\(context\)\.push\(\s*MaterialPageRoute\(builder: \(_\) => const PartnerProgramsScreen\(\)\),\s*\);\s*\},",
    r"title: 'VIP Loyalty Rewards',\n            onTap: () {\n              Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const VipRewardsScreen()),\n              );\n            },",
    content
)

# Chats
content = re.sub(
    r"title: 'Chats',\s*onTap: \(\) \{\},",
    r"title: 'Chats',\n            onTap: () {\n              Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const ChatsSettingsScreen()),\n              );\n            },",
    content
)

# Notifications
content = re.sub(
    r"title: 'Notifications',\s*onTap: \(\) \{\},",
    r"title: 'Notifications',\n            onTap: () {\n              Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const NotificationsScreen()),\n              );\n            },",
    content
)

# Privacy
content = re.sub(
    r"title: 'Privacy',\s*onTap: \(\) \{\},",
    r"title: 'Privacy',\n            onTap: () {\n              Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const PrivacyScreen()),\n              );\n            },",
    content
)

# General
content = re.sub(
    r"title: 'General',\s*onTap: \(\) \{\},",
    r"title: 'General',\n            onTap: () {\n              Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const SettingsScreen()),\n              );\n            },",
    content
)

# Statistics
content = re.sub(
    r"title: 'Statistics',\s*onTap: \(\) \{\},",
    r"title: 'Statistics',\n            onTap: () {\n              Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const PerformanceStatsScreen()),\n              );\n            },",
    content
)

# Top Gifters
content = re.sub(
    r"title: 'Top Gifters',\s*onTap: \(\) \{\},",
    r"title: 'Top Gifters',\n            onTap: () {\n              Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const TopGiftersScreen()),\n              );\n            },",
    content
)

# My Fans
content = re.sub(
    r"title: 'My Fans',\s*onTap: \(\) \{\},",
    r"title: 'My Fans',\n            onTap: () {\n              Navigator.of(context).push(\n                MaterialPageRoute(builder: (_) => const MyFansScreen()),\n              );\n            },",
    content
)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Linking complete.")
