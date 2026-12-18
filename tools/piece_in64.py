#!/usr/bin/env python3
"""piece_in64.py: a piece's own instrument library (docs/MIDI.md: a
file's own instruments; MIDIPLAY 0.25 reads NAME.IN64 beside NAME.MID in
place of GM.IN64), made as variants of GM's sounds, as text for
tools/instruments.py.

    python3 tools/piece_in64.py acid data/instruments/gm.s build/acid.s

GM.IN64's text with the piece's instruments changed (their 16 bytes and
name, below); everything else (the program map, banks, drums, layers,
chains) as in GM, so the piece's programs choose the new sounds.
"""
import re
import sys

PIECES = {
    # ACID (tools/electro_midi.py): the 303 squelchier (the filter's
    # resonance at its top, the cutoff falling from higher, faster; a
    # shorter decay; a 2-frame glide between tied notes), the pad softer
    # (a slower attack, triangle, a little vibrato)
    'acid': {
        38: ('$02, $86, $20, $00, $00, $00, $00, $00, $00, $02, $00, $00,'
             ' $9F, $90, $FA, $C2', 'ACID 303'),
        95: ('$CB, $AC, $10, $00, $00, $00, $00, $2D, $1E, $00, $00, $00,'
             ' $00, $00, $00, $82', 'SOFT PAD'),
    },
    # AMBIENT: the pads slower and longer, the low one through a falling
    # low-pass, the high one a pulse slowly sweeping; the bells ringing on
    'ambient': {
        89: ('$DB, $CD, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00,'
             ' $93, $60, $FF, $82', 'DEEP PAD'),
        94: ('$DB, $BD, $40, $00, $00, $08, $02, $2D, $1E, $00, $00, $00,'
             ' $00, $00, $00, $82', 'GLASS PAD'),
        98: ('$09, $0B, $10, $00, $00, $00, $00, $1D, $10, $00, $0C, $03,'
             ' $00, $00, $00, $82', 'LONG BELL'),
    },
    # ELECTRO's found pieces whose files ask for a piano (no program
    # change: program 0), 2026-12-14: EMPACOTATRON's "bleep-bloopy" line
    # on a short pulse whose width moves; SPACETUNE's two parts on a saw
    # with a slow attack and vibrato, a space synth
    'empacotatron': {
        0: ('$04, $96, $40, $00, $00, $06, $10, $00, $00, $00, $00, $00,'
            ' $00, $00, $00, $82', 'BLEEP SYNTH'),
    },
    'spacetune': {
        0: ('$28, $A8, $20, $00, $00, $00, $00, $2D, $14, $00, $00, $00,'
            ' $00, $00, $00, $82', 'SPACE SYNTH'),
    },
}


def main():
    piece, src, out = sys.argv[1:4]
    change = dict(PIECES[piece])
    lines, sec = [], None
    for line in open(src):
        m = re.fullmatch(r'(\w+):\s*', line)
        if m:
            sec = m.group(1)
        m = re.match(r'\.byte .*;\s*(\d+)\s', line)
        if sec == 'instruments' and m and int(m.group(1)) in change:
            n = int(m.group(1))
            vals, name = change.pop(n)
            line = f'.byte {vals}   ; {n} {name}\n'
        lines.append(line)
    if change:
        sys.exit(f'{src}: no instruments {sorted(change)}')
    head = (f'; {piece.upper()}.IN64: GM.IN64 with its own sounds, made by '
            f'tools/piece_in64.py from {src}\n')
    open(out, 'w').write(head + ''.join(lines))


main()
