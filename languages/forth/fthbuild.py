#!/usr/bin/env python3
"""Assemble RUN64 FORTH into FORTH.R64 (docs/FORTH.md, step 2): the program
head (../build.py's), the runtime (../rt.asm, the parts used: the file API
too), the shell's and the editor's pieces of ../comp.asm (KEEP, BYE, the
arguments, the numbered lines, LIST's loop and the CRSR scrolling, LOAD,
SAVE, DIR, RENUM), then forth.asm with the dictionary's headers made from
its ";@ NAME FLAGS" lines. ../comp.asm and ../rt.asm are read, not changed."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, expand
import build as fbuild

VERSION = '0.02'
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 FORTH, A TOY FORTH INTERPRETER'), (22, '.FTH/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?A PROGRAM MADE WITH RUN64 FORTH'
FLAGS = {'I': 0x80, 'L': 0x20}

# rt.asm's parts FORTH does not use, cut: each from the first text to the
# second (a label still used makes the assembly fail)
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', '; ---------------- intrinsic subroutines'),
          ('rt_poke: JSR took', 'sndinit: LDA #15'),
          ('rt_fopen: JSR rt_fclose', '.endif\n; qfnam'),
          ('; qfnam: SETNAM', '.ifdef KFILES\n; rt_fin, rt_fout'),
          ('rt_clk: PHP', '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]
# comp.asm's: the listing and its scrolling, the arguments and more, the
# numbered lines, RENUM, LIST's loop, the files (LOAD, SAVE, DIR), the shell
COMP_PARTS = [('; prline: the line at Z1', 'docmd:  TSX'),
              ('; the arguments (run64', 'edline: JSR next'),
              ('el1:    LDY #0', '; ---------------- commands'),
              ('ll3:    LDA #<SRC', 'c_run:  LDA TOK'),
              ('c_renum: LDA #<SRC', '; ---------------- files'),
              ('; a name typed without a dot gets', '; LOAD "NAME": a PETSCII'),
              ('lnamed: JSR rt_prs', '; SAVE "NAME": the text'),
              ('csv3:   STX FNLEN', '; MAKE "NAME": compile'),
              ('c_dir:  JSR open15', '; ---------------- the shell'),
              ('; shstart: KEEP', '; shrun:'), ('; shquit:', '; shadd:'),
              ('; fkwait:', '; ---------------- end of the shell')]
# LOAD's and SAVE's buffer: the dictionary's free room, HERE up to the source
LDBUF = """ldbuf:  LDA DP
        STA RBP
        LDA DP+1
        STA RBP+1
        SEC
        LDA #<DLIM
        SBC DP
        STA RBN
        LDA #>DLIM
        SBC DP+1
        STA RBN+1
        LDA #0
        STA RSTOP
        RTS
"""

def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def runtime():
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read())
    rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')   # $02-$8F: ours and the stacks
    for a, b in RT_CUT:
        i = rt.index(a)
        rt = rt[:i] + rt[rt.index(b, i):]
    return rt


def borrowed():
    c = open(os.path.join(D, '..', 'comp.asm')).read()
    c = ''.join(section(c, a, b) for a, b in COMP_PARTS)
    c = c.replace('edscrl: STA EDK', 'edscr2: STA EDK')       # (forth.asm's edscrl: the editor's only)
    c = c.replace('s_ext:  .byte ".FOR"', 's_ext:  .byte ".FTH"')
    old = section(c, 'ldbuf:  LDA #<LDBUF', '.endif')
    return c.replace(old, LDBUF)


def headers(src):
    """the ;@ lines as headers: the link, the length and flags, the name,
    an inline word's length (its code up to the next header, less the RTS)"""
    out, n, prev = [], 0, '0'
    for ln in src.split('\n'):
        m = re.match(r'^;@(END)?\s*(\S*)\s*(\S*)\s*$', ln)
        if not m:
            out.append(ln)
            continue
        if n:
            out.append('zend%d:' % n)
        if m.group(1):
            out.append('zlast = zh%d' % n)
            continue
        n += 1
        name, fl = m.group(2), m.group(3)
        assert 0 < len(name) < 32, name
        f = sum(FLAGS[c] for c in fl)
        out.append('zh%d:    .word %s' % (n, prev))
        out.append('        .byte $%02X,%s' % (len(name) | f, ','.join('$%02X' % ord(c) for c in name)))
        if f & 0x20:
            out.append('        .byte zend%d-zc%d-1' % (n, n))
        out.append('zc%d:' % n)
        prev = 'zh%d' % n
    return '\n'.join(out), n


def source():
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    fh, ph, entry = fbuild.headers()
    head = 'PRGSTART = $%04X\n' % fbuild.BASE
    head += '        .byte ' + ','.join('$%02X' % b for b in fh) + '\n'
    head += 'entry:  JMP boot\n'
    boot = '\nHDRLEN = %d\nboot:   JSR sys_init\n        JMP cold\n' % len(fh)
    fth = open(os.path.join(D, 'forth.asm')).read().replace('V0.01', 'V' + VERSION)
    fth, n = headers(fth)
    return head + runtime() + boot + borrowed() + fth, n


def build():
    fbuild.setup(False)
    src, n = source()
    code, syms = Assembler(fbuild.BASE, defines=set()).assemble(src)
    for i in range(1, n + 1):           # an inline word ends with its RTS
        if code[syms['zh%d' % i] + 2 - fbuild.BASE] & 0x20:
            assert code[syms['zend%d' % i] - 1 - fbuild.BASE] == 0x60, 'word %d: no RTS last' % i
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    open(os.path.join(D, 'forth.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build.asm'), 'w').write(src)
    return prg, syms, n


if __name__ == '__main__':
    prg, s, n = build()
    lim = s.get('DLIM', 0x9800)
    print('FORTH.R64: %d bytes (%d blocks); the runtime $0801-$%04X, the kernel $%04X-$%04X (%d words, %d bytes,'
          ' variables from $%04X); the dictionary $%04X-$%04X (%d bytes free); the source $%04X-$BF00;'
          ' the stacks $30-$8F (48 cells)' % (
              len(prg), (len(prg) + 253) // 254, s['boot'], s['boot'], s['kernend'], n,
              s['kernend'] - s['boot'], s['GLX'], s['kernend'], lim, lim - s['kernend'], lim))
