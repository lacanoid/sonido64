#!/usr/bin/env python3
"""clay64_test.py [N] [FIRST]: random CLAY64 procedures, compiled, run from
junk memory and registers, and compared with Python doing the same."""
import os
import random
import subprocess
import sys
import tempfile
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay64.front import ClayError, Module     # noqa: E402
from clay64 import dense, native               # noqa: E402
from sim6502 import CPU                        # noqa: E402

CFG = 'MEMORY{Z:file="",start=$40,size=$20;M:file=%O,start=$1000,size=$8000;B:file="",start=$C000,size=$800;}' \
      'SEGMENTS{CODE:load=M,type=ro;RODATA:load=M,type=ro,optional=yes;BSS:load=B,type=bss,optional=yes;}'


for o in ('-d', '-w'):                          # (by the environment: Pool's workers do not see argv as it was)
    if o in sys.argv:
        os.environ['CLAYTEST' + o[1]] = '1'
        sys.argv.remove(o)
DENSE = 'CLAYTESTd' in os.environ               # the byte code
WORDS = 'CLAYTESTw' in os.environ               # words and pointers too


class Wrap(Exception):
    pass


class Make:
    """a program's text, and the same in Python (bytes held to 0-255)"""

    def __init__(self, r):
        self.r, self.depth = r, 0

    def atom(self, vs):
        r = self.r
        k = r.randrange(10)
        if k < 5:
            return r.choice(vs)
        if k < 7:
            return str(r.choice((0, 1, 2, 5, 63, 127, 128, 200, 255)))
        return '%s[%s]' % (r.choice('PQ'), r.choice(vs + ['3', '0']) if r.randrange(4) else r.choice(vs) + '+1')

    def var(self, vs, d):
        a = self.expr(vs, d)
        return self.r.choice(vs) if a.isdigit() else a

    def expr(self, vs, d=2):
        r = self.r
        if d == 0 or r.randrange(3) == 0:
            return self.atom(vs)
        k = r.randrange(9)
        if k == 8 and self.fun:
            f = r.choice(self.fun)
            return '%s(%s)' % (f[0], ', '.join(self.expr(vs, d - 1) for _ in range(f[1])))
        if k == 7:
            return '(%s) %s %d' % (self.var(vs, d - 1), r.choice(('<<', '>>')), r.randint(1, 3))
        if k == 6:
            return '(%s) * %d' % (self.var(vs, d - 1), r.choice((2, 3, 5, 10)))
        a = self.expr(vs, d - 1)
        return '(%s) %s (%s)' % (r.choice(vs) if a.isdigit() else a, r.choice('++--&|^'), self.expr(vs, d - 1))

    def cond(self, vs, d=1):
        r = self.r
        k = r.randrange(6)
        if d and k == 0:
            return 'not (%s)' % self.cond(vs, d - 1)
        if d and k < 3:
            return '(%s) %s (%s)' % (self.cond(vs, d - 1), r.choice(('and', 'or')), self.cond(vs, d - 1))
        if k == 3:
            return '%s & %d' % (r.choice(vs), r.choice((1, 64, 128, 15)))
        if k == 4 and self.yes:
            f = r.choice(self.yes)
            return '%s(%s)' % (f[0], ', '.join(self.expr(vs, 1) for _ in range(f[1])))
        return '%s %s %s' % (self.expr(vs, 1), r.choice(('==', '!=', '<', '>=', '>', '<=')), self.expr(vs, 1))

    # --- words: W's values in Python are whole numbers, made 16 bits where they are set or compared
    def watom(self, vs):
        r = self.r
        k = r.randrange(9)
        if k < 5:
            return r.choice(self.ws)
        if k < 6:
            return str(r.choice((256, 257, 511, 512, 1000, 32767, 32768, 65535)))
        if k < 8 or not self.wfun:
            p = r.choice(('pp', 'P', 'Q'))
            i = r.choice(('0', '3', r.choice(vs))) if p == 'pp' else r.choice(vs)
            return 'word(%s[%s], %s[%s])' % (p, i, p, str(int(i) + 1) if i.isdigit() else i)
        return 'word(%s, %s)' % (self.expr(vs, 1), self.expr(vs, 1))

    def wexpr(self, vs, d=2):
        r = self.r
        if d == 0 or r.randrange(4) == 0:
            return self.watom(vs)
        k = r.randrange(12)
        if k == 11 and self.wfun:
            f = r.choice(self.wfun)
            return '%s(%s)' % (f[0], ', '.join(self.wexpr(vs, d - 1) if t else self.expr(vs, d - 1) for t in f[1]))
        a = self.wexpr(vs, d - 1)
        if a.isdigit():
            a = r.choice(self.ws)
        if k >= 9:
            return '(%s) * %d' % (a, r.choice((2, 3, 5, 10))) if k == 9 else '(%s) %s %d' % (a, r.choice(('<<', '>>')), r.choice((1, 2, 3, 8)))
        if k < 3:
            return '(%s) %s (%s)' % (a, r.choice('+-'), self.expr(vs, d - 1))
        return '(%s) %s (%s)' % (a, r.choice('++--&|^'), self.wexpr(vs, d - 1))

    def wline(self, vs, p):
        r = self.r
        k = r.randrange(8)
        w = r.choice(self.ws)
        if k < 4:
            return [p + '%s = %s' % (w, self.wexpr(vs))]
        if k == 4:
            return [p + '%s %s= %s' % (w, r.choice('+-'), r.choice(('1', '2', '300', self.expr(vs, 1))))]
        if k == 5:
            return [p + '%s = %s' % (r.choice(vs[:self.sets]), '(%s).%s' % (self.wexpr(vs), r.choice(('lo', 'hi'))))]
        if k == 6:
            i = r.choice(('0', '2', r.choice(vs)))
            return [p + 'pp[%s] = %s.%s' % (i, w, r.choice(('lo', 'hi')))]
        return [p + 'pp = 0xC800 + (%s & 127)' % r.choice(vs), p + 'pp += %s' % r.choice(('1', '40', '%s & 63' % r.choice(vs)))]

    def wcond(self, vs):
        return '%s %s %s' % (self.wexpr(vs, 1), self.r.choice(('==', '!=', '<', '>=', '>', '<=')), self.wexpr(vs, 1))

    def body(self, vs, ind, n, loop, ret):
        r = self.r
        out, p = [], '    ' * ind
        for _ in range(n):
            k = r.randrange(12)
            if WORDS and r.randrange(2):
                if r.randrange(4) or ind > 3:
                    out += self.wline(vs, p)
                else:
                    out.append(p + 'if %s:' % self.wcond(vs))
                    out += self.body(vs, ind + 1, 1, loop, ret)
                continue
            if k < 4:
                out.append(p + '%s = %s' % (r.choice(vs[:self.sets]), self.expr(vs)))
            elif k < 5:
                out.append(p + '%s[%s] = %s' % (r.choice('PQ'), r.choice(vs), self.expr(vs)))
            elif k < 6:
                out.append(p + '%s[%s+1] = %s' % (r.choice('PQ'), r.choice(vs), self.atom(vs)))
            elif k < 8 and ind < 4:
                out.append(p + 'if %s:' % self.cond(vs))
                out += self.body(vs, ind + 1, r.randint(1, 2), loop, ret)
                if r.randrange(2):
                    out.append(p + 'else:')
                    out += self.body(vs, ind + 1, r.randint(1, 2), loop, ret)
            elif k < 10 and ind < 3:
                self.depth += 1
                i = 'i%d' % self.depth
                w = r.choice(('range(0, %d)' % r.randint(1, 6), 'range(%s & 3, %s & 7)' % (r.choice(vs), r.choice(vs)), 'down(%d, 0)' % r.randint(0, 5), 'down(%s & 7, 1)' % r.choice(vs), 'down(5, 2)', 'range(250, 256)'))
                w = w.replace('range(250, 256)', 'range(250, 255)')
                out.append(p + 'for %s in %s:' % (i, w))
                out += self.body(vs + [i], ind + 1, r.randint(1, 3), True, ret)
            elif k == 10 and loop:
                out.append(p + 'if %s:' % self.cond(vs, 0))
                out.append(p + '    ' + r.choice(('break', 'continue')))
            elif k == 11 and self.pro:
                f = r.choice(self.pro)
                out.append(p + '%s(%s)' % (f[0], ', '.join(self.expr(vs, 1) for _ in range(f[1]))))
            else:
                out.append(p + '%s %s= %d' % (r.choice(vs[:self.sets]), r.choice('+-'), r.randint(1, 3)))
        return out

    def wproc(self, t, n):
        r = self.r
        kinds = [r.randrange(2) for _ in range(r.randint(1, 3))]
        ps = ['%s%d' % ('aw'[k], i) for i, k in enumerate(kinds)]
        vs = [p for p in ps if p[0] == 'a'] + ['g', 'u']
        self.sets, self.depth = len(vs), 0
        self.ws = [p for p in ps if p[0] == 'w'] + ['m', 'gw', 'gv']
        t += ['', 'def f%d(%s) -> word:' % (n, ', '.join(p + (': word' if p[0] == 'w' else ': byte') for p in ps)), '    m: word = %s' % r.choice(ps + ['gw'])]
        t += self.body(vs, 1, r.randint(1, 4), False, None)
        t.append('    return ' + self.wexpr(vs))
        self.wfun.append(('f%d' % n, kinds))
        self.ws = ['gw', 'gv']

    def program(self):
        r = self.r
        self.fun, self.yes, self.pro, self.wfun = [], [], [], []
        self.ws = ['gw', 'gv']
        t = ['P: byte[256] = at(0xC800)', 'Q: byte[256] = at(0xC900)', 'g: byte = at(0xCA00)', 'u: byte = at(0xCA01)']
        if WORDS:
            t += ['gw: word = at(0xCA02)', 'gv: word = at(0xCA04)', 'pp: ptr = at("$30")', 'pp0: word = at(0xCA06)']
        if r.randrange(3):
            t.append('zeropage = %s' % [0x40 + i for i in range(r.randint(1, 12))])
        for n in range(r.randint(1, 4)):
            k, a = r.choice(('byte', 'bool', None)), r.randint(0, 3)
            if WORDS and r.randrange(2):
                self.wproc(t, n)
                continue
            ps = ['a%d' % i for i in range(a)]
            ls = ['l%d' % i for i in range(r.randint(0, 2))]
            vs = ps + ls + ['g', 'u']
            self.sets = len(vs)
            self.depth = 0
            t += ['', 'def f%d(%s)%s:' % (n, ', '.join(p + ': byte' for p in ps), ' -> ' + k if k else '')]
            t += ['    %s: byte = %s' % (l, r.choice(ps + ['g', '7'])) for l in ls]
            t += self.body(vs, 1, r.randint(1, 5), False, k)
            if k == 'byte':
                t.append('    return ' + self.expr(vs))
            elif k:
                t.append('    return ' + self.cond(vs))
            (self.fun if k == 'byte' else self.yes if k else self.pro).append(('f%d' % n, a))
        t += ['', 'def start():', '    s: byte = g', '    w: byte = u']
        if WORDS:
            t += ['    pp = 0xC800', '    sw: word = gv']
            self.ws = ['gw', 'gv', 'sw']
        self.sets, self.depth = 4, 0
        t += self.body(['s', 'w', 'g', 'u'], 1, 6, False, None)
        t += ['    P[1] = s', '    P[2] = w']
        if WORDS:
            t += ['    pp0 = pp', '    gw = gw + sw']
        return '\n'.join(t) + '\n'


