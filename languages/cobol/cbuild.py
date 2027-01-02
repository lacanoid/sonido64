#!/usr/bin/env python3
"""Assemble RUN64 COBOL into COBOL.R64: the runtime (../rt.asm), the editor
and its disk commands (from ../editor.asm), and the interpreter (cob.asm)."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, c128names, expand
import editor as edit
from gates import gates
import build as fbuild
import parts
import pieces

# optional pieces (../pieces.py), as COBOL.LIB has them: those that are often wanted first
PIECES = ['BIG', 'GRP', 'COPY', 'REL', 'DBF', 'FORMS']
PCLIB_MAX = 0x1F00                  # the C128: room for the library in bank 1, below the editor's parts

VERSION = '0.27'                    # (0.20: forms, AT and the SCREEN SECTION; 0.21: a .DBF's buffer as long as needed; 0.22: the source in the REU while it runs)
VERSION128 = '0.29'                 # the C128 build's (0.16: 80 columns; 0.17: the file's name; 0.18: the drives at 1 MHz; 0.19: LOADING...; 0.20: the file API; 0.21: forms, .DBF; 0.22: the source in bank 1 while it runs; 0.23: as 0.21; 0.24: as 0.22)
DBF_DATE = (2026, 12, 19)           # a new .DBF's date when none was read (dbf.inc): this version's, kept so the build is the same every day
LETTERS = '+PNCEIODAJKLTH #TEB'
LINES = [(21, '?RUN64 COBOL, A TOY COBOL INTERPRETER'), (22, '.CBL/R')]
PROG_LETTERS = '+PNCEIOJKH #TEB'
PROG_TITLE = '?MADE WITH RUN64 COBOL'

KEYWORDS = '''DISPLAY ACCEPT MOVE ADD SUBTRACT MULTIPLY DIVIDE COMPUTE IF ELSE END-IF PERFORM
END-PERFORM GO STOP EXIT CONTINUE CALL OPEN CLOSE READ WRITE REWRITE DELETE START
INPUT OUTPUT EXTEND I-O AT END END-READ END-WRITE END-REWRITE END-DELETE END-START SELECT FD TIME
TO FROM BY INTO GIVING REMAINDER ROUNDED TIMES UNTIL VARYING THRU THROUGH RUN PROGRAM USING THEN
NOT AND OR EQUAL EQUALS GREATER LESS THAN IS POSITIVE NEGATIVE
ZERO ZEROS ZEROES SPACE SPACES
WITH NO ADVANCING UPON CONSOLE
DIVISION SECTION IDENTIFICATION ID PROGRAM-ID ENVIRONMENT DATA WORKING-STORAGE PROCEDURE
PIC PICTURE VALUE VALUES OCCURS FILLER
SCREEN LINE COL COLUMN REVERSE-VIDEO HIGHLIGHT BLANK BELL AUTO SECURE FOREGROUND-COLOR
DEPENDING ON
RELATIVE KEY STATUS RANDOM DYNAMIC INDEXED INVALID NEXT RECORD REDEFINES'''.split()

def headers():
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    return fbuild.headers()

def section(text, start, end):
    a = text.index(start)
    b = text.index(end, a)
    return text[a:b]

HELP = '''        .byte 13,"EDIT: 10 DISPLAY 'HI'.  (10=LINE NO.)",13
        .byte "      10 (ALONE) DELETES LINE 10",13
        .byte "CMDS: LIST [A-B] RUN NEW RENUM DIR [*]",13
        .byte "      LOAD",34,"F",34," SAVE[",34,"F",34,"] (TEXT, .CBL)",13
        .byte "      MAKE",34,"F",34," (STAND-ALONE PROGRAM)",13
        .byte "      RUN",34,"P",34," (A PROGRAM, THEN BACK)",13
        .byte "      DRIVE N  EXIT (QUIT, BYE)",13
        .byte "      NAMES AUTO ZEROS NUMBERS  CTRL+G",13
        .byte "VERBS: DISPLAY ACCEPT MOVE ADD SUBTRACT",13
        .byte " MULTIPLY DIVIDE COMPUTE IF PERFORM GO",13
        .byte " STOP CALL OPEN READ WRITE CLOSE",13
        .byte "CALL: CLS COLOR INK LOCATE PLOT WAIT",13
        .byte " SOUND POKE RANDOM KEY JOY PEEK TIMER",13
        .byte " SYS DOS DOSERR STATUS FRE CLOCK SCREEN",13
        .byte " SCOLOR POS ROW GETKEY BORDER PAPER",13
        .byte " VOLUME WAVE VOICE REVERS",13,0'''

def editor():
    """the languages' editor (../editor.asm) as COBOL wants it, and FORTRAN's words for the commands"""
    c = edit.take('COBOL128' if fbuild.C128 else 'COBOL', EXT='".CBL"', FILE='"COBOL128"' if fbuild.C128 else '"COBOL.R64"', MINUS='TK_MINUS', EDMODE='EDM_ZERO',
                  BANNER='"    **** RUN64 COBOL128 V%s ****"' % VERSION128 if fbuild.C128 else '"      **** RUN64 COBOL V%s ****"' % VERSION,
                  TITLE='" A TOY COBOL FOR THE C%s",13," TYPE HELP FOR HELP"' % ('128' if fbuild.C128 else '64'), HELP=HELP)
    ed = "SH_ID = 'O'             ; the shell's letter (KEEP's k_id)\n"
    ed += section(c, 'cold:   JSR basout', '; ===================================================================\n; lexer')
    lex = section(c, 'inctp:  INC TP', 'next:   LDY #0')
    look = section(c, '; lookup NAME in table at Z0', 'chkname:')    # (0.21) not chkname, expect: FORTRAN's
    errs = section(c, 'synerr: JSR cerr', '; ===================================================================\n; code emission')
    cmdtab = section(c, 'cmdtab: .byte "LIST",0', 'proghdr: PROGHDR_BYTES')
    for a, b in (('.ifdef INCL\n        JSR inof', '.ifndef KFILES\n        JSR inof'), ('        JSR CLALL\n', '        JSR cpab\n        JSR CLALL\n')):   # COPY (cpy.inc)
        assert errs.count(a) == 1, a
        errs = errs.replace(a, b)
    return ed + lex + look + errs + cmdtab

LOW128 = '''
        .bss
        .org $1300              ; (C128 0.22) $1300-$1BFF: the names, LOAD's and SAVE's buffer between
LOW1:
POOL:   .res 849
POOLEND:
        .res 1200                ; (LOAD's and SAVE's buffer is over POOL and here)
LBUF:   .res 128                 ; (0.22) the source's line being read, from bank 1
LOWEND:
LBUFN = 128
LDBUF = LOW1
EDPAT = LOW1
LDBUFN = LOWEND-LOW1
'''

def resbytes(text):
    return sum(int(n) for n in re.findall(r'\.res (\d+)', text))

# (0.26) at $C000 (the editor's region, letter E; on the C128 under the KERNAL's
# ROM, gates.py): what the KERNAL never reads. bcd.asm's: BA, BB, BR, BSLOT
HIGH = '''
        .org $C000
BA:     .res 20
BB:     .res 20
BR:     .res 20
BSLOT:  .res 152
RSV:    .res 10
BAS:    .res 1
BBS:    .res 1
BSI:    .res 1
BCN:    .res 1
BSX:    .res 1
BSC:    .res 1
BSG:    .res 1
BLA:    .res 1
BLB:    .res 1
BDG:    .res 1
FREL:   .res 5                  ; relative files (rel.inc): 1, the access (0 one after
FACC:   .res 5                  ;  the other, 2 RANDOM, 3 DYNAMIC), the key's and the
FRKL:   .res 5                  ;  status's items (the high byte 0: none), the record's
FRKH:   .res 5                  ;  number, its length
FRSL:   .res 5
FRSH:   .res 5
FPL:    .res 5
FPH:    .res 5
FRW:    .res 5
RLSB:   .res 2
INNLEN: .res 1                  ; COPY (cpy.inc): the part's name
INNAME: .res 20
INPART: .res 1
CPLP:   .res 2                  ; where to go on after it: the line, in it
CPTP:   .res 2
CPST:   .res 2                  ; its tokens' begin
CPNX:   .res 2                  ; the next one behind the source
CPPT:   .res 2                  ; MAKE: where the next goes
CPLST:  .res 2                  ; the notes for runtime errors
CPNO:   .res 2                  ; the line's number, its length; 1: no more
CPN:    .res 1
CPEND:  .res 1
RNX:    .res 1
RLX:    .res 1
RBL:    .res 1                  ; where recio reads: IBUF, or RELBUF
RBH:    .res 1
RLHV:   .res 2                  ; CHROUT's vector, or rlcol
RELBUF: .res 256
GRBUF:  .res 256                ; a group's text, the second (grp.inc)
'''

# optional pieces (pcs.inc): the library's next bytes ...; on the C64 under BASIC's ROM
PCVARS = '''
PCBUF:  .res 32                
PCBI:   .res 1
PCPOS:  .res 2
PCA:    .res 1
PCX:    .res 1
PCY:    .res 1
PCP:    .res 1
PCR:    .res 2
PCI:    .res 1
PCW:    .res 1
PCD:    .res 2
PCLEN:  .res 2
PCTO:   .res 2
PCRUN:  .res 2
PCSP:   .res 1
PCRT:   .res 1                  ; not 0: the program runs
PCMSK:  .res 1                  ; the pieces that are there, a bit each
PCUSE:  .res 1
PCROOM: .res 2
PCTOK:  .res 2
PCDP:   .res 1
PCBK:   .res 1
'''
LIBVARS = '''LIBDEV: .res 1
LIBLEN: .res 1
LIBNAM: .res 37
'''

def bss():
    t, hi = bss64(), HIGH
    for name in ('VSTK', 'PSTK', 'ITEMS', 'PARAS') + (('NUMBUF', 'DIGBUF') if fbuild.C128 else ()):
        m = re.search(r'\n(%s: +\.res \d+[^\n]*)' % name, t)
        t = t[:m.start()] + t[m.end():]
        hi += m.group(1) + '\n'
    hi += (PCVARS if fbuild.C128 else '') + 'HIGHEND:\n'
    if not fbuild.C128:
        t = t.replace('BSSEND:\n', PCVARS.strip('\n') + '\n' + LIBVARS + 'BSSEND:\n')
        return t.replace('.org $B100', '.org DATAEND') + hi
    for name in ('POOL',):                      # (0.22) at $1300: the room under $C000 for the source
        t, n = re.subn(r'\n%s: +\.res \d+[^\n]*' % name, '', t)
        assert n == 1
    t = t.replace('.org $B100', '.org DATAEND').replace('POOLEND:\n', '')
    return LOW128 + t + hi

def dataend():
    """where the items' room ends: $B100, or on the C128 the tables' page
    below SHKEEP ($BFF0)"""
    return (0xBFF0 - resbytes(bss().split('.org DATAEND')[1].split('.org $C000')[0])) & 0xFF00

def bss64():
    return '''
; ---------------- not in the file: tables and variables (under BASIC's ROM, up to $BFFF) ----------------
        .bss
        .org $B100
JV:     .res 2
KWH:    .res 2
NAME:   .res 32
SNAME:  .res 32
PNAME:  .res 32
ENAME:  .res 32
NLEN:   .res 1
SNLEN:  .res 1
PNLEN:  .res 1
ENLEN:  .res 1
STRBUF: .res 84
STRLEN: .res 1
BLD:    .res 1                  ; (0.26) a number's digits (lexnum)
VBUF:   .res 84
EVLEN:  .res 1
PICBUF: .res 32
PICLEN: .res 1
NUMBUF: .res 48
NUMLEN: .res 1
DIGBUF: .res 36
FLD:    .res 1
CURLINE: .res 2
TLINE:  .res 2
SRCLN:  .res 2
LASTL:  .res 2
CSP:    .res 1
LXMODE: .res 1
LXEOF:  .res 1
PUSHED: .res 1
LXC:    .res 1
LXQ:    .res 1
LXD:    .res 1
TSC:    .res 1
MSIGN:  .res 1
MCNT:   .res 1
DSGN:   .res 1
QSGN:   .res 1
DREM:   .res 1
DCNT:   .res 1
PCNT:   .res 2
PSGN:   .res 1
TRN:    .res 1
TSGN:   .res 1
VSP:    .res 1
NSG:    .res 1
FSC:    .res 1
FIX:    .res 1
FLIM:   .res 1
FINT:   .res 1
FN:     .res 1
FLEAD:  .res 1
FSGN:   .res 1
FZC:    .res 1
FCH:    .res 1
PAFT:   .res 1
PAD1:   .res 1
PAD2:   .res 1
SML:    .res 1
NITEMS: .res 1
NPARA:  .res 1
FIDX:   .res 1
FIDX2:  .res 1
FTMP:   .res 1
DTOP:   .res 2
EPIC:   .res 1
EOCC:   .res 1
EVK:    .res 1
EVNEG:  .res 1
EVNUM:  .res 5
PINT:   .res 1
PDEC:   .res 1
PFLG:   .res 1
PZC:    .res 1
PLEN:   .res 1
PKIND:  .res 1
PLAST:  .res 1
PRN:    .res 1
PRT:    .res 1
MIFIL:  .res 1
MICNT:  .res 1
MICN2:  .res 1
MISZ:   .res 2
SSTART: .res 1
TSTART: .res 2
EOFPOS: .res 2
PEND:   .res 2
PFP:    .res 1
XPK:    .res 1
XEX:    .res 1
SAVX:   .res 2
XP2:    .res 2
CT:     .res 1
CR:     .res 1
RLC:    .res 1
RNOT:   .res 1
NOADV:  .res 1
PRY:    .res 1
GLX:    .res 1
MVK:    .res 1
UOP:    .res 1
SKE:    .res 1
SKD:    .res 1
SKP:    .res 1
CFLG:   .res 1
CADR:   .res 2
CI:     .res 1
CARG:   .res 8
LNUM:   .res 2
TLEN:   .res 1
MVN:    .res 1
LISTLO: .res 2
LISTHI: .res 2
LLY:    .res 1
FNLEN:  .res 1
FNAME:  .res 20
CURLEN: .res 1                  ; (0.17) the file worked on (setcur)
CURDEV: .res 1
CURNM:  .res 16
CHGD:   .res 1                  ; (0.25) 1: changed since LOAD or SAVE
CUREND:
SVDEV:  .res 1
CY:     .res 1
DEV:    .res 1
RUNF:   .res 1
GAD:    .res 1
GAT:    .res 1
EXTF:   .res 1
MKL:    .res 1
MKX:    .res 1
UTRY:   .res 1
DSC:    .res 1
C15:    .res 1
DSY:    .res 1
DSCH:   .res 1
DSST:   .res 1
LCH:    .res 1
LST:    .res 1
CUTN:   .res 1
PGN:    .res 2                  ; pgstep (comp.asm)
PGX:    .res 1
PGY:    .res 1
CUTF:   .res 1
ZERN:   .res 1
NFILE:  .res 1                  ; (0.15) files: SELECT's, up to 4 (0.20, .DBF: 5)
CURF:   .res 1                  ; the FD being read ($FF: none)
FNAMLO: .res 5                  ; its name, the name on the disk, its record's (pool)
FNAMHI: .res 5
FCBLO:  .res 5
FCBHI:  .res 5
FIT1:   .res 5                  ; its record: items FIT1 to FIT2-1
FIT2:   .res 5
FMODE:  .res 5                  ; 0 closed, 1 INPUT, 2 OUTPUT, 3 EXTEND
FEOF:   .res 5                  ; not 0: READ is at the end
OPNBUF: .res 24
STBUF:  .res 42
VSTK:   .res 200
PSTK:   .res 240
ITEMS:  .res 1280                ; (0.20, .DBF) 80 items (64 before)
PARAS:  .res 512
RMD:    .res 16                  ; (0.16) a reference-modified item's descriptor
PBG:    .res 1                  ; (0.26) parsestr's: on in packed decimal; opmul's:
MOVF:   .res 1                  ;  past 31 bits, a bit gone out on the left
MOVR:   .res 1
LVN:    .res 1                  ; groups (grp.inc): the levels open, the one being closed or laid out, a REDEFINES'
LVL:    .res 8                  ;  place and end
LVI:    .res 8
LVO:    .res 8
ELVL:   .res 1
ERD:    .res 1
RDX:    .res 1
GLV:    .res 1
GID:    .res 1
GWD:    .res 1
GWH:    .res 1
GE:     .res 1
GN:     .res 1
GS:     .res 1
GX:     .res 1
GB:     .res 2
GBF:    .res 1
RIE:    .res 1
RPAD:   .res 1
RDL:    .res 1
RBAS:   .res 2
RDND:   .res 2
LP0:    .res 2
RMS:    .res 1
RML:    .res 1
SCRM:   .res 1                  ; (0.20) forms: the SCREEN SECTION being read,
SAT:    .res 1                  ;  a place given, the WITH flags, the colour,
SATTR:  .res 1                  ;  the place, an entry's FROM and TO (their
SCOLR:  .res 1                  ;  tokens), the field being typed
SLINE:  .res 1
SCOL:   .res 1
SFROM:  .res 2
STO:    .res 2
FW:     .res 1
FCUR:   .res 1
FTCH:   .res 1
FTO:    .res 1
FRV:    .res 1
FNUM:   .res 1
FINK:   .res 1
FKEY:   .res 1
FDY:    .res 1
SK:     .res 1
SN:     .res 1
SCRP:   .res 2
DSX:    .res 2
DXE:    .res 2
FDBF:   .res 5                  ; (0.20, .DBF) .DBF: the files that are, dbf.inc's
HLEN:   .res 2
DLFN:   .res 1
DRQ:    .res 1
DCN:    .res 2
DTW:    .res 1
DFLG:   .res 1
POOL:   .res 849                 ; (0.16: 40 less, for CURNM and RMD; 0.20: 32 less, forms; 0.20 .DBF: 23 less for .DBF and a fifth file, 256 for 16 more items)
POOLEND:
BSSEND:
'''

RT_UNUSED = (('rt_add', 'rt_neg'), ('rt_mul', 'sdprep'), ('rt_div', 'dv1'),
             ('rt_pow', 'rt_pri'), ('rt_rdbeg', 'rt_stop'), ('rt_abs', 'rt_peek'),
             ('rt_text', 'rt_txs'), ('ff_open', 'ff_st'), ('ff_dosn', 'ff_scr'),
             ('ff_sys', 'ff_setclk'))

def drop(text, pairs):
    """(0.21) cut rt.asm's parts COBOL never calls (FORTRAN's compiled code
    does): each from its first label's line up to the next part kept"""
    for a, b in pairs:
        i = text.index('\n%s:' % a) + 1
        j = text.index('\n%s:' % b, i) + 1
        assert not re.search(r'^\.(if|else|endif)', text[i:j], re.M), a
        text = text[:i] + text[j:]
    return text

