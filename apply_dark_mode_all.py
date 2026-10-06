import os
import re

directories = [r'lib\features', r'lib\core\widgets']

def remove_const(text):
    text = re.sub(r'\bconst\s+(?=[A-Z<\[])', '', text)
    return text

for d in directories:
    for root, dirs, files in os.walk(d):
        for filename in files:
            if not filename.endswith('.dart'): continue
            filepath = os.path.join(root, filename)
            with open(filepath, 'r', encoding='utf-8') as f:
                content = f.read()
                
            original = content
            
            # 1. Import app_theme if we inject context.amoraliv
            # We inject context.amoraliv if we replace colors, but let's just add it if we do a replacement.
            needs_import = False
            
            # Apply replacements
            # First, check if there are colors to replace
            if re.search(r'Colors\.(black|grey|white)|Color\(0xFF(F9FAFB|FC4B77|1E1E1E|9CA3AF|E5E5E5|D1D5DB)\)', content):
                needs_import = True

            if needs_import:
                # Add import if missing
                if "import 'package:flutter/material.dart';" in content and "import 'package:amoraliv/core/theme/app_theme.dart';" not in content and "import '../../../core/theme/app_theme.dart';" not in content:
                    # use package import for absolute path
                    content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport 'package:amoraliv/core/theme/app_theme.dart';")
                    
                content = remove_const(content)
                
                # Backgrounds
                content = re.sub(r'backgroundColor:\s*Colors\.white\b', 'backgroundColor: Theme.of(context).scaffoldBackgroundColor', content)
                content = re.sub(r'backgroundColor:\s*const\s+Color\(0xFFF9FAFB\)\b', 'backgroundColor: Theme.of(context).scaffoldBackgroundColor', content)
                content = re.sub(r'backgroundColor:\s*Color\(0xFFF9FAFB\)\b', 'backgroundColor: Theme.of(context).scaffoldBackgroundColor', content)
                
                # AppBars (Pink in light, scaffold in dark)
                content = re.sub(r'backgroundColor:\s*const\s+Color\(0xFFFC4B77\)\b', 'backgroundColor: context.isDark ? Theme.of(context).scaffoldBackgroundColor : const Color(0xFFFC4B77)', content)
                content = re.sub(r'backgroundColor:\s*Color\(0xFFFC4B77\)\b', 'backgroundColor: context.isDark ? Theme.of(context).scaffoldBackgroundColor : const Color(0xFFFC4B77)', content)
                
                # Text and Icons (primary)
                content = re.sub(r'color:\s*Colors\.black\b', 'color: context.amoraliv.ink', content)
                content = re.sub(r'color:\s*Colors\.black87\b', 'color: context.amoraliv.ink', content)
                content = re.sub(r'color:\s*const\s+Color\(0xFF1E1E1E\)\b', 'color: context.amoraliv.ink', content)
                content = re.sub(r'color:\s*Color\(0xFF1E1E1E\)\b', 'color: context.amoraliv.ink', content)
                
                # Muted text/icons
                content = re.sub(r'color:\s*Colors\.grey\.shade500\b', 'color: context.amoraliv.muted', content)
                content = re.sub(r'color:\s*Colors\.grey\.shade400\b', 'color: context.amoraliv.muted', content)
                content = re.sub(r'color:\s*Colors\.black54\b', 'color: context.amoraliv.muted', content)
                content = re.sub(r'color:\s*const\s+Color\(0xFF9CA3AF\)\b', 'color: context.amoraliv.muted', content)
                content = re.sub(r'color:\s*Color\(0xFF9CA3AF\)\b', 'color: context.amoraliv.muted', content)
                
                # Borders
                content = re.sub(r'color:\s*Colors\.grey\.shade200\b', 'color: context.amoraliv.border', content)
                content = re.sub(r'color:\s*Colors\.grey\.shade300\b', 'color: context.amoraliv.border', content)
                content = re.sub(r'color:\s*const\s+Color\(0xFFE5E5E5\)\b', 'color: context.amoraliv.border', content)
                content = re.sub(r'color:\s*Color\(0xFFE5E5E5\)\b', 'color: context.amoraliv.border', content)
                content = re.sub(r'color:\s*const\s+Color\(0xFFD1D5DB\)\b', 'color: context.amoraliv.border', content)
                content = re.sub(r'color:\s*Color\(0xFFD1D5DB\)\b', 'color: context.amoraliv.border', content)
            
            # Write back if changed
            if content != original:
                with open(filepath, 'w', encoding='utf-8') as f:
                    f.write(content)

print("Applied dark mode dynamic colors recursively across all features and widgets.")
