#!/usr/bin/env python3
"""Assemble RUN64 FORTH into FORTH.R64 (docs/FORTH.md, step 3): the program
head (../build.py's), the runtime (../rt.asm, the parts used: the file API,
the mouse's IRQ part, the clock, SYS), the shell's and the editor's pieces
of ../comp.asm (KEEP, BYE, RUN "NAME", the arguments, the numbered lines,
LIST's loop and the CRSR scrolling, LOAD, SAVE, DIR, RENUM; the source's
start a variable, SRCV: it moves), then forth.asm with the dictionary's
headers made from its ";@ NAME FLAGS" lines. ../comp.asm and ../rt.asm are
read, not changed."""
import sys, os, re, bisect
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, expand, c128names
import build as fbuild
import parts

VERSION = '0.09'
LETTERS = '+PNCEIODAJKLTH #TEB'
LINES = [(21, '?RUN64 FORTH, A TOY FORTH INTERPRETER'), (22, '.FTH/R')]
PROG_LETTERS = '+PNCEIOJKH #TE'
PROG_TITLE = '?MADE WITH RUN64 FORTH'
SYS_TITLE = '?RUN64 FORTH, A SYSTEM SAVED'
FLAGS = {'I': 0x80, 'L': 0x20}
# the words a made program cannot have (they need the interpreter, the
# compiler, the headers, the editor): after rtend
IA_WORDS = set('''' : ; CONSTANT VARIABLE IMMEDIATE [ ] LITERAL ( \\ EXIT QUIT BYE WORDS VLIST
IF THEN ELSE BEGIN UNTIL AGAIN WHILE REPEAT DO ?DO LOOP +LOOP LEAVE RECURSE CREATE DOES>
." S" ABORT" .( WORD CHAR [CHAR] ['] FORGET SEE EDIT OK LIST RUN LOAD SAVE INCLUDE DIR
DRIVE NEW RENUM VALUE TO POSTPONE DOS" HELP , C, ALLOT FREE >R R> R@ SAVE-SYSTEM TURNKEY MAKE FIND REFILL'''.split())

FW_VARS = '''FW_OLD: .res 2                ; the IRQ's part: the IRQ before it,
FWM:    .res 1                ;   the mouse read,
FWS:    .res 1                ;   xdos64's sound driver called,
FWC:    .res 1                ;  (PAL) the sixth left out
'''
# rt.asm's parts FORTH does not use, cut: each from the first text to the
# second (a label still used makes the assembly fail)
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', 'rt_joy: CMP #1'),
          ('rt_mouse: PHA', 'ms_irq: LDA SID_POTX'),     # (FMOUSE: ms_irq kept, forth.asm's MOUSE)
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
              ('c_dir1: JSR open15', '; ---------------- the shell'),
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
    # the IRQ's variables (fwon) below $4000: the C128 has BASIC's ROM above in an interrupt
    k = 'MK_OLD: .res 2 '
    assert rt.count(k) == 1
    rt = rt.replace(k, FW_VARS + k)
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
    c = c.replace('        JMP csv1\n', '        JMP svnamed\n')     # (nmleave: a name that is there: asked)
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
    i, j = fth.index(';@FIX\n'), fth.index(';@FIXEND\n')
    head += fth[i + 6:j] + 'fixend:\n'           # (step 5) mkgo first: it stays where it was
    fth = fth[:i] + fth[j + 9:]
    fth, n = headers(fth)
    rt, ia = partition(fth)
    crt, cia = borrowed()
    rtpart = '\n'.join('\n'.join(p) for p in rt) + '\n' + crt
    src = head + runtime() + rtpart + '\nrtend:\n' + boot + cia + '\n'.join('\n'.join(p) for p in ia)
    return src, n, rtpart, rt + [crt.split('\n')]


# ---------------- step 5: MAKE's table of the runtime's pieces
ENDS = {'RTS', 'JMP', 'RTI'}


