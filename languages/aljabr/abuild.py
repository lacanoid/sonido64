#!/usr/bin/env python3
"""Assemble RUN64 ALJABR64 into ALJABR.R64 (docs/ALJABR64.md, step 1: the
core): the program head (../build.py's), the runtime (../rt.asm, the parts
used: start, end, the NMI, print), the shell's pieces of ../comp.asm (KEEP,
BYE, the line typed, the F keys), then aljabr.asm. ../comp.asm and ../rt.asm
are read, not changed (as FORTH's fthbuild.py does).

The core is made smaller here (squeeze.py; -plain: not); the start, run
once, lies over the number registers (start()).

aljabr.asm's text: p"..." in a .byte line is PETSCII as the lowercase
character set shows it (a-z $41-$5A, A-Z $C1-$DA); .movw A,B a word moved,
.nil A a word 0 (A and the flags changed); the memory map after
the code (registers, tables, stacks, the byte heap, the cells, the
bitmap) is worked out here (MAP)."""
import sys, os, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(D, '..'))
from asm6502 import Assembler, expand
import build as fbuild
import asm6502
import squeeze as sq

VERSION = '0.04'
LETTERS = '+PNCEIODAJKLTH #TB'
LINES = [(21, '?RUN64 ALJABR64, SYMBOLIC MATH, EXACT'), (22, '.ALJ/R')]
PROG_LETTERS = '+PNCEIOJKH #T'
PROG_TITLE = '?A PROGRAM MADE WITH RUN64 ALJABR64'
TOP = 0xBF00            # $BF00-$BFFF: the shell's (SHKEEP)
HEAPSZ = 0x1400         # the byte heap (bignums' digits) and the symbols, 5 KB (6 in 0.02)

# rt.asm's parts ALJABR64 does not use, cut (FORTH 0.01's list): each from
# the first text to the second
RT_CUT = [('rt_add: CLC', 'rt_neg:'), ('rt_mul: STA M0', '; ---------------- output'),
          ('; ---------------- input', '; ---------------- program start'),
          ('rt_init: PLA', '; ---------------- intrinsic functions'),
          ('rt_abs: CPX', 'rt_tset: PHP'),
          ('rt_key: JSR GETIN', '; ---------------- intrinsic subroutines'),
          ('rt_poke: JSR took', 'sndinit: LDA #15'),
          ('; ---------------- files, the drive', '; io_slow: 1 MHz'),
          ('rt_fopen: STA FLFN', '; rt_fclall: every file closed'),
          ('rt_clk: PHP', '; rt_hush:'),
          ('; a program made by MAKE starts here', '; ---------------- variables')]
# the file API (rt.asm's, for the builds without KFILES) and the drive's
# error channel, put back for USE "FILE"
RT_FILES = [('FS_FNLEN = $B7', '; rt_fcb: RTFCB'), ('; qfnam: SETNAM', '.ifdef KFILES\n; rt_fin')]
COMP_PARTS = [('; shstart: KEEP', '; shrun:'), ('; shquit:', '; shadd:'),
              ('; fkwait:', '; ---------------- end of the shell'),
              ('more:   JSR STOP', 'edline:')]


def pet(s):
    """ASCII as PETSCII in the lowercase set"""
    out = []
    for ch in s:
        o = ord(ch)
        out.append(o - 32 if 'a' <= ch <= 'z' else o + 0x80 if 'A' <= ch <= 'Z' else o)
    return out


def ptext(src):
    def rep(m):
        return ','.join('$%02X' % b for b in pet(m.group(1)))
    src = re.sub(r'\.movw (\w+),(\w+)', r'LDA \1\n        STA \2\n        LDA \1+1\n        STA \2+1', src)
    src = re.sub(r'\.nil (\w+)', r'LDA #0\n        STA \1\n        STA \1+1', src)
    return re.sub(r'\bp"([^"]*)"', rep, src)


def syms(src):
    """;@SYM LABEL NAME HANDLER [SP] lines as symbol entries (4-aligned: the
    kind, a spare byte, then at the value LABEL: value, function, link,
    handler, rules, the length (bit 7 S: a special form, bit 6 P: a
    canonical one, run in patterns too), the name); SYMLAST the newest"""
    out, prev = [], '0'
    for ln in src.split('\n'):
        m = re.match(r'^;@SYM\s+(\S+)\s+(\S+)\s+(\S+)\s*([SP]*)\s*$', ln)
        if ln.startswith(';@SYMEND'):
            out.append('SYMLAST = %s' % prev)
            continue
        if not m:
            out.append(ln)
            continue
        lab, name, h, fl = m.groups()
        b = pet(name)
        out += ['        .align 4', '%s_e: .byte 1,0' % lab, '        .word 0,0,%s,%s,0' % (prev, h),
                '        .byte $%02X,%s' % (len(b) | (0x80 if 'S' in fl else 0) | (0x40 if 'P' in fl else 0),
                                       ','.join('$%02X' % c for c in b)),
                '%s = %s_e+2' % (lab, lab)]
        BUILTINS.append(lab)
        prev = lab
    return '\n'.join(out)


