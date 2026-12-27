#!/usr/bin/env python3
"""Assemble RUN64 CBASIC into CBASIC.R64 (docs/CBASIC.md): the program head
(../build.py's), the runtime's parts the editor needs (../rt.asm), the
languages' editor (../comp.asm: the prompt, the numbered lines, LIST and its
scrolling, the files, the shell), fe.asm (what differs), and behind them the
core (cbasic.s, by ca65: the compiler for $A000, the runtime for $C000),
which boot copies to its places. The source begins where the core's copy
was. ../comp.asm and ../rt.asm are read, not changed."""
import sys, os, re, subprocess, tempfile
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, expand
import build as fbuild

VERSION = '0.02'
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 CBASIC, A COMPILED BASIC'), (22, '.BAS/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?A PROGRAM MADE WITH RUN64 CBASIC'

# rt.asm's parts CBASIC does not use, cut: each from the first text to the second
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', '; ---------------- intrinsic subroutines'),
          ('rt_poke: JSR took', 'sndinit: LDA #15'),
          (".ifdef FORTRAN\n; ---------------- FORTRAN's (0.15)", '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]
COMP_ZP = ('TP   = $02', 'cold:   JSR basout')
COMP_PARTS = [('cold:   JSR basout', '; ---------------- commands'), ('c_new:  LDA #0', '; the bytes free, as BASIC'),
              ('c_list: LDA #0', 'c_run:  LDA TOK'), ('c_drive: LDA TOK', '; MAKE "NAME": compile'),
              ("; DIR: the language's own files", '; shrun:'), ('; shquit:', '; shadd:'),
              ('; shend:', '; ---------------- end of the shell'),
              ('; the function keys (docs', 'shname: .byte'), ('inctp:  INC TP', 'lexdot: JSR inctp'),
              ('; lookup NAME in table', 'chkname: STA Z0'), ('synerr: JSR cerr', 'toomany: JSR cerr'),
              ('cerr:   PLA', '; ===================================================================\n; code emission')]
FIX = [("SH_ID = 'F'", "SH_ID = 'B'"), ('.byte ".FOR"', '.byte ".BAS"'),
       ('**** RUN64 FORTRAN V0.10 ****', '**** RUN64 CBASIC V2 ****'),
       ('" A TOY FORMULA TRANSLATOR FOR THE C64"', '" COMPILED BASIC FOR THE C64, %s"' % VERSION),
       ('JSR shback ', 'JSR src0 '), ('        BEQ ag9\n        JMP c_run\n', '        BEQ ag9\n        JMP c_run0\n'), ('c_renum: LDA #<SRC', 'renhdr: LDA #<SRC'),
       ('        JSR el5\n        CLC\n        LDA LNUM', '        JSR lsnum\n        CLC\n        LDA LNUM'),
       ('        BEQ sv6\n', '        BEQ sv6\n        JSR svnum\n'), ('fk6:    .byte "MAKE",34,0', 'fk6:    .byte 0'),
       ('nmrepl: LDX qu_sp\n        TXS\n', 'nmrepl: LDX qu_sp\n        TXS\n        JSR CORER\n')]
VARS = '''
RNP: .res 1
RNG: .res 2
RNL: .res 1
RNF: .res 1
RNO: .res 1
RNQ: .res 1
RNI: .res 1
RNK: .res 1
RNJ: .res 1
RNX: .res 1
RNY: .res 1
RNC: .res 1
src0:   LDA #0
        STA SRC
        STA CURLEN
        STA CHGD
        RTS
'''


def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def core():
    """cbasic.s: the compiler's bytes, the runtime's two parts"""
    inc = os.path.join(D, '..', '..', 'common')
    with tempfile.TemporaryDirectory() as t:
        o = os.path.join(t, 'core')
        subprocess.run(['ca65', '-g', '-I', D, '-I', inc, '-o', o + '.o', os.path.join(D, 'cbasic.s')], check=True)
        subprocess.run(['ld65', '-C', os.path.join(D, 'cbasic.cfg'), '-Ln', os.path.join(D, 'core.lbl'),
                        '-o', o, o + '.o'], check=True)
        return [open(o + x, 'rb').read() for x in ('.a', '.c', '.b')]


def variables(c, used):
    """comp.asm's variables (its last part) that the code names"""
    out = []
    for m in re.finditer(r'^(\w+):\s+\.res (\d+)', c[c.index('; ---------------- not in the file'):], re.M):
        if re.search(r'\b%s\b' % m[1], used):
            out.append('%s: .res %s' % (m[1], m[2]))
        if m[1] == 'CHGD':
            out.append('CUREND:')
    return '\n'.join(out) + '\n'


def source(a, c, b):
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    fh, ph, entry = fbuild.headers()
    head = 'PRGSTART = $%04X\n        .byte ' % fbuild.BASE + ','.join('$%02X' % b for b in fh) + '\nentry:  JMP boot\n'
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read())
    rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')      # $02-$8F: BASIC's, given back
    for x, y in RT_CUT:
        i = rt.index(x)
        rt = rt[:i] + rt[rt.index(y, i):]
    cs = open(os.path.join(D, '..', 'comp.asm')).read()
    zp = section(cs, *COMP_ZP)
    comp = ''.join(section(cs, x, y) for x, y in COMP_PARTS)
    whole = zp + '\n;@@\n' + comp
    for x, y in FIX:
        assert whole.count(x) == 1, (x, whole.count(x))
        whole = whole.replace(x, y)
    i, j = whole.index('; LOAD "NAME": a PETSCII'), whole.index('; (0.17) the file worked on: CURNM')
    load = whole[i:j]                   # (LOAD's lines: 250 characters, not 80, in a buffer of their own)
    for x, y in (('CPX #80', 'CPX #250'), ('CUT TO 80', 'CUT TO 250'), ('IBUF', 'LNBUF')):
        assert x in load
        load = load.replace(x, y)
    whole = whole[:i] + load + whole[j:]
    zp, comp = whole.split('\n;@@\n')
    comp += open(os.path.join(D, 'fe.asm')).read() + VARS
    boot = '''
CLEN = %d
RLEN = %d
boot:   JSR sys_init            ; first thing: what we change is kept
        LDA #<payload
        STA PTR
        LDA #>payload
        STA PTR+1
        LDX #0                  ; the compiler, then the runtime
bt0:    LDA #0
        STA ARG
        LDA bttop,X
        STA ARG+1
        LDY btpag,X
        STY Z0
        LDY #0
bt1:    LDA (PTR),Y
        STA (ARG),Y
        INY
        BNE bt1
        INC PTR+1
        INC ARG+1
        DEC Z0
        BNE bt1
        INX
        CPX #3
        BNE bt0
        JMP cold
bttop:  .byte $A0,$C0,$93
btpag:  .byte %d,%d,%d
''' % (len(a), len(c), len(a) // 256, len(c) // 256, len(b) // 256)
    return head + zp + rt + boot + comp + variables(cs, comp) + 'payload:\nSRC:\n'


def build():
    fbuild.setup(False)
    a, c, b = (x + bytes(-len(x) % 256) for x in core())
    code, syms = Assembler(fbuild.BASE).assemble(source(a, c, b))
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code + a + c + b
    assert syms['payload'] + len(a) + len(c) + len(b) < 0x9300, 'the copy runs over the compiler'
    open(os.path.join(D, 'cbasic.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms, a, c + b


if __name__ == '__main__':
    prg, s, a, c = build()
    print('CBASIC.R64: %d bytes (%d blocks); the editor to $%04X, the compiler %d bytes, the runtime %d; %d bytes for'
          ' source and program' % (len(prg), (len(prg) + 253) // 254, s['SRC'], len(a), len(c), s['SRCTOP'] - s['SRC'] - 1))