def python(text, seed):
    """the text run by Python itself: bytes and words wrap, but a loop's += 1 may not"""
    import ast
    import re
    tree = ast.parse(text)
    long_ = {n.name for n in tree.body if isinstance(n, ast.FunctionDef) and n.returns is not None and n.returns.id == 'word'}

    def wide(n):
        if isinstance(n, ast.Name):
            return bool(re.match(r'(gw|gv|pp0?|sw|m|w\d)$', n.id))
        if isinstance(n, ast.Constant):
            return n.value > 255
        if isinstance(n, ast.Call):
            return n.func.id == 'word' or n.func.id in long_
        if isinstance(n, ast.BinOp):
            if isinstance(n.op, ast.BitAnd):
                return wide(n.left) and wide(n.right)
            return wide(n.left) or wide(n.right)
        return False

    class T(ast.NodeTransformer):
        def b(self, n, w):
            return ast.copy_location(ast.BinOp(n, ast.BitAnd(), ast.Constant(65535 if w else 255)), n)

        def visit_BinOp(self, n):
            w = wide(n)
            self.generic_visit(n)
            return self.b(n, w)

        def visit_Attribute(self, n):
            self.generic_visit(n)
            return self.b(n.value if n.attr == 'lo' else ast.BinOp(n.value, ast.RShift(), ast.Constant(8)), False)

        def visit_Subscript(self, n):               # an index is not turned round: past the end is wrong
            i = n.slice
            if isinstance(i, ast.BinOp) and isinstance(i.right, ast.Constant):
                i.left = self.visit(i.left)
            else:
                i = self.visit(i)
            n.slice = ast.Call(ast.Name('hold', ast.Load()), [i], [])
            if n.value.id == 'pp':
                n.value, n.slice = ast.Name('mem', ast.Load()), ast.BinOp(ast.Name('pp', ast.Load()), ast.Add(), n.slice)
            return n

        def visit_AugAssign(self, n):
            w = wide(n.target)
            self.generic_visit(n)
            e = ast.BinOp(ast.Name(n.target.id, ast.Load()), n.op, n.value)
            return ast.Assign([n.target], self.b(e, True) if w else ast.Call(ast.Name('hold', ast.Load()), [e], []))

        def visit_FunctionDef(self, n):
            self.generic_visit(n)
            n.body.insert(0, ast.Global(['g', 'u', 'gw', 'gv', 'pp', 'pp0']))
            return n

        def visit_AnnAssign(self, n):
            self.generic_visit(n)
            return ast.Assign([n.target], n.value)

    def hold(v):
        if not 0 <= v < 256:
            raise Wrap
        return v

    class Mem:
        def at(self, i):
            if not 0xC800 <= i < 0xCA00:
                raise Wrap
            return e['P' if i < 0xC900 else 'Q'], i & 255

        def __getitem__(self, i):
            a, i = self.at(i)
            return a[i]

        def __setitem__(self, i, v):
            a, i = self.at(i)
            a[i] = v

    r = random.Random(seed)
    tree.body = [n for n in tree.body if isinstance(n, ast.FunctionDef)]
    tree = ast.fix_missing_locations(T().visit(tree))
    e = dict(byte=int, bool=bool, word=lambda a, b: a | b << 8, ptr=int, mem=Mem(), pp=0,
             P=bytearray(r.randrange(256) for _ in range(256)), Q=bytearray(r.randrange(256) for _ in range(256)),
             g=r.randrange(256), u=r.randrange(256), gw=r.randrange(65536), gv=r.randrange(65536), pp0=0,
             hold=hold, down=lambda a, b: range(a, b - 1, -1))

    def all_():
        return bytes(e['P']) + bytes(e['Q']) + bytes([e['g'], e['u']]) + (b''.join(e[k].to_bytes(2, 'little') for k in ('gw', 'gv', 'pp0')) if WORDS else b'')
    was = all_()
    exec(compile(tree, 't', 'exec'), e)
    e['start']()
    return was, all_()


