#!/usr/bin/env python3
"""calprg.py CALC_TAB CALC_LBL LISTING OUT.CAL

Makes a CALC program file (NAME.CAL, docs/CALC.md) from a listing: one
step a line, `;` starts a comment. A step is an action's name as in
cmds/calc_tab.inc without its A_ (ENTER, MUL, SQRT, XLEY, DSE, RTN ...;
a digit 0-9 A-F, `.` for the point), then its argument if it takes one:
    STO 1   STO + 1   RCL * .3   RCL I   STO (i)     (a register)
    LBL A   GTO 1     GSB I                          (a label 0-9 A-F, I)
    FIX 4   SF 4      F? 4                           (a digit)
Lines starting with # set the modes the file is loaded in:
    #FLOAT #INTEGER  #DEG #RAD #GRAD  #FIX n #SCI n #ENG n
    #HEX #DEC #OCT #BIN  #WSIZE n  #2S #1S #UNS
The state's layout (where each field is) comes from CALC's label file,
the actions' numbers from calc_tab.inc (their order).
"""
import re, sys

tab, lbl, src, out = sys.argv[1:5]

acts, kinds = {}, {}
for line in open(tab):
    m = re.match(r'\s*action\s+A_(\w+),\s*(?:\{[^}]*\}|"[^"]*"),\s*\w+,\s*(.*)', line)
    if m:
        n = len(acts)
        acts[m.group(1).upper()] = n
        fl = m.group(2)
        kinds[n] = next((k for k in ('AK_REG', 'AK_LBL', 'AK_DIG', 'AK_GTO') if k in fl), None)

labels = {}
for line in open(lbl):
    _, addr, name = line.split()
    labels[name.lstrip('.')] = int(addr, 16)
base = labels['st_begin']
def off(name): return labels[name] - base
hdr = off('prog')
state = bytearray(hdr)
state[0:4] = b'CAL1'
st = dict(imode=0, angm=0, dmode=0, ddig=4, ibase=0, wsize=16, cmode=0, lift=1)

def fail(msg):
    sys.exit(f'{src}:{ln}: {msg}')

def reg(a):
    op = 0
    if a and a[0] in '+-*/':
        op = '+-*/'.index(a[0]) + 1
        a = a[1:].strip()
    if a.upper() == 'I': r = 20
    elif a.lower() == '(i)': r = 21
    elif re.fullmatch(r'\.\d', a): r = 10 + int(a[1])
    elif re.fullmatch(r'\d', a): r = int(a)
    else: fail(f'not a register: {a}')
    return op << 5 | r

def label(a, gto):
    a = a.upper()
    if a == 'I' and gto: return 16
    if re.fullmatch(r'[0-9A-F]', a): return int(a, 16)
    fail(f'not a label: {a}')

steps = []
for ln, line in enumerate(open(src), 1):
    line = line.split(';')[0].strip()
    if not line:
        continue
    if line.startswith('#'):
        w = line[1:].split()
        k, v = w[0].upper(), (int(w[1]) if len(w) > 1 else 0)
        sets = {'FLOAT': ('imode', 0), 'INTEGER': ('imode', 1), 'DEG': ('angm', 0),
                'RAD': ('angm', 1), 'GRAD': ('angm', 2), 'HEX': ('ibase', 0),
                'DEC': ('ibase', 1), 'OCT': ('ibase', 2), 'BIN': ('ibase', 3),
                '2S': ('cmode', 0), '1S': ('cmode', 1), 'UNS': ('cmode', 2)}
        if k in sets: st[sets[k][0]] = sets[k][1]
        elif k in ('FIX', 'SCI', 'ENG'): st['dmode'] = ('FIX', 'SCI', 'ENG').index(k); st['ddig'] = v
        elif k == 'WSIZE': st['wsize'] = v
        else: fail(f'no such mode: {k}')
        continue
    name, _, a = line.partition(' ')
    a = a.strip()
    name = name.upper()
    if re.fullmatch(r'[0-9A-F]', name): name = 'D' + name
    name = {'.': 'DOT', 'F?': 'FQ', 'R/S': 'RS'}.get(name, name)
    if name not in acts:
        fail(f'no such action: {name}')
    n = acts[name]
    k = kinds[n]
    if k is None:
        if a: fail(f'{name} takes no argument')
        arg = 0
    elif not a: fail(f'{name} needs an argument')
    elif k == 'AK_REG': arg = reg(a)
    elif k in ('AK_LBL', 'AK_GTO'): arg = label(a, name != 'LBL')
    else:
        if not re.fullmatch(r'\d', a): fail(f'not a digit: {a}')
        arg = int(a)
    steps += [n, arg]

for f, v in st.items():
    state[off(f)] = v
plen = len(steps) // 2
state[off('plen'):off('plen') + 2] = plen.to_bytes(2, 'little')
open(out, 'wb').write(base.to_bytes(2, 'little') + state + bytes(steps))
