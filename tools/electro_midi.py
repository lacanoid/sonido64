#!/usr/bin/env python3
"""Write short electronic pieces for the MIDI disk, composed for run64
(original: no existing track nor known melody recreated; the motifs are
written here or drawn from a scale with a fixed seed):

    electro_midi.py NAME OUT.mid

    techno    A minor, 128 BPM: four-on-the-floor kick, offbeat bass, stabs
    electro   E minor, 112 BPM: the TR-808 kit, broken beat, syncopated bass
    acid      A minor, 132 BPM: a 303-style 16th line (slides as tied notes,
              accents as velocity), kick and hats
    synthpop  C major, 118 BPM: arpeggio verse, lead chorus, bass, drums
    trance    A minor, 138 BPM: 16th arpeggio, offbeat bass, a breakdown
    italo     D minor, 120 BPM: octave bass, kick and clap, a square lead
    ambient   F major, 76 BPM: pads in three voices, no drums

and, for the disk's ELECTRO folder (2026-12-14), in the spirit of Jarre and
Kraftwerk, each with its own instruments (data/instruments/NAME.s):

    nebula    D minor, 100 BPM: wind, a sequence, a pad opening, lead, echo
    aurora    E minor, 116 BPM: a rhythm box, a chained lead, bells, echo
    signalbox A minor, 124 BPM: square bass and lead, plings, a vocoder
    telemetry G minor, 108 BPM: bleeps, a gliding lead, a speaking voice
    assembly  C major, 128 BPM: octave bass, clanks, toy melody, chords

Type 1, 96 ticks a quarter, a track a channel, each named (FF 03: KICK,
BASS, ACID, LEAD, ...), the drums on channel 10. Made for MIDIPLAY on one
SID: never more than three notes at once, drums included (the drums one
at a time, each other part one note at a time; checked as each is
written), so one SID plays them whole. Velocities
are in the files (MIDIPLAY leaves them out). Structure: intro, build,
drop (or chorus), a break, outro; 60-120 s each.
"""
import os, random, struct, sys
sys.path.insert(0, os.path.dirname(__file__))
from showcase_midi import Song, key, vlq, DRUM, TPQ

S16 = TPQ // 4
S8 = TPQ // 2
BAR = 16 * S16

# General MIDI programs (bank 0) as GM.IN64 has them
SYN_BASS1, SYN_BASS2 = 38, 39               # 38: its filter sweeps
SQUARE, SAW, CHARANG, BASS_LEAD = 80, 81, 84, 87
WARM_PAD, POLYSYNTH, HALO_PAD, SWEEP_PAD = 89, 90, 94, 95
CRYSTAL = 98
KIT_STD, KIT_808 = 0, 25

KICK, SNARE, CLAP, CHAT, OHAT, CRASH, RIDE, COWBELL, TOM = (
    36, 38, 39, 42, 46, 49, 51, 56, 45)


class ESong(Song):
    """A Song whose tracks are named, with tempo changes."""
    def __init__(self, title, bpm, names):
        super().__init__(title, bpm)
        self.names = names                  # channel -> track name
        self.tempi = []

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

        def meta(kind, b):
            return b'\x00\xff' + bytes([kind]) + vlq(len(b)) + b

        name = self.title.encode('ascii')
        us = round(60_000_000 / self.bpm)
        head = (meta(3, name) + b'\x00\xff\x58\x04\x04\x02\x18\x08' +
                b'\x00\xff\x51\x03' + us.to_bytes(3, 'big'))
        conductor = [(t, 0, b'\xff\x51\x03' + round(60_000_000 / b).to_bytes(3, 'big'))
                     for t, b in self.tempi]
        chunks = [track(conductor, head)]
        for ch in sorted(self.ev):
            chunks.append(track(self.ev[ch], meta(3, self.names[ch].encode('ascii'))))
        open(path, 'wb').write(b'MThd' + struct.pack('>IHHH', 6, 1, len(chunks), TPQ)
                               + b''.join(chunks))

    def voices(self):
        """The most notes sounding at once, drums for their written length
        (a slurred note's 2 ticks into the next on its channel: one), and
        the ticks where there are more than 3 (one SID's voices)."""
        ev = []
        for ch, evs in self.ev.items():
            for t, _, data in evs:
                if data[0] & 0xE0 == 0x80:
                    ev.append((t, data[0] & 0xF0 == 0x90, ch))
        ev.sort(key=lambda e: (e[0], e[1]))
        held, most, where = {}, 0, []
        for t, on, ch in ev:
            held[ch] = held.get(ch, 0) + (1 if on else -1)
            n = sum(min(v, 1) for v in held.values())
            most = max(most, n)
            if n > 3:
                where.append(t)
        return most, where

    def length(self):
        end = max(t for evs in self.ev.values() for t, _, _ in evs)
        sec, now, bpm = 0.0, 0, self.bpm
        for t, b in sorted(self.tempi) + [(end, None)]:
            sec += (t - now) / TPQ * 60 / bpm
            now, bpm = t, b
        return sec


