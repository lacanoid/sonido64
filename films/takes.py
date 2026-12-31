"""The takes: what is typed, and when (seconds of the C64's time).

  V:TEXT  type it (VICE's keybuf: \\x0d RETURN, \\x11 down, \\x1d right ...)
  scan:APP  orgel, harmonix: from here on the note keys are ours
  n:KEYS  these note keys held, the others let go   poke:ADDR BYTES
  io:ADDR BYTES  the same to the chips   disk:NAME  another disk     w1 w0  warp on, off     rec stop end"""

CLI = [(4, 'V:LOAD"CLI",8\\x0d'), (12, 'V:RUN\\x0d')]


def app(command, *events):
    """command started from CLI in warp; then the events, their times from 0"""
    return CLI + [(24, 'V:' + command + '\\x0d')] + [(48 + t, w) for t, w in events]


def prg(name, *events):
    """the same from BASIC, for a disk without CLI"""
    return [(4, 'V:LOAD"' + name + '",8\\x0d'), (12, 'V:RUN\\x0d')] + [(30 + t, w) for t, w in events]


# the disk, the SIDs, further options of VICE
MACHINE = {'HA': ('sonido64', 2), 'HC': ('sonido64', 4, ['-residsamp', '1']), 'LQ': ('lessons', 1), 'LE': ('lessons', 1), 'SU': ('freeze', 1), 'LD': ('lang2', 1), 'AJ': ('lang2', 1),
           'LS': ('sonido64', 4, ['-residsamp', '1']), 'PR': ('lang2', 1), 'SN': ('lang2', 1), 'MA': ('lang2', 1), 'LO': ('lang2', 1),
           'CB': ('lang1', 1), 'BB': ('bas', 1), 'KI': ('main', 1, ['-cartcrt', 'DISKS/kick64.crt']),
           'PL': ('sonido64', 1, ['-drive10type', '0', '-trapdevice10', '-busdevice10', '-10', 'DISKS/install.d2m'])}

