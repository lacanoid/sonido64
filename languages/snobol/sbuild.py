#!/usr/bin/env python3
"""Assemble RUN64 SNOBOL into SNOBOL.R64 (docs/SNOBOL.md): the program head
(../build.py's), the runtime (../rt.asm, the parts used), the editor and its
disk commands (../comp.asm), then snobol.asm and the tables made here (the
codes, the functions, the commands). ../comp.asm and ../rt.asm are read, not
changed. snobol.asm's short forms: @NAME (local to the last full label),
.err "X" (the run ended with ?X; a : last: NAME after it), .prs "X", .movw A,B
(a word moved), .movi N,B (a constant), .incw A, .decw A; a branch out of
range becomes a jump by itself.
    python3 sbuild.py         snobol.r64, build.lbl
    python3 sbuild.py c128    snobol128.prg, build128.lbl: the C128's own mode
                              (README.md, "SNOBOL128")
A file's name after them: the joined source goes there."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, AsmError, expand, c128names
import build as fbuild
from gates import gates

VERSION = '0.01'
TOP = 0xBF00            # $BF00-$BFFF: the shell's (SHKEEP)
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 SNOBOL, PATTERNS IN TEXT'), (22, '.SNO/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?MADE WITH RUN64 SNOBOL'

# rt.asm's parts SNOBOL does not use, cut: each from the first text to the second
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', '; ---------------- intrinsic subroutines'),
          ('rt_poke: JSR took', 'sndinit: LDA #15'),
          ('; rt_clk: the jiffy clock', '.ifdef FORTRAN\n; ---------------- FORTRAN\'s (0.15)'),
          (".ifdef FORTRAN\n; ---------------- FORTRAN's (0.15)", '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]

# ---------------- the codes of a compiled statement: O_NAME, its routine op_name.
# A load and the same place's name are neighbours (nam = var + 1 ...)
CODES = '''end st var nam kw kwn ind nind idx nidx int lit null cat alt casg add sub mul div pow neg plus
           drop asg mat matr repl goto goi jmp note iasg atx defv expr evx evf call ncal ret fret goc evr'''.split()
# the functions: name, arguments; each its own code
FUNCS = [('SIZE', 1), ('DUPL', 2), ('REPLACE', 3), ('TRIM', 1), ('REVERSE', 1), ('SUBSTR', 3), ('LPAD', 3), ('RPAD', 3),
         ('INTEGER', 1), ('DATATYPE', 1), ('IDENT', 2), ('DIFFER', 2), ('EQ', 2), ('NE', 2), ('LT', 2), ('LE', 2),
         ('GT', 2), ('GE', 2), ('LGT', 2), ('CHAR', 1), ('ORD', 1), ('INPUT', 3), ('OUTPUT', 3), ('ENDFILE', 1), ('DETACH', 1),
         ('LEN', 1), ('POS', 1), ('RPOS', 1), ('TAB', 1), ('RTAB', 1), ('ANY', 1), ('NOTANY', 1), ('SPAN', 1), ('BREAK', 1), ('REGEX', 2),
         ('TABLE', 1), ('ARRAY', 2), ('CONVERT', 2), ('ARBNO', 1), ('DEFINE', 2), ('TIME', 1), ('EVAL', 1), ('CODE', 1), ('DATA', 1)]
# what may follow a command (else the line is a statement): 1 "NAME", 2 numbers, 4 *
CMDS = [('LIST', 'c_list', 2), ('RUN', 'c_run', 1), ('NEW', 'c_new', 1), ('SAVE', 'c_save', 1), ('LOAD', 'c_load', 1),
        ('DIR', 'c_dir', 4), ('BYE', 'c_bye', 0), ('EXIT', 'c_bye', 0), ('QUIT', 'c_bye', 0), ('HELP', 'c_help', 0),
        ('DRIVE', 'c_drive', 2), ('RENUM', 'c_renum', 0)]
KEYWORDS = ['ANCHOR', 'TRIM', 'STLIMIT', 'STCOUNT', 'MAXLNGTH', 'MATCHLIMIT', 'UCASE', 'LCASE', 'ALPHABET', 'ARG']
NODES = 'cat alt asg len pos rpos tab rtab rem any notany span break arb bal fail abort fence succeed more iasg at defv expr regex'.split()

HELP = '''
EDIT: 10 LOOP L = INPUT :F(END)
CMDS: LIST [A-B] RUN NEW RENUM DIR [*]
      LOAD"F" SAVE["F"] (TEXT, .SNO)
      RUN"P"  DRIVE N  EXIT (QUIT, BYE)
LABEL SUBJECT PATTERN = NEW :S(Y)F(N)
   X = 'CAT'   X 'A' = 'U'   OUTPUT = X
OPERATORS: A B (JOINED) + - * / **
   P ~ Q (EITHER)  P . X (PART INTO X)
PATTERN: LEN(N) SPAN(S) BREAK(S) ANY(S)
   NOTANY(S) POS(N) RPOS(N) TAB(N)
   RTAB(N) REM ARB ARBNO(P) BAL FAIL
   FENCE  P $ X  @X  *X  REGEX('A+')
TEXT: SIZE TRIM REVERSE REPLACE(S,A,B)
   DUPL(S,N) SUBSTR(S,I,N) LPAD RPAD
   CHAR ORD  TESTS: IDENT DIFFER LGT
   EQ NE LT LE GT GE INTEGER DATATYPE
TABLES: T = TABLE()  T<'KEY'> = 1
   CONVERT(T,'ARRAY')  A = ARRAY('3,4')
OWN: DEFINE('F(A)B')  DATA('N(V,W)')
FILES: INPUT(.X,'F') OUTPUT(.X,'F')
   ENDFILE(.X) TIME() EVAL(S) CODE(S)
'''


def macros(src):
    """@NAME, .err, .prs, .movw ...; NAME:: a full label that leaves the @s' reach as it is"""
    out, glob, n = [], '', 0
    I = '\n        '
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
        ln = ''.join(p if p.startswith('"') else re.sub(r"@(\w+)", glob + r'_\1', p) for p in q).rstrip()
        m = re.match(r'(\w+:)?\s*\.(\w+)\s+(.*)$', ln)
        if m and m.group(2) in ('err', 'prs', 'movw', 'movi', 'incw', 'decw'):
            lab, k, a = m.group(1) or '', m.group(2), m.group(3)
            n += 1
            if k in ('err', 'prs'):
                ln = 'JSR %s%s.byte %s,0' % ('rerr' if k == 'err' else 'rt_prs', I, a)
            elif k == 'movw':
                x, y = a.split(',')
                ln = I.join(['LDA %s' % x, 'STA %s' % y, 'LDA %s+1' % x, 'STA %s+1' % y])
            elif k == 'movi':
                x, y = a.split(',')
                ln = I.join(['LDA #<%s' % x, 'STA %s' % y, 'LDA #>%s' % x, 'STA %s+1' % y])
            elif k == 'incw':
                ln = 'INC %s%sBNE iw%d%sINC %s+1\niw%d:' % (a, I, n, I, a, n)
            elif k == 'decw':
                ln = 'LDA %s%sBNE iw%d%sDEC %s+1\niw%d: DEC %s' % (a, I, n, I, a, n, a)
            ln = lab + '\n        ' + ln
        out.append(ln)
    return '\n'.join(out) + '\n'


