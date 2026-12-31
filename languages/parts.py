#!/usr/bin/env python3
"""Parts for the languages (docs/PROPOSALS.md, 2): what is seldom wanted lies
in the RAM under the I/O (MEM_UNDERIO, $D000-$DCFF) instead of in the room of
the programs. HELP's text is the first; a text is printed from there, letter
by letter, so it needs no place of its own.

A build calls take() on its joined source and finish() on the file:
  * take: c_help's (w_help's) text goes out of the source; `ioput`, which
    prints it, comes in.
  * finish: the text, and the code that puts it under the I/O, at the file's
    end, where the programs' room begins: once it has run, nothing of it is
    needed. `entry: JMP boot` goes there first; it puts the JMP right again,
    so what the language saves of itself (FORTH's SAVE-SYSTEM) starts as before.

The first byte there is the language's mark: another program may have used
that RAM since (docs/MEMORY.md, UNDERIO), and HELP says so then.
Not in C128 mode, where that RAM is another."""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asm6502 import Assembler

IO, IO_END = 0xD000, 0xDD00             # MEM_UNDERIO; above it the clipboard's page

IOPUT = '''
; (parts.py) HELP's text, from the RAM under the I/O
ioput:  LDA #0
        STA PTR
        LDA #$D0
        STA PTR+1
        JSR iorde
        CMP #%d                 ; ours?
        BNE iopu8
iopu1:  INC PTR
        BNE iopu2
        INC PTR+1
iopu2:  JSR iorde
        BEQ iopu9
        JSR CHROUT
        JMP iopu1
iopu8:  JSR rt_prs
        .byte "HELP IS GONE: START ME AGAIN",13,0
iopu9:  RTS
; iorde: A = the byte at PTR, from the RAM behind all (Z set: 0)
iorde:  LDY #0
        SEI
        LDA $01
        PHA
        AND #$FC
        STA $01
        LDA (PTR),Y
        TAX
        PLA
        STA $01
        CLI
        TXA
        RTS
'''

PUT = '''
ptboot: LDX #0                  ; the text under the I/O
        LDY #>ptend-pttext+255
        SEI
        LDA $01
        PHA
        AND #$FC
        STA $01
pt1:    LDA pttext,X
pt2:    STA $D000,X
        INX
        BNE pt1
        INC pt1+2
        INC pt2+2
        DEY
        BNE pt1
        PLA
        STA $01
        CLI
        LDA #<boot              ; the start as it is without this
        STA entry+1
        LDA #>boot
        STA entry+2
        JMP boot
'''


def take(src, mark):
    """(the source without HELP's text, the text's lines)"""
    m = re.findall(r'^[cw]_help: +JSR rt_prs$', src, re.M)
    assert len(m) == 1, 'HELP: %d times' % len(m)
    a = src.index(m[0])
    lines, n = src[a:].split('\n'), 1
    while re.match(r'\s+\.byte ', lines[n]):
        n += 1
    text = lines[1:n]
    assert re.search(r'(,|\.byte )0\s*$', text[-1]), 'HELP: where does its text end? ' + text[-1]
    return src[:a] + IOPUT % ord(mark) + m[0].replace('rt_prs', 'ioput') + '\n' + '\n'.join(lines[n:]), text


def finish(prg, syms, text, mark):
    """the file with its parts behind it"""
    base = prg[0] | prg[1] << 8
    at, org = 2 + syms['entry'] - base, base + len(prg) - 2
    assert prg[at:at + 3] == bytes([0x4C, syms['boot'] & 255, syms['boot'] >> 8]), 'entry: JMP boot?'
    names = ''.join('%s = $%04X\n' % (k, v) for k, v in syms.items()
                    if isinstance(v, int) and 0 <= v < 0x10000 and re.match(r'[A-Za-z]\w*$', k))
    code, s = Assembler(org).assemble(names + PUT + 'pttext: .byte %d\n' % ord(mark) + '\n'.join(text) + '\nptend:\n')
    assert s['ptend'] - s['pttext'] <= IO_END - IO, "under the I/O: the clipboard's page"
    assert s['ptend'] <= 0xA000, 'the parts under the BASIC ROM'
    syms['_HELP'] = s['ptend'] - s['pttext']
    p = bytearray(prg + code)
    p[at + 1:at + 3] = bytes([s['ptboot'] & 255, s['ptboot'] >> 8])
    return bytes(p)
