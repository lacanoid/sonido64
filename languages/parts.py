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
Not in C128 mode, where that RAM is another.

Code can be a part too (CBASIC's names.asm): it lies before the text, is copied
to the language's LDBUF, at most 512 bytes, and runs there; ioget. Code gets a
sum as well as the mark, since what has been written over would be run."""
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

# the same with code before the text: ioget puts it at LDBUF (finish() fills in
# where the text begins and the sum)
IOGET = '''
; (parts.py) the code from under the I/O to LDBUF; gone: says so, and the
; command that called is over
ioget:  JSR iomrk
        BNE iogon
        INC PTR
        LDY #0
        SEI
        LDA $01
        PHA
        AND #$FC
        STA $01
iog1:   LDA (PTR),Y
        STA LDBUF,Y
        INY
        BNE iog1
        INC PTR+1
iog2:   LDA (PTR),Y
        STA LDBUF+$100,Y
        INY
        BNE iog2
        PLA
        STA $01
        CLI
        TYA
        CLC
iog3:   ADC LDBUF,Y
        ADC LDBUF+$100,Y
        INY
        BNE iog3
iosum:  CMP #0
        BNE iogon
        RTS
iogon:  PLA
        PLA
        JSR iopu8
        JMP cmdok
; the mark: Z set, ours
iomrk:  LDA #0
        STA PTR
        LDA #$D0
        STA PTR+1
        JSR iorde
        CMP #%d
        RTS
'''
IOPUT2 = IOPUT[:IOPUT.index('ioput:')] + '''ioput:  JSR iomrk
        BNE iopu8
iotxl:  LDA #0
        STA PTR
iotxh:  LDA #0
        STA PTR+1
''' + IOPUT[IOPUT.index('iopu1:'):].replace('HELP IS GONE', 'HELP, NAMES GONE')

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


def take(src, mark, code=False):
    """(the source without HELP's text, the text's lines)"""
    m = re.findall(r'^[cw]_help: +JSR rt_prs$', src, re.M)
    assert len(m) == 1, 'HELP: %d times' % len(m)
    a = src.index(m[0])
    lines, n = src[a:].split('\n'), 1
    while re.match(r'\s+\.byte ', lines[n]):
        n += 1
    text = lines[1:n]
    assert re.search(r'(,|\.byte )0\s*$', text[-1]), 'HELP: where does its text end? ' + text[-1]
    put = IOPUT2 + IOGET if code else IOPUT
    return src[:a] + put % ord(mark) + m[0].replace('rt_prs', 'ioput') + '\n' + '\n'.join(lines[n:]), text


def finish(prg, syms, text, mark, code=None):
    """the file with its parts behind it"""
    base = prg[0] | prg[1] << 8
    at, org = 2 + syms['entry'] - base, base + len(prg) - 2
    assert prg[at:at + 3] == bytes([0x4C, syms['boot'] & 255, syms['boot'] >> 8]), 'entry: JMP boot?'
    names = ''.join('%s = $%04X\n' % (k, v) for k, v in syms.items()
                    if isinstance(v, int) and 0 <= v < 0x10000 and re.match(r'[A-Za-z]\w*$', k))
    part = b''
    if code:
        part, c = Assembler(syms['LDBUF']).assemble(names + code)
        assert len(part) <= 512, 'the part: %d bytes, LDBUF has 512' % len(part)
        syms['_PART'] = len(part)
    pbytes = ''.join('        .byte %s\n' % ','.join(map(str, part[i:i + 16])) for i in range(0, len(part), 16))
    code, s = Assembler(org).assemble(names + PUT + 'pttext: .byte %d\n' % ord(mark) + pbytes + '\n'.join(text) + '\nptend:\n')
    assert s['ptend'] - s['pttext'] <= IO_END - IO, "under the I/O: the clipboard's page"
    assert s['ptend'] <= 0xA000, 'the parts under the BASIC ROM'
    syms['_HELP'] = s['ptend'] - s['pttext']
    p = bytearray(prg + code)
    p[at + 1:at + 3] = bytes([s['ptboot'] & 255, s['ptboot'] >> 8])
    if part:
        io = (code + bytes(512))[s['pttext'] - org:][1:513]      # what ioget copies
        assert len(code) >= s['pttext'] - org + 513, 'the text ends within what ioget copies'
        n = c = 0
        for y in range(256):
            for b in (io[y], io[y + 256]):
                n += b + c
                n, c = n & 255, n >> 8
        t = IO + len(part)              # (ioput counts on first)
        for name, was, b in (('iosum', 0xC9, n), ('iotxl', 0xA9, t & 255), ('iotxh', 0xA9, t >> 8)):
            i = 2 + syms[name] - base
            assert p[i] == was and p[i + 1] == 0, name
            p[i + 1] = b
    return bytes(p)