def tables():
    t = ''.join('O_%s = %d\n' % (c.upper(), i) for i, c in enumerate(CODES))
    t += ''.join('NP_%s = %d\n' % (c.upper(), i + 128) for i, c in enumerate(NODES))
    t += 'O_LEN = %d\nO_REGEX = %d\n' % tuple(len(CODES) + [f for f, _ in FUNCS].index(x) for x in ('LEN', 'REGEX'))
    ops = ['op_' + c for c in CODES] + ['f_' + f.lower() for f, _ in FUNCS]
    assert len(ops) < 128
    code = 'optab:\n' + ''.join('        .word %s-1\n' % o for o in ops)
    code += 'nptab:\n' + ''.join('        .word m_%s-1\n' % c for c in NODES)
    code += 'fntab:\n' + ''.join('        .byte "%s",0,%d,%d,0\n' % (f, len(CODES) + i, n) for i, (f, n) in enumerate(FUNCS)) + '        .byte 0\n'
    code += 'kwtab:\n' + ''.join('        .byte "%s",0,%d,0,0\n' % (k, i * 3) for i, k in enumerate(KEYWORDS)) + '        .byte 0\n'
    code += 'cmdtab:\n' + ''.join('        .byte "%s",0\n        .word %s\n        .byte %d\n' % c for c in CMDS) + '        .byte 0\n'
    return t, code


