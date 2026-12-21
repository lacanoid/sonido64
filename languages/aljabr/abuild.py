#!/usr/bin/env python3
"""Assemble RUN64 ALJABR64 into ALJABR.R64 (docs/ALJABR64.md, step 1: the
core): the program head (../build.py's), the runtime (../rt.asm, the parts
used: start, end, the NMI, print), the shell's pieces of ../comp.asm (KEEP,
BYE, the line typed, the F keys), then aljabr.asm. ../comp.asm and ../rt.asm
are read, not changed (as FORTH's fthbuild.py does).

aljabr.asm's text: p"..." in a .byte line is PETSCII as the lowercase
character set shows it (a-z $41-$5A, A-Z $C1-$DA); the memory map after
the code (registers, tables, stacks, the byte heap, the cells, the
bitmap) is worked out here (MAP)."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, expand
import build as fbuild

VERSION = '0.01'
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 ALJABR64, SYMBOLIC MATH, EXACT')]   # (.ALJ/R: with LOAD, step 4)
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?A PROGRAM MADE WITH RUN64 ALJABR64'
TOP = 0xBF00            # $BF00-$BFFF: the shell's (SHKEEP)
HEAPSZ = 0x1800         # the byte heap (bignums' digits) and the symbols, 6 KB

# rt.asm's parts ALJABR64 does not use, cut (FORTH 0.01's list): each from
# the first text to the second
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
COMP_PARTS = [('; shstart: KEEP', '; shrun:'), ('; shquit:', '; shadd:'),
              ('; fkwait:', '; ---------------- end of the shell'),
              ('more:   JSR STOP', 'edline:')]


def pet(s):
    """ASCII as PETSCII in the lowercase set"""
    out = []
    for ch in s:
        o = ord(ch)
        out.append(o - 32 if 'a' <= ch <= 'z' else o + 0x80 if 'A' <= ch <= 'Z' else o)
    return out


def ptext(src):
    def rep(m):
        return ','.join('$%02X' % b for b in pet(m.group(1)))
    return re.sub(r'\bp"([^"]*)"', rep, src)


def syms(src):
    """;@SYM LABEL NAME HANDLER [S] lines as symbol entries (4-aligned: the
    kind, a spare byte, then at the value LABEL: value, function, link,
    handler, the length (bit 7: a special form), the name); SYMLAST the
    newest"""
    out, prev = [], '0'
    for ln in src.split('\n'):
        m = re.match(r'^;@SYM\s+(\S+)\s+(\S+)\s+(\S+)\s*(S?)\s*$', ln)
        if ln.startswith(';@SYMEND'):
            out.append('SYMLAST = %s' % prev)
            continue
        if not m:
            out.append(ln)
            continue
        lab, name, h, sp = m.groups()
        b = pet(name)
        out += ['        .align 4', '%s_e: .byte 1,0' % lab, '        .word 0,0,%s,%s' % (prev, h),
                '        .byte $%02X,%s' % (len(b) | (0x80 if sp else 0), ','.join('$%02X' % c for c in b)),
                '%s = %s_e+2' % (lab, lab)]
        prev = lab
    return '\n'.join(out)


def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def runtime():
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read())
    rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')   # $02-$8F: ours
    for a, b in RT_CUT:
        i = rt.index(a)
        rt = rt[:i] + rt[rt.index(b, i):]
    return rt


def borrowed():
    c = open(os.path.join(D, '..', 'comp.asm')).read()
    return ''.join(section(c, a, b) for a, b in COMP_PARTS)


def tables():
    """dividing by 100 a byte at a time: (r*256)/100 and its remainder"""
    q = [r * 256 // 100 for r in range(100)]
    m = [r * 256 % 100 for r in range(100)]
    return ('d100q:  .byte ' + ','.join(map(str, q)) + '\n' +
            'd100r:  .byte ' + ','.join(map(str, m)) + '\n')


def memmap(kend):
    """after the code: page-aligned areas; the cells and their mark bitmap
    share the rest up to TOP"""
    a = (kend + 255) & 0xFF00
    m = {}
    for name, pages in (('DPG', 8), ('SQT', 8), ('ESTK', 2), ('BSTK', 1), ('HISTV', 2), ('DIGB', 2)):
        m[name] = a
        a += pages * 256
    m['GCTAB'] = a                              # bitpos's: a cell's low byte's
    a += 0x200                                  #  bit and byte, a page's byte
    m['HEAP0'] = a
    a += HEAPSZ
    m['HEAPTOP'] = a
    m['CELL0'] = a
    n = (TOP - a) * 8 // 33 // 64 * 64          # 4 bytes and a mark bit a cell; the end page-aligned
    m['NCELLS'] = n
    m['CELLEND'] = a + 4 * n
    m['MARKB'] = m['CELLEND']
    m['MAPEND'] = m['MARKB'] + n // 8
    m['NB8'] = n // 8
    m['CELLPG'] = m['CELL0'] >> 8
    assert m['MAPEND'] <= TOP and m['CELLEND'] & 0xFF == 0
    return m


def source(mp):
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    fh, ph, entry = fbuild.headers()
    head = 'PRGSTART = $%04X\n' % fbuild.BASE
    head += '        .byte ' + ','.join('$%02X' % b for b in fh) + '\n'
    head += 'entry:  JMP boot\n'
    boot = '\nHDRLEN = %d\nboot:   JSR sys_init\n        JMP cold\n' % len(fh)
    mapt = ''.join('%s = $%04X\n' % (k, v) for k, v in mp.items())
    alj = open(os.path.join(D, 'aljabr.asm')).read().replace('V0.01', VERSION)
    alj = syms(ptext(alj)).replace(';@TABLES', tables())
    return head + runtime() + boot + borrowed() + mapt + alj + 'kernend:\n'


def build():
    fbuild.setup(False)
    mp = memmap(0x3000)
    for _ in range(3):                  # the map follows the code's end
        src = source(mp)
        code, syms = Assembler(fbuild.BASE, defines={'KFILES'}).assemble(src)
        new = memmap(syms['kernend'])
        if new == mp:
            break
        mp = new
    assert memmap(syms['kernend']) == mp
    assert mp['CELL0'] & 0xFF == 0
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    open(os.path.join(D, 'aljabr.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build.asm'), 'w').write(src)
    open(os.path.join(D, 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms, mp


if __name__ == '__main__':
    prg, s, m = build()
    print('ALJABR.R64: %d bytes (%d blocks); the runtime $0801-$%04X, the core $%04X-$%04X (%d bytes);'
          ' the byte heap and symbols $%04X-$%04X; %d cells $%04X-$%04X; the bitmap to $%04X' % (
              len(prg), (len(prg) + 253) // 254, s['boot'], s['boot'], s['kernend'], s['kernend'] - s['boot'],
              m['HEAP0'], m['HEAPTOP'], m['NCELLS'], m['CELL0'], m['CELLEND'], m['MAPEND']))