def basback(rt):
    """a made program banks BASIC out too (its tables are under it): R6510
    back at its end, as sys_quit does"""
    old = 'rm1:    LDX qu_sp\n        TXS\n'
    assert old in rt
    if fbuild.C128:                     # (C128: rt_main puts the MMU back)
        return rt
    return rt.replace(old, old + '        LDA qu_r6510\n        STA R6510\n')

def source():
    fh, ph, entry = headers()
    head = 'PRGSTART = $%04X\n' % fbuild.BASE
    head += '        .byte ' + ','.join('$%02X' % b for b in fh) + '\n'
    head += 'entry:  JMP boot\n'
    head += 'PCLIB1 = $%04X\n' % (parts.BANK1 - PCLIB_MAX)
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read())
    rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')
    rt = basback(rt)
    rt = drop(rt, RT_UNUSED)
    kw = ''.join('KW_%s = $%02X\n' % (k.replace('-', '_'), 0x40 + i) for i, k in enumerate(KEYWORDS))
    kwtab = 'kwtab:\n' + ''.join('        .byte "%s",0,$%02X,0,0\n' % (k, 0x40 + i) for i, k in enumerate(KEYWORDS)) + '        .byte 0\n'
    boot = '''
HDRLEN = %d
boot:   JSR sys_init
        JMP cold
''' % len(fh)
    cob = expand(open(os.path.join(D, 'cob.asm')).read())
    cob = 'DBF_Y = %d\nDBF_M = %d\nDBF_D = %d\n' % (DBF_DATE[0] - 1900, DBF_DATE[1], DBF_DATE[2]) + cob
    tail = 'proghdr: .byte ' + ','.join('$%02X' % b for b in ph) + '\n'
    tail += '        .byte "RENUM",0\n        .word c_renum\n        .byte 0\n        .byte 0\n'
    if fbuild.C128:                     # (0.22) the source up to the tables; LOAD's buffer RUN's tables
        tail += 'codeend:\nSRC:\nDATAEND = $%04X\nSRCTOP = DATAEND\nFREETOP = DATAEND\n' % dataend()
    else:
        tail += 'codeend:\nSRC:\nSRCTOP = $%04X\nDATAEND = $%04X\nFREETOP = DATAEND\n' % (dataend() - 0x800, dataend())
        tail += 'LDBUF = SRCTOP\nEDPAT = LDBUF\nLDBUFN = DATAEND-SRCTOP\n'      # (0.80) LOAD's and SAVE's buffer: the items' room
    chunks = [head + kw + rt + boot, editor(), cob, kwtab]
    chunks[2], own, stubs = pieces.split(chunks[2], PIECES)
    if fbuild.C128:                     # (0.26)
        assert 'CR_RAM0 = $0E ' in chunks[0]
        chunks[0] = chunks[0].replace('CR_RAM0 = $0E ', 'CR_RAM0 = $3E ')
        more = {**edit.PARTS, **own}
        chunks = gates(chunks, more)
        edit.PARTS.update({k: more[k] for k in edit.PARTS})
        own = {k: more[k] for k in own}
    return ''.join(chunks) + tail + 'OBJ = autorun\n' + bss(), entry, own, stubs

