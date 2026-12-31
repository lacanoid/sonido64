"""The program made smaller at build time (0.03; abuild.py calls it):
squeeze(text, consts, ops) takes the assembled-to-be text and gives its
lines back (Ins) with

- what nobody calls dropped (rt.asm's and editor.asm's parts are cut coarsely);
- sequences of instructions that come more than once kept once, as a
  routine (zq1, zq2 ... after the code), a JSR at each place;
- equal endings (up to an RTS or a JMP) kept once, a JMP to it elsewhere;
- "JSR x, RTS" made "JMP x", "Bcc past, JMP far, past:" one branch when
  near enough (branches()).

The source stays as it is written; build.asm shows the result. Straight
code only: no label or branch inside a sequence. Left alone: the lines
between ;@HOT and ;@COLD (inner loops, the allocator, the GC, the digits),
what works on the 6502's stack (but in an ending), text after a JSR
(TEXTAFTER), an instruction another one changes, one a .byte $2C skips,
and a sequence with a call that recurses inside (RECURSE: two bytes more
of the 6502's stack a level)."""
import re, heapq

STACKOPS = {'PHA', 'PLA', 'PHP', 'PLP', 'TSX', 'TXS', 'RTI', 'BRK'}
BRANCH = {'BCC': 'BCS', 'BCS': 'BCC', 'BEQ': 'BNE', 'BNE': 'BEQ', 'BMI': 'BPL', 'BPL': 'BMI', 'BVC': 'BVS', 'BVS': 'BVC'}
TEXTAFTER = {'rt_prs'}
RECURSE = {'eval', 'callh', 'apply', 'pexpr', 'pterm', 'punary', 'ppower', 'pprim', 'pargs', 'pv', 'pvn', 'pvsave',
           'pabs', 'mgoals', 'mgun', 'mgord', 'murest', 'tryrules', 'trysets', 'gcmp', 'equal', 'occurs', 'sortn', 'subh', 'sbj',
           'evbuf', 'evb2', 'frame0', 'wvar'}
MAXLEN = 24
LINE = re.compile(r'^(?:([A-Za-z_.][\w.]*):)?\s*(?:([A-Za-z]{3})(?:\s+(.*?))?)?\s*$')


class Ins:
    __slots__ = ('labels', 'mn', 'arg', 'raw', 'hot', 'stop')

    def __init__(self, mn=None, arg='', raw=None, hot=False):
        self.labels, self.mn, self.arg, self.raw, self.hot, self.stop = [], mn, arg, raw, hot, False

    def key(self):
        return self.mn + ' ' + self.arg if self.arg else self.mn


def strip(ln):
    q = False
    for i, ch in enumerate(ln):
        if ch == '"':
            q = not q
        elif ch == ';' and not q:
            return ln[:i].rstrip()
    return ln.rstrip()


def parse(text):
    items, labels, hot, skip = [], [], False, False
    for ln in text.split('\n'):
        if ln.startswith(';@HOT'):
            hot = True
        elif ln.startswith(';@COLD'):
            hot = False
        s = strip(ln)
        if not s.strip():
            continue
        m = LINE.match(s)
        if m and (m.group(2) is None or m.group(2).upper() in ALLMN) and '=' not in s.split("'")[0]:
            if m.group(1):
                labels.append(m.group(1))
            if m.group(2):
                it = Ins(m.group(2).upper(), re.sub(r'\s+(?=[^\']*$)', '', m.group(3) or ''), None, hot)
                it.labels, labels = labels, []
                it.stop = skip
                skip = False
                items.append(it)
            continue
        m = re.match(r'^([A-Za-z_.][\w.]*):\s*(.*)$', s)      # (a label on data)
        if m:
            labels.append(m.group(1))
            s = '        ' + m.group(2)
        it = Ins(raw=s)
        it.labels, labels = labels, []
        items.append(it)
        skip = bool(re.search(r'\.byte\s+\$2C$', s))
    if labels:
        it = Ins(raw='')
        it.labels = labels
        items.append(it)
    return items


ALLMN = set()


def unparse(items):
    out = []
    for it in items:
        for l in it.labels:
            out.append(l + ':')
        if it.mn:
            out.append('        ' + it.key())
        elif it.raw:
            out.append(it.raw)
    return '\n'.join(out) + '\n'


