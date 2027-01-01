#!/usr/bin/env python3
"""RUN64 PROLOG in the simulator (ptest.py). python3 tests.py [PART ...]:
terms solving sums fuzz heap errors editor directives examples (all when none
is given). terms, solving, sums and fuzz compare with model.py, a small PROLOG in
Python; each also with a collection forced wherever one may come."""
import sys, os, random, re
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
from ptest import *
import model
fails = count = skipped = 0


def check(name, cond, info=''):
    global fails, count
    count += 1
    if not cond:
        fails += 1
        print('FAIL %s: %s' % (name, info))


def always(c):
    """before=: a collection wherever there may be one"""
    a, g = SYM['p_room'], SYM['p_collect']
    first = bytes(c.mem[a:a + 3])
    assert first[0] == 0xA5 and first[2] == 0x18, first         # LDA zp, CLC
    c.mem[0xC800:0xC809] = bytes([0x20, g & 255, g >> 8]) + first + bytes([0x4C, a + 3 & 255, a + 3 >> 8])
    c.mem[a:a + 3] = bytes([0x4C, 0x00, 0xC8])


def split(c, qs):
    """the text after each question"""
    t, out = '\n' + c.text.split('ready.\n', 1)[-1], []
    for q in qs + ['bye']:
        head, _, t = t.partition('\n' + q + '\n')
        out.append(head)
        t = '\n' + t
    return [model.names((x + '\n').replace('\n\nready.\n', '\n').strip('\n')) for x in out[1:]]


def same(g, x):
    """the text got is the model's, \\1 in the model's ending each write. A
    variable shows as its place in memory, which the next one has once a clause
    has failed: so two may be alike in different writes, never in one write or
    in the answer's lines; and one variable is alike everywhere"""
    gs, xs = g.split(' ;\n'), x.split(' ;\n')
    if len(gs) != len(xs):
        return False
    for a, b in zip(gs, xs):
        if re.sub(r'_\d+', '_', a) != re.sub(r'_\d+', '_', b.replace('\1', '')):
            return False
        va, to = iter(re.findall(r'_\d+', a)), {}
        for part in b.split('\1'):
            back = {}
            for v in re.findall(r'_\d+', part):
                n = next(va)
                if to.setdefault(v, n) != n or back.setdefault(n, v) != v:
                    return False
    return True


def compare(name, prog, qs, answers=5, limit=20000, **kw):
    """the same as the model says, without and with collections forced"""
    global skipped
    try:
        want = model.session(prog, qs, answers, limit)
    except (model.Limit, RecursionError):               # (a term inside itself, too)
        skipped += 1
        return
    for how, before in (('', None), (', collecting', always)):
        c = run(number(prog) + qs + ['bye'], answers=answers, before=before, **kw)
        check('%s%s: back' % (name, how), c.halt == 'returned', (c.halt, c.text[-400:]))
        for q, g, x in zip(qs, split(c, qs), want):
            g = re.sub(r'^(ONLY ONCE: \w+ IN \d+\n)+', '', g)
            # (an answer known to be the last ends with a full stop)
            if g.endswith('.') and not g.endswith('no.') and x.endswith(' ;\nno.'):
                x = x[:-len(' ;\nno.')] + '.'
            elif not x.endswith('no.') and x.replace('\1', '').split('\n')[-1][:1] != '?':
                x += '.'
            check('%s%s: %s' % (name, how, q), same(g, x), '\n--- got\n%s\n--- wanted\n%s\n--- program\n%s' % (g, x.replace('\1', ''), '\n'.join(prog)))


LISTS = ['app([], L, L).', 'app([X|A], B, [X|C]) :- app(A, B, C).', 'rev([], []).', 'rev([X|A], R) :- rev(A, B), app(B, [X], R).',
         'member(X, [X|_]).', 'member(X, [_|T]) :- member(X, T).', 'len([], 0).', 'len([_|T], N) :- len(T, M), N is M + 1.',
         'sel(X, [X|T], T).', 'sel(X, [Y|T], [Y|R]) :- sel(X, T, R).', 'perm([], []).', 'perm(L, [X|P]) :- sel(X, L, R), perm(R, P).',
         'max(X, Y, X) :- X >= Y, !.', 'max(_, Y, Y).', 'not_in(X, L) :- member(X, L), !, fail.', 'not_in(_, _).',
         'range(N, N, [N]) :- !.', 'range(A, N, [A|L]) :- A < N, B is A + 1, range(B, N, L).']


