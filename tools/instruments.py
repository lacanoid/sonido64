#!/usr/bin/env python3
"""instruments.py: an instrument library (docs/SOUND.md, Instrument
libraries) from its text form to a .IN64 file.

    python3 tools/instruments.py data/instruments/gm.s build/gm.in64

The text (data/instruments/NAME.s) is assembler-like, in sections, each
opened by a label on a line of its own:

    instruments:   one instrument a line: .byte and its 16 values, then
                   "; N NAME" (N its number, counted from 0: checked)
    waves:         the wave table: .byte and 2 values a line
    programs:      bank 0 (MSB 0, LSB 0), the program map: .byte lines,
                   128 values in all
    bank_M_L:      another bank, MSB M and LSB L (bank select, CC 0 and
                   32): .byte PROGRAM, INSTRUMENT a line; programs not
                   given: as in bank 0
    drums:         kit 0 (channel 10, program 0), the drum map: .byte KEY,
                   INSTRUMENT, NOTE a line (keys not given: silent)
    kit_P:         another kit, chosen by program P on channel 10: .byte
                   KEY, INSTRUMENT, NOTE; keys not given: as in kit 0
                   (INSTRUMENT $FF: silent)
    layers:        instruments played with others, each on a voice of its
                   own (docs/SOUND.md, Layers): .byte INSTRUMENT, then one
                   or two layers of 4 values each: the layer's instrument,
                   its detune (signed frequency steps), transpose (signed
                   semitones) and delay (frames before it starts); a line
                   an instrument, once each
    chains:        instruments that go on as others on the same voice
                   (docs/SOUND.md, Chains): .byte INSTRUMENT, then one or
                   two steps of 3 values each: the next instrument, after
                   how many frames (1-255 from the gate, or from the step
                   before; 0: when the wave table stops) and how (bit 7: a
                   new attack, else the envelope goes on; bit 6: the pitch
                   kept, else the next one's note; bits 0-3: frames to
                   glide to it); a line an instrument, once each

Numbers: decimal, $hex, or negative decimal (a byte, two's complement).
The names: 16 letters at most (longer: an error), upper case.
The file, version 5: "IN64", 5, n (1-255 instruments), b (banks, 1 and
more), k (kits, 1 and more); the instruments; w and the wave table's rows;
the banks, each MSB, LSB and 128 instruments ($FF: none); the kits, each
its program, 128 instruments ($FF: silent) and 128 notes; the names,
each as long as it is, bit 7 set on its last letter; the
layers: m (0-255), then m entries of 9 bytes: the instrument, then two
layers, each its instrument ($FF: none), detune, transpose, delay; the
chains: c (0-255), then c entries of 7 bytes: the instrument, then two
steps, each its instrument ($FF: none), frames, how. Version 4 is the
same with names of 12 letters, padded with spaces; 3 without the chains,
2 without the layers too. Bank 0 and kit 0 come first. On
the disk as a USR file (GM.IN64).
"""
import re
import sys


def num(t):
    t = t.strip()
    v = int(t[1:], 16) if t.startswith('$') else int(t, 0)
    if not -128 <= v <= 255:
        raise ValueError(f'not a byte: {t}')
    return v & 0xFF


