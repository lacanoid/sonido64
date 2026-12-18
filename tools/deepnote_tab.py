#!/usr/bin/env python3
"""deepnote_tab.py: cmds/deepnote_tab.inc, DEEPNOTE's pitch tables.

    deepnote_tab.py [OUT]

The SID's frequency for the top octave DEEPNOTE plays, C6 to B6, in 64
steps a semitone (about 1.6 cents): 768 values, as two tables of 3 pages
each (low bytes, then high bytes), for a PAL machine (985248 Hz) and an
NTSC one (1022727 Hz). A lower octave is the same value shifted right.
A4 = 440 Hz. Pitches in DEEPNOTE are semitones from C1 (8.8 fixed point);
the top octave is semitones 60-71.
"""
import sys

out = sys.argv[1] if len(sys.argv) > 1 else 'cmds/deepnote_tab.inc'
STEPS = 64
CLOCKS = (('pal', 985248), ('ntsc', 1022727))

def hz(i):                   # i: 64ths of a semitone above C6
    midi = 84 + i / STEPS    # C6 = MIDI 84
    return 440.0 * 2 ** ((midi - 69) / 12)

lines = ['; deepnote_tab.inc - made by tools/deepnote_tab.py: do not edit',
         '; the SID frequency for C6..B6 in 1/64 semitones (lo 3 pages, hi 3 pages)']
for name, clk in CLOCKS:
    vals = [round(hz(i) * (1 << 24) / clk) for i in range(12 * STEPS)]
    assert max(vals) < 65536
    lines.append(f'ft_{name}:')
    for part, f in (('lo', lambda v: v & 255), ('hi', lambda v: v >> 8)):
        lines.append(f'; {part}')
        for k in range(0, len(vals), 16):
            lines.append('        .byte ' + ', '.join(f'${f(v):02X}' for v in vals[k:k + 16]))
open(out, 'w').write('\n'.join(lines) + '\n')
