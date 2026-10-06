#!/usr/bin/env python3
import os
import struct
import glob
import re

TARGETS = [
    'Pods/MLImage/Frameworks/MLImage.framework/MLImage',
    'Pods/MLKitVision/Frameworks/MLKitVision.framework/MLKitVision',
    'Pods/MLKitCommon/Frameworks/MLKitCommon.framework/MLKitCommon',
    'Pods/MLKitTextRecognition/Frameworks/MLKitTextRecognition.framework/MLKitTextRecognition',
]

def patch_file(filepath):
    if not os.path.exists(filepath):
        return
    with open(filepath, 'rb') as f:
        data = bytearray(f.read())
    
    modified = 0
    if data[:4] == b'\xca\xfe\xba\xbe':
        nfat = struct.unpack('>I', data[4:8])[0]
        for i in range(nfat):
            cputype, cpusub, offset, size, align = struct.unpack('>IIIII', data[8+i*20 : 8+(i+1)*20])
            if cputype == 0x0100000c: # arm64
                modified += scan_and_patch(data, offset, size)
                
    if modified > 0:
        with open(filepath, 'wb') as f:
            f.write(data)
        print(f'[patch_mlkit] Patched {modified} object headers in {filepath}')

def scan_and_patch(data, slice_offset, slice_size):
    ar_data = data[slice_offset : slice_offset + slice_size]
    pos = 8
    mod_count = 0
    while pos < len(ar_data):
        if pos + 60 > len(ar_data): break
        hdr = ar_data[pos:pos+60]
        size_str = hdr[48:58].strip()
        if not size_str: break
        size = int(size_str)
        
        name = hdr[:16].decode('latin1').strip()
        name_len = 0
        if name.startswith('#1/'):
            name_len = int(name[3:])
            
        macho_start = slice_offset + pos + 60 + name_len
        macho_size = size - name_len
        
        if macho_start + 32 <= len(data) and data[macho_start:macho_start+4] == b'\xcf\xfa\xed\xfe':
            mod_count += patch_macho(data, macho_start, macho_size)
            
        pos += 60 + size + (size % 2)
    return mod_count

def patch_macho(data, start, size):
    count = 0
    ncmds = struct.unpack('<I', data[start+16 : start+20])[0]
    cmd_offset = start + 32
    for _ in range(ncmds):
        if cmd_offset + 8 > start + size: break
        cmd, cmdsize = struct.unpack('<II', data[cmd_offset : cmd_offset+8])
        if cmd == 0x32: # LC_BUILD_VERSION
            platform = struct.unpack('<I', data[cmd_offset+8 : cmd_offset+12])[0]
            if platform == 2: # iOS -> change to 7 (iOS Simulator)
                data[cmd_offset+8 : cmd_offset+12] = struct.pack('<I', 7)
                count += 1
        cmd_offset += cmdsize
    return count

def clean_xcconfigs(base_dir):
    pattern = os.path.join(base_dir, 'Pods/Target Support Files/Pods-Runner/Pods-Runner*.xcconfig')
    for f in glob.glob(pattern):
        with open(f, 'r') as fp:
            c = fp.read()
        c = re.sub(r'EXCLUDED_ARCHS\[sdk=iphonesimulator\*\]\s*=\s*arm64\n?', '', c)
        with open(f, 'w') as fp:
            fp.write(c)

if __name__ == '__main__':
    base_dir = os.path.dirname(os.path.abspath(__file__))
    for rel_path in TARGETS:
        patch_file(os.path.join(base_dir, rel_path))
    clean_xcconfigs(base_dir)