def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def rep(s, a, b):
    assert s.count(a) == 1, (s.count(a), a)
    return s.replace(a, b)


def helptext():
    out = ''
    for l in HELP.strip('\n').split('\n'):
        items = []
        for i, p in enumerate(l.split('"')):
            if i: items.append('34')
            for j, r in enumerate(p.split('~')):
                if j: items.append('$DD')
                if r: items.append('"%s"' % r)
        out += '        .byte ' + ','.join(items + ['13']) + '\n'
    return out


def editor():
    """comp.asm from cold: to its lexer, FORTRAN's own parts exchanged"""
    c = open(os.path.join(D, '..', 'comp.asm')).read()
    ed = section(c, 'cold:   JSR basout', '; ===================================================================\n; lexer')
    c128 = fbuild.C128
    ed = rep(ed, '     **** RUN64 FORTRAN V0.10 ****', '    **** RUN64 SNOBOL128 V%s ****' % VERSION if c128 else '     **** RUN64 SNOBOL V%s ****' % VERSION)
    ed = rep(ed, '" A TOY FORMULA TRANSLATOR FOR THE C128",13', '" PATTERNS IN TEXT, FOR THE C128",13')
    ed = rep(ed, '" A TOY FORMULA TRANSLATOR FOR THE C64",13', '" PATTERNS IN TEXT, FOR THE C64",13')
    ed = rep(ed, 'cold:   JSR basout\n', 'cold:   JSR basout\n        JSR sninit\n')
    ed = rep(ed, 'nmrepl: LDX qu_sp\n        TXS\n', 'nmrepl: LDX qu_sp\n        TXS\n        JSR nmfix\n')
    ed = ed.replace(section(ed, '        .byte " SOURCE, ",0', '        RTS'), '        .byte " BYTES FREE",13,0\n')
    # a line: a number's (the editor's), a command alone, else a statement
    ed = rep(ed, section(ed, 'dc2:    JSR next', 'dcnone: CLC'), 'dc2:    JMP repl\n')
    ed = rep(ed, 'el5:    LDA #1                  ; (not saved: nmleave)\n        STA CHGD\n',
             'el5:    LDA #1\n        STA CHGD\n        STA STALE               ; (the variables were behind the source)\n')
    ed = rep(ed, 'c_new:  LDA #0\n', 'c_new:  LDA #1\n        STA STALE\n        LDA #0\n')
    ed = ed.replace(section(ed, 'c_run:  LDA TOK', 'c_drive: LDA TOK'), '')
    ed = rep(ed, 's_ext:  .byte ".FOR"', 's_ext:  .byte ".SNO"')
    ed = rep(ed, 'shname: .byte "FORTRAN.R64"', 'shname: .byte "%s"' % ('SNOBOL128' if c128 else 'SNOBOL.R64'))
    ed = rep(ed, 'fk6:    .byte "MAKE",34,0', 'fk6:    .byte "SAVE",34,0')
    ed = rep(ed, 'ldbuf:  LDA #<LDBUF\n', 'ldbuf:  LDA WRF\n        BNE svbuf\n        LDA #1\n        STA STALE\n        LDA #<LDBUF\n')
    ed = rep(ed, 'nmleave: LDX qu_sp\n        TXS\n', 'nmleave: LDX qu_sp\n        TXS\n        JSR nmfix\n')
    ed = rep(ed, '        BEQ ag9\n        JMP c_run\n', '        BEQ ag9\n        JMP c_run0\n')
    # a second word, or an option that is not ours, after the name: &ARG
    ed = rep(ed, "ga3:    CMP #'D'\n        BNE ga4\n", "ga3:    CMP #'D'\n        BNE ga5b\n")
    ed = rep(ed, 'ga5:    LDX #0\n        CMP #34\n', 'ga5b:   LDX FNLEN\n        BEQ ga4\n        JMP garest\nga5:    LDX FNLEN\n        BEQ ga5a\n        JMP garest\nga5a:   CMP #34\n')
    ed = rep(ed, '        LDA #0\n        STA BUF,X\n        STX K_LEN\n        STX qu_zp+COUNT-QUIT_ZP_AT', '        STX K_LEN\n        STX qu_zp+COUNT-QUIT_ZP_AT')
    ed = rep(ed, '(COUNT: the zero page sys_back gives back)\n        JSR sharm\n', '(COUNT: the zero page sys_back gives back)\n        JSR sharg\n        JSR sharm\n')
    ed = ed.replace(section(ed, '; MAKE "NAME": compile', '; DIR: the language'), '')
    a = ed.rindex('c_help: JSR rt_prs')
    b = ed.index('        JMP cmdok', a)
    ed = ed[:a] + 'c_help: JSR rt_prs\n' + helptext() + '        .byte 0\n        JSR keyhelp\n' + ed[b:]
    if c128:                            # the source in bank 1 (snobol.asm, srcin)
        ed = rep(ed, '        JSR shback              ;', '        JSR s1in\n        JSR shback              ;')
        ed = rep(ed, '.else\n        RTS\n.endif\n; shsum:', '.else\n        JMP s1keep\n.endif\n; shsum:')
        ed = rep(ed, 'findline: LDA #<SRC', 'findline: JSR srcin\n        LDA #<SRC')
        ed = rep(ed, 'srcend: LDA #<SRC', 'srcend: JSR srcin\n        LDA #<SRC')
        ed = rep(ed, '        JMP edpage\n', '        JSR srcin\n        JMP edpage\n')
        ed = rep(ed, 'edline: JSR next\n', 'edline: JSR dropf\n        JSR srcin\n        JSR next\n')
    look = section(c, '; lookup NAME in table at Z0', 'chkname:')
    err = section(c, '; print ?MSG ERROR [IN line]', '; ===================================================================\n; code emission')
    return "SH_ID = 'N'\nT_EOL = 0\nT_NUM = 1\nT_ID = 2\nT_STR = 3\n" + ed + look + err


