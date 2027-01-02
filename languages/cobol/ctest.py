import os, re, sys
sys.path.insert(0, '..')
import sim
def prog(src):
    return ['%d %s' % ((i + 1) * 10, l) for i, l in enumerate(src.strip('\n').split('\n'))]
def run(src, inp=(), keys=(), disk=None, **kw):
    lines = ['NEW'] + prog(src) + ['RUN'] + list(inp) + ['BYE']
    if os.environ.get('C128'):          # COBOL128
        import sim128
        c = sim128.machine(sim.C64)(lines, keys, disk, None, **kw)
        prg = open('cobol128.prg', 'rb').read()
        c.load_prg(prg)
        text = c.run(sim128.sys_address(prg))
    else:
        text, c = sim.session(lines, keys=keys, disk=disk, prg='cobol.r64', **kw)
    if os.environ.get('C128'):          # (its editor sets the cursor before each line)
        text = re.sub(r'\n\{@\d+,0\}(?=(RUN|BYE)\n)', r'\n', text)
    out = text.split('\nRUN\n', 1)[1] if '\nRUN\n' in text else text
    return out.rsplit('\nREADY.', 1)[0], c
if __name__ == '__main__':
    out, c = run(open(sys.argv[1]).read(), sys.argv[2:])
    print(out); print('[%s, %d instr]' % (c.halt, c.steps))
