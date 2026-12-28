"""sim.py's C64 with its processor in C: the same calls, some 200 times as
fast. The C is made from asm6502.py's opcodes and compiled once into build/
(cc; without one, sim.py's own stays). `import fastsim` puts Fast in the
place of sim.C64: do it before `from sim import C64`.

Fast.screen = True: a text screen in $0400 as well (text() reads it, small
letters: reversed), and the program ends when it waits for a key and none is
left. Cycles without page crossings."""
import ctypes, os, subprocess, sys
D = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [D, os.path.join(D, 'aljabr')]
import mpushim; mpushim.install()
import sim
from sim import *
from asm6502 import OPS


def ctext():
    """the processor, as C"""
    A={'imm':'a=pc++;','zp':'a=R(pc++);','zpx':'a=(R(pc++)+x)&255;','zpy':'a=(R(pc++)+y)&255;','abs':'a=R(pc)|R(pc+1)<<8;pc+=2;',
    'absx':'a=((R(pc)|R(pc+1)<<8)+x)&65535;pc+=2;','absy':'a=((R(pc)|R(pc+1)<<8)+y)&65535;pc+=2;','indx':'t=(R(pc++)+x)&255;a=R(t)|R((t+1)&255)<<8;',
    'indy':'t=R(pc++);a=((R(t)|R((t+1)&255)<<8)+y)&65535;','ind':'t=R(pc)|R(pc+1)<<8;a=R(t)|R((t&0xFF00)|((t+1)&255))<<8;','imp':'','acc':'','rel':'t=(signed char)R(pc++);'}
    C=dict(imp=2,acc=2,imm=2,zp=3,zpx=4,zpy=4,abs=4,absx=4,absy=4,ind=5,indx=6,indy=5,rel=2)
    B=dict(LDA='A=R(a);NZ(A)',LDX='x=R(a);NZ(x)',LDY='y=R(a);NZ(y)',STA='W(a,A);',STX='W(a,x);',STY='W(a,y);',
    ADC='t=R(a);if(d){int lo=(A&15)+(t&15)+c,hi=(A>>4)+(t>>4);if(lo>9){lo+=6;hi++;}if(hi>9)hi+=6;c=hi>15;A=(hi<<4|(lo&15))&255;}else{int r=A+t+c;v=(~(A^t)&(A^r)&128)!=0;c=r>255;A=r&255;}NZ(A)',SBC='t=R(a);if(d){int lo=(A&15)-(t&15)-!c,hi=(A>>4)-(t>>4);if(lo<0){lo+=10;hi--;}c=hi>=0;if(hi<0)hi+=10;A=(hi<<4|(lo&15))&255;}else{t^=255;int r=A+t+c;v=(~(A^t)&(A^r)&128)!=0;c=r>255;A=r&255;}NZ(A)',
    AND='A&=R(a);NZ(A)',ORA='A|=R(a);NZ(A)',EOR='A^=R(a);NZ(A)',CMP='t=R(a);c=A>=t;NZ((A-t)&255)',CPX='t=R(a);c=x>=t;NZ((x-t)&255)',CPY='t=R(a);c=y>=t;NZ((y-t)&255)',
    BIT='t=R(a);v=(t>>6)&1;n=t&128;z=!(t&A);',INC='t=(R(a)+1)&255;W(a,t);NZ(t)',DEC='t=(R(a)-1)&255;W(a,t);NZ(t)',
    TAX='x=A;NZ(x)',TAY='y=A;NZ(y)',TXA='A=x;NZ(A)',TYA='A=y;NZ(A)',TSX='x=sp;NZ(x)',TXS='sp=x;',INX='x=(x+1)&255;NZ(x)',INY='y=(y+1)&255;NZ(y)',DEX='x=(x-1)&255;NZ(x)',DEY='y=(y-1)&255;NZ(y)',
    PHA='PUSH(A);',PLA='A=PULL();NZ(A)',PHP='PUSH(P());',PLP='t=PULL();SP(t);',JMP='pc=a;',JSR='t=pc-1;PUSH(t>>8);PUSH(t&255);pc=a;',RTS='pc=PULL();pc|=PULL()<<8;pc=(pc+1)&65535;',
    RTI='t=PULL();SP(t);pc=PULL();pc|=PULL()<<8;',CLC='c=0;',SEC='c=1;',CLI='fi=0;',SEI='fi=1;',CLV='v=0;',CLD='d=0;',SED='d=1;',NOP='',BRK='s[0]=pc-1;goto out;')
    for k,e in dict(BCC='!c',BCS='c',BEQ='z',BNE='!z',BMI='n',BPL='!n',BVC='!v',BVS='v').items(): B[k]='if(%s){pc=(pc+t)&65535;cy++;}'%e
    def rmw(k,acc):
        g='t=A;' if acc else 't=R(a);'; p='A=t;' if acc else 'W(a,t);'
        f={'ASL':'c=t>>7;t=(t<<1)&255;','LSR':'c=t&1;t>>=1;','ROL':'{int q=c;c=t>>7;t=((t<<1)&255)|q;}','ROR':'{int q=c;c=t&1;t=(t>>1)|(q<<7);}'}[k]
        return g+f+p+'NZ(t)'
    o='''#define R(a) rd(m,u,(a)&65535)
    #define W(a,b) wr(m,u,a,b)
    #define NZ(q) {int w=(q);n=w&128;z=!w;}
    #define PUSH(b) (m[256+sp]=(b),sp=(sp-1)&255)
    #define PULL() (sp=(sp+1)&255,m[256+sp])
    #define P() ((n?128:0)|(v?64:0)|48|(d?8:0)|(fi?4:0)|(z?2:0)|(c?1:0))
    #define SP(t) (n=(t)&128,v=((t)>>6)&1,d=((t)>>3)&1,fi=((t)>>2)&1,z=((t)>>1)&1,c=(t)&1)
    typedef unsigned char B;
    static inline int rd(B*m,B*u,int a){return (a>>12==13&&!(m[1]&3))?u[a&4095]:m[a];}
    static inline void wr(B*m,B*u,int a,int b){if(a>>12==13&&!(m[1]&3))u[a&4095]=b;else m[a]=b;}
    /* s: pc a x y sp p cyc; tr: 64 K flags; returns the steps done */
    long run(B*m,B*u,int*s,B*tr,long max){int pc=s[0],A=s[1],x=s[2],y=s[3],sp=s[4],n,v,d,fi,z,c,t,a,cy=s[6];long k=0;SP(s[5]);
    s[7]=0;while(k<max){if(tr[pc]){s[0]=pc;break;}k++;switch(m[pc++]){
    '''
    for mn,modes in OPS.items():
        for mo,op in modes.items():
            cy=C[mo]
            if mn in('ASL','LSR','ROL','ROR','INC','DEC') and mo!='acc': cy+=2
            if mn in('JSR','RTS','RTI'): cy=6
            if mn=='JMP': cy=3
            b=rmw(mn,mo=='acc') if mn in('ASL','LSR','ROL','ROR') else B[mn]
            o+='case %d:%s cy+=%d;%s break;\n'%(op,A[mo],cy,b)
    o+='''default:s[7]=1;s[0]=pc-1;goto out;}
    if(cy>=19656){cy-=19656;if(!++m[0xA2])m[0xA1]++;}s[0]=pc;}
    out:s[1]=A;s[2]=x;s[3]=y;s[4]=sp;s[5]=P();s[6]=cy;return k;}
    '''
    return o