def units(src, syms, asm, lo, hi):
    """the runtime [lo, hi) cut at every label: [address, labels, the
    addresses its lines name, falls into the next]; a unit falls on unless
    its last statement is RTS, JMP or RTI (data too: a table read past its
    label, a .byte $2C)"""
    out, cur, on = [], None, False
    for ln in asm._cond(expand(src).split('\n')):
        lab, kind, data = asm._parse(ln)
        if lab:
            a = syms[lab]
            if on and a >= hi:
                break
            if lo <= a < hi:
                on = True
                if cur and cur[0] == a and not cur[4]:
                    cur[1].append(lab)
                else:
                    cur = [a, [lab], set(), True, False]
                    out.append(cur)
        if not on or kind in (None, 'equ'):
            continue
        cur[4] = True
        if kind == 'op':
            cur[3] = data[0] not in ENDS
            exprs = [data[1]]
        else:
            cur[3] = True
            exprs = [] if data[0] == '.res' else [e for e in re.split(r',(?=(?:[^"]*"[^"]*")*[^"]*$)', data[1])
                                                  if not e.strip().startswith('"')]
        for e in exprs:
            e = re.sub(r',[XxYy]\)?$|\),[Yy]$', '', e.strip().lstrip('#')).strip('() ').lstrip('<>').strip()
            names = re.findall(r'[A-Za-z_][A-Za-z_0-9.]*', e)
            if not names or e.upper() == 'A':
                continue
            cur[2].add(asm._eval(e, syms, True)[0] & 0xFFFF)
            cur[2].update(syms[k] for k in names if isinstance(syms.get(k), int))
    return out