TAKES = {
    'OR': app('ORGEL', (0, 'scan:orgel'), (1, 'w0'), (2, 'rec'),
              (3, 'n:Q'), (3.4, 'n:E'), (3.8, 'n:T'), (4.2, 'n:U'), (5, 'n:Y'), (5.4, 'n:T'), (5.8, 'n:E'),
              (6.6, 'n:W'), (7, 'n:R'), (7.4, 'n:Y'), (7.8, 'n:T'), (8.8, 'n:'),
              (9.2, 'n:QET'), (10.6, 'n:QE'), (10.7, 'n:QEY'), (12, 'n:QY'), (12.1, 'n:QRY'), (13.4, 'n:'), (13.5, 'n:WTU'),
              (14.8, 'n:'), (14.9, 'n:QET'), (17, 'n:'), (18, 'end')),
    'OB': app('ORGEL BERLIN.ORG64', (1, 'w0'), (2, 'rec'), (3, 'V: '), (20, 'end')),
    'HA': app('HARMONIX', (0, 'scan:harmonix'), (1, 'V:\\x0d'), (3, 'V:' + ('\\x91' * 8 + '\\x1d') * 16),
              (22, 'w0'), (23, 'rec'), (25, 'V:' + '\\x11' * 8), (26.2, 'n:C'),
              (28, 'V:\\x1d' + '\\x11' * 6), (29, 'n:'), (29.1, 'n:C'), (31, 'V:\\x1d' + '\\x11' * 5), (31.9, 'n:'), (32, 'n:C'),
              (34, 'V:\\x1d' + '\\x11' * 5), (34.9, 'n:'), (35, 'n:C'), (37, 'V:\\x1d' + '\\x11' * 5), (37.9, 'n:'), (38, 'n:C'),
              (41, 'n:'), (43, 'end')),
    'HC': app('HARMONIX CRYSTAL.HAR64', (1, 'w0'), (2, 'rec'), (3, 'V: '), (22, 'end')),
    'DR': app('DRUM LATIN.DRM64', (1, 'w0'), (2, 'rec'), (3, 'V: '), (18, 'end')),
    'MP': app('MIDIPLAY PRELUDE.MID', (8, 'w0'), (9, 'rec'), (30, 'end')),
    'KL': app('KLING GAME.SN64', (1, 'w0'), (2, 'rec'), (4, 'V:\\x86\\x86\\x86'), (5, 'V: '), (7, 'V:\\x86\\x86'), (7.6, 'V: '),
              (9.6, 'V:' + '\\x86' * 8), (10.8, 'V: '), (12.8, 'V:\\x86\\x86\\x86'), (13.4, 'V: '), (17, 'end')),
    'DE': app('DESK', (1, 'w0'), (2, 'rec'), (3.5, 'V:2'), (5.5, 'V:3'), (7.5, 'V:4'), (9.5, 'V:1'), (12, 'end')),
    'LE': [(4, 'V:LOAD"CARDS.R64",8\\x0d'), (12, 'V:RUN\\x0d'), (36, 'w0'), (36.5, 'rec'), (40, 'V:\\x0d'), (50, 'end')],
    # PITCH's first question (its 14th card), answered
    'LQ': [(4, 'V:LOAD"CARDS.R64",8\\x0d'), (12, 'V:RUN\\x0d'), (36, 'V:1'), (56, 'V:' + '\\x3e' * 13), (74, 'w0'), (75, 'rec'),
           (76, 'V: '), (79, 'V:2'), (85, 'end')],
    # Bench: ORGEL started; a song opened (MUSIC, its third file), quit with C= + Q
    'BN': [(4, 'V:LOAD"UBENCH",8\\x0d'), (14, 'V:RUN\\x0d'), (40, 'w0'), (41, 'rec'), (42.5, 'V:' + '\\x11' * 5),
           (44.5, 'V:\\x0d'), (46, 'w1'), (72, 'w0'), (77, 'end')],
    'BS': [(4, 'V:LOAD"UBENCH",8\\x0d'), (14, 'V:RUN\\x0d'), (40, 'V:' + '\\x11' * 15), (44, 'w0'), (45, 'rec'), (46, 'V:\\x0d'),
           (48, 'V:\\x11\\x11\\x11'), (50, 'V:\\x0d'), (51.5, 'w1'), (80, 'w0'), (84, 'V:\\xab'), (85, 'w1'), (100, 'w0'), (104, 'end')],
    'SU': CLI + [(24, 'V:XDOS64\\x0d'), (40, 'V:ORGEL BERLIN.ORG64\\x0d'), (66, 'poke:02A8 00'), (67, 'w0'), (68, 'rec'),
                 (69, 'V: '), (77, 'nmi'), (87, 'V:TASKS\\x0d'), (100, 'V:\\x0d'), (112, 'end')],
    'LG': app('LANGUAGES', (1, 'w0'), (2, 'rec'), (8, 'end')),
    # LANDER looks at the keyboard's wires: SPACE held is line 4 of port B pulled low by the port itself
    'LD': prg('LANDER.R64', (6, 'w0'), (7, 'rec'), (8.4, 'io:DC01 00'), (8.5, 'io:DC03 10'), (8.8, 'io:DC03 00'),
              *[(10.6 + i * 1.1 + d, 'io:DC03 ' + v) for i in range(7) for d, v in ((0, '10'), (.55, '00'))], (19, 'end')),
    'AJ': prg('ALJABR.R64', (6, 'V:A'), (8, 'w0'), (9, 'rec'), (10, 'V:SIN(X)*X^2\\x0d'), (15, 'V:D'), (22, 'end')),
    # What is new in 0.86
    'DP': app('DRUM CLUB.DRM64', (1, 'w0'), (2, 'rec'), (3, 'V: '), (12, 'V:b'), (16, 'V:b'), (20, 'V:a'), (25, 'end')),
    'LS': app('LISSAJOUS', (2, 'w0'), (3, 'rec'), (19, 'end')),
    # a click: the mouse's button is line 4 of port B, pulled low by the port itself; the pointer moved by its variables
    'BA': app('BALLS', (1, 'V:c'), (1.6, 'set:balls mx_old 40'), (2, 'io:DC01 00'), (2.1, 'set:balls pos 60 00 98 00'), (3, 'w0'), (3.5, 'rec'),
              (5, 'io:DC03 10'), (6.6, 'io:DC03 00'), (8.2, 'set:balls pos D8 00 A0 00'), (8.6, 'io:DC03 10'),
              (10.6, 'io:DC03 00'), (12.4, 'set:balls pos A0 00 80 00'), (12.8, 'io:DC03 10'), (18.5, 'io:DC03 00'),
              (20.5, 'end')),
    'CF': app('ALARMCLOCK', (.5, 'io:DC0B 10'), (.6, 'io:DC0A 25'), (.7, 'io:DC09 10'), (.8, 'io:DC08 00'), (1, 'V:3'), (3, 'w0'), (4, 'rec'), (6, 'V:4'), (8, 'V:5'), (10, 'V:6'), (12.5, 'end')),
    'PR': app('PROLOG', (4, 'V:LOAD"FAMILY"\\x0d'), (12, 'V:LIST 180-240\\x0d'), (15, 'w0'), (16, 'rec'), (16.5, 'V:\\x0d'), (17.2, 'V:GRANDPARENT(ANA, \\xd7HO).\\x0d'),
              (21.5, 'V:;'), (23, 'V:;'), (26, 'end')),
    'SN': app('SNOBOL', (4, 'V:LOAD"HELLO"\\x0d'), (10, 'V:LIST\\x0d'), (16, 'w0'), (17, 'rec'), (18, 'V:\\x0dRUN\\x0d'),
              (21, 'V:ADA LOVELACE\\x0d'), (26, 'end')),
    'MA': app('MASM64', (4, 'V:LOAD"RASTER"\\x0d'), (10, 'V:LIST-200\\x0d'), (17, 'w0'), (18, 'rec'), (19, 'V:\\x0dRUN\\x0d'), (27, 'end')),
    'BB': [(4, 'V:LOAD"BBALLS",8\\x0d'), (12, 'V:LIST-90\\x0d'), (15, 'w0'), (16, 'rec'), (17, 'V:RUN\\x0d'), (28, 'end')],
    'CB': app('CBASIC', (4, 'V:LOAD"BALLS"\\x0d'), (12, 'V:LIST-90\\x0d'), (17, 'w0'), (18, 'rec'), (19, 'V:\\x0dRUN\\x0d'), (32, 'end')),
    'LO': app('LOGO', (4, 'V:LOAD "DEMOS\\x0d'), (16, 'w0'), (17, 'rec'), (18, 'V:DEMO\\x0d'), (44, 'end')),
    'KI': [(.5, 'w0'), (.6, 'rec'), (2, 'V:x'), (7, 'V:8'), (14, 'end')],
    'IN': app('INSTALLER', (4, 'w0'), (5, 'rec'), (8, 'V:\\x0d'), (18, 'end')),
    # DESK from Bench, by its key
    'DB': [(4, 'V:LOAD"UBENCH",8\\x0d'), (14, 'V:RUN\\x0d'), (40, 'w0'), (41, 'rec'), (43, 'V:d'), (43.6, 'w1'), (85, 'w0'),
           (87, 'V:2'), (89, 'V:3'), (91, 'V:4'), (93, 'V:1'), (95, 'end')],
    # an installed run64 on drive 10 (a CMD partition: VICE has no Ultimate): short names in CLI
    'PL': [(4, 'V:OPEN15,10,15,"CP1":CLOSE15\\x0d'), (8, 'V:LOAD"BOOT64",10\\x0d'), (13, 'V:RUN\\x0d'), (190, 'V:c'),
           (260, 'w0'), (261, 'rec'), (262, 'V:DIR GAM:\\x0d'), (266.5, 'V:CD DEM:\\x0d'), (269, 'V:DIR\\x0d'),
           (274, 'V:RUN GAM:BALLS\\x0d'), (276, 'w1'), (294.5, 'w0'), (303, 'end')],
    # for the first and the last screen: a picture and a tune
    'LI': app('LISSAJOUS', (2, 'w0'), (3, 'rec'), (18, 'end')),
    'TU': app('HARMONIX COMET.HAR64', (1, 'w0'), (2, 'rec'), (3, 'V: '), (22, 'end')),
}
