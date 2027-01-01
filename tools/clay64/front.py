"""CLAY64's front end (docs/languages/CLAY64.md): the text, in Python's own grammar,
to checked procedures. What both back ends (native.py, dense.py) work on."""
import ast
import os
import re


class ClayError(Exception):
    pass


class Var:
    def __init__(self, name, kind, size, at=None, reg=None, owner=None):
        self.name, self.kind, self.size = name, kind, size      # kind: byte word ptr array text
        self.at, self.reg, self.owner = at, reg, owner
        self.sym = at if at is not None else ('v_%s_%s' % (owner, name) if owner else 'v_' + name)
        self.data = None
        self.uses = 0

    @property
    def wide(self):
        return self.kind in ('word', 'ptr')

    def __repr__(self):
        return self.name


class Proc:
    def __init__(self, name):
        self.name = name
        self.params, self.locals, self.ret = [], {}, None       # ret: None byte word bool
        self.body, self.cold = [], False
        self.sym = 'p_' + name
        self.code = None                                        # text of assembler, or a ROM's name
        self.spoils = set('axy')
        self.calls, self.touch = set(), set()                   # (touch: global variables)
        self.budget = {}
        self.entry = self.outside = False                       # (called other than by name)


BUILTIN = ('fail', 'print')
BY_PTR, IN_ARRAY = Var('memory', 'text', 0), Var('memory', 'text', 0)       # (a pointer may point into an array)


def petscii(t):
    """as the small and capital letters' set shows it"""
    m = {'|': 0xDD, '_': 0xA4, '\\': 0x5C}
    return ''.join(chr(m[c] if c in m else ord(c) - 32 if 'a' <= c <= 'z' else ord(c) + 128 if 'A' <= c <= 'Z' else ord(c)) for c in t)