def mktable(src, syms, asm):
    """the runtime after the fixed part (fixend to rtend) in groups, for MAKE
    (docs/FORTH.md, step 5): a unit joins the one before when it falls into
    it and is named nowhere else (not a word's code, nothing the compiler or
    the rest names); each group's dependencies (the groups its lines name;
    the next when it falls on; those reached anyway left out); headers are
    never kept. Returns the table's source."""
    lo, hi = syms['fixend'], syms['rtend']
    us = units(src, syms, asm, lo, hi)
    starts = [u[0] for u in us]
    uof = lambda a: bisect.bisect_right(starts, a) - 1 if lo <= a < hi else None
    hdr = [any(re.match(r'zh\d+$', l) for l in u[1]) for u in us]
    deps = []
    for i, u in enumerate(us):
        ds = set() if hdr[i] else {j for j in map(uof, u[2]) if j is not None and j != i and not hdr[j]}
        if u[3] and not hdr[i] and i + 1 < len(us):
            ds.add(i + 1)
        deps.append(ds)
    refby = [set() for _ in us]
    for i, d in enumerate(deps):
        for j in d:
            if not (us[i][3] and j == i + 1):
                refby[j].add(i)
    ext = {i for i, u in enumerate(us) if any(re.match(r'zc\d+$', l) for l in u[1])}
    rest = src[src.index('\nrtend:'):]               # what the compiler, MAKE, ... name
    ext |= {uof(syms[k]) for k in set(re.findall(r'[A-Za-z_][A-Za-z_0-9]*', rest))
            if isinstance(syms.get(k), int) and uof(syms[k]) is not None}
    fixed = src[src.index('\nentry:'):src.index('\nfixend:')]
    roots = {uof(syms[k]) for k in set(re.findall(r'[A-Za-z_][A-Za-z_0-9]*', fixed))
             if isinstance(syms.get(k), int) and uof(syms[k]) is not None}
    ext |= roots
    grp = list(range(len(us)))
    for i in range(1, len(us)):
        a = i - 1
        if us[a][3] and not hdr[a] and not hdr[i] and i not in ext and all(grp[r] == grp[a] for r in refby[i]):
            grp[i] = grp[a]
    G = sorted(set(grp))
    gi = {g: k for k, g in enumerate(G)}
    size = [0] * len(G)
    dep = [set() for _ in G]
    fall = [False] * len(G)
    never = [False] * len(G)
    for i in range(len(us)):
        k = gi[grp[i]]
        size[k] += (starts[i + 1] if i + 1 < len(us) else hi) - starts[i]
        never[k] = hdr[i]
        for j in deps[i]:
            if gi[grp[j]] != k:
                dep[k].add(gi[grp[j]])
    for k in range(len(G) - 1):
        if k + 1 in dep[k] and not never[k]:
            fall[k] = True
            dep[k].discard(k + 1)
    def reach(k):                       # all reached from k
        out, st = set(), list(dep[k]) + ([k + 1] if fall[k] else [])
        while st:
            h = st.pop()
            if h not in out:
                out.add(h)
                st.extend(dep[h])
                if fall[h]:
                    st.append(h + 1)
        return out
    red = []
    for k in range(len(G)):
        ds = dep[k] | ({k + 1} if fall[k] else set())
        red.append(sorted(h for h in dep[k] if not any(h in reach(o) and k not in reach(o) for o in ds if o != h)))
        assert size[k] < 256 and len(red[k]) < 64, (us[G[k]][1], size[k], len(red[k]))
    assert sum(size) == hi - lo
    pix = []                            # each page from lo's: the group at its start
    for p in range(lo >> 8, ((hi - 1) >> 8) + 1):
        pix.append(gi[grp[uof(max(lo, p << 8))]])
    rts = sorted(gi[grp[r]] for r in roots)
    out = ['; (fthbuild.py) MAKE\'s table of the runtime: %d groups, fixend to rtend' % len(G),
           'MKNG = %d' % len(G), 'MKNG2 = %d' % (2 * len(G) + 2)]
    rows = lambda d, xs: ['        %s %s' % (d, ','.join(map(str, xs[i:i + 16]))) for i in range(0, len(xs), 16)]
    out += ['mkgsz:'] + rows('.byte', size)
    out += ['mkgfl:'] + rows('.byte', [(0x80 if fall[k] else 0) | (0x40 if never[k] else 0) | len(red[k]) for k in range(len(G))])
    out += ['mkgdp:'] + rows('.word', [h for r in red for h in r])
    out += ['mkpix:'] + rows('.word', pix)
    out += ['mkrts:'] + rows('.word', rts + [0xFFFF])
    return '\n'.join(out) + '\n', len(G), sum(len(r) for r in red)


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
    if not c128:
        src, text = parts.take(src, 'H')
    asm = lambda: (Assembler(fbuild.BASE, defines={'FMOUSE', 'MKEYS', 'C128'}, names=c128names()) if c128
                   else Assembler(fbuild.BASE, defines={'FMOUSE', 'MKEYS'}))
    a = asm()
    src0 = src.replace('\niaend:', '\nMKNG = 1\nMKNG2 = 4\nmkgsz:\nmkgfl:\nmkgdp:\nmkpix:\nmkrts:\niaend:')
    code, syms = a.assemble(src0)
    tab, ng, ne = mktable(src0, syms, a)
    src = src.replace('\niaend:', '\n' + tab + 'iaend:')
    a = asm()
    code, syms2 = a.assemble(src)
    assert all(syms2[k] == v for k, v in syms.items() if isinstance(v, int) and v < syms['rtend'] and not k.startswith('MKNG')), 'the runtime moved'
    syms = syms2
    syms['_MKNG'], syms['_MKNE'] = ng, ne
    check(rtpart, pieces, syms)
    assert c128 or syms['varend'] <= 0xC800 and syms['topend'] <= 0xBFF0
    assert c128 or syms['varend'] + 3 * ng + 2 <= 0xCC00, 'no room for MAKE\'s table'
    if c128:                            # what a SYS runs: below BASIC 7's ROM
        for k in ('boot', 'warm0', 'mkgo', 'sys_init'):
            assert syms[k] < 0x4000, k
    for i in range(1, n + 1):           # an inline word ends with its RTS
        if code[syms['zh%d' % i] + 2 - fbuild.BASE] & 0x20:
            assert code[syms['zend%d' % i] - 1 - fbuild.BASE] == 0x60, 'word %d: no RTS last' % i
    prg = bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code
    if not c128:
        prg = parts.finish(prg, syms, text, 'H')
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
