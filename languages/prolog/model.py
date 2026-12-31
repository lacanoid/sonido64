"""A small PROLOG in Python, to compare RUN64 PROLOG with (tests.py): the same
answers in the same order. Terms: int; ('v', n); (name, part, ...)."""
import re
from pbuild import INFIX, PREFIX, petscii

SYM = r'[-+*/\\^<>=~:.?@#&$]+'
TOKEN = re.compile(r'\s*(?:%[^\n]*\n\s*)*(?:(\d+)|([a-z]\w*)|([A-Z_]\w*)|\'((?:[^\']|\'\')*)\'|"([^"]*)"|(\[\])|([()\[\],|])|([!;]|' + SYM + '))')


class Bad(Exception):
    pass


class Limit(Exception):
    pass


def tokens(s):
    s, p, out = s + ' ', 0, []
    while s[p:].strip():
        m = TOKEN.match(s, p)
        if not m:
            raise Bad('SYNTAX')
        k = m.lastindex
        t = m[k].replace("''", "'") if k == 4 else m[k]
        p = m.end()
        close = k == 8 and s[p].isdigit()       # (-3: a number)
        if k == 8 and t == '.' and s[p] in ' \n%':
            out.append(('end', '.', 0))
        else:
            out.append(({1: 'int', 2: 'atom', 3: 'var', 4: 'atom', 5: 'text', 6: 'atom', 7: 'sign', 8: 'atom'}[k], t, 1 if s[p] == '(' else 2 if close else 0))
    return out


class Reader:
    def __init__(self, s):
        self.t = tokens(s)
        self.n = 0
        self.fresh = 0

    def new(self):
        self.fresh += 1
        return ('v', self.fresh)

    def peek(self):
        return self.t[self.n] if self.n < len(self.t) else ('end', '', 0)

    def get(self):
        t = self.peek()
        self.n += 1
        return t

    def clause(self):
        """(term, its variables by name), None at the end"""
        if self.n >= len(self.t):
            return None
        self.vars = {}
        t = self.expr(14)
        if self.get()[0] != 'end':
            raise Bad('SYNTAX')
        return t, self.vars

    def expr(self, most):
        k, t, paren = self.get()
        left = 0
        if k == 'int':
            x = int(t)
        elif k == 'var':
            x = self.new() if t == '_' else self.vars.setdefault(t, None) or self.vars.__setitem__(t, self.new()) or self.vars[t]
        elif k == 'text':
            x = mklist([ord(c) for c in petscii(t)])
        elif k == 'atom' and paren == 1:
            self.get()
            a = [self.expr(10)]
            while self.peek()[1] == ',':
                self.get()
                a.append(self.expr(10))
            if self.get()[1] != ')':
                raise Bad('SYNTAX')
            x = (t, *a)
        elif k == 'atom':
            if t == '-' and paren == 2:
                x = -int(self.get()[1])
            elif t in PREFIX and self.peek()[0] != 'end' and self.peek()[1] not in ('),|]') and PREFIX[t][0] <= most:
                left, kind = PREFIX[t]
                x = (t, self.expr(left - (kind != 1)))
            else:
                x = (t,)
        elif t == '(':
            x = self.expr(14)
            if self.get()[1] != ')':
                raise Bad('SYNTAX')
        elif t == '[':
            a = [self.expr(10)]
            while self.peek()[1] == ',':
                self.get()
                a.append(self.expr(10))
            end = ('[]',)
            if self.peek()[1] == '|':
                self.get()
                end = self.expr(10)
            if self.get()[1] != ']':
                raise Bad('SYNTAX')
            x = mklist(a, end)
        else:
            raise Bad('SYNTAX')
        while True:
            k, t, _ = self.peek()
            if k not in ('atom', 'sign') or t not in INFIX:
                return x
            p, kind = INFIX[t]
            if p > most or left > p - (kind != 2):
                return x
            self.get()
            x = (t, x, self.expr(p - (kind != 1)))
            left = p


def mklist(a, end=('[]',)):
    for x in reversed(a):
        end = ('.', x, end)
    return end


def isvar(t):
    return type(t) is tuple and t[0] == 'v' and len(t) == 2 and type(t[1]) is int