class Module:
    def __init__(self, text, name='?', consts=None, folder='.'):
        self.name, self.vars, self.procs = name, {}, {}
        self.consts = dict(consts or {})
        self.texts = {}                                         # text -> its place in t_msg
        self.zp, self.pet = [], False
        try:
            tree = ast.parse(text, name)
        except SyntaxError as e:
            raise ClayError('%s:%s: %s' % (name, e.lineno, e.msg))
        defs = []
        body = []
        for n in tree.body:                     # from NAME import *: that file's lines here
            if isinstance(n, ast.ImportFrom):
                f = os.path.join(folder, n.module + '.clay')
                body += ast.parse(open(f, encoding='utf-8').read(), f).body
            else:
                body.append(n)
        for n in body:
            if isinstance(n, ast.FunctionDef):
                defs.append((self.head(n), n))
            elif isinstance(n, ast.Assign):
                v = n.targets[0].id
                if v == 'zeropage':
                    if isinstance(n.value, ast.Call):           # range(from, to)
                        self.zp = list(range(*[self.const(e) for e in n.value.args]))
                    else:
                        self.zp = [self.const(e) for e in n.value.elts]
                elif v == 'charset':
                    self.pet = n.value.value == 'petscii'
                else:
                    self.consts[v] = self.const(n.value)
            elif isinstance(n, ast.AnnAssign):
                self.vars[n.target.id] = self.var(n, None)
            elif not (isinstance(n, ast.Expr) and isinstance(n.value, ast.Constant)):
                self.fail(n, 'not known here')
        for p, n in defs:
            if p.code is None:
                Check(self, p, n)
        for p in self.procs.values():           # what an @asm names, it may change
            if p.code:
                p.touch |= {v for v in self.vars.values() if re.search(r'\b%s\b' % v.sym, p.code)}
        for p in self.procs.values():
            self.close(p)
        for p in self.procs.values():
            self.order(p, p.body)

    def fail(self, node, what):
        raise ClayError('%s:%d: %s' % (self.name, getattr(node, 'lineno', 0), what))

    # --- the order of things in a line must not matter: the compiler picks it
    def writes(self, p):
        if not hasattr(p, 'wrote'):
            p.wrote = set(p.all_touch) if p.code is not None else set()

            def walk(b):
                for s in b:
                    if s[0] in ('=', 'for'):
                        t = s[1]
                        p.wrote.add(t[1] if t[0] in 've' else t[1][1])
                        if t[0] == 'e':
                            p.wrote.add(BY_PTR if t[1].kind == 'ptr' else IN_ARRAY)
                    for x in s:
                        if isinstance(x, list) and s[0] in ('if', 'while', 'for'):
                            walk(x)
            walk(p.body)
            for c in p.below:
                p.wrote |= self.writes(self.procs[c])
            p.wrote = {v for v in p.wrote if v.owner is None}
        return p.wrote

    def uses(self, e):
        """(variables read, variables calls change)"""
        r, w = set(), set()
        if isinstance(e, (tuple, list)):
            if len(e) == 3 and e[0] == 'e' and isinstance(e[1], Var):
                r |= {BY_PTR} | ({IN_ARRAY} if e[1].kind == 'ptr' else set())
            for x in e:
                if isinstance(x, Var):
                    r.add(x)
                elif isinstance(x, Proc):
                    r |= x.all_touch
                    w |= self.writes(x)
                else:
                    a, b = self.uses(x)
                    r |= a
                    w |= b
        return r, w

    def changed(self, b):
        """the variables some lines change, and what they call"""
        w = set()
        for s in b:
            if s[0] in ('=', 'for'):
                t = s[1]
                w.add(t[1] if t[0] in 've' else t[1][1])
            for x in s[1:]:
                if isinstance(x, list):
                    w |= self.changed(x)
                else:
                    w |= self.uses(x)[1]
        return w

    def order(self, p, b):
        def look(e, line):
            if not isinstance(e, tuple) or not e:
                return
            parts = [x for x in (e[2] if e[0] == 'call' else e[1:]) if isinstance(x, tuple)]
            if e[0] not in ('and', 'or', 'not'):
                u = [self.uses(x) for x in parts]
                for i in range(len(u)):
                    for j in range(len(u)):
                        if i != j and {v for v in u[i][1] & u[j][0] if v.reg is None or True}:
                            raise ClayError('%s: %s: a call changes %s, read in the same line: put the call in a line of its own'
                                            % (self.name, p.name, sorted(v.name for v in u[i][1] & u[j][0])[0]))
            for x in parts:
                look(x, line)
        for s in b:
            if s[0] == 'for':
                w = self.changed(s[-1])
                for v in (s[1], s[4]):
                    if v[0] == 'v' and v[1] in w:
                        raise ClayError('%s: %s: the loop changes its own %s: use while' % (self.name, p.name, v[1].name))
            if s[0] == '=':
                t = ('=', s[1][2] if s[1][0] == 'e' else ('c', 0), s[2])
                look(t, s)
            else:
                for x in s[1:]:
                    if isinstance(x, list):
                        self.order(p, x)
                    else:
                        look(x, s)

    def close(self, p):
        """what it calls, and theirs"""
        seen, todo = set(), list(p.calls)
        while todo:
            c = todo.pop()
            if c == p.name:
                raise ClayError('%s: %s calls itself' % (self.name, p.name))
            if c not in seen and c in self.procs:
                seen.add(c)
                todo += self.procs[c].calls
        p.below = seen
        p.all_touch = set(p.touch)
        for c in seen:
            p.all_touch |= self.procs[c].touch

    # --- constants
    def const(self, e, soft=False):
        if isinstance(e, ast.Constant):
            if isinstance(e.value, bool):
                return int(e.value)
            if isinstance(e.value, int):
                return e.value
            if isinstance(e.value, str) and len(e.value) == 1:
                return ord(self.chars(e.value))
        if isinstance(e, ast.Name) and e.id in self.consts:
            return self.consts[e.id]
        if isinstance(e, ast.UnaryOp) and isinstance(e.op, (ast.USub, ast.Invert)):
            v = self.const(e.operand, soft)
            return None if v is None else -v if isinstance(e.op, ast.USub) else ~v & 255
        if isinstance(e, ast.BinOp):
            a, b = self.const(e.left, soft), self.const(e.right, soft)
            f = {ast.Add: lambda: a + b, ast.Sub: lambda: a - b, ast.Mult: lambda: a * b, ast.FloorDiv: lambda: a // b,
                 ast.Mod: lambda: a % b, ast.BitAnd: lambda: a & b, ast.BitOr: lambda: a | b, ast.BitXor: lambda: a ^ b,
                 ast.LShift: lambda: a << b, ast.RShift: lambda: a >> b}.get(type(e.op))
            if a is not None and b is not None and f:
                return f()
        if soft:
            return None
        self.fail(e, 'a constant is wanted')

    # --- declarations
    def var(self, n, owner):
        a, name = n.annotation, n.target.id
        kind, size = None, 0
        if isinstance(a, ast.Name) and a.id in ('byte', 'bool'):
            kind, size = 'byte', 1
        elif isinstance(a, ast.Name) and a.id in ('word', 'ptr'):
            kind, size = a.id, 2
        elif isinstance(a, ast.Subscript) and a.value.id == 'byte':
            kind, size = 'array', self.const(a.slice)
        else:
            self.fail(n, 'a type is wanted: byte bool word ptr byte[n]')
        v = Var(name, kind, size, owner=owner)
        if owner is None and n.value is not None:
            c = n.value
            if isinstance(c, ast.Call) and c.func.id == 'at':
                x = c.args[0]
                v.at = x.value if isinstance(x, ast.Constant) and isinstance(x.value, str) else self.const(x)
                v.sym = name if isinstance(v.at, int) else v.at
            elif isinstance(c, ast.Call) and c.func.id == 'reg':
                v.reg = c.args[0].value
            elif isinstance(c, ast.Constant) and isinstance(c.value, str):
                v.data = [ord(x) for x in self.chars(c.value)]
            elif isinstance(c, (ast.List, ast.Tuple)):
                v.data = [self.const(e) for e in c.elts]
            else:
                self.fail(n, 'a variable outside a procedure begins as nothing: set it in one')
        return v

    def head(self, n):
        p = Proc(n.name)
        for a in n.args.args:
            t = getattr(a.annotation, 'id', None)
            if t not in ('byte', 'word', 'ptr', 'bool'):
                self.fail(n, 'the type of %s is wanted' % a.arg)
            v = Var(a.arg, 'byte' if t == 'bool' else t, 2 if t in ('word', 'ptr') else 1, owner=n.name)
            p.params.append(v)
            p.locals[a.arg] = v
        if n.returns is not None and getattr(n.returns, 'id', '') in ('byte', 'word', 'bool'):
            p.ret = n.returns.id
        for d in n.decorator_list:
            k = d.func.id if isinstance(d, ast.Call) else d.id
            kw = {x.arg: x.value for x in d.keywords} if isinstance(d, ast.Call) else {}
            if k == 'cold':
                p.cold = True
            elif k == 'entry':              # (called from outside: no arguments)
                p.entry = p.outside = True
            elif k == 'hot':
                p.hot = True
            elif k == 'rom':
                p.code = ''
                p.sym = d.args[0].value
                p.regs = [x.value for x in d.args[1:]]
                p.spoils = set('axy') - set(kw['keeps'].value if 'keeps' in kw else '')
            elif k == 'asm':
                p.code = n.body[0].value.value
                p.regs = [x.value for x in d.args]
                p.spoils = set('axy') - set(kw['keeps'].value if 'keeps' in kw else '')
            elif k == 'budget':
                p.budget = {a: self.const(b) for a, b in kw.items()}
            else:
                self.fail(n, 'not known: @' + k)
        self.procs[n.name] = p
        return p

    def chars(self, t):
        return petscii(t) if self.pet else t

    @property
    def much(self):
        """more texts than X alone reaches"""
        return sum(len(x) + 1 for x in self.texts) > 256

    def text(self, t):
        if t not in self.texts:
            self.texts[t] = sum(len(x) + 1 for x in self.texts)
        return self.texts[t]