def one(seed, text=None):
    r = random.Random(seed)
    text = text or Make(r).program()
    try:
        was, want = python(text, seed)
    except (Wrap, IndexError, UnboundLocalError):
        return seed, 'skipped', ''
    try:
        s = (dense if DENSE else native).Unit(Module(text, 't%d' % seed)).asm()
        if DENSE:
            s = 'CHROUT = $FFD2\n' + s
    except ClayError as e:
        return seed, 'refused', str(e)
    except Exception as e:
        return seed, 'FAILED', 'the compiler: %r' % e
    d = tempfile.mkdtemp(prefix='clay')
    try:
        open(d + '/t.s', 'w').write(s)
        open(d + '/t.cfg', 'w').write(CFG)
        for c in (['ca65', '-l', d + '/t.lst', '-o', d + '/t.o', d + '/t.s'], ['ld65', '-C', d + '/t.cfg', '-o', d + '/t.bin', d + '/t.o']):
            q = subprocess.run(c, capture_output=True, text=True)
            if q.returncode:
                return seed, 'FAILED', q.stderr[:300]
        code = open(d + '/t.bin', 'rb').read()
    finally:
        for f in os.listdir(d):
            os.unlink(d + '/' + f)
        os.rmdir(d)
    c = CPU()
    c.load(0, bytes(r.randrange(256) for _ in range(0x200)))
    c.load(0xC000, bytes(r.randrange(256) for _ in range(0x800)))
    c.load(0x1000, code)
    c.load(0xC800, was)
    c.a, c.x, c.y, c.c = (r.randrange(256) for _ in range(3)) and (1, 2, 3, r.randrange(2))
    try:
        c.call(0x1000, 5000000 if DENSE else 300000)
    except RuntimeError as e:
        return seed, 'FAILED', str(e)
    got = bytes(c.m[0xC800:0xC800 + len(want)])
    if got != want:
        return seed, 'FAILED', 'different at %s' % [(hex(i), want[i], got[i]) for i in range(len(want)) if got[i] != want[i]][:4]
    return seed, 'right', ''


