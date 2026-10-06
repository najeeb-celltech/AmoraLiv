import json

def get_successful_edits(log_path):
    lines = open(log_path, 'r', encoding='utf-8', errors='ignore').readlines()
    edits = []
    for i in range(len(lines) - 1):
        try:
            d1 = json.loads(lines[i])
            d2 = json.loads(lines[i+1])
            calls = d1.get('tool_calls', [])
            content2 = d2.get('content', '')
            if calls and 'The following changes were made' in content2:
                for c in calls:
                    args = c.get('args', {})
                    if 'live_room_screen.dart' in str(args.get('TargetFile', '')):
                        edits.append((d1.get('step_index'), c.get('name'), args))
        except: pass
    return edits

edits_old = get_successful_edits(r'C:\Users\eduze\.gemini\antigravity-ide\brain\83254535-8c5b-4cda-aaa1-8ab23d518c56\.system_generated\logs\transcript_full.jsonl')
edits_new = get_successful_edits(r'C:\Users\eduze\.gemini\antigravity-ide\brain\141dae7d-a7bc-4238-882f-5e99a1541330\.system_generated\logs\transcript_full.jsonl')

print('Old edits:', len(edits_old), 'New edits:', len(edits_new))

p_base = r'C:\Users\eduze\Downloads\temp_extract\amoraliv_mobile_app\lib\features\live\presentation\live_room_screen.dart'
cur = open(p_base, 'r', encoding='utf-8').read().replace('\r\n', '\n')

all_edits = edits_old + edits_new
applied = 0
for idx, name, args in all_edits:
    if name == 'replace_file_content':
        tgt = args.get('TargetContent', '').replace('\r\n', '\n')
        rep = args.get('ReplacementContent', '').replace('\r\n', '\n')
        if tgt in cur:
            cur = cur.replace(tgt, rep, 1)
            applied += 1
        else:
            desc = args.get('Description', '')
            print('Failed', idx, desc[:40])
    elif name == 'multi_replace_file_content':
        chunks = args.get('ReplacementChunks', [])
        all_ok = True
        for ch in chunks:
            tgt = ch.get('TargetContent', '').replace('\r\n', '\n')
            rep = ch.get('ReplacementContent', '').replace('\r\n', '\n')
            if tgt in cur:
                cur = cur.replace(tgt, rep, 1)
            else:
                all_ok = False
                print('Failed chunk in', idx, tgt[:30].strip())
        if all_ok: applied += 1

print('Total applied:', applied, '/', len(all_edits))
print('Final lines count:', len(cur.splitlines()))
open('live_room_reconstructed.dart', 'w', encoding='utf-8').write(cur)
