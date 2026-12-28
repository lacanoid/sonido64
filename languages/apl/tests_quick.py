#!/usr/bin/env python3
"""The quick way (apl5.asm) against the evaluator proper: random whole-number
expressions, in a function (quick) and typed with the values in their places
(never quick): the same answers. tests_quick.py [N [SEED]]"""
import random, re, sys
import atest, sim, abuild
from atest import enc

VALS = ['0', '1', '2', '3', '7', '9', '10', '40', '81', '100', '255', '256', '300', '1000', '30000', '32767', '¯1', '¯7', '¯300']
OPS = '+-×÷⌈⌊|=≠<≤>≥∧∨,'
MON = ['-', '⌊', '⌈', '|', '+', '⌊', '~']

def expr(r, d, comma):
    """an expression, right to left; the names W A G"""
    def opd(k):
        if k and r.random() < .35:
            return '(' + expr(r, k - 1, comma and r.random() < .3) + ')'
        return r.choice(['⍵', '⍵', '⍺', 'G', r.choice(VALS), r.choice(VALS)])
    e = opd(d)
    for _ in range(r.randrange(1, 4)):
        if r.random() < .25:
            e = r.choice(MON) + e
            continue
        o = r.choice(OPS[:-1] if not comma or r.random() < .7 else ',')
        e = ('⌊' if o == '÷' and r.random() < .8 else '') + opd(d) + o + e
    return e

def session(lines, steps=400_000_000):
    c = sim.C64([enc(l) for l in lines] + [')OFF'], max_steps=steps)
    data = open('apl.r64', 'rb').read()
    c.load_prg(data)
    return c.run(sim.sys_address(data))

def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 300
    r = random.Random(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
    cases = []
    while len(cases) < n:
        e = expr(r, 2, r.random() < .3)
        a, w, g = r.choice(VALS), r.choice(VALS), r.choice(VALS)
        form = r.choice(['%s', '%s', 'Z←%s ⋄ Z', '0=0:%s ⋄ 9', '(⍺-⍺):5 ⋄ %s'])
        s = re.sub('⍵', '(%s)' % w, re.sub('⍺', '(%s)' % a, e)).replace('G', '(%s)' % g)
        if len(s) < 70 and len(form % e) < 60:
            cases.append((a, w, g, form % e, s))
    bad = errs = 0
    for k in range(0, n, 25):
        part = cases[k:k + 25]
        lines = []
        for a, w, g, f, s in part:
            lines += ['G←' + g, '%s {%s} %s' % (a, f, w), "'##'", s, "'##'"]
        t = session(lines)
        for i, c in enumerate(part):
            q, s = (t.split("'##'\n##\n")[2 * i + j] for j in (0, 1))
            q = q.split('} ' + c[1] + '\n', 1)[-1]; s = s.split(c[4] + '\n', 1)[-1]
            q, s = (re.sub(r'\n[^\n]*\n *\^.*', '', x, flags=re.S).strip(' \n') for x in (q, s))
            errs += 'ERROR' in s
            if '-v' in sys.argv:
                print(c, repr(q[:60]), repr(s[:60]))
            if q.split('\n')[0] != s.split('\n')[0]:
                bad += 1
                if bad < 12:
                    print('DIFFERENT:', c, repr(q[:80]), repr(s[:80]))
    print('%d expressions (%d with errors), %d different' % (n, errs, bad))
    return bad

if __name__ == '__main__':
    sys.exit(1 if main() else 0)