def t_same():
    """same() itself: what it lets pass and what not"""
    for g, x, want in [('f(_1)g(_1)', 'f(_1)\1g(_2)\1', True), ('f(_1)g(_2)', 'f(_1)\1g(_2)\1', True), ('f(_1)g(_2)', 'f(_1)\1g(_1)\1', False),
                       ('f(_1,_1)', 'f(_1,_2)\1', False), ('f(_1,_2)', 'f(_1,_1)\1', False), ('X = _1,\nY = _1.', 'X = _1,\nY = _2.', False),
                       ('f(_1)', 'g(_1)\1', False), ('yes ;\nyes.', 'yes.', False)]:
        check('same: %r %r' % (g, x), same(g, x) == want)


def t_terms():
    compare('terms', ['p(1).'], [
        'X = f(Y, "ab", - 3, 1-(2-3)).', 'X = [a, b|T], T = [c].', 'X = 1 + 2 * 3 - 4.', 'X = (1 + 2) * 3.', 'X = - (1).', 'X = -Y.',
        'X = (a, b, c).', 'X = (a :- b, c).', "X = 'Hello there'.", 'X = [].', 'X = [[]].', 'X = [1|2].', 'X = 1 - (-1).', 'X = a mod b mod c.',
        'X = a mod (b mod c).', 'X = 2 ^ 3 ^ 4.', 'X = (2 ^ 3) ^ 4.', 'X = f((a, b)).', 'X = [(a, b), c].', 'X = (a = b).', 'f(X, b) = f(a, Y).',
        'f(X, Y) = f(Y, a).', 'X = Y, Y = Z, Z = 3.', 'f(X) = g(X).', 'a = a.', 'a \\= b.', 'X \\= b.', 'f(X, 1) \\= f(2, Y).', 'f(X, 1) \\= f(2, 3).',
        'X == X.', 'X == Y.', 'X = Y, X == Y.', 'f(a, X) == f(a, X).', 'f(a) \\== f(b).', 'true, 1 == 1.', '_ = 3.', 'X = f(_, _).', 'X = f(_, Y, _), Y = 2.',
        'var(X).', 'X = 1, var(X).', 'nonvar(a).', 'atom(a).', 'atom([]).', 'atom(1).', 'integer(1).', 'number(a).', 'X = !.', 'X = 32767, Y = -32768.',
        'X = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].', 'X = f(g(h(i(j(k(l(m))))))).', 'X = "".', 'X = b.', 'write([a|B]), nl.',
        "write('it''s'), write(' '), write(-5), nl, fail.", 'X = (a ; b -> c).', '[X, Y|Z] = [1, 2, 3, 4].', '[X, Y|Z] = [1].'])


def t_lists(k=None):
    qs = ['app([1, 2], [3], X).', 'app(X, Y, [1, 2]).', 'rev([1, 2, 3, 4, 5], X).', 'member(X, [a, b, c]).', 'member(b, [a, b, c]).',
                             'member(d, [a, b]).', 'len([a, b, c], N).', 'perm([1, 2, 3], P).', 'max(3, 4, M).', 'max(4, 3, M).', 'not_in(1, [1, 2]).',
                             'not_in(3, [1, 2]).', 'range(1, 12, L).', 'member(X, [1, 2, 3]), X > 1, !.', 'member(X, [1, 2]), member(Y, [a, b]).',
                             'app(X, [Y|_], [1, 2, 3]), Y > 1.', 'range(1, 9, L), rev(L, [X|_]).']
    for i in range(0, len(qs), 6) if k is None else [k * 6]:
        compare('lists', LISTS, qs[i:i + 6], answers=7)


