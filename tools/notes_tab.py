#!/usr/bin/env python3
"""notes_tab.py: common/notes_tab.inc, the note table of the instrument
engine (common/instr.inc: MIDIPLAY, KLANG).

The SID's frequency values for the 128 MIDI notes (A4 = note 69 = 440 Hz,
equal temperament), for PAL (clock 985248 Hz) and NTSC (1022727 Hz):
value = f * 16777216 / clock, rounded, clamped to $FFFF (the top notes,
above about 3.9 kHz on PAL, all get $FFFF). The program chooses the table at
the start; with NT_PAL_ONLY defined only PAL's is assembled (MIDIPLAY 0.27
turns it into NTSC's at the start: within one step of it).

    python3 tools/notes_tab.py common/notes_tab.inc
"""
import sys

CLOCKS = (('pal', 985248), ('ntsc', 1022727))


def values(clock):
    out = []
    for n in range(128):
        f = 440.0 * 2 ** ((n - 69) / 12)
        out.append(min(0xFFFF, round(f * 16777216 / clock)))
    return out


def rows(label, data):
    lines = []
    for i in range(0, len(data), 16):
        head = f'{label}:' if i == 0 else ''
        lines.append(f'{head:<12}.byte ' + ', '.join(f'${b:02X}' for b in data[i:i + 16]))
    return lines


def main():
    out = ['; made by tools/notes_tab.py: do not edit',
           '; the SID frequency values of MIDI notes 0-127 (A4 = 69 = 440 Hz)']
    for name, clock in CLOCKS:
        v = values(clock)
        if name == 'ntsc':      # (NT_PAL_ONLY: MIDIPLAY makes it from PAL's)
            out.append('.ifndef NT_PAL_ONLY')
        out += rows(f'nt_{name}_lo', [x & 0xFF for x in v])
        out += rows(f'nt_{name}_hi', [x >> 8 for x in v])
    out.append('.endif')
    open(sys.argv[1] if len(sys.argv) > 1 else 'common/notes_tab.inc', 'w').write('\n'.join(out) + '\n')


main()