BUILTINS = []


def mouse():
    """rt.asm's mouse in the IRQ (FORTRAN's MOUSE), the worksheet's joystick
    (sheet.asm, joy) in it while the keyboard's lines are high"""
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read())
    t = section(rt, 'SID_POTX =', 'rt_mouse: PHA') + section(rt, 'ms_on:  LDA CINV+1', '\n.endif')
    a = 'mq_msi9:   LDA #$7F'
    assert a in t
    return t.replace(a, 'mq_msi9:   JSR joy\n        LDA #$7F') + '\n'


def getargs():
    """comp.asm's reading of the arguments, for the start (run once)"""
    c = open(os.path.join(D, '..', 'comp.asm')).read()
    t = section(c, '; the arguments (run64', "; more (run64's common/more.inc)")
    return re.sub(r'\b(ga\w*?)\b(?=:|\s*$|\s*;)', r'in_\1', t, flags=re.M).replace('in_getargs', 'getargs')


def section(text, a, b):
    i = text.index(a)
    return text[i:text.index(b, i)]


def runtime():
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read())
    rt = rt.replace('QUIT_ZP_N  = 41', 'QUIT_ZP_N  = 142')   # $02-$8F: ours
    for a, b in RT_CUT:
        i = rt.index(a)
        rt = rt[:i] + rt[rt.index(b, i):]
    return rt


def files():
    rt = expand(open(os.path.join(D, '..', 'rt.asm')).read())
    t = ''.join(section(rt, a, b) for a, b in RT_FILES)
    return '\n'.join(l for l in t.split('\n') if not re.match(r'^(RBP|RBN|RSTOP)\s', l)) + '\n'


def borrowed():
    c = open(os.path.join(D, '..', 'comp.asm')).read()
    t = ''.join(section(c, a, b) for a, b in COMP_PARTS)
    stop = '        JSR rt_hush\n        JMP edwait\n'     # RUN/STOP at the prompt: the worksheet
    assert t.count(stop) == 1
    return t.replace(stop, '        JMP edsh\n')


