"""Turn the out-of-range branches the assembler reports into an inverse branch over a JMP."""
import re, sys, subprocess, os
D = os.path.dirname(os.path.abspath(__file__))
INV = dict(BEQ='BNE', BNE='BEQ', BCC='BCS', BCS='BCC', BMI='BPL', BPL='BMI', BVC='BVS', BVS='BVC')
FILES = ['apl1.asm', 'apl2.asm', 'apl3.asm', 'apl4.asm']
n = max([0] + [int(x) for f in FILES for x in re.findall(r'lb_(\d+)', open(os.path.join(D, f)).read())])
for it in range(10):
    r = subprocess.run([sys.executable, 'abuild.py'], cwd=D, capture_output=True, text=True)
    errs = re.findall(r'\((B[A-Z][A-Z]) (\w+)\): branch out of range', r.stdout + r.stderr)
    if not errs:
        print(r.stdout[-300:], r.stderr[-1500:])
        break
    for mn, tg in set(errs):
        for f in FILES:
            p = os.path.join(D, f)
            s = open(p).read()
            pat = re.compile(r'^(\w+:)?([ \t]+)%s %s[ \t]*(;.*)?$' % (mn, tg), re.M)
            def sub(m):
                global n
                n += 1
                lab = m.group(1) or ''
                pad = ' ' * max(1, 8 - len(lab)) if lab else m.group(2)
                return '%s%s%s lb_%d\n        JMP %s\nlb_%d:' % (lab, pad, INV[mn], n, tg, n)
            s2 = pat.sub(sub, s)
            if s2 != s:
                open(p, 'w').write(s2)
print('fixed', n)
