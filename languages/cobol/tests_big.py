"""COBOL's big numbers (0.26) against Python's integers: random pictures,
values and operations. tests_big.py [SEED [PROGRAMS]]"""
import sys, random
from ctest import run
HEAD = "IDENTIFICATION DIVISION.\nPROGRAM-ID. T.\nDATA DIVISION.\nWORKING-STORAGE SECTION.\n"
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 1
progs = int(sys.argv[2]) if len(sys.argv) > 2 else 12
R = random.Random(seed)
def lit(v, d):
    s = str(abs(v)).rjust(d + 1, '0')
    return ('-' if v < 0 else '') + (s[:-d] + '.' + s[-d:] if d else s)
def cut(v, d, rd, n):                   # v / 10**d stored in S9(n)V9(rd)
    m = abs(v)
    m = m * 10 ** (rd - d) if rd >= d else m // 10 ** (d - rd)
    m %= 10 ** (n + rd)
    return -m if v < 0 else m
def show(v, n):
    return ('-' if v < 0 else ' ') + str(abs(v)).rjust(n, '0')
bad = done = 0
for p in range(progs):
    data, code, want = [], [], []
    for k in range(7):
        a, b = R.randint(1, 30), R.randint(1, 30)
        da, db = R.randint(0, min(4, a - 1)), R.randint(0, min(4, b - 1))
        x = R.randint(0, 10 ** R.randint(1, a) - 1) * R.choice((1, -1))
        y = R.randint(0, 10 ** R.randint(1, b) - 1) * R.choice((1, -1))
        op = R.choice('+-*/<R')
        n, rd = R.randint(10, 32), R.randint(0, 4)
        if op == '*' and len(str(abs(x))) + len(str(abs(y))) > 34: op = '+'
        if op in '/R' and y == 0: y = 7
        for nm, v, w, d in (('A', x, a, da), ('B', y, b, db)):
            data.append('01 %s%d PIC S9(%d)%s VALUE %s.' % (nm, k, w - d, 'V9(%d)' % d if d else '', lit(v, d)))
        data.append('01 C%d PIC S9(%d)%s.' % (k, n, 'V9(%d)' % rd if rd else ''))
        if op == '<':
            code.append('IF A%d < B%d DISPLAY "L" ELSE IF A%d = B%d DISPLAY "E" ELSE DISPLAY "G".' % (k, k, k, k))
            l, r = x * 10 ** db, y * 10 ** da
            want.append(('L' if l < r else 'E' if l == r else 'G', op, x, da, y, db)); continue
        if op == '/':
            rd = min(rd, 4)
            q = abs(x) * 10 ** (db + 4) // (abs(y) * 10 ** da)
            q = -q if (x < 0) != (y < 0) else q
            v, d = q, 4
        elif op == 'R':
            data.pop(); data.append('01 C%d PIC S9(32).' % k); n, rd = 32, 0
            x2, y2 = x, y
            if da or db: op = '-'
            else:
                code.append('DIVIDE A%d BY B%d GIVING C%d REMAINDER C%d. DISPLAY C%d "|".' % (k, k, k, k, k))
                m = abs(x) % abs(y); m = -m if x < 0 else m
                want.append((show(m, 32) + '|', op, x, da, y, db)); continue
        if op in '+-*':
            v, d = ((x * y, da + db) if op == '*' else
                    (x * 10 ** db + (y if op == '+' else -y) * 10 ** da, da + db))
        code.append('COMPUTE C%d = A%d %s B%d. DISPLAY C%d "|".' % (k, k, op, k, k))
        want.append((show(cut(v, d, rd, n), n + rd) + '|', op, x, da, y, db, n, rd))
    out, c = run(HEAD + '\n'.join(data) + '\nPROCEDURE DIVISION.\n' + '\n'.join(code) + '\nSTOP RUN.', max_steps=60_000_000)
    got = [l for l in out.split('\n') if l.strip()]
    for i, w in enumerate(want):
        g = got[i] if i < len(got) else '(none)'
        done += 1
        if g.strip() != w[0].strip():
            bad += 1
            if bad < 9: print('DIFFERS', w[1:], '\n  want', w[0], '\n  got ', g)
print('seed %d: %d compared, FAILURES: %d' % (seed, done, bad))