# the zero page under regex.inc's single bytes: N to SCE, SB to SLVA (snobol.asm)
RX_OVER = list(range(0x42, 0x59)) + list(range(0x6E, 0x89))


def regex(bss=None):
    """common/regex.inc (ca65's language) for ../asm6502.py, made anew at each
    build: (names, code, variables). bss: all its variables from there on, as
    ca65 lays them out (tests.py compares the bytes with ca65's)."""
    defs, skip, inbss, glob, anon = {'RX_ZP', 'RX_ONCE'}, [], False, '', 0
    names, code, var, free = [], [], [], list(RX_OVER)
    for ln in open(os.path.join(D, '..', '..', 'common', 'regex.inc')):
        ln = re.sub(r"'(.)'", lambda m: '$%02X' % ord(m[1]), ln.rstrip('\n')).split(';')[0].rstrip()
        w = ln.split()
        if not w:
            continue
        if w[0] in ('.ifdef', '.ifndef'):
            skip.append((w[1] in defs) != (w[0] == '.ifdef'))
            continue
        if w[0] == '.endif':
            skip.pop()
            continue
        if any(skip) or w[0] in ('.assert', '.segment'):
            continue
        if w[0] in ('.pushseg', '.popseg'):
            inbss = w[0] == '.pushseg'
            continue
        if inbss:
            m = re.match(r'(\w+):\s+\.res (\w+)$', ln)
            n = int(m[2]) if m[2].isdigit() else dict(RX_PROGMAX=224, RX_STACK=128, RX_NSLOT=28, RX_DEPTH=8)[m[2]]
            if bss is not None:
                names.append('%s = %d' % (m[1], bss))
                bss += n
            elif n <= 3:                    # (2 and 3 bytes: side by side)
                i = next(i for i in range(len(free)) if free[i:i + n] == list(range(free[i], free[i] + n)))
                names.append('%s = %d' % (m[1], free[i]))
                del free[i:i + n]
            else:
                var.append('%s: .res %d' % (m[1], n))
            continue
        m = re.match(r'(\w+)\s*=\s*(.*)$', ln)
        if m and m[2].startswith('*'):      # NAME = * - LABEL
            code.append('%s_e:' % m[1])
            code.append('%s = %s_e%s' % (m[1], m[1], m[2][1:].replace(' ', '')))
            continue
        if m:
            names.append('%s = %s' % (m[1], m[2].replace(' ', '')))
            continue
        assert w[0][0] != '.' or w[0] in ('.byte', '.lobytes', '.hibytes'), ln
        m = re.match(r'(@?\w*):(?!\w)(.*)$', ln)
        if m:                               # a label: NAME:, @NAME:, :
            if not m[1]:
                anon += 1
                code.append('rx_a%d:' % anon)
            elif m[1][0] == '@':
                code.append('%s_%s:' % (glob, m[1][1:]))
            else:
                glob = m[1]
                code.append(glob + ':')
            ln = m[2]
        ln = ln.strip()
        if not ln:
            continue
        ln = re.sub(r'@(\w+)', glob + r'_\1', ln)
        ln = re.sub(r':(\++|-+)$', lambda m: 'rx_a%d' % (anon + len(m[1]) if m[1][0] == '+' else anon + 1 - len(m[1])), ln)
        m = re.match(r'\.(lo|hi)bytes (.*)$', ln)
        if m:
            ln = '.byte ' + ','.join(('<' if m[1] == 'lo' else '>') + x.strip() for x in m[2].split(','))
        k, _, a = ln.partition(' ')
        code.append('        %s %s' % (k if k[0] == '.' else k.upper(), re.sub(r' ([-+]) ', r'\1', a.strip())))
    return ['\n'.join(x) + '\n' for x in (names, code, var)]


