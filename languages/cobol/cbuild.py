#!/usr/bin/env python3
"""Assemble RUN64 COBOL into COBOL.R64: the runtime (../rt.asm), the editor
and its disk commands (from ../comp.asm), and the interpreter (cob.asm)."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, c128names, expand
import build as fbuild

VERSION = '0.26'                    # (0.20: forms, AT and the SCREEN SECTION; 0.21: a .DBF's buffer as long as needed; 0.22: the source in the REU while it runs)
VERSION128 = '0.28'                 # the C128 build's (0.16: 80 columns; 0.17: the file's name; 0.18: the drives at 1 MHz; 0.19: LOADING...; 0.20: the file API; 0.21: forms, .DBF; 0.22: the source in bank 1 while it runs; 0.23: as 0.21; 0.24: as 0.22)
DBF_DATE = (2026, 12, 19)           # a new .DBF's date when none was read (dbf.inc): this version's, kept so the build is the same every day
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 COBOL, A TOY COBOL INTERPRETER'), (22, '.CBL/R')]
PROG_LETTERS = '+PNCEIOJKH #TB'
PROG_TITLE = '?A PROGRAM MADE WITH RUN64 COBOL'

KEYWORDS = '''DISPLAY ACCEPT MOVE ADD SUBTRACT MULTIPLY DIVIDE COMPUTE IF ELSE END-IF PERFORM
END-PERFORM GO STOP EXIT CONTINUE CALL OPEN CLOSE READ WRITE
INPUT OUTPUT EXTEND AT END END-READ SELECT FD TIME
TO FROM BY INTO GIVING REMAINDER ROUNDED TIMES UNTIL VARYING THRU THROUGH RUN PROGRAM USING THEN
NOT AND OR EQUAL EQUALS GREATER LESS THAN IS POSITIVE NEGATIVE
ZERO ZEROS ZEROES SPACE SPACES
WITH NO ADVANCING UPON CONSOLE
DIVISION SECTION IDENTIFICATION ID PROGRAM-ID ENVIRONMENT DATA WORKING-STORAGE PROCEDURE
PIC PICTURE VALUE VALUES OCCURS FILLER
SCREEN LINE COL COLUMN REVERSE-VIDEO HIGHLIGHT BLANK BELL AUTO SECURE FOREGROUND-COLOR
DEPENDING ON'''.split()

def headers():
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    return fbuild.headers()

def section(text, start, end):
    a = text.index(start)
    b = text.index(end, a)
    return text[a:b]

def editor():
    c = open(os.path.join(D, '..', 'comp.asm')).read()
    ed = section(c, 'cold:   JSR basout', '; ===================================================================\n; lexer')
    if fbuild.C128:
        ed = ed.replace('     **** RUN64 FORTRAN V0.10 ****', '    **** RUN64 COBOL128 V%s ****' % VERSION128)
    else:
        ed = ed.replace('     **** RUN64 FORTRAN V0.10 ****', '      **** RUN64 COBOL V%s ****' % VERSION)
    ed = ed.replace('" A TOY FORMULA TRANSLATOR FOR THE C64",13', '" A TOY COBOL FOR THE C64",13')
    ed = ed.replace('" A TOY FORMULA TRANSLATOR FOR THE C128",13', '" A TOY COBOL FOR THE C128",13')
    old = '''        .byte " SOURCE, ",0     ; FORTRAN: the compiled program's room too
        LDA #<CODEFREE
        LDX #>CODEFREE
        JSR rt_pru
        JSR rt_prs
        .byte " CODE BYTES FREE",13,0'''
    assert old in ed
    if fbuild.C128:                     # (0.22) the room to RUN in too: the source is in bank 1 then
        ed = ed.replace(old, '''        .byte " BYTES FREE, ",0
        LDA #<DATAEND-SRC
        LDX #>DATAEND-SRC
        JSR rt_pru
        JSR rt_prs
        .byte " TO RUN",13,0''')
    else:                               # (0.22) with xdos64 and an REU, the room to RUN in too
        ed = ed.replace(old, '        .byte " BYTES FREE",0\n        JSR rxroom\n        LDA #13\n        JSR CHROUT')
    old = 'mready: JSR io_fast'
    assert old in ed
    ed = ed.replace(old, 'mready: JSR srcback             ; (0.22) the source back from bank 1 or the REU\n        JSR io_fast')
    ed = ed.replace('        JSR getargs             ; BUF and COUNT, before anything uses them',
                    '        JSR getargs             ; BUF and COUNT, before anything uses them\n        JSR cmdmode')
    ed = ed.replace('docmd:  TSX\n        STX CSP\n', 'docmd:  TSX\n        STX CSP\n        JSR cmdmode\n')
    ed = ed.replace('''edline: JSR next
        LDA TOKV''', '''edline: JSR next
        LDA TOK
        CMP #T_NUM
        BEQ edl0
        JMP synerr
edl0:   LDA TOKV''')
    ed = ed.replace("CMP #'-'", 'CMP #TK_MINUS')
    ed = ed.replace('s_ext:  .byte ".FOR"', 's_ext:  .byte ".CBL"')
    ed = ed.replace('shname: .byte "FORTRAN.R64"', 'shname: .byte "%s"' % ('COBOL128' if fbuild.C128 else 'COBOL.R64'))
    ed = "SH_ID = 'O'             ; the shell's letter (KEEP's k_id)\n" + ed
    a = ed.index('crs:    LDA CSP'); b = ed.index('c_drive:')
    ed = ed[:a] + '''crs:    JSR prep
        JSR cobrun
        JSR rt_fclall           ; its files closed (and CLRCHN)
        JMP cmdok

''' + ed[b:]
    a = ed.index('c_make: JSR takename'); b = ed.index('cm3:    JSR mkscr')
    ed = ed[:a] + '''c_make: JSR takename
        JSR prep                ; RUN's first two steps: the program checked
        JSR srcback             ; (0.22) the source back from bank 1 or the REU
''' + ed[b:]
    ed = ed.replace('''        LDA #MS
        LDX CP
        LDY CP+1
        JSR SAVE''', '''        JSR srcend
        INC Z2
        BNE cm6
        INC Z2+1
cm6:    LDA #MS
        LDX Z2
        LDY Z2+1
        JSR SAVE''')
    a = ed.index('c_help: JSR rt_prs'); b = ed.index('        JMP cmdok', a)
    ed = ed[:a] + '''c_help: JSR rt_prs
        .byte 13,"EDIT: 10 DISPLAY 'HI'.  (10=LINE NO.)",13
        .byte "      10 (ALONE) DELETES LINE 10",13
        .byte "CMDS: LIST [A-B] RUN NEW RENUM DIR [*]",13
        .byte "      LOAD",34,"F",34," SAVE[",34,"F",34,"] (TEXT, .CBL)",13
        .byte "      MAKE",34,"F",34," (STAND-ALONE PROGRAM)",13
        .byte "      RUN",34,"P",34," (A PROGRAM, THEN BACK)",13
        .byte "      DRIVE N  EXIT (QUIT, BYE)",13
        .byte "VERBS: DISPLAY ACCEPT MOVE ADD SUBTRACT",13
        .byte " MULTIPLY DIVIDE COMPUTE IF PERFORM GO",13
        .byte " STOP CALL OPEN READ WRITE CLOSE",13
        .byte "CALL: CLS COLOR INK LOCATE PLOT WAIT",13
        .byte " SOUND POKE RANDOM KEY JOY PEEK TIMER",13
        .byte " SYS DOS DOSERR STATUS FRE CLOCK SCREEN",13
        .byte " SCOLOR POS ROW GETKEY BORDER PAPER",13
        .byte " VOLUME WAVE VOICE REVERS",13,0
        JSR keyhelp
''' + ed[b:]
    ed = ed.replace('''        .byte "RENUM",0
        .word c_renum
        .byte 0
        .byte 0
proghdr: PROGHDR_BYTES
compend:''', '')
    lex = section(c, 'inctp:  INC TP', 'next:   LDY #0')
    look = section(c, '; lookup NAME in table at Z0', 'chkname:')    # (0.21) not chkname, expect: FORTRAN's
    errs = section(c, 'synerr: JSR cerr', '; ===================================================================\n; code emission')
    cmdtab = section(c, 'cmdtab: .byte "LIST",0', 'proghdr: PROGHDR_BYTES')
    return ed + lex + look + errs + cmdtab

LOW128 = '''
        .bss
        .org $1300              ; (C128 0.22) $1300-$1BFF: RUN's big tables, LOAD's and SAVE's buffer between
ITEMS:  .res 1280                ; (0.20, .DBF) 80 items (64 before)
PARAS:  .res 512
PSTK:   .res 240
LBUF:   .res 128                 ; (0.22) the source's line being read, from bank 1
LOWEND:
LBUFN = 128
LDBUF = ITEMS
LDBUFN = LOWEND-ITEMS
'''

def resbytes(text):
    return sum(int(n) for n in re.findall(r'\.res (\d+)', text))

def bss():
    t = bss64()
    if not fbuild.C128:
        return t
    for name in ('ITEMS', 'PARAS', 'PSTK'):     # (0.22) to $1300: the room under $C000 for the source
        t, n = re.subn(r'\n%s: +\.res \d+[^\n]*' % name, '', t)
        assert n == 1
    t = t.replace('.org $B100', '.org DATAEND')
    return LOW128 + t

def dataend():
    """where the items' room ends: $B100, or on the C128 the tables' page
    below SHKEEP ($BFF0)"""
    if not fbuild.C128:
        return 0xB100
    return (0xBFF0 - resbytes(bss().split('.org DATAEND')[1])) & 0xFF00

def bss64():
    return '''
; ---------------- not in the file: tables and variables (under BASIC's ROM, $B100-$BFFF) ----------------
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
VBUF:   .res 84
EVLEN:  .res 1
PICBUF: .res 32
PICLEN: .res 1
NUMBUF: .res 16
NUMLEN: .res 1
DIGBUF: .res 12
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
FRECLO: .res 5
FRECHI: .res 5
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
        tail += 'codeend:\nSRC:\nSRCTOP = $A900\nDATAEND = $B100\nFREETOP = DATAEND\n'
        tail += 'LDBUF = SRCTOP\nLDBUFN = DATAEND-SRCTOP\n'      # (0.80) LOAD's and SAVE's buffer: the items' room
    return head + kw + rt + boot + editor() + cob + kwtab + tail + 'OBJ = autorun\n' + bss(), entry

def build(outdir=D, c128=False):
    """the C64's COBOL.R64, or with c128 the C128 mode's cobol128.prg (at
    $1C01, the guard line; rt.asm's C128 parts: one MMU configuration)"""
    fbuild.setup(c128)
    base = fbuild.BASE
    src, entry = source()
    open(os.path.join(D, 'build128.asm' if c128 else 'build.asm'), 'w').write(src)
    # FORTRAN: rt.asm's 0.15 extras (ff_st, ff_scr ... ff_sys), COBOL's CALLs too
    asm = Assembler(base, defines={'C128', 'FORTRAN'}, names=c128names()) if c128 else Assembler(base, defines={'FORTRAN'})
    code, syms = asm.assemble(src)
    prg = bytes([base & 255, base >> 8]) + code[:syms['SRC'] - base]
    open(os.path.join(outdir, 'cobol128.prg' if c128 else 'cobol.r64'), 'wb').write(prg)
    return prg, syms

if __name__ == '__main__':
    c128 = 'c128' in sys.argv[1:]
    prg, s = build(c128=c128)
    print('%s: %d bytes (%d blocks); code $%04X-$%04X; source $%04X-$%04X; items down from $%04X; tables $%04X-$%04X' % (
        'COBOL128' if c128 else 'COBOL.R64', len(prg), (len(prg) + 253) // 254, fbuild.BASE, s['codeend'], s['SRC'], s['SRCTOP'], s['DATAEND'], s['DATAEND'], s['BSSEND']))
    assert s['BSSEND'] <= s['SHKEEP']
    if not c128:                        # (0.22) rx_get brings the source's first page back whole: no variable there
        assert s['SRCOUT'] < s['SRC'] & 0xFF00
        print('  with xdos64 and an REU: room to RUN (tokens, items) %d, the source in the REU' % (s['DATAEND'] - s['SRC'] - 248))
    if c128:
        assert s['LOWEND'] <= 0x1C00
        print('  source room %d bytes; room to RUN (tokens, items) %d; $1300-$%04X RUN\'s tables' % (s['DATAEND'] - s['SRC'], s['DATAEND'] - s['SRC'], s['LOWEND']))
