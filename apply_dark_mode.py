import os
import re

directory = r'lib\features\profile\presentation'

def remove_const(text):
    text = re.sub(r'\bconst\s+(Text|Icon|TextStyle|BorderSide|BoxDecoration|CircleAvatar|Row|Column|Padding|SizedBox|Container|EdgeInsets|BorderRadius|RoundedRectangleBorder|LinearGradient|Color|SystemUiOverlayStyle|Radius)\b', r'\1', text)
    return text

for filename in os.listdir(directory):
    if not filename.endswith('.dart'): continue
    filepath = os.path.join(directory, filename)
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
        
    original = content
    
    if "import '../../../core/theme/app_theme.dart';" not in content:
        content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport '../../../core/theme/app_theme.dart';")
        
    content = remove_const(content)
    
    # Backgrounds
    content = re.sub(r'backgroundColor:\s*Colors\.white\b', 'backgroundColor: Theme.of(context).scaffoldBackgroundColor', content)
    content = re.sub(r'backgroundColor:\s*Color\(0xFFF9FAFB\)\b', 'backgroundColor: Theme.of(context).scaffoldBackgroundColor', content)
    
    # AppBars (Pink in light, scaffold in dark)
    content = re.sub(r'backgroundColor:\s*Color\(0xFFFC4B77\)\b', 'backgroundColor: context.isDark ? Theme.of(context).scaffoldBackgroundColor : Color(0xFFFC4B77)', content)
    
    # Text and Icons (primary)
    content = re.sub(r'color:\s*Colors\.black\b', 'color: context.amoraliv.ink', content)
    content = re.sub(r'color:\s*Colors\.black87\b', 'color: context.amoraliv.ink', content)
    content = re.sub(r'color:\s*Color\(0xFF1E1E1E\)\b', 'color: context.amoraliv.ink', content)
    
    # Muted text/icons
    content = re.sub(r'color:\s*Colors\.grey\.shade500\b', 'color: context.amoraliv.muted', content)
    content = re.sub(r'color:\s*Colors\.grey\.shade400\b', 'color: context.amoraliv.muted', content)
    content = re.sub(r'color:\s*Colors\.black54\b', 'color: context.amoraliv.muted', content)
    content = re.sub(r'color:\s*Color\(0xFF9CA3AF\)\b', 'color: context.amoraliv.muted', content)
    
    # Borders
    content = re.sub(r'color:\s*Colors\.grey\.shade200\b', 'color: context.amoraliv.border', content)
    content = re.sub(r'color:\s*Colors\.grey\.shade300\b', 'color: context.amoraliv.border', content)
    content = re.sub(r'color:\s*Color\(0xFFE5E5E5\)\b', 'color: context.amoraliv.border', content)
    content = re.sub(r'color:\s*Color\(0xFFD1D5DB\)\b', 'color: context.amoraliv.border', content)
    
    # Special fix for the app bar text to remain white in light mode, but context.amoraliv.ink in dark mode
    # Wait, in the pink appbar, the text is white. In dark mode (scaffold background), the text should be white too! 
    # Because scaffoldBackgroundColor in dark mode is dark, so text must be white. 
    # Actually, ink in dark mode IS white! And in light mode it is black.
    # So if we want white in light mode AND white in dark mode, we just leave it as Colors.white.
    # Let's check color: Colors.white - the script doesn't touch it. So it remains white. Excellent!

    if content != original:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)

print("Applied dark mode dynamic colors.")