# --- the checked tree: small tuples
#   ('c', n)  ('v', Var)  ('e', Var, index)  ('lo', x) ('hi', x)
#   ('+', a, b) and - & | ^ * << >>   ('call', Proc, args)
#   conditions: ('==', a, b) != < >=  ('not', x) ('and', x, y) ('or', x, y)
OPS = {ast.Add: '+', ast.Sub: '-', ast.BitAnd: '&', ast.BitOr: '|', ast.BitXor: '^', ast.Mult: '*',
       ast.LShift: '<<', ast.RShift: '>>'}
CMP = {ast.Eq: '==', ast.NotEq: '!=', ast.Lt: '<', ast.GtE: '>=', ast.Gt: '>', ast.LtE: '<='}
CONDS = ('==', '!=', '<', '>=', 'not', 'and', 'or')


def wide(e):
    if e[0] == 'v':
        return e[1].wide
    if e[0] == 'c':
        return not -128 <= e[1] < 256
    if e[0] == 'call':
        return e[1].ret == 'word'
    if e[0] in ('+', '-', '|', '^', '*'):
        return wide(e[1]) or wide(e[2])
    if e[0] == '&':
        return wide(e[1]) and wide(e[2])
    if e[0] in ('<<', '>>'):
        return wide(e[1])
    return e[0] == 'word'


