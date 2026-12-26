#!/usr/bin/env python3
"""Assemble RUN64 FORTRAN into FORTRAN.R64 (a run64 app: docs/RESOURCES.md).

The file starts as run64's prog_info (common/proginfo.inc) makes it:
  10 SYS<entry>
  20 REMX <the letters>              (REMX: $8F 'X' ' ', docs/RESOURCES.md)
  21.. REMX <resource lines>         (the title, the extension it opens)
  $00 $00, "PI", the letters, $00, then the code.
MAKE swaps in a second header of the same length for the programs it makes
(their own title and letters, entry rt_main) while it saves them."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asm6502 import Assembler, c128names, expand

VERSION = '0.25'                     # (0.23: a long line's two rows in the scrolled listing; empty rows past the end; C= + CRSR down, right)
VERSION128 = '0.27'                 # the C128 build's (0.16: 80 columns; 0.17: MOUSE; 0.18: the file's name; 0.19: 2-D arrays, NOTE, DATA; 0.20: the drives at 1 MHz; 0.21: COMPILING...; 0.22: LOADING...; 0.23: the file API; 0.24: bank 1; 0.25: as 0.23)
COMPBASE = 0x6000
# the C128 mode's build (python3 build.py c128: fortran128.prg): at $1C01,
# BASIC 7's start, with the guard line 9 (common/proginfo.inc); RAM 0 to
# $BFFF while it runs (rt.asm, sys_init). 0.24 (FBANK1): the compiler at
# the top (COMPBASE worked out, build()), the source where the programs
# go, in bank 1 while they are compiled and run (comp.asm, s1out)
C128 = False
BASE = 0x0801

FORT_LETTERS = '+PNCEIODAJKLTH #TB'
FORT_LINES = [(21, '?RUN64 FORTRAN, A TOY FORTRAN COMPILER'), (22, '.FOR/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?A PROGRAM MADE WITH RUN64 FORTRAN'
REM = 0x8F
REMX = bytes([REM]) + b'X '      # a resource line's start


def header(letters, lines, entry):
    """BASIC lines at $0801 as prog_info writes them; returns bytes."""
    allines = [(20, letters)] + lines
    out = bytearray()
    addr = BASE
    if C128:                            # 9 IF PEEK(65534)<>23 THEN PRINT "C128 MODE ONLY":END
        g = bytes([0x8B, 0xC2]) + b'(65534)' + bytes([0xB3, 0xB1]) + b'23' + bytes([0xA7, 0x99, 0x22]) \
            + b'C128 MODE ONLY' + bytes([0x22]) + b':' + bytes([0x80, 0])
        nxt = addr + 4 + len(g)
        out += bytes([nxt & 255, nxt >> 8, 9, 0]) + g
    sysline = bytes([0x9E]) + str(entry).encode() + b'\0'
    nxt = addr + len(out) + 4 + len(sysline)
    out += bytes([nxt & 255, nxt >> 8, 10, 0]) + sysline
    for num, text in allines:
        body = REMX + text.encode('ascii') + b'\0'
        nxt = addr + len(out) + 4 + len(body)
        out += bytes([nxt & 255, nxt >> 8, num & 255, num >> 8]) + body
    out += b'\0\0' + b'PI' + letters.encode('ascii') + b'\0'
    return bytes(out)


def headers():
    n = len(PROG_LETTERS)
    plet = PROG_LETTERS + ' ' * (len(FORT_LETTERS) - n)
    # one program line as long as the compiler's two lines together
    want = sum(5 + len(REMX) + len(t) for _, t in FORT_LINES) - 5 - len(REMX)
    ptitle = PROG_TITLE.ljust(want)
    entry = 2061
    for _ in range(3):                       # the SYS digits settle at once
        f = header(FORT_LETTERS, FORT_LINES, entry)
        entry = BASE + len(f)
    f = header(FORT_LETTERS, FORT_LINES, entry)
    p = header(plet, [(21, ptitle)], entry)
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
        LDA #<payload
        STA PTR
        LDA #>payload
        STA PTR+1
        LDA #<$%04X
        STA ARG
        LDA #>$%04X
        STA ARG+1
        LDX #>CSIZE
        INX
        LDY #0
bt1:    LDA (PTR),Y
        STA (ARG),Y
        INY
        BNE bt1
        INC PTR+1
        INC ARG+1
        DEX
        BNE bt1
        JMP cold
payload:
        .org $%04X
''' % (("LDBUF = $1300                   ; (0.24) LOAD's and SAVE's buffer: the 128's free low RAM\nLDBUFN = $0900"
        if C128 else "LDBUF = rt_end                  ; (0.80) LOAD's and SAVE's buffer: the programs' room\nLDBUFN = $%04X-rt_end" % COMPBASE),
       len(fh), COMPBASE, COMPBASE, COMPBASE, COMPBASE)
    comp = open(os.path.join(d, 'comp.asm')).read()
    comp = comp.replace('PROGHDR_BYTES', '.byte ' + ','.join('$%02X' % b for b in ph))
    rt = expand(open(os.path.join(d, 'rt.asm')).read()).replace('DATATOP = $5000', 'DATATOP = $%04X' % COMPBASE)
    if C128:                            # (0.24) $30-$50 too: the bank copy's loop
        rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 79')
    if C128:
        comp = comp.replace('shname: .byte "FORTRAN.R64"', 'shname: .byte "FORTRAN128"')
    comp = comp.replace('RUN64 FORTRAN V0.10', ('RUN64 FORTRAN128 V' + VERSION128) if C128 else ('RUN64 FORTRAN V' + VERSION))
    return head + rt + boot + comp, entry


def setup(c128):
    """The C64's build, or the C128 mode's."""
    global C128, BASE, COMPBASE
    C128, BASE, COMPBASE = c128, (0x1C01 if c128 else 0x0801), (0x6800 if c128 else 0x6000)


def assemble():
    src, entry = source()
    if C128:
        asm = Assembler(BASE, defines={'C128', 'FORTRAN', 'FMOUSE', 'MKEYS', 'FBANK1'}, names=c128names())
    else:
        asm = Assembler(BASE, defines={'FORTRAN', 'FMOUSE', 'MKEYS'})
    return asm.assemble(src)


def build(outdir='.', c128=False):
    global COMPBASE
    setup(c128)
    code, syms = assemble()
    if C128:                            # (0.24) the compiler and its tables up to $BF00
        COMPBASE = (0xBF00 - (syms['TBLEND'] - COMPBASE)) & 0xFF00
        code, syms = assemble()
        assert syms['TBLEND'] <= 0xBF00
    prg = bytes([BASE & 255, BASE >> 8]) + code
    open(os.path.join(outdir, 'fortran128.prg' if C128 else 'fortran.r64'), 'wb').write(prg)
    return prg, syms


if __name__ == '__main__':
    prg, s = build(c128='c128' in sys.argv[1:])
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
    assert s['SRC'] < 0xB000, "no room for source"
    assert s['payload'] + (s['compend'] - COMPBASE) < COMPBASE, "payload overlaps its destination"