def build(outdir=D, c128=False):
    """the C64's COBOL.R64, or with c128 the C128 mode's cobol128.prg (at
    $1C01, the guard line; rt.asm's C128 parts: one MMU configuration)"""
    fbuild.setup(c128)
    base = fbuild.BASE
    src, entry, own, stubs = source()
    src, text = parts.take(src, 'C', 2, pages=4, c128=c128)
    open(os.path.join(D, 'build128.asm' if c128 else 'build.asm'), 'w').write(src)
    # FORTRAN: rt.asm's 0.15 extras (ff_st, ff_scr ... ff_sys), COBOL's CALLs too
    defines = {'FORTRAN', 'BIGNUM'} | ({'C128'} if c128 else set())
    asm = Assembler(base, defines=defines, names=c128names()) if c128 else Assembler(base, defines=defines)
    code, syms = asm.assemble(src)
    prg = bytes([base & 255, base >> 8]) + code[:syms['SRC'] - base]
    lib, tab, sizes = pieces.library(own, stubs, PIECES, {**c128names(), **syms} if c128 else syms, defines)
    syms['_PIECES'] = sizes
    prg = pieces.patch(prg, syms, tab)
    if c128:                            # (the library: with the editor's parts to bank 1, before them)
        assert len(lib) <= PCLIB_MAX, len(lib)
        lib += bytes(PCLIB_MAX - len(lib))
    prg = parts.finish(prg, syms, text, 'C', edit.parts(), pages=4, c128=c128, before=lib if c128 else b'')
    open(os.path.join(outdir, 'cobol128.prg' if c128 else 'cobol.r64'), 'wb').write(prg)
    if not c128:
        open(os.path.join(outdir, 'cobol.lib'), 'wb').write(lib)
    return prg, syms

