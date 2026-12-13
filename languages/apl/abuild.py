#!/usr/bin/env python3
"""Assemble RUN64 APL into APL.R64: the runtime (../rt.asm), a few pieces of
the FORTRAN editor (../comp.asm) and of COBOL's decimal arithmetic
(../cobol/cob.asm), and the interpreter (apl1-4.asm), with its font."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler
import build as fbuild
from cobol.cbuild import basback
from glyphs import glyph_table

VERSION = '0.12'
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 APL, A TOY APL INTERPRETER'), (22, '.APL')]
PROG_LETTERS = '+PNCEIOJKH #TB'
PROG_TITLE = '?A PROGRAM MADE WITH RUN64 APL'
MAXSYM = 64
VEND = 0x8400
ARENA, ARENAEND = 0x8400, 0xB200      # the arena and the tables run under BASIC's ROM
BSSORG = 0xB200
SPILLN = 1024

# variables of more than 2 bytes
SIZES = dict(NUMBUF=24, DIGBUF=12, IBUF=90, IBUF2=90, LBUF=256, FNAME=20, OPNBUF=24,
             STBUF=42, ESTK=256, FRAMES=16*48, SPILL=1024, SYMIX=256, NAME=20, PWID=82, CMDW=10, CARG=8, DA=5, DB=5, DC=5, FL0=5,
             FL1=5, ACC=5, qu_zp=142)
ONE = set()

def headers():
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    return fbuild.headers()

def section(text, start, end):
    a = text.index(start)
    b = text.index(end, a)
    return text[a:b]

LABEL = re.compile(r'^([A-Za-z_][A-Za-z0-9_]*):', re.M)
EQU = re.compile(r'^([A-Za-z_][A-Za-z0-9_]*)\s*=', re.M)

def labels(t):
    return set(LABEL.findall(t)) | set(EQU.findall(t))

def borrowed():
    c = open(os.path.join(D, '..', 'comp.asm')).read()
    ed = section(c, 'getargs: LDA BUF', '; more (run64')
    ed += section(c, 'more:   JSR STOP', 'edline:')
    ed += section(c, 'movf:   LDY #0', 'insgap:')
    ed += section(c, '; a name typed without a dot', '; LOAD "NAME"')
    ed += section(c, 'hswap:  LDX #0', 'c_bye:')
    ed += section(c, '; lookup NAME in table at Z0', 'chkname:')
    ed = ed.replace('s_ext:  .byte ".FOR"', 's_ext:  .byte ".APL"')
    cb = open(os.path.join(D, '..', 'cobol', 'cob.asm')).read()
    m = section(cb, 'add32:  CLC', 'oppow:')
    m += section(cb, 'p10t:   .word', '; the value stack')
    m += section(cb, 'fmtlit: LDA RA+3', "; an item's value RA")
    m += section(cb, 'parsestr: JSR rzero', '; ====')
    m += section(cb, 'sgnra:  LDA RA+3', '; [IS] [NOT]')
    # sdiv10 is used by opmul
    if 'sdiv10:' not in m:
        m += section(cb, 'sdiv10:', '\n\n') + '\n'
    return ed, m

def rename(chunk, taken, tag):
    """the chunk's own labels that are taken elsewhere get a prefix"""
    own = labels(chunk)
    for l in sorted(own & taken, key=len, reverse=True):
        chunk = re.sub(r'(?<![A-Za-z0-9_])%s(?![A-Za-z0-9_])' % l, tag + l, chunk)
    return chunk

def ident_uses(t):
    out = set()
    for line in t.split('\n'):
        line = re.sub(r'"[^"]*"', '', line)
        line = re.sub(r"'.'", '', line)
        line = line.split(';')[0]
        line = LABEL.sub('', line).strip()
        if not line or line.startswith('.byte') or line.startswith('.word') and False:
            pass
        parts = line.split(None, 1)
        if len(parts) < 2:
            continue
        op, rest = parts
        if op.startswith('.') and op not in ('.byte', '.word'):
            continue
        if '=' in line and not op.startswith('.') and op.upper() not in MNEM:
            rest = line.split('=', 1)[1]
        for w in re.findall(r'[A-Za-z_][A-Za-z0-9_]*', rest):
            if w in ('X', 'Y', 'A'):
                continue
            out.add(w)
    return out

MNEM = set('''ADC AND ASL BCC BCS BEQ BIT BMI BNE BPL BRK BVC BVS CLC CLD CLI CLV CMP CPX CPY
DEC DEX DEY EOR INC INX INY JMP JSR LDA LDX LDY LSR NOP ORA PHA PHP PLA PLP ROL ROR RTI RTS
SBC SEC SED SEI STA STX STY TAX TAY TSX TXA TXS TYA'''.split())

