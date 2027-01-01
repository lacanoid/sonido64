"""XBASE's part of manualtest.py: the lines typed after the dot, what comes back (without the lines
typed). On the disk is what the languages' disk has (../disk/xbase: friends.dbf, decades.xb64 ...).
<!-- keys: Ana | RETURN -->: the keys a form, BROWSE, READ, WAIT or ZAP gets, `line:Ana` a line typed
for ACCEPT, INPUT or CREATE; an example that ends with BROWSE shows its screen. A `file:` is a
program, NAME.XB64"""
import glob
import os
import xtest
from sim import Disk, Halt

LANG, EXT = 'xbase', '.XB64'
DISK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'disk', 'xbase', '*')
KEYS = dict(RETURN=13, UP=0x91, DOWN=0x11, RIGHT=0x1D, LEFT=0x9D, HOME=0x13, DEL=0x14, CLR=0x93, STOP=3, F3=0x86, F5=0x87)


class Keys(list):
    """the keys; when they are used up none is pressed, and after a while that is the end"""
    none = 0

    def __bool__(self):
        return True

    def pop(self, _):
        if not len(self):
            self.none += 1
            if self.none > 3000:
                raise Halt('keys')
            return 0
        return list.pop(self, 0)


def run(program, keys, files):
    lines = program.split('\n')
    pressed, typed = [], []
    for k in keys:
        if k.startswith('line:'):
            typed.append(k[5:])
        else:
            pressed += [KEYS[k]] if k in KEYS else xtest.topet(k).encode('latin-1')
    browse = lines[-1] == 'browse'
    at = next((i + 1 for i, l in enumerate(lines) if l.startswith(('create', 'do '))), len(lines))     # (typed: after it)
    disk = {os.path.basename(p).upper().encode(): ('U', open(p, 'rb').read()) for p in glob.glob(DISK)}
    disk.update({(n + EXT).encode(): ('U', xtest.topet(t).encode('latin-1') + b'\r') for n, t in files.items()})
    c = xtest.C64([xtest.topet(l) for l in lines[:at] + typed + lines[at:]], (), Disk(disk), max_steps=100_000_000)
    c.keys = Keys(pressed)
    c.load_prg(xtest.PRG)
    c.run(xtest.sys_address(xtest.PRG))
    printed = xtest.fromp(c.out)
    if browse:
        f = lambda b: chr((b & 127) + 96) if 1 <= b & 127 <= 26 else chr(b & 127 or 32)
        return '\n'.join(''.join(f(b) for b in c.mem[0x400 + 40 * r:0x428 + 40 * r]).rstrip() for r in range(25))
    out, text = [], '\n' + printed
    for l in lines:                     # what came after each line, up to the next dot
        before, found, text = text.partition('\n. ' + l + '\n')
        if not found:
            break
        text = '\n' + text
        out.append(text.partition('\n. ')[0].strip('\n'))
    return '\n'.join(o for o in out if o)