def unused(items, keep):
    """routines, tables and variables nobody names dropped (a label's lines up
    to the next label named, when nothing runs into it): the bytes' lines"""
    n = 0
    while True:
        use = dict.fromkeys(keep, 1)
        for it in items:
            for w in set(re.findall(r'[A-Za-z_]\w*', it.arg if it.mn else strip(it.raw or ''))):
                use[w] = use.get(w, 0) + 1
        out, gone, last = [], False, True
        for it in items:
            code = it.mn or (it.raw and it.raw.strip() and not re.match(r'\s*(\w+\s*=|\.(bss|org))', it.raw))
            if it.labels:
                if any(l in use for l in it.labels):
                    gone = False
                elif last:
                    gone = True
            if gone and code and not (it.raw and '.align' in it.raw):
                n += 1
                continue
            out.append(it)
            if code:
                last = it.mn in ('JMP', 'RTS', 'RTI') or not it.mn
        if len(out) == len(items):
            return n
        items[:] = out


def moves(items):
    """LDA a, STA b, LDA a+1, STA b+1 (a word moved) as one JSR w_a_b
    before the sequences are looked for; what stays single is put back"""
    n = 0
    for i in range(len(items) - 3):
        w = items[i:i + 4]
        if [x.mn for x in w] != ['LDA', 'STA', 'LDA', 'STA'] or any(x.hot or x.stop for x in w) or any(x.labels for x in w[1:]):
            continue
        a, b = w[0].arg, w[1].arg
        if not re.match(r'\w+$', a) or not re.match(r'\w+$', b) or w[2].arg != a + '+1' or w[3].arg != b + '+1':
            continue
        w[0].mn, w[0].arg = 'JSR', 'w_%s.%s' % (a, b)
        for x in w[1:]:
            x.mn = 'NONE'
        n += 1
    items[:] = [it for it in items if it.mn != 'NONE']


def unmoves(items):
    """the word moves' routines made, a move met once put back in place"""
    out, use, first = [], {}, {}
    for it in items:
        if it.mn in ('JSR', 'JMP') and it.arg.startswith('w_'):
            use[it.arg] = use.get(it.arg, 0) + 1
    for k, it in enumerate(items):
        if it.mn in ('JSR', 'JMP') and it.arg.startswith('w_'):
            a, b = it.arg[2:].split('.')
            seq = [Ins('LDA', a), Ins('STA', b), Ins('LDA', a + '+1'), Ins('STA', b + '+1')]
            if use[it.arg] == 1 or (it.mn == 'JMP' and it.arg not in first):
                seq[0].labels = it.labels
                if it.mn == 'JMP':
                    seq.append(Ins('RTS'))
                    first[it.arg] = seq[0].labels = seq[0].labels + [it.arg]
                out += seq
                continue
        out.append(it)
    at = next((i for i, it in enumerate(out) if it.raw and it.raw.strip() == '.bss'), len(out))
    more = []
    for m, u in use.items():
        if u > 1 and m not in first:
            a, b = m[2:].split('.')
            seq = [Ins('LDA', a), Ins('STA', b), Ins('LDA', a + '+1'), Ins('STA', b + '+1'), Ins('RTS')]
            seq[0].labels = [m]
            more += seq
    out[at:at] = more
    return out