def t_solving():
    compare('cuts', ['a(1). a(2). a(3).', 'b(X) :- a(X), !.', 'b(9).', 'c(X, Y) :- a(X), b(Y).', 'd(X) :- a(X), X > 1, !, true.', 'e(X) :- !, a(X).', 'e(7).',
                     'f(X) :- b(X).', 'f(X) :- a(X), !, fail.', 'f(5).', 'g(X) :- a(X), h(X).', 'h(X) :- X < 3, !.', 'h(3).'],
            ['b(X).', 'c(X, Y).', 'd(X).', 'e(X).', 'f(X).', 'g(X).', 'a(X), !, a(Y).', 'a(X), a(Y), X = Y.', 'a(X), b(X).'], answers=12)
    compare('keys', ['k(a, 1). k(b, 2). k(a, 3).', 'k(X, 4) :- X = c.', 'k(5, 5). k([], 6). k([_|_], 7). k(f(_), 8). k(f(_, _), 9). k(g(1), 10).'],
            ['k(a, X).', 'k(b, X).', 'k(c, X).', 'k(5, X).', 'k(6, X).', 'k([], X).', 'k([1], X).', 'k(f(1), X).', 'k(f(1, 2), X).', 'k(g(X), Y).', 'k(X, 9).', 'k(X, Y).'],
            answers=12)


def t_sums(k=None):
    for i in range(3) if k is None else [int(k)]:
        sums(i)


def sums(seed):
    rnd = random.Random(seed)

    def e(d):
        if d == 0 or rnd.random() < .2:
            n = rnd.choice([0, 1, 2, 3, 7, 10, 100, 255, 256, 1000, 32767, rnd.randrange(32768)])
            return '%d' % n if rnd.random() < .7 else '(-%d)' % n
        return '(%s %s %s)' % (e(d - 1), rnd.choice(['+', '-', '*', '//', 'mod', '/']), e(d - 1)) if rnd.random() < .9 else '(-(%s))' % e(d - 1)
    for i in range(4):
        compare('sums %d' % i, ['p.'], ['X is %s.' % e(rnd.choice([1, 1, 2, 3])) for _ in range(25)])
    compare('compare', ['p.'], ['true, %d %s %d.' % (rnd.choice([-32768, -1, 0, 1, 5, 32767]), rnd.choice(['<', '>', '=<', '>=', '=:=', '=\\=']),
                                             rnd.choice([-32768, -1, 0, 1, 5, 32767])) for _ in range(20)])


def t_fuzz(n=60, seed=1):
    for i in range(n):
        rnd = random.Random(seed * 1000 + i)
        preds = [('p%d' % k, rnd.randrange(4)) for k in range(rnd.randrange(2, 6))]

        def term(vs, d=2):
            r = rnd.random()
            if r < .35 and vs:
                return rnd.choice(vs)
            if r < .55 or d == 0:
                return rnd.choice(['a', 'b', 'c', '[]'])
            if r < .7:
                return str(rnd.randrange(-3, 4))
            if r < .85:
                return '[%s%s]' % (', '.join(term(vs, d - 1) for _ in range(rnd.randrange(1, 4))), rnd.choice(['', '', '|' + term(vs, d - 1)]))
            return '%s(%s)' % (rnd.choice('fg'), ', '.join(term(vs, d - 1) for _ in range(rnd.randrange(1, 4))))

        def call(k, vs):
            f, a = preds[k]
            return f + ('(%s)' % ', '.join(term(vs) for _ in range(a)) if a else '')

        def goals(k, vs):
            out = []
            for _ in range(rnd.choice([1, 1, 2, 2, 3])):
                r = rnd.random()
                if r < .6 and k > 0:            # only later ones call earlier ones: it ends
                    out.append(call(rnd.randrange(k), vs))
                elif r < .75:
                    out.append('%s %s %s' % (term(vs), rnd.choice(['=', '=', '\\=', '==', '\\==']), term(vs)))
                elif r < .85:
                    out.append('!')
                else:
                    out.append('%s(%s)' % (rnd.choice(['var', 'nonvar', 'atom', 'integer', 'write']), term(vs)))
            return ', '.join(out)
        prog = []
        for k in range(len(preds)):
            for _ in range(rnd.randrange(1, 5)):
                vs = rnd.sample(['X', 'Y', 'Z', '_'], rnd.randrange(4))
                h = call(k, vs)
                prog.append(h + ('.' if rnd.random() < .5 or k == 0 and rnd.random() < .7 else ' :- %s.' % goals(k, vs)))
        prog = [x for x in prog if len(x) < 74]
        have = {re.match(r'\w+', x)[0] for x in prog}
        prog += ['%s%s.' % (f, '(%s)' % ', '.join('_' * a) if a else '') for f, a in preds if f not in have]
        prog.sort(key=lambda x: x[:2])
        qs = [goals(len(preds), ['X', 'Y', 'Z', '_']) + '.' for _ in range(9)]
        qs = ['true, ' + q if q[0].isdigit() else q for q in qs]       # (a digit first: a program's line)
        compare('fuzz %d' % i, prog, [q for q in qs if len(q) < 78][:6], answers=rnd.choice([2, 9]), limit=1500)


