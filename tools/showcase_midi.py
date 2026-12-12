#!/usr/bin/env python3
"""Write short pieces that show GM.IN64's instruments (docs/MIDI.md),
composed for run64 (not from other files):

    showcase_midi.py tour OUT.mid      one theme played by ten instruments
    showcase_midi.py groove OUT.mid    synth bass, drums, leads; bank 8 and
                                       the TR-808 kit (program 25, channel 10)
    showcase_midi.py nocturne OUT.mid  flute, harp and bass, then the slow
                                       strings of bank 8, celesta and cello
    showcase_midi.py fat OUT.mid       bank 8's layered "fat" sounds (piano,
                                       EP, sub bass, leads, pads, strings,
                                       organ, brass, choir) for two SIDs
    showcase_midi.py chain OUT.mid     bank 8's chained sounds (piano,
                                       new age pad, flute, brass, bells)
                                       on one SID

Type 1, 96 ticks a quarter note, one track per channel. TOUR, GROOVE and
NOCTURNE never have more than three notes at once (drums one at a time),
so one SID plays them whole. FAT has three parts at once, each note of a
fat sound taking 2 or 3 voices: never more than 6, so it needs two SIDs (on one,
MIDIPLAY drops the layers it has no voice for). CHAIN plays on one SID:
three parts, the bells' notes two voices each (a layer) over the bass.
"""
import struct, sys

TPQ = 96
NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
DRUM = 9                                    # channel 10


def key(name):
    """'C4' = 60, 'F#3', 'Bb2'."""
    n = NOTE[name[0]]
    i = 1
    while name[i] in '#b':
        n += 1 if name[i] == '#' else -1
        i += 1
    return 12 * (int(name[i:]) + 1) + n


def vlq(n):
    out = [n & 0x7F]
    n >>= 7
    while n:
        out.append(0x80 | (n & 0x7F))
        n >>= 7
    return bytes(reversed(out))


class Song:
    def __init__(self, title, bpm, timesig=(4, 4)):
        self.title, self.bpm, self.timesig = title, bpm, timesig
        self.ev = {}                        # channel -> [(tick, order, bytes)]

    def _add(self, ch, t, order, data):
        self.ev.setdefault(ch, []).append((t, order, bytes(data)))

    def program(self, ch, t, prog, bank=0):
        self._add(ch, t, 0, [0xB0 | ch, 0, bank])       # bank select MSB
        self._add(ch, t, 0, [0xB0 | ch, 32, 0])         #  and LSB
        self._add(ch, t, 1, [0xC0 | ch, prog])

    def note(self, ch, t, d, k, v=100):
        self._add(ch, t, 2, [0x90 | ch, k, v])
        self._add(ch, t + d, -1, [0x80 | ch, k, 0])     # offs first

    def steps(self, ch, t, pattern, step, transpose=0, gap=0, v=100):
        """pattern: tokens a step each: a note, '-' held on, '.' rest."""
        toks = pattern.split()
        i = 0
        while i < len(toks):
            if toks[i] in '.-':
                i += 1
                continue
            n = 1
            while i + n < len(toks) and toks[i + n] == '-':
                n += 1
            k = toks[i]
            k = key(k) if not k.isdigit() else int(k)
            self.note(ch, t + i * step, n * step - gap, k + transpose, v)
            i += n
        return t + len(toks) * step

    def write(self, path):
        def track(events, head=b''):
            events.sort(key=lambda e: (e[0], e[1]))
            trk = bytearray(head)
            now, run = 0, None
            for t, _, data in events:
                trk += vlq(t - now)
                now = t
                if data[0] == run:
                    trk += data[1:]
                else:
                    trk += data
                    run = data[0]
            trk += b'\x00\xff\x2f\x00'
            return b'MTrk' + struct.pack('>I', len(trk)) + bytes(trk)

        name = self.title.encode('ascii')
        num, den = self.timesig
        us = round(60_000_000 / self.bpm)
        head = (b'\x00\xff\x03' + vlq(len(name)) + name +
                b'\x00\xff\x58\x04' + bytes([num, {2: 1, 4: 2, 8: 3}[den], 24, 8]) +
                b'\x00\xff\x51\x03' + us.to_bytes(3, 'big'))
        chunks = [track([], head)]
        for ch in sorted(self.ev):
            chunks.append(track(self.ev[ch]))
        data = (b'MThd' + struct.pack('>IHHH', 6, 1, len(chunks), TPQ) +
                b''.join(chunks))
        open(path, 'wb').write(data)


