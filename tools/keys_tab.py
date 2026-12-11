#!/usr/bin/env python3
"""keys_tab.py: cmds/keys_tab.inc, KEYS's keyboard.

The C64's keys as KEYS draws them: each with its place in the keyboard
matrix (column x 8 + row, as the KERNAL's tables count: KBD_NORM ...),
its column and row on the screen, its width, and for the keys that are
not one character a label (plain and with SHIFT) and a name for the
status line. A key one character wide takes its label from the KERNAL's
table for the modifiers held. Labels and names are stored as KEYS puts
them on the screen: reversed screen codes (the ROM font).
"""
import os

TOP = 7          # the screen row of the keyboard's first row of keys
PITCH = 2        # rows between rows of keys

# (matrix, column, row of keys, width, label, shifted label, name)
K = []
def key(m, x, r, w=1, lab=None, slab=None, name=None):
    K.append((m, x, r, w, lab, slab if slab is not None else lab, name))

# row 0: <- 1 2 3 4 5 6 7 8 9 0 + - pound HOME DEL  F1
for i, m in enumerate([57, 56, 59, 8, 11, 16, 19, 24, 27, 32, 35, 40, 43, 48]):
    key(m, 1 + 2 * i, 0)
key(51, 29, 0, 3, 'HOM', 'CLR', 'CLR/HOME')
key(0, 33, 0, 3, 'DEL', 'INS', 'INST/DEL')
key(4, 37, 0, 2, 'F1', 'F2', 'F1/F2')
# row 1: CTRL Q W E R T Y U I O P @ * ^ RESTORE  F3
key(58, 1, 1, 2, 'CT', None, 'CTRL')
for i, m in enumerate([62, 9, 14, 17, 22, 25, 30, 33, 38, 41, 46, 49, 54]):
    key(m, 4 + 2 * i, 1)
key(0xFF, 30, 1, 4, 'REST', None, 'RESTORE')
key(5, 37, 1, 2, 'F3', 'F4', 'F3/F4')
# row 2: RUN/STOP SHIFT-LOCK A S D F G H J K L : ; = RETURN  F5
key(63, 0, 2, 2, 'RS', None, 'RUN/STOP')
key(15, 3, 2, 2, 'SL', None, 'SHIFT LOCK')
for i, m in enumerate([10, 13, 18, 21, 26, 29, 34, 37, 42, 45, 50, 53]):
    key(m, 6 + 2 * i, 2)
key(1, 30, 2, 6, 'RETURN', None, 'RETURN')
key(6, 37, 2, 2, 'F5', 'F6', 'F5/F6')
# row 3: C= SHIFT Z X C V B N M , . / SHIFT DOWN RIGHT  F7
key(61, 0, 3, 2, 'C=', None, 'COMMODORE')
key(15, 3, 3, 3, 'SHF', None, 'LEFT SHIFT')
for i, m in enumerate([12, 23, 20, 31, 28, 39, 36, 47, 44, 55]):
    key(m, 7 + 2 * i, 3)
key(52, 27, 3, 3, 'SHF', None, 'RIGHT SHIFT')
key(7, 31, 3, 2, 'DN', 'UP', 'CRSR DOWN/UP')
key(2, 34, 3, 2, 'RT', 'LF', 'CRSR RIGHT/LEFT')
key(3, 37, 3, 2, 'F7', 'F8', 'F7/F8')
# row 4: SPACE
key(60, 9, 4, 19, '', None, 'SPACE')

def scr(s):
    """ASCII to reversed screen codes (the ROM's upper case set)."""
    out = []
    for c in s:
        o = ord(c)
        if 0x40 <= o < 0x60:
            o -= 0x40
        out.append(o | 0x80)
    return out

labs, names = [], []
def pool(p, s):
    if s is None:
        return 0xFF
    off = len(p)
    p.extend(scr(s) + [0])
    return off

rows = {k: [] for k in ('idx', 'x', 'y', 'w', 'lab', 'slab', 'nm')}
for m, x, r, w, lab, slab, name in K:
    assert x + w <= 40
    rows['idx'].append(m)
    rows['x'].append(x)
    rows['y'].append(TOP + PITCH * r)
    rows['w'].append(w)
    rows['lab'].append(pool(labs, lab) if lab is not None else 0xFF)
    rows['slab'].append(pool(labs, slab) if slab is not None else 0xFF)
    rows['nm'].append(pool(names, name))
assert len(labs) < 256 and len(names) < 256

def hexes(v):
    return ', '.join('$%02X' % b for b in v)

lines = ['; made by tools/keys_tab.py: do not edit',
         'NKEYS = %d' % len(K),
         'KB_TOP = %d' % TOP,
         'KB_ROWS = 5',
         'KB_PITCH = %d' % PITCH]
for name, v in rows.items():
    for i in range(0, len(v), 16):
        lines.append(('%-8s' % ('k_' + name + ':') if i == 0 else ' ' * 8) + '.byte ' + hexes(v[i:i + 16]))
for nm, p in (('lab_pool', labs), ('nm_pool', names)):
    for i in range(0, len(p), 16):
        lines.append(('%-10s' % (nm + ':') if i == 0 else ' ' * 10) + '.byte ' + hexes(p[i:i + 16]))

out = os.path.join(os.path.dirname(__file__), '..', 'cmds', 'keys_tab.inc')
open(out, 'w').write('\n'.join(lines) + '\n')