HEAP = [('count(0, 1500).', r'yes\.', 'counts to 1500 in little room'), ('nrev(3).', r'yes\.', 'reverses 30 items 3 times'),
        ('range(1, 300, L), len(L, N), L = [_, X|_], N > X, fail.', r'no\.', 'a list of 300'), ('len(L, 1), !.', r'L = \[_1\]\.', 'one of any length'),
        ('app(L, M, N), fail.', r'\?(OUT OF MEMORY|TOO MANY CHOICES)( IN \d+)?(\n\nready\.)?', 'without an end: memory, or choices, run out')]


def t_heap(k=None):
    prog = number(['count(N, N) :- !.', 'count(A, N) :- B is A + 1, count(B, N).'] + LISTS + ['nrev(0) :- !.', 'nrev(N) :- range(1, 30, L), rev(L, _), M is N - 1, nrev(M).'])
    for q, want, what in HEAP if k is None else [HEAP[k]]:
        c = run(prog + [q, 'app([], [a], X).', 'bye'], answers=5, steps=400_000_000)
        r = split(c, [q, 'app([], [a], X).'])
        check(what, re.fullmatch(want, r[0]), r[0])
        check('  and the next question answers', r[1].endswith('X = [a].'), r[1])
        check('  back', c.halt == 'returned', (c.halt, c.text[-300:]))
        print('  %s: %d steps, %d collections' % (what, c.steps, w(c, 'v_GCS')))


def t_errors():
    for prog, q, want in (
            (['p(X) :- q(X).'], 'p(1).', '?NO SUCH RULE: q/1 IN 10'), (['p(1).', 'p(X) :- r.'], 'p(3).', 'ONLY ONCE: X IN 20\n?NO SUCH RULE: r/0 IN 20'),
            ([], 'foo.', '?NO SUCH RULE: foo/0'), ([], 'X is Y + 1.', '?A VARIABLE WITHOUT A VALUE'), ([], 'X is a.', '?NOT A NUMBER'),
            (['p(Y) :- X is Y, X > 1.'], 'p(a).', '?NOT A NUMBER IN 10'), ([], 'X is foo(1).', '?NOT A SUM: foo/1'), ([], 'X is 30000 + 30000.', '?NUMBER TOO BIG'),
            ([], 'X is 1 // 0.', '?DIVISION BY ZERO'), ([], 'X = 99999.', '?NUMBER TOO BIG'), ([], 'X = = 1.', '?SYNTAX'), ([], 'X = (1.', '?SYNTAX'),
            ([], 'X = "abc.', '?NO END OF TEXT'), (['p(1)', 'q(2).'], 'p(X).', '?SYNTAX IN 20'), (['write(X) :- p(X).'], 'nl.', '?BUILT IN: write/1 IN 10'),
            (['p(X, Y) :- q(X).', 'q(1).'], 'p(X, 2).', 'ONLY ONCE: Y IN 10\nX = 1.'), ([], 'X = 1, 3.', '?NOT A GOAL'), ([], 'X.', '?A VARIABLE AS A GOAL: NOT YET')):
        c = run(number(prog) + [q, 'X = ok.', 'bye'], answers=5)
        r = split(c, [q, 'X = ok.'])
        check('%s / %s' % (prog, q), r[0] == want, (r[0], want))
        check('  and on', r[1].endswith('X = ok.') or prog and r[1] == want, r[1])
        check('  back', c.halt == 'returned', c.halt)
    c = run(['10 loop :- loop.', '20 say :- write(x), say.', 'say.', 'X = 1.', 'bye'], answers=5, stopkey=400)
    check('STOP', '?STOPPED IN 20' in c.text and 'X = 1.\nX = 1.' in c.text, c.text[-200:])


