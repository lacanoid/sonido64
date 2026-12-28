#!/usr/bin/env python3
"""Assemble RUN64 SNOBOL into SNOBOL.R64 (docs/SNOBOL.md): the program head
(../build.py's), the runtime (../rt.asm, the parts used), the editor and its
disk commands (../comp.asm), then snobol.asm and the tables made here (the
codes, the functions, the commands). ../comp.asm and ../rt.asm are read, not
changed. snobol.asm's short forms: @NAME (local to the last full label),
.err "X" (the run ended with ?X; a : last: NAME after it), .prs "X", .movw A,B
(a word moved), .movi N,B (a constant), .incw A, .decw A; a branch out of
range becomes a jump by itself."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, AsmError, expand
import build as fbuild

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
           drop asg mat matr repl goto goi jmp note iasg atx defv expr evx evf call ret fret'''.split()
# the functions: name, arguments; each its own code
FUNCS = [('SIZE', 1), ('DUPL', 2), ('REPLACE', 3), ('TRIM', 1), ('REVERSE', 1), ('SUBSTR', 3), ('LPAD', 3), ('RPAD', 3),
         ('INTEGER', 1), ('DATATYPE', 1), ('IDENT', 2), ('DIFFER', 2), ('EQ', 2), ('NE', 2), ('LT', 2), ('LE', 2),
         ('GT', 2), ('GE', 2), ('LGT', 2), ('CHAR', 1), ('ORD', 1), ('INPUT', 3), ('OUTPUT', 3), ('ENDFILE', 1), ('DETACH', 1),
         ('LEN', 1), ('POS', 1), ('RPOS', 1), ('TAB', 1), ('RTAB', 1), ('ANY', 1), ('NOTANY', 1), ('SPAN', 1), ('BREAK', 1),
         ('TABLE', 1), ('ARRAY', 2), ('CONVERT', 2), ('ARBNO', 1), ('DEFINE', 2), ('TIME', 1)]
# what may follow a command (else the line is a statement): 1 "NAME", 2 numbers, 4 *
CMDS = [('LIST', 'c_list', 2), ('RUN', 'c_run', 1), ('NEW', 'c_new', 1), ('SAVE', 'c_save', 1), ('LOAD', 'c_load', 1),
        ('DIR', 'c_dir', 4), ('BYE', 'c_bye', 0), ('EXIT', 'c_bye', 0), ('QUIT', 'c_bye', 0), ('HELP', 'c_help', 0),
        ('DRIVE', 'c_drive', 2), ('RENUM', 'c_renum', 0)]
KEYWORDS = ['ANCHOR', 'TRIM', 'STLIMIT', 'STCOUNT', 'MAXLNGTH', 'MATCHLIMIT', 'UCASE', 'LCASE', 'ALPHABET']
NODES = 'cat alt asg len pos rpos tab rtab rem any notany span break arb bal fail abort fence succeed more iasg at defv expr'.split()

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
   FENCE  P $ X  @X  *X  &ANCHOR = 1
TEXT: SIZE TRIM REVERSE REPLACE(S,A,B)
   DUPL(S,N) SUBSTR(S,I,N) LPAD RPAD
   CHAR ORD  TESTS: IDENT DIFFER LGT
   EQ NE LT LE GT GE INTEGER DATATYPE
TABLES: T = TABLE()  T<'KEY'> = 1
   CONVERT(T,'ARRAY')  A = ARRAY('3,4')
OWN: DEFINE('F(A,B)C') :(RETURN)
FILES: INPUT(.X,'F') OUTPUT(.X,'F')
   ENDFILE(.X)   TIME(): JIFFIES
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
    t += 'O_LEN = %d\nO_BREAK = %d\n' % tuple(len(CODES) + [f for f, _ in FUNCS].index(x) for x in ('LEN', 'BREAK'))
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
    ed = rep(ed, '     **** RUN64 FORTRAN V0.10 ****', '     **** RUN64 SNOBOL V%s ****' % VERSION)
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
    ed = rep(ed, 'shname: .byte "FORTRAN.R64"', 'shname: .byte "SNOBOL.R64"')
    ed = rep(ed, 'fk6:    .byte "MAKE",34,0', 'fk6:    .byte "SAVE",34,0')
    ed = rep(ed, 'ldbuf:  LDA #<LDBUF\n', 'ldbuf:  LDA WRF\n        BNE svbuf\n        LDA #1\n        STA STALE\n        LDA #<LDBUF\n')
    ed = rep(ed, 'nmleave: LDX qu_sp\n        TXS\n', 'nmleave: LDX qu_sp\n        TXS\n        JSR nmfix\n')
    ed = rep(ed, '        BEQ ag9\n        JMP c_run\n', '        BEQ ag9\n        JMP c_run0\n')
    ed = ed.replace(section(ed, '; MAKE "NAME": compile', '; DIR: the language'), '')
    a = ed.rindex('c_help: JSR rt_prs')
    b = ed.index('        JMP cmdok', a)
    ed = ed[:a] + 'c_help: JSR rt_prs\n' + helptext() + '        .byte 0\n        JSR keyhelp\n' + ed[b:]
    look = section(c, '; lookup NAME in table at Z0', 'chkname:')
    err = section(c, '; print ?MSG ERROR [IN line]', '; ===================================================================\n; code emission')
    return "SH_ID = 'N'\nT_EOL = 0\nT_NUM = 1\nT_ID = 2\nT_STR = 3\n" + ed + look + err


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
    return (head + zp + 'TOPMEM = $%04X\n' % TOP + names + const + rt + '\nboot:   JSR sys_init\n        JMP cold\n' + editor()
            + macros(code) + tabs + 'codeend:\n' + bss)


def assemble(src):
    inv = dict(BEQ='BNE', BNE='BEQ', BCC='BCS', BCS='BCC', BMI='BPL', BPL='BMI', BVC='BVS', BVS='BVC')
    n = 0
    while True:                         # a branch out of range: the other way round a JMP
        try:
            code, syms = Assembler(fbuild.BASE).assemble(src)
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


def build():
    fbuild.setup(False)
    code, syms, n, src = assemble(source())
    syms['_FARS'] = n
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    open(os.path.join(D, 'snobol.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms, src


if __name__ == '__main__':
    prg, s, src = build()
    if len(sys.argv) > 1:               # the joined source, to look into
        open(sys.argv[1], 'w').write(src)
    print('SNOBOL.R64: %d bytes (%d blocks); the runtime to $%04X, the editor to $%04X, SNOBOL $%04X-$%04X (%d bytes);'
          ' variables to $%04X; the source, the program and its data to $%04X: %d bytes free (%d far branches)' % (
              len(prg), (len(prg) + 253) // 254, s['boot'], s['snstart'], s['snstart'], s['codeend'],
              s['codeend'] - s['snstart'], s['SRC'], TOP, TOP - s['SRC'] - 1, s['_FARS']))
