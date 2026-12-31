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
import parts

VERSION = '0.04'
KTMP = 0x7000           # boot: 8 KB behind our file, below the runtime (fe.asm, kpback)
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 CBASIC, A COMPILED BASIC'), (22, '.BAS/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?MADE WITH RUN64 CBASIC'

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
              ("; DIR: the language's own files", '; shrun:'), ('; shrun:', '; shquit:'), ('; shquit:', '; shadd:'),
              ('; shadd:', '; shtrail:'),
              ('; shend:', '; ---------------- end of the shell'),
              ('; the function keys (docs', 'shname: .byte'), ('inctp:  INC TP', 'lexdot: JSR inctp'),
              ('; lookup NAME in table', 'chkname: STA Z0'), ('synerr: JSR cerr', 'toomany: JSR cerr'),
              ('cerr:   PLA', '; ===================================================================\n; code emission')]
FIX = [('        STA LISTHI+1\n        LDA TOK\n        CMP #T_NUM\n        BNE ll1\n', '        STA LISTHI+1\n        LDA TOK\n        CMP #T_ID\n        BNE ll0\n        JMP nmlist\nll0:    CMP #T_NUM\n        BNE ll1\n'),
       ("SH_ID = 'F'", "SH_ID = 'B'"), ('.byte ".FOR"', '.byte ".BAS"'),
       ('**** RUN64 FORTRAN V0.10 ****', '**** RUN64 CBASIC V2 ****'),
       ('" A TOY FORMULA TRANSLATOR FOR THE C64"', '" COMPILED BASIC FOR THE C64, %s"' % VERSION),
       ('JSR shback ', 'JSR kpback '), ('        BEQ ag9\n        JMP c_run\n', '        BEQ ag9\n        JMP c_run0\n'), ('c_renum: LDA #<SRC', 'renhdr: LDA #<SRC'),
       ('        JSR el5\n        CLC\n        LDA LNUM', '        JSR lsnum\n        CLC\n        LDA LNUM'),
       ('        BEQ sv6\n', '        BEQ sv6\n        JSR svnum\n'),
       ('        LDA #<nmrepl            ', '        LDA #<nmrepl\n        STA CNMIV\n        LDA #>nmrepl\n        STA CNMIV+1\n        LDA #<CNMI              '),
       ('        LDA #>nmrepl\n        STA NMIGO+1', '        LDA #>CNMI\n        STA NMIGO+1'),
       ('nmrepl: LDX qu_sp\n        TXS\n', 'nmrepl: LDX qu_sp\n        TXS\n        JSR CORER\n'),
       ("ga3:    CMP #'D'\n", "ga3:    CMP #'M'\n        BNE ga3m\n        LDA #2\n        STA RUNF\n        BNE ga4\nga3m:   CMP #'D'\n"),
       ('ga5:    LDX #0\n', 'ga5:    JSR mkarg\n        LDX #0\n'),
       ('        JSR argload\n', '        JSR mkarg2\n        JSR argload\n')]
MKMAIN = '''
; a program MAKE made starts here: the lines' table below $9000, the runtime
; to $9000 and $C000 (from the file's end down: the last page first), then
; the program. It ends as a text command does: what it printed stays
mk_main: JSR sys_init
        LDA #<mk_quit           ; RUN/STOP + RESTORE
        STA NMIQUIT
        LDA #>mk_quit
        STA NMIQUIT+1
        LDA R6510               ; (a large file ends under the BASIC ROM)
        AND #$FE
        STA R6510
        LDX #0
mm1:    LDA mk_sl,X
        STA PTR
        LDA mk_sh,X
        STA PTR+1
        LDA #0
        STA ARG
        LDA mk_dh,X
        STA ARG+1
mm2:    LDY #0
mm3:    DEY
        LDA (PTR),Y
        STA (ARG),Y
        TYA
        BNE mm3
        DEC PTR+1
        DEC ARG+1
        DEC mk_n,X
        BNE mm2
        INX
        CPX #3
        BNE mm1
        INC $C029               ; (made)
        JSR $C00F
        LDY #0                  ; LOAD "NEXT": its name, before all is closed
mm7:    LDA (FNADR),Y
        STA BUF+64,Y
        INY
        CPY #16
        BNE mm7
        LDA KFNLEN
        CMP #17
        BCC mm7b
        LDA #16
mm7b:   STA BUF+63
        JSR rt_fclall
        JSR rt_hush
        LDX qu_sp
        TXS
        SEI
        LDA qu_nmi
        STA NMINV
        LDA qu_nmi+1
        STA NMINV+1
        LDX #5                  ; the colours, the sprites
mm4:    LDY qu_regs,X
        LDA qu_vic,X
        STA VIC,Y
        DEX
        BPL mm4
        CLI
        JSR zpback
        LDA qu_r6510
        STA R6510
        LDA $C028               ; LOAD "NEXT": it, as BASIC loads and runs it
        BNE mm5
        RTS
mm5:    TAX
        LDA #1
        LDY #0
        JSR SETLFS
        LDA BUF+63
        LDX #64                 ; (BUF+64: $0240)
        LDY #2
        JSR SETNAM
        LDX #mm9-mm8-1
mm6:    LDA mm8,X
        STA BUF,X
        DEX
        BPL mm6
        JMP BUF
mm8:    LDA #0                  ; (at BUF: the program loads over us)
        LDX TXTTAB
        LDY TXTTAB+1
        JSR LOAD
        BCS mm8e
        STX VARTAB
        STY VARTAB+1
        JSR LNKPRG
        JSR RUNC
        JMP NEWSTT
mm8e:   TAX
        JMP (IERROR)
mm9:
mk_quit: JSR $C003
        JMP sys_quit
mk_sl:  .byte 0,0,0
mk_sh:  .byte 0,0,0
mk_dh:  .byte $CB,$9C,$8F
mk_n:   .byte $0C,$0D,0
'''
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
TKR: .res 1
TKE: .res 1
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
        a, c, b, d = (open(o + x, 'rb').read() for x in ('.a', '.c', '.b', '.d'))
        return a, c, b, d, b''.join(open(o + x, 'rb').read() for x in ('.e', '.f', '.g', '.h', '.i'))   # (fini.inc, ilin.inc's)


