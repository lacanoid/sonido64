#!/usr/bin/env python3
"""Assemble RUN64 MASM64 into MASM64.R64 (docs/languages/ASSEMBLER.md): the program
head (../build.py's), the runtime (../rt.asm, the parts used), the editor
and its disk commands (../editor.asm), then masm.asm and the table of
instructions, made from ../asm6502.py's. ../editor.asm and ../rt.asm are read,
not changed. masm.asm's short forms: @NAME, .soft, .err, .prs (its head);
a branch out of range becomes a jump by itself.
    python3 mbuild.py [FILE]        masm.r64, build.lbl (FILE: the joined source)
    python3 mbuild.py c128 [FILE]   masm128.prg, build128.lbl: the C128's own mode"""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, AsmError, OPS, expand, c128names
import editor as edit
import build as fbuild
import parts

VERSION = '0.02'
LETTERS = '+PNCEIODAJKLTH #TEB'
LINES = [(21, '?RUN64 MASM64, AN ASSEMBLER'), (22, '.ASM/R')]
PROG_LETTERS = '+PNCEIOJKH #TE'
PROG_TITLE = '?MADE WITH MASM64'

# rt.asm's parts MASM64 does not use, cut: each from the first text to the second
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', '; ---------------- intrinsic subroutines'),
          ('rt_poke: JSR took', 'sndinit: LDA #15'),
          (".ifdef FORTRAN\n; ---------------- FORTRAN's (0.15)", '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]

# ---------------- the table of instructions
MODES = ['imp', 'acc', 'imm', 'zp', 'zpx', 'zpy', 'abs', 'absx', 'absy', 'ind', 'indx', 'indy', 'rel']
MNAMES = 'IMP ACC IMM ZP ZPX ZPY ABS ABX ABY IND INX INY REL'.split()
F = dict(imm=0x80, ind=0x40 | 0x20 | 2, indx=0x40 | 0x10 | 2, indy=0x40 | 8 | 2, abs=0x20 | 2, absx=0x20 | 0x10 | 2,
         absy=0x20 | 8 | 2, zp=2, zpx=0x10 | 2, zpy=8 | 2, rel=4 | 2, acc=1, imp=0)
LEN = dict(imp=1, acc=1, abs=3, absx=3, absy=3, ind=3)


def tables():
    rows = lambda xs: '\n'.join('        .byte ' + ','.join(str(x) for x in xs[i:i + 16]) for i in range(0, len(xs), 16)) + '\n'
    first, ops, modes = [], [], []
    for m in sorted(OPS):
        first.append(len(ops))
        for k in sorted(OPS[m], key=MODES.index):
            ops.append(OPS[m][k])
            modes.append(MODES.index(k))
    first.append(len(ops))
    return ('; (mbuild.py) the instructions: their names, each one\'s first place in mops and mmodes\n'
            'mnames:\n' + ''.join('        .byte "%s"\n' % m for m in sorted(OPS)) + '        .byte 0\n'
            'mfirst:\n' + rows(first) + 'mops:\n' + rows(ops) + 'mmodes:\n' + rows(modes)
            + 'mflags:\n' + rows([F[m] for m in MODES]) + 'mlens:\n' + rows([LEN.get(m, 2) for m in MODES]))


CONST = ''.join('M_%s = %d\n' % (n, i) for i, n in enumerate(MNAMES)) + '''MOPN = %d
F_WORD = $20
F_X    = $10
F_Y    = $08
F_REL  = $04
NMAX   = 16             ; a name's letters at most
ORG0   = $C000          ; where a program goes without *=
SRCTOP = $A000          ; the source at most to here; then the names, down
SYMTOP = $BF00          ;  from here (SHKEEP is above)
FREETOP = SRCTOP
NAMLO  = SRCTOP
ROMAT  = $E0            ; (a page) the KERNAL from here
TABAT  = SRCTOP         ; the table of names, C64.SYM, at most
TABMAX = $0A00
LDBUF  = $AF00          ; LOAD's and SAVE's buffer (the names go: ldbuf)
LDBUFN = SYMTOP-LDBUF
EDPAT  = $9C00          ; the editor's parts run here (../parts.py): the source's last four pages
WINAT  = $C000          ; MAKE's window
WINN   = $0C00
INCMAX = 8              ; .INCLUDEs at most
STKEY  = $91            ; (common/sys.inc's names)
CBINV  = $0316
MEM_P2FREE = $02A7
CIA1_CRA = $DC0E
CIA2_PRA = $DD00
CIA2_ICR = $DD0D
ZP0    = $02            ; our zero page, kept for a stopped program:
ZPN    = 62             ;  $02-$3F, ARG and PTR
PC     = $2B            ; where the next byte goes
VAL    = $2D            ; (3) a sum's value
V2     = $30            ; (3) its right side
EFWD   = $33            ; its flags (expr)
SP0    = $34            ; a name's entry
W      = $36            ; the monitor's address
NM_P   = $38            ; names.inc's
LP2    = $3A            ; .INCLUDE's text, its name
NM_NAME = NAME
NM_LEN = NLEN
''' % sum(len(v) for v in OPS.values())


# the C128's (.ifdef C128): the names, C128.SYM and MAKE's window in bank 1, read and written by a
# few routines in the zero page (FZP: both banks see it); source and programs up to $BEFF in bank 0
CONST128 = {'ORG0': '$1300', 'SRCTOP': '$BF00', 'TABAT': '$0400', 'TABMAX': '$0C00', 'LDBUF': '$1300', 'EDPAT': '$1300', 'LDBUFN': '$0900', 'WINAT': '$1000',
            'WINN': '$2000', 'ZPN': '142', 'NAMLO': '$3000', 'ROMAT': '$C0'}
BOOT128 = '''
PRGTOP = SRCTOP         ; programs up to here
CR_RAM1 = $4E           ; RAM 1 up to $BFFF, the I/O, the KERNAL's ROMs
FZP    = $40
FZLD   = FZP
FZLDP  = FZP+fzldp+1-fzcode
FZST   = FZP+fzst-fzcode
FZSTP  = FZP+fzstp+1-fzcode
FZCH   = FZP+fzch-fzcode
FZLEN  = FZP+fzlen+1-fzcode
FZLET  = FZP+fzlet+1-fzcode
; the 128's KERNAL comes to these with its ROMs in, BASIC's over $4000: they
; are below it. Under A X Y it pushed the configuration
pgirq:  LDA STKEY
        CMP #$7F
        BEQ pgi1
        JMP (OLDIRQ)
pgi1:   LDX #0
        BEQ pgi2
pgbrk:  LDX #2
pgi2:   PLA
        LDA #CR_RAM0
        STA MMU_CR
        JMP pgstop
        .byte 0
OLDIRQ: .word 0
; far: the byte at (SP0),Y or (NM_P),Y of bank 1. farsp, farnm: A it, its
; flags; farspk, farnmk: in FARB, A and C kept; stasp, stanm: A there. X, Y kept
farset: LDX #fzend-fzcode-1
fas1:   LDA fzcode,X
        STA FZP,X
        DEX
        BPL fas1
        RTS
fzcode: LDX #CR_RAM1
        STX MMU_CR
fzldp:  LDA (SP0),Y
        LDX #CR_RAM0
        STX MMU_CR
        RTS
fzst:   LDX #CR_RAM1
        STX MMU_CR
fzstp:  STA (SP0),Y
        LDX #CR_RAM0
        STX MMU_CR
        RTS
; fzch: SP0 on along its chain to an entry with this length and first
; letter (SP0+1 0: none)
fzch:   LDX #CR_RAM1
        STX MMU_CR
fzc1:   LDY #3
        LDA (SP0),Y
fzlen:  CMP #0
        BNE fzc2
        LDY #7
        LDA (SP0),Y
fzlet:  CMP #0
        BEQ fzc3
fzc2:   LDY #0
        LDA (SP0),Y
        TAX
        INY
        LDA (SP0),Y
        STX SP0
        STA SP0+1
        BNE fzc1
fzc3:   LDX #CR_RAM0
        STX MMU_CR
        RTS
fzend:
farsp:  STX FARX
        LDX #SP0
        BNE fbyt
farnm:  STX FARX
        LDX #NM_P
fbyt:   STX FZLDP
        JSR FZLD
        STA FARB
        LDX FARX
        LDA FARB
        RTS
farspk: STA FARA
        JSR farsp
        LDA FARA
        RTS
farnmk: STA FARA
        JSR farnm
        LDA FARA
        RTS
stasp:  STX FARX
        LDX #SP0
        BNE sta1
stanm:  STX FARX
        LDX #NM_P
sta1:   STX FZSTP
        JSR FZST
        LDX FARX
        RTS
'''


def far(src):
    """(C128) what goes through SP0 and NM_P is in bank 1"""
    def f(m):
        lab, op, p = m[1] or '', m[2], m[3]
        n = 'sp' if p == 'SP0' else 'nm'
        return '%s JSR %s%s' % (lab, 'far' if op == 'LDA' else 'sta', n) if op in ('LDA', 'STA') else '%s JSR far%sk\n        %s FARB' % (lab, n, op)
    out = re.sub(r'^(@?\w+::?)?[ \t]+(LDA|STA|CMP|ADC|SBC) \((SP0|NM_P)\),Y', f, src, flags=re.M)
    left = re.findall(r'^[^;\n]*\((?:SP0|NM_P)\),Y.*', out, re.M)
    assert not left, left                # (each must be one of these five)
    return out


def macros(src):
    """@NAME, .soft, .err, .prs; NAME:: a full label that leaves the @s' reach as it is"""
    out, glob = [], ''
    for ln in src.split('\n'):
        if ln[:1] == ';':
            continue
        m = re.match(r'([A-Za-z_]\w*):(:?)', ln)
        if m and m.group(2):
            ln = ln.replace('::', ':', 1)
        elif m:
            glob = m.group(1)
        code = re.split(r';(?=(?:[^"]*"[^"]*")*[^"]*$)', ln)[0]       # (not in quotes)
        q = re.split(r'("[^"]*")', code)
        q = [p if p.startswith('"') else re.sub(r"@(\w+)", glob + r'_\1', p) for p in q]
        ln = ''.join(q)
        m = re.match(r'(\w+:)?\s*\.(soft|err|prs) "([^"]*)"', ln)
        if m:
            lab, k, t = m.group(1) or '', m.group(2), m.group(3)
            items = ','.join('"%s"' % p if p else '' for p in t.split('|')).replace(',', ',13,') if '|' in t else '"%s"' % t
            if '|' in t:
                items = ','.join(x for i, p in enumerate(t.split('|')) for x in ((['13'] if i else []) + (['"%s"' % p] if p else [])))
            ln = '%s JSR %s\n        .byte %s,0' % (lab, 'rt_prs' if k == 'prs' else 'serr', items)
            if k == 'err':
                ln += '\n        JMP giveup'
        out.append(ln)
    return '\n'.join(out) + '\n'


def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def rep(s, a, b):
    assert s.count(a) == 1, (s.count(a), a)
    return s.replace(a, b)


def editor():
    """the languages' editor (../editor.asm), as this one wants it"""
    help_ = HELP.replace('C0FF', '13FF').replace('C000', '1300') if fbuild.C128 else HELP
    c = edit.take('MASM128' if fbuild.C128 else 'MASM64', EXT='".ASM"', FILE='"MASM128"' if fbuild.C128 else '"MASM64.R64"',
                  BANNER='"     **** RUN64 MASM%s V%s ****"' % ('128' if fbuild.C128 else '64', VERSION),
                  TITLE='" AN ASSEMBLER FOR THE C%s",13," TYPE HELP FOR HELP"' % ('128' if fbuild.C128 else '64'),
                  HELP=''.join('        .byte %s,13\n' % ','.join(
        x for i, p in enumerate(l.split('"')) for x in ((['34'] if i else []) + (["\"%s\"" % p] if p else []))) if l else '        .byte 13\n'
        for l in help_.strip('\n').split('\n')).replace('~', '",$DD,"') + '        .byte 0')
    ed = section(c, 'cold:   JSR basout', '; ===================================================================\n; lexer')
    look = section(c, '; lookup NAME in table at Z0', 'chkname:')
    err = section(c, '; print ?MSG ERROR [IN line]', '; ===================================================================\n; code emission')
    return "SH_ID = 'S'\nT_EOL = 0\nT_NUM = 1\nT_ID = 2\nT_STR = 3\n" + ed + look + err


HELP = '''
EDIT: 10 LDA #1  (10 ALONE DELETES IT)
CMDS: LIST [A-B] RUN NEW RENUM DIR [*]
      LOAD"F" SAVE["F"] (TEXT, .ASM)
      RUN NAME (START THERE)  MAKE"P"
      RUN"P"  DRIVE N  EXIT (QUIT, BYE)
      NAMES AUTO ZEROS NUMBERS  CTRL+G
      SYM [NAME] [*] THE NAMES  SYM"F"
SOURCE: LOOP LDA #1  NAME = 5  ; NOTE
 *= $C000  .BYTE 1,"A"  .WORD LOOP
 .TEXT "HI"  .SCREEN "HI"  .RES 16
 .INCLUDE "F"  @L UNTIL THE NEXT NAME
 $FF %101 255 "A"  <LOOP >LOOP (HIGH)
 + - * / & ~ ^ << >> ( )  *: HERE
MONITOR (HEX, OR A NAME):
 M C000 [C0FF] MEMORY (RETURN: CHANGED)
 D C000 [C0FF] DISASSEMBLE (THE SAME)
 A C000 LDA #1 ASSEMBLE A LINE
 R REGISTERS   Z [C000] ONE STEP
 G [C000] GO ON (AFTER BRK, RUN/STOP)
'''

CMDS = [('LIST', 'c_list'), ('RUN', 'c_run'), ('NEW', 'c_new'), ('SAVE', 'c_save'), ('LOAD', 'c_load'), ('DIR', 'c_dir'),
        ('BYE', 'c_bye'), ('EXIT', 'c_bye'), ('QUIT', 'c_bye'), ('HELP', 'c_help'), ('DRIVE', 'c_drive'), ('RENUM', 'c_renum'), ('NAMES', 'c_names'), ('AUTO', 'c_auto'), ('ZEROS', 'c_zero'), ('NUMBERS', 'c_nums'),
        ('M', 'c_m'), ('R', 'c_r'), ('D', 'c_d'), ('A', 'c_a'), ('Z', 'c_z'), ('G', 'c_g'), ('MAKE', 'c_make'), ('SYM', 'c_sym')]

# not in the file: the variables, then the source
BSS = '''
        .bss
NAME:   .res 16
NLEN:   .res 1                  ; (right after it: keepnm)
        .res 1
KWH:    .res 2                  ; (JMP (KWH): not across a page, build checks)
LNAME:  .res 17
STRBUF: .res 81
STRLEN: .res 1
ATP:    .res 2                  ; the command's arguments
RTP:    .res 2
CURLINE: .res 2
CSP:    .res 1
ASP:    .res 1
LXQ:    .res 1
NBASE:  .res 1
NDIG:   .res 1
NEST:   .res 1
PASS:   .res 1
FINDF:  .res 1
MONF:   .res 1
LERR:   .res 1
NERR:   .res 1
NOTF:   .res 1
ANY:    .res 1
ISLAB:  .res 1
SCRF:   .res 1
FILL:   .res 1
CNT:    .res 2
MN:     .res 1
MODEW:  .res 1
IDX:    .res 1
WID:    .res 1
HEADS:  .res 64
SYMLO:  .res 2
FREELO: .res 2
PLO:    .res 2
PHI:    .res 2
RUNA:   .res 2
RUNOK:  .res 1
FADR:   .res 2
FLINE:  .res 2
OLDIRQ: .res 2
OLDBRK: .res 2
PACT:   .res 1                  ; 1: a program is stopped
RUNSP:  .res 1
RPC:    .res 2                  ; its registers (s_regs' order)
RA:     .res 1
RX:     .res 1
RY:     .res 1
RS:     .res 1
RP:     .res 1
STPX:   .res 1
TAKEN:  .res 1
TAILF:  .res 1
BRTO:   .res 2
NXT:    .res 2
STEPB:  .res 9
ZPSAV:  .res 66
WE:     .res 2
MLAST:  .res 2
ROWS:   .res 1
MWRAP:  .res 1
MFL:    .res 1
MX:     .res 1
MLEN:   .res 1
LNUM:   .res 2
TLEN:   .res 1
MVN:    .res 1
LISTLO: .res 2
LISTHI: .res 2
LLY:    .res 1
GLX:    .res 1
FNLEN:  .res 1
FNAME:  .res 20
CURLEN: .res 1
CURDEV: .res 1
CURNM:  .res 16
CHGD:   .res 1
CUREND:
SVDEV:  .res 1
DEV:    .res 1
RUNF:   .res 1
GAD:    .res 1
GAT:    .res 1
INUMS:  .res 1                  ; (incload) 1: behind a line's number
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
PGN:    .res 2
PGX:    .res 1
PGY:    .res 1
CUTF:   .res 1
ZERN:   .res 1
OPNBUF: .res 24
STBUF:  .res 42
SFL:    .res 1
SYMLIM: .res 1                  ; the page the names stop at, down
TABIN:  .res 1                  ; the table is there
TABNO:  .res 1
TABU:   .res 1
TABS:   .res 2
TABEND: .res 2
ANYT:   .res 1
REDO:   .res 1
SCOPE:  .res 2
INCN:   .res 1                  ; .INCLUDE: how many came in this pass,
INCK:   .res 1                  ;  are in memory,
INCD:   .res 1                  ;  are open; the one read ($FF: the source)
INCF:   .res 1
FINC:   .res 1
INCP:   .res 2                  ; its line
INCE:   .res 8
INCA:   .res 9
INCAH:  .res 9
INCML:  .res 8
INCMH:  .res 8
MAKEF:  .res 1
HEADF:  .res 1
ORGF:   .res 1
WIN:    .res 2
CNTB:   .res 2
KLAST:  .res 4
KBEST:  .res 4
KTHIS:  .res 4
GOF:    .res 1
NM_ADR: .res 2
NM_V:   .res 5
SRC:
'''


def source():
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    fh, ph, entry = fbuild.headers()
    head = 'PRGSTART = $%04X\n        .byte ' % fbuild.BASE + ','.join('$%02X' % b for b in fh) + '\nentry:  JMP boot\n'
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read()).replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')
    for a, b in RT_CUT:
        i = rt.index(a)
        rt = rt[:i] + rt[rt.index(b, i):]
    rt = rep(rt, 'sys_back: JSR io_fast', 'sys_back: JSR brkoff\n        JSR io_fast')
    zp = section(open(os.path.join(D, '..', 'comp.asm')).read(), 'TP   = $02', 'KP   = MD')
    cmd = 'cmdtab:\n' + ''.join('        .byte "%s",0\n        .word %s\n        .byte 0\n' % c for c in CMDS) + '        .byte 0\n'
    main = open(os.path.join(D, 'masm.asm')).read() + open(os.path.join(D, 'masm2.asm')).read()
    names, const, bss, boot = expand('.include "names.inc"\n'), CONST, BSS, '\nboot:   JSR sys_init\n        JMP cold\n'
    if fbuild.C128:
        for k, v in CONST128.items():
            const, n = re.subn(r'^(%s\s*=) *[^\s;]+' % k, r'\1 ' + v, const, flags=re.M)
            assert n == 1, k
        main = far(main.replace('C64.SYM', 'C128.SYM').replace('(C64 NAMES)', '(C128 NAMES)').replace('MASM64 IS THERE', 'MASM128 IS THERE'))
        names, boot = far(names), '\nboot:   JSR sys_init\n        JSR farset\n        JMP cold\n' + BOOT128
        bss = rep(rep(bss, 'OLDIRQ: .res 2\n', ''), 'ZPSAV:  .res 66\n', 'ZPSAV:  .res ZPN+4\nFARX:   .res 1\nFARA:   .res 1\nFARB:   .res 1\nCHX:    .res 1\n')
    return head + zp + const + rt + boot + editor() + macros(main) + names + tables() + cmd + 'codeend:\n' + bss