# (C128) where the variables go: under LOAD's buffer and the compiler's part
# of the source, what only a match uses; after it what the KERNAL reads (names)
LOW = 'MNL MNH MK MCL MCH MA MP ANL ANH ASL_ ASH AEL AEH'.split()


def bss128(bss, rxv):
    """at $1300 (the 128's free low RAM), and at $C000 under the KERNAL's ROM"""
    own, ed = rep(bss, '        .bss\n', '').split("; the editor's\n")
    ed, last = ed.split('.ifdef C128\n')
    res = {}
    for ln in own.split('\n'):
        m = re.match(r'(\w+):\s+\.res', ln)
        if m and m[1] in LOW + ['FNB']:
            res[m[1]] = ln + '\n'
            own = own.replace(ln + '\n', '')
    assert len(res) == len(LOW) + 1
    return ('        .bss\nSRC:\n        .org $1300\nLOW1:\n' + ''.join(res[n] for n in LOW) + 'LOW1E:\nLOW1N = LOW1E-LOW1\n' + res['FNB'] + ed + 'LOWEND:\n'
            + '        .org $C000\n' + own + rxv + last.split('.endif\n')[0] + 'HIGHEND:\n')


def source():
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    fh, ph, entry = fbuild.headers()
    head = 'PRGSTART = $%04X\n        .byte ' % fbuild.BASE + ','.join('$%02X' % b for b in fh) + '\nentry:  JMP boot\n'
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read()).replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')
    for a, b in RT_CUT:
        i = rt.index(a)
        rt = rt[:i] + rt[rt.index(b, i):]
    zp = section(open(os.path.join(D, '..', 'comp.asm')).read(), 'TP   = $02', 'KP   = MD')
    x = open(os.path.join(D, 'snobol.asm')).read()
    const, code = x.split(';@CODE\n')
    code, bss = code.split(';@BSS\n')
    names, tabs = tables()
    rxn, rxc, rxv = regex()
    chunks = [head + zp + 'TOPMEM = $%04X\n' % TOP + names + const + rxn + rt + '\nboot:   JSR sys_init\n        JMP cold\n',
              editor() + macros(code) + 'rxcode:\n' + rxc + 'rxend:\n' + tabs + 'codeend:\n']
    if fbuild.C128:
        chunks[0] = rep(chunks[0], 'CR_RAM0 = $0E ', 'CR_RAM0 = $3E ')
        # $D011's top bit is the raster's when read, but where the 128's IRQ comes when written:
        # put back as read past line 255, it never came again (no clock, RUN/STOP held for ever)
        chunks[0] = rep(chunks[0], '        LDA VIC,Y\n        STA qu_vic,X\n', '        LDA VIC,Y\n        CPY #$11\n        BNE si2a\n        AND #$7F\nsi2a:   STA qu_vic,X\n')
        return ''.join(gates(chunks)) + bss128(bss, rxv)
    return ''.join(chunks) + bss.replace('SRC:\n', rxv + 'SRC:\n')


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