def parse(path):
    sec = None
    ins, names, waves, progs, layers, chains = [], [], [], [], [], []
    banks, kits = {}, {0: []}      # (msb, lsb) -> [(prog, ins)]; prog -> [(key, ins, note)]
    for ln, line in enumerate(open(path), 1):
        code, _, comment = line.partition(';')
        code = code.strip()
        if not code:
            continue
        m = re.fullmatch(r'(\w+):', code)
        if m:
            sec = m.group(1)
            mb = re.fullmatch(r'bank_(\d+)_(\d+)', sec)
            mk = re.fullmatch(r'kit_(\d+)', sec)
            if mb:
                sec = ('bank', int(mb.group(1)), int(mb.group(2)))
                if sec[1] > 127 or sec[2] > 127 or sec[1:] == (0, 0) or sec[1:] in banks:
                    sys.exit(f'{path}:{ln}: bank {sec[1]} {sec[2]}: 0-127, not 0 0, once')
                banks[sec[1:]] = []
            elif mk:
                sec = ('kit', int(mk.group(1)))
                if sec[1] > 127 or sec[1] in kits:
                    sys.exit(f'{path}:{ln}: kit {sec[1]}: 0-127, once')
                kits[sec[1]] = []
            elif sec == 'drums':
                sec = ('kit', 0)
            continue
        if not code.startswith('.byte'):
            sys.exit(f'{path}:{ln}: what is this? {code}')
        vals = [num(x) for x in code[5:].split(',')]
        where = f'{path}:{ln}'
        if sec == 'instruments':
            if len(vals) != 16:
                sys.exit(f'{where}: an instrument has 16 bytes, not {len(vals)}')
            m = re.match(r'\s*(\d+)\s+(.*)', comment)
            if not m or int(m.group(1)) != len(ins):
                sys.exit(f'{where}: "; {len(ins)} NAME" expected')
            ins.append(vals)
            name = m.group(2).strip().upper()
            if not 1 <= len(name) <= 16:
                sys.exit(f'{where}: a name has 1-16 letters: {name}')
            names.append(name)
        elif sec == 'waves':
            if len(vals) != 2:
                sys.exit(f'{where}: a wave table row has 2 bytes')
            waves.append(vals)
        elif sec == 'programs':
            progs += vals
        elif isinstance(sec, tuple) and sec[0] == 'bank':
            if len(vals) != 2 or vals[0] > 127:
                sys.exit(f'{where}: PROGRAM, INSTRUMENT expected')
            banks[sec[1:]].append(vals)
        elif sec == 'layers':
            if len(vals) not in (5, 9):
                sys.exit(f'{where}: INSTRUMENT and one or two layers of 4 values expected')
            layers.append((vals + [0xFF, 0, 0, 0])[:9])
        elif sec == 'chains':
            if len(vals) not in (4, 7):
                sys.exit(f'{where}: INSTRUMENT and one or two steps of 3 values expected')
            if vals[3] & 0x30 or (len(vals) == 7 and vals[6] & 0x30):
                sys.exit(f'{where}: how: bits 4 and 5 are not used (0)')
            chains.append((vals + [0xFF, 0, 0])[:7])
        elif isinstance(sec, tuple) and sec[0] == 'kit':
            if len(vals) != 3 or vals[0] > 127:
                sys.exit(f'{where}: KEY, INSTRUMENT, NOTE expected')
            kits[sec[1]].append(vals)
        else:
            sys.exit(f'{where}: not in a section')
    n = len(ins)
    if not 1 <= n <= 255:
        sys.exit(f'{path}: {n} instruments (1-255)')
    if len(waves) > 255:
        sys.exit(f'{path}: the wave table: 255 rows at most')
    if len(progs) != 128:
        sys.exit(f'{path}: the program map has {len(progs)} values, not 128')

    def check(i, what):
        if i != 0xFF and i >= n:
            sys.exit(f'{path}: {what} names instrument {i} (there are {n})')
    for p in progs:
        check(p, 'the program map')
    bank_maps = [((0, 0), progs)]
    for key, pairs in banks.items():
        mp = list(progs)
        for pr, i in pairs:
            check(i, f'bank {key}')
            mp[pr] = i
        bank_maps.append((key, mp))
    kit_maps = []
    base = None
    for prog in [0] + [k for k in kits if k != 0]:
        dins, dnote = ([0xFF] * 128, [0] * 128) if base is None else (list(base[0]), list(base[1]))
        for k, i, nt in kits[prog]:
            check(i, f'kit {prog}')
            if nt > 127:
                sys.exit(f'{path}: kit {prog} key {k}: note {nt}')
            dins[k], dnote[k] = i, nt
        if base is None:
            base = (dins, dnote)
        kit_maps.append((prog, dins, dnote))
    if len(layers) > 255:
        sys.exit(f'{path}: 255 layer entries at most')
    seen = set()
    for e in layers:
        if e[0] in seen:
            sys.exit(f'{path}: instrument {e[0]} has layers twice')
        seen.add(e[0])
        if e[0] == 0xFF:
            sys.exit(f'{path}: the layers: an instrument, not $FF')
        check(e[0], 'the layers')
        for i in (1, 5):
            if e[i] != 0xFF:
                check(e[i], f'the layers of {e[0]}')
    if len(chains) > 255:
        sys.exit(f'{path}: 255 chain entries at most')
    seen = set()
    for e in chains:
        if e[0] in seen:
            sys.exit(f'{path}: instrument {e[0]} has a chain twice')
        seen.add(e[0])
        if e[0] == 0xFF:
            sys.exit(f'{path}: the chains: an instrument, not $FF')
        check(e[0], 'the chains')
        for i in (1, 4):
            if e[i] != 0xFF:
                check(e[i], f'the chain of {e[0]}')
    out = bytearray(b'IN64') + bytes([5, n, len(bank_maps), len(kit_maps)])
    for v in ins:
        out += bytes(v)
    out += bytes([len(waves)])
    for v in waves:
        out += bytes(v)
    for (msb, lsb), mp in bank_maps:
        out += bytes([msb, lsb]) + bytes(mp)
    for prog, dins, dnote in kit_maps:
        out += bytes([prog]) + bytes(dins) + bytes(dnote)
    for s in names:
        out += s[:-1].encode('ascii') + bytes([ord(s[-1]) | 0x80])
    out += bytes([len(layers)])
    for e in layers:
        out += bytes(e)
    out += bytes([len(chains)])
    for e in chains:
        out += bytes(e)
    return out


def main():
    open(sys.argv[2], 'wb').write(parse(sys.argv[1]))


main()