# --- TOUR: a four-bar theme, played in turn by ten instruments -------------
# C, A minor, F, G; the melody in eighths (48 ticks), the bass under it,
# the drums from the third turn on.
E8 = 48
TOUR_THEME = [
    'E4 - G4 C5 B4 - G4 -',
    'A4 - C5 B4 A4 - E4 -',
    'F4 A4 C5 F5 E5 - C5 -',
    'D5 - - C5 B4 - G4 -',
]
TOUR_BASS = ['C2 - C3 G2 C2 - G2 -', 'A1 - A2 E2 A1 - E2 -',
             'F1 - F2 C2 F1 - C2 -', 'G1 - G2 D2 G1 - D2 -']
TOUR_LEADS = [                              # program, octave, name
    (0, 0), (11, 0), (16, 0), (24, 0), (48, 0),
    (56, 0), (65, -12), (73, 12), (80, 0), (81, 0),
]


def tour():
    s = Song('INSTRUMENT TOUR', 112)
    s.program(1, 0, 33)                     # fingered bass
    t = 0
    for turn, (prog, octv) in enumerate(TOUR_LEADS):
        s.program(0, t, prog)
        for bar in range(4):
            b = t + bar * 8 * E8
            s.steps(0, b, TOUR_THEME[bar], E8, octv, gap=4)
            s.steps(1, b, TOUR_BASS[bar], E8, gap=6, v=90)
            if turn >= 2:                   # kick, hat, snare, hat ...
                s.steps(DRUM, b, '36 42 38 42 36 42 38 46', E8, gap=24, v=90)
        t += 4 * 8 * E8
    s.program(0, t, 0)                      # the end: piano, a long C
    s.note(0, t, 4 * TPQ, key('C5'))
    s.note(1, t, 4 * TPQ, key('C2'))
    s.note(DRUM, t, TPQ, 49)                # crash
    return s


# --- GROOVE: A minor, sixteenths (24 ticks) --------------------------------
S16 = 24
GROOVE_BASS = '0 . 12 . 0 0 . 10 . 0 . 3 . 5 7 .'     # from the root
GROOVE_ROOTS = [33, 33, 29, 31]             # A1 A1 F1 G1
GROOVE_BEAT = '36 . 42 . 38 . 36 . 42 . 36 . 38 . 42 46'
GROOVE_FILL = '36 . 42 . 38 . 36 . 50 48 47 45 43 41 . .'
GROOVE_LEAD = [
    'A4 - - - C5 - D5 - E5 - - - D5 - C5 -',
    'D5 - - - - - - - C5 - A4 - G4 - A4 -',
    'C5 - - - A4 - C5 - D5 - - - C5 - A4 -',
    'G4 - - - - - - - D5 - - - - - . .',
    'E5 - - - G5 - E5 - D5 - C5 - D5 - - -',
    'E5 - D5 - C5 - A4 - - - - - G4 - A4 -',
    'C5 - - - - - D5 - C5 - A4 - F4 - G4 -',
    'A4 - - - - - - - - - - - . . . .',
]


def groove():
    s = Song('SID GROOVE', 104)
    bar = 16 * S16
    t = 0

    def bars(n, lead=None, lead_from=0):
        nonlocal t
        for i in range(n):
            root = GROOVE_ROOTS[i % 4]
            pat = ' '.join(x if x == '.' else str(int(x) + root)
                           for x in GROOVE_BASS.split())
            s.steps(1, t, pat, S16, gap=4, v=100)
            s.steps(DRUM, t, GROOVE_FILL if i % 4 == 3 else GROOVE_BEAT,
                    S16, gap=12, v=90)
            if lead is not None:
                s.steps(0, t, GROOVE_LEAD[(lead_from + i) % 8], S16, lead, gap=2)
            t += bar

    s.program(1, 0, 38)                     # synth bass 1 (its filter sweeps)
    s.program(DRUM, 0, 0)                   # the standard kit
    bars(4)                                 # bass and drums
    s.program(0, t, 81)                     # sawtooth lead
    bars(8, 0)
    s.program(1, t, 38, bank=8)             # bank 8: synth bass 3
    s.program(DRUM, t, 25)                  # the TR-808 kit
    s.program(0, t, 80)                     # square lead, its pulse sweeping
    bars(4, 12, 4)
    s.program(1, t, 38)
    s.program(DRUM, t, 0)
    s.program(0, t, 81)
    bars(8, 0)
    s.note(1, t, 2 * TPQ, 33)               # the end
    s.note(DRUM, t, 2 * TPQ, 49)
    return s