# what RUN "NAME" keeps with the text (fe.asm, kpback): the sum, the shell
# above us, the drive, how; the file's name, whether it is saved; right before it
KEPT = dict(KPSUM=2, KPID=3, KPUP=1, KPDEV=1, KPHOW=1, CURLEN=1, CURDEV=1, CURNM=16, CHGD=1)


def variables(c, used):
    """comp.asm's variables (its last part) that the code names"""
    out = []
    for m in re.finditer(r'^(\w+):\s+\.res (\d+)', c[c.index('; ---------------- not in the file'):], re.M):
        if m[1] not in KEPT and re.search(r'\b%s\b' % m[1], used):
            out.append('%s: .res %s' % (m[1], m[2]))
    return '\n'.join(out) + '\n'


def source(a, c, b, d, e):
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
    x = '        LDA LCH\n        CMP #13\n        BEQ lo_eol\n'       # (a BASIC program's file: fe.asm)
    assert load.count(x) == 1
    load = load.replace(x, '        LDA LCH\n        CMP #1\n        BNE lo1a\n        JMP lotok\nlo1a:\n' + x)
    for x, y in (('CPX #80', 'CPX #250'), ('CUT TO 80', 'CUT TO 250'), ('IBUF', 'LNBUF')):
        assert x in load
        load = load.replace(x, y)
    whole = whole[:i] + load + whole[j:]
    zp, comp = whole.split('\n;@@\n')
    comp += open(os.path.join(D, 'fe.asm')).read().replace('PROGHDR_BYTES', '.byte ' + ','.join('$%02X' % b for b in ph)) + VARS
    for n, x in (('placer', d), ('finish2', e)):
        comp += n + ':\n' + ''.join(
            '        .byte ' + ','.join('$%02X' % y for y in x[i:i + 16]) + '\n' for i in range(0, len(x), 16))
    boot = '''
CLEN = %d
RLEN = %d
boot:   JSR sys_init            ; first thing: what we change is kept
        LDA R6510
        AND #$FE
        STA R6510
        LDX #$20                ; what RUN "NAME" left at $A000 (fe.asm, kpback)
        LDY #0
        STY PTR
        STY ARG
        LDA #>MEM_UNDERBASIC
        STA PTR+1
        LDA #>KTMP
        STA ARG+1
bt2:    LDA (PTR),Y
        STA (ARG),Y
        INY
        BNE bt2
        INC PTR+1
        INC ARG+1
        DEX
        BNE bt2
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
bttop:  .byte $A0,$C0,$90
btpag:  .byte %d,%d,%d
''' % (len(a), len(c), len(a) // 256, len(c) // 256, len(b) // 256)
    rom = open(os.path.join(D, '..', '..', 'common', 'rom.inc')).read()
    for n in ('RESLST', 'LNKPRG', 'RUNC', 'NEWSTT', 'TXTTAB', 'VARTAB', 'FNADR'):
        head += re.search(r'^%s\s+= \$\w+' % n, rom, re.M)[0] + '\n'
    head += re.search(r'^FNLEN\s+= \$\w+', rom, re.M)[0].replace('FNLEN', 'KFNLEN') + '\n'
    lbl = {n: v for v, n in re.findall(r'^al 00(\w+) \.(\w+)$', open(os.path.join(D, 'core.lbl')).read(), re.M)}
    head += 'KTMP = $%04X\n' % KTMP + ''.join('%s = $%s\n' % (n.upper(), lbl[n]) for n in ('rout', 'rfind', 'reuout', 'reupg', 'reubk'))
    kept = ''.join('%s: .res %d\n' % x for x in KEPT.items())
    return head + 'HDRLEN = %d\n' % len(fh) + zp + MKMAIN + rt + boot + comp + variables(cs, comp) + kept + 'payload:\nSRC:\n'


def build():
    fbuild.setup(False)
    a, c, b, d, e = core()
    a, c, b = a + bytes(-len(a) % 256), c.ljust(0xC00, b'\0'), b.ljust(0xD00, b'\0')
    src, text = parts.take(source(a, c, b, d, e), 'B', True)
    code, syms = Assembler(fbuild.BASE).assemble(src)
    assert (len(c), len(b)) == (0xC00, 0xD00), 'MAKE counts on these'
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code + a + c + b
    prg = parts.finish(prg, syms, text, 'B', open(os.path.join(D, 'names.asm')).read())
    assert syms['payload'] + len(a) + len(c) + len(b) <= KTMP, 'boot would write over the copy'
    open(os.path.join(D, 'cbasic.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms, a, c + b


if __name__ == '__main__':
    prg, s, a, c = build()
    print('CBASIC.R64: %d bytes (%d blocks); the editor to $%04X, the compiler %d bytes, the runtime %d; %d bytes for'
          ' source and program' % (len(prg), (len(prg) + 253) // 254, s['SRC'], len(a), len(c), s['SRCTOP'] - s['SRC'] - 1))
