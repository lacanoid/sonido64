#!/usr/bin/env python3
"""Assemble RUN64 XBASE into XBASE.R64 (docs/languages/XBASE.md): the program head
(../build.py's), the runtime (../rt.asm, the parts used: the file API, the
clock, print), pieces of ../editor.asm (the arguments, DIR, the shell, the line
typed), then xbase.asm. ../editor.asm and ../rt.asm are read, not changed.

xbase.asm's short forms: p"..." in a .byte line and .prs "...", .err "..."
are PETSCII as the lowercase set shows it (| a RETURN); .movw A,B a word
moved, .movi N,B a constant to a word, .nil A a word 0, .incw A a word + 1;
JEQ JNE JCC JCS JMI JPL far branches; #WID the screen's columns (the C128:
40 or 80), .stp the screen's byte at PTR, .stl, .ldl the last row's.
    python3 xbuild.py         xbase.r64, build.lbl
    python3 xbuild.py c128    xbase128.prg, build128.lbl: the C128's own mode"""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, AsmError, expand, c128names
import editor as edit
import build as fbuild
import parts

VERSION = '0.03'
TOP = 0xBF00            # $BF00-$BFFF: the shell's (SHKEEP)
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 XBASE, A TOY DBASE'), (22, '.DBF/R .XB64/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?MADE WITH RUN64 XBASE'

# rt.asm's parts XBASE does not use, cut: each from the first text to the second
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', '; ---------------- intrinsic subroutines'),
          ('rt_poke: JSR took', 'sndinit: LDA #15'),
          (".ifdef FORTRAN\n; ---------------- FORTRAN's (0.15)", '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]
COMP_PARTS = [('; the arguments (run64', 'edline: JSR ednum'), ('movf:   LDY #0', 'insgap:'),
              ('; the drive\'s error channel: DSC', '; open FNAME for reading as file 2'),
              ('c_dir1: JSR open15', '; ---------------- the shell'),
              ('; shstart: KEEP', '; shrun:'), ('; shquit:', '; shadd:'),
              ('; fkwait:', '; ---------------- end of the shell')]
FARS = [0]
FAR = dict(JEQ='BNE', JNE='BEQ', JCC='BCS', JCS='BCC', JMI='BPL', JPL='BMI')


def pet(s):
    """ASCII as PETSCII in the lowercase set: a-z $41-$5A, A-Z $C1-$DA; | a RETURN"""
    out = []
    for ch in s:
        o = ord(ch)
        out.append(o - 32 if 'a' <= ch <= 'z' else o + 0x80 if 'A' <= ch <= 'Z' else 13 if ch == '|' else o)
    return ','.join('$%02X' % b for b in out)


def macros(src):
    src = '\n'.join(l for l in src.split('\n') if l[:1] != ';' or l.startswith((';@', '; -----')))
    n = [0]
    I = '\n        '
    lda = lambda e, p: 'LDA #%s%s' % ('<>'[p], e)
    def far(m):
        n[0] += 1
        return '%s far%d%sJMP %s\nfar%d:' % (FAR[m.group(1)], n[0], I, m.group(2), n[0])
    def incw(m):
        n[0] += 1
        return 'INC %s%sBNE inw%d%sINC %s+1\ninw%d:' % (m.group(1), I, n[0], I, m.group(1), n[0])
    c128 = fbuild.C128
    for a, b, k in (('.stp', 'STA (PTR),Y', 'JSR xst'), ('.stl', 'STA SCREEN+960,Y', 'JSR xst'), ('.ldl', 'LDA SCREEN+960,Y', 'JSR xld'),
                    ('#WID2+1', '#38', 'SCW2'), ('#WID2', '#37', 'SCW3'), ('#WID1', '#39', 'SCW1'), ('#WID', '#40', 'SCW')):
        src = src.replace(a, k if c128 else b)
    if c128:
        src = src.replace('FSIZE  = FTOP-FTAB', 'FTOP   = $BF00                  ; (as bank 0: above it the KERNAL)\nFSIZE  = FTOP-FTAB')
    left = re.findall(r'^.*\b(?:STA|LDA) \(PTR\),Y', src, re.M)          # the screen: only brcopy's 40-column loop, xst, xld
    assert not c128 or len(left) == 3, left
    src = re.sub(r'\.movw ([\w+]+),([\w+]+)', r'LDA \1' + I + r'STA \2' + I + r'LDA \1+1' + I + r'STA \2+1', src)
    src = re.sub(r'\.movi ([\w+]+),(\w+)', lambda m: I.join([lda(m[1], 0), 'STA ' + m[2], lda(m[1], 1), 'STA %s+1' % m[2]]), src)
    src = re.sub(r'\.nil (\w+)', r'LDA #0' + I + r'STA \1' + I + r'STA \1+1', src)
    src = re.sub(r'\.incw (\w+)', incw, src)
    src = re.sub(r'\b(J(?:EQ|NE|CC|CS|MI|PL)) (\w+)', far, src)
    src = re.sub(r'\.err "([^"]*)"', lambda m: 'JSR err' + I + '.byte ' + pet(m[1]) + ',0', src)
    src = re.sub(r'\.prs "([^"]*)"', lambda m: 'JSR rt_prs' + I + '.byte ' + pet(m[1]) + ',0', src)
    return re.sub(r'\bp"([^"]*)"', lambda m: pet(m[1]), src)


def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def source():
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    fh, ph, entry = fbuild.headers()
    head = 'PRGSTART = $%04X\n        .byte ' % fbuild.BASE + ','.join('$%02X' % b for b in fh) + '\nentry:  JMP boot\n'
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read()).replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')
    for a, b in RT_CUT:
        i = rt.index(a)
        rt = rt[:i] + rt[rt.index(b, i):]
    c = edit.take('XBASE128' if fbuild.C128 else 'XBASE')
    comp = ''.join(section(c, a, b) for a, b in COMP_PARTS)
    x = open(os.path.join(D, 'xbase.asm')).read().replace('V0.01', 'V' + VERSION)
    x = 'TOPMEM = $%04X\n' % TOP + x
    x = macros(x)
    code, bss = x.split(';@BSS\n')
    boot = '\nboot:   JSR sys_init\n        JMP cold\n'
    # the zero page first (asm6502: a zero page name before its use)
    i = code.index('; ---------------- start, prompt')
    if fbuild.C128:
        bss = bss128(bss)
    return head + code[:i] + rt + boot + comp + code[i:] + 'codeend:\n' + bss


