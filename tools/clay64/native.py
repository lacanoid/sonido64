"""CLAY64's back end for plain and hot procedures: 6502 code.

Each procedure is made several times, with each of its byte variables tried
in X and in Y, and the smallest (hot: the fastest) kept. While it is made
the generator knows what A, X, Y, the carry and the flags hold, so nothing
is loaded twice. Then what is common to several places is made once
(equal ends of code, JSR before RTS)."""
import itertools
import re
from .front import CONDS, ClayError, hi, lo, wide

BRANCH = {'beq': 'bne', 'bne': 'beq', 'bcc': 'bcs', 'bcs': 'bcc', 'bmi': 'bpl', 'bpl': 'bmi', 'bvs': 'bvc', 'bvc': 'bvs'}


class NoWay(Exception):
    pass


def split(i):
    """an index as (variable or None, number), or None"""
    if i[0] == 'c':
        return (None, i[1])
    if i[0] == 'v' and i[1].kind == 'byte':
        return (i[1], 0)
    if i[0] in '+-' and i[1][0] == 'v' and i[1][1].kind == 'byte' and i[2][0] == 'c':
        return (i[1][1], i[2][1] if i[0] == '+' else -i[2][1])
    return None


def key(e):
    """what a register may be known to hold: (kind, name, index variable, number)"""
    if e[0] == 'c':
        return ('c', e[1] & 255, None, 0)
    if e[0] == 'v' and not e[1].wide:
        return ('v', e[1], None, 0)
    if e[0] in ('lo', 'hi') and e[1][0] == 'v':
        return (e[0], e[1][1], None, 0)
    if e[0] == 'e':
        s = split(e[2])
        if s and e[1].kind == 'array':
            return ('e', e[1], s[0], s[1])
    return None


def spans(p):
    """where each variable is needed: (first, last) place among the statements,
    numbered in their order; a loop whole, if it is needed from before it or
    from one turn to the next. And each statement's own (first, last)."""
    at, var, n = {}, {}, [0]

    def uses(e, out):
        if isinstance(e, tuple):
            if e and e[0] == 'v' and len(e) == 2:
                out.append(e[1])
            elif e and e[0] == 'e' and len(e) == 3 and not isinstance(e[1], tuple):
                out.append(e[1])
                uses(e[2], out)
            else:
                for x in e:
                    uses(x, out)
        elif isinstance(e, list):
            for x in e:
                uses(x, out)

    def note(e, w):
        out = []
        uses(e, out)
        for v in out:
            a, b = var.get(v, (w, w))
            var[v] = (min(a, w), max(b, w))

    def walk(body):
        for s in body:
            n[0] += 1
            a = n[0]
            if s[0] == '=':
                note(s[2], a)
                n[0] += 1                       # (what is set is needed from after it)
                note(s[1], n[0])
            elif s[0] == 'if':
                note(s[1], a)
                walk(s[2])
                walk(s[3])
            elif s[0] in ('while', 'for'):
                before = dict(var)
                note(s[1:-1], a)
                walk(s[-1])
                n[0] += 1
                note(s[1:-1], n[0])
                for v, (x, y) in list(var.items()):
                    if y >= a and (v in before or first_read(s, v)):
                        var[v] = (min(x, a), n[0])
            else:
                note(s[1:], a)
            at[id(s)] = (a, n[0])

    def first_read(loop, v):
        """is v read in the loop before it is set there (for sure)?"""
        def look(body):
            for s in body:
                if s[0] == '=':
                    out = []
                    uses(s[2], out)
                    if s[1][0] != 'v':
                        uses(s[1], out)
                    if v in out:
                        return True
                    if s[1] == ('v', v):
                        return False
                else:
                    out = []
                    uses(s[1:], out)
                    if v in out:
                        if s[0] == 'if':
                            c = []
                            uses(s[1], c)
                            if v in c:
                                return True
                            a, b = look(s[2]), look(s[3])
                            if a or b:
                                return True
                            if a is False and b is False:
                                return False
                            continue
                        if s[0] == 'for' and s[1] == ('v', v):
                            return False
                        return True
            return None
        return bool(look(loop[-1])) or loop[0] == 'for' and loop[1] == ('v', v)
    walk(p.body)
    for v in p.params:
        var[v] = (0, var.get(v, (0, 0))[1])
    return at, var