def calls(e):
    """how many calls are in it"""
    return (e[0] == 'call' if e else 0) + sum(calls(x) for x in e if isinstance(x, (tuple, list))) if isinstance(e, (tuple, list)) else 0


def lo(e):
    """its low byte"""
    if e[0] == 'c':
        return ('c', e[1] & 255)
    if not wide(e):
        return e
    if e[0] == 'word':
        return e[1]
    if e[0] in ('+', '-', '&', '|', '^'):
        return (e[0], lo(e[1]), lo(e[2]))
    if e[0] == '<<' and e[2][0] == 'c' and e[2][1] < 8:
        return ('<<', lo(e[1]), e[2])
    return ('lo', e)


def hi(e):
    if e[0] == 'c':
        return ('c', e[1] >> 8 & 255)
    if not wide(e):
        return ('c', 0)
    if e[0] == 'word':
        return e[2]
    if e[0] in ('&', '|', '^'):
        a, b = hi(e[1]), hi(e[2])
        if a[0] == 'c':
            a, b = b, a
        if b[0] == 'c' and (b[1] == 0 or b[1] == 255 and e[0] == '&'):
            return b if b[1] == 0 and e[0] == '&' else a
        return (e[0], a, b)
    if e[0] == '<<' and e[2] == ('c', 8):
        return lo(e[1])
    return ('hi', e)


