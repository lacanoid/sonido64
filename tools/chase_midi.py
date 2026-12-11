#!/usr/bin/env python3
"""Write CHASE.MID, a fast piece in the style of C64 game music, composed
for run64 to test MIDIPLAY (docs/MIDI.md):

    chase_midi.py OUT.mid

E minor, 152 BPM: a pumping octave bass, chords as 32nd-note arpeggios on
one channel, a sawtooth lead, the drums one at a time; tempo changes (a
slower breakdown, then faster to the end). Mostly three notes at once; the
last section has four (bass, arpeggio, lead, drums): one SID runs out of
voices there (OUT OF VOICES), two SIDs play it whole.

Uses Song from tools/showcase_midi.py; type 1, 96 ticks a quarter.
"""
import os, struct, sys
sys.path.insert(0, os.path.dirname(__file__))
from showcase_midi import Song, key, vlq, DRUM, TPQ

S16, S32 = 24, 12
BAR = 16 * S16


class TempoSong(Song):
    """A Song with tempo changes on its first track."""
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.tempi = []                     # (tick, bpm)

    def tempo(self, t, bpm):
        self.tempi.append((t, bpm))

    def write(self, path):
        # the first track: the head, then the tempo changes
        name = self.title.encode('ascii')
        num, den = self.timesig
        head = (b'\x00\xff\x03' + vlq(len(name)) + name +
                b'\x00\xff\x58\x04' + bytes([num, {2: 1, 4: 2, 8: 3}[den], 24, 8]) +
                b'\x00\xff\x51\x03' + round(60_000_000 / self.bpm).to_bytes(3, 'big'))
        trk = bytearray(head)
        now = 0
        for t, bpm in sorted(self.tempi):
            trk += vlq(t - now) + b'\xff\x51\x03' + round(60_000_000 / bpm).to_bytes(3, 'big')
            now = t
        trk += b'\x00\xff\x2f\x00'
        first = b'MTrk' + struct.pack('>I', len(trk)) + bytes(trk)
        # the others as Song writes them
        tmp = path + '.tmp'
        Song.write(self, tmp)
        d = open(tmp, 'rb').read()
        os.remove(tmp)
        n = struct.unpack('>H', d[10:12])[0]
        p = 14
        ln = struct.unpack('>I', d[p + 4:p + 8])[0]
        rest = d[p + 8 + ln:]                   # past Song's first track
        open(path, 'wb').write(d[:14] + first + rest)


CHORDS = {                                  # bass root, arpeggio notes
    'Em': ('E2', ['E4', 'G4', 'B4', 'E5']),
    'C':  ('C2', ['C4', 'E4', 'G4', 'C5']),
    'D':  ('D2', ['D4', 'F#4', 'A4', 'D5']),
    'B7': ('B1', ['B3', 'D#4', 'F#4', 'A4']),
    'Am': ('A1', ['A3', 'C4', 'E4', 'A4']),
}
PROG = ['Em', 'C', 'D', 'B7']
PROG2 = ['Am', 'Em', 'C', 'B7']

THEME = [
    'E5 - - - D5 - E5 - G5 - - - F#5 - E5 -',
    'G5 - - - - - E5 - C5 - - - D5 - E5 -',
    'F#5 - - - A5 - - - F#5 - D5 - - - E5 -',
    'D#5 - - - F#5 - - - B5 - - - A5 - G5 F#5',
    'E5 - - - - - B4 - E5 - G5 - B5 - - -',
    'A5 - G5 - E5 - - - C5 - E5 - G5 - - -',
    'F#5 - - - E5 - D5 - A4 - D5 - F#5 - A5 -',
    'B5 - - - - - - - - - - - . . . .',
]
BRIDGE = [
    'A5 - - - - - - - G5 - - - E5 - - -',
    'B5 - - - - - - - - - - - G5 - A5 -',
    'G5 - - - B5 - - - A5 - G5 - E5 - - -',
    'F#5 - - - - - - - - - - - . . . .',
    'C6 - - - - - - - B5 - - - A5 - - -',
    'G5 - - - - - - - E5 - - - B5 - - -',
    'A5 - - - G5 - E5 - G5 - - - A5 - - -',
    'B5 - - - - - - - D#6 - - - F#6 - - -',
]
BEAT = '36 . 42 . 38 . 42 36 36 . 42 . 38 . 42 42'
BEAT_FILL = '36 . 42 . 38 . 42 36 50 50 48 48 45 45 41 41'
BREAK_DRUMS = '36 . . 36 38 . 36 . . 36 36 . 38 . 38 38'


def bass(s, t, chord):
    r = key(CHORDS[chord][0])               # root and its octave, pumping
    pat = [r, r + 12] * 6 + [r, r + 7, r + 12, r + 7]
    for i, k in enumerate(pat):
        s.note(1, t + i * S16, S16 - 4, k, 110)


def arp(s, t, chord, bars=1):
    notes = [key(n) for n in CHORDS[chord][1]]
    seq = notes + notes[-2:0:-1]            # up and down: E G B E B G
    for i in range(32 * bars):
        s.note(2, t + i * S32, S32 - 2, seq[i % len(seq)], 80)


def drums(s, t, pat):
    s.steps(DRUM, t, pat, S16, gap=12, v=100)


def chase():
    s = TempoSong('CHASE', 152)
    s.program(1, 0, 38)                     # synth bass 1 (filter sweep)
    s.program(2, 0, 80)                     # square lead: the arpeggios
    s.program(0, 0, 81)                     # sawtooth lead: the tune
    s.program(DRUM, 0, 0)
    t = 0

    for i in range(4):                      # intro: bass and drums
        bass(s, t, PROG[i % 4])
        drums(s, t, BEAT_FILL if i == 3 else BEAT)
        t += BAR
    for i in range(8):                      # the chords come in
        bass(s, t, PROG[i % 4])
        arp(s, t, PROG[i % 4])
        t += BAR
    for i in range(8):                      # the tune, bass and drums
        bass(s, t, PROG[i % 4])
        drums(s, t, BEAT_FILL if i == 7 else BEAT)
        s.steps(0, t, THEME[i], S16, gap=2, v=110)
        t += BAR
    for i in range(8):                      # the bridge: tune over chords
        bass(s, t, PROG2[i % 4])
        arp(s, t, PROG2[i % 4])
        s.steps(0, t, BRIDGE[i], S16, gap=2, v=110)
        t += BAR
    s.tempo(t, 120)                         # breakdown: slower, drums
    for i in range(4):
        drums(s, t, BREAK_DRUMS)
        s.note(1, t, BAR - 24, key(CHORDS[PROG[i % 4]][0]), 110)
        t += BAR
    s.tempo(t, 160)                         # the end: everything (4 voices)
    for rep in range(2):
        for i in range(8):
            bass(s, t, PROG[i % 4])
            arp(s, t, PROG[i % 4])
            drums(s, t, BEAT_FILL if i == 7 else BEAT)
            s.steps(0, t, THEME[i], S16, gap=2, v=110)
            t += BAR
    s.note(1, t, 2 * TPQ, key('E1'), 120)    # the last chord: E
    s.note(0, t, 2 * TPQ, key('E5'), 120)
    s.note(DRUM, t, 2 * TPQ, 49, 120)
    return s


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    chase().write(sys.argv[1])