def squeeze(text, consts, ops, minuse=3, keep=''):
    """consts: the names' values (for the zero page ones); ops: asm6502's;
    keep: text apart that names some of its labels"""
    ALLMN.update(ops)
    items = parse(text)
    unused(items, set(re.findall(r'[A-Za-z_]\w*', keep)) | {'boot', 'kernend'})
    changed = set(re.findall(r'\b([A-Za-z_]\w*)\s*[+-]\s*[12]\b', '\n'.join(
        it.arg for it in items if it.mn and it.mn in ('STA', 'STX', 'STY', 'INC', 'DEC'))))
    for it in items:
        if it.mn and any(l in changed for l in it.labels):
            it.stop = True
    for a, b in zip(items, items[1:]):          # JSR x, RTS: JMP x
        if a.mn == 'JSR' and b.mn == 'RTS' and a.arg not in TEXTAFTER:
            a.mn = 'JMP'
            if not b.labels:
                b.mn = 'NONE'
    items = [it for it in items if it.mn != 'NONE']
    moves(items)

    def size(k):
        mn, _, a = k.partition(' ')
        if mn in BRANCH:
            return 2
        if not a:
            return 1
        if mn in ('JMP', 'JSR'):
            return 3
        if a[0] in '#(':
            return 2
        base = re.sub(r',[XYxy]$', '', a)
        if ',Y' in a.upper() and mn not in ('LDX', 'STX'):
            return 3
        try:
            v = eval(re.sub(r'\$([0-9A-Fa-f]+)', r'0x\1', re.sub(r'(?<![\w$])([A-Za-z_]\w*)', lambda m: str(consts.get(m.group(1), 0x1000)), base)))
        except Exception:
            v = 0x1000
        return 2 if v < 256 else 3
    SZ = {}

    def sz(k):
        if k not in SZ:
            SZ[k] = size(k)
        return SZ[k]
    n = 0
    bodies = []
    for rnd in range(4):
        keys = [it.key() if it.mn else None for it in items]

        def ok(it, tail):
            return it.mn and not it.stop and not it.hot and it.mn not in BRANCH and not (
                it.mn == 'JSR' and it.arg in TEXTAFTER) and (tail or it.mn not in STACKOPS)
        occ = {}
        N = len(items)
        for i in range(N):
            it = items[i]
            if not ok(it, True):
                continue
            plain = True
            for L in range(1, MAXLEN + 1):
                j = i + L - 1
                if j >= N:
                    break
                it = items[j]
                if not ok(it, True) or (L > 1 and it.labels):
                    break
                end = it.mn in ('RTS', 'JMP')
                if it.mn in STACKOPS:
                    plain = False
                if end:
                    if L > 1:
                        occ.setdefault(('T',) + tuple(keys[i:j + 1]), []).append(i)
                    break
                if L > 1 and items[j - 1].mn == 'JSR' and items[j - 1].arg in RECURSE:
                    plain = False
                if plain and L > 1:
                    occ.setdefault(('C',) + tuple(keys[i:j + 1]), []).append(i)
        dead = [False] * N

        def live(k, ps):
            L, r, last = len(k) - 1, [], -1
            for p in ps:
                if p > last and not any(dead[p:p + L]) and items[p].mn != 'NONE':
                    r.append(p)
                    last = p + L - 1
            return r

        def gain(k, c):
            b = sum(sz(x) for x in k[1:])
            if k[0] == 'T':
                return (c - 1) * (b - 3)
            if k[-1].startswith('JSR '):
                return c * (b - 3) - b
            return c * (b - 3) - b - 1
        heap = []
        for k, ps in occ.items():
            if len(ps) > 1:
                g = gain(k, len(ps))
                if g >= minuse:
                    heap.append((-g, k, ps))
        heapq.heapify(heap)
        did = 0
        while heap:
            g, k, ps = heapq.heappop(heap)
            ps = live(k, ps)
            if len(ps) < 2:
                continue
            g2 = gain(k, len(ps))
            if g2 < minuse:
                continue
            if g2 < -g:
                heapq.heappush(heap, (-g2, k, ps))
                continue
            n += 1
            did += 1
            L = len(k) - 1
            lab = 'zq%d' % n
            if k[0] == 'T':
                items[ps[-1]].labels.append(lab)
                for q in range(ps[-1], ps[-1] + L):
                    dead[q] = True
                ps = ps[:-1]
                new = ('JMP', lab)
            else:
                body = [Ins(*(x.split(' ', 1) if ' ' in x else (x, ''))) for x in k[1:]]
                body[0].labels = [lab]
                if body[-1].mn == 'JSR':
                    body[-1].mn = 'JMP'
                else:
                    body.append(Ins('RTS'))
                bodies.append(body)
                new = ('JSR', lab)
            for p in ps:
                items[p].mn, items[p].arg = new
                for q in range(p, p + L):
                    dead[q] = True
                    if q > p:
                        items[q].mn = 'NONE'
        items = [it for it in items if it.mn != 'NONE']
        if not did:
            break
        at = next((i for i, it in enumerate(items) if it.raw and it.raw.strip() == '.bss'), len(items))
        items[at:at] = [x for b in bodies for x in b]
        bodies = []
    return unmoves(items)


def candidates(items):
    """the "Bcc past, JMP far, past:" places, a label zbN on each -> {label: index}"""
    c = {}
    for i in range(len(items) - 2):
        a, b, p = items[i:i + 3]
        if a.mn in BRANCH and b.mn == 'JMP' and not b.labels and a.arg in p.labels and b.arg[0] != '(':
            l = next((x for x in a.labels if x.startswith('zb')), None)
            if not l:
                l = 'zb%d' % i
                a.labels.append(l)
            c[l] = i
    return c


def branches(items, addr):
    """those near enough (addr: the labels' addresses) made one branch the
    other way (all only get nearer): how many"""
    n = 0
    for l, i in candidates(items).items():
        a, b = items[i], items[i + 1]
        if l in addr and b.arg in addr and -120 < addr[b.arg] - addr[l] < 120:
            a.mn, a.arg = BRANCH[a.mn], b.arg
            b.mn = 'NONE'
            n += 1
    items[:] = [it for it in items if it.mn != 'NONE']
    return n
