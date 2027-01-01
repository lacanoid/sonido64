#!/usr/bin/env python3
"""Assemble RUN64 CBASIC into CBASIC.R64 (docs/languages/CBASIC.md): the program head
(../build.py's), the runtime's parts the editor needs (../rt.asm), the
languages' editor (../editor.asm: the prompt, the numbered lines, LIST and its
scrolling, the files, the shell), fe.asm (what differs), and behind them the
core (cbasic.s, by ca65: the compiler for $A000, the runtime for $C000),
which boot copies to its places. The source begins where the core's copy
was. ../editor.asm and ../rt.asm are read, not changed."""
import sys, os, re, subprocess, tempfile
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, c128names, expand
import editor as edit
import build as fbuild
import parts

VERSION = '0.04'
RUNB = 0x2900           # (C128) the core's runtime: behind rt.asm, a page's start
UP = 0x2400             # a program that draws is that much higher, at $4001 (docs/languages/CBASIC.md, The bitmap);
DOWN = 0x1600           # its gates (gates.inc) that much lower: below the ROM
RTAB = 0x9A00           # in bank 1: which of the head's bytes change for it
KTMP = 0x7000           # boot: 8 KB behind our file, below the runtime (fe.asm, kpback)
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 CBASIC, A COMPILED BASIC'), (22, '.BAS/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?MADE WITH RUN64 CBASIC'