def core():
    here = os.path.join(D, '..', 'build')
    os.makedirs(here, exist_ok=True)
    c, lib = os.path.join(here, 'fastsim.c'), os.path.join(here, 'fastsim.lib')
    t = ctext()
    if not (os.path.exists(lib) and os.path.exists(c) and open(c).read() == t):
        mine = '%s.%d' % (lib, os.getpid())             # (several may start at once)
        open(mine + '.c', 'w').write(t)
        subprocess.run(['cc', '-O2', '-w', '-shared', '-fPIC', '-o', mine, mine + '.c'], check=True)
        os.replace(mine, lib)
        os.replace(mine + '.c', c)
    L = ctypes.CDLL(lib)
    L.run.restype = ctypes.c_long
    L.run.argtypes = [ctypes.c_void_p] * 4 + [ctypes.c_long]
    return L


try:
    L = core()
except (OSError, subprocess.CalledProcessError):
    L = None
Base = sim.C64


class Fast(Base):
    screen=False; quiet=0
    def scr(self,b):
        m=self.mem
        if b==147: m[0x400:0x7E8]=b' '*1000; self.row=self.col=0
        elif b==13: self.col=0; self.row+=1
        elif b in (145,17,157,29,14,142,8,9,18,146) or b<32 or 128<=b<160: pass
        else:
            c=b if b<64 else b-64 if b<96 else b-32 if b<128 else b-64 if b<192 else b-128
            m[0x400+self.row*40+self.col]=c|(128 if m[0xC7] else 0); self.col+=1
            if self.col==40: self.col=0; self.row+=1
        if self.row>24: m[0x400:0x7C0]=m[0x428:0x7E8]; m[0x7C0:0x7E8]=b' '*40; self.row=24
        m[0xD6]=self.row; m[0xD3]=self.col
    def trap(self,pc):
        if self.screen:
            if pc in (K['CHROUT'],K['BSOUT']) and self.outp is None: self.scr(self.mpu.a)
            if pc==K['GETIN'] and self.inp is None and not self.keys:
                self.quiet+=1
                if self.quiet>50: raise Halt('no more keys')
            if pc==K['CLSR']: self.scr(147)
        Base.trap(self,pc)
    def text(self):
        o=[]
        for r in range(25):
            l=''
            for c in self.mem[0x400+r*40:0x428+r*40]:
                q=c&127; ch=chr(q+64) if q<32 else chr(q) if q<64 else '~'
                l+=ch if c<128 else ch.lower() if ch.isalpha() else {' ':'_'}.get(ch,ch)
            o.append(l.rstrip())
        return '\n'.join(o)
    def run(self,start):
        if isinstance(self.mem, sim.RomRam) or 'step' in self.mpu.__dict__:     # the BASIC ROM; a test that looks at each step
            return Base.run(self, start)
        m=self.mpu; m.pc=start; m.sp=0xF5; ret=DONE-1; me=self.mem
        me[0x1F7],me[0x1F6]=ret>>8,ret&255
        tr=bytearray(65536)
        for a in set(K.values())|{DONE}: tr[a]=1
        if not(me[0x326]|me[0x327]): me[0x326],me[0x327]=K['BSOUT']&255,K['BSOUT']>>8
        s=(ctypes.c_int*8)(); s[6]=0; self.halt=None
        p=lambda b:ctypes.addressof((ctypes.c_char*len(b)).from_buffer(b))
        A,U,T=p(me),p(me.under),p(tr)
        try:
            while self.steps<self.max_steps:
                if self.screen:                          # (else as mpushim: a key is always there, KEYD by keyd())
                    me[0xC6]=1 if self.keys else 0
                    if self.keys: me[0x277]=self.keys[0]
                else: me[0xC6]=me[0xC6] or 1
                s[0],s[1],s[2],s[3],s[4],s[5]=m.pc,m.a,m.x,m.y,m.sp,m.p
                self.steps+=L.run(A,U,ctypes.addressof(s),T,self.max_steps-self.steps)
                m.pc,m.a,m.x,m.y,m.sp=s[0],s[1],s[2],s[3],s[4]; m.p=s[5]
                if s[7]: raise RuntimeError('opcode %02X at %04X\n'%(me[m.pc],m.pc)+''.join(sim.petscii_to_text(b) for b in self.out)[-300:])
                if self.steps>=self.max_steps: break
                self.st=me[0x90]; self.trap(m.pc); me[0x90]=self.st
            raise Halt('step limit')
        except Halt as h: self.halt=str(h)
        self.sp_end=m.sp
        return ''.join(sim.petscii_to_text(b) for b in self.out)


if L:
    sim.C64 = C64 = Fast
