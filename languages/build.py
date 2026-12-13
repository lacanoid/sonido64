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
from asm6502 import Assembler

VERSION = '0.12'
COMPBASE = 0x6000

FORT_LETTERS = '+PNCEIODAJKLTH #TB'
FORT_LINES = [(21, '?RUN64 FORTRAN, A TOY FORTRAN COMPILER'), (22, '.FOR')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?A PROGRAM MADE WITH RUN64 FORTRAN'
REM = 0x8F
REMX = bytes([REM]) + b'X '      # a resource line's start


def header(letters, lines, entry):
    """BASIC lines at $0801 as prog_info writes them; returns bytes."""
    allines = [(20, letters)] + lines
    out = bytearray()
    addr = 0x0801
    sysline = bytes([0x9E]) + str(entry).encode() + b'\0'
    nxt = addr + 4 + len(sysline)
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
        entry = 0x0801 + len(f)
    f = header(FORT_LETTERS, FORT_LINES, entry)
    p = header(plet, [(21, ptitle)], entry)
    assert len(f) == len(p) and 0x0801 + len(f) == entry
    return f, p, entry


def source():
    d = os.path.dirname(os.path.abspath(__file__))
    fh, ph, entry = headers()
    head = '        .byte ' + ','.join('$%02X' % b for b in fh) + '\n'
    head += 'entry:  JMP boot\n'
    boot = '''
OBJ = rt_end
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
''' % (len(fh), COMPBASE, COMPBASE, COMPBASE, COMPBASE)
    comp = open(os.path.join(d, 'comp.asm')).read()
    comp = comp.replace('PROGHDR_BYTES', '.byte ' + ','.join('$%02X' % b for b in ph))
    rt = open(os.path.join(d, 'rt.asm')).read().replace('DATATOP = $5000', 'DATATOP = $%04X' % COMPBASE)
    comp = comp.replace('RUN64 FORTRAN V0.10', 'RUN64 FORTRAN V' + VERSION)
    return head + rt + boot + comp, entry


def build(outdir='.'):
    src, entry = source()
    code, syms = Assembler(0x0801).assemble(src)
    prg = bytes([0x01, 0x08]) + code
    open(os.path.join(outdir, 'fortran.r64'), 'wb').write(prg)
    return prg, syms


if __name__ == '__main__':
    prg, s = build()
    print("FORTRAN.R64: %d bytes (%d blocks); runtime $0801-$%04X; compiler $%04X-$%04X (%d bytes);"
          " tables to $%04X; source $%04X-$BFFF (%d bytes); programs $%04X-$%04X" % (
              len(prg), (len(prg) + 253) // 254, s['rt_end'], COMPBASE, s['compend'],
              s['compend'] - COMPBASE, s['SRC'], s['SRC'], 0xC000 - s['SRC'], s['rt_end'], COMPBASE))
    assert s['SRC'] < 0xB000, "no room for source"
    assert s['payload'] + (s['compend'] - COMPBASE) < COMPBASE, "payload overlaps its destination"