def t_editor():
    d = Disk({})
    c = run(['10 p(1).', '20 p(2).', 'list', 'save"test"', 'new', 'p(X).', 'load"test"', 'list 20', 'p(X).', '20', 'p(X).', 'renum', 'run', 'dir', 'bye'], answers=5, disk=d)
    t = c.text
    check('LIST', 'list\n10 p(1).\n20 p(2).\n' in t, t)
    check('NEW', 'new\n' in t and '?NO SUCH RULE: p/1' in t, t)
    check('LOAD, LIST 20', 'list 20\n20 p(2).\n' in t, t)
    check('the program as it is now', 'X = 1 ;\nX = 2.' in t and t.count('X = 1.') == 1, t)
    check('saved as .PL', any(k.startswith(b'TEST') or petscii('test').encode('latin-1') in k for k in d.files), list(d.files))
    check('back', c.halt == 'returned', c.halt)


def t_keys():
    for k, back in ((0x41, [0x41]), (0xC1, [0xC1]), (13, []), (3, [])):
        c = run(['10 p(1). p(2).', 'p(X).', 'bye'], onkey=k, junk=False)
        check('key %d while an answer waits' % k, c.seen == back + [0x42, 0x43] and c.halt == 'returned' and 'X = 1.' in c.text, (c.seen, c.halt, c.text[-200:]))


def t_directives():
    c = run(['10 p(1).', '20 :- write(hello), nl.', '30 :- p(X), write(X), nl.', '40 :- p(2).', '50 q(new) :- p(1).', '60 main :- q(X), write(X), nl.', 'run', 'q(X).', 'bye'], answers=5)
    r = split(c, ['run', 'q(X).'])
    check('run', r[0].startswith('hello\n1\nNO: IN 40\nnew\nyes.') or r[0].lower().startswith('hello\n1\nno: in 40\nnew\nyes.'), r[0])
    check('then', r[1] == 'X = new.', r[1])
    c = run(['10 p(1).', '20 :- X is a + 1.', 'run', 'bye'])
    check('an error in a :- line: its line', '?NOT A NUMBER IN 20\n' in c.text, c.text[-200:])
    c = run(['10 p(1).', '30 q(X) :- Y is X + a.', '40 :- q(1).', 'run', 'bye'])
    check('in a rule a :- line calls: the rule\'s', '?NOT A NUMBER IN 30\n' in c.text, c.text[-200:])
    c = run(['10 p(1).', '20 :- p(1).', 'run', 'X is b + 1.', 'bye'])
    check('then at the prompt: no line', '?NOT A NUMBER\n' in c.text, c.text[-200:])
    c = run(['X = f(' + ','.join('1' * 32) + ').', 'bye'])
    check('32 parts', 'TERM TOO BIG' in c.text.upper(), c.text[-200:])


def t_examples():
    for f, q, want in (('family', ['aunt(A, nika).', 'ancestor(A, zoja).', 'sister(S, tine).'], ['A = eva', 'A = maja ;\nA = ana ;\nA = jan ;\nA = eva', 'S = eva']),
                       ('map', [], [])):
        prog = open(os.path.join(D, 'examples', f + '.pl')).read().rstrip('\n').split('\n')
        disk = {(f.upper() + '.PL').encode(): ('S', open(os.path.join(D, '..', 'disk', 'prolog', f + '.pl'), 'rb').read())}   # (as make_disks.py wrote it)
        check(f + ': lines fit', all(len(x) <= 74 for x in prog), max(prog, key=len))
        c = run(['load"' + f] + ['run'] + q + ['bye'], answers=5, steps=200_000_000, disk=disk)
        r = split(c, ['run'] + q)
        want_ = model.session(prog, ['main.'], 1)[0].replace('\1', '')
        check(f + ': run', r[0].startswith(want_.rstrip('.')), (r[0], want_))
        for g, x in zip(r[1:], want):
            check(f, g.startswith(x), (g, x))
        check(f + ': back', c.halt == 'returned', c.halt)


if __name__ == '__main__':
    parts = sys.argv[1:] or [k[2:] for k in list(globals()) if k.startswith('t_')]
    args = [p for p in parts if p.isdigit()]            # fuzz N SEED, sums N
    for p in parts:
        if p.isdigit():
            continue
        n = count
        globals()['t_' + p](*map(int, args))
        print('%-10s %d checks' % (p, count - n), flush=True)
    print('%d failed, %d skipped' % (fails, skipped))
    sys.exit(1 if fails else 0)
