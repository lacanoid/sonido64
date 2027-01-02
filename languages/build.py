#!/usr/bin/env python3
"""Assemble RUN64 FORTRAN into FORTRAN.R64 (a run64 app: docs/RESOURCES.md).

The file starts as run64's prog_info (common/proginfo.inc) makes it:
  10 SYS<entry>
  20 REMX <the letters>              (REMX: $8F 'X' ' ', docs/RESOURCES.md)
  21.. REMX <resource lines>         (the title, the extension it opens)
  $00 $00, "PI", the letters, $00, then the code.
MAKE swaps in a second header of the same length for the programs it makes
(their own title and letters, entry rt_main) while it saves them."""
import re, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asm6502 import Assembler, c128names, expand
import editor as edit
import parts

VERSION = '0.29'                     # (0.23: a long line's two rows in the scrolled listing; empty rows past the end; C= + CRSR down, right)
VERSION128 = '0.31'                 # the C128 build's (0.16: 80 columns; 0.17: MOUSE; 0.18: the file's name; 0.19: 2-D arrays, NOTE, DATA; 0.20: the drives at 1 MHz; 0.21: COMPILING...; 0.22: LOADING...; 0.23: the file API; 0.24: bank 1; 0.25: as 0.23)
COMPBASE = 0x5C00
COVL = 0x4E00                       # COMPLEX's part of the compiler, below its tables (cplx.asm)
HLPAT = 0x4000                      # HELP's text, below that (cplx.asm)
COML = 0x4650                       # COMMON's and PARAMETER's, with its tables, below that (comm.asm)
# a program in parts (obj.asm): the pages of FORTRAN.LIB's two pieces, and of
# the map of a part's first pass below the first
SEG1N, SEG2N = 10, 7
OBXCN = 608                         # objstay.asm's room, and 128 behind it
# the C128 mode's build (python3 build.py c128: fortran128.prg): at $1C01,
# BASIC 7's start, with the guard line 9 (common/proginfo.inc); RAM 0 to
# $BFFF while it runs (rt.asm, sys_init). 0.24 (FBANK1): the compiler at
# the top (COMPBASE worked out, build()), the source where the programs
# go, in bank 1 while they are compiled and run (comp.asm, s1out)
C128 = False
BASE = 0x0801

