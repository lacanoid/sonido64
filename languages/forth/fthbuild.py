#!/usr/bin/env python3
"""Assemble RUN64 FORTH into FORTH.R64 (docs/FORTH.md, step 3): the program
head (../build.py's), the runtime (../rt.asm, the parts used: the file API,
the mouse's IRQ part, the clock, SYS), the shell's and the editor's pieces
of ../comp.asm (KEEP, BYE, RUN "NAME", the arguments, the numbered lines,
LIST's loop and the CRSR scrolling, LOAD, SAVE, DIR, RENUM; the source's
start a variable, SRCV: it moves), then forth.asm with the dictionary's
headers made from its ";@ NAME FLAGS" lines. ../comp.asm and ../rt.asm are
read, not changed."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, expand, c128names
import build as fbuild

VERSION = '0.04'
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 FORTH, A TOY FORTH INTERPRETER'), (22, '.FTH/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?A PROGRAM MADE WITH RUN64 FORTH'
SYS_TITLE = '?RUN64 FORTH, A SYSTEM SAVED'
FLAGS = {'I': 0x80, 'L': 0x20}
# the words a made program cannot have (they need the interpreter, the
# compiler, the headers, the editor): after rtend
IA_WORDS = set('''' : ; CONSTANT VARIABLE IMMEDIATE [ ] LITERAL ( \\ EXIT QUIT BYE WORDS
IF THEN ELSE BEGIN UNTIL AGAIN WHILE REPEAT DO ?DO LOOP +LOOP LEAVE RECURSE CREATE DOES>
." S" ABORT" .( WORD CHAR [CHAR] ['] FORGET SEE EDIT OK LIST RUN LOAD SAVE INCLUDE DIR
DRIVE NEW RENUM VALUE TO POSTPONE DOS" HELP , C, ALLOT FREE >R R> R@ SAVE-SYSTEM TURNKEY MAKE'''.split())

# rt.asm's parts FORTH does not use, cut: each from the first text to the
# second (a label still used makes the assembly fail)
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', 'rt_joy: CMP #1'),
          ('rt_mouse: PHA', 'ms_off: LDA CINV+1'),     # (FMOUSE: ms_irq kept, forth.asm's MOUSE)
          ('rt_poke: JSR took', 'sndinit: LDA #15'),
          ("; ---------------- FORTRAN 0.18's own", '.endif\n\n; ---------------- start and end'),
          ('rt_fopen: JSR rt_fclose', '.endif\n; qfnam'),
          ('; qfnam: SETNAM', '.ifdef KFILES\n; rt_fin, rt_fout'),
          (".ifdef FORTRAN\n; ---------------- FORTRAN's (0.15)", '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]
# comp.asm's: the listing and its scrolling, the arguments and more, the
# numbered lines, RENUM, LIST's loop, the files (LOAD, SAVE, DIR), the shell
COMP_PARTS = [('; prline: the line at Z1', 'docmd:  TSX'),
              ('; the arguments (run64', 'edline: JSR next'),
              ('el1:    LDY #0', '; ---------------- commands'),
              ('ll3:    LDA #<SRC', 'c_run:  LDA TOK'),
              ('c_renum: LDA #<SRC', '; ---------------- files'),
              ('; a name typed without a dot gets', '; LOAD "NAME": a PETSCII'),
              ('lnamed: JSR rt_prs', '; SAVE "NAME": the text'),
              ('csv3:   STX FNLEN', '; MAKE "NAME": compile'),
              ('c_dir:  JSR open15', '; ---------------- the shell'),
              ('; shstart: KEEP', '; shrun:'), ('; shrun:', '; shquit:'), ('; shquit:', '; shadd:'),
              ('; shadd:', '; fkwait:'), ('; fkwait:', '; ---------------- end of the shell'),
              ('; shsave: before a program runs', '.ifdef FBANK1\n; ----')]
COMP_RT = {'; a name typed without a dot gets'}          # (the first texts of the RT ones)
# LOAD's and SAVE's buffer: the dictionary's free room, HERE up to the source
LDBUF = """ldbuf:  LDA DP
        STA RBP
        LDA DP+1
        STA RBP+1
        SEC
        LDA SRCV
        SBC DP
        STA RBN
        LDA SRCV+1
        SBC DP+1
        STA RBN+1
        LDA #0
        STA RSTOP
        RTS
