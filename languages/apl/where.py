import sys; sys.path.insert(0,'..')
from asm6502 import Assembler
import atest, collections
code,s=Assembler(0x0801).assemble(open('build.asm').read())
labs=sorted((v,k) for k,v in s.items() if 0x801<=v<0x9000 and not k.startswith('lb_'))
import bisect
def name(pc):
    i=bisect.bisect_right(labs,(pc,'~'))-1
    return '%s+%d'%(labs[i][1],pc-labs[i][0])
def trace(lines, n=3000000, last=2000):
    c=atest.sim.C64([atest.enc(l) for l in lines], max_steps=n)
    data=open('apl.r64','rb').read(); c.load_prg(data)
    hist=collections.Counter()
    orig=c.mpu.step
    pcs=collections.deque(maxlen=last)
    def step():
        pcs.append(c.mpu.pc); orig()
    c.mpu.step=step
    c.run(atest.sim.sys_address(data))
    cnt=collections.Counter(name(p).split('+')[0] for p in pcs)
    print(cnt.most_common(12))
    return c, s
if __name__=='__main__':
    trace(sys.argv[1:])
