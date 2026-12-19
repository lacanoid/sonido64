import sys
sys.path.insert(0, '..')
from sim import session
def prog(src):
    return ['%d %s' % ((i + 1) * 10, l) for i, l in enumerate(src.strip('\n').split('\n'))]
def run(src, inp=(), keys=(), disk=None, **kw):
    text, c = session(['NEW'] + prog(src) + ['RUN'] + list(inp) + ['BYE'], keys=keys, disk=disk, prg='cobol.r64', **kw)
    out = text.split('\nRUN\n', 1)[1] if '\nRUN\n' in text else text
    return out.rsplit('\nREADY.', 1)[0], c
if __name__ == '__main__':
    out, c = run(open(sys.argv[1]).read(), sys.argv[2:])
    print(out); print('[%s, %d instr]' % (c.halt, c.steps))