class Prolog:
    def __init__(self, limit=20000):
        self.rules, self.s, self.trail, self.n, self.limit, self.out = {}, {}, [], 10 ** 6, limit, ''

    def walk(self, t):
        while isvar(t) and t in self.s:
            t = self.s[t]
        return t

    def unify(self, a, b):
        todo = [(a, b)]
        while todo:
            a, b = todo.pop()
            a, b = self.walk(a), self.walk(b)
            if a == b and (isvar(a) or type(a) is int):
                continue
            if isvar(a) or isvar(b):
                if not isvar(a):
                    a, b = b, a
                self.s[a] = b
                self.trail.append(a)
            elif type(a) is int or type(b) is int or a[0] != b[0] or len(a) != len(b):
                return False
            else:
                todo += list(zip(a[1:], b[1:]))[::-1]
        return True

    def undo(self, n):
        while len(self.trail) > n:
            del self.s[self.trail.pop()]

    def rename(self, t, m):
        if isvar(t):
            if t not in m:
                self.n += 1
                m[t] = ('v', self.n)
            return m[t]
        return t if type(t) is int else (t[0], *(self.rename(x, m) for x in t[1:]))

    def eval(self, t):
        t = self.walk(t)
        if type(t) is int:
            return t
        if isvar(t):
            raise Bad('A VARIABLE WITHOUT A VALUE')
        if len(t) == 1:
            raise Bad('NOT A NUMBER')
        op, a = t[0], None
        if op not in (('+', '-') if len(t) == 2 else ('+', '-', '*', '/', '//', 'mod') if len(t) == 3 else ()):
            raise Bad('NOT A SUM: %s/%d' % ('.' if op == '.' else op, len(t) - 1) if op != '.' else 'NOT A NUMBER')
        a = [self.eval(x) for x in t[1:]]
        if len(a) == 1:
            r = a[0] if op == '+' else -a[0]
        elif op in ('/', '//', 'mod'):
            if a[1] == 0:
                raise Bad('DIVISION BY ZERO')
            q = abs(a[0]) // abs(a[1])
            r = a[0] % a[1] if op == 'mod' else -q if (a[0] < 0) != (a[1] < 0) else q
        else:
            r = {'+': a[0] + a[-1], '-': a[0] - a[-1], '*': a[0] * a[-1]}[op]
        if not -32768 <= r <= 32767:
            raise Bad('NUMBER TOO BIG')
        return r

    def same(self, a, b):
        a, b = self.walk(a), self.walk(b)
        if isvar(a) or isvar(b) or type(a) is int or type(b) is int:
            return a == b and type(a) is type(b)
        return a[0] == b[0] and len(a) == len(b) and all(self.same(x, y) for x, y in zip(a[1:], b[1:]))

    def show(self, t, most=14):
        t = self.walk(t)
        if type(t) is int:
            return str(t)
        if isvar(t):
            return '_%d' % t[1]
        n, a = t[0], t[1:]
        if not a:
            return n
        if n == '.' and len(a) == 2:
            out = [self.show(a[0], 10)]
            t = self.walk(a[1])
            while type(t) is tuple and t[0] == '.' and len(t) == 3:
                out.append(self.show(t[1], 10))
                t = self.walk(t[2])
            return '[' + ','.join(out) + (']' if t == ('[]',) else '|' + self.show(t, 10) + ']')
        o = INFIX.get(n) if len(a) == 2 else PREFIX.get(n) if len(a) == 1 else None
        if not o:
            return n + '(' + ','.join(self.show(x, 10) for x in a) + ')'
        p, kind = o
        if len(a) == 1:
            x = self.show(a[0], p - (kind != 1))
            s = n + (' ' if n != '-' or type(self.walk(a[0])) is int else '') + x
        else:
            b = self.walk(a[1])
            x, y = self.show(a[0], p - (kind != 2)), self.show(a[1], p - (kind != 1))
            sp = ' ' if p >= 7 and n != ',' or n.isalpha() else ''
            s = x + sp + n + (sp or (' ' if type(b) is int and b < 0 else '')) + y
        return '(' + s + ')' if p > most else s

    def add(self, t):
        h, b = (t[1], t[2]) if t[0] == ':-' and len(t) == 3 else (t, None)
        self.rules.setdefault((h[0], len(h) - 1), []).append((h, b))

    def solve(self, goal):
        """yields at each answer. The goals to come: (goal, the cut's height, the rest)"""
        todo, choices = (goal, 0, None), []
        steps = 0
        while True:
            ok = True
            if todo is None:
                yield
                ok = False
            else:
                g, cut, todo = todo
                steps += 1
                if steps > self.limit:
                    raise Limit
                g = self.walk(g)
                if type(g) is int:
                    raise Bad('NOT A GOAL')
                n, a = g[0], g[1:]
                k = (n, len(a))
                if k == (',', 2):
                    todo = (a[0], cut, (a[1], cut, todo))
                elif k == ('!', 0):
                    del choices[cut:]
                elif k in OWN:
                    ok = OWN[k](self, *a)
                elif k not in self.rules:
                    raise Bad('NO SUCH RULE: %s/%d' % k)
                else:
                    choices.append((self.rules[k], 0, g, todo, len(self.trail)))
                    ok = False
            while not ok:
                if not choices:
                    return
                rules, i, g, todo, tr = choices.pop()
                self.undo(tr)
                while i < len(rules):
                    m = {}
                    h, b = rules[i]
                    i += 1
                    if self.unify(g, self.rename(h, m)):
                        c = len(choices)
                        if i < len(rules):
                            choices.append((rules, i, g, todo, tr))
                        if b is not None:
                            todo = (self.rename(b, m), c, todo)
                        ok = True
                        break
                    self.undo(tr)

    def differ(self, a, b):
        n = len(self.trail)
        r = self.unify(a, b)
        self.undo(n)
        return not r

    def write(self, t):
        self.out += self.show(t) + '\1'      # (a write's end, for tests.py's same())
        return True


