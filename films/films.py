"""The films: what is cut from which take, and what is said over it.

A scene is (take, from, to, lines, options): the seconds are the C64's, as in
takes.py. A line is a name in narration.txt, or (name, at): not before so many
seconds of the scene. Options: fast=n, that many times as fast (without the
C64's sound); vol, the C64's volume: .3 under the voices, 1 where the SID plays
alone (nobody speaks over a sound that matters)."""

RELEASE = "v0.86"               # the run64 in the films, for their names and texts

TITLES = {'introduction': 'Sound apps for your C64', 'whats-new': 'What is new in 0.86'}
ORDER = ['introduction', 'whats-new']

FILMS = {'introduction': [
    ('TU', 52, 58.6, ['i1'], {'vol': .5}),
    ('BN', 41.1, 42.4, ['i2'], {'fast': .25}),                  # Bench, still
    ('BN', 42.4, 46, ['i3']),                                   # ORGEL chosen
    ('BN', 72, 75),
    ('OR', 50.7, 61.4, [], {'vol': .55}),
    ('OR', 61.4, 65.9, ['i4'], {'vol': .15}),
    ('OB', 50.05, 50.9, ['i5'], {'fast': .2}),
    ('OB', 50.9, 63, [], {'vol': 2.6}),
    ('HA', 71.9, 73, ['i6'], {'fast': .16}),
    ('HA', 73, 90.4, [], {'vol': 2.8}),
    ('HC', 50.1, 50.9, ['i7'], {'fast': .11}),
    ('HC', 50.9, 65, [], {'vol': 2.6}),
    ('DR', 50.1, 50.9, ['i8'], {'fast': .2}),
    ('DR', 50.9, 61, [], {'vol': 2}),
    ('MP', 57.1, 63.6, ['i9']),
    ('MP', 63.6, 77.6, [], {'vol': 1.2}),
    ('KL', 50.2, 51.9, ['i10'], {'fast': .45}),
    ('KL', 51.9, 63.2, [], {'vol': 2.5}),
    ('LE', 36.6, 42.7, ['i11']),
    ('LQ', 75.1, 75.9, ['i12'], {'fast': .2}),
    ('LQ', 75.9, 81.5, [], {'vol': 1.2}),
    ('DE', 50.1, 60, ['i13'], {'fast': 1.6}),
    ('BS', 48.2, 55, ['i14']),                                # MUSIC, ACID.ORG64: ORGEL starts
    ('BS', 80, 82.5),
    ('BS', 101, 103),
    ('SU', 68.7, 77, [], {'vol': 2.4}),                         # CTRL + RESTORE at 77
    ('SU', 77, 81, ['i15']),
    ('SU', 87, 90),
    ('SU', 98.5, 107, [], {'vol': 2.4}),
    ('LG', 50.2, 56, ['i16']),
    ('LD', 39.4, 45, [], {'vol': 1}),
    ('AJ', 42, 48.5, ['i17']),
    ('TU', 60, 66.8, ['i18']),
    ('LI', 54, 59, ['i19'])],

    'whats-new': [
    ('TU', 56, 64.5, ['n1'], {'vol': .5}),
    ('DP', 50.1, 50.9, ['n2'], {'fast': .13}),
    ('DP', 50.9, 59.8, [], {'vol': 3.2}),
    ('DP', 59.8, 64, [('n3', .1)], {'vol': .4}),               # B at 60, 64; A at 68
    ('DP', 64, 73, [], {'vol': 3}),
    ('LS', 51.1, 56, ['n4'], {'vol': .25}),
    ('LS', 56, 67, [], {'vol': 1.1}),
    ('BA', 51.6, 52.8, ['n5'], {'fast': .18}),
    ('BA', 52.8, 68.4, [], {'vol': 3}),
    ('CF', 52.1, 60.5, ['n6']),
    ('DB', 41.4, 43.4, ['n7'], {'fast': .6}),                   # Bench, D; the line goes on over DESK
    ('DB', 86, 94.5, [], {'fast': 1.5}),
    ('PR', 65.7, 75, ['n8']),
    ('SN', 65.1, 74),
    ('LG', 50.2, 52.8, ['n9'], {'fast': .42}),
    ('MA', 66.1, 73),
    ('BB', 17.5, 27, ['n10']),
    ('CB', 66.1, 68),
    ('CB', 68, 78, [('n11', .5)]),
    ('LO', 65.1, 91, ['n12'], {'fast': 2}),
    ('KI', 1.4, 8, ['n13']),
    ('KI', 11, 14),
    ('IN', 53.2, 55.7, ['n14'], {'fast': .38}),
    ('PL', 261.8, 275.8, ['n16'], {'fast': 1.4}),
    ('PL', 296.8, 301, [], {'vol': .6}),
    ('LI', 53.5, 59, ['n15'])]}

ABOUT = {
    'introduction': (
        "run64 is a small system for the Commodore 64, full of programs that play its SID chip: a live instrument, "
        "a synthesizer of harmonics, a drum machine, a MIDI player, a sound effect editor and forty music lessons. "
        "All the music here is made by the C64.",
        [(0, 'What is run64?'), (2, 'ORGEL, the C64 as an instrument'), (8, 'HARMONIX, a synthesizer'),
         (12, 'DRUM, a drum machine'), (14, 'MIDIPLAY plays MIDI files'), (16, 'KLING, sound effects'),
         (18, 'Forty music lessons'), (21, 'DESK, Bench and songs'), (25, 'Freeze a program, go on later'),
         (29, 'Ten programming languages'), (32, 'Free, with all its source')]),
    'whats-new': (
        "What is new in version 0.86 of run64, a small system for the Commodore 64 made around its SID chip: a drum "
        "machine, demos that sing, new clocks, a desktop of icons, four new languages, LOGO's turtle, a boot cartridge, "
        "an installer that puts it all in one folder, and short names for your places.",
        [(0, 'New in 0.86'), (1, 'DRUM, a drum machine'), (5, 'LISSAJOUS and BALLS'), (9, 'New clocks, and a desktop'),
         (12, 'PROLOG, SNOBOL, an assembler'), (16, 'BASIC and CBASIC side by side'), (19, 'LOGO'),
         (20, 'The cartridge and the installer'), (23, 'Short names for places')]),
}