def source():
    fh, ph, entry = headers()
    head = '        .byte ' + ','.join('$%02X' % b for b in fh) + '\n'
    head += 'entry:  JMP boot\n'
    rt = open(os.path.join(D, '..', 'rt.asm')).read()
    rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')
    rt = basback(rt)
    boot = '''
HDRLEN = %d
boot:   JSR sys_init
        JMP cold
''' % len(fh)
    apl = [open(os.path.join(D, 'apl%d.asm' % i)).read() for i in (1, 2, 3, 4)]
    ed, m = borrowed()
    taken = labels(head + rt + boot + ''.join(apl))
    ed = rename(ed, taken, 'e_')
    m = rename(m, taken | labels(ed), 'k_')
    glyphs = 'glyphs: ' + glyph_table() + '\n'
    tail = 'proghdr: .byte ' + ','.join('$%02X' % b for b in ph) + '\n'
    tail += 'codeend:\n        .align 256\nSYMS:   .res %d\nVBASE:\n' % (MAXSYM * 20)
    chunks = [head + rt + boot, apl[0], ed, m, apl[1], apl[2], apl[3], glyphs, tail]
    eq = '''
MAXSYM = %d
MAXFRM = 48
SPILLN = %d
VEND = $%04X
ARENA = $%04X
ARENAEND = $%04X
OBJ = autorun
''' % (MAXSYM, SPILLN, VEND, ARENA, ARENAEND)
    body = ''.join(chunks)
    defined = labels(body + eq) | labels(rt) | {'VCOMPACT'}
    used = ident_uses(body)
    need = sorted(u for u in used - defined if u not in MNEM)
    low = [u for u in need if u != u.upper()]
    if low:
        raise SystemExit('undefined routines: ' + ' '.join(low))
    bss = '\n        .bss\n        .org $%04X\n' % BSSORG
    for n in need:
        bss += '%s: .res %d\n' % (n, SIZES.get(n, 2))
    bss += 'BSSEND:\n'
    return chunks, eq, bss, entry, need

def split(t):
    parts = re.split(r'(?=\n; ----------------)', t)
    return [p for p in parts if p.strip()]

def assemble_with_hole(chunks, eq, bss):
    """the font's place, $3800-$3FFF: the chunks that fit go before it"""
    fixed = chunks[:2]
    movable = []
    for c in chunks[2:-1]:
        movable += split(c)
    tail = chunks[-1]
    # each piece's size: assembled once, a marker before each
    marked = ''.join(fixed) + ''.join('zzmark%d:\n' % i + c for i, c in enumerate(movable)) + 'zzmark%d:\n' % len(movable) + tail
    _, s0 = Assembler(0x0801).assemble(marked + eq + 'VCOMPACT = $7000\n' + bss)
    size = [s0['zzmark%d' % (i + 1)] - s0['zzmark%d' % i] for i in range(len(movable))]
    pc = s0['zzmark0']
    before, after = [], []
    for i in sorted(range(len(movable)), key=lambda i: -size[i]):
        if pc + size[i] <= 0x3800 - 8:
            before.append(i)
            pc += size[i]
        else:
            after.append(i)
    before.sort(); after.sort()
    src = ''.join(fixed) + ''.join(movable[i] for i in before) + '        .padto $3800\n        .padto $4000\n' \
        + ''.join(movable[i] for i in after) + tail
    code, syms = Assembler(0x0801).assemble(src + eq + 'VCOMPACT = $7000\n' + bss)
    vb = syms['VBASE']
    vc = vb + (VEND - vb) * 3 // 4
    src2 = src + eq + 'VCOMPACT = $%04X\n' % vc + bss
    code, syms = Assembler(0x0801).assemble(src2)
    return src2, code, syms

def build(outdir=D):
    chunks, eq, bss, entry, need = source()
    src, code, syms = assemble_with_hole(chunks, eq, bss)
    open(os.path.join(D, 'build.asm'), 'w').write(src)
    prg = bytes([0x01, 0x08]) + code[:syms['VBASE'] - 0x0801]
    open(os.path.join(outdir, 'apl.r64'), 'wb').write(prg)
    return prg, syms

if __name__ == '__main__':
    chunks, eq, bss, entry, need = source()
    if '-v' in sys.argv:
        print(' '.join(need))
    prg, s = build()
    print('APL.R64: %d bytes (%d blocks); code $0801-$%04X; symbols $%04X; variables $%04X-$%04X; arena $%04X-$%04X; tables $%04X-$%04X' % (
        len(prg), (len(prg) + 253) // 254, s['codeend'], s['SYMS'], s['VBASE'], VEND, ARENA, ARENAEND, BSSORG, s['BSSEND']))
    assert s['BSSEND'] <= 0xC000