def shrink(seed):
    """the failing program with every line out that can be"""
    t = Make(random.Random(seed)).program().split('\n')

    def bad(t):
        try:
            return one(seed, '\n'.join(t))[1] == 'FAILED'
        except Exception:
            return False
    went = True
    while went:
        went = False
        for n in range(len(t) - 1, 4, -1):
            if n >= len(t):
                continue
            ind = len(t[n]) - len(t[n].lstrip())
            e = n + 1
            while e < len(t) and len(t[e]) - len(t[e].lstrip()) > ind:
                e += 1
            for q in (t[:n] + t[e:], t[:n] + t[n + 1:], t[:n] + [x[4:] for x in t[n + 1:e]] + t[e:]):
                if len(q) < len(t) and bad(q):
                    t, went = q, True
                    break
    return '\n'.join(x for x in t[4:] if x), one(seed, '\n'.join(t))[2]


if __name__ == '__main__':
    if sys.argv[1:2] == ['-s']:                     # -s SEED ...: these, shrunk
        with Pool(6) as pool:
            for q, w in pool.imap(shrink, map(int, sys.argv[2:])):
                print(q, '\n   ->', w, '\n')
        sys.exit()
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 600
    a = int(sys.argv[2]) if len(sys.argv) > 2 else 0
    kinds, shown = {}, 0
    with Pool(6) as pool:
        for seed, k, why in pool.imap_unordered(one, range(a, a + n), 4):
            kinds[k] = kinds.get(k, 0) + 1
            if k == 'FAILED' or k == 'refused' and shown < 3:
                shown += 1
                if shown < 12:
                    print(k, seed, why)
    print(('byte code: ' if DENSE else '') + ('words: ' if WORDS else ''), kinds)
    sys.exit('FAILED' in kinds)