# rt.asm's parts CBASIC does not use, cut: each from the first text to the second
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', '; ---------------- intrinsic subroutines'),
          ('rt_poke: JSR took', 'sndinit: LDA #15'),
          (".ifdef FORTRAN\n; ---------------- FORTRAN's (0.15)", '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]
COMP_ZP = ('TP   = $02', 'cold:   JSR basout')
COMP_PARTS = [('cold:   JSR basout', '; ---------------- commands'), ('c_new:  LDA #0', '; the bytes free, as BASIC'),
              ('c_list: LDA #0', 'c_run:  LDA TOK'), ('c_drive: LDA TOK', '; MAKE "NAME": compile'),
              ("; DIR: the language's own files", '; shrun:'), ('; shrun:', '; shquit:'), ('; shquit:', '; shadd:'),
              ('; shadd:', '; shtrail:'),
              ('; shend:', '; ---------------- end of the shell'),
              ('; the function keys (docs', 'shname: .byte'), ('inctp:  INC TP', 'lexdot: JSR inctp'),
              ('; lookup NAME in table', 'chkname: STA Z0'), ('synerr: JSR cerr', 'toomany: JSR cerr'),
              ('cerr:   PLA', '; ===================================================================\n; code emission')]
MKMAIN = '''
; a program MAKE made starts here: the lines' table below $9000, the runtime
; to $9000 and $C000 (from the file's end down: the last page first), then
; the program. It ends as a text command does: what it printed stays
mk_main: JSR sys_init
.ifdef C128
        LDA $C02C               ; made for $4001
        BEQ mg9
        JSR mkgate
mg9:
.endif
        LDA #<mk_quit           ; RUN/STOP + RESTORE
        STA NMIQUIT
        LDA #>mk_quit
        STA NMIQUIT+1
.ifdef C128
        LDX #2                  ; (the lines' table alone: the runtime is here)
.else
        LDA R6510               ; (a large file ends under the BASIC ROM)
        AND #$FE
        STA R6510
        LDX #0
.endif
mm1:    LDA mk_sl,X
        STA PTR
        LDA mk_sh,X
        STA PTR+1
        LDA #0
        STA ARG
        LDA mk_dh,X
        STA ARG+1
mm2:    LDY #0
mm3:    DEY
        LDA (PTR),Y
        STA (ARG),Y
        TYA
        BNE mm3
        DEC PTR+1
        DEC ARG+1
        DEC mk_n,X
        BNE mm2
        INX
        CPX #3
        BNE mm1
        INC $C029               ; (made)
        JSR $C00F
        LDY #0                  ; LOAD "NEXT": its name, before all is closed
mm7:    LDA (FNADR),Y
        STA BUF+64,Y
        INY
        CPY #16
        BNE mm7
        LDA KFNLEN
        CMP #17
        BCC mm7b
        LDA #16
mm7b:   STA BUF+63
        JSR rt_fclall
        JSR rt_hush
        LDX qu_sp
        TXS
        SEI
        LDA qu_nmi
        STA NMINV
        LDA qu_nmi+1
        STA NMINV+1
        LDX #5                  ; the colours, the sprites
mm4:    LDY qu_regs,X
        LDA qu_vic,X
        STA VIC,Y
        DEX
        BPL mm4
        CLI
        JSR zpback
        LDA qu_r6510
.ifdef C128
        STA MMU_CR
.else
        STA R6510
.endif
        LDA $C028               ; LOAD "NEXT": it, as BASIC loads and runs it
        BNE mm5
        RTS
mm5:    TAX
.ifdef C128
        LDA #CR_RAM0            ; (started in BANK 0: the KERNAL is out)
        STA MMU_CR
.endif
        LDA #1
        LDY #0
        JSR SETLFS
        LDA BUF+63
        LDX #64                 ; (BUF+64: $0240)
        LDY #2
        JSR SETNAM
        LDX #mm9-mm8-1
mm6:    LDA mm8,X
        STA BUF,X
        DEX
        BPL mm6
        JMP BUF
mm8:    LDA #0                  ; (at BUF: the program loads over us)
.ifdef C128
        STA MMU_CR
.endif
        LDX TXTTAB
        LDY TXTTAB+1
        JSR LOAD
        BCS mm8e
.ifdef C128
        STX TEXT_TOP
        STY TEXT_TOP+1
        JMP JRUN_A_PROGRAM
.else
        STX VARTAB
        STY VARTAB+1
        JSR LNKPRG
        JSR RUNC
        JMP NEWSTT
.endif
mm8e:   TAX
        JMP (IERROR)
mm9:
mk_quit: JSR $C003
        JMP sys_quit
mk_sl:  .byte 0,0,0
mk_sh:  .byte 0,0,0
mk_dh:  .byte $CB,$9C,$8F
mk_n:   .byte $0C,$0D,0
.ifdef C128
; the gates to their place below the ROM, RESTORE's way too; the text first
; (RUN's too: grun.asm)
mkgate: LDY #GATEN
        LDX #0
mg1:    LDA GATEU,X
        STA GATED,X
        INX
        BNE mg1
        INC mg1+2
        INC mg1+5
        DEY
        BNE mg1
        LDA #<rt_nmi
        STA NMI0+6
        LDA #>rt_nmi
        STA NMI0+7
        LDA #<NMI0
        STA NMINV
        LDA #>NMI0
        STA NMINV+1
        STX GRAPHM
        LDA #15                 ; BANK 15 again, for the next program's SYS
        STA B7_BANK
        RTS
.endif
'''
VARS = '''
RNP: .res 1
RNG: .res 2
RNL: .res 1
RNF: .res 1
RNO: .res 1
RNQ: .res 1
RNI: .res 1
RNK: .res 1
RNJ: .res 1
RNX: .res 1
RNY: .res 1
RNC: .res 1
TKR: .res 1
TKE: .res 1
src0:   LDA #0
        STA SRC
        STA CURLEN
        STA CHGD
        RTS
'''


def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def core(c128=False, up=None):
    """cbasic.s: the compiler's bytes, the runtime's two parts"""
    inc = os.path.join(D, '..', '..', 'common')
    with tempfile.TemporaryDirectory() as t:
        o = os.path.join(t, 'core')
        subprocess.run(['ca65', '-g', '-I', D] + (['-DC128=1', '-I', os.path.join(D, '..', '..', 'c128')] if c128 else ['-I', inc])
                       + ['-o', o + '.o', os.path.join(D, 'cbasic.s')], check=True)
        cfg = os.path.join(D, 'cbasic%s.cfg' % ('128' * c128))
        if up:                          # the runtime for $4001: RUNB, the gates' place
            t1 = open(cfg).read()
            for x, y in (('value = $2900', 'value = $%04X' % (RUNB + UP)), ('GATES:    load = RUNT,', 'GATES:    load = RUNT, run = GLO,'),
                         ('GLO:      start = $1300', 'GLO:      start = $%04X' % up)):
                assert t1.count(x) == 1
                t1 = t1.replace(x, y)
            cfg = os.path.join(t, 'up.cfg')
            open(cfg, 'w').write(t1)
        subprocess.run(['ld65', '-C', cfg, '-Ln', os.path.join(D, 'core%s.lbl' % ('128' * c128)),
                        '-o', o, o + '.o'], check=True)
        a, c, b, d = (open(o + x, 'rb').read() if x != '.b' or not c128 else b'' for x in ('.a', '.c', '.b', '.d'))
        return a, c, b, d, b''.join(open(o + x, 'rb').read() for x in (('.e',) if c128 else ('.e', '.f', '.g', '.h', '.i')))   # (fini.inc, ilin.inc's)


# what RUN "NAME" keeps with the text (fe.asm, kpback): the sum, the shell
# above us, the drive, how; the file's name, whether it is saved; right before it
KEPT = dict(KPSUM=2, KPID=3, KPUP=1, KPDEV=1, KPHOW=1, CURLEN=1, CURDEV=1, CURNM=16, CHGD=1)


def variables(c, used):
    """comp.asm's variables (its last part) that the code names"""
    used = re.sub(r'\.ifdef INCL\n.*?\.endif\n', '', used, flags=re.S)        # (FORTRAN's)
    out = []
    for m in re.finditer(r'^(\w+):\s+\.res (\d+)', c[c.index('; ---------------- not in the file'):], re.M):
        if m[1] not in KEPT and re.search(r'\b%s\b' % m[1], used):
            out.append('%s: .res %s' % (m[1], m[2]))
    return '\n'.join(out) + '\n'


def source(a, c, b, d, e, pad=0):
    c128 = fbuild.C128
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    base = fbuild.BASE
    if c128:
        fbuild.BASE = 0x1C01            # (the build for $4001: its head as long)
    fh, ph, entry = fbuild.headers()
    head = 'PRGSTART = $%04X\n        .byte ' % base + ','.join('$%02X' % b for b in fh) + '\nentry:  JMP boot\n'
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read())
    rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')      # $02-$8F: BASIC's, given back
    for x, y in RT_CUT:
        i = rt.index(x)
        rt = rt[:i] + rt[rt.index(y, i):]
    cs = edit.take('CBASIC128' if c128 else 'CBASIC', EXT='".BAS"', BANNER='"     **** RUN64 CBASIC V2 ****"',
                   TITLE='" COMPILED BASIC FOR THE C%s, %s",13," TYPE HELP FOR HELP"' % ('128' if c128 else '64', VERSION))
    zp = section(cs, *COMP_ZP)
    comp = ''.join(section(cs, x, y) for x, y in COMP_PARTS)
    assert zp.count("SH_ID = 'F'") == 1
    zp = zp.replace("SH_ID = 'F'", "SH_ID = 'B'")
    comp += open(os.path.join(D, 'fe.asm')).read().replace('PROGHDR_BYTES', '.byte ' + ','.join('$%02X' % b for b in ph)) + VARS
    if c128:
        e = e + bytes(256 - len(e))
    for n, x in (('placer', d), ('finish2', e)):
        comp += n + ':\n' + ''.join(
            '        .byte ' + ','.join('$%02X' % y for y in x[i:i + 16]) + '\n' for i in range(0, len(x), 16))
    if c128:                                            # (the page behind fini.inc: cbasic.s, off)
        comp += open(os.path.join(D, 'grun.asm')).read()
    boot = BOOT128 % (len(a) // 256) if c128 else '''
CLEN = %d
RLEN = %d
boot:   JSR sys_init            ; first thing: what we change is kept
        LDA R6510
        AND #$FE
        STA R6510
        LDX #$20                ; what RUN "NAME" left at $A000 (fe.asm, kpback)
        LDY #0
        STY PTR
        STY ARG
        LDA #>MEM_UNDERBASIC
        STA PTR+1
        LDA #>KTMP
        STA ARG+1
bt2:    LDA (PTR),Y
        STA (ARG),Y
        INY
        BNE bt2
        INC PTR+1
        INC ARG+1
        DEX
        BNE bt2
        LDA #<payload
        STA PTR
        LDA #>payload
        STA PTR+1
        LDX #0                  ; the compiler, then the runtime
bt0:    LDA #0
        STA ARG
        LDA bttop,X
        STA ARG+1
        LDY btpag,X
        STY Z0
        LDY #0
bt1:    LDA (PTR),Y
        STA (ARG),Y
        INY
        BNE bt1
        INC PTR+1
        INC ARG+1
        DEC Z0
        BNE bt1
        INX
        CPX #3
        BNE bt0
        JMP cold
bttop:  .byte $A0,$C0,$90
btpag:  .byte %d,%d,%d
''' % (len(a), len(c), len(a) // 256, len(c) // 256, len(b) // 256)
    rom = open(os.path.join(D, '..', '..', 'common', 'rom.inc')).read()
    for n in ('LNKPRG', 'RUNC', 'NEWSTT', 'TXTTAB', 'VARTAB', 'FNADR'):
        head += re.search(r'^%s\s+= \$\w+' % n, rom, re.M)[0] + '\n'
    head += re.search(r'^FNLEN\s+= \$\w+', rom, re.M)[0].replace('FNLEN', 'KFNLEN') + '\n'
    lbl = {n: v for v, n in re.findall(r'^al 00(\w+) \.(\w+)$', open(os.path.join(D, 'core%s.lbl' % ('128' * c128))).read(), re.M)}
    mkmain = MKMAIN
    names = ('rout', 'rfind', 'reuout', 'reupg', 'reubk')
    if c128:                            # the core's calls are at RUNB; its runtime behind rt.asm
        names = ('rout', 'rfetch', 'kwrd', 'cpages', 'nmi0', 'gates0', 'go', 'errj', 'gon', 'g76', 'gnmi', 'cgcode', 'cgend')
        head += 'TEXT_TOP = $1210\nJRUN_A_PROGRAM = $AF99\n'        # (c128/sys.inc's)
        sys_ = open(os.path.join(D, '..', '..', 'c128', 'sys.inc')).read()
        rt = rt.replace('''        PLA
        STA MMU_CR
.endif
        PLA
        TAY
        PLA
        TAX
        PLA
        RTI
''', '''        JMP INTRET              ; (the ROM may come in: not from here)
.endif
''')
        assert rt.count('JMP INTRET') == 1
        x = '        STA SID+18\n        STA VIC_IMR\n'        # RESTORE: the text again, no sprites
        assert rt.count(x) == 1
        rt = rt.replace(x, x + '        STA GRAPHM\n        STA VIC+$15\n')
        x = '        LDA #0\n        STA NDX\n        CLI\n        LDA #147\n'
        assert rt.count(x) == 1                             # (STOP is let go of: BASIC must not see it once more)
        rt = rt.replace(x, '        LDA #$FF\n        STA STKEY\n' + x)
        for n in ('B7_RESLST', 'B7_WORDS1', 'B7_WORDS2', 'INDFET', 'INTRET', 'GRAPHM', 'B7_BANK', 'B7_GRAPHIC', 'B7_FGBG', 'STKEY'):
            head += re.search(r'^%s\s+= \$\w+' % n, sys_, re.M)[0] + '\n'
        head += re.search(r'^WP\s+= \$\w+', open(os.path.join(D, 'c128.inc')).read(), re.M)[0].replace('WP', 'KWP') + '\n'
        comp, mkmain = (re.sub(r'\$C0([0-2][0-9A-F])\b', lambda m: '$%04X' % (RUNB + int(m[1], 16)), x) for x in (comp, mkmain))
        x = ''.join('        .byte ' + ','.join('$%02X' % y for y in (c + b)[i:i + 16]) + '\n' for i in range(0, len(c + b), 16))
        assert rt.count('\nrt_end:') == 1
        rt = rt.replace('\nrt_end:', boot + 'rt_low: .res %d\nrt_core:\n%srt_end:' % (pad, x))
        boot = ''
    else:
        head += re.search(r'^RESLST\s+= \$\w+', rom, re.M)[0] + '\n'
    head += 'KTMP = $%04X\n' % KTMP + ''.join('%s = $%s\n' % (n.upper(), lbl[n]) for n in names)
    if c128:
        ph2 = draw_header(ph)
        fbuild.BASE = base
        comp += 'proghdr2: .byte ' + ','.join('$%02X' % b for b in ph2) + '\n'
        head += 'KLNP2 = $71\nRTABN = %d\nRTABS = %d\nGATEN = %d\nRTAB = $%04X\nCLENP = %d\n' % (len(TAB) // 256, sum(TAB) & 255, GATEN, RTAB, len(a))
        head += 'GPAGES = $%02X\nGHEAD = PRGSTART+HDRLEN+$%04X\nERRJMP = $03E4\nCGN = CGEND-CGCODE\nCGOT = $7A\n' % ((RUNB + 0x2000 >> 8) - 0x1C, UP - 1)
        head += 'GATEU = GATES0%s\nGATED = $%04X\n' % ('' if fbuild.BASE == 0x1C01 else '+$%04X' % (UP + DOWN), GATED)
    kept = ('        .align 256\n' if c128 else '') + ''.join('%s: .res %d\n' % x for x in KEPT.items())
    return head + 'HDRLEN = %d\n' % len(fh) + zp + mkmain + rt + boot + comp + variables(cs, comp) + kept + 'payload:\nSRC:\n'


TAB, GATEN, GATED = bytes(256), 3, 0    # (build128 sets them)


def draw_header(ph):
    """the head of a program that draws, as long as the other"""
    plet = PROG_LETTERS
    for n in range(1, 60):
        t = PROG_TITLE.ljust(n)
        h = fbuild.header(plet, [(21, t)], 0x4001 + len(ph), True)
        if len(h) == len(ph) and t.strip() == PROG_TITLE:
            return h
    raise AssertionError('no head of %d bytes' % len(ph))


def changes(low, high):
    """what MAKE adds to the head's bytes for $4001, as gaps: 1 to 127 bytes to the
    next, +$80: it is a gate's, $EA is added, else $24; 0: 127 bytes, nothing"""
    out, last = bytearray(), -1
    for i, (x, y) in enumerate(zip(low, high)):
        if x != y:
            k = y - x & 255
            assert k in (UP >> 8, 256 - (DOWN >> 8)), (hex(i + 0x1C01), x, y)
            n = i - last
            while n > 127:
                out.append(0)
                n -= 127
            out.append(n | 128 * (k != UP >> 8))
            last = i
    out += bytes((len(low) - last) // 127 + 1)
    return bytes(out) + bytes(-len(out) % 256), sum(x != y for x, y in zip(low, high))


BOOT128 = '''
boot:   JSR sys_init
        LDA #<payload           ; the changes for $4001: to bank 1, before the
        STA PTR                 ;  compiler comes over them
        LDA #>payload+CLENP
        STA PTR+1
        LDA #0
        STA KLNP2
        LDA #>RTAB
        STA KLNP2+1
        LDA #RTABN
        SEC
        JSR CPAGES
        LDA #<payload           ; the compiler
        STA PTR
        LDA #>payload
        STA PTR+1
        LDA #$9A
        STA ARG+1
        LDY #0
        STY ARG
        LDX #%d
bt1:    LDA (PTR),Y
        STA (ARG),Y
        INY
        BEQ bt2
        CPY #$F0                ; (the last page: not into SHKEEP)
        BNE bt1
        CPX #1
        BNE bt1
bt2:
        INC PTR+1
        INC ARG+1
        DEX
        BNE bt1
        JMP cold
warm:   JSR sys_init            ; (RUN again: the BASIC ROM is in until then)
        JMP warmhi
'''


HELP7 = '"OF BASIC 7: DO LOOP EXIT, ELSE, BEGIN",13,"BEND, GETKEY, HEX$ DEC INSTR XOR, SLEEP;",13,"SPRITES SOUND WINDOWS DISK PRINT USING",13,":: COMMAND: LEFT TO BASIC ITSELF",13,0'


def build128():
    """CBASIC128 (docs/languages/CBASIC.md, The C128): BASIC V2's language on a C128"""
    fbuild.setup(True)
    a, c, b, d, e = core(True)
    size = len(c)
    assert len(a) <= 0x25F0
    a, c = a + bytes(-len(a) % 256), c + bytes(-len(c) % 256)
    ours = ':: COMMAND: LEFT TO BASIC ITSELF",13,0'      # HELP's last line: BASIC 7's words before it
    assert source(a, c, b, d, e, 0).count('"' + ours) == 1
    global TAB, GATEN, GATED, RUNB
    gl = {n: int(v, 16) for v, n in re.findall(r'^al 00(\w+) \.(gates[09])$', open(os.path.join(D, 'core128.lbl')).read(), re.M)}
    GATED = gl['gates0'] - DOWN                         # the gates below the ROM: $1300 to $19FF
    GATEN = (gl['gates9'] - gl['gates0'] + 255) // 256
    assert GATED >= 0x1300 and GATED + GATEN * 256 <= 0x1A00
    take = lambda x, pad: parts.take(source(*x, pad).replace('"' + ours, HELP7), 'B', 2, c128=True)
    asm = lambda x, pad: Assembler(fbuild.BASE, defines={'C128'}, names=c128names()).assemble(take(x, pad)[0])
    low = (a, c, b, d, e)
    pad = RUNB - asm(low, 0)[1]['rt_low']
    assert pad >= 0, 'rt.asm runs %d bytes into RUNB' % -pad
    code, syms = asm(low, pad)
    a2, c2, b2, d2, e2 = core(True, GATED)              # all once more, for $4001: what differs
    fbuild.BASE, RUNB = 0x4001, RUNB + UP
    high, sy2 = asm((a2 + bytes(-len(a2) % 256), c2 + bytes(-len(c2) % 256), b2, d2, e2), pad)
    fbuild.BASE, RUNB = 0x1C01, RUNB - UP
    assert sy2['rt_end'] == syms['rt_end'] + UP and sy2['rt_core'] == RUNB + UP
    core(True)                                          # (core128.lbl: the real one's)
    n, h = syms['rt_end'] - fbuild.BASE, syms['HDRLEN']
    TAB, count = changes(code[h:n], high[h:n])
    code, syms = asm(low, pad)
    assert syms['rt_core'] == RUNB and syms['rt_end'] & 255 == 0 and syms['boot'] < 0x4000
    assert syms['payload'] + len(a) <= 0xC000 and syms['payload'] < 0x9A00
    print('for $4001: %d of the %d bytes change, %d bytes to say so' % (count, n, len(TAB)))
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code + a + TAB
    prg = parts.finish(prg, syms, take(low, pad)[1], 'B', edit.parts(), c128=True)
    open(os.path.join(D, 'cbasic128.prg'), 'wb').write(prg)
    open(os.path.join(D, 'build128.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    print('CBASIC128: %d bytes (%d blocks); the runtime at $%04X (%d free below), %d bytes, to $%04X; the editor to $%04X; the compiler'
          ' %d bytes; %d bytes for the source, %d for a program' % (len(prg), (len(prg) + 253) // 254, RUNB, pad, size, syms['rt_end'],
          syms['SRC'], len(a), syms['SRCTOP'] - syms['SRC'] - 1, syms['SRCTOP'] - syms['rt_end']))


def build():
    fbuild.setup(False)
    a, c, b, d, e = core()
    a, c, b = a + bytes(-len(a) % 256), c.ljust(0xC00, b'\0'), b.ljust(0xD00, b'\0')
    src, text = parts.take(source(a, c, b, d, e), 'B', 2)
    code, syms = Assembler(fbuild.BASE).assemble(src)
    assert (len(c), len(b)) == (0xC00, 0xD00), 'MAKE counts on these'
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code + a + c + b
    prg = parts.finish(prg, syms, text, 'B', edit.parts())
    assert syms['payload'] + len(a) + len(c) + len(b) <= KTMP, 'boot would write over the copy'
    open(os.path.join(D, 'cbasic.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms, a, c + b


if __name__ == '__main__':
    if sys.argv[1:] == ['c128']:
        build128()
        sys.exit()
    prg, s, a, c = build()
    print('CBASIC.R64: %d bytes (%d blocks); the editor to $%04X, the compiler %d bytes, the runtime %d; %d bytes for'
          ' source and program' % (len(prg), (len(prg) + 253) // 254, s['SRC'], len(a), len(c), s['SRCTOP'] - s['SRC'] - 1))