def drums(s, t, pat, v=100):
    """pat: 16 tokens, a drum key or '.'; one hit at a time (one voice)."""
    for i, k in enumerate(pat.split()):
        if k != '.':
            s.note(DRUM, t + i * S16, S16 // 2, int(k), v)


def line(s, ch, t, notes, step=S16, gap=2, v=100):
    """notes: one per step, a key number, None a rest, '-' held on."""
    i = 0
    while i < len(notes):
        k = notes[i]
        if k is None or k == '-':
            i += 1
            continue
        n = 1
        while i + n < len(notes) and notes[i + n] == '-':
            n += 1
        s.note(ch, t + i * step, n * step - gap, k, v)
        i += n


def chord_notes(root, kind):
    return [root + x for x in {'m': (0, 3, 7), 'M': (0, 4, 7)}[kind]]


def motif(rng, scale, length, start, rest=0.2, hold=0.25):
    """A phrase drawn from the scale: small steps, some held, some rests."""
    out, i = [], start
    while len(out) < length:
        r = rng.random()
        if out and r < rest:
            out.append(None)
        elif out and out[-1] is not None and r < rest + hold:
            out.append('-')
        else:
            i = max(0, min(len(scale) - 1, i + rng.choice((-2, -1, -1, 1, 1, 2, 0))))
            out.append(scale[i])
    return out


def scale_of(tonic, minor=True, octaves=2):
    steps = (0, 2, 3, 5, 7, 8, 10) if minor else (0, 2, 4, 5, 7, 9, 11)
    return [tonic + 12 * o + x for o in range(octaves) for x in steps] + [tonic + 12 * octaves]


# --- TECHNO ------------------------------------------------------------------
def techno():
    s = ESong('TECHNO', 128, {0: 'STAB', 1: 'BASS', DRUM: 'KICK HATS'})
    rng = random.Random(6401)
    s.program(1, 0, SYN_BASS1)
    s.program(0, 0, SQUARE)
    s.program(DRUM, 0, KIT_STD)
    roots = [key('A1'), key('A1'), key('C2'), key('G1')]
    stab = [key('A4'), None, None, key('E5'), None, None, key('A4'), None,
            None, key('G4'), None, None, key('C5'), None, None, None]
    stab2 = [x if x is None else x + 3 for x in stab]
    k4 = '36 . 42 . 36 . 46 . 36 . 42 . 36 . 46 42'
    k4b = '36 . 46 . 36 . 46 . 36 . 46 . 36 42 46 42'
    hats = '. . 42 . . . 46 . . . 42 . . . 46 42'
    t = 0

    def bass(t, r):
        line(s, 1, t, [None, None, r + 12, None] * 3 + [None, None, r + 12, r], gap=6, v=110)

    for i in range(8):                      # intro: kick and hats
        drums(s, t, k4 if i < 6 else k4b)
        t += BAR
    for i in range(8):                      # the bass comes in
        drums(s, t, k4)
        bass(t, roots[i % 4])
        t += BAR
    for i in range(16):                     # drop: the stabs
        drums(s, t, k4b if i % 8 == 7 else k4)
        bass(t, roots[i % 4])
        line(s, 0, t, stab if i % 4 < 2 else stab2, gap=8, v=100)
        t += BAR
    for i in range(4):                      # break: no kick, the stab alone
        drums(s, t, hats)
        line(s, 0, t, motif(rng, scale_of(key('A4')), 16, 4, rest=0.4), gap=8)
        t += BAR
    for i in range(8):                      # drop again
        drums(s, t, k4)
        bass(t, roots[i % 4])
        line(s, 0, t, stab2 if i % 2 else stab, gap=8)
        t += BAR
    for i in range(4):                      # outro: the kick fades out
        drums(s, t, k4 if i < 3 else '36 . . . 36 . . . 36 . . . . . . .')
        t += BAR
    s.note(1, t, TPQ, key('A1'))
    s.note(DRUM, t, TPQ, CRASH)
    return s


# --- ELECTRO -----------------------------------------------------------------
def electro():
    s = ESong('ELECTRO', 112, {0: 'ROBOT LEAD', 1: 'BASS', DRUM: '808 BEAT'})
    s.program(1, 0, SYN_BASS2)
    s.program(0, 0, SAW)
    s.program(DRUM, 0, KIT_808)
    beat = '36 . . 42 38 . 42 36 . 36 42 . 38 . 42 .'
    beat2 = '36 . . 42 38 . 42 36 . 36 42 . 38 39 38 39'
    bells = '36 . 56 . 38 . 56 36 . 36 56 . 38 . 56 56'
    E1 = key('E1')
    bassline = [E1, None, None, E1 + 12, None, None, E1, None,
                None, E1 + 10, None, E1 + 12, None, E1 + 3, E1 + 5, None]
    bassline2 = [x if x is None else x - 4 for x in bassline]     # on C
    hook = [key('B4'), None, key('B4'), key('D5'), None, key('E5'), '-', None,
            key('G4'), None, key('A4'), None, key('B4'), '-', '-', None]
    hook2 = [key('E5'), None, key('D5'), key('B4'), None, key('A4'), '-', None,
             key('G4'), '-', key('A4'), None, key('E4'), '-', '-', None]
    t = 0
    for i in range(4):                      # intro: the beat
        drums(s, t, beat if i < 3 else beat2, v=110)
        t += BAR
    for i in range(8):                      # build: the bass
        drums(s, t, beat2 if i % 4 == 3 else beat, v=110)
        line(s, 1, t, bassline if i % 4 < 2 else bassline2, gap=4)
        t += BAR
    for i in range(12):                     # drop: the robot's hook
        drums(s, t, beat2 if i % 4 == 3 else beat, v=110)
        line(s, 1, t, bassline if i % 4 < 2 else bassline2, gap=4)
        line(s, 0, t, hook if i % 2 == 0 else hook2, gap=3)
        t += BAR
    for i in range(4):                      # break: cowbells and the bass
        drums(s, t, bells, v=110)
        line(s, 1, t, bassline, gap=4)
        t += BAR
    for i in range(8):                      # the hook again
        drums(s, t, beat2 if i % 4 == 3 else beat, v=110)
        line(s, 1, t, bassline if i % 4 < 2 else bassline2, gap=4)
        line(s, 0, t, hook2 if i % 2 else hook, gap=3)
        t += BAR
    for i in range(2):                      # outro
        drums(s, t, beat if i == 0 else '36 . . . 38 . . . 36 . . . . . . .', v=110)
        t += BAR
    s.note(1, t, TPQ, E1)
    s.note(DRUM, t, TPQ, KICK)
    return s


# --- ACID --------------------------------------------------------------------
def acid_pattern(rng, root):
    """A 303-style bar: 16 steps, (key, accent, slide) or None."""
    pool = [0, 0, 0, 12, 12, 3, 7, 10, 5, 15, 24]
    out = []
    for i in range(16):
        if i and rng.random() < 0.18:
            out.append(None)
            continue
        k = root + rng.choice(pool)
        out.append((k, rng.random() < 0.3, rng.random() < 0.22))
    return out


def acid_bar(s, t, pat):
    """Slides: the note tied into the next (no gap, a legato); accents: v."""
    for i, st in enumerate(pat):
        if st is None:
            continue
        k, acc, slide = st
        nxt = pat[(i + 1) % 16] if i < 15 else None
        d = S16 if slide and nxt is not None else S16 - 8
        s.note(1, t + i * S16, d, k, 127 if acc else 80)


def acid():
    s = ESong('ACID', 132, {0: 'PAD', 1: 'ACID 303', DRUM: 'KICK HATS'})
    rng = random.Random(303)
    s.program(1, 0, SYN_BASS1)              # its filter sweeps
    s.program(0, 0, SWEEP_PAD)
    s.program(DRUM, 0, KIT_STD)
    A1 = key('A2')
    pa = acid_pattern(rng, A1)
    pb = acid_pattern(rng, A1)
    pc = acid_pattern(rng, A1 + 5)           # on D
    k4 = '36 . 42 . 36 . 46 . 36 . 42 . 36 . 46 42'
    k4c = '36 . 42 . 39 . 46 . 36 . 42 . 39 . 46 42'
    t = 0
    for i in range(4):                      # intro: the 303 alone
        acid_bar(s, t, pa)
        t += BAR
    for i in range(8):                      # the kick
        acid_bar(s, t, pa if i % 2 == 0 else pb)
        drums(s, t, k4)
        t += BAR
    for i in range(16):                     # drop: claps, a pad note held
        acid_bar(s, t, [pa, pb, pa, pc][i % 4])
        drums(s, t, k4c)
        if i % 4 == 0:
            s.note(0, t, 4 * BAR - S16, [key('E4'), key('C4'), key('E4'), key('D4')][i // 4], 70)
        t += BAR
    for i in range(4):                      # break: the pad and the 303
        acid_bar(s, t, pc if i % 2 else pb)
        if i == 0:
            s.note(0, t, 4 * BAR - S16, key('A3'), 70)
        t += BAR
    for i in range(8):                      # the last drop
        acid_bar(s, t, [pa, pb, pa, pc][i % 4])
        drums(s, t, k4c)
        t += BAR
    for i in range(4):                      # outro: the kick, then nothing
        drums(s, t, k4)
        if i < 2:
            acid_bar(s, t, pa)
        t += BAR
    s.note(DRUM, t, TPQ, CRASH)
    return s


# --- SYNTHPOP ----------------------------------------------------------------
def synthpop():
    s = ESong('SYNTHPOP', 118, {0: 'ARP LEAD', 1: 'BASS', DRUM: 'DRUMS'})
    rng = random.Random(1983)
    s.program(1, 0, SYN_BASS2)
    s.program(0, 0, POLYSYNTH)
    s.program(DRUM, 0, KIT_STD)
    prog = [(key('C3'), 'M'), (key('A2'), 'm'), (key('F2'), 'M'), (key('G2'), 'M')]
    beat = '36 . 42 . 38 . 42 . 36 . 42 36 38 . 42 .'
    fill = '36 . 42 . 38 . 42 . 36 . 45 45 43 43 41 41'
    sc = scale_of(key('C5'), minor=False)
    verse_tune = motif(rng, sc, 32, 4, rest=0.15, hold=0.35)
    chorus_tune = motif(rng, sc, 32, 7, rest=0.1, hold=0.45)
    t = 0

    def bass(t, r):
        line(s, 1, t, [r - 12, None, r - 12, r] * 4, step=S16, gap=4, v=100)

    def arp(t, r, kind):
        c = chord_notes(r + 24, kind) + [r + 36]
        line(s, 0, t, [c[x] for x in (0, 1, 2, 3, 2, 1) * 2 + (0, 1, 2, 3)], gap=2, v=85)

    for i in range(4):                      # intro: the arpeggio, the bass
        r, kind = prog[i % 4]
        arp(t, r, kind)
        bass(t, r)
        t += BAR
    for rep in range(2):
        s.program(0, t, POLYSYNTH)
        for i in range(8):                  # verse: drums, bass, arpeggio
            r, kind = prog[i % 4]
            drums(s, t, fill if i == 7 else beat)
            bass(t, r)
            arp(t, r, kind)
            t += BAR
        s.program(0, t, SQUARE)
        for i in range(8):                  # chorus: the lead in place of it
            r, kind = prog[i % 4]
            drums(s, t, fill if i == 7 else beat)
            bass(t, r)
            line(s, 0, t, (chorus_tune if i % 4 < 2 else verse_tune)[16 * (i % 2):16 * (i % 2) + 16], gap=3)
            t += BAR
    s.program(0, t, POLYSYNTH)
    for i in range(4):                      # outro: the arpeggio alone
        r, kind = prog[i % 4]
        arp(t, r, kind)
        if i < 2:
            bass(t, r)
        t += BAR
    s.note(0, t, 2 * TPQ, key('C5'))
    s.note(1, t, 2 * TPQ, key('C2'))
    return s


# --- TRANCE ------------------------------------------------------------------
def trance():
    s = ESong('TRANCE', 138, {0: 'ARP', 1: 'BASS', DRUM: 'KICK'})
    s.program(1, 0, SYN_BASS1)
    s.program(0, 0, CHARANG)
    s.program(DRUM, 0, KIT_STD)
    prog = [(key('A2'), 'm'), (key('F2'), 'M'), (key('C3'), 'M'), (key('G2'), 'M')]
    k4 = '36 . 46 . 36 . 46 . 36 . 46 . 36 . 46 .'
    roll = '36 . 38 . 36 38 . 38 36 38 38 38 38 38 38 38'

    def arp(t, r, kind, v=90):
        c = chord_notes(r + 24, kind)
        pat = [c[0], c[1], c[2], c[1] + 12, c[2], c[0] + 12, c[1], c[2]]
        line(s, 0, t, pat * 2, gap=3, v=v)

    def bass(t, r):
        line(s, 1, t, [None, None, r, r] * 4, gap=4)

    t = 0
    for i in range(8):                      # intro: kick and bass
        drums(s, t, k4)
        bass(t, prog[i % 4][0])
        t += BAR
    for i in range(16):                     # the arpeggio
        r, kind = prog[i % 4]
        drums(s, t, roll if i == 15 else k4)
        bass(t, r)
        arp(t, r, kind)
        t += BAR
    s.program(0, t, HALO_PAD)               # breakdown: slow, a pad
    for i in range(4):
        r, kind = prog[i % 4]
        line(s, 0, t, [r + 24, '-', '-', '-', '-', '-', '-', '-',
                       r + 31, '-', '-', '-', '-', '-', '-', '-'], step=S16, gap=6, v=70)
        s.note(1, t, BAR - S16, r, 80)
        t += BAR
    s.program(0, t, CHARANG)
    for i in range(4):                      # the build: the arpeggio, a roll
        r, kind = prog[i % 4]
        arp(t, r, kind, 70 + 10 * i)
        if i >= 2:
            drums(s, t, roll if i == 3 else '36 . . . 36 . . . 36 . . . 36 . 36 .')
        t += BAR
    for i in range(16):                     # drop
        r, kind = prog[i % 4]
        drums(s, t, k4)
        bass(t, r)
        arp(t, r, kind)
        t += BAR
    for i in range(4):                      # outro
        drums(s, t, k4)
        bass(t, prog[0][0])
        t += BAR
    s.note(DRUM, t, TPQ, CRASH)
    s.note(1, t, TPQ, key('A1'))
    return s


# --- ITALO -------------------------------------------------------------------
def italo():
    s = ESong('ITALO', 120, {0: 'LEAD', 1: 'OCTAVE BASS', DRUM: 'KICK CLAP'})
    rng = random.Random(1984)
    s.program(1, 0, SYN_BASS2)
    s.program(0, 0, SQUARE)
    s.program(DRUM, 0, KIT_STD)
    prog = [key('D2'), key('Bb1'), key('F2'), key('C2')]
    beat = '36 . 42 . 39 . 42 . 36 . 42 . 39 . 42 42'
    sc = scale_of(key('D5'))
    a = motif(rng, sc, 32, 3, rest=0.15, hold=0.3)
    b = motif(rng, sc, 32, 6, rest=0.2, hold=0.3)

    def bass(t, r):                         # eighths, low and high in turn
        line(s, 1, t, [r, r + 12] * 4, step=S8, gap=10, v=110)

    t = 0
    for i in range(4):                      # intro: the octave bass
        bass(t, prog[i % 4])
        t += BAR
    for i in range(4):                      # the drums
        drums(s, t, beat)
        bass(t, prog[i % 4])
        t += BAR
    for rep in range(2):
        for i in range(8):                  # the tune, A and B
            drums(s, t, beat)
            bass(t, prog[i % 4])
            m = a if i < 4 else b
            line(s, 0, t, m[16 * (i % 2):16 * (i % 2) + 16], gap=3)
            t += BAR
        for i in range(4):                  # between: the bass, claps
            drums(s, t, '. . 42 . 39 . 42 . . . 42 . 39 . 42 39')
            bass(t, prog[i % 4])
            t += BAR
    for i in range(4):                      # the tune once more, then out
        drums(s, t, beat)
        bass(t, prog[i % 4])
        line(s, 0, t, a[16 * (i % 2):16 * (i % 2) + 16], gap=3)
        t += BAR
    s.note(0, t, 2 * TPQ, key('D5'))
    s.note(1, t, 2 * TPQ, key('D2'))
    s.note(DRUM, t, 2 * TPQ, CRASH)
    return s


# --- AMBIENT -----------------------------------------------------------------
def ambient():
    s = ESong('AMBIENT', 76, {0: 'PAD LOW', 1: 'PAD HIGH', 2: 'CRYSTAL'})
    rng = random.Random(2600)
    s.program(0, 0, WARM_PAD)
    s.program(1, 0, HALO_PAD)
    s.program(2, 0, CRYSTAL)
    chords = [('F3', 'A4'), ('D3', 'F4'), ('Bb2', 'D4'), ('C3', 'E4'),
              ('F3', 'C5'), ('A2', 'E4'), ('Bb2', 'F4'), ('C3', 'G4')]
    sc = scale_of(key('F5'), minor=False)
    t = 0
    for rep in range(2):                    # the pads, then the bells too
        for i, (lo, hi) in enumerate(chords):
            s.note(0, t, 2 * BAR - S8, key(lo), 70)
            s.note(1, t + TPQ, 2 * BAR - TPQ - S8, key(hi), 60)
            if rep == 1 or i >= 4:
                bells = motif(rng, sc, 16, 4, rest=0.55, hold=0.2)
                line(s, 2, t, bells, step=S8, gap=12, v=60)
            t += 2 * BAR
    s.note(0, t, 2 * BAR, key('F3'), 60)
    s.note(1, t, 2 * BAR, key('C4'), 50)
    s.note(2, t, BAR, key('F5'), 50)
    return s

# --- 2026-12-14: in the spirit of Jarre and Kraftwerk -----------------------
# Our own pieces in the manner of the two (the user: "add some tracks in
# the spirit of jean michel jarre and kraftwerk"). They copy no melody, no
# quote and no title. NEBULA and AURORA are Jarre-like: slow pads with a
# filter opening, a sequenced arpeggio bass, a lyrical lead with its echo
# on another voice, big chords. SIGNALBOX, TELEMETRY and ASSEMBLY are
# Kraftwerk-like: robotic sequences, clean pulse leads, small motifs
# repeated and varied, steady electronic drums, a vocoder-like hum. Each
# piece comes with its own instruments, data/instruments/NAME.s (NAME.IN64
# beside NAME.MID on the disk; MIDIPLAY reads it in place of GM.IN64). The
# programs are GM's nearest, so with GM.IN64 the pieces still play.
#
# Written as text, one token a 16th (seq, beat below). One SID: at most
# three notes sound at once, drums included (ESong.voices checks it as
# the file is written). The parts take turns on the third voice: a pad,
# an echo, the drums or a second sequence.

DKEY = {'K': KICK, 'S': SNARE, 'C': CLAP, 'H': CHAT, 'O': OHAT,
        'T': 45, 'M': 48, 'U': 50, 'Z': 37, 'B': COWBELL, 'X': CRASH}


def seq(s, ch, t, text, step=S16, gap=2, tr=0, until=None):
    """Notes as text, a token a step: a key (C4, F#3, Bb2), '-' held on,
    '.' a rest, '|' between bars (ignored). A key ending in '~' is slurred:
    it lasts 2 ticks into the next note, so a legato sound glides. Notes
    are cut at `until`. Returns the time after the text."""
    toks = text.replace('|', ' ').split()
    i = 0
    while i < len(toks):
        k = toks[i]
        if k in ('.', '-'):
            i += 1
            continue
        n = 1
        while i + n < len(toks) and toks[i + n] == '-':
            n += 1
        on = t + i * step
        d = n * step + 2 if k.endswith('~') else n * step - gap
        if until is not None:
            d = min(d, until - on - gap)
        if d > 0:
            s.note(ch, on, d, key(k.rstrip('~')) + tr)
        i += n
    return t + len(toks) * step


def echoed(s, ch, ech, t, text, delay=3 * S16, gap=2, tr=0):
    """The text on ch, and again on ech `delay` later (a dotted eighth: a
    tape echo's repeat, on a voice of its own), cut where the text ends."""
    end = seq(s, ch, t, text, gap=gap, tr=tr)
    seq(s, ech, t + delay, text, gap=gap, tr=tr, until=end)
    return end


def beat(s, t, text):
    """Drums as text, a letter a 16th (DKEY: K kick, S snare, C clap,
    H hat, O open hat, T M U toms, Z zap, B clank or clave, X crash; '.'
    none): one at a time, as they share a voice."""
    toks = text.replace('|', ' ').split()
    for i, k in enumerate(toks):
        if k != '.':
            s.note(DRUM, t + i * S16, S16 // 2, DKEY[k])
    return t + len(toks) * S16


def arp_bar(s, ch, t, steps, r, gap=6):
    """A sequencer bar: offsets from r, a 16th each (None: a rest)."""
    line(s, ch, t, [None if x is None else r + x for x in steps], gap=gap)
    return t + BAR


# --- NEBULA ------------------------------------------------------------------
def nebula():
    """D minor, 100 BPM, Jarre-like, no drums: a wind rising, a pulsing
    sequence (its sound opening from section to section), a pad whose
    filter opens on each chord, a lead, its echo, big chords."""
    s = ESong('NEBULA', 100, {0: 'SEQUENCER', 1: 'PAD AND WIND', 2: 'LEAD',
                              3: 'ECHO'})
    SEQ_SOFT, SEQ_MID, SEQ_BRIGHT = 38, 39, 87
    PAD, WIND, WIND_DOWN, CH_MIN, CH_MAJ = 89, 122, 121, 90, 92
    LEAD, ECHO = 80, 82
    P1 = [('D2', 'm'), ('Bb1', 'M'), ('G1', 'm'), ('A1', 'M')]
    P2 = [('D2', 'm'), ('F1', 'M'), ('C2', 'M'), ('A1', 'M')]
    pad1 = ['A3', 'D4', 'D4', 'C#4']
    pad2 = ['A3', 'A3', 'G3', 'C#4']

    def sq(t, r, kind, last=False):
        th = 3 if kind == 'm' else 4
        a = [0, 12, 7, 12, 0, 12, 12 + th, 12, 0, 12, 7, 12, 7, 12, 12 + th, 19]
        b = [0, 12, 7, 12, 0, 12, 12 + th, 12, 0, 7, 12, 19, 24, 19, 12 + th, 12]
        return arp_bar(s, 0, t, b if last else a, key(r))

    def seq_prog(t, prog):
        for r, kind in prog:
            sq(t, r, kind)
            t = sq(t + BAR, r, kind, True)
        return t

    M1 = ('A4 - - - - - C5 - D5 - - - - - - - | E5 - - - F5 - - - E5 - - - D5 - C5 - |'
          'D5 - - - - - - - - - - - Bb4 - C5 - | D5 - - - F5 - - - A5 - - - G5 - F5 - |'
          'G5 - - - - - - - D5 - - - Bb4 - - - | C5 - - - D5 - - - Bb4 - - - G4 - - - |'
          'A4 - - - - - - - C#5 - - - E5 - - - | E5 - - - - - - - - - - - - - . .')
    M2 = ('F5 - - - - - E5 - D5 - - - A4 - - - | D5 - - - - - - - . . . . A4 - D5 - |'
          'C5 - - - - - - - A4 - - - C5 - - - | F5 - - - - - - - E5 - - - C5 - - - |'
          'E5 - - - - - D5 - C5 - - - G4 - - - | G4 - - - C5 - - - E5 - - - G5 - - - |'
          'A5 - - - - - - - G5 - - - E5 - C#5 - | E5 - - - - - - - - - - - D5 - C#5 -')
    M2_END = M2[:M2.rindex('|')] + '| D5 - - - - - - - - - - - - - . .'
    t = 0
    s.program(1, 0, WIND)                   # the wind rises (4 bars)
    s.note(1, 0, 4 * BAR - S8, key('C5'))
    s.program(0, 0, SEQ_SOFT)
    sq(2 * BAR, 'D2', 'm')                  # the sequence from bar 3
    sq(3 * BAR, 'D2', 'm', True)
    t = 4 * BAR
    s.program(1, t, PAD)                    # A: the pad over the sequence
    for (r, kind), p in zip(P1, pad1):
        s.note(1, t, 2 * BAR - S8, key(p))
        sq(t, r, kind)
        t = sq(t + BAR, r, kind, True)
    s.program(0, t, SEQ_MID)                # B: the lead, the pad under it
    s.program(2, t, LEAD)
    s.program(3, t, ECHO)
    for i, p in enumerate(pad1):
        s.note(1, t + 2 * i * BAR, 2 * BAR - S8, key(p))
    seq(s, 2, t, M1)
    t = seq_prog(t, P1)
    echoed(s, 2, 3, t, M2)                  # C: the lead and its echo, no pad
    t = seq_prog(t, P2)
    s.program(0, t, SEQ_BRIGHT)             # D: big chords, the lead again
    for i, (r, kind) in enumerate(P1):
        s.program(1, t + 2 * i * BAR, CH_MIN if kind == 'm' else CH_MAJ)
        s.note(1, t + 2 * i * BAR, 2 * BAR - S8, key(r) + 24)
    seq(s, 2, t, M1)
    t = seq_prog(t, P1)
    echoed(s, 2, 3, t, M2_END)              # E: the echo once more, the end
    t = seq_prog(t, P2)
    s.program(0, t, SEQ_SOFT)               # outro: the sequence, the wind
    s.program(1, t, WIND_DOWN)
    s.note(1, t, 4 * BAR - S8, key('C5'))
    s.note(2, t + BAR, 2 * BAR, key('D5'))
    for i in range(3):
        sq(t + i * BAR, 'D2', 'm', i == 1)
    s.note(0, t + 3 * BAR, BAR, key('D2'))
    return s


# --- AURORA ------------------------------------------------------------------
def aurora():
    """E minor, 116 BPM, Jarre-like with a rhythm box: a galloping
    sequence, a chained lead (a breath, then the tone), bells, a pad
    opening, a breakdown with echo and big chords."""
    s = ESong('AURORA', 116, {0: 'SEQUENCER', 1: 'PAD CHORDS', 2: 'LEAD',
                              3: 'ECHO', DRUM: 'RHYTHM BOX'})
    SEQ_PLUCK, SEQ_DARK, PAD, CH_MIN, CH_MAJ = 38, 39, 89, 90, 92
    LEAD, LEAD2, ECHO, BELL = 81, 80, 82, 98
    s.program(DRUM, 0, 0)
    prog = [('E2', 'm'), ('C2', 'M'), ('G1', 'M'), ('D2', 'M')]
    gallop = [0, None, 12, 0, 12, None, 0, 12, 0, None, 12, 0, 7, None, 12, 7]

    def seq4(t, roots=prog):
        for r, _ in roots:
            t = arp_bar(s, 0, t, gallop, key(r))
        return t

    A = ('B4 - - - E5 - - - G5 - - - F#5 - E5 - | G5 - - - - - - - E5 - - - C5 - - - |'
         'D5 - - - G5 - - - B5 - - - A5 - G5 - | F#5 - - - - - - - - - - - . . . .')
    B = ('E5 - - - G5 - B5 - - - A5 - G5 - - - | E5 - - - - - G5 - C6 - - - B5 - G5 - |'
         'B5 - - - A5 - G5 - D5 - - - G5 - - - | A5 - - - - - - - - - - - F#5 - - -')
    B_END = B[:B.rindex('|')] + '| E5 - - - - - - - - - - - . . . .'
    C = ('C5 - - - E5 - - - A5 - - - G5 - - - | G5 - - - E5 - - - C5 - - - E5 - - - |'
         'F#5 - - - A5 - - - D6 - - - C6 - - - | A5 - - - - - - - F#5 - - - D5 - - -')
    box = 'K . H H S . H . K . H K S . H H'
    box2 = 'K . H H S . H . K . H K S . Z Z'
    t = 0
    s.program(1, 0, PAD)                    # intro: the pad opens, bells
    s.program(2, 0, BELL)
    s.note(1, 0, 8 * BAR - S8, key('B3'))
    seq(s, 2, 0, 'E6 - . . B5 - . . G5 - - - . . . . | . . . . . . . . D6 - . . B5 - . . |'
                 'E6 - . . B5 - . . G5 - - - . . . . | F#5 - . . A5 - . . D6 - - - . . . .')
    s.program(0, 4 * BAR, SEQ_DARK)
    t = seq4(4 * BAR)                       # the sequence comes in
    s.program(0, t, SEQ_PLUCK)
    s.program(2, t, LEAD)
    s.program(3, t, ECHO)
    for half in (A, B, B, A):               # the lead over the rhythm box
        for i in range(4):
            beat(s, t + i * BAR, box2 if i == 3 else box)
        seq(s, 2, t, half)
        t = seq4(t)
    for i in range(2):                      # breakdown: pad, lead, echo
        if i:
            for j, (r, kind) in enumerate([('A2', 'm'), ('C3', 'M'), ('D3', 'M'), ('D3', 'M')]):
                s.program(1, t + j * BAR, CH_MIN if kind == 'm' else CH_MAJ)
                s.note(1, t + j * BAR, BAR - S8, key(r) + 12)
        else:
            s.program(1, t, PAD)
            for j, p in enumerate(['E4', 'E4', 'F#4', 'F#4']):
                s.note(1, t + j * BAR, BAR - S16, key(p))
        t = echoed(s, 2, 3, t, C)
    beat(s, t, 'K . . . K . . . K . . . K . K . | K . K . K K K K S S S S Z Z Z Z')
    t = seq4(t, prog[:1] * 2)               # the build: the sequence, a roll
    s.program(2, t, LEAD2)
    for half in (A, B, A, B_END):           # the lead, brighter
        for i in range(4):
            beat(s, t + i * BAR, box2 if i == 3 else box)
        seq(s, 2, t, half)
        t = seq4(t)
    s.program(1, t, PAD)                    # outro: the sequence and pad
    s.note(1, t, 4 * BAR - S8, key('B3'))
    beat(s, t, box + '|' + box)
    t = seq4(t, prog[:1] * 3)
    s.note(0, t, BAR, key('E2'))
    return s


# --- SIGNALBOX ---------------------------------------------------------------
def signalbox():
    """A minor, 124 BPM, Kraftwerk-like: a square bass ostinato, plings,
    a clean square lead's small motif, a vocoder hum, steady drums."""
    s = ESong('SIGNALBOX', 124, {0: 'BASS', 1: 'LEAD', 2: 'VOCODER',
                                 3: 'PLING', DRUM: 'DRUMS'})
    BASS, LEAD, LEAD2, VOCODER, PLING = 38, 80, 81, 85, 8
    s.program(0, 0, BASS)
    s.program(1, 0, LEAD)
    s.program(2, 0, VOCODER)
    s.program(3, 0, PLING)
    s.program(DRUM, 0, 0)
    bass = {'Am': 'A1 . . A1 A2 . A1 . . A1 A2 . E2 . G2 .',
            'F': 'F1 . . F1 F2 . F1 . . F1 F2 . C2 . E2 .',
            'G': 'G1 . . G1 G2 . G1 . . G1 G2 . D2 . F2 .',
            'C': 'C2 . . C2 C3 . C2 . . C2 C3 . G2 . B2 .'}
    pling = {'Am': 'A5 . E5 . C5 . E5 . A5 . E5 . C6 . B5 .',
             'F': 'A5 . F5 . C5 . F5 . A5 . F5 . C6 . A5 .',
             'G': 'B5 . G5 . D5 . G5 . B5 . G5 . D6 . B5 .',
             'C': 'C6 . G5 . E5 . G5 . C6 . G5 . E6 . D6 .'}
    P1, P2 = ['Am', 'Am', 'F', 'G'], ['Am', 'Am', 'C', 'G']
    L1 = ('E5 - - . E5 - - . D5 - C5 - A4 - - . | C5 - - . D5 - - . E5 - - - - - - . |'
          'F5 - - . E5 - - . C5 - A4 - F4 - - . | G4 - - . B4 - - . D5 - - - - - - .')
    L2 = ('E5 - - . E5 - - . D5 - C5 - A4 - - . | C5 - - . D5 - - . E5 - - - G5 - - . |'
          'G5 - - . E5 - - . C5 - E5 - G5 - - . | B5 - - - A5 - - - G5 - - - - - - .')
    V = ('A3 - - - - - . . C4 - - - - - . . | B3 - - - - - . . A3 - - - - - - . |'
         'A3 - - - - - . . C4 - - - - - . . | D4 - - - - - - - B3 - - - - - - .')
    d1 = 'K . H . S . H . K . H K S . H .'
    d2 = 'K . H . S . H . K K H . S . H H'
    fill = 'K . H . S . H . T . T . M . U .'

    def bars(t, chords, part=None, drums=True, last_fill=True):
        for i, c in enumerate(chords):
            seq(s, 0, t, bass[c], gap=8)
            if part == 'pling':
                seq(s, 3, t, pling[c], gap=6)
            if drums:
                beat(s, t, fill if (last_fill and i == 3) else (d2 if i % 2 else d1))
            t += BAR
        return t

    t = beat(s, 0, d1 + '|' + d2)           # intro: the drums, then the bass
    t = bars(t, ['Am', 'Am'], last_fill=False)
    t = bars(t, P1, 'pling')                # the plings
    t = bars(t, P2, 'pling')
    seq(s, 1, t, L1)                        # the lead's motif, then varied
    t = bars(t, P1)
    seq(s, 1, t, L2)
    t = bars(t, P2)
    seq(s, 2, t, V + '|' + V)               # the vocoder
    t = bars(t, P1)
    t = bars(t, P1)
    seq(s, 2, t, V)                         # break: no drums
    t = bars(t, P1, 'pling', drums=False)
    s.program(1, t, LEAD2)                  # the motif again, a brighter lead
    seq(s, 1, t, L1)
    t = bars(t, P1)
    seq(s, 1, t, L2)
    t = bars(t, P2)
    t = bars(t, ['Am', 'Am', 'Am'], last_fill=False)   # outro
    beat(s, t, 'K . . . S . . . K . . . T M U X')
    s.note(0, t, BAR // 2, key('A1'))
    return s


# --- TELEMETRY ---------------------------------------------------------------
def telemetry():
    """G minor, 108 BPM, Kraftwerk-like: an electro bass, data bleeps (a
    trill in the wave table), a gliding square lead, a speaking voice (a
    chain: a hiss, then a vowel through the filter), drums with zaps."""
    s = ESong('TELEMETRY', 108, {0: 'BASS', 1: 'BLEEPS', 2: 'LEAD',
                                 3: 'VOICE', DRUM: 'DRUMS'})
    BASS, BLEEP, LEAD, VOICE = 39, 103, 80, 85
    s.program(0, 0, BASS)
    s.program(1, 0, BLEEP)
    s.program(2, 0, LEAD)
    s.program(3, 0, VOICE)
    s.program(DRUM, 0, 0)
    bass = {'Gm': 'G1 . . G1 . . G2 . . G1 . . Bb1 . C2 .',
            'Eb': 'Eb1 . . Eb1 . . Eb2 . . Eb1 . . G1 . Bb1 .',
            'F': 'F1 . . F1 . . F2 . . F1 . . A1 . C2 .',
            'D': 'D1 . . D1 . . D2 . . D1 . . F#1 . A1 .'}
    bleep = ('G5 . . D6 . . G5 . Bb5 . . . D6 . . . | G5 . . D6 . . C6 . Bb5 . . . F5 . . . |'
             'G5 . . D6 . . G5 . Bb5 . . . D6 . . . | Eb6 . . D6 . . C6 . A5 . . . F#5 . . .')
    P1, P2 = ['Gm', 'Gm', 'Eb', 'F'], ['Gm', 'Gm', 'Eb', 'D']
    L1 = ('G4 - - - Bb4~ D5 - - - - - - C5 - Bb4 - | A4 - - - - - - - G4 - - - D4 - - - |'
          'Eb5 - - - D5~ C5 - - - - - - Bb4 - C5 - | D5 - - - - - - - C5 - - - A4 - - -')
    L2 = ('G4 - - - Bb4~ D5 - - - - - - G5 - F5 - | D5 - - - - - - - Bb4 - - - C5 - D5 - |'
          'Eb5 - - - G5~ F5 - - - - - - Eb5 - D5 - | F#5~ - - - - - D5 - - - - - - - . .')
    VO = ('G3 - . . G3 - . . Bb3 - . . G3 - . . | D4 - - - - - . . C4 - - - Bb3 - . . |'
          'G3 - . . G3 - . . Bb3 - . . G3 - . . | Eb4 - - - D4 - . . C4 - - - A3 - . .')
    d1 = 'K . H . C . H K . K H . C . H .'
    d2 = 'K . H . C . H K . K H . C . Z Z'

    def bars(t, chords, drums=True):
        for i, c in enumerate(chords):
            seq(s, 0, t, bass[c], gap=6)
            if drums:
                beat(s, t, d2 if i == 3 else d1)
            t += BAR
        return t

    seq(s, 1, 0, bleep)                     # intro: bleeps, then the bass
    t = bars(2 * BAR, ['Gm', 'Gm'], False)
    seq(s, 1, t, bleep + '|' + bleep)       # the bleeps over the drums
    t = bars(bars(t, P1), P2)
    seq(s, 2, t, L1 + '|' + L2)             # the lead
    t = bars(bars(t, P1), P2)
    seq(s, 3, t, VO + '|' + VO)             # the voice
    t = bars(bars(t, P1), P2)
    seq(s, 1, t, bleep)                     # break: bleeps and voice
    seq(s, 3, t, VO)
    t = bars(t, P2, False)
    seq(s, 2, t, L2 + '|' + L1)             # the lead, the other way round
    t = bars(bars(t, P2), P1)
    seq(s, 1, t, bleep)                     # outro
    t = bars(t, ['Gm', 'Gm', 'Eb', 'D'])
    beat(s, t, 'K . . . C . . . Z Z Z Z . . . .')
    s.note(0, t, BAR // 2, key('G1'))
    return s


# --- ASSEMBLY ----------------------------------------------------------------
def assembly():
    """C major, 128 BPM, Kraftwerk-like, the cheerful-cold factory: an
    octave bass, clanks, a toy-like melody in staccato, big arpeggio chords,
    a hum through the filter."""
    s = ESong('ASSEMBLY', 128, {0: 'BASS', 1: 'MELODY', 2: 'CHORDS',
                                3: 'HUM', DRUM: 'MACHINES'})
    BASS, MEL, MEL2, CH_MAJ, CH_MIN, HUM = 38, 80, 81, 90, 92, 85
    s.program(0, 0, BASS)
    s.program(1, 0, MEL)
    s.program(3, 0, HUM)
    s.program(DRUM, 0, 0)
    bass = {c: f'{r}2 . {r}3 . {r}2 . {r}3 . {r}2 . {r}3 . {f}2 . {f}3 .'
            for c, r, f in [('C', 'C', 'G'), ('F', 'F', 'C'), ('G', 'G', 'D'),
                            ('Dm', 'D', 'A'), ('Am', 'A', 'E')]}
    bass['G'] = 'G1 . G2 . G1 . G2 . G1 . G2 . D2 . B1 .'
    root = {'C': ('C4', 'M'), 'F': ('F3', 'M'), 'G': ('G3', 'M'),
            'Dm': ('D4', 'm'), 'Am': ('A3', 'm')}
    P1, P2 = ['C', 'C', 'F', 'G'], ['C', 'C', 'Dm', 'G']
    M = ('G5 . E5 . G5 . E5 . C5 - D5 - E5 - . . | G5 . E5 . G5 . A5 . G5 - - - - - . . |'
         'A5 . F5 . A5 . F5 . C6 - A5 - F5 - . . | G5 - - - F5 - - - D5 - - - B4 - . . |'
         'G5 . E5 . G5 . E5 . C5 - D5 - E5 - . . | G5 . E5 . G5 . C6 . B5 - - - G5 - . . |'
         'F5 . D5 . F5 . A5 . G5 - F5 - D5 - . . | B4 - - - D5 - - - G5 - - - - - . .')
    M_END = M[:M.rindex('|')] + '| D5 - - - B4 - - - C5 - - - - - . .'
    H = ('E4 - - - - - - - G4 - - - - - - - | E4 - - - - - - - C4 - - - - - - - |'
         'F4 - - - - - - - A4 - - - - - - - | G4 - - - - - - - D4 - - - - - - -')
    d1 = 'K . B . S . B . K . B K S . B B'
    d2 = 'K . B . S . B . K . B K S . T T'

    def bars(t, chords, drums=True, chords_on=False):
        for i, c in enumerate(chords):
            seq(s, 0, t, bass[c], gap=8)
            if drums:
                beat(s, t, d2 if i == 3 else d1)
            if chords_on:
                r, kind = root[c]
                s.program(2, t, CH_MAJ if kind == 'M' else CH_MIN)
                seq(s, 2, t, f'{r} - - - - - . . {r} - - - - - . .')
            t += BAR
        return t

    t = beat(s, 0, d1 + '|' + d2)           # intro: the machines start
    t = bars(t, ['C', 'C'])
    seq(s, 1, t, M)                         # the melody
    t = bars(bars(t, P1), P2)
    t = bars(bars(t, P1, chords_on=True), P2, chords_on=True)   # big chords
    seq(s, 3, t, H + '|' + H)               # the hum and the chords: no drums
    t = bars(bars(t, P1, False, True), P1, False, True)
    s.program(1, t, MEL2)                   # the melody once more
    seq(s, 1, t, M_END)
    t = bars(bars(t, P1), P2)
    t = bars(t, ['C', 'C'])                 # outro
    beat(s, t, 'K . B . K . B . K . . . X . . .')
    s.note(0, t, BAR // 2, key('C2'))
    return s


PIECES = {'techno': techno, 'electro': electro, 'acid': acid,
          'synthpop': synthpop, 'trance': trance, 'italo': italo,
          'ambient': ambient, 'nebula': nebula, 'aurora': aurora,
          'signalbox': signalbox, 'telemetry': telemetry,
          'assembly': assembly}

if __name__ == '__main__':
    if len(sys.argv) != 3 or sys.argv[1] not in PIECES:
        sys.exit(__doc__)
    song = PIECES[sys.argv[1]]()
    most, where = song.voices()
    if most > 3:
        sys.exit(f'{sys.argv[1]}: {most} notes at once (one SID has 3), at ticks {where[:8]}')
    song.write(sys.argv[2])
