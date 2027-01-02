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
In C128 mode the parts lie in bank 1, at BANK1: no program of ours has data up
there (CBASIC128's BASIC 7 strings come down from $FF00 and can reach it: the
sum tells). INDFET and INDSTA carry them, a byte at a time.

Code can be a part too (editor.asm's ;@PART blocks; editor.py): the parts lie
before the text; ioget copies one to EDPAT, three pages, and it runs there.
Code gets a sum as well as the mark, since what has been written over would be
run."""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asm6502 import Assembler

IO, IO_END = 0xD000, 0xDD00             # MEM_UNDERIO; above it the clipboard's page
BANK1, BANK1_END = 0xE000, 0xFF00       # the C128's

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

IORDE = IOPUT[IOPUT.index('iorde:  LDY #0'):]
IORDE128 = '''iorde:  LDY #0                  ; (bank 1; X too is another then)
iordy:  LDA MMU_CR              ; (COBOL128 and SNOBOL128 have the ROM out)
        PHA
        LDA #$0E
        STA MMU_CR
        LDX #1
        LDA #PTR
        JSR INDFET
        TAX
        PLA
        STA MMU_CR
        TXA
        RTS
'''

# the same with code before the text: ioget puts a part at EDPAT (finish() fills
# in where each begins and its sum)
PAGES = 3                               # (take's and finish's pages=)
IOGET = '''
; (parts.py) part Y (0, 1 ..) from under the I/O to EDPAT; gone: says so, and
; the command that called is over
ioget:  STY iogy+1
;@ROOM
        JSR iomrk
        BNE iogon
iogy:   LDY #0
        LDA ioptl,Y
        STA PTR
        LDA iopth,Y
        STA PTR+1
        LDA iopts,Y
        STA iosum+1
        LDA #>EDPAT
        STA iog2+2
        LDX #%d
        LDY #0
        STY iogs
        SEI
        LDA $01
        PHA
        AND #$FC
        STA $01
iog1:   LDA (PTR),Y
iog2:   STA EDPAT,Y
        CLC
        ADC iogs
        ADC #0
        STA iogs
        INY
        BNE iog1
        INC PTR+1
        INC iog2+2
        DEX
        BNE iog1
        PLA
        STA $01
        CLI
        LDA iogs
iosum:  CMP #0
        BNE iogon
        RTS
iogon:  PLA
        PLA
        JSR iopu8
        JMP cmdok
ioptl:  .res %d
iopth:  .res %d
iopts:  .res %d
iogs:   .byte 0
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

LOOP = IOGET[IOGET.index('        LDX #%d\n'):IOGET.index('        LDA iogs\niosum:')]
LOOP128 = '''        LDA #%d
        STA iogn
        LDY #0
        STY iogs
iog1:   JSR iordy
iog2:   STA EDPAT,Y
        CLC
        ADC iogs
        ADC #0
        STA iogs
        INY
        BNE iog1
        INC PTR+1
        INC iog2+2
        DEC iogn
        BNE iog1
'''
# the C128's start: BASIC's ROM is over the file's end until the MMU is told
BOOT128 = '''ptgo:   LDA #$0E
        STA MMU_CR
        JMP 0                   ; (finish: ptboot)
ptdone: LDA #0
        STA MMU_CR
        JMP boot
'''
PUT128 = '''
ptboot: LDA PTR                 ; the parts and the text to bank 1
        PHA
        LDA PTR+1
        PHA
        LDA #0
        STA PTR
        LDA #$%02X
        STA PTR+1
        LDA #PTR
        STA STAVEC
        LDY #0
pt1:    LDA pttext,Y
        LDX #1
        JSR INDSTA
        INY
        BNE pt1
        INC pt1+2
        INC PTR+1
        DEC ptn
        BNE pt1
        PLA
        STA PTR+1
        PLA
        STA PTR
        LDA #<boot              ; the start as it is without this
        STA entry+1
        LDA #>boot
        STA entry+2
        JMP ptdone
ptn:    .byte >ptend-pttext+255
''' % (BANK1 >> 8)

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


def take(src, mark, code=0, room='', pages=PAGES, c128=False):
    """(the source without HELP's text, the text's lines); code: how many parts of code"""
    m = re.findall(r'^[cw]_help: +JSR rt_prs$', src, re.M)
    assert len(m) == 1, 'HELP: %d times' % len(m)
    a = src.index(m[0])
    lines, n = src[a:].split('\n'), 1
    while re.match(r'\s+\.byte ', lines[n]):
        n += 1
    text = lines[1:n]
    assert re.search(r'(,|\.byte )0\s*$', text[-1]), 'HELP: where does its text end? ' + text[-1]
    put = (IOPUT2 + IOGET % (pages, code, code, code, ord(mark))).replace(';@ROOM\n', room) if code else IOPUT % ord(mark)
    if c128:
        assert code and len(re.findall(r'^boot:', src, re.M)) == 1
        put = put.replace(IORDE, IORDE128).replace(LOOP % pages, LOOP128 % pages).replace('LDA #$D0\n', 'LDA #$%02X\n' % (BANK1 >> 8)).replace('iogs:   .byte 0\n', 'iogs:   .byte 0\niogn:   .byte 0\n')
        if 'kg_CHROUT:' in src:         # (gates.py)
            put = put.replace('JSR CHROUT', 'JSR kg_CHROUT')
        assert 'JSR iordy' in put and '$01\n' not in put
    src = src[:a] + put + m[0].replace('rt_prs', 'ioput') + '\n' + '\n'.join(lines[n:])
    return re.sub(r'^boot:', BOOT128 + 'boot:', src, flags=re.M) if c128 else src, text


def finish(prg, syms, text, mark, code=None, pages=PAGES, c128=False, where=lambda a: a, before=b''):
    """the file with its parts behind it; where: an address of its code -> where it is loaded;
    before: whole pages put before them in bank 1 (the C128: a language's optional pieces, pieces.py)"""
    IO, IO_END = (BANK1, BANK1_END) if c128 else (0xD000, 0xDD00)
    asm = lambda at: Assembler(at, defines={'C128'} if c128 else ())
    base = prg[0] | prg[1] << 8
    at, org = 2 + syms['entry'] - base, base + len(prg) - 2
    assert prg[at:at + 3] == bytes([0x4C, syms['boot'] & 255, syms['boot'] >> 8]), 'entry: JMP boot?'
    names = ''.join('%s = $%04X\n' % (k, v) for k, v in syms.items()
                    if isinstance(v, int) and 0 <= v < 0x10000 and re.match(r'[A-Za-z]\w*$', k))
    bins = []
    for n, x in enumerate(code or []):
        for l in re.findall(r'^(\w+)(?=:| = )', x, re.M):
            assert l not in syms, 'part %d: %s is a name outside too' % (n + 1, l)
        b, c = asm(syms['EDPAT']).assemble(names + x)
        assert len(b) <= pages * 256, 'part %d: %d bytes' % (n + 1, len(b))
        bins.append(b)
    syms['_PART'] = [len(b) for b in bins]
    part = b''.join(bins)
    pbytes = ''.join('        .byte %s\n' % ','.join(map(str, part[i:i + 16])) for i in range(0, len(part), 16))
    assert c128 or not before
    assert len(before) % 256 == 0
    put128 = PUT128.replace('LDA #$%02X' % (BANK1 >> 8), 'LDA #$%02X' % (BANK1 - len(before) >> 8)).replace('LDA pttext,Y', 'LDA ptbef,Y').replace('ptend-pttext+255', 'ptend-ptbef+255')
    put = lambda pad: asm(org).assemble(names + (put128 if c128 else PUT) + 'ptbef:\n' + ''.join('        .byte %s\n' % ','.join(map(str, before[i:i + 16])) for i in range(0, len(before), 16)) + 'pttext: .byte %d\n' % ord(mark) + pbytes + '\n'.join(text) + '\n        .res %d\nptend:\n' % pad)
    code, s = put(0)
    io = len(bins) and pages * 256 - (s['ptend'] - s['pttext'] - 1 - sum(map(len, bins[:-1])))
    if io > 0:                          # (what ioget copies for the last part ends behind the text)
        code, s = put(io)
    assert s['ptend'] - s['pttext'] <= IO_END - IO, "the parts: too long"
    assert s['ptend'] <= (0xBF00 if c128 else 0xA000), 'the parts under the BASIC ROM'
    syms['_HELP'] = s['ptend'] - s['pttext']
    p = bytearray(prg + code)
    go = syms['ptgo'] if c128 else s['ptboot']
    if c128:                            # (the stub jumps to where the text is put up)
        k = 2 + syms['ptgo'] - base + 6
        assert p[k - 1] == 0x4C
        p[k:k + 2] = bytes([s['ptboot'] & 255, s['ptboot'] >> 8])
    p[at + 1:at + 3] = bytes([go & 255, go >> 8])
    o = 1
    for n, b in enumerate(bins):
        io = code[s['pttext'] - org + o:][:pages * 256]          # what ioget copies
        assert len(io) == pages * 256, 'the text ends within what ioget copies'
        v = 0
        for x in io:
            v += x
            v = (v & 255) + (v >> 8)
        for name, x in (('ioptl', IO + o & 255), ('iopth', IO + o >> 8), ('iopts', v)):
            p[2 + where(syms[name]) + n - base] = x
        o += len(b)
    if bins:
        for name, x in (('iotxl', IO + o - 1 & 255), ('iotxh', IO + o - 1 >> 8)):     # (ioput counts on first)
            i = 2 + where(syms[name]) - base
            assert p[i] == 0xA9 and p[i + 1] == 0, name
            p[i + 1] = x
    return bytes(p)