def tables():
    """dividing by 100 a byte at a time: (r*256)/100 and its remainder"""
    q = [r * 256 // 100 for r in range(100)]
    m = [r * 256 % 100 for r in range(100)]
    return ('d100q:  .byte ' + ','.join(map(str, q)) + '\n' +
            'd100r:  .byte ' + ','.join(map(str, m)) + '\n')


def memmap(kend):
    """after the code: page-aligned areas; the cells and their mark bitmap
    share the rest up to TOP"""
    a = (kend + 255) & 0xFF00
    m = {}
    m['cold'] = a                               # (the start and the library's image: DPG on)
    for name, pages in (('DPG', 8), ('SQT', 6), ('ESTK', 2), ('BSTK', 1), ('HISTV', 1)):
        m[name] = a
        a += pages * 256
    m['HEAP0'] = a
    a += HEAPSZ
    m['HEAPTOP'] = a
    m['CELL0'] = a
    n = (TOP - 116 - a) * 8 // 34 // 64 * 64          # 4 bytes, a mark and a done bit a cell; the end page-aligned
    m['NCELLS'] = n
    m['CELLEND'] = a + 4 * n
    m['MARKB'] = m['CELLEND']
    m['DONEB'] = m['MARKB'] + n // 8
    m['MAPEND'] = m['DONEB'] + n // 8
    m['NB8'] = n // 8
    m['CELLPG'] = m['CELL0'] >> 8
    m['CELLPGS'] = 58                           # (at least; not n // 64: the map would move with it)
    assert n // 64 <= 58
    assert m['MAPEND'] + 2 * m['CELLPGS'] <= TOP and m['CELLEND'] & 0xFF == 0
    return m


def source(mp):
    fbuild.FORT_LETTERS, fbuild.FORT_LINES = LETTERS, LINES
    fbuild.PROG_LETTERS, fbuild.PROG_TITLE = PROG_LETTERS, PROG_TITLE
    fh, ph, entry = fbuild.headers()
    head = 'PRGSTART = $%04X\n' % fbuild.BASE
    head += '        .byte ' + ','.join('$%02X' % b for b in fh) + '\n'
    head += 'entry:  JMP boot\n'
    boot = '\nHDRLEN = %d\nboot:   JSR sys_init\n        JMP cold\n' % len(fh)
    mapt = ''.join('%s = $%04X\n' % (k, v) for k, v in mp.items())
    alj = open(os.path.join(D, 'aljabr.asm')).read()
    code, bss = open(os.path.join(D, 'sheet.asm')).read().split(';@SHEETBSS\n')     # the worksheet
    alj = alj.replace(';@SHEETBSS\n', bss).replace(';@SHEET\n', code + mouse()).replace('V0.01', VERSION)
    alj = syms(ptext(alj)).replace(';@TABLES', tables())
    alj, INIT[0] = alj.split(';@INIT\n')
    INIT[0] += getargs()
    return head, runtime() + boot + borrowed() + files(), mapt, alj + 'kernend:\n'


def fixmap(make):
    """assembled until the memory map (after the code) stands"""
    mp = memmap(0x6000)
    for _ in range(6):
        src = make(mp)
        code, syms = Assembler(fbuild.BASE, defines={'KFILES', 'MKEYS'}).assemble(src)
        new = memmap(syms['kernend'])
        if new == mp:
            return code, src, syms, mp
        mp = new
    raise SystemExit('the memory map does not settle')


def assemble():
    whole = lambda mp: ''.join(source(mp))
    code, src, syms, mp = fixmap(whole)
    SIZES['before'] = syms['kernend'] - syms['boot']
    if '-plain' not in sys.argv:            # squeezed (squeeze.py), all but the head
        cond = Assembler(fbuild.BASE, defines={'KFILES', 'MKEYS'})._cond
        items = sq.squeeze('\n'.join(cond((source(mp)[1] + source(mp)[3]).split('\n'))), syms, asm6502.OPS, keep=INIT[0])
        for _ in range(3):
            sq.candidates(items)
            code, src, syms, mp = fixmap(lambda mp: source(mp)[0] + source(mp)[2] + sq.unparse(items))
            if not sq.branches(items, syms):
                break
    assert memmap(syms['kernend']) == mp
    assert mp['CELL0'] & 0xFF == 0
    return bytes([fbuild.BASE & 255, fbuild.BASE >> 8]) + code, src, syms, mp


SIZES = {}
INIT = ['']


def start(syms, mp):
    """the start (aljabr.asm after ;@INIT) at cold (DPG), the library's image
    behind it: (code, syms with its labels and IMAGE)"""
    names = ''.join('%s = $%04X\n' % (k, v) for k, v in syms.items() if 0 <= v < 0x10000 and k not in ('cold', 'IMAGE'))
    at = mp['cold']
    own = set(re.findall(r'^(\w+):', INIT[0], re.M)) & set(syms)
    assert own <= {'cold', 'initend'}, own     # (a label of the core's: its value would be taken)
    for _ in range(2):                  # (IMAGE: where it ends)
        code, s = Assembler(mp['cold']).assemble(names + 'IMAGE = $%04X\n' % at + INIT[0] + '\ninitend:\n')
        at = s['initend']
    assert at <= mp['SQT']              # (gensq makes its table while it runs)
    return code, dict(syms, **{k: v for k, v in s.items() if k not in syms})


def share(m, syms, mp, symhead):
    """the library's cells packed from CELL0 on, equal ones kept once (rules
    are never changed in place, so lists may share their ends): the cells'
    end; the symbols' words changed to match"""
    w = lambda a: m[a] | m[a + 1] << 8
    lo, hi = mp['CELL0'], mp['CELLEND']
    cells, at = [], {}

    def cell(b):
        if b not in at:
            at[b] = lo + 4 * len(cells)
            cells.append(b)
        return at[b]

    def copy(v):                        # a value -> its new one
        if v & 1 or v == 0 or not lo <= v < hi:
            return v
        a = v & 0xFFFC
        pair = lambda p: cell(b''.join(copy(w(p + o)).to_bytes(2, 'little') for o in (0, 2)))
        if not v & 2:
            out, spine = 0, []          # (the spine without recursion)
            while v and not v & 3 and lo <= v < hi:
                spine.append(v)
                v = w(v + 2)
            out = copy(v)
            for p in reversed(spine):
                out = cell(copy(w(p)).to_bytes(2, 'little') + out.to_bytes(2, 'little'))
            return out
        assert m[a] == 4, 'LIB.ALJ: a big number'   # (K_FRAC: its pair)
        return cell(bytes([4, m[a + 1]]) + pair(w(a + 2)).to_bytes(2, 'little')) | 2

    s = symhead
    while s:
        for off in (syms['SY_VAL'], syms['SY_FN'], syms['SY_RUL']):
            v = copy(w(s + off))
            m[s + off], m[s + off + 1] = v & 255, v >> 8
        s = w(s + syms['SY_NEXT'])
    SIZES['library cells'] = len(cells)
    for i, b in enumerate(b''.join(cells)):
        m[lo + i] = b
    return lo + 4 * len(cells)


def libimage(prg, syms, mp, lines):
    """LIB.ALJ's lines run in the simulator on this build, its heap as IMAGE: the
    byte heap, the symbols, the cells up to the last one marked (after a
    gc), the built-in symbols' changed words patched into the code"""
    import mpushim                      # (no py65: its stand-in)
    mpushim.install()
    from sim import C64, sys_address
    topet = lambda t: ''.join(map(chr, pet(t)))
    fromp = lambda bs: ''.join(chr(b + 32) if 0x41 <= b <= 0x5A else chr(b - 0x80) if 0xC1 <= b <= 0xDA
                               else '\n' if b == 13 else chr(b) if 32 <= b < 127 else '' for b in bs)
    c = C64([topet(l) for l in lines] + [topet('gc()'), topet('bye')], keys=[0x86], max_steps=2_000_000_000)   # (F3: the prompt)
    c.load_prg(prg)
    c.run(sys_address(prg))
    out = fromp(c.out)
    if any(l.startswith('?') for l in out.split('\n')):
        raise SystemExit('LIB.ALJ: ' + out)
    m = c.mem
    w = lambda a: m[a] | m[a + 1] << 8
    hp, symb, symhead = mp['HEAP0'], w(syms['SYMB']), w(syms['SYMHEAD'])
    # (the byte heap: the lines' texts, the history's: not kept; the library has no big numbers)
    last = share(m, syms, mp, symhead)
    pieces = [(mp['HEAP0'], hp - mp['HEAP0']), (symb, mp['HEAPTOP'] - symb), (mp['CELL0'], last - mp['CELL0'])]
    pieces = [p for p in pieces if p[1]]
    data = b''.join(bytes(m[a:a + n]) for a, n in pieces)
    head = 7 + 6 * len(pieces)
    tab, src = b'', syms['IMAGE'] + head
    for a, n in pieces:
        tab += bytes([src & 255, src >> 8, a & 255, a >> 8, n & 255, n >> 8])
        assert src <= a
        src += n
    img = bytes([len(pieces), hp & 255, hp >> 8, symb & 255, symb >> 8, symhead & 255, symhead >> 8]) + tab + data
    assert syms['IMAGE'] + len(img) <= mp['CELL0']     # (imgload: the last piece first, each from its end)
    patch = {}
    for lab in BUILTINS:
        a = syms[lab]
        for off in (0, 2, 8):
            patch[a + off] = bytes(m[a + off:a + off + 2])
    return img, patch, out


def withimage(prg, mp, init, img):
    """the PRG padded to the start (cold), the image after it"""
    return prg + bytes(mp['cold'] - fbuild.BASE - len(prg) + 2) + init + img


def build():
    fbuild.setup(False)
    BUILTINS.clear()
    prg, src, syms, mp = assemble()
    init, syms = start(syms, mp)
    lines = [l for l in open(os.path.join(D, 'lib.alj')).read().split('\n') if l and l[0] != ';']
    img = b'\0'
    for i in range(0, len(lines), 50):  # (50 at a time, each on the image before: the history keeps their texts)
        img, patch, out = libimage(withimage(bytes(prg), mp, init, img), syms, mp, lines[i:i + 50])
        prg = bytearray(prg)
        for a, b in patch.items():
            prg[a - fbuild.BASE + 2:a - fbuild.BASE + 4] = b
    prg = withimage(bytes(prg), mp, init, img)
    syms['IMAGELEN'] = len(img)
    open(os.path.join(D, 'aljabr.r64'), 'wb').write(prg)
    open(os.path.join(D, 'build.asm'), 'w').write(src)
    open(os.path.join(D, 'build.lbl'), 'w').write(''.join(
        'al %06X .%s\n' % (v, k) for k, v in sorted(syms.items()) if isinstance(v, int) and 0 <= v < 0x10000))
    return prg, syms, mp


if __name__ == '__main__':
    prg, s, m = build()
    print('the core %d bytes before squeeze.py' % SIZES['before'])
    print('the library %d cells' % SIZES['library cells'])
    print('ALJABR.R64: %d bytes (%d blocks); the runtime $0801-$%04X, the core $%04X-$%04X (%d bytes);'
          ' the byte heap and symbols $%04X-$%04X; %d cells $%04X-$%04X; the bitmap to $%04X' % (
              len(prg), (len(prg) + 253) // 254, s['boot'], s['boot'], s['kernend'], s['kernend'] - s['boot'],
              m['HEAP0'], m['HEAPTOP'], m['NCELLS'], m['CELL0'], m['CELLEND'], m['MAPEND']))