class Gen:
    count = 0

    def __init__(self, unit, p, place):
        self.u, self.p, self.m = unit, p, unit.m
        self.place = place                      # Var -> 'x' 'y'
        self.out = []
        self.fixed = dict(place)
        self.at, self.span = unit.spans(p)
        for v in p.all_touch:
            if v.reg:
                self.fixed[v] = v.reg
                self.span = dict(self.span)
                self.span[v] = (0, 1 << 30)
        q = list(self.fixed)
        for i, v in enumerate(q):
            for w in q[:i]:
                if self.fixed[v] == self.fixed[w]:
                    (a, b), (c, d) = self.span.get(v, (0, 0)), self.span.get(w, (0, 0))
                    if a <= d and c <= b:
                        raise NoWay
        self.now, self.held = 0, {}
        self.hold(0)
        self.st = self.fresh()
        self.jumps = {}
        self.loop = []
        self.pin = set()
        self.tmp = 0
        self.wrote = set()
        self.begin()
        self.block(p.body)
        self.now = 1 << 29
        if self.st is not None:
            self.ret()

    def hold(self, now, st=None):
        """the variables in registers from here on"""
        self.now = now
        old = self.held
        self.held = {r: v for v, r in self.fixed.items() if self.span.get(v, (1, 0))[0] <= now <= self.span.get(v, (1, 0))[1]}
        if st is not None:
            for r, v in self.held.items():
                if old.get(r) is not v:
                    st['ok'][r] = st['clean'][r] = True
            for r in old:
                if r not in self.held:
                    st['ok'].pop(r, None)
                    st['clean'].pop(r, None)

    # --- what is known
    def fresh(self):
        return dict(a=set(), x=set(), y=set(), f=None, c=None, ok={r: True for r in self.held}, clean={r: False for r in self.held})

    @staticmethod
    def copy(s):
        return dict(a=set(s['a']), x=set(s['x']), y=set(s['y']), f=s['f'], c=s['c'], ok=dict(s['ok']), clean=dict(s['clean']))

    def meet(self, s, t):
        if s is None or t is None:
            return self.meet(s or t, s or t) if (s or t) else None
        return dict(a=s['a'] & t['a'], x=s['x'] & t['x'], y=s['y'] & t['y'], f=s['f'] if s['f'] == t['f'] else None,
                    c=s['c'] if s['c'] == t['c'] else None, ok={r: True for r in self.held}, clean={r: s['clean'].get(r, True) and t['clean'].get(r, True) for r in self.held})

    def kill(self, v):
        for r in 'axy':
            self.st[r] = {k for k in self.st[r] if k[1] is not v and k[2] is not v}
        if self.st['f'] and (self.st['f'][1] is v or self.st['f'][2] is v):
            self.st['f'] = None

    def unsure(self, all_=True):
        """something was stored through a pointer (else: into an array)"""
        no = lambda k: k and k[0] == 'e' and (all_ or k[1].kind == 'ptr')
        for r in 'axy':
            self.st[r] = {k for k in self.st[r] if not no(k)}
        if no(self.st['f']):
            self.st['f'] = None

    def moved(self, v, n):
        """v += n: what was at a[v] is at a[v - n] now"""
        for r in 'axy':
            self.st[r] = {(k[0], k[1], k[2], k[3] - n) if k[2] is v else k for k in self.st[r] if k[1] is not v}
        self.st['f'] = None

    # --- code
    def emit(self, op, mode='', arg=''):
        self.out.append([op, mode, arg])

    def label(self):
        Gen.count += 1
        return 'L%d' % Gen.count

    def sync(self):
        """the variables kept in registers are there"""
        for r, v in self.held.items():
            if not self.st['ok'][r]:
                self.emit('ld' + r, 'mem', v.sym)
                self.st[r] = set()
                self.st['ok'][r] = self.st['clean'][r] = True
                self.st['f'] = key(('v', v))

    def jump(self, op, l):
        if self.st is None:
            return
        self.sync_for_jump()
        self.emit(op, 'rel' if op in BRANCH else 'to', l)
        self.jumps[l] = self.meet(self.jumps[l], self.st) if l in self.jumps else self.copy(self.st)
        if op == 'jmp':
            self.st = None

    def sync_for_jump(self):
        if not all(self.st['ok'].values()):
            raise NoWay                         # (synced before the compare: see branch)

    def put(self, l, head=False):
        """a label; head: of a loop, jumped to from below too"""
        if self.st is not None:
            self.sync()
        if head:
            self.st = self.fresh() if self.st is not None or l in self.jumps else None
        elif l in self.jumps:
            self.st = self.meet(self.st, self.jumps[l])
        if self.st is not None:
            self.emit('label', '', l)

    # --- operands
    def free(self, want=None):
        for r in ('x', 'y'):
            if r not in self.held and r not in self.pin and (want is None or r == want):
                return r
        raise NoWay

    def index(self, v, only='xy'):
        """a register holding v"""
        k = ('v', v, None, 0)
        if v in self.fixed:
            r = self.fixed[v]
            if r not in only:
                raise NoWay
            self.ready(r)
            return r
        for r in 'xy':
            if r in only and k in self.st[r]:
                return r
        r = None
        for q in only:
            try:
                r = self.free(q)
                break
            except NoWay:
                pass
        if r is None:
            raise NoWay
        if k in self.st['a']:
            self.emit('ta' + r)
        else:
            self.emit('ld' + r, 'mem', v.sym)
        self.st[r] = {k}
        self.st['f'] = k
        return r

    def ready(self, r):
        if not self.st['ok'][r]:
            if r in self.pin:                   # (an argument is in it)
                raise NoWay
            v = self.held[r]
            self.emit('ld' + r, 'mem', v.sym)
            self.st[r] = set()
            self.st['ok'][r] = self.st['clean'][r] = True
            self.st['f'] = key(('v', v))

    def operand(self, e, only='xy'):
        """(mode, argument) to use with A kept; None: it needs A"""
        if e[0] == 'c':
            return ('imm', e[1] & 255)
        if e[0] == 'a':
            return ('imm', e[1])
        if e[0] == 'v' and not e[1].wide:
            if e[1] in self.fixed:
                r = self.fixed[e[1]]
                if not self.st['clean'][r]:
                    self.ready(r)
                    self.emit('st' + r, 'mem', e[1].sym)
                    self.st['clean'][r] = True
            return ('mem', e[1].sym)
        if e[0] in ('lo', 'hi') and e[1][0] == 'v':
            return ('mem', e[1][1].sym + ('+1' if e[0] == 'hi' else ''))
        if e[0] == 'e':
            s = split(e[2])
            if s is None:
                return None
            v, n = s
            if e[1].kind == 'array':
                a = e[1].sym + ('%+d' % n if n else '')
                return ('mem', a) if v is None else ('mem,' + self.index(v, only), a)
            if v is None or n == 0:
                if v is None:
                    k = ('c', n, None, 0)
                    if k not in self.st['y']:
                        self.free('y')
                        self.emit('ldy', 'imm', n)
                        self.st['y'] = {k}
                        self.st['f'] = k
                else:
                    self.index(v, 'y')
                return ('ind', e[1].sym)
        return None

    # --- values
    def flags(self, e):
        self.st['f'] = key(e)

    def value(self, e):
        """A = e"""
        k = key(e)
        s = self.st
        if k and k in s['a']:
            return
        if e[0] == 'v' and e[1] in self.fixed:
            r = self.fixed[e[1]]
            self.ready(r)
            self.emit('t%sa' % r)
        elif k and k in s['x']:
            self.emit('txa')
        elif k and k in s['y']:
            self.emit('tya')
        elif e[0] in ('lo', 'hi') and e[1][0] != 'v':
            n = self.tmp
            self.value((e[0], self.word(e[1], True)))
            self.tmp = n
            k = None
        elif e[0] in ('a', 'c', 'v', 'e') or e[0] in ('lo', 'hi'):
            o = self.operand(e)
            if o is None:
                r = self.by_a(e[1], e[2])
                self.emit('lda', *r)
            else:
                self.emit('lda', *o)
        elif e[0] in ('+', '-', '&', '|', '^'):
            self.binary(e)
        elif e[0] == '<<' and e[2][0] == 'c':
            self.value(e[1])
            for _ in range(e[2][1]):
                self.emit('asl', 'a')
            s['c'] = None
        elif e[0] == '>>' and e[2][0] == 'c':
            self.value(e[1])
            for _ in range(e[2][1]):
                self.emit('lsr', 'a')
            s['c'] = None
        elif e[0] == '*' and e[2][0] == 'c':
            self.times(e[1], e[2][1])
        elif e[0] == 'call' and e[1].ret != 'bool':
            self.call(e)
            if self.st is None:
                raise ClayError('%s: %s gives nothing back' % (self.p.name, e[1].name))
            self.st['a'] = set()
            self.st['f'] = None
            return
        elif e[0] in CONDS or e[0] == 'call':
            t, end = self.label(), self.label()
            self.branch(e, t, True)
            self.value(('c', 0))
            self.jump('jmp', end)
            self.put(t)
            self.value(('c', 1))
            self.put(end)
            k = None
        else:
            raise ClayError('%s: cannot make %s' % (self.p.name, e[0]))
        self.st['a'] = {k} if k else set()
        self.st['f'] = k

    def by_a(self, arr, i):
        """arr[i], i anything: the operand; A lost"""
        n = 0
        if arr.kind != 'ptr' and i[0] in '+-' and i[2][0] == 'c':
            n = i[2][1] if i[0] == '+' else -i[2][1]
            i = i[1]
        self.value(i)
        r = self.free('y') if arr.kind == 'ptr' else self.free()
        self.emit('ta' + r)
        self.st[r] = set(self.st['a'])
        if arr.kind == 'ptr':
            return ('ind', arr.sym)
        return ('mem,' + r, arr.sym + ('%+d' % n if n else ''))

    def temp(self, wide=False):
        self.tmp += 1
        return self.u.temp(self.p, self.tmp, wide)

    def binary(self, e):
        op, a, b = e
        if op in '+&|^' and self.simple(a) and not self.simple(b):
            a, b = b, a
        elif op in '+&|^' and key(b) and key(b) in self.st['a']:
            a, b = b, a
        n = self.tmp
        if not self.simple(b):
            self.value(b)
            t = self.temp()
            self.emit('sta', 'mem', t.sym)
            b = ('v', t)
            self.kill(t)
        self.value(a)
        o = self.operand(b)
        if o is None:
            raise NoWay
        ins = {'+': 'adc', '-': 'sbc', '&': 'and', '|': 'ora', '^': 'eor'}[op]
        if op in '+-':
            c = int(op == '-')
            if self.st['c'] != c and o[0] == 'imm' and isinstance(o[1], int) and self.st['c'] is not None:
                o = ('imm', (o[1] + (-1 if op == '+' else -1)) & 255)     # (the carry known, the other way)
            elif self.st['c'] != c:
                self.emit('sec' if c else 'clc')
            self.st['c'] = None
        self.emit(ins, *o)
        self.tmp = n

    @staticmethod
    def simple(e):
        return e[0] in ('a', 'c', 'v') or e[0] in ('lo', 'hi') and e[1][0] == 'v' or e[0] == 'e' and split(e[2]) is not None and not (e[1].kind == 'ptr' and split(e[2])[0] and split(e[2])[1])

    def times(self, a, n):
        if n == 0:
            return self.value(('c', 0))
        while n % 2 == 0 and n > 2 and n & (n - 1):
            self.times(a, n // 2)
            self.emit('asl', 'a')
            self.st['c'] = None
            self.st['a'] = set()
            return
        self.value(a)
        if n & (n - 1):
            if not self.simple(a):
                t = self.temp()
                self.emit('sta', 'mem', t.sym)
                a = ('v', t)
            self.operand(a)                     # (its index ready while A is known)
            self.st['a'] = set()
            for bit in bin(n)[3:]:
                self.emit('asl', 'a')
                if bit == '1':
                    self.emit('clc')
                    self.emit('adc', *self.operand(a))
        else:
            while n > 1:
                self.emit('asl', 'a')
                n //= 2
        self.st['a'] = set()
        self.st['c'] = None

    # --- calls
    def call(self, e):
        p, args = e[1], e[2]
        u = self.u
        regs = u.passed(p)                      # a register or None (in memory) for each
        n = self.tmp
        hard = [a for a in args if self.calls(a) or self.u.careful and a[0] not in 'cv']
        if len(args) > 1 and hard:              # (they may use the same places: first)
            new = []
            for v, a in zip(p.params, args):
                if a in hard:
                    if v.wide:
                        new.append(self.word(a, True))
                        continue
                    self.value(a)
                    t = self.temp()
                    self.emit('sta', 'mem', t.sym)
                    self.kill(t)
                    a = ('v', t)
                new.append(a)
            args = new
        self.arguments(p, args, regs)
        self.tmp = n

    @staticmethod
    def calls(e):
        return isinstance(e, (tuple, list)) and (len(e) > 0 and e[0] == 'call' or any(Gen.calls(x) for x in e))

    def arguments(self, p, args, regs):
        u = self.u
        last = []
        for v, r, a in zip(p.params, regs, args):
            if r is None:
                if v.wide:
                    self.wide_to(('v', v), a)
                else:
                    self.value(a)
                    self.emit('sta', 'mem', v.sym)
                    self.kill(v)
                    self.st['a'].add(key(('v', v)))
            else:
                last.append((r, a))
        pins = set()
        for r, a in sorted(last, key=lambda t: (self.simple(t[1]), t[0] == 'a')):       # what needs A first
            if r != 'a':
                if r in self.held:
                    self.save(r)
                    self.st['ok'][r] = self.st['ok'][r]
                self.to(r, a)
                if r in self.held:
                    self.st['ok'][r] = False
                pins.add(r)
                self.pin.add(r)
        for r, a in last:
            if r == 'a':
                self.value(a)
        self.pin -= pins
        spoils = u.spoiled(p)
        for r, v in self.held.items():
            if r in spoils and v not in p.all_touch:
                self.save(r)
            elif v in p.all_touch:
                self.ready(r)
        if self.u.never(p):
            self.emit('jmp', 'to', p.sym)
            self.st = None
            return
        self.emit('jsr', 'to', p.sym)
        for r in 'axy':
            if r in spoils or (r in p.sym and False):
                self.st[r] = set()
        for r, v in self.held.items():
            if v in p.all_touch:
                self.st['clean'][r] = False
            elif r in spoils:
                self.st['ok'][r] = False
        for v in p.all_touch | set(q for c in p.below | {p.name} for q in self.m.procs[c].locals.values()):
            if v not in self.fixed or v in p.all_touch:
                self.kill(v)
        self.unsure()
        self.st['f'] = self.st['c'] = None

    def save(self, r):
        if self.st['ok'][r] and not self.st['clean'][r]:
            self.emit('st' + r, 'mem', self.held[r].sym)
            self.st['clean'][r] = True

    def to(self, r, e):
        """X or Y = e"""
        k = key(e)
        if k and k in self.st[r] and not (r in self.held):
            return
        if e[0] == 'v' and self.fixed.get(e[1]) == r and self.st['ok'][r]:
            return
        if k and k in self.st['a']:
            self.emit('ta' + r)
        elif e[0] == 'c' or e[0] == 'v' and e[1] not in self.fixed and k:
            self.emit('ld' + r, *self.operand(e))
        elif e[0] == 'e' and split(e[2]) and e[1].kind == 'array' and split(e[2])[0] is None:
            self.emit('ld' + r, *self.operand(e))
        elif self.near(r, e):
            pass
        else:
            self.value(e)
            self.emit('ta' + r)
        self.st[r] = {k} if k else set()
        self.st['f'] = k

    def near(self, r, e):
        """v + 1, v - 1 where v is"""
        s = split(e)
        if s and s[0] and abs(s[1]) <= 2 and (self.fixed.get(s[0]) == r or ('v', s[0], None, 0) in self.st[r]) and r not in self.held:
            for _ in range(abs(s[1])):
                self.emit(('in' if s[1] > 0 else 'de') + r)
            return True
        return False

    # --- conditions
    def branch(self, e, l, sense):
        """to l when e is sense"""
        if self.st is None:
            return
        if e[0] == 'c':
            if bool(e[1]) == sense:
                self.jump('jmp', l)
            return
        if e[0] == 'not':
            return self.branch(e[1], l, not sense)
        if e[0] in ('and', 'or'):
            if (e[0] == 'or') == sense:
                self.branch(e[1], l, sense)
                self.branch(e[2], l, sense)
            else:
                n = self.label()
                self.branch(e[1], n, not sense)
                self.branch(e[2], l, sense)
                self.put(n)
            return
        if e[0] == 'call' and e[1].ret == 'bool':
            self.call(e)
            self.sync()
            up = self.u.sense(e[1])
            return self.jump('bcs' if up == sense else 'bcc', l)
        if e[0] not in ('==', '!=', '<', '>='):
            if e[0] == '&' and e[2][0] == 'c' and e[2][1] in (64, 128) and self.bit(e, l, sense):
                return
            e = ('!=', e, ('c', 0))
        op, a, b = e
        if wide(a) or wide(b):
            return self.branch_wide(op, a, b, l, sense)
        if op in ('<', '>=') and b == ('c', 128) :
            self.test(a)
            return self.jump('bpl' if (op == '<') == sense else 'bmi', l)
        if op in ('<', '>=') and b == ('c', 1):
            op, b = ('==' if op == '<' else '!='), ('c', 0)
        zero = b == ('c', 0) and op in ('==', '!=')
        if zero:
            self.test(a)
        else:
            r = self.where(a)
            if r in 'xy' and b[0] in ('c', 'v') and not (b[0] == 'v' and b[1] in self.fixed and not self.st['clean'][self.fixed[b[1]]]):
                self.before()
                self.emit('cp' + r, *self.operand(b))
            else:
                if not self.simple(b):
                    self.value(b)
                    t = self.temp()
                    self.emit('sta', 'mem', t.sym)
                    self.kill(t)
                    b = ('v', t)
                self.value(a)
                self.before(keep_a=True)
                self.emit('cmp', *self.operand(b))
            self.st['c'] = None
            self.st['f'] = None
        was = self.st['c']
        if op in ('==', '!='):
            ins = 'beq' if (op == '==') == sense else 'bne'
            k = key(a), key(b)
            same = self.copy(self.st)
            if not zero:
                same['c'] = 1
            if k[1] and not zero or zero:
                for r in 'axy':
                    if k[0] and k[0] in same[r] and k[1]:
                        same[r].add(k[1])
            other = self.copy(self.st)
            self.st = same if ins == 'beq' else other
            self.jump(ins, l)
            self.st = other if ins == 'beq' else same
        else:
            up = (op == '>=') == sense
            self.st['c'] = int(up)
            self.jump('bcs' if up else 'bcc', l)
            self.st['c'] = int(not up)
        if zero:
            self.st['c'] = was

    def before(self, keep_a=False):
        self.sync()

    def where(self, e):
        k = key(e)
        if e[0] == 'v' and e[1] in self.fixed:
            if k in self.st['a']:
                return 'a'
            self.ready(self.fixed[e[1]])
            return self.fixed[e[1]]
        if k:
            for r in 'axy':
                if k in self.st[r]:
                    return r
        return 'a'

    def test(self, a):
        """the flags by a's value"""
        k = key(a)
        if k and k == self.st['f']:
            return self.sync_keep()
        r = self.where(a)
        if r in 'xy':
            self.before()
            if self.st['f'] != k:
                self.emit('cp' + r, 'imm', 0)
                self.st['c'] = 1
        else:
            had = k and k in self.st['a']
            self.value(a)
            if not all(self.st['ok'].values()):
                self.sync()
                self.emit('cmp', 'imm', 0)
                self.st['c'] = 1
            elif had or a[0] == 'call' and a[1].name not in self.u.tested or a[0] in CONDS:
                self.emit('cmp', 'imm', 0)
                self.st['c'] = 1
        self.st['f'] = k

    def sync_keep(self):
        if not all(self.st['ok'].values()):
            raise NoWay

    def bit(self, e, l, sense):
        a = e[1]
        if a[0] != 'v' or a[1] in self.fixed or a[1].wide or key(a) in self.st['a'] and e[2][1] == 128:
            if e[2][1] == 128 and key(a):
                self.test(a)
                self.jump('bmi' if sense else 'bpl', l)
                return True
            return False
        self.before()
        self.emit('bit', 'mem', a[1].sym)
        self.st['f'] = None
        self.jump({128: ('bpl', 'bmi'), 64: ('bvc', 'bvs')}[e[2][1]][sense], l)
        return True

    # --- words
    def parts(self, e):
        """its low and high byte"""
        return lo(e), hi(e)

    def word(self, e, own=False):
        """e, or the variable it was put into: both bytes to be had one by one"""
        a, b = self.parts(e)
        if self.simple(a) and self.simple(b) and not (own and e[0] not in 'cv'):
            return e
        t = ('v', self.temp(True))
        self.wide_to(t, e)
        return t

    def wide_to(self, t, e):
        n = self.tmp
        self.wide_in(t, e)
        self.tmp = n

    def rest(self, v, a, b, up):
        """the high byte of a sum, the carry known"""
        self.value(a)
        self.emit('adc' if up else 'sbc', *self.operand(b))
        self.emit('sta', 'mem', v.sym + '+1')
        self.st['a'] = set()
        self.st['c'] = self.st['f'] = None
        self.kill(v)

    @staticmethod
    def reads(e, v, but=None):
        """is v in e (other than as but)?"""
        return e != but and isinstance(e, (tuple, list)) and any(x is v or Gen.reads(x, v, but) for x in e)

    def wide_in(self, t, e):
        v = t[1]
        if e == t:
            return
        if not wide(e):
            e = ('word', e, ('c', 0))
        if e[0] in ('+', '-'):
            up = e[0] == '+'
            a, b = e[1], e[2]
            if up and b == ('c', 1) and a == t:
                n = self.label()
                self.sync()
                self.emit('inc', 'mem', v.sym)
                self.st['f'] = None
                self.kill(v)
                self.jump('bne', n)
                self.emit('inc', 'mem', v.sym + '+1')
                return self.put(n)
            if up and wide(b) and not wide(a):
                a, b = b, a
            if up and not self.simple(lo(b)) and self.simple(lo(a)) and self.simple(hi(a)) and not wide(b):
                a, b = b, a                     # (a byte worked out: in A, the word added)
            else:
                if not self.simple(hi(a)) or not (self.simple(lo(b)) and self.simple(hi(b))) and self.calls(b):
                    a = self.word(a)
                if not (self.simple(lo(b)) and self.simple(hi(b))):
                    if wide(b):
                        b = self.word(b)
                    else:
                        self.value(b)
                        q = self.temp()
                        self.emit('sta', 'mem', q.sym)
                        self.kill(q)
                        b = ('v', q)
            al, ah, bl, bh = lo(a), hi(a), lo(b), hi(b)
            if self.reads(ah, v, ('hi', t)) or self.reads(bh, v, ('hi', t)):
                q = ('v', self.temp(True))      # (what is set is needed for the high byte)
                self.wide_in(q, (e[0], a, b))
                return self.wide_in(t, q)
            self.value(al)
            self.emit('clc' if up else 'sec')
            self.emit('adc' if up else 'sbc', *self.operand(bl))
            self.emit('sta', 'mem', v.sym)
            self.st['a'] = set()
            self.st['c'] = self.st['f'] = None
            if up and ah == ('c', 0) and bh == ('hi', t):
                ah, bh = bh, ah
            if ah == ('hi', t) and bh == ('c', 0):
                n = self.label()
                self.sync()
                self.st['f'] = self.st['c'] = None
                self.kill(v)
                self.jump('bcc' if up else 'bcs', n)
                self.emit('inc' if up else 'dec', 'mem', v.sym + '+1')
                return self.put(n)
            return self.rest(v, ah, bh, up)
        if e[0] in ('<<', '>>'):
            if e[2][0] != 'c':
                raise ClayError('%s: a word moved by a number that is not known' % self.p.name)
            self.wide_in(t, e[1])
            for _ in range(e[2][1]):
                if e[0] == '<<':
                    self.emit('asl', 'mem', v.sym)
                    self.emit('rol', 'mem', v.sym + '+1')
                else:
                    self.emit('lsr', 'mem', v.sym + '+1')
                    self.emit('ror', 'mem', v.sym)
            self.st['c'] = self.st['f'] = None
            return self.kill(v)
        if e[0] == '*':
            a, n = e[1], e[2]
            if n[0] != 'c':
                raise ClayError('%s: a word times what is not known' % self.p.name)
            n = n[1]
            if n == 0:
                return self.wide_in(t, ('c', 0))
            if n & (n - 1) and (a == t or not (self.simple(lo(a)) and self.simple(hi(a))) or self.reads(a, v)):
                q = ('v', self.temp(True))
                self.wide_in(q, a)
                a = q
            self.wide_in(t, a)
            for bit in bin(n)[3:]:
                self.wide_in(t, ('<<', t, ('c', 1)))
                if bit == '1':
                    self.wide_in(t, ('+', t, a))
            return
        if e[0] == 'call':
            self.call(e)
            self.emit('sta', 'mem', v.sym)
            self.emit('stx', 'mem', v.sym + '+1')
            return self.kill(v)
        if e[0] in ('&', '|', '^') and self.calls(e):           # (halves would call twice)
            x, y = e[1], e[2]
            if self.calls(x) or self.calls(y):
                x = self.word(x, self.calls(y))
            if self.calls(y):
                y = self.word(y)
            e = (e[0], x, y)
        a, b = self.parts(e)
        if self.reads(b, v, ('hi', t)):
            if self.reads(a, v, ('lo', t)):
                q = self.temp()
                self.value(a)
                self.emit('sta', 'mem', q.sym)
                self.kill(q)
                a = ('v', q)
            x = ((b, '+1'), (a, ''))
        else:
            x = ((a, ''), (b, '+1'))
        for y, s in x:
            if y != (('hi' if s else 'lo'), t):
                self.value(y)
                self.emit('sta', 'mem', v.sym + s)
                self.st['a'] = {k for k in self.st['a'] if k[1] is not v and k[2] is not v}
                self.wipe(v, s)
        self.kill(v)

    def wipe(self, v, s):
        """half of v was set: what was read through it, or is that half, is not known"""
        for r in 'axy':
            self.st[r] = {k for k in self.st[r] if k[1] is not v or k[0] == ('lo' if s else 'hi')}
        if self.st['f'] and self.st['f'][1] is v:
            self.st['f'] = None

    def branch_wide(self, op, a, b, l, sense):
        n = self.tmp
        zero = b == ('c', 0)
        if zero and op in ('<', '>='):
            if (op == '>=') == sense:
                self.sync()
                self.jump('jmp', l)
            return
        easy = all(self.simple(x) for x in self.parts(a) + self.parts(b))
        if not easy:
            own = self.calls(b)
            a, b = self.word(a, own), self.word(b)
        self.sync()
        pa, pb = self.parts(a), self.parts(b)
        self.tmp = n
        if op in ('==', '!='):
            if zero:
                self.value(pa[0])
                self.emit('ora', *self.operand(pa[1]))
                self.st['a'] = set()
                self.st['f'] = None
                self.sync_for_jump()
                return self.jump('beq' if (op == '==') == sense else 'bne', l)
            e = ('and', ('==', pa[1], pb[1]), ('==', pa[0], pb[0]))
            return self.branch(e, l, sense == (op == '=='))
        if pb[0] == ('c', 0):                   # (whole pages)
            self.value(pa[1])
            self.emit('cmp', *self.operand(pb[1]))
        else:
            self.value(pa[0])
            self.emit('cmp', *self.operand(pb[0]))
            self.value(pa[1])
            self.emit('sbc', *self.operand(pb[1]))
        self.st['a'] = set()
        self.st['f'] = self.st['c'] = None
        self.sync_for_jump()
        self.jump('bcs' if (op == '>=') == sense else 'bcc', l)

    # --- statements
    def begin(self):
        for v, r in zip(self.p.params, self.u.passed_by(self.p, self.place)):
            if r == 'a':
                self.st['a'] = {key(('v', v))}
                if v in self.place:
                    raise NoWay
                self.emit('sta', 'mem', v.sym)
            elif r and v not in self.place:
                raise NoWay
        for v, r in self.place.items():
            if v not in self.p.params and self.held.get(r) is v:
                self.st['clean'][r] = True      # (nothing in it yet)

    def ret(self):
        for r, v in self.held.items():
            if v.owner is None and self.p.name != self.u.main:
                self.ready(r)
        self.emit('rts')
        self.st = None

    def block(self, body):
        for s in body:
            if self.st is None:
                return
            self.hold(self.at[id(s)][0], self.st)
            getattr(self, 's_' + {'=': 'set'}.get(s[0], s[0]))(s)

    def s_do(self, s):
        self.call(s[1])

    def s_set(self, s):
        t, e = s[1], s[2]
        if t[0] == 'v' and t[1] in self.fixed and self.held.get(self.fixed[t[1]]) is not t[1]:
            if self.fixed[t[1]] in self.held and self.held[self.fixed[t[1]]].owner is None:
                raise NoWay
            self.late = t[1]                    # (held from after this)
        if t[0] == 'v' and t[1].wide:
            return self.wide_to(t, e)
        if t[0] == 'v':
            v = t[1]
            d = split(e)
            step = d[1] if d and d[0] is v else None
            if v in self.fixed:
                r = self.fixed[v]
                if step is not None and abs(step) <= 3:
                    self.ready(r)
                    for _ in range(abs(step)):
                        self.emit(('in' if step > 0 else 'de') + r)
                    self.moved(v, step)
                    self.st['f'] = key(t)
                else:
                    k = key(e)
                    if e[0] == 'c' or e[0] == 'v' and e[1] not in self.fixed and k not in self.st['a']:
                        self.emit('ld' + r, *self.operand(e))
                        via = False
                    elif k and k[0] == 'v' and k[1] is v:
                        return
                    else:
                        self.value(e)
                        via = True
                        self.emit('ta' + r)
                    self.hold(max(self.now, self.span[v][0]), self.st)
                    keep = self.st['a']
                    self.kill(v)
                    if self.st['a'] == keep and via:
                        self.st['a'].add(key(t))
                    self.st['f'] = key(t)
                self.st[r] = set()
                self.st['ok'][r], self.st['clean'][r] = True, False
                return
            if step is not None and abs(step) == 1 and not key(t) in self.st['a']:
                self.emit('inc' if step > 0 else 'dec', 'mem', v.sym)
                self.moved(v, step)
                for r in 'axy':
                    self.st[r] = {k for k in self.st[r] if k != key(t)}
                self.st['f'] = key(t)
                return
        self.store(t, e)

    def store(self, t, e):
        k = key(e)
        o = None
        if t[0] == 'e' and (split(t[2]) is None or t[1].kind == 'ptr' and split(t[2])[0] and split(t[2])[1]):
            self.value(e)
            tmp = self.temp()
            self.emit('sta', 'mem', tmp.sym)
            o = self.by_a(t[1], t[2])
            self.emit('lda', 'mem', tmp.sym)
            self.emit('sta', *o)
        else:
            r = 'a'
            if t[0] != 'e' or split(t[2])[0] is None and t[1].kind == 'array':
                for q in 'xy':
                    if k and k in self.st[q] and k not in self.st['a'] or e[0] == 'v' and self.fixed.get(e[1]) == q and self.st['ok'][q]:
                        r = q
            if r == 'a' and k not in self.st['a'] and t[0] == 'v':
                for q in 'xy':
                    if q not in self.held and q not in self.pin and self.near(q, e):
                        r = q
                        self.st[q] = set()
                        self.st['f'] = None
                        break
            if r == 'a':
                self.value(e)
            self.emit('st' + r, *self.operand(t))
        self.kill(t[1] if t[0] in 've' else t[1][1])
        if t[0] == 'e':
            self.unsure(t[1].kind == 'ptr')
        if key(t) and o is None:
            self.st[r].add(key(t))
            if self.st['f'] == k and k:
                pass

    def s_if(self, s):
        c, a, b = s[1:]
        end = self.label()
        if not b:
            if len(a) == 1 and a[0][0] in ('break', 'continue') and self.loop:
                return self.branch(c, self.loop[-1][a[0][0] == 'continue'], True)
            self.branch(c, end, False)
            self.block(a)
            self.end_of(s)
            return self.put(end)
        els = self.label()
        self.branch(c, els, False)
        self.block(a)
        if self.st is not None:
            self.sync()
            self.jump('jmp', end)
        self.hold(self.at[id(b[0])][0], self.st)
        self.put(els)
        self.block(b)
        self.end_of(s)
        self.put(end)

    def s_while(self, s):
        head, end = self.label(), self.label()
        self.put(head, head=True)
        self.branch(s[1], end, False)
        self.loop.append((end, head))
        body = s[2]
        if body and body[-1][0] == 'if' and body[-1][2] == [('break',)] and not body[-1][3]:
            self.block(body[:-1])               # (its last line leaves it: turned round)
            if self.st is not None:
                self.branch(body[-1][1], head, False)
                self.jump('jmp', end)
        else:
            self.block(body)
            if self.st is not None:
                self.sync()
                self.jump('jmp', head)
        self.loop.pop()
        self.end_of(s)
        self.put(end)

    def s_for(self, s):
        v, way, a, b, body = s[1][1], s[2], s[3], s[4], s[5]
        head, next_, end = self.label(), self.label(), self.label()
        full = way == 'range' and b == ('c', 256)
        self.s_set(('=', s[1], a))
        if way == 'range' and not full and not (a[0] == b[0] == 'c' and a[1] < b[1]):
            self.branch(('<', s[1], b), end, False)
        if way == 'down' and not (a[0] == 'c' and b[0] == 'c' and a[1] >= b[1]) and b != ('c', 0):
            self.branch(('<', s[1], b), end, True)
        self.put(head, head=True)
        self.loop.append((end, next_))
        self.block(body)
        self.loop.pop()
        self.end_of(s)
        self.put(next_)
        if self.st is None:
            return self.put(end)
        if way == 'range':
            self.s_set(('=', s[1], ('+', s[1], ('c', 1))))
            self.branch(('!=', s[1], ('c', 0) if full else b), head, True)
        elif b == ('c', 1):
            self.s_set(('=', s[1], ('-', s[1], ('c', 1))))
            self.branch(('!=', s[1], ('c', 0)), head, True)
        elif b == ('c', 0) and a[0] == 'c' and a[1] <= 128:
            self.s_set(('=', s[1], ('-', s[1], ('c', 1))))
            self.branch(('<', s[1], ('c', 128)), head, True)
        else:
            self.branch(('==', s[1], b), end, True)
            self.s_set(('=', s[1], ('-', s[1], ('c', 1))))
            self.sync()
            self.jump('jmp', head)
        self.put(end)

    def end_of(self, s):
        if self.st is not None:
            self.hold(self.at[id(s)][1], self.st)
        else:
            self.hold(self.at[id(s)][1])

    def s_break(self, s):
        self.sync()
        self.jump('jmp', self.loop[-1][0])

    def s_continue(self, s):
        self.sync()
        self.jump('jmp', self.loop[-1][1])

    def s_return(self, s):
        e = s[1]
        if self.st is None:
            return
        if e is None:
            return self.ret()
        if self.p.ret == 'bool':
            up = self.u.sense(self.p)
            if e[0] == 'c':
                want = int(bool(e[1]) == up)
                if self.st['c'] != want:
                    self.emit('sec' if want else 'clc')
                return self.ret()
            if e[0] in ('<', '>=') and self.simple(e[2]) and not wide(e[1]) and not wide(e[2]) and (e[0] == '>=') == up:
                self.value(e[1])
                self.emit('cmp', *self.operand(e[2]))
                return self.ret()
            t = self.label()
            self.branch(e, t, True)
            self.s_return((None, ('c', 0)))
            self.put(t)
            return self.s_return((None, ('c', 1)))
        if self.p.ret == 'word':
            if e[0] == 'call' and e[1].ret == 'word':
                self.call(e)
                return self.ret()
            q = self.parts(self.word(e))
            self.free('x')
            self.to('x', q[1])
            self.pin.add('x')
            self.value(q[0])
            self.pin.discard('x')
            return self.ret()
        self.value(e)
        if self.p.name in self.u.tested and self.st['f'] != (key(e) or 0):
            self.emit('cmp', 'imm', 0)
        self.ret()

    def s_print(self, s):
        self.text('msg', s[1])
        for r in 'axy' if self.u.own else 'ax':
            self.st[r] = set()
            if r in self.held:
                self.st['ok'][r] = False
        self.st['f'] = self.st['c'] = None

    def s_fail(self, s):
        self.text('fail', s[1], 'jmp')
        self.st = None

    def text(self, what, n, op='jsr'):
        self.u.need.add(what)
        for r in ('x', 'y') if self.u.own else ('x',):
            if r in self.held and op == 'jsr':
                self.save(r)
        if self.m.much:                         # (its address in A and X)
            for r in 'ax':
                self.emit('ld' + r, 'imm', '<>'[r == 'x'] + '(clay_text+%d)' % n)
        else:
            self.emit('ldx', 'imm', n)
        self.emit(op, 'to', 'clay_' + what)
        self.st and self.st.update(x=set())


# --- after it
def size(i, near=()):
    op, mode, arg = i
    if op == 'label':
        return 0
    if mode in ('', 'a'):
        return 1
    if mode in ('imm', 'ind', 'rel'):
        return 2
    if mode == 'to':
        return 3
    s = str(arg).split('+')[0].split('-')[0]
    return 2 if s in near and mode != 'mem,y' else 3


def cycles(i, near=()):
    op, mode, arg = i
    if op == 'label':
        return 0
    if op in ('jsr', 'rts'):
        return 6
    if mode in ('', 'a', 'imm'):
        return 2
    if mode in ('rel', 'to'):
        return 3
    return 5 if mode == 'ind' else 6 if op in ('inc', 'dec', 'asl', 'rol') else size(i, near) + 1


def tidy(code):
    """jumps to jumps, to the next line, over a jump; JSR and RTS; what is never reached"""
    while True:
        was = [list(i) for i in code]
        at = {i[2]: n for n, i in enumerate(code) if i[0] == 'label'}

        def goes(l):
            for _ in range(20):
                n = at.get(l)
                if n is None:
                    return l, None
                while n < len(code) and code[n][0] == 'label':
                    n += 1
                if n < len(code) and code[n][0] == 'jmp':
                    l = code[n][2]
                    continue
                return l, code[n] if n < len(code) else None
            return l, None
        out, dead = [], False
        for n, i in enumerate(code):
            if i[0] == 'label':
                dead = False
            if dead:
                continue
            if i[1] in ('to', 'rel') and i[2] in at:
                l, to = goes(i[2])
                if l in at or i[0] == 'jmp':
                    i = [i[0], i[1], l]
                if i[0] == 'jmp' and to and to[0] == 'rts' and l in at:
                    i = ['rts', '', '']
            nxt = [j for j in code[n + 1:n + 8]]
            lab = [j[2] for j in itertools.takewhile(lambda j: j[0] == 'label', nxt)]
            if i[0] in ('jmp',) or i[0] in BRANCH:
                if i[2] in lab:
                    continue
            if i[0] in BRANCH and not i[2].startswith('F') and len(nxt) > 1 and nxt[0][0] == 'jmp' and nxt[1][0] == 'label' and nxt[1][2] == i[2] and nxt[0][2] in at:
                out.append([BRANCH[i[0]], 'rel', nxt[0][2]])
                code[n + 1] = ['nop!', '', '']
                continue
            if i[0] == 'nop!':
                continue
            if i[0] == 'rts' and out and out[-1][0] == 'jsr':
                out[-1] = ['jmp', 'to', out[-1][2]]
                dead = True
                continue
            out.append(i)
            if i[0] in ('jmp', 'rts'):
                dead = True
        used = {i[2] for i in out if i[1] in ('to', 'rel')}
        code = [i for i in out if i[0] != 'label' or i[2] in used or not re.match(r'L\d', i[2])]
        if code == was:
            return code


def merge_ends(code, near):
    """equal ends before the same way out: once"""
    n = 0
    while True:
        ends = [k for k, i in enumerate(code) if i[0] in ('jmp', 'rts')]
        best = None
        alike = {}
        for k in ends:
            alike.setdefault(tuple(map(tuple, code[max(0, k - 1):k + 1])), []).append(k)
        for p, q in ((p, q) for g in alike.values() for p in g for q in g):
                if p == q:
                    continue
                i, j, s = p, q, 0
                while i >= 0 and j >= 0 and code[i] == code[j] and code[i][0] != 'label' and i != q and j != p:
                    s += size(code[i], near)
                    i, j = i - 1, j - 1
                if s > 3 and (best is None or s > best[0]):
                    best = (s, i + 1, p, j + 1)
        if not best:
            return code
        n += 1
        l = 'M%d' % n
        s, i, e, j = best
        while l in (x[2] for x in code if x[0] == 'label'):
            n += 1
            l = 'M%d' % n
        code = code[:]
        cut = [['jmp', 'to', l]]
        if j > i:
            code = code[:i] + cut + code[e + 1:j] + [['label', '', l]] + code[j:]
        else:
            code = code[:j] + [['label', '', l]] + code[j:i] + cut + code[e + 1:]


def drop_dead(code, keep):
    """stores to places nobody reads"""
    while True:
        read = {str(i[2]).split('+')[0].split('-')[0] for i in code if i[1].startswith('ind') or i[1].startswith('mem') and i[0] not in ('sta', 'stx', 'sty')}
        out = [i for i in code if not (i[0] in ('sta', 'stx', 'sty') and i[1] == 'mem' and i[2].split('+')[0] in keep and i[2].split('+')[0] not in read)]
        if len(out) == len(code):
            return code
        code = out


def shorten(code, near):
    """JMP to a branch where a flag is known to be so"""
    pos, p = {}, 0
    for i in code:
        if i[0] == 'label':
            pos[i[2]] = p
        p += size(i, near)
    p = 0
    for n, i in enumerate(code):
        here = p
        p += size(i, near)
        if i[0] == 'jmp' and i[2] in pos and -120 < pos[i[2]] - here < 120 and n:
            q = code[n - 1]
            op = None
            if q[0] in ('ldx', 'ldy', 'lda') and q[1] == 'imm' and isinstance(q[2], int):
                op = 'beq' if q[2] == 0 else 'bne'
            elif q[0] in ('inx', 'iny'):
                op = 'bne'                      # (+= 1 does not wrap: the language says so)
            elif q[0] in ('clc',):
                op = 'bcc'
            elif q[0] in ('sec',):
                op = 'bcs'
            elif q[0] in BRANCH:
                op = BRANCH[q[0]]
            if op:
                code[n] = [op, 'rel', i[2]]
    return code


def data(s):
    """a text for .byte: what is not a letter or sign as a number"""
    q = re.findall(r'[ !#-:<-~]+|.', s, re.S)
    return ', '.join('"%s"' % x if len(x) > 1 or ' ' <= x <= '~' and x != '"' else str(ord(x)) for x in q)


def relax(code, near):
    """a branch that does not reach: turned round, over a JMP"""
    n = 0
    while True:
        pos, p = {}, 0
        for i in code:
            if i[0] == 'label':
                pos[i[2]] = p
            p += size(i, near)
        p = 0
        for k, i in enumerate(code):
            p += size(i, near)
            if i[1] == 'rel' and i[2] in pos and not -124 <= pos[i[2]] - p <= 123:
                n += 1
                code = code[:k] + [[BRANCH[i[0]], 'rel', 'F%d' % n], ['jmp', 'to', i[2]], ['label', '', 'F%d' % n]] + code[k + 1:]
                break
        else:
            return code


def text(i):
    op, mode, arg = i
    if op == 'label':
        return arg + ':'
    a = {'': '', 'a': 'a', 'imm': '#%s' % arg, 'mem': '%s' % arg, 'mem,x': '%s,x' % arg, 'mem,y': '%s,y' % arg,
         'ind': '(%s),y' % arg, 'rel': '%s' % arg, 'to': '%s' % arg}[mode]
    return '        %s %s' % (op, a) if a else '        ' + op


class Unit:
    """a module to assembler"""

    def __init__(self, m, main='start'):
        self.m, self.main = m, main
        self.need, self.temps = set(), {}
        self.own = m.much or 'OWN_TEXT' in m.consts             # (clay_msg, clay_fail: the program's own)
        self.chosen, self.senses = {}, {}
        self.code = {}
        order, seen = [], set()

        def visit(n):
            if n in seen:
                return
            seen.add(n)
            for c in sorted(m.procs[n].calls):
                visit(c)
            order.append(n)
        for q in [main] * (main in m.procs) + [p.name for p in m.procs.values() if p.outside]:
            visit(q)
        self.order = order
        self.near = set()
        self.tested, count = set(), {}

        def seek(e):
            if isinstance(e, (tuple, list)):
                if len(e) == 3 and isinstance(e[0], str) and e[0] in ('==', '!=') and e[2] == ('c', 0) and e[1][0] == 'call' and e[1][1].code is None:
                    count[e[1][1].name] = count.get(e[1][1].name, 0) + 1
                for x in e:
                    seek(x)
        for n in order:
            seek(m.procs[n].body)
        self.tested = {n for n, c in count.items() if c > 1 and not m.procs[n].entry}
        self.fast = {v.sym for v in list(m.vars.values()) if self.may_be_fast(v)}
        self.choose()

    @staticmethod
    def may_be_fast(v):
        return v.at is None and v.kind != 'array' and v.data is None

    def temp(self, p, n, wide=False):
        k = '_%s%d' % ('tw'[wide], n)
        if k not in p.locals:
            from .front import Var
            p.locals[k] = Var(k, 'word' if wide else 'byte', 2 if wide else 1, owner=p.name)
            self.fast.add(p.locals[k].sym)
        return p.locals[k]

    def passed_by(self, p, place):
        if p.code is not None:
            return [r if r in ('a', 'x', 'y') else None for r in p.regs] + [None] * (len(p.params) - len(p.regs))
        out, a = [], False
        for v in p.params:
            if v in place:
                out.append(place[v])
            elif not v.wide and not a and self.uses_a(p):
                out.append('a')
                a = True
            else:
                out.append(None)
        return out

    def uses_a(self, p):
        return True

    def passed(self, p):
        return self.passed_by(p, self.chosen.get(p.name, {}))

    def sense(self, p):
        return self.senses.get(p.name, True)

    def spoiled(self, p):
        if p.code is not None:
            return p.spoils
        return self.spoil[p.name]

    def spans(self, p):
        if not hasattr(p, 'spans'):
            p.spans = spans(p)
        return p.spans

    def never(self, p):
        """does it never come back?"""
        b = p.body
        return p.code is None and bool(b) and (b[-1][0] == 'fail' and not any(s[0] in ('if', 'while', 'for', 'return') for s in b))

    def cost(self, p, code):
        near = self.fast | self.near
        s = sum(size(i, near) for i in code)
        depth, c, tops = 0, 0, {}
        for n, i in enumerate(code):
            if i[0] == 'label':
                tops[i[2]] = n
        weight = [1] * len(code)
        for n, i in enumerate(code):
            if i[2] in tops and i[1] in ('rel', 'to') and tops[i[2]] < n:
                for k in range(tops[i[2]], n + 1):
                    weight[k] = min(weight[k] * 10, 1000)
        c = sum(cycles(i, near) * w for i, w in zip(code, weight))
        return (c, s) if getattr(p, 'hot', False) else (s, c)

    def choose(self):
        """the variables in X and Y, a procedure at a time, those called first"""
        self.spoil = {}
        for n in self.order:
            p = self.m.procs[n]
            if p.code is not None:
                continue
            for v in p.locals.values():
                if v.kind != 'array':
                    self.fast.add(v.sym)
            c = [v for v in p.locals.values() if v.kind == 'byte' and not v.name.startswith('_')]
            best = None

            def attempt(place, sense):
                nonlocal best
                self.senses[n] = sense
                need = set(self.need)
                try:
                    g = Gen(self, p, place)
                except NoWay:
                    self.need = need
                    return False
                code = drop_dead(tidy(g.out), {v.sym for v in p.locals.values()})
                k = self.cost(p, code)
                if best is None or k < best[0]:
                    best = (k, place, sense, code)
                    return True
                return False
            self.careful = False
            for sense in ((True, False) if p.ret == 'bool' and not p.entry else (True,)):
                if not attempt({}, sense) and best is None:
                    self.careful = True         # (arguments by way of memory)
                    attempt({}, sense)
                for v, w in itertools.combinations(c, 2):       # (a start: two at once)
                    attempt({v: 'x', w: 'y'}, sense)
                    attempt({v: 'y', w: 'x'}, sense)
                    attempt({v: 'x', w: 'x'}, sense)
                    attempt({v: 'y', w: 'y'}, sense)
                better = True
                while better:
                    better = False
                    now = dict(best[1]) if best else {}
                    for v in c:
                        for r in (None, 'x', 'y'):
                            q = {a: b for a, b in now.items() if a is not v}
                            if r:
                                q[v] = r
                            better |= attempt(q, sense)
            if best is None:
                raise ClayError('%s: %s: no way found to put its variables into registers (too many indexes at once)' % (self.m.name, n))
            _, self.chosen[n], self.senses[n], self.code[n] = best
            sp = set()
            for i in self.code[n]:
                if i[0] in ('jsr', 'jmp') and i[1] == 'to':
                    q = [z for z in self.m.procs.values() if z.sym == i[2]]
                    if q:
                        sp |= self.spoiled(q[0])
                    elif i[2] == 'clay_msg':
                        sp |= set('axy' if self.own else 'ax')
                elif i[0][:2] in ('ld', 'in', 'de', 'ta') and i[0][-1] in 'xy':
                    sp.add(i[0][-1])
                elif i[0] not in ('sta', 'stx', 'sty', 'cmp', 'cpx', 'cpy', 'bit', 'label', 'rts', 'clc', 'sec') and i[0] not in BRANCH:
                    sp.add('a')
            for v in p.all_touch:
                if v.reg:
                    sp.discard(v.reg)
            self.spoil[n] = sp

    RUNTIME = {
        'msg': [['label', '', 'clay_msg'], ['lda', 'mem,x', 'clay_text'], ['beq', 'rel', 'Lq1'], ['jsr', 'to', 'CHROUT'],
                ['inx', '', ''], ['bne', 'rel', 'clay_msg'], ['label', '', 'Lq1'], ['rts', '', '']],
        'fail': [['label', '', 'clay_fail'], ['jsr', 'to', 'clay_msg'], ['ldx', 'mem', 'clay_sp'], ['txs', '', ''],
                 ['lda', 'imm', 13], ['jmp', 'to', 'CHROUT']],
    }

    def program(self):
        """all of it, one list; then what is common"""
        code = []
        if 'fail' in self.need and not self.own:
            self.need.add('msg')
            code += [['label', '', 'clay_start'], ['tsx', '', ''], ['stx', 'mem', 'clay_sp']]
        once = {}
        for n in self.order:
            for i in self.code.get(n, []):
                if i[0] in ('jsr', 'jmp') and str(i[2]).startswith('p_'):
                    once[i[2]] = once.get(i[2], 0) + 1
        left = [n for n in reversed(self.order) if n in self.code]
        done = set()

        def lay(n):
            """a procedure, and after a JMP the one it goes to"""
            if n in done:
                return
            done.add(n)
            code.append(['label', '', self.m.procs[n].sym])
            code.extend(self.code[n])
            last = self.code[n][-1]
            if last[0] == 'jmp' and str(last[2]).startswith('p_') and last[2][2:] in self.code and last[2][2:] not in done:
                lay(last[2][2:])
        for n in left:
            lay(n)
        for r in ('fail', 'msg'):
            if r in self.need and not self.own:
                code += self.RUNTIME[r]
        near = self.fast | self.near
        loc = {v.sym for n in self.order for v in self.m.procs[n].locals.values()}
        for n in self.order:                    # (what an @asm names is read)
            c = self.m.procs[n].code or ''
            loc = {v for v in loc if not re.search(r'\b%s\b' % v, c)}
        while True:
            was = len(code)
            code = drop_dead(tidy(code), loc)
            code = merge_ends(code, near)
            code = tidy(code)
            if len(code) >= was:
                break
        return code

    def places(self, code):
        """a place for each variable: those never active together share"""
        used = {}
        for i in code:
            if i[1].startswith(('mem', 'ind')):
                s = str(i[2]).split('+')[0].split('-')[0]
                used[s] = used.get(s, 0) + 1
            elif i[1] == 'imm' and str(i[2])[:1] in '<>':
                used[i[2][1:]] = used.get(i[2][1:], 0) + 1
        vs = [v for v in self.m.vars.values() if v.at is None and v.data is None and v.sym in used]
        lo = [(v, n) for n in self.order for v in self.m.procs[n].locals.values() if v.sym in used]
        with_ = {n: self.m.procs[n].below for n in self.order}
        out, zp, taken = {}, list(self.m.zp), {}

        def clash(a, b):
            return a is None or b is None or a == b or a in with_[b] or b in with_[a]
        for v, n in sorted([(v, None) for v in vs] + lo, key=lambda t: (t[0].kind != 'ptr', -used[t[0].sym])):
            if v.kind == 'array':
                continue
            for z in zp:
                cells = [z + k for k in range(v.size)]
                if all(c in zp and not any(clash(n, o) for o in taken.get(c, [])) for c in cells):
                    for c in cells:
                        taken.setdefault(c, []).append(n)
                    out[v.sym] = '$%02X' % z
                    break
            else:
                if v.kind == 'ptr':
                    raise ClayError('no room in the zero page for ' + v.name)
        rest = [(v.sym, v.size) for v, n in [(v, None) for v in vs] + lo if v.sym not in out]
        return out, rest

    def asm(self):
        code = self.program()
        out, rest = self.places(code)
        near = set(out)
        code = relax(shorten(code, near), near)
        t = ['; made by tools/clay.py from %s: not to be changed here' % self.m.name]
        t += ['%s = %s' % (a, b) for a, b in sorted(out.items(), key=lambda x: x[1])]
        t += ['%s = $%04X' % (v.sym, v.at) for v in self.m.vars.values() if isinstance(v.at, int)]
        t += ['', '        .segment "CODE"', '']
        t += [text(i) for i in code]
        for n in self.order:
            p = self.m.procs[n]
            if p.code:
                t += [p.sym + ':'] + ['        ' + l.strip() for l in p.code.strip().split('\n')]
                if not p.code.strip().split('\n')[-1].strip().startswith(('jmp', 'rts')):
                    t.append('        rts')
        t += ['', '        .segment "RODATA"']
        if self.m.texts:
            t.append('clay_text:')
            t += ['        .byte %s, 0' % data(s) for s in self.m.texts]
        for v in self.m.vars.values():
            if v.data is not None:
                t.append('%s: .byte %s' % (v.sym, ', '.join(map(str, v.data))))
        t += ['', '        .segment "BSS"']
        t += ['%s: .res %d' % r for r in rest]
        if 'fail' in self.need and not self.own:
            t.append('clay_sp: .res 1')
        return '\n'.join(t) + '\n'
