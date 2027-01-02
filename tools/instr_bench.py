#!/usr/bin/env python3
"""instr_bench.py: how long the instrument engine (common/instr.inc) takes, in
cycles: voices_frame a frame and note_play a note, with GM.IN64's instruments on
1, 2 and 8 SIDs, as MIDIPLAY builds it (INSTR_SLOTS: its timer's gate writes are
not counted); and how many SID registers it writes a frame, and how many of these
change anything. Needs build/gm.in64 (make all) and ca65. docs/SOUNDENGINE.md.

    python3 tools/instr_bench.py"""
import os, re, subprocess, sys, tempfile
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [os.path.join(R, 'languages', 'aljabr'), os.path.join(R, 'tools'), os.path.join(R, 'languages')]
from mpushim import MPU

SRC = '''INSTR_CHIPS = 8
INSTR_SLOTS = 1
        .include "common/sys.inc"
DRUM_CH = $FF
        .zeropage
zt:     .res 2
wp:     .res 2
rp:     .res 2
sidp:   .res 2
ip:     .res 2
lp:     .res 2
        .segment "CODE"
        .include "common/instr.inc"
        rts
        .include "common/notes_tab.inc"
        .bss
ntsc:   .res 1
eslot:  .res 1
chan:   .res 1
d1:     .res 1
lib_w:  .res 1
p_waves: .res 2
lib_n:  .res 1
p_ins:  .res 2
        instr_vars
'''
CFG = '''MEMORY { ZP: start=$02, size=$60; M: start=$1000, size=$2000, file=%O; B: start=$4000, size=$1800; }
SEGMENTS { ZEROPAGE: load=ZP,type=zp; CODE: load=M,type=ro; RODATA: load=M,type=ro,optional=yes; BSS: load=B,type=bss; }
'''
T = tempfile.mkdtemp()
for name, text in (('h.s', SRC), ('h.cfg', CFG)):
    open(os.path.join(T, name), 'w').write(text)
at = lambda n: os.path.join(T, n)
subprocess.run(['ca65', '-g', '-I', '.', '-I', 'common', '-I', 'build', at('h.s'), '-o', at('h.o')], check=True, cwd=R)
subprocess.run(['ld65', '-C', at('h.cfg'), at('h.o'), '-o', at('h.bin'), '-Ln', at('h.lbl')], check=True)

L={m[2]:int(m[1],16) for m in re.finditer(r'al ([0-9A-F]+) \.(\S+)',open(os.path.join(T, 'h.lbl')).read())}
lib=open(os.path.join(R, 'build', 'gm.in64'),'rb').read()
if lib[:4]!=b'IN64': lib=lib[lib.index(b'IN64'):]
B=0x6000
n,b,k=lib[5],lib[6],lib[7]; p=8+16*n; w=lib[p]; p+=1; waves=p; p+=2*w; banks=p; p+=130*b+257*k
for _ in range(n):
    while not lib[p]&128: p+=1
    p+=1
m=lib[p]; lay=p+1; p=lay+9*m; c=lib[p]; chn=p+1
print('instruments',n,'waves',w,'layers',m,'chains',c,'end',chn+7*c,len(lib))
CNT=[0,0]
class M2(MPU):
    def wr(self,a,v):
        if 0xD400<=a<0xD500:
            CNT[0]+=1; CNT[1]+=self.m[a]!=(v&255)
        MPU.wr(self,a,v)
def machine(chips):
    u=M2(); u.load(0x1000,open(os.path.join(T, 'h.bin'),'rb').read()); u.load(B,lib)
    def w8(s,v): u.m[L[s]]=v&255
    def w16(s,v): u.m[L[s]]=v&255; u.m[L[s]+1]=v>>8
    w8('lib_n',n); w16('p_ins',B+8); w8('lib_w',w); w16('p_waves',B+waves); w8('lib_l',m); w16('p_lay',B+lay); w8('lib_c',c); w16('p_chn',B+chn)
    for i,a in enumerate((0xD400,0xD420,0xD440,0xD460,0xD480,0xD4A0,0xD4C0,0xD4E0)): u.m[L['chip_lo']+i]=a&255; u.m[L['chip_hi']+i]=a>>8
    u.m[L['eslot']]=1
    def call(f,**r):
        for q,v in r.items(): setattr(u,q,v)
        u.push16(0xFFFE); u.pc=L[f]; c0=u.cyc
        while u.pc!=0xFFFF: u.step()
        return u.cyc-c0
    call('voices_setup',x=chips); call('voices_reset')
    return u,w8,w16,call
def play(chips,progs,notes,frames=500,every=25,held=True):
    u,w8,w16,call=machine(chips); fr=[]; wr=[]; ons=[]; act=[]
    bank=B+banks+2; on=[]
    for f in range(frames):
        if f%every==0:
            for ch,key in on: w8('chan',ch); w8('d1',key); call('note_off')
            on=[]
            for i in range(notes):
                ch=i%len(progs); key=48+(i*7+f//every*2)%36
                w8('chan',ch); w8('d1',key); w8('vnote',key); w8('vins',u.m[bank+progs[ch]]); ons.append(call('note_play')); on.append((ch,key))
        for v in range(24):     # the slot interrupt: what was handed on is done
            for s in ('v_qon','v_qoff'): u.m[L[s]+v]=0
        CNT[:]=[0,0]; fr.append(call('voices_frame')); wr.append(tuple(CNT)); act.append(sum(u.m[L['v_state']+v]!=0 for v in range(3*chips)))
    print('   writes a frame %.1f, changed %.1f'%(sum(a for a,b in wr)/len(wr),sum(b for a,b in wr)/len(wr)),end=' ')
    print('%d SIDs, %2d notes, programs %s: voices at work %.1f; a frame avg %d, max %d; a note on avg %d, max %d'%(chips,notes,progs,sum(act)/len(act),sum(fr)/len(fr),max(fr),sum(ons)/len(ons),max(ons)))
for chips,nn in ((1,3),(2,6),(8,24)):
    play(chips,[0],nn); play(chips,[48],nn); play(chips,[80,38,0],nn); play(chips,[0,24,32,48,56,73],nn)