# (C128) these in the 128's free low RAM, $1300-$1BFF
LOW = 'LINE LOCB EB VSTK FLD GETS GPIC'.split()


def bss128(bss):
    low = ''
    for n in LOW:
        m = re.search(r'^%s:.*\n' % n, bss, re.M)
        low += m[0]
        bss = bss.replace(m[0], '')
    i = bss.index('TAB:\n') + 5
    return bss[:i] + '        .org $1300\n' + low + 'LOWEND:\n' + bss[i:]


def build(c128=False):
    fbuild.setup(c128)
    src = source()
    if not c128:
        src, helptext = parts.take(src, 'X')
    open(os.path.join(D, 'build128.asm' if c128 else 'build.asm'), 'w').write(src)
    inv = dict(BEQ='BNE', BNE='BEQ', BCC='BCS', BCS='BCC', BMI='BPL', BPL='BMI')
    lines, n = expand(src).split('\n'), 0
    while True:                         # a branch out of range: the other way round a JMP
        try:
            code, syms = (Assembler(fbuild.BASE, defines={'C128'}, names=c128names()) if c128 else Assembler(fbuild.BASE)).assemble('\n'.join(lines))
            break
        except AsmError as e:
            bad = re.findall(r'^line (\d+) \((?:[^\n]*)\): branch out of range', str(e), re.M)
            if not bad:
                raise
        for i in map(int, bad):
            n += 1
            m = re.match(r'(\w+:)?\s*(\w+)\s+(\w+)', lines[i - 1])
            lines[i - 1] = '%s %s lb%d\n JMP %s\nlb%d:' % (m[1] or '', inv[m[2]], n, m[3], n)
        lines = '\n'.join(lines).split('\n')
    FARS[0] = n
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    if c128:
        prg = prg[:2 + syms['codeend'] - fbuild.BASE]
        assert syms['boot'] < 0x4000 and syms['LOWEND'] <= 0x1C00       # (BASIC's ROM is in at the SYS)
    else:
        prg = parts.finish(prg, syms, helptext, 'X')
    open(os.path.join(D, 'xbase128.prg' if c128 else 'xbase.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build128.lbl' if c128 else 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms


if __name__ == '__main__':
    c128 = 'c128' in sys.argv[1:]
    prg, s = build(c128)
    print(('XBASE128' if c128 else 'XBASE.R64') + ': %d bytes (%d blocks); the runtime to $%04X, the code to $%04X; the variables to $%04X;'
          ' %d bytes for the table and the programs' % (len(prg), (len(prg) + 253) // 254, s['boot'], s['codeend'],
                                                        s['TAB'], s['TOPMEM'] - s['TAB'])
          + (' (%d for the table, in bank 1)' % (s['FTOP'] - s['FTAB']) if c128 else ''))
