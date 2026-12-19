#!/usr/bin/env python3
"""Assemble RUN64 FORTH into FORTH.R64 (step 1, the kernel: docs/FORTH.md):
the program head (../build.py's), the runtime (../rt.asm, the parts used),
the shell's pieces of ../comp.asm (KEEP, BYE, the line typed), then
forth.asm with the dictionary's headers made from its ";@ NAME FLAGS"
lines. ../comp.asm and ../rt.asm are read, not changed."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, expand
import build as fbuild

VERSION = '0.01'
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 FORTH, A TOY FORTH INTERPRETER')]   # (.FTH/R: step 2, with LOAD)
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
          ('; ---------------- files, the drive', '; io_slow: 1 MHz'),
          ('rt_fopen: STA FLFN', '; rt_fclall: every file closed'),
          ('rt_clk: PHP', '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]
# comp.asm's: the shell (KEEP, the launcher, BYE), the line typed, more
COMP_PARTS = [('; shstart: KEEP', '; shrun:'), ('; shquit:', '; shadd:'),
              ('; fkwait:', '; ---------------- end of the shell'),
              ('more:   JSR STOP', 'edline:')]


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
    return ''.join(section(c, a, b) for a, b in COMP_PARTS)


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
    code, syms = Assembler(fbuild.BASE, defines={'KFILES'}).assemble(src)
    for i in range(1, n + 1):           # an inline word ends with its RTS
        if code[syms['zh%d' % i] + 2 - fbuild.BASE] & 0x20:
            assert code[syms['zend%d' % i] - 1 - fbuild.BASE] == 0x60, 'word %d: no RTS last' % i
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    open(os.path.join(D, 'forth.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build.asm'), 'w').write(src)
    return prg, syms, n


if __name__ == '__main__':
    prg, s, n = build()
    print('FORTH.R64: %d bytes (%d blocks); the runtime $0801-$%04X, the kernel $%04X-$%04X (%d words, %d bytes);'
          ' the dictionary $%04X-$BF00 (%d bytes free); the stacks $30-$8F (48 cells)' % (
              len(prg), (len(prg) + 253) // 254, s['boot'], s['boot'], s['kernend'], n,
              s['kernend'] - s['boot'], s['kernend'], 0xBF00 - s['kernend']))