FORT_LETTERS = '+PNCEIODAJKLTH #TEBI'
FORT_LINES = [(21, '?RUN64 FORTRAN, A TOY FORTRAN COMPILER'), (22, '.FOR/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?MADE WITH RUN64 FORTRAN'
REM = 0x8F
REMX = bytes([REM]) + b'X '      # a resource line's start


def pack6(src):
    """HELP's text (cplx.asm, between ;@PACK and ;@END) as 6 bits a character"""
    i, j = src.index(';@PACK\n'), src.index(';@END\n')
    text = ''
    for l in src[i + 7:j].split('\n')[:-1]:
        for m in re.finditer(r'"([^"]*)"|(\d+)', l):
            text += m[1] if m[1] is not None else chr(int(m[2]))
    assert not set(text) & set('\\^') and all(c == '\r' or 32 <= ord(c) < 96 for c in text)
    bits = ''.join('{:06b}'.format({'\r': 60, '^': 62}.get(c, ord(c) - 32)) for c in text + '^')
    bits += '0' * (-len(bits) % 8)
    b = [int(bits[k:k + 8], 2) for k in range(0, len(bits), 8)]
    return src[:i] + ''.join('        .byte ' + ','.join('$%02X' % x for x in b[k:k + 16]) + '\n' for k in range(0, len(b), 16)) + src[j + 6:]


# the compiler from the file to its place, the last page first (the file
# reaches past COMPBASE); real.asm's part before it to $C000
BOOT_COPY = '''
.ifdef FREAL
        LDA #<payov             ; cplx.asm's parts under the I/O
        STA PTR
        LDA #>payov
        STA PTR+1
        LDA #0
        STA ARG
        LDA #$D0
        STA ARG+1
        LDX #>payload-payov+255
        LDY #0
        SEI
        LDA R6510
        PHA
        AND #$FC
        STA R6510
bt0:    LDA (PTR),Y
        STA (ARG),Y
        INY
        BNE bt0
        INC PTR+1
        INC ARG+1
        DEX
        BNE bt0
        PLA
        STA R6510
        CLI
        LDA #<payreal
        STA PTR
        LDA #>payreal
        STA PTR+1
        LDA #<RL0
        STA ARG
        LDA #>RL0
        STA ARG+1
        LDX #>RREND-RL0+255
        LDY #0
bt1:    LDA (PTR),Y
        STA (ARG),Y
        INY
        BNE bt1
        INC PTR+1
        INC ARG+1
        DEX
        BNE bt1
.endif
        LDA #<payload
        STA PTR
        CLC
        LDA #>payload
        ADC #>CSIZE
        STA PTR+1
        LDA #<COMPBASE
        STA ARG
        CLC
        LDA #>COMPBASE
        ADC #>CSIZE
        STA ARG+1
        LDX #>CSIZE
        INX
        LDY #0
bt2:    DEY
        LDA (PTR),Y
        STA (ARG),Y
        TYA
        BNE bt2
        DEC PTR+1
        DEC ARG+1
        DEX
        BNE bt2
.ifdef FREAL
        LDX #>ED1END-HLPAT+255  ; HELP's text
bt3:    LDA payio,Y
bt4:    STA HLPAT,Y
        INY
        BNE bt3
        INC bt3+2
        INC bt4+2
        DEX
        BNE bt3
        JSR pcwhere             ; where FORTRAN.LIB is
.endif
'''
REAL = '''
payreal:
        .org $C000
BOOTREAL
        .org payreal+RREND-RL0
COVL = $%04X
COML = $%04X
HLPAT = $%04X
BOOTCPLX
'''


def header(letters, lines, entry, draw=False):
    """BASIC lines at $0801 as prog_info writes them; returns bytes. draw: (C128) a
    program made for $4001, behind the bitmap (docs/languages/CBASIC.md, The bitmap)"""
    allines = [(20, letters)] + lines
    out = bytearray()
    addr = BASE
    if C128:                            # 9 IF PEEK(65534)<>23 THEN PRINT "C128 MODE ONLY":END
        g = bytes([0x8B, 0xC2]) + b'(65534)' + bytes([0xB3, 0xB1]) + b'23' + bytes([0xA7, 0x99, 0x22]) \
            + b'C128 MODE ONLY' + bytes([0x22]) + b':' + bytes([0x80, 0])
        nxt = addr + 4 + len(g)
        out += bytes([nxt & 255, nxt >> 8, 9, 0]) + g
    # 10 GRAPHIC CLR:SYS (C128; common/proginfo.inc: loaded at $4001, moved here)
    sysline = (b'\xDE\x9C:' if C128 else b'') + bytes([0x9E]) + str(entry).encode() + b'\0'
    if draw:                            # 10 GRAPHIC 1,1:BANK 0:SYS ...
        sysline = b'\xDE1,1:\xFE\x020:\x9E' + str(entry).encode() + b'\0'
    nxt = addr + len(out) + 4 + len(sysline)
    out += bytes([nxt & 255, nxt >> 8, 10, 0]) + sysline
    for num, text in allines:
        body = REMX + text.encode('ascii') + b'\0'
        nxt = addr + len(out) + 4 + len(body)
        out += bytes([nxt & 255, nxt >> 8, num & 255, num >> 8]) + body
    out += b'\0\0' + b'PI' + letters.encode('ascii') + b'\0'
    return bytes(out)


def made_icon(title):
    """a made program's icon (docs/DESK.md, Icons): a card, its language's name on it"""
    name = {'FORTRAN': 'FOR', 'COBOL': 'CBL', 'APL': 'APL', 'FORTH': 'FTH', 'CBASIC': 'BAS', 'MASM64': 'ASM', 'XBASE': 'DBF',
            'SNOBOL': 'SNO', 'PROLOG': ' PL', 'ALJABR64': 'ALJ'}[title.split()[-1]]
    return ['%#5[     /#1 ' + name + ' ', '%#5[   /#1' + name]


def madelines(title, icons, want):
    """the title and the first of the icons that there is room for, `want` bytes together"""
    over = 5 + len(REMX)
    for i in icons:
        room = want - 2 * over - len(i)
        if room >= len(title):
            return [(21, title.ljust(room)), (4352, i)]
    return [(21, title.ljust(want - over))]


def rehead(prg, title, icons, letters=None):
    """a made program's title, icon and letters exchanged, where they are"""
    p, lines = 2, {}
    while prg[p] | prg[p + 1]:
        n = (prg[p] | prg[p + 1] << 8) - (prg[0] | prg[1] << 8) + 2
        lines[prg[p + 2] | prg[p + 3] << 8] = (p, n)
        p = n
    a = lines[20][0]
    old = prg[a + 4 + len(REMX):lines[20][1] - 1].decode('ascii')
    let = (letters or old.rstrip()).ljust(len(old))
    want = p - lines[20][1]
    out, addr = bytearray(prg[:a]), (prg[0] | prg[1] << 8) + a - 2
    for num, t in [(20, let)] + madelines(title, icons, want):
        body = REMX + t.encode('ascii') + b'\0'
        addr += 4 + len(body)
        out += bytes([addr & 255, addr >> 8, num & 255, num >> 8]) + body
    assert len(out) == p and prg[p + 2:p + 4] == b'PI' and prg[p + 4:p + 4 + len(old)].decode('ascii') == old
    return bytes(out) + b'\0\0PI' + let.encode('ascii') + prg[p + 4 + len(old):]


def headers():
    n = len(PROG_LETTERS)
    plet = PROG_LETTERS + ' ' * (len(FORT_LETTERS) - n)
    # the program's lines as long as the compiler's together
    want = sum(5 + len(REMX) + len(t) for _, t in FORT_LINES)
    plines = madelines(PROG_TITLE, made_icon(PROG_TITLE), want)
    entry = 2061
    for _ in range(3):                       # the SYS digits settle at once
        f = header(FORT_LETTERS, FORT_LINES, entry)
        entry = BASE + len(f)
    f = header(FORT_LETTERS, FORT_LINES, entry)
    p = header(plet, plines, entry)
    assert len(f) == len(p) and BASE + len(f) == entry
    return f, p, entry


def source():
    d = os.path.dirname(os.path.abspath(__file__))
    fh, ph, entry = headers()
    head = 'PRGSTART = $%04X\n' % BASE
    head += '        .byte ' + ','.join('$%02X' % b for b in fh) + '\n'
    head += 'entry:  JMP boot\n'
    boot = '''
OBJ = rt_end
%s
HDRLEN = %d
CSIZE = compend-$%04X
boot:   JSR sys_init            ; first thing: what we change is kept
%s        JMP cold
.ifdef FREAL
PCWHERE
.endif
%s        .org $%04X
''' % (("LDBUF = $1300                   ; (0.24) LOAD's and SAVE's buffer: the 128's free low RAM\nLDBUFN = $0900\nEDPAT = LDBUF"
        if C128 else "LDBUF = rt_end                  ; (0.80) LOAD's and SAVE's buffer: the programs' room\nEDPAT = rt_end\nLDBUFN = $%04X-rt_end" % COMPBASE),
       len(fh), COMPBASE, BOOT_COPY.replace('COMPBASE', '$%04X' % COMPBASE), 'payload:\n' if C128 else REAL % (COVL, COML, HLPAT), COMPBASE)
    if not C128:
        real, main = open(os.path.join(d, 'real.asm')).read().split(';@MAIN\n')
        boot = boot.replace('BOOTREAL', real).replace('BOOTCPLX', pack6(open(os.path.join(d, 'cplx.asm')).read()).replace('COMMPART\n', open(os.path.join(d, 'comm.asm')).read()))
    boot = boot.replace('PCWHERE\n', open(os.path.join(d, 'pcwhere.inc')).read())
    comp = edit.take('FORTRAN128' if C128 else 'FORTRAN', EXT='".FOR"', FILE='"FORTRAN128"' if C128 else '"FORTRAN.R64"',
                     BANNER='"     **** RUN64 FORTRAN%s V%s ****"' % (('128', VERSION128) if C128 else ('', VERSION)),
                     TITLE='" A TOY FORMULA TRANSLATOR FOR THE C%s",13," TYPE HELP FOR HELP"' % ('128' if C128 else '64'))
    if not C128:
        for n in (1, 2):
            boot = boot.replace('EDPART%d\n' % n, edit.PARTS[n])
    assert comp.count(';@INCL\n') == 1
    i = comp.index('; ---------------- a program in several files')     # (never run with BASIC's ROM in)
    j = comp.index('; ----------------\n', i)
    files, comp = comp[i:j], comp[:i] + comp[j:]
    i = comp.index('lsnum:  LDA EDM')
    j = comp.index('lsn5:   JMP el5\n') + len('lsn5:   JMP el5\n')
    files, comp = files + comp[i:j], comp[:i] + comp[j:]
    comp = comp.replace(';@INCL\n', files + open(os.path.join(d, 'incl.asm')).read() + (open(os.path.join(d, 'comm.asm')).read() if C128 else ''))
    comp = comp.replace(';@OBJ\n', open(os.path.join(d, 'obj.asm')).read())
    comp = comp.replace('REALMAIN\n', '' if C128 else main)
    e1 = ph.index(b'#T ') + 2           # (MAKE writes an E there, #TE, for a program with REALs)
    head += 'PHE1 = %d\nPHE2 = %d\n' % (e1, ph.index(b'#T ', e1) + 2)
    comp = comp.replace('PROGHDR_BYTES', '.byte ' + ','.join('$%02X' % b for b in ph))
    rt = open(os.path.join(d, 'rt.asm')).read()
    assert rt.count('\nrt_nl: ') == 1
    rt = expand(rt.replace('\nrt_nl: ', '\n' + open(os.path.join(d, 'fmt.asm')).read() + 'rt_nl: ')).replace('DATATOP = $5000', 'DATATOP = $%04X' % COMPBASE)
    if C128:                            # (0.24) $30-$50 too: the bank copy's loop
        rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 79')
    return segs() + head + rt + boot + comp, entry


def segs():
    """where FORTRAN.LIB's pieces go (pages): SEG1 and the map below COMMON's part, SEG2 below the
    compiler's tables; the C128's both below the compiler"""
    top2 = COMPBASE - (160 if C128 else 2080 + 128)             # (below OBX)
    top1, maps = (top2 - OBXCN >> 8, 5) if C128 else (COML >> 8, 3)
    top2 >>= 8
    return ''.join('%s = $%04X\n' % x for x in (
        ('SEG1N', SEG1N), ('SEG2N', SEG2N), ('SEG1H', top1 - SEG1N), ('SEG2H', top2 - SEG2N), ('BMAPH', top1 - SEG1N - maps),
        ('LIBBH', (parts.BANK1 >> 8) - SEG1N - SEG2N - 2), ('SEG1', top1 - SEG1N << 8), ('SEG2', top2 - SEG2N << 8),
        ('OBXCN', OBXCN), ('OBXH', COMPBASE - (160 if C128 else 2208) - OBXCN >> 8)))


def library(syms):
    """the two pieces, whole pages"""
    d = os.path.dirname(os.path.abspath(__file__))
    names = ''.join('%s = $%04X\n' % (k, v) for k, v in syms.items()
                    if isinstance(v, int) and 0 <= v < 0x10000 and re.match(r'[A-Za-z]\w*$', k))
    asm = lambda at: Assembler(at, defines={'C128', 'FBANK1'} if C128 else {'FREAL'})
    stay = open(os.path.join(d, 'objstay.asm')).read()
    b, s = asm(syms['OBXC']).assemble(names + stay)
    assert len(b) <= OBXCN - 107, 'objstay.asm: %d bytes' % len(b)
    assert syms['OBXC'] & 255 == 0
    syms['_STAY'] = len(b)
    out = [bytes(b) + bytes(512 - len(b))]
    for f, h, n in (('objmake.asm', 'SEG1H', SEG1N), ('objlink.asm', 'SEG2H', SEG2N)):
        src = open(os.path.join(d, f)).read()
        for l in re.findall(r'^(\w+)(?=:| +=)', src, re.M):
            assert l not in syms, '%s: %s is a name of the compiler' % (f, l)
        b, s = asm(syms[h] * 256).assemble(names + src)
        assert len(b) <= n * 256, '%s: %d bytes' % (f, len(b))
        out.append(bytes(b) + bytes(n * 256 - len(b)))
        syms['_' + h] = len(b)
    return out


def setup(c128):
    """The C64's build, or the C128 mode's."""
    global C128, BASE, COMPBASE
    C128, BASE, COMPBASE = c128, (0x1C01 if c128 else 0x0801), (0x6800 if c128 else 0x5C00)


def assemble():
    global TEXT
    src, entry = source()
    if C128:
        src, TEXT = parts.take(src, 'F', 2, pages=4, c128=True)
        asm = Assembler(BASE, defines={'C128', 'FORTRAN', 'FMOUSE', 'MKEYS', 'INCL', 'FBANK1'}, names=c128names())
    else:
        asm = Assembler(BASE, defines={'FORTRAN', 'FMOUSE', 'MKEYS', 'INCL', 'FREAL'})
    return asm.assemble(src)


def build(outdir='.', c128=False):
    global COMPBASE
    setup(c128)
    code, syms = assemble()
    if C128:                            # (0.24) the compiler and its tables up to $BF00
        COMPBASE = (0xBF00 - (syms['TBLEND'] - COMPBASE)) & 0xFF00
        code, syms = assemble()
        assert syms['TBLEND'] <= 0xBF00
    if not C128:                        # sumck's sums of real.asm's and cplx.asm's bytes, as shadd adds them up
        code = bytearray(code)
        at = syms['payload'] - BASE + syms['rsum'] - COMPBASE + 4
        for f, n in (('payreal', syms['RREND'] - syms['RL0']), ('payov', syms['COVEND'] - COVL),
                     ('payrt', syms['CXEND'] - syms['CXR']), ('paycm', syms['CMEND'] - COML), ('payhl', syms['NGVARS'] - syms['HLPEND']), ('payed2', syms['ED2END'] - syms['EDPAT']), ('payio', syms['HLPEND'] - HLPAT)):
            a = b = 0
            for x in code[syms[f] - BASE:syms[f] - BASE + n]:
                a = (a + x) & 255
                b = (b + a) & 255
            code[at:at + 2] = [a, b]
            at += 6
        code = bytes(code)
    lib = library(syms)
    off = lambda a: a - COMPBASE + syms['payload'] - BASE
    code = bytearray(code)              # FORTRAN.LIB's mark: this compiler's sum (obid)
    v = sum((i % 251 + 1) * b for i, b in enumerate(code)) & 0xFFFF
    at = off(syms['obid']) + 2
    assert code[at - 2:at + 2] == b'FL\0\0'
    code[at:at + 2] = [v & 255, v >> 8]
    mark = bytes(code[at - 2:at + 2])
    if C128:
        for n, b in enumerate(lib):
            v = 0
            for x in b:
                v += x
                v = (v & 255) + (v >> 8)
            code[off(syms['obsgs']) + n] = v
    code = bytes(code)
    prg = bytes([BASE & 255, BASE >> 8]) + code
    if C128:
        prg = parts.finish(prg, syms, TEXT, 'F', edit.parts(), pages=4, c128=True, before=b''.join(lib),
                           where=lambda a: a - COMPBASE + syms['payload'] if a >= COMPBASE else a)
    open(os.path.join(outdir, 'fortran128.prg' if C128 else 'fortran.r64'), 'wb').write(prg)
    if not C128:
        open(os.path.join(outdir, 'fortran.lib'), 'wb').write(mark + b''.join(lib))
    return prg, syms


if __name__ == '__main__':
    prg, s = build(c128='c128' in sys.argv[1:])
    print('parts (FORTRAN.LIB): %d, %d (of %d) and %d bytes of %d and %d' % (s['_SEG1H'], s['_STAY'], OBXCN - 107, s['_SEG2H'], SEG1N * 256, SEG2N * 256))
    if C128:
        print("FORTRAN128: %d bytes (%d blocks); runtime $%04X-$%04X; compiler $%04X-$%04X (%d bytes);"
              " tables to $%04X; the source, then the programs, $%04X-$%04X (%d bytes; the source in"
              " bank 1 at $%04X while they run)" % (len(prg), (len(prg) + 253) // 254, BASE, s['rt_end'],
              COMPBASE, s['compend'], s['compend'] - COMPBASE, s['TBLEND'], s['rt_end'], COMPBASE,
              COMPBASE - s['rt_end'], s['SRC1']))
        sys.exit(0)
    print("%s: %d bytes (%d blocks); runtime $%04X-$%04X; compiler $%04X-$%04X (%d bytes);"
          " tables to $%04X; source $%04X-$BFFF (%d bytes); programs $%04X-$%04X" % (
              'FORTRAN128' if C128 else 'FORTRAN.R64',
              len(prg), (len(prg) + 253) // 254, BASE, s['rt_end'], COMPBASE, s['compend'],
              s['compend'] - COMPBASE, s['SRC'], s['SRC'], 0xC000 - s['SRC'], s['rt_end'], COMPBASE))
    print("  REAL at $C000-$%04X: the programs' part %d bytes, the compiler's %d; variables to $%04X; free as the"
          " editor shows it: %d source, %d code" % (s['RREND'], s['RLEND'] - 0xC000, s['RREND'] - s['RLEND'],
          s['RVEND'], s['SRCTOP'] - s['SRC'] - 1, COMPBASE - s['rt_end']))
    print("  COMPLEX: the programs' part $%04X-$%04X (%d bytes), the compiler's $%04X-$%04X (%d), with HELP under"
          " the I/O, $D000-$%04X" % (s['CXR'], s['CXTOP'], s['CXTOP'] - s['CXR'], COVL, s['COVEND'], s['COVEND'] - COVL,
          s['IOCM']))
    print("  COMMON, PARAMETER: $%04X-$%04X (%d bytes), tables to $%04X; under the I/O to $%04X" % (
          COML, s['CMEND'], s['CMEND'] - COML, s['CMTEND'], s['IOCM'] + s['CMEND'] - COML))
    assert s['ED1END'] <= COML, "HELP reaches COMMON's part"
    assert s['CMTEND'] <= COVL, "COMMON's tables reach COMPLEX's part"
    assert COVL + (s['COVEND'] - COVL + 255 & 0xFF00) <= s['OBXC'], "COMPLEX's part (whole pages) reaches objstay.asm's"
    assert COML + (s['CMEND'] - COML + 255 & 0xFF00) <= COVL, "COMMON's part (whole pages) reaches COMPLEX's"
    print('  under the I/O to $%04X: COMMON to $%04X, the editor: %d, %d bytes' % (s['IOED2'] + s['ED2END'] - s['EDPAT'], s['IOED2'], s['ED1END'] - s['HLPEND'], s['ED2END'] - s['EDPAT']))
    assert s['IOED2'] + s['ED2END'] - s['EDPAT'] <= 0xDD00, "under the I/O: the clipboard's page"
    assert s['SRC'] < 0xB000, "no room for source"
    assert s['RVEND'] <= 0xCC00, "REAL reaches xdos64's memory"
    assert s['inclbeg'] <= 0xA000, "the compiler under BASIC's ROM"    # (INCLUDE's part never has it in)
