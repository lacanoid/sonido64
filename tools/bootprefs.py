#!/usr/bin/env python3
"""A copy of run64's boot sector with our tiny preferences in it.

    python3 tools/bootprefs.py IN OUT SHELL [PREFS]

The 8 bytes at BB_MARK ($1A, common/prefs.inc): "P", then KEEP_MARK+1 ..
KEEP_PREFS as RUN64 fills them when KEEP has none (cmds/run64.s): drive
8, the colours of run64's sector (bytes 18-20), the pointer red (BT_PTR),
TURBO AUTO (BT_PREFS); and K2_SHELL: 0 Bench, 1 imon, 2 CLI, 3 DESK
(4 CARDS: KEEP_DRIVE's bit 7);
or a program's name, at most 12 letters (CHECKLIST.R*): 5, and the name at
$F0 (BB_SHELL), so any program can be a disk's shell. RUN64
takes them at every boot (bb_take), so the disk starts that shell.
PREFS: the KEEP_PREFS byte instead (KP_ bits, common/prefs.inc): the plain
disk's 8, KP_NOCORE with TURBO OFF (no xdos64 there, no turbo on a C64).
"""
import sys
src, out, shell = sys.argv[1], sys.argv[2], sys.argv[3]
own = '' if shell.isdigit() else shell
shell = 5 if own else int(shell)
s = bytearray(open(src, 'rb').read())
assert s[0:3] == b'CBM' and s[7:12] == b'RUN64', 'not run64\'s boot sector'
assert s[0x1A:0x22] == bytes(8), 'the preferences place is not free'
bg, fg, border = s[18] & 15, s[19] & 15, s[20] & 15
BT_PTR = 2
BT_PREFS = int(sys.argv[4]) if len(sys.argv) > 4 else 1
s[0x1A:0x22] = bytes([ord('P'), 0, 0, 128 if shell > 3 else 0, shell & 3,
                      border << 4 | bg, fg << 4 | BT_PTR, BT_PREFS])
assert s[0xF0:0xFD] == bytes(13) and len(own) <= 12, 'the shell\'s name'
s[0xF0:0xF0 + len(own)] = own.encode('ascii')
open(out, 'wb').write(s)