def build(c128=False):
    fbuild.setup(c128)
    code, syms, n, src = assemble(source())
    syms['_FARS'] = n
    if c128:
        code = code[:syms['SRC'] - fbuild.BASE]
        assert syms['boot'] < 0x4000 and max(v for k, v in syms.items() if k.startswith('kg')) < 0x4000    # (BASIC's ROM there at the SYS)
        assert syms['LOWEND'] <= 0x1C00 and syms['HIGHEND'] <= 0xC800 and syms['LOW1N'] >= syms['WINN'] and TOP - syms['SRC'] <= 0x3F00
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    open(os.path.join(D, 'snobol128.prg' if c128 else 'snobol.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build128.lbl' if c128 else 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms, src


if __name__ == '__main__':
    args = sys.argv[1:]
    c128 = args[:1] == ['c128']
    prg, s, src = build(c128)
    if args[c128:]:                     # the joined source, to look into
        open(args[c128], 'w').write(src)
    print('%s: %d bytes (%d blocks); the runtime to $%04X, the editor to $%04X, SNOBOL $%04X-$%04X (%d bytes);' % (
        'SNOBOL128' if c128 else 'SNOBOL.R64', len(prg), (len(prg) + 253) // 254, s['boot'], s['snstart'], s['snstart'], s['codeend'], s['codeend'] - s['snstart']))
    if c128:
        print('  variables $1300-$%04X and $C000-$%04X; the source, or the program and its data (the other in bank 1), $%04X-$%04X:'
              ' %d bytes free (%d far branches)' % (s['LOWEND'], s['HIGHEND'], s['SRC'], TOP, TOP - s['SRC'] - 1, s['_FARS']))
    else:
        print('  variables to $%04X; the source, the program and its data to $%04X: %d bytes free (%d far branches)' % (
            s['SRC'], TOP, TOP - s['SRC'] - 1, s['_FARS']))
