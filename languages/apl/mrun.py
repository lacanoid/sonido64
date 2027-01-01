"""APL's part of manualtest.py: the block's lines typed at the session's prompt (MACHINE=c128: APL128).
What comes back is the answers alone: the prompts and the typed lines are left out. The keys are
for a line that asks: a line each for the two quads, one letter for a key waited for. The APL symbols are Unicode
both ways (atest.py)."""
import os
import atest
import sim

LANG, EXT = 'apl', '.APL'
HERE = os.path.dirname(os.path.abspath(__file__))
if os.environ.get('MACHINE') == 'c128':
    import sim128
    from sim128 import sys_address
    PRG, MACHINE = 'apl128.prg', sim128.machine(sim.C64)
else:
    from sim import sys_address
    PRG, MACHINE = 'apl.r64', sim.C64
PRG = open(os.path.join(HERE, PRG), 'rb').read()
ECHO, ASKED = 1, 2                      # in the output, where a line was typed: at the prompt, for a line that asks


class Session(MACHINE):
    """a line asked for by a running line comes from the keys, not from the session's lines"""
    asked = ()

    def trap(self, pc):
        if self.inp is None and pc == sim.K['CHRIN'] and self.cur is None:
            n = len(self.out)
            prompt = bytes(self.out[-6:]) == b' ' * 6
            if not prompt and self.asked:
                self.lines.insert(0, ((), atest.enc(self.asked.pop(0))))
            MACHINE.trap(self, pc)
            self.out[n - 6 * prompt:] = [ECHO if prompt else ASKED]
            return
        if self.inp is None and pc == sim.K['GETIN'] and self.asked and len(self.asked[0]) == 1:
            self.keys.append(ord(atest.enc(self.asked.pop(0))))
        MACHINE.trap(self, pc)


def text(b):
    """a PETSCII byte as Unicode: atest's, and the arrow up (TAKE has two keys)"""
    own = {0x5E: '↑', ECHO: '\1', ASKED: '\2', 18: '', 146: ''}
    return own[b] if b in own else atest.dec(b)


def answers(program, keys, files):
    """what came back for each line of the program"""
    sim.petscii_to_text = text
    disk = sim.Disk({(n + EXT).encode(): ('U', ''.join(atest.enc(l) + '\r' for l in t.split('\n')).encode('latin-1'))
                     for n, t in files.items()})
    c = Session([atest.enc(l) for l in program.split('\n')] + [')OFF'], (), disk, None, max_steps=150_000_000)
    c.asked = list(keys)
    c.load_prg(PRG)
    out = c.run(sys_address(PRG)).replace('\1\n', '\1').replace('\2\n', '').split('\1')[1:]
    return out if c.halt == 'returned' else out + ['[%s]' % c.halt]


def run(program, keys, files):
    return ''.join(answers(program, keys, files))
