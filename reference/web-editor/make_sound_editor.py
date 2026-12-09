#!/usr/bin/env python3
"""tools/sound_editor.html + the fx_tab of src/sound.s -> a ready page.
usage: make_sound_editor.py sound.s sound_editor.html out.html"""
import json, re, sys
rows, names = [], []
on = False
for line in open(sys.argv[1]):
    if line.startswith('fx_tab:'):
        on = True
        continue
    if on:
        m = re.match(r'\s*\.byte\s+([^;]+);\s*(\d+)\s+(.*)', line)
        if not m:
            if rows:
                break
            continue
        b = [int(v.strip()[1:], 16) if v.strip().startswith('$') else int(v) for v in m.group(1).split(',')]
        assert len(b) == 12 and int(m.group(2)) == len(rows)
        rows.append(b)
        n = m.group(3).strip()
        n = re.sub(r'^\((.*?)\)$', r'\1', n)
        names.append(re.split(r'\s*\(', n)[0].strip() or 'FX%d' % len(rows))
page = open(sys.argv[2]).read()
page = page.replace('/*FX_TAB*/[]', json.dumps(rows)).replace('/*FX_NAMES*/[]', json.dumps(names))
open(sys.argv[3], 'w').write(page)
print('%d effects: %s' % (len(rows), ' '.join(names)))
