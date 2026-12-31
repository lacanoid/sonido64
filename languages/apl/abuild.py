#!/usr/bin/env python3
"""Assemble RUN64 APL into APL.R64: the runtime (../rt.asm), a few pieces of
the FORTRAN editor (../comp.asm) and of COBOL's decimal arithmetic
(../cobol/cob.asm), and the interpreter (apl1-4.asm), with its font."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, c128names, expand
from gates import gates
import build as fbuild
import parts
from cobol.cbuild import basback
from glyphs import glyph_table

VERSION = '0.25'                    # (0.20: CRSR up/down scroll the listing; 0.21: a long line's rows kept, empty rows past the end, C= + CRSR down, right)
LETTERS = '+PNCEIODAJKLTH #TEB'         # (0.24: E, its tables at $C000)
LINES = [(21, '?RUN64 APL, A TOY APL INTERPRETER'), (22, '.APL/R')]
PROG_LETTERS = '+PNCEIOJKH #TEB'
PROG_TITLE = '?MADE WITH RUN64 APL'
MAXSYM = 64
VEND = 0x9900
ARENA, ARENAEND = 0x9900, 0xBE00      # the arena and the tables run under BASIC's ROM
# (0.18: the arena's end a page down, $B200 to $B100: 256 bytes more for the tables;
# 0.20: both a page up again, the arena's 9.25 KB kept: the tables 174 bytes
# smaller since 0.80, so the workspace takes the page the scrolling needs)
# (0.24: the arena's end a page up too: a 30 by 30 product needs its 9.25 KB;
# SPILL 128 bytes less for it, still 48 calls deep)
# the C128 mode's build (abuild.py c128: apl128.prg): at $1C01, the code
# 5 KB higher, so the workspace and the arena share what is left to $B200
# (the arena kept big enough for a 30 by 30 outer product and one more;
# 0.24: $8E00, a page more for the workspace (the paging keys, faster calls);
# 0.16: $8D00, the workspace given back half of what 80 columns took;
# 0.17: $8C00, the workspace near only for functions' texts: the data in
# bank 1, $0400-$BFFF)
C128_VEND = 0xA900                  # (0.20: the scrolling took a page; given back from the arena: the user, "Give it the page";
                                    # 0.21: two more, the near room for functions' texts kept, LIFESND's 360 bytes;
                                    # 0.24: one more, for the paging keys and the faster calls)
# (C128, 0.17) the stacks and the name index in $1300-$1BFF, the 128's free
# low RAM (docs/C128.md), so the arena reaches $BB00, the tables after it
C128_RS = ['LBUF', 'IBUF', 'IBUF2']    # (0.24) in the RS-232 buffers and the sprites, $0C00-$0FFF
C128_LOW = ['SPILL', 'FRAMES', 'ESTK', 'SYMIX', 'PWID', 'STBUF']
# (0.24: the KERNAL's ROM is out while APL runs, in for each call of it
# (gates()): the arena goes on to $D000, 9.25 KB; the tables,
# which the KERNAL reads names from, below it)
C128_ARENA, C128_ARENAEND = 0xAB00, 0xD000
# (C64, 0.24: the tables from $B300 to $C000-$CBFF, the editor's region
# (letter E; FORTRAN's REALs are there too), so the arena ends at $BE00:
# room for the quick way's code (apl5.asm) and more workspace)
C64_VEND, C64_ARENAEND = 0x9900, 0xBE00
C64_TOP = ["LBUF", "IBUF", "IBUF2", "FNAME", "NUMBUF"]      # $BE00 up to SHKEEP
C128 = False

def asm():
    """the assembler for this build (C128: its names and .ifdef C128)"""
    base = fbuild.BASE
    return Assembler(base, defines={'C128', 'KFILES'}, names=c128names()) if C128 else Assembler(base, defines={'KFILES'})
BSSORG = 0xB200
SPILLN = 896

# variables of more than 2 bytes
SIZES = dict(NUMBUF=24, DIGBUF=12, IBUF=90, IBUF2=90, LBUF=256, FNAME=20, OPNBUF=24,
             STBUF=42, OUTB=4, ESTK=256, FRAMES=16*48, SPILL=896, SYMIX=256, NAME=20, PWID=82, CMDW=10, CARG=8, DA=5, DB=5, DC=5, FL0=5,
             FL1=5, ACC=5, qu_zp=142, FHDR=4, WSN=21, FXL=16, FXH=16)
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

def kfiles(text):
    """(KFILES) APL keeps its own KERNAL file calls: rt.asm's and comp.asm's
    file API parts left out before the label scans (no room, docs/FILEAPI.md)"""
    out, stack = [], []         # [this one KFILES's?, on]
    for ln in expand(text).split('\n'):
        w = ln.split(';', 1)[0].split()
        d = w[0].lower() if w else ''
        k = d in ('.ifdef', '.ifndef') and w[1] == 'KFILES'
        if d in ('.ifdef', '.ifndef'):
            stack.append([k, d == '.ifdef' if k else True])
            if k:
                continue
        elif d in ('.else', '.endif') and stack and stack[-1][0]:
            if d == '.else':
                stack[-1][1] = not stack[-1][1]
            else:
                stack.pop()
            continue
        elif d == '.endif':
            stack.pop()
        if all(on for _, on in stack):
            out.append(ln)
    return '\n'.join(out)

def borrowed():
    c = open(os.path.join(D, '..', 'comp.asm')).read()
    ed = section(c, 'getargs: LDA BUF', '; more (run64')
    ed += section(c, 'more:   JSR STOP', 'edline:')
    ed += section(c, 'movf:   LDY #0', 'insgap:')
    ed += section(c, '; a name typed without a dot', '; LOAD "NAME"')
    ed += section(c, 'hswap:  LDX #0', 'c_bye:')
    ed += section(c, '; lookup NAME in table at Z0', 'chkname:')
    ed = ed.replace('s_ext:  .byte ".FOR"', 's_ext:  .byte ".APL"')
    # )DIR: the .APL files; )DIR *: all (cmdarg's word)
    i, j = ed.index('c_dir:  LDY #0'), ed.index('c_dir1: ')
    ed = ed[:i] + "c_dir:  LDX FNLEN\n        DEX\n        BNE dra1\n        LDA FNAME\n        SEC\n        SBC #'*'\n        .byte $2C\ndra1:   LDA #1\n        STA EXTF\n" + ed[j:]
    # (0.24) nmleave: the workspace not saved: asked before RUN/STOP + RESTORE leaves
    lv = section(c, 'nmleave: LDX qu_sp', "; (nmleave's end")
    for x, y in (('CHGD', 'WSCH'), ('ql0:    JSR rt_prs', 'ql0:    JSR basout\n        JSR fontinit\n        JSR rt_prs'),
                 ('        LDA DEV\n        STA SVDEV\n        LDX CURLEN\n        BEQ qln\n        JMP csv3',
                  '        LDX WSNL\n        BEQ qln\n        LDX #0\n        STX FNLEN\n        JMP c_save'),
                 ('JMP csv1', 'JMP c_save')):
        assert x in lv
        lv = lv.replace(x, y)
    ed += lv
    # (0.20) edwait's edscrl: APL's own (apl4.asm), a name's lines;
    # (0.21) edend (C= + CRSR right, its qs8a APL's) and edcont from it
    ed += section(c, 'edend:  TXA', '; edprev:')
    ed += section(c, 'edcont:\n', '; esline:')
    cb = open(os.path.join(D, '..', 'cobol', 'cob.asm')).read()
    cb = re.sub(r'\.ifdef BIGNUM\n.*?\.endif\n', '', cb, flags=re.S)      # (0.26: COBOL's big numbers are not ours)
    cb = re.sub(r'\.ifndef BIGNUM\n(.*?)\.endif\n', r'\1', cb, flags=re.S)
    m = section(cb, 'add32:  CLC', 'oppow:')
    m += section(cb, 'p10t:   .word', '; the value stack')
    m += section(cb, 'fmtlit: LDX #10', "; an item's value RA")
    m += section(cb, 'parsestr: JSR rzero', '; ====')
    m += section(cb, 'sgnra:', '; [IS] [NOT]')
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
        line = re.sub(r'\$[0-9A-Fa-f]+', '', line)     # (0.80) $0A26 is no name A26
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

# the runtime's routines APL does not use (FORTRAN's and COBOL's
# arithmetic, comparisons, memory access, number input, rt_init), cut out:
# each from the first text to the second (each after an RTS or a JMP; a
# label still used makes the build fail)
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', 'sdprep:'),
          ('rt_pow: STA PWB', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', 'rt_stop:'), ('rt_abs: CPX', 'rt_peek:')]
# RUN/STOP in QUAD-WAIT or QUAD-SOUND: APL's INTERRUPT (not rt_stop's
# SAVESP, which only rt_init sets)
RT_BRK = ('bk1:    JSR rt_prs\n        .byte 13,"BREAK",13,0\n        JMP rt_stop', 'bk1:    JMP intr')

def rtstrip(rt):
    for a, b in RT_CUT:
        i = rt.index(a)
        j = rt.index(b, i)
        rt = rt[:i] + rt[j:]
    assert RT_BRK[0] in rt
    return rt.replace(*RT_BRK)

def source():
    fh, ph, entry = headers()
    head = 'PRGSTART = $%04X\n' % fbuild.BASE
    head += '        .byte ' + ','.join('$%02X' % b for b in fh) + '\n'
    head += 'entry:  JMP boot\n'
    rt = open(os.path.join(D, '..', 'rt.asm')).read()
    rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')
    rt = basback(rt)
    rt = kfiles(rt)
    rt = rtstrip(rt)
    boot = '''
HDRLEN = %d
boot:   JSR sys_init
        JMP cold
''' % len(fh)
    apl = [expand(open(os.path.join(D, 'apl%d.asm' % i)).read()) for i in (1, 2, 3, 4, 5)]
    if C128:
        apl[3] = apl[3].replace('shname: .byte "APL.R64"', 'shname: .byte "APL128"')
        assert 'CR_RAM0 = $0E ' in rt
        rt = rt.replace('CR_RAM0 = $0E ', 'CR_RAM0 = $3E ')       # (all RAM but the I/O)
    ed, m = borrowed()
    ed = kfiles(ed)
    taken = labels(head + rt + boot + ''.join(apl))
    ed = rename(ed, taken, 'e_')
    m = rename(m, taken | labels(ed), 'k_')
    glyphs = 'glyphs: ' + glyph_table() + '\n'
    tail = 'proghdr: .byte ' + ','.join('$%02X' % b for b in ph) + '\n'
    tail += 'codeend:\nSYMS:   .res %d\nVBASE:\n' % (MAXSYM * 20)
    chunks = [head + rt + boot, apl[0], ed, m, apl[1], apl[2], apl[4], apl[3], glyphs, tail]
    if C128:
        chunks = gates(chunks)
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
    need = sorted(u for u in used - defined if u not in MNEM and u not in c128names())
    low = [u for u in need if u != u.upper()]
    if low:
        raise SystemExit('undefined routines: ' + ' '.join(low))
    bss = ''
    low = C128_LOW + C128_RS
    if C128:                            # (the larger ones of the rest there too, 240 bytes)
        more, n = [], 0
        for k in sorted((k for k in need if k not in low), key=lambda k: -SIZES.get(k, 2)):
            if n < 240:
                more.append(k)
                n += SIZES.get(k, 2)
        low = low + more
        bss += '\n        .bss\n        .org $1300\n'
        for n in C128_LOW:
            bss += '%s: .res %d\n' % (n, SIZES[n])
        bss += 'LOWEND:\n        .org $0C00\n' + ''.join('%s: .res %d\n' % (n, SIZES.get(n, 2)) for n in C128_RS + more) + 'RSEND:\n'
    else:
        bss += '\n        .bss\n        .org $%04X\n' % ARENAEND
        for n in C64_TOP:
            bss += '%s: .res %d\n' % (n, SIZES[n])
        bss += 'LOWEND:\n'
    bss += '\n        .bss\n        .org $%04X\n' % BSSORG
    for n in need:
        if n not in (low if C128 else C64_TOP):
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
    _, s0 = asm().assemble(marked + eq + 'VCOMPACT = $7000\n' + bss)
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
    code, syms = asm().assemble(src + eq + 'VCOMPACT = $7000\n' + bss)
    vb = syms['VBASE']
    vc = vb + (VEND - vb) * 3 // 4
    src2 = src + eq + 'VCOMPACT = $%04X\n' % vc + bss
    code, syms = asm().assemble(src2)
    return src2, code, syms

def setup(c128):
    global C128, VEND, ARENA, ARENAEND, BSSORG
    fbuild.setup(c128)
    C128 = c128
    VEND = C128_VEND if c128 else C64_VEND
    ARENA = C128_ARENA if c128 else VEND
    ARENAEND = C128_ARENAEND if c128 else C64_ARENAEND
    BSSORG = VEND if c128 else 0xC000

def build(outdir=D, c128=False):
    setup(c128)
    chunks, eq, bss, entry, need = source()
    if not c128:
        i = [k for k, c in enumerate(chunks) if 'c_help: JSR rt_prs' in c][0]
        chunks[i], text = parts.take(chunks[i], 'A')
    src, code, syms = assemble_with_hole(chunks, eq, bss)
    if not c128:
        open(os.path.join(D, 'build.asm'), 'w').write(src)
    base = fbuild.BASE
    prg = bytes([base & 255, base >> 8]) + code[:syms['VBASE'] - base]
    if not c128:
        prg = parts.finish(prg, syms, text, 'A')
    open(os.path.join(outdir, 'apl128.prg' if c128 else 'apl.r64'), 'wb').write(prg)
    return prg, syms

if __name__ == '__main__':
    c128 = 'c128' in sys.argv[1:]
    setup(c128)
    chunks, eq, bss, entry, need = source()
    if '-v' in sys.argv:
        print(' '.join(need))
    prg, s = build(c128=c128)
    print('%s: %d bytes (%d blocks); code $%04X-$%04X; symbols $%04X; variables $%04X-$%04X; arena $%04X-$%04X; tables $%04X-$%04X' % (
        'APL128' if c128 else 'APL.R64', len(prg), (len(prg) + 253) // 254, fbuild.BASE, s['codeend'], s['SYMS'], s['VBASE'], VEND, ARENA, ARENAEND, BSSORG, s['BSSEND']))
    assert s['BSSEND'] <= (ARENA if c128 else 0xCC00)
    assert not c128 or s['RSEND'] <= 0x1000
    assert not c128 or max(v for k, v in s.items() if k.startswith('kg')) < 0x4000
    assert s['LOWEND'] <= (0x1C00 if c128 else 0xBFF0)
    assert s['VBASE'] >> 8 < VEND >> 8          # (shback's check)
