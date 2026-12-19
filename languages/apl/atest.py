"""Run RUN64 APL in the simulator: APL's symbols typed and shown as Unicode."""
import sys, os
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
import sim
from sim import session
SYM = dict(zip('⍺⋄⍝⌊∊⍕∇⍉⍳∘⍞⎕|¯○⌽≠⍴⌈~↓÷⍵×↑⍬', range(0xC1, 0xDB)))
SYM.update({'∧': 0xB0, '∨': 0xB2, '≤': 0xB6, '≥': 0xA5, '⍋': 0xB8, '⍒': 0xAC, '{': 0xBF, '}': 0xAA,
            '⍎': 0xB1, '←': 0x5F, '\\': 0x5C})
BACK = {v: k for k, v in SYM.items()}
def enc(s):
    return ''.join(chr(SYM[ch]) if ch in SYM else ch for ch in s)
def dec(b):
    if b in BACK: return BACK[b]
    if b == 13: return '\n'
    if b == 147: return '<CLR>'
    if 32 <= b < 127: return chr(b)
    return '{%d}' % b
sim.petscii_to_text = dec
def run(lines, keys=(), disk=None, args=None, raw=False, **kw):
    text, c = session([enc(l) for l in lines] + [')OFF'], keys=keys, disk=disk,
                      prg=os.path.join(D, 'apl.r64'), args=args, **kw)
    return text, c
def ev(*lines, **kw):
    """the lines' output, without the banner and the typed lines"""
    text, c = run(list(lines), **kw)
    body = text.split('FOR KEYS\n', 1)[-1]
    out = [ln for ln in body.split('\n') if not ln.startswith('      ') and ln != '<CLR>'
           and not ln.startswith('  F1 RUN')]      # (0.14's F-key help line)
    return '\n'.join(out).strip('\n'), c
if __name__ == '__main__':
    t, c = run(sys.argv[1:])
    print(t); print('[%s, %d instr]' % (c.halt, c.steps))