"""

def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def runtime():
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read())
    rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')   # $02-$8F: ours and the stacks
    for a, b in RT_CUT:
        i = rt.index(a)
        rt = rt[:i] + rt[rt.index(b, i):]
    return rt


def borrowed():
    """comp.asm's parts: (the RT ones, the others)"""
    c0 = open(os.path.join(D, '..', 'comp.asm')).read()
    return tuple(fixcomp(''.join(section(c0, a, b) for a, b in COMP_PARTS if (a in COMP_RT) == r)) for r in (True, False))


def fixcomp(c):
    c = c.replace('edscrl: STA EDK', 'edscr2: STA EDK')       # (forth.asm's edscrl: the editor's only)
    c = c.replace('s_ext:  .byte ".FOR"', 's_ext:  .byte ".FTH"')
    if 'ldbuf:  LDA #<LDBUF' in c:
        c = c.replace(section(c, 'ldbuf:  LDA #<LDBUF', '.endif'), LDBUF)
    c = re.sub(r'#<SRC\b', 'SRCV', c)                       # the source's start: SRCV (it moves)
    c = re.sub(r'#>SRC\b', 'SRCV+1', c)
    return re.sub(r'STA SRC\b', 'JSR src0', c)


def headers(src):
    """the ;@ lines as headers: the link, the length and flags, the name,
    an inline word's length (its code up to the next header, less the RTS);
    a ;#W NAME line before each (partition's)"""
    out, n, prev = [], 0, '0'
    for ln in src.split('\n'):
        m = re.match(r'^;@(END)?\s*(\S*)\s*(\S*)\s*$', ln)
        if not m or ln in (';@IA', ';@RT'):
            out.append(ln)
            continue
        if n:
            out.append('zend%d:' % n)
        if m.group(1):
            out.append('zlast = zh%d' % n)
            out.append(';#END')
            continue
        n += 1
        name, fl = m.group(2), m.group(3)
        assert 0 < len(name) < 32, name
        f = sum(FLAGS[c] for c in fl)
        out.append(';#W ' + name)
        out.append('zh%d:    .word %s' % (n, prev))
        out.append('        .byte $%02X,%s' % (len(name) | f, ','.join('$%02X' % ord(c) for c in name)))
        if f & 0x20:
            out.append('        .byte zend%d-zc%d-1' % (n, n))
        out.append('zc%d:' % n)
        prev = 'zh%d' % n
    return '\n'.join(out), n


def partition(text):
    """forth.asm's lines in two: what a program MAKE makes needs (RT: the
    primitives and their helpers, first, up to rtend) and the rest (IA: the
    interpreter, the compiler, the editor, SEE, ...); ;@IA and ;@RT switch
    the sections, IA_WORDS the words. Returns (rt, ia), each a list of
    pieces (lists of lines) in the source's order."""
    parts = {'RT': [], 'IA': []}
    sec, word, cur, curp = 'RT', None, None, None
    for ln in text.split('\n'):
        if ln in (';@IA', ';@RT'):
            sec = ln[2:]
            continue
        if ln.startswith(';#W '):
            word = ln[4:]
        elif ln == ';#END':
            word = None
            continue
        p = ('IA' if word in IA_WORDS else 'RT') if word else sec
        if p != curp:
            cur = []
            parts[p].append(cur)
            curp = p
        cur.append(ln)
    return parts['RT'], parts['IA']


def source():
    """the program: the head, the runtime (rt.asm's, then forth.asm's and
    comp.asm's RT parts) up to rtend, then the rest; and the RT part's lines
    (check())"""
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    fh, ph, entry = fbuild.headers()
    want = len(fbuild.header(LETTERS, LINES, entry)) - len(fbuild.header(LETTERS, [], entry)) - 5 - len(fbuild.REMX)
    sh = fbuild.header(LETTERS, [(21, SYS_TITLE.ljust(want))], entry)
    assert len(sh) == len(fh) == len(ph)
    head = 'PRGSTART = $%04X\n' % fbuild.BASE
    head += '        .byte ' + ','.join('$%02X' % b for b in fh) + '\n'
    head += 'entry:  JMP boot\n'
    boot = '\nHDRLEN = %d\n' % len(fh)
    b = 'boot:   JSR sys_init\n        JMP cold\n'
    if fbuild.C128:                     # (128) below $4000: BASIC 7's ROM is there at the SYS
        head += b + 'warm0:  JSR sys_init\n        JMP warm+3\n'
    else:
        boot += b
    boot += 'prghd:  .byte ' + ','.join('$%02X' % b for b in ph) + '\n'
    boot += 'syshd:  .byte ' + ','.join('$%02X' % b for b in sh) + '\n'
    fth = open(os.path.join(D, 'forth.asm')).read()
    fth = fth.replace('      **** RUN64 FORTH V0.01 ****', '    **** RUN64 FORTH128 V%s ****' % VERSION) if fbuild.C128 else fth.replace('V0.01', 'V' + VERSION)
    fth, n = headers(fth)
    rt, ia = partition(fth)
    crt, cia = borrowed()
    rtpart = '\n'.join('\n'.join(p) for p in rt) + '\n' + crt
    src = head + runtime() + rtpart + '\nrtend:\n' + boot + cia + '\n'.join('\n'.join(p) for p in ia)
    return src, n, rtpart, rt + [crt.split('\n')]