# --- NOCTURNE: E minor, 3/4, slow; the melody in eighths --------------------
NOC_CHORDS = [                              # bass, arpeggio (6 eighths)
    ('E2', 'E3 B3 E4 G4 E4 B3'), ('C2', 'C3 G3 C4 E4 C4 G3'),
    ('G2', 'G3 D4 G4 B4 G4 D4'), ('D2', 'D3 A3 D4 F#4 D4 A3'),
    ('E2', 'E3 B3 E4 G4 E4 B3'), ('C2', 'C3 G3 C4 E4 C4 G3'),
    ('G2', 'G3 D4 G4 B4 G4 D4'), ('D2', 'D3 A3 D4 F#4 D4 A3'),
    ('A1', 'A2 E3 A3 C4 A3 E3'), ('E2', 'E3 B3 E4 G4 E4 B3'),
    ('B1', 'B2 F#3 A3 D#4 A3 F#3'), ('E2', 'E3 B3 E4 G4 E4 B3'),
]
NOC_MELODY = [
    'B4 - - - A4 G4', 'E5 - - - D5 -', 'D5 - - B4 G4 -', 'A4 - - - - -',
    'B4 - E5 - F#5 -', 'G5 - - - E5 -', 'D5 - B4 - G4 -', 'F#4 - - - - -',
    'E5 - - D5 C5 -', 'B4 - - - G4 -', 'A4 - B4 - D#5 -', 'E5 - - - - -',
]


def nocturne():
    s = Song('NOCTURNE', 72, (3, 4))
    bar = 6 * E8
    t = 0
    for turn, (mel, arp, bass, mel_bank) in enumerate(
            [(73, 46, 43, 0), (48, 8, 42, 8)]):
        s.program(0, t, mel, bank=mel_bank)     # flute; bank 8 slow strings
        s.program(1, t, arp)                    # harp; celesta
        s.program(2, t, bass)                   # contrabass; cello
        for i, (b, a) in enumerate(NOC_CHORDS):
            s.steps(0, t, NOC_MELODY[i], E8, -12 * turn if turn else 0, gap=2)
            s.steps(1, t, a, E8, 12 * turn, gap=8, v=80)
            s.note(2, t, bar - 8, key(b), 90)
            t += bar
    s.program(0, t, 73)                     # the end: flute over E
    s.note(0, t, 2 * bar, key('E5'))
    s.note(2, t, 2 * bar, key('E2'), 90)
    return s


# --- FAT: bank 8's layered sounds, for two SIDs (6 voices) -----------------
# The TOUR theme (C, A minor, F, G) and an answer to it (F, G, E minor,
# A minor), five sections, each a fat lead, a fat sound under it and a
# bass, never more than 6 voices at once: the voices a note in ().
FAT_ROOTS = ['C4', 'A3', 'F3', 'G3']
FAT_B_THEME = [
    'A4 - C5 - F5 - E5 C5',
    'D5 - B4 - G4 - D5 -',
    'E5 - - B4 G4 - E5 D5',
    'C5 - - - A4 - - -',
]
FAT_B_BASS = ['F1 - F2 C2 F1 - C2 -', 'G1 - G2 D2 G1 - D2 -',
              'E1 - E2 B1 E1 - B1 -', 'A1 - A2 E2 A1 - E2 -']
FAT_B_ROOTS = ['F3', 'G3', 'E3', 'A3']
FAT_STABS = ['. G3 . C4 . G3 . C4', '. A3 . C4 . A3 . E4',
             '. A3 . C4 . A3 . F4', '. G3 . B3 . D4 . B3']
FAT_SECTIONS = [    # lead, under it (held, or stabs), bass; bank 8 programs
    # (bank 0 for 38, synth bass 1: one voice); phrases; the lead's octave
    (0, (4, 'stabs'), (39, 8), 'A', 0),     # piano (2), EP 2PW (2), sub bass (2)
    (86, (90, 'held'), (38, 0), 'AB', -12), # saw 5th (3), polysynth (2), bass (1)
    (81, (89, 'held'), (38, 0), 'AB', 0),   # saw lead (2), pad (3), bass (1)
    (80, (49, 'held'), (38, 0), 'B', 0),    # square lead (2), strings (3), bass (1)
    (62, (18, 'held'), (38, 0), 'AB', -12), # brass (2), organ (3), bass (1)
]