class Check:
    def __init__(self, m, p, n):
        self.m, self.p, self.loops = m, p, 0
        p.body = self.block(n.body)
        if p.ret and not self.ends(p.body):
            m.fail(n, '%s can end without giving its %s back' % (p.name, p.ret))
        set_ = {v.name for v in p.params}
        self.flow(p.body, set_)

    def ends(self, body):
        """does it never go on past its last line?"""
        if not body:
            return False
        s = body[-1]
        if s[0] == 'while' and s[1] == ('c', 1):
            def leaves(b):
                return any(x[0] == 'break' or x[0] == 'if' and (leaves(x[2]) or leaves(x[3])) for x in b)
            return not leaves(s[2])
        if s[0] == 'do' and s[1][1].code is None and self.ends(s[1][1].body) and not self.returns(s[1][1].body):
            return True
        return s[0] in ('return', 'fail') or s[0] == 'if' and self.ends(s[2]) and self.ends(s[3])

    def returns(self, body):
        return any(s[0] == 'return' or s[0] in ('if', 'while', 'for') and any(self.returns(x) for x in s if isinstance(x, list)) for s in body)

    def flow(self, body, known):
        """used before it is set: said"""
        for s in body:
            for e in s[1:]:
                self.reads(e, known, s)
            if s[0] == '=' and s[1][0] == 'v':
                known.add(s[1][1].name)
            elif s[0] == 'for':
                known.add(s[1][1].name)
                self.flow(s[-1], set(known))
            elif s[0] == 'if':
                a, b = set(known), set(known)
                self.flow(s[2], a)
                self.flow(s[3], b)
                ends = lambda q: q and q[-1][0] in ('return', 'break', 'continue', 'fail')
                known |= b if ends(s[2]) else a if ends(s[3]) else a & b
            elif s[0] == 'while':
                self.flow(s[2], set(known) if s[1] != ('c', 1) else known)

    def reads(self, e, known, s):
        if isinstance(e, tuple) and e and isinstance(e[0], str):
            if e[0] == 'v' and e is not s[1] or e[0] == 'v' and s[0] not in ('=', 'for'):
                v = e[1]
                if v.owner and v.name not in known and v.kind != 'array':
                    raise ClayError('%s: %s: %s is used before it is set' % (self.m.name, self.p.name, v.name))
            for x in e[1:]:
                self.reads(x, known, s)
        elif isinstance(e, list) and s[0] not in ('if', 'for', 'while'):
            for x in e:
                self.reads(x, known, s)

    def lookup(self, n):
        v = self.p.locals.get(n.id) or self.m.vars.get(n.id)
        if v is None:
            self.m.fail(n, '%s is not known' % n.id)
        if v.owner is None:
            self.p.touch.add(v)
        v.uses += 1 + 7 * self.loops
        return v

    def block(self, body):
        out = []
        for n in body:
            out += self.stmt(n)
        return out

    def stmt(self, n):
        f = self.m.fail
        if isinstance(n, (ast.For, ast.While)) and n.orelse:
            f(n, 'a loop has no else')
        if isinstance(n, ast.AnnAssign):
            v = self.m.var(n, self.p.name)
            if v.name in self.p.locals:
                f(n, '%s is there already' % v.name)
            self.p.locals[v.name] = v
            v.uses += 1 + 7 * self.loops
            return [('=', ('v', v), self.fit(n, self.expr(n.value), v.wide))] if n.value is not None else []
        if isinstance(n, ast.Assign):
            t = self.expr(n.targets[0])
            if t[0] in ('lo', 'hi') and t[1][0] != 'v':
                f(n, 'nothing can be put there')
            if t[0] not in ('v', 'e', 'lo', 'hi') or t[0] == 'v' and t[1].kind == 'array':
                f(n, 'nothing can be put there')
            return [('=', t, self.fit(n, self.expr(n.value), t[0] == 'v' and t[1].wide))]
        if isinstance(n, ast.AugAssign):
            t = self.expr(n.target)
            e = self.fold((OPS[type(n.op)], t, self.expr(n.value)))
            return [('=', t, self.fit(n, e, t[0] == 'v' and t[1].wide))]
        if isinstance(n, ast.If):
            return [('if', self.cond(n.test), self.block(n.body), self.block(n.orelse))]
        if isinstance(n, ast.While):
            c = self.cond(n.test)
            self.loops += 1
            if c != ('c', 1):
                c = self.cond(n.test)
            b = self.block(n.body)
            self.loops -= 1
            return [('while', c, b)]
        if isinstance(n, ast.For):
            c = n.iter
            if not (isinstance(c, ast.Call) and c.func.id in ('range', 'down')):
                f(n, 'for i in range(from, to) or down(from, to)')
            a = [self.expr(x) for x in c.args]
            if len(a) == 1:
                a = [('c', 0)] + a
            self.loops += 1
            i = n.target.id
            old = self.p.locals.get(i)
            if old is None and i not in self.m.vars:    # (its own, a byte, new for each loop)
                self.own = getattr(self, 'own', 0) + 1
                self.p.locals[i] = Var(i + str(self.own), 'byte', 1, owner=self.p.name)
            v = self.expr(n.target)
            b = self.block(n.body)
            self.loops -= 1
            if old is None and i not in self.m.vars:
                w = self.p.locals.pop(i)
                self.p.locals[w.name] = w
            out = []
            if a[1][0] not in ('c', 'v'):               # (the end, worked out once)
                self.own = getattr(self, 'own', 0) + 1
                e = Var('end%d' % self.own, 'byte', 1, owner=self.p.name)
                self.p.locals[e.name] = e
                e.uses = 8
                out = [('=', ('v', e), self.fit(n, a[1], False))]
                a[1] = ('v', e)
            return out + [('for', v, c.func.id, a[0], a[1], b)]
        if isinstance(n, ast.Return):
            if (n.value is None) != (self.p.ret is None):
                f(n, 'it gives back ' + (self.p.ret or 'nothing'))
            if n.value is None:
                return [('return', None)]
            return [('return', self.cond(n.value) if self.p.ret == 'bool' else self.fit(n, self.expr(n.value), self.p.ret == 'word'))]
        if isinstance(n, ast.Break):
            return [('break',)]
        if isinstance(n, ast.Continue):
            return [('continue',)]
        if isinstance(n, ast.Pass):
            return []
        if isinstance(n, ast.Expr) and isinstance(n.value, ast.Call):
            k = n.value.func.id
            if k in BUILTIN:
                return [(k, self.m.text(''.join(self.m.chars(x.value) if isinstance(x, ast.Constant) and isinstance(x.value, str) else chr(self.m.const(x)) for x in n.value.args)))]
            return [('do', self.expr(n.value))]
        if isinstance(n, ast.Expr) and isinstance(n.value, ast.Constant):
            return []
        f(n, 'not known: ' + type(n).__name__)

    def select(self, n):
        """select(i, f, g, ...): the i-th of them called, none with an argument"""
        m = self.m
        ps = []
        for x in n.args[1:]:
            p = m.procs.get(x.id)
            if p is None or p.params:
                m.fail(n, '%s: a procedure without arguments is wanted' % x.id)
            ps.append(p)
        if len({p.ret for p in ps}) != 1:
            m.fail(n, 'they do not all give the same back')
        k = 'select%d' % (1 + sum(q.startswith('select') for q in m.procs))
        s = m.procs[k] = Proc(k)
        s.params, s.regs, s.ret = [Var('i', 'byte', 1, owner=k)], ['a'], ps[0].ret
        s.calls = {p.name for p in ps}
        t = 'st_' + k
        s.code = '\n'.join(['asl a', 'tax', 'lda %s+1,x' % t, 'pha', 'lda %s,x' % t, 'pha', 'rts', '%s:' % t] + ['.word %s-1' % p.sym for p in ps])
        for p in ps:
            p.entry = True
        self.p.calls.add(k)
        return ('call', s, [self.fit(n, self.expr(n.args[0]), False)])

    def fit(self, n, e, w):
        if not w and e[0] == 'word' and e[2] == ('c', 0):       # (x >> 8: fits)
            e = e[1]
        if not w and wide(e):
            self.m.fail(n, 'a word does not fit in a byte: .lo or .hi')
        return e

    def cond(self, n):
        if isinstance(n, ast.BoolOp):
            c = [self.cond(x) for x in n.values]
            r = c[-1]
            for x in reversed(c[:-1]):
                r = ('and' if isinstance(n.op, ast.And) else 'or', x, r)
            return r
        if isinstance(n, ast.UnaryOp) and isinstance(n.op, ast.Not):
            return ('not', self.cond(n.operand))
        if isinstance(n, ast.Compare):
            out, l = None, self.expr(n.left)
            for op, r in zip(n.ops, n.comparators):
                r = self.expr(r)
                k, a, b = CMP[type(op)], l, r
                if a[0] == 'c' and b[0] != 'c':
                    k, a, b = {'<': '>', '>': '<', '<=': '>=', '>=': '<='}.get(k, k), b, a
                if k in ('>', '<='):
                    if b[0] == 'c':
                        k, b = {'>': '>=', '<=': '<'}[k], ('c', b[1] + 1)
                    else:
                        k, a, b = {'>': '<', '<=': '>='}[k], b, a
                x = (k, a, b)
                if b[0] == 'c' and k in ('<', '>=') and b[1] > (65535 if wide(a) else 255):
                    if calls(a):
                        self.m.fail(n, 'always the same, so the call would be left out')
                    x = ('c', int(k == '<'))
                out = x if out is None else ('and', out, x)
                l = r
            return out
        return self.expr(n)

    def half(self, n, f, e):
        h = f(e)
        if calls(h) < calls(e):
            self.m.fail(n, 'a call in the half that is not used would be left out')
        return h

    def fold(self, e):
        if e[0] in ('+', '-') and e[2][0] == 'c':
            n = e[2][1] if e[0] == '+' else -e[2][1]
            a = e[1]
            if a[0] in ('+', '-') and a[2][0] == 'c' and wide(a) == wide(e):
                n += a[2][1] if a[0] == '+' else -a[2][1]
                if not wide(e[1]) and not wide(e[2]):       # (bytes: round after 255)
                    n = n % 256 if n > 0 else -(-n % 256)
                a = a[1]
            return a if n == 0 else ('+', a, ('c', n)) if n > 0 else ('-', a, ('c', -n))
        if e[0] in ('+', '&', '|', '^') and e[1][0] == 'c' and e[2][0] != 'c':
            return self.fold((e[0], e[2], e[1]))
        return e

    def expr(self, n):
        m = self.m
        c = m.const(n, soft=True)
        if c is not None:
            return ('c', c)
        if isinstance(n, ast.Name):
            v = self.lookup(n)
            return ('v', v)
        if isinstance(n, ast.Subscript):
            v = self.lookup(n.value)
            if v.kind not in ('array', 'ptr'):
                m.fail(n, '%s has no parts' % v.name)
            return ('e', v, self.fit(n, self.expr(n.slice), False))
        if isinstance(n, ast.Attribute) and n.attr in ('lo', 'hi'):
            return self.half(n, lo if n.attr == 'lo' else hi, self.expr(n.value))
        if isinstance(n, ast.BinOp) and type(n.op) in OPS:
            e = self.fold((OPS[type(n.op)], self.expr(n.left), self.expr(n.right)))
            if e[0] == '&' and not wide(e):
                e = ('&', lo(e[1]), lo(e[2]))
            if e[0] in ('<<', '>>') and wide(e) and e[2] == ('c', 8):
                e = ('word', ('c', 0), self.half(n, lo, e[1])) if e[0] == '<<' else ('word', self.half(n, hi, e[1]), ('c', 0))
            return e
        if isinstance(n, (ast.Compare, ast.BoolOp)) or isinstance(n, ast.UnaryOp):
            return self.cond(n)
        if isinstance(n, ast.Call):
            k = getattr(n.func, 'id', '?')
            if k == 'word':
                a, b = (self.fit(n, self.expr(x), False) for x in n.args)
                return ('word', a, b)
            if k == 'addr':                     # where a variable or an array is
                v = self.lookup(n.args[0])
                v.fixed = True
                return ('word', ('a', '<' + v.sym), ('a', '>' + v.sym))
            if k == 'select':
                return self.select(n)
            if k == 'len':
                return ('c', self.lookup(n.args[0]).size)
            if k not in m.procs:
                m.fail(n, '%s is not known' % k)
            p = m.procs[k]
            if len(n.args) != len(p.params):
                m.fail(n, '%s takes %d' % (k, len(p.params)))
            self.p.calls.add(k)
            return ('call', p, [self.fit(n, self.expr(x), v.wide) for x, v in zip(n.args, p.params)])
        m.fail(n, 'not known: ' + type(n).__name__)
