#!/usr/bin/env python3
"""speedknown.py OUT.inc: what ISHOWSPEED need not measure again.

For each setup already measured (the drive's kind, the stock KERNAL or
JiffyDOS, an Ultimate or not), the tests whose figures we have, as a
table ISHOWSPEED includes (cmds/ishowspeed.s, set_checks): at the start
it checks only the tests not known for the setup it finds, and shows the
known figure grey on the others' rows. Nothing is read at run time.

The figures: tools/speedchart.py's CFG (LOAD, CHRIN, READ SEQ, SAVE,
WRITE SEQ, bytes a second) and MORE below (the other tests, from
docs/SPEED.md's VICE table). A setup measured anew: its figures into
speedchart.py's CFG (or MORE), then make.
"""
import os, sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
import speedchart                                          # noqa: E402

# ISHOWSPEED's tests, in its order (T_DFULL ... T_CPU)
TESTS = ['DIR FULL', 'DIR NONE', 'DIR ONE', 'OPEN FIRST', 'OPEN LAST',
         'SAVE', 'LOAD', 'READ PRG', 'WRITE SEQ', 'READ SEQ', 'WRITE USR',
         'READ USR', 'READ SEQ TOD', 'READ SEQ BLANK', 'READ SEQ BARE',
         'WRITE SEQ BARE', 'SAVE @0:', 'LOAD FOLDER', 'LOAD IMAGE',
         'OPEN FOLDER', 'OPEN IMAGE', 'FIND DIR', 'FIND OPEN', 'PATCH', 'REWRITE',
         'REU FETCH', 'REU STASH', 'CPU COPY',
         'ULT WRITE', 'ULT OPEN', 'ULT READ', 'ULT READ TURBO', 'ULT TO REU',
         'DIRECT LOAD', 'DIRECT LOAD*50', 'LOAD*50 TURBO', 'DIRECT SAVE', 'SAVE OVER IT',
         'DIRECT FOLDER', 'DIRECT IMAGE', 'DIRECT P*', 'DIRECT $', 'DIRECT NO FILE',
         'DIRECT TO D800', 'DIRECT TO F100', 'DIRECT READ', 'READ ON FROM', 'DIRECT WRITE',
         'NET CONNECT', 'NET THERE+BACK', 'NET 1 KB', 'NET READ 256',
         'NET READ 512', 'NET READ 880', 'NET READ TURBO', 'NET SEND']

# those with figures: the table's columns (known_of leaves out the others)
GAP = TESTS.index('LOAD FOLDER'), TESTS.index('REU FETCH'), TESTS.index('ULT WRITE')
KNOWN = TESTS[:GAP[0]] + TESTS[GAP[1]:GAP[2]]

# the drive's kind as ISHOWSPEED tells it (K_... in ishowspeed.s)
KIND = {'1541': 1, '1571': 2, '1581': 3, 'sd2iec': 4, 'udos': 5}
JIFFY, ULT = 8, 16

# speedchart.py's setups: name -> (kind, JiffyDOS, an Ultimate)
SETUP = {
    '1541 stock (VICE)': ('1541', 0, 0),
    '1581 stock (VICE)': ('1581', 0, 0),
    '1541 stock (U64)': ('1541', 0, 1),
    'sd2iec stock (U64)': ('sd2iec', 0, 1),
    '1541 JiffyDOS (U64)': ('1541', 1, 1),
    '1581 JiffyDOS (U64)': ('1581', 1, 1),
    'sd2iec JiffyDOS (U64)': ('sd2iec', 1, 1),
    # 'host folder (VICE)': the drive says "?": no kind, never known
}
CHART = ['LOAD', 'READ PRG', 'READ SEQ', 'SAVE', 'WRITE SEQ']   # CFG's order

# the rest, from docs/SPEED.md (VICE 3.8, true drive, stock ROMs,
# 2026-12-12): ('R', bytes a second) or ('T', seconds)
MORE = {
    '1541 stock (VICE)': {
        'DIR FULL': ('T', 3.6), 'DIR NONE': ('T', 1.3), 'DIR ONE': ('T', 1.4),
        'OPEN FIRST': ('T', 0.48), 'OPEN LAST': ('T', 1.58),
        'WRITE USR': ('R', 318), 'READ USR': ('R', 380), 'SAVE @0:': ('R', 288),
        'REU FETCH': ('T', 0.071), 'REU STASH': ('T', 0.071), 'CPU COPY': ('T', 0.25)},
    '1581 stock (VICE)': {
        'DIR FULL': ('T', 3.9), 'DIR NONE': ('T', 0.20), 'DIR ONE': ('T', 0.27),
        'OPEN FIRST': ('T', 1.14), 'OPEN LAST': ('T', 0.82),
        'WRITE USR': ('R', 690), 'READ USR': ('R', 491), 'SAVE @0:': ('R', 630),
        'REU FETCH': ('T', 0.071), 'REU STASH': ('T', 0.071), 'CPU COPY': ('T', 0.25)},
}


def known():
    """{key: {test: text}}: the text 'R388' or 'T3.60'"""
    out = {}
    for name, vals, _c in speedchart.CFG:
        if name not in SETUP:
            continue
        kind, jf, ult = SETUP[name]
        key = KIND[kind] | (JIFFY if jf else 0) | (ULT if ult else 0)
        row = out.setdefault(key, {})
        for t, v in zip(CHART, vals):
            row[t] = f'R{v:g}'
        for t, (col, v) in MORE.get(name, {}).items():
            row[t] = f'R{v:g}' if col == 'R' else f'T{v:.2f}'
    return out


def main(path):
    rows = known()
    pool, at = [b'\0'], {}            # (0: none)
    for row in rows.values():
        for txt in row.values():
            if txt not in at:
                at[txt] = sum(len(p) for p in pool)
                pool.append(txt.encode() + b'\0')
    size = sum(len(p) for p in pool)
    assert size <= 256, f'sk_pool is {size} bytes: more than a byte can reach'
    # the rows with more than the chart's five first (SK_F of them), whole;
    # the others the five alone (SK_5 the first: they stand together)
    five = TESTS.index('SAVE')
    FIVE = TESTS[five:five + 5]
    assert sorted(FIVE) == sorted(CHART)
    full = [k for k in rows if set(rows[k]) - set(FIVE)]
    keys = full + [k for k in rows if k not in full]
    w = ['; made by tools/speedknown.py from tools/speedchart.py and its MORE:',
         '; what is known already, by setup (do not edit)',
         f'SK_NTESTS = {len(TESTS)}', 'SK_A = %d\nSK_B = %d\nSK_C = %d' % GAP,
         f'SK_F = {len(full)}', f'SK_5 = {five}', f'SK_N = {len(rows)}']
    w.append('sk_key: .byte ' + ', '.join(f'${k:02X}' for k in keys))
    w.append('sk_lo:  .byte ' + ', '.join(f'<sk_{i}' for i in range(len(keys))))
    w.append('sk_hi:  .byte ' + ', '.join(f'>sk_{i}' for i in range(len(keys))))
    for i, k in enumerate(keys):
        assert all(t in KNOWN for t in rows[k]), rows[k]
        w.append(f'sk_{i}:   .byte ' + ', '.join(str(at.get(rows[k].get(t), 0)) for t in (KNOWN if k in full else FIVE))
                 + f'   ; ${k:02X}')
    w.append('sk_pool:')
    for p in pool:
        s = p[:-1].decode()
        w.append(f'        .byte {"" if not s else chr(34) + s + chr(34) + ", "}0')
    open(path, 'w').write('\n'.join(w) + '\n')


if __name__ == '__main__':
    main(sys.argv[1])