def cmp(f):
    def g(p, a, b):
        x = p.eval(a)
        return f(x, p.eval(b))
    return g


def nl(p):
    p.out += '\n'
    return True


kind = lambda f: lambda p, a: f(p.walk(a))
OWN = {('=', 2): Prolog.unify, ('\\=', 2): Prolog.differ, ('==', 2): Prolog.same, ('\\==', 2): lambda p, a, b: not p.same(a, b),
       ('is', 2): lambda p, a, b: p.unify(a, p.eval(b)), ('=:=', 2): cmp(lambda a, b: a == b), ('=\\=', 2): cmp(lambda a, b: a != b),
       ('<', 2): cmp(lambda a, b: a < b), ('>', 2): cmp(lambda a, b: a > b), ('=<', 2): cmp(lambda a, b: a <= b),
       ('>=', 2): cmp(lambda a, b: a >= b), ('true', 0): lambda p: True, ('fail', 0): lambda p: False, ('false', 0): lambda p: False,
       ('write', 1): Prolog.write, ('nl', 0): nl, ('var', 1): kind(isvar), ('nonvar', 1): kind(lambda t: not isvar(t)),
       ('atom', 1): kind(lambda t: type(t) is tuple and len(t) == 1), ('integer', 1): kind(lambda t: type(t) is int),
       ('number', 1): kind(lambda t: type(t) is int)}


def names(s):
    """the variables without a value by their order in each answer: _1 _2"""
    out = []
    for x in s.split(' ;\n'):
        seen = {}
        out.append(re.sub(r'_\d+', lambda m: seen.setdefault(m[0], '_%d' % (len(seen) + 1)), x))
    return ' ;\n'.join(out)


def session(program, questions, answers=5, limit=20000):
    """what each question shows, at most so many answers"""
    p = Prolog(limit)
    r = Reader('\n'.join(program))
    while True:
        c = r.clause()
        if c is None:
            break
        p.add(c[0])
    out = []
    for q in questions:
        p.s, p.trail, p.out = {}, [], ''
        try:
            r = Reader(q)
            t, vs = r.clause()
            n = 0
            for _ in p.solve(t):
                n += 1
                p.out = p.out if not p.out or p.out.endswith('\n') else p.out + '\n'
                p.out += ',\n'.join('%s = %s' % (v, p.show(x)) for v, x in vs.items() if v[0] != '_') or 'yes'
                if n == answers:
                    break
                p.out += ' ;\n'
            else:
                p.out = (p.out if not p.out or p.out.endswith('\n') else p.out + '\n') + 'no.'
        except Bad as e:
            p.out = (p.out if not p.out or p.out.endswith('\n') else p.out + '\n') + '?' + str(e)
        out.append(names(p.out))
    return out