def check(rtpart, pieces, syms):
    """no line of the RT part names a label of the rest (a header's link
    aside: a made program has no headers), and no RT piece runs on into
    what follows it in forth.asm"""
    lo, hi = syms['rtend'], syms['iaend']
    bad = []
    for ln in rtpart.split('\n'):
        t = re.sub(r'"[^"]*"', '', ln).split(';')[0]
        t = re.sub(r'^\s*[A-Za-z_0-9]+:', '', t).strip()
        if not t or re.match(r'\.word\s+zh\d+$', t) or re.match(r'[A-Za-z_0-9]+\s*=', t):
            continue
        for name in re.findall(r'[A-Za-z_][A-Za-z_0-9]*', t)[1:]:
            v = syms.get(name)
            if isinstance(v, int) and lo <= v < hi and name not in ('X', 'Y', 'A', 'rtend'):
                bad.append('%s: %s' % (name, ln.strip()))
    for p in pieces:
        last = [l for l in p if re.sub(r';.*', '', l).strip() and not re.match(r'^[A-Za-z_0-9]+:\s*(;.*)?$', l)
                and not re.match(r'^\s*[A-Za-z_0-9]+\s*=', l) and not re.match(r'^\s*\.(if|else|endif)', l)]
        if not last:
            continue
        t = re.sub(r'^\s*[A-Za-z_0-9]+:', '', last[-1]).split(';')[0].split()
        if t and t[0] not in ('RTS', 'JMP', 'RTI', '.byte', '.word', '.res'):
            bad.append('runs on: ' + last[-1].strip())
    assert not bad, 'the runtime needs the rest:\n' + '\n'.join(bad)


def build(c128=False):
    """FORTH.R64, or with c128 the C128 mode's forth128.prg (at $1C01, the
    guard line; rt.asm's C128 parts: RAM 0 to $BFFF while it runs)"""
    fbuild.setup(c128)
    src, n, rtpart, pieces = source()
    if c128:
        code, syms = Assembler(fbuild.BASE, defines={'FMOUSE', 'C128'}, names=c128names()).assemble(src)
    else:
        code, syms = Assembler(fbuild.BASE, defines={'FMOUSE'}).assemble(src)
    check(rtpart, pieces, syms)
    if c128:                            # what a SYS runs: below BASIC 7's ROM
        for k in ('boot', 'warm0', 'mkgo', 'sys_init'):
            assert syms[k] < 0x4000, k
    for i in range(1, n + 1):           # an inline word ends with its RTS
        if code[syms['zh%d' % i] + 2 - fbuild.BASE] & 0x20:
            assert code[syms['zend%d' % i] - 1 - fbuild.BASE] == 0x60, 'word %d: no RTS last' % i
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    open(os.path.join(D, 'forth128.prg' if c128 else 'forth.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build128.asm' if c128 else 'build.asm'), 'w').write(src)
    return prg, syms, n


if __name__ == '__main__':
    c128 = 'c128' in sys.argv[1:]
    prg, s, n = build(c128)
    top = s['SRCTOP']
    print(('FORTH128' if c128 else 'FORTH.R64') + ': %d bytes (%d blocks); the runtime $%04X-$%04X, the kernel $%04X-$%04X (%d words, %d bytes,'
          ' variables from $%04X); the dictionary and the source $%04X-$%04X (%d bytes free)'
          '; the stacks $30-$8F (48 cells)' % (
              len(prg), (len(prg) + 253) // 254, fbuild.BASE, s['rtend'], s['rtend'], s['kernend'], n,
              s['kernend'] - s['rtend'], s['GLX'], s['kernend'], top, top - s['kernend'] - 1))
    open(os.path.join(D, 'build128.lbl' if c128 else 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(s.items()) if isinstance(v, int) and 0 <= v < 0x10000))