def assemble(src):
    inv = dict(BEQ='BNE', BNE='BEQ', BCC='BCS', BCS='BCC', BMI='BPL', BPL='BMI', BVC='BVS', BVS='BVC')
    n = 0
    while True:                         # a branch out of range: the other way round a JMP
        try:
            code, syms = (Assembler(fbuild.BASE, defines={'C128'}, names=c128names()) if fbuild.C128 else Assembler(fbuild.BASE)).assemble(src)
            return code, syms, n, src
        except AsmError as e:
            bad = re.findall(r'^line (\d+) \((?:[^\n]*)\): branch out of range', str(e), re.M)
            if not bad:
                raise
        lines = expand(src).split('\n')
        for i in map(int, bad):
            n += 1
            m = re.match(r'(\w+:)?\s*(\w+)\s+(\w+)', lines[i - 1])
            lines[i - 1] = '%s %s far%d\n JMP %s\nfar%d:' % (m[1] or '', inv[m[2]], n, m[3], n)
        src = '\n'.join(lines)


# a part comes to EDPAT: not over the source
ROOM = '        JSR srcend\n        LDA Z2+1\n        CMP #>EDPAT\n        BCC iogm\n        JMP oom\niogm:\n'


def build(c128=False):
    fbuild.setup(c128)
    src = source()
    src, text = parts.take(src, 'M', 2, '' if c128 else ROOM, pages=4, c128=c128)
    code, syms, n, src = assemble(src)
    syms['_FARS'] = n
    for v in ('RPC', 'KWH', 'RUNA', 'OLDIRQ'):          # (JMP (v): not across a page)
        assert syms[v] & 255 != 255, v
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    if c128:
        assert syms['cold'] < 0x4000                    # (pgirq and OLDIRQ are before it)
        prg = prg[:2 + syms['codeend'] - fbuild.BASE]
    prg = parts.finish(prg, syms, text, 'M', edit.parts(), pages=4, c128=c128)
    open(os.path.join(D, 'masm128.prg' if c128 else 'masm.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build128.lbl' if c128 else 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms, src


if __name__ == '__main__':
    args = sys.argv[1:]
    c128 = args[:1] == ['c128']
    prg, s, src = build(c128)
    if args[c128:]:                     # the joined source, to look into
        open(args[c128], 'w').write(src)
    print('%s: %d bytes (%d blocks); the runtime to $%04X, the editor to $%04X, the assembler and the monitor'
          ' $%04X-$%04X (%d bytes); variables to $%04X; the source to $%04X: %d bytes free (%d far branches)' % (
              'MASM128' if c128 else 'MASM64.R64', len(prg), (len(prg) + 253) // 254, s['boot'], s['inctp'], s['inctp'], s['codeend'], s['codeend'] - s['inctp'],
              s['SRC'], s['SRCTOP'], s['SRCTOP'] - s['SRC'] - 1, s['_FARS']))