if __name__ == '__main__':
    c128 = 'c128' in sys.argv[1:]
    prg, s = build(c128=c128)
    print('%s: %d bytes (%d blocks); code $%04X-$%04X; source $%04X-$%04X; items down from $%04X; tables $%04X-$%04X' % (
        'COBOL128' if c128 else 'COBOL.R64', len(prg), (len(prg) + 253) // 254, fbuild.BASE, s['codeend'], s['SRC'], s['SRCTOP'], s['DATAEND'], s['DATAEND'], s['BSSEND']))
    assert s['BSSEND'] <= s['SHKEEP'] and s['HIGHEND'] <= (0xD000 if c128 else 0xCC00)
    assert not c128 or max(v for k, v in s.items() if k.startswith('kg')) < 0x4000
    if not c128:                        # (0.22) rx_get brings the source's first page back whole: no variable there
        assert s['SRCOUT'] < s['SRC'] & 0xFF00
        print('  with xdos64 and an REU: room to RUN (tokens, items) %d, the source in the REU' % (s['DATAEND'] - s['SRC'] - 248))
    if c128:
        assert s['LOWEND'] <= 0x1C00
        print('  source room %d bytes; room to RUN (tokens, items) %d; $1300-$%04X RUN\'s tables' % (s['DATAEND'] - s['SRC'], s['DATAEND'] - s['SRC'], s['LOWEND']))
