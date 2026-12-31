#!/usr/bin/env python3
"""Assemble RUN64 PROLOG into PROLOG.R64 (docs/PROLOG.md): the program head and
the runtime (../build.py, ../rt.asm), the editor (../comp.asm), prolog.asm
between them, and Prolog itself: prolog.clay and its parts, compiled by
../../tools/clay.py. Its own atoms, operators and predicates are tables made
here. ../comp.asm and ../rt.asm are read, not changed."""
import os, re, subprocess, sys, tempfile
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
sys.path.insert(0, os.path.join(D, '..', '..', 'tools'))
from asm6502 import Assembler, AsmError, expand
from clay64 import native
from clay64.front import Module, petscii
import build as fbuild
import parts

VERSION = '0.02'
TOP = 0xBF00            # $BF00-$BFFF: the shell's (SHKEEP)
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 PROLOG, FACTS AND RULES'), (22, '.PL/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?MADE WITH RUN64 PROLOG'
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', '; ---------------- intrinsic subroutines'),
          ('rt_poke: JSR took', 'sndinit: LDA #15'),
          ('; rt_clk: the jiffy clock', '.ifdef FORTRAN\n; ---------------- FORTRAN\'s (0.15)'),
          (".ifdef FORTRAN\n; ---------------- FORTRAN's (0.15)", '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]
# what may follow a command (else the line is a question): 1 "NAME", 2 numbers, 4 *
CMDS = [('LIST', 'c_list', 2), ('RUN', 'c_run', 1), ('NEW', 'c_new', 1), ('SAVE', 'c_save', 1), ('LOAD', 'c_load', 1),
        ('DIR', 'c_dir', 4), ('BYE', 'c_bye', 0), ('EXIT', 'c_bye', 0), ('QUIT', 'c_bye', 0), ('HELP', 'c_help', 0),
        ('DRIVE', 'c_drive', 2), ('RENUM', 'c_renum', 0)]
# the built-in predicates, in the order of solve.clay's select()
OWN = '=/2 \\=/2 ==/2 \\==/2 is/2 =:=/2 =\\=/2 </2 >/2 =</2 >=/2 true/0 fail/0 write/1 nl/0 tab/1 halt/0 var/1 nonvar/1 atom/1 integer/1 !/0 ,/2'.split()
SAME = {'false/0': 'fail/0', 'number/1': 'integer/1'}
XFX, XFY, YFX = 0, 1, 2
INFIX = {':-': (14, XFX), '-->': (14, XFX), ';': (13, XFY), '->': (12, XFY), ',': (11, XFY), '+': (5, YFX), '-': (5, YFX),
         '*': (4, YFX), '/': (4, YFX), '//': (4, YFX), 'mod': (4, YFX), '^': (2, XFY)}
INFIX.update({o: (7, XFX) for o in '= \\= == \\== is =:= =\\= < > =< >= =..'.split()})
PREFIX = {':-': (14, XFX), '?-': (14, XFX), '\\+': (9, XFY), '-': (2, XFY), '+': (2, XFY)}
NAMES = {'a_nil': '[]', 'a_comma': ',', 'a_cut': '!', 'a_minus': '-', 'a_rule': ':-', 'a_ask': '?-', 'a_main': 'main', 'a_mod': 'mod', 'a_idiv': '//'}

HELP = '''
Edit: 10 parent(ana, eva).
Commands: list [a-b] run new renum
      load"f" save["f"] (text, .PL)
      run"p"  dir [*]  drive n
      exit (quit, bye)
A line without a number is a question:
   parent(Who, eva).
      ; or SPACE: the next answer
Small letters: names. Capitals:
   variables. _ : anything.
Rules: old(X) :- age(X, A), A > 60.
   ! : no other way from here on
Lists: [a, b | Rest]  "text"
Sums: X is 2 + 3 * 4  (- // mod)
   < > =< >= =:= =\\=
Terms: = \\= == \\== var nonvar atom
   integer  true fail halt
Text: write(X) nl tab(N)
In a program: :- write(hello), nl.
   run: reads it, then asks main.
'''


def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def rep(s, a, b):
    assert s.count(a) == 1, (s.count(a), a)
    return s.replace(a, b)


def pet(s):
    """small and capital letters as PETSCII bytes"""
    return ','.join('$%02X' % ord(c) for c in petscii(s))


def macros(src):
    """@NAME (local), .err "X", .movw A,B, .movi N,B"""
    out, glob = [], ''
    I = '\n        '
    for ln in src.split('\n'):
        if ln[:1] == ';':
            continue
        m = re.match(r'([A-Za-z_]\w*):', ln)
        if m:
            glob = m.group(1)
        ln = re.sub(r'@(\w+)', glob + r'_\1', ln.split(';')[0]).rstrip()
        ln = re.sub(r'\.err ("[^"]*")', lambda m: 'JSR rerr' + I + '.byte ' + m[1] + ',0', ln)
        ln = re.sub(r'\.movw (\w+),(\w+)', lambda m: I.join(['LDA ' + m[1], 'STA ' + m[2], 'LDA %s+1' % m[1], 'STA %s+1' % m[2]]), ln)
        ln = re.sub(r'\.movi (\w+),(\w+)', lambda m: I.join(['LDA #<' + m[1], 'STA ' + m[2], 'LDA #>' + m[1], 'STA %s+1' % m[2]]), ln)
        out.append(ln)
    return '\n'.join(out) + '\n'


def editor():
    """comp.asm from cold: to its lexer, FORTRAN's own parts exchanged"""
    c = open(os.path.join(D, '..', 'comp.asm')).read()
    ed = section(c, 'cold:   JSR basout', '; ===================================================================\n; lexer')
    ed = rep(ed, '"     **** RUN64 FORTRAN V0.10 ****"', pet('     **** RUN64 PROLOG V%s ****' % VERSION))
    ed = rep(ed, '" A TOY FORMULA TRANSLATOR FOR THE C64"', pet(' Facts, rules and questions'))
    ed = rep(ed, '" TYPE HELP FOR HELP"', pet(' Type help for help'))
    ed = rep(ed, 'cold:   JSR basout\n', 'cold:   JSR basout\n        JSR plinit\n')
    ed = rep(ed, 'nmrepl: LDX qu_sp\n        TXS\n', 'nmrepl: LDX qu_sp\n        TXS\n        JSR nmfix\n')
    ed = ed.replace(section(ed, '        .byte " SOURCE, ",0', '        RTS'), '        .byte " BYTES FREE",13,0\n')
    ed = rep(ed, section(ed, 'dc2:    JSR next', 'dcnone: CLC'), 'dc2:    JMP repl\n')
    ed = rep(ed, 'el5:    LDA #1                  ; (not saved: nmleave)\n        STA CHGD\n',
             'el5:    LDA #1\n        STA CHGD\n        STA STALE\n')
    ed = rep(ed, 'c_new:  LDA #0\n', 'c_new:  LDA #1\n        STA STALE\n        LDA #0\n')
    ed = ed.replace(section(ed, 'c_run:  LDA TOK', 'c_drive: LDA TOK'), '')
    ed = rep(ed, 's_ext:  .byte ".FOR"', 's_ext:  .byte ".PL"')
    for a, b in (('        CPX #4\n        BNE ax3\n', '        CPX #3\n        BNE ax3\n'), ('        SBC #4\n        STA FNLEN\n        RTS\ns_ext', '        SBC #3\n        STA FNLEN\n        RTS\ns_ext'),
                 ('        CPY #5\n        BCC dow9\n        LDX #3\n', '        CPY #4\n        BCC dow9\n        LDX #2\n')):
        ed = rep(ed, a, b)              # (three characters, not four)
    ed = rep(ed, 'shname: .byte "FORTRAN.R64"', 'shname: .byte "PROLOG.R64"')
    ed = rep(ed, 'fk6:    .byte "MAKE",34,0', 'fk6:    .byte "SAVE",34,0')
    ed = rep(ed, 'ldbuf:  LDA #<LDBUF\n', 'ldbuf:  LDA WRF\n        BNE svbuf\n        LDA #1\n        STA STALE\n        LDA #<LDBUF\n')
    ed = rep(ed, 'nmleave: LDX qu_sp\n        TXS\n', 'nmleave: LDX qu_sp\n        TXS\n        JSR nmfix\n')
    ed = rep(ed, '        BEQ ag9\n        JMP c_run\n', '        BEQ ag9\n        JMP c_run0\n')
    ed = ed.replace(section(ed, '; MAKE "NAME": compile', '; DIR: the language'), '')
    a = ed.rindex('c_help: JSR rt_prs')
    b = ed.index('        JMP cmdok', a)
    text = ''.join('        .byte %s,13\n' % pet(l) for l in HELP.strip('\n').split('\n'))
    ed = ed[:a] + 'c_help: JSR rt_prs\n' + text + '        .byte 0\n        JSR keyhelp\n' + ed[b:]
    look = section(c, '; lookup NAME in table at Z0', 'chkname:')
    err = section(c, '; print ?MSG ERROR [IN line]', '; ===================================================================\n; code emission')
    return "SH_ID = 'Y'\nT_EOL = 0\nT_NUM = 1\nT_ID = 2\nT_STR = 3\n" + ed + look + err


def tables():
    """the atoms and predicates that are there from the start"""
    rows, atoms, label = [[] for _ in range(16)], [], {}
    want = [x.rsplit('/', 1)[0] for x in OWN + list(SAME)] + list(INFIX) + list(PREFIX) + list(NAMES.values())
    for n, a in enumerate(dict.fromkeys(want)):
        t = petscii(a)
        h = len(t)
        for ch in t:
            h = (h * 2 + ord(ch)) & 255
        name = next((k for k, v in NAMES.items() if v == a), 'a_%d' % n)
        label[a] = name
        rows[((h >> 4) + h) & 15].append((name, a, t))
    out = 'own_atoms:\n'
    first = []
    op = lambda o: o[0] * 4 + o[1] if o else 0
    for r in rows:
        first.append(r[0][0] if r else '0')
        for i, (name, a, t) in enumerate(r):
            out += '%s: .word %s,0\n        .byte %d,%d,%d,%s\n' % (name, r[i + 1][0] if i + 1 < len(r) else '0',
                                                                    op(INFIX.get(a)), op(PREFIX.get(a)), len(t), pet(a))
    out += '        .byte 0,0,0,0,0,0,0\nown_preds:\n'
    for x in OWN + list(SAME):
        a, n = x.rsplit('/', 1)
        out += '        .word 0\n        .byte %s,%d\n        .word 0,0,%s\n' % (n, OWN.index(SAME.get(x, x)) + 1, label[a])
    out += '        .byte 0,0,0,0\nown_rows: .word %s\nrows:   .res 32\n' % ','.join(first)
    return out + 'cmdtab:\n' + ''.join('        .byte "%s",0\n        .word %s\n        .byte %d\n' % c for c in CMDS) + '        .byte 0\n'


def clay():
    """prolog.clay compiled: (the zero page's names, code, variables) for asm6502.py"""
    m = Module(open(os.path.join(D, 'prolog.clay'), encoding='utf-8').read(), 'prolog.clay', {'OWN_TEXT': 1}, D)
    names, code, var, now = [], [], [], None
    for ln in native.Unit(m).asm().split('\n'):
        s = ln.strip()
        if '"' not in s:                    # (the runtime has such labels too)
            s = re.sub(r'\b([LFM]\d+)\b', r'cl_\1', s)
        if s.startswith('.segment'):
            now = var if 'BSS' in s else code
        elif not s or s[0] == ';':
            continue
        elif now is None:
            names.append(s)
        else:
            t = re.match(r'(\w+:)?\s*(.*)$', s)
            lab, s = t[1] or '', t[2]
            k, _, a = s.partition(' ')
            a = a.strip()
            if k[:1] not in ('.', ''):
                a = '' if a == 'a' else re.sub(r',([xy])$', lambda q: ',' + q[1].upper(), a).replace('(clay_text', 'clay_text')
                if 'clay_text' in a:
                    a = a.rstrip(')')
                k = k.upper()
            now.append('%s\n        %s %s' % (lab, k, a) if k else lab)
    return ['\n'.join(x) + '\n' for x in (names, code, var)]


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
    const, code = open(os.path.join(D, 'prolog.asm')).read().split(';@CODE\n')
    code, bss = code.split(';@BSS\n')
    names, cc, cv = clay()
    return (head + zp + 'TOPMEM = $%04X\n' % TOP + const + names + rt + '\nboot:   JSR sys_init\n        JMP cold\n' + editor()
            + macros(code) + 'claystart:\n' + cc + tables() + 'codeend:\n' + bss + cv + 'SRC:\n')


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


def build(keep=None):
    fbuild.setup(False)
    src, text = parts.take(source(), 'P')
    if keep:                            # the joined source, to look into
        open(keep, 'w').write(src)
    code, syms, n, src = assemble(src)
    syms['_FARS'] = n
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    prg = parts.finish(prg, syms, text, 'P')
    open(os.path.join(D, 'prolog.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms


if __name__ == '__main__':
    prg, s = build(sys.argv[1] if len(sys.argv) > 1 else None)
    print('PROLOG.R64: %d bytes (%d blocks); the runtime to $%04X, the editor to $%04X, Prolog $%04X-$%04X (%d bytes, %d of them'
          ' from CLAY64); variables to $%04X: %d bytes free (%d far branches)' % (
              len(prg), (len(prg) + 253) // 254, s['boot'], s['plstart'], s['plstart'], s['codeend'], s['codeend'] - s['plstart'],
              s['own_atoms'] - s['claystart'], s['SRC'], TOP - s['SRC'] - 1, s['_FARS']))
