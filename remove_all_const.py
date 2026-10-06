import os
import re

directory = r'lib\features\profile\presentation'

for filename in os.listdir(directory):
    if not filename.endswith('.dart'): continue
    filepath = os.path.join(directory, filename)
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
        
    original = content
    
    # Remove const before Capitalized words (widgets, classes) or '[' (lists)
    # Match 'const ' followed by one or more spaces, then [A-Z] or [
    content = re.sub(r'\bconst\s+(?=[A-Z\[])', '', content)
    
    if content != original:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)

print("Removed consts.")