def fat():
    s = Song('FAT SOUNDS', 100)
    bar = 8 * E8
    t = 0
    for lead, (under, how), (bass, bass_bank), phrases, octv in FAT_SECTIONS:
        s.program(1, t, lead, bank=8)
        s.program(0, t, under, bank=8)
        s.program(2, t, bass, bank=bass_bank)
        for ph in phrases:
            theme, basses, roots = ((TOUR_THEME, TOUR_BASS, FAT_ROOTS) if ph == 'A'
                                    else (FAT_B_THEME, FAT_B_BASS, FAT_B_ROOTS))
            for b in range(4):
                if how == 'held':
                    s.note(0, t, bar - 12, key(roots[b]), 80)
                else:
                    s.steps(0, t, FAT_STABS[b], E8, gap=12, v=80)
                s.steps(1, t, theme[b], E8, octv, gap=6)
                s.steps(2, t, basses[b], E8, 12, gap=8, v=90)
                t += bar
    s.program(0, t, 52, bank=8)             # the end: the fat choir, two
    s.program(2, t, 39, bank=8)             #  notes (4 voices), over the
    s.note(0, t, 2 * bar, key('E4'), 80)    #  fat sub bass on C (2)
    s.note(0, t, 2 * bar, key('C5'), 80)
    s.note(2, t, 2 * bar, key('C3'), 90)
    return s


# --- CHAIN: bank 8's chained sounds (MIDIPLAY 0.09), one SID --------------
# D minor 7, G7, C major 7, A minor, four times: the piano alone over the
# bass; the flute over the new age pad; the brass; the bells (2 voices a
# note: a layer). Each sound starts as one and goes on as another.
CHAIN_BASS = ['D2 - - - A2 - - -', 'G1 - - - D2 - - -',
              'C2 - - - G2 - - -', 'A1 - - - E2 - - -']
CHAIN_PAD = ['F4', 'B3', 'E4', 'C4']        # a note a bar, held
CHAIN_LEADS = [                             # bank 8 program, the melody
    (1, ['F4 - A4 - C5 - - -', 'B4 - - - D5 - G4 -',
         'E5 - - - - - G4 -', 'C5 - B4 - A4 - - -']),
    (73, ['A4 - - - C5 - D5 -', 'F5 - - - E5 D5 B4 -',
          'C5 - - - - - E5 -', 'D5 - C5 - A4 - - -']),
    (61, ['D4 . F4 A4 D5 - - -', 'D5 . C5 B4 G4 - - -',
          'G4 . C5 E5 G5 - - -', 'E5 - D5 - C5 - - -']),
    (14, ['A5 - - - F5 - - -', 'D5 - - - B4 - - -',
          'E5 - - - G5 - - -', 'E5 - - - - - - -']),
]


def chain():
    s = Song('CHAINED SOUNDS', 84)
    bar = 8 * E8
    t = 0
    s.program(2, 0, 33)                     # fingered bass (bank 0)
    s.program(1, 0, 88, bank=8)             # the new age pad: chained
    for part, (prog, mel) in enumerate(CHAIN_LEADS):
        s.program(0, t, prog, bank=8)
        for b in range(4):
            s.steps(0, t, mel[b], E8, gap=6 if prog != 61 else 10)
            s.steps(2, t, CHAIN_BASS[b], E8, gap=8, v=90)
            if part in (1, 2):              # the pad under flute and brass
                s.note(1, t, bar - 12, key(CHAIN_PAD[b]), 80)
            t += bar
    s.program(0, t, 1, bank=8)              # the end: piano, pad, bass on D
    s.note(0, t, 2 * bar, key('D5'))
    s.note(1, t, 2 * bar, key('F4'), 80)
    s.note(2, t, 2 * bar, key('D2'), 90)
    return s


PIECES = {'tour': tour, 'groove': groove, 'nocturne': nocturne, 'fat': fat,
          'chain': chain}

if __name__ == '__main__':
    if len(sys.argv) != 3 or sys.argv[1] not in PIECES:
        sys.exit(__doc__)
    PIECES[sys.argv[1]]().write(sys.argv[2])
