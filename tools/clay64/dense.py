"""CLAY64's back end for cold procedures: byte code, and its interpreter.

One byte: 3 bits what, 5 bits which. A is the only register; the variables
(bytes) are in V, 32 at most, shared by procedures never active together. A
procedure is at most 256 bytes: Y is the place in it, a jump goes to a place.

    0 LD v    1 ST v    2 LDI 0-31    3 INC v    4 CALL p
    5 LDX v, array << 5 | offset      A = array[v + offset]
    6 the operations below            7 the branches below"""
from .front import CONDS, ClayError, Var, wide

LD, ST, LDI, INC, CALL, LDX, OP, BR = range(8)
OPS = ['ret', 'ldb', 'dec', 'ldk', 'stx', 'stk', 'shl', 'shr', 'msg', 'fail', 'nat',
       'addi', 'subi', 'andi', 'orai', 'eori', 'addv', 'subv', 'andv', 'orav', 'eorv']
BRS = ['jmp', 'jz', 'jnz', 'eqi', 'nei', 'lti', 'gei', 'eqv', 'nev', 'ltv', 'gev']
ALU = {'+': 'add', '-': 'sub', '&': 'and', '|': 'ora', '^': 'eor'}
NOT = {'==': '!=', '!=': '==', '<': '>=', '>=': '<'}
CMP = {'==': 'eq', '!=': 'ne', '<': 'lt', '>=': 'ge'}


class Proc:
    def __init__(self, u, p):
        self.u, self.p, self.out, self.acc = u, p, [], None
        self.n = self.tmp = 0
        self.loop, self.live = [], True
        if p.params:
            self.st(p.params[-1])
        self.block(p.body)
        if self.live:
            self.op('ret')

    # --- out: ('b', byte) ('v', class, Var) ('s', Var) ('ax', array, offset, Var or None) ('l', label) ('L', label)
    def b(self, *n):
        self.out += [('b', x & 255) for x in n]

    def op(self, name, *n):
        self.b(OP << 5 | OPS.index(name), *n)

    def label(self):
        self.n += 1
        return self.n

    def put(self, l):
        self.out.append(('L', l))
        self.acc, self.live = None, True

    def jump(self, name, l, *operand):
        self.out.append(('j', BR << 5 | BRS.index(name)))
        self.out += operand
        self.out.append(('l', l))
        if name == 'jmp':
            self.live = False

    def var(self, k, v):
        self.out.append(('v', k, v))

    @staticmethod
    def near(v):
        return v.at is None and v.kind == 'byte'

    def temp(self):
        self.tmp += 1
        k = '_d%d' % self.tmp
        if k not in self.p.locals:
            self.p.locals[k] = Var(k, 'byte', 1, owner=self.p.name)
        return self.p.locals[k]

    def st(self, v):
        if self.near(v):
            self.var(ST, v)
        else:
            self.op('stk')
            self.out.append(('ax', v, 0))
        self.acc = v

    @staticmethod
    def split(i):
        """(variable, 0-31) an index as LDX has it"""
        if i[0] == 'c' and 0 <= i[1] < 32:
            return None, i[1]
        if i[0] == 'v' and Proc.near(i[1]):
            return i[1], 0
        if i[0] == '+' and i[1][0] == 'v' and Proc.near(i[1][1]) and i[2][0] == 'c' and i[2][1] < 32:
            return i[1][1], i[2][1]
        return None

    def element(self, e, load, keep=None):
        """A = e, or e = A"""
        s = self.split(e[2])
        far = 0
        if s is None:                               # (the index worked out first)
            i = e[2]
            if i[0] == 'c':
                far, i = i[1] & ~31, ('c', i[1] & 31)
                return self.op('ldk' if load else 'stk') or self.out.append(('ax', e[1], i[1], far))
            if i[0] == '+' and i[2][0] == 'c' and i[2][1] < 32:
                off, i = i[2][1], i[1]
            else:
                off = 0
            t = self.temp()
            if not load:
                self.st(keep)
            self.val(i)
            self.st(t)
            if not load:
                self.ld(keep)
            s = (t, off)
        v, n = s
        if v is None:
            self.op('ldk' if load else 'stk')
            self.out.append(('ax', e[1], n))
        elif load:
            self.var(LDX, v)
            self.out.append(('ax', e[1], n))
        else:
            self.op('stx')
            self.out.append(('ax', e[1], n))
            self.out.append(('s', v))

    def ld(self, v):
        if self.acc is not v:
            if self.near(v):
                self.var(LD, v)
            else:
                self.op('ldk')
                self.out.append(('ax', v, 0))
            self.acc = v

    # --- values
    def simple(self, e):
        return e[0] == 'c' or e[0] == 'v' and self.near(e[1])

    def operand(self, e):
        return ('b', e[1] & 255) if e[0] == 'c' else ('s', e[1])

    def second(self, e):
        """b ready to be the second of two"""
        if self.simple(e):
            return e
        self.val(e)
        t = self.temp()
        self.st(t)
        return ('v', t)

    def val(self, e):
        if wide(e) and e[0] != 'c':
            raise ClayError('%s: cold code has bytes only' % self.p.name)
        k, acc = e[0], None
        if k == 'c':
            n = e[1] & 255
            if n < 32:
                self.b(LDI << 5 | n)
            else:
                self.op('ldb', n)
        elif k == 'v':
            return self.ld(e[1])
        elif k == 'e':
            self.element(e, True)
        elif k in ALU:
            a, b = e[1], e[2]
            if k != '-' and self.simple(a) and not self.simple(b) or k != '-' and b[0] == 'v' and self.acc is b[1]:
                a, b = b, a
            n = self.tmp
            b = self.second(b)
            self.val(a)
            self.op(ALU[k] + 'iv'[b[0] == 'v'])
            self.out.append(self.operand(b))
            self.tmp = n
        elif k in ('<<', '>>') and e[2][0] == 'c':
            self.val(e[1])
            for _ in range(e[2][1]):
                self.op('shl' if k == '<<' else 'shr')
        elif k == '*' and e[2][0] == 'c':
            n = self.tmp
            a = self.second(e[1]) if bin(e[2][1]).count('1') > 1 else e[1]
            self.val(a)
            for bit in bin(e[2][1])[3:]:
                self.op('shl')
                if bit == '1':
                    self.op('addv')
                    self.out.append(self.operand(a))
            self.tmp = n
        elif k == 'call':
            self.call(e)
        elif k in CONDS:
            t, end = self.label(), self.label()
            self.branch(e, t, True)
            self.val(('c', 0))
            self.jump('jmp', end)
            self.put(t)
            self.val(('c', 1))
            self.put(end)
        else:
            raise ClayError('%s: cold code has no %s' % (self.p.name, k))
        self.acc = acc

    @staticmethod
    def calls(e):
        return isinstance(e, (tuple, list)) and (len(e) > 0 and e[0] == 'call' or any(Proc.calls(x) for x in e))

    def call(self, e):
        p, args = e[1], list(e[2])
        n = self.tmp
        for i, a in enumerate(args):
            if len(args) > 1 and a[0] != 'c' and any(self.calls(x) for x in args[i:]):    # (they may use the same places)
                self.val(a)
                t = self.temp()
                self.st(t)
                args[i] = ('v', t)
        for v, a in zip(p.params[:-1], args):
            self.val(a)
            self.st(v)
        if args:
            self.val(args[-1])
        self.tmp = n
        if p.code is not None:
            self.op('nat', self.u.natives.setdefault(p.name, len(self.u.natives)) | (128 if p.ret == 'bool' else 0))
        else:
            self.out.append(('p', p.name))
        self.acc = None

    def branch(self, e, l, sense):
        k = e[0]
        if not self.live:
            return
        if k == 'c':
            if bool(e[1]) == sense:
                self.jump('jmp', l)
        elif k == 'not':
            self.branch(e[1], l, not sense)
        elif k in ('and', 'or'):
            if (k == 'or') == sense:
                self.branch(e[1], l, sense)
                self.branch(e[2], l, sense)
            else:
                n = self.label()
                self.branch(e[1], n, not sense)
                self.branch(e[2], l, sense)
                self.put(n)
        elif k in CMP:
            if e[2] == ('c', 0) and k in ('==', '!='):
                self.val(e[1])
                return self.jump('jz' if (k == '==') == sense else 'jnz', l)
            n = self.tmp
            b = self.second(e[2])
            self.val(e[1])
            self.tmp = n
            self.jump(CMP[k if sense else NOT[k]] + 'iv'[b[0] == 'v'], l, self.operand(b))
        else:
            self.val(e)
            self.jump('jnz' if sense else 'jz', l)

    # --- lines
    def block(self, body):
        for s in body:
            if not self.live:
                return
            k = s[0]
            if k == '=':
                self.set(s[1], s[2])
            elif k == 'do':
                self.val(s[1])
            elif k == 'if':
                end = self.label()
                if len(s[2]) == 1 and s[2][0][0] in ('break', 'continue') and not s[3]:
                    self.branch(s[1], self.loop[-1][s[2][0][0] == 'continue'], True)
                    continue
                els = self.label()
                self.branch(s[1], els, False)
                self.block(s[2])
                if s[3] and self.live:
                    self.jump('jmp', end)
                self.put(els)
                self.block(s[3])
                live = self.live
                if s[3]:
                    self.put(end)
                    self.live = live or ('l', end) in self.out
            elif k == 'while':
                head, end = self.label(), self.label()
                self.put(head)
                self.branch(s[1], end, False)
                self.loop.append((end, head))
                self.block(s[2])
                if self.live:
                    self.jump('jmp', head)
                self.loop.pop()
                self.put(end)
                self.live = ('l', end) in self.out
            elif k == 'for':
                self.for_(s)
            elif k in ('break', 'continue'):
                self.jump('jmp', self.loop[-1][k == 'continue'])
            elif k == 'return':
                if s[1] is not None:
                    self.val(s[1])
                self.op('ret')
                self.live = False
            elif k == 'print':
                self.op('msg', s[1])
                self.acc = None
            elif k == 'fail':
                self.op('fail', s[1])
                self.live = False

    def set(self, t, e):
        if t[0] == 'v':
            v = t[1]
            if self.near(v) and e[0] in '+-' and e[1] == t and e[2][0] == 'c' and e[2][1] <= 2 - (e[0] == '-'):
                for _ in range(e[2][1]):
                    if e[0] == '+':
                        self.var(INC, v)
                    else:
                        self.op('dec')
                        self.out.append(('s', v))
                self.acc = None if e[0] == '+' else v
                return
            self.val(e)
            return self.st(v)
        self.val(e)
        n = self.tmp
        self.element(t, False, None if self.split(t[2]) or t[2][0] == 'c' else self.temp())
        self.tmp = n
        self.acc = None

    def for_(self, s):
        v, way, a, b, body = s[1], s[2], s[3], s[4], s[5]
        head, next_, end = self.label(), self.label(), self.label()
        full = way == 'range' and b == ('c', 256)
        self.set(v, a)
        if not full and not (way == 'range' and a[0] == b[0] == 'c' and a[1] < b[1]) and not (way == 'down' and (b == ('c', 0) or a[0] == b[0] == 'c' and a[1] >= b[1])):
            self.branch(('<', v, b), end, way == 'down')
        self.put(head)
        self.loop.append((end, next_))
        self.block(body)
        self.loop.pop()
        self.put(next_)
        if way == 'range':
            self.set(v, ('+', v, ('c', 1)))
            self.branch(('!=', v, ('c', 0) if full else b), head, True)
        elif b == ('c', 1):
            self.set(v, ('-', v, ('c', 1)))
            self.branch(('!=', v, ('c', 0)), head, True)
        else:
            self.branch(('==', v, b), end, True)
            self.set(v, ('-', v, ('c', 1)))
            self.jump('jmp', head)
        self.put(end)


SIZE = {'b': 1, 'v': 1, 's': 1, 'ax': 1, 'l': 1, 'j': 1, 'p': 1, 'L': 0}


def thread(out):
    """jumps to RET: RET; jumps to jumps; to the next"""
    jmp, ret = ('j', BR << 5), ('b', OP << 5)
    while True:
        at = {x[1]: i for i, x in enumerate(out) if x[0] == 'L'}

        def first(l):
            i = at[l]
            while i < len(out) and out[i][0] == 'L':
                i += 1
            return i
        new, i, went = [], 0, False
        while i < len(out):
            x = out[i]
            if x == jmp:
                l = out[i + 1][1]
                f = first(l)
                j = i + 2
                while j < len(out) and out[j][0] == 'L':
                    j += 1
                if f == j:
                    i += 2
                    went = True
                    continue
                if f < len(out) and out[f] == ret:
                    new.append(ret)
                    i += 2
                    went = True
                    continue
            if x[0] == 'l':
                f = first(x[1])
                if f < len(out) - 1 and out[f] == jmp and out[f + 1][1] != x[1]:
                    x = ('l', out[f + 1][1])
                    went = True
            new.append(x)
            i += 1
        out = new
        if not went:
            used = {x[1] for x in out if x[0] == 'l'}
            return [x for x in out if x[0] != 'L' or x[1] in used]


class Unit:
    def __init__(self, m, main='start'):
        self.m, self.natives = m, {}
        order, seen = [], set()

        def visit(n):
            if n not in seen:
                seen.add(n)
                order.append(n)
                for c in sorted(m.procs[n].calls):
                    visit(c)
        visit(main)
        self.order = [n for n in order if m.procs[n].code is None]
        self.code = {n: thread(Proc(self, m.procs[n]).out) for n in self.order}
        if len(self.order) > 32:
            raise ClayError('%s: more than 32 cold procedures' % m.name)

    def slots(self):
        used = {}
        for n in self.order:
            for x in self.code[n]:
                if x[0] in 'vs':
                    used[x[-1]] = used.get(x[-1], 0) + 1
        below = {n: self.m.procs[n].below for n in self.order}
        out, taken = {}, []
        for v in sorted(used, key=lambda v: (v.owner is not None, -used[v])):
            n = v.owner
            for i, t in enumerate(taken):
                if n and all(o and o != n and o not in below[n] and n not in below[o] for o in t):
                    break
            else:
                i = len(taken)
                taken.append([])
            taken[i].append(n)
            out[v] = i
        if len(taken) > 32:
            raise ClayError('%s: more than 32 cold variables' % self.m.name)
        return out, len(taken)

    def bytes(self):
        slot, count = self.slots()
        arrays, code = [], {}

        def array(v, far=0):
            k = (v.sym, far)
            if k not in arrays:
                arrays.append(k)
                if len(arrays) > 8:
                    raise ClayError('%s: more than 8 cold arrays' % self.m.name)
            return arrays.index(k)
        for n in self.order:
            at, p = {}, 0
            for x in self.code[n]:
                if x[0] == 'L':
                    at[x[1]] = p
                p += SIZE[x[0]]
            if p > 256:
                raise ClayError('%s: %s is %d bytes, 256 at most' % (self.m.name, n, p))
            b = []
            for x in self.code[n]:
                k = x[0]
                if k in 'bj':
                    b.append(x[1])
                elif k == 'v':
                    b.append(x[1] << 5 | slot[x[2]])
                elif k == 's':
                    b.append(slot[x[1]])
                elif k == 'ax':
                    b.append(array(x[1], x[3] if len(x) > 3 else 0) << 5 | x[2])
                elif k == 'l':
                    b.append(at[x[1]])
                elif k == 'p':
                    b.append(CALL << 5 | self.order.index(x[1]))
            code[n] = b
        self.count, self.arrays = count, arrays
        return code

    def asm(self):
        code = self.bytes()
        m = self.m
        t = ['; made by tools/clay.py from %s: not to be changed here' % m.name]
        t += ['%s = $%04X' % (v.sym, v.at) for v in m.vars.values() if isinstance(v.at, int)]
        z = m.zp or list(range(0x22, 0x26))
        t += ['c_bp = $%02X' % z[0], '', '        .segment "CODE"', INTERPRETER, 'clay_native:']
        for n in self.natives:
            p = m.procs[n]
            if p.code:
                t += [p.sym + ':'] + ['        ' + l.strip() for l in p.code.strip().split('\n')] + ['        rts']
        t += ['clay_native_end:', '        .segment "RODATA"', 'clay_data:']
        for name, l in (('c_procs', ['q_' + n for n in self.order]), ('c_nats', [m.procs[n].sym for n in self.natives]),
                        ('c_arrays', [a + ('+%d' % f if f else '') for a, f in self.arrays])):
            t.append(name + ':' + (' .word ' + ', '.join(l) if l else ''))
        for n in self.order:
            t.append('q_%s:' % n)
            t += ['        .byte ' + ', '.join('$%02X' % x for x in code[n][i:i + 16]) for i in range(0, len(code[n]), 16)]
        t.append('clay_text:')
        t += ['        .byte "%s", 0' % s for s in m.texts]
        t += ['', '        .segment "BSS"', 'c_v: .res %d' % self.count, 'c_a: .res 1', 'c_t: .res 1', 'c_n: .res 1', 'clay_sp: .res 1']
        t += ['%s: .res %d' % (v.sym, v.size) for v in m.vars.values() if v.kind == 'array' and v.at is None]
        self.sizes = dict(code=sum(map(len, code.values())), tables=2 * (len(self.order) + len(self.natives) + len(self.arrays)))
        return '\n'.join(t) + '\n'


INTERPRETER = """
; the interpreter: Y the place in the procedure at (c_bp), c_a its A
clay_start:
        tsx
        stx clay_sp
        ldx #0
        stx c_bp+1
; 4 CALL p
c_call: tya
        pha
        lda c_bp
        pha
        lda c_bp+1
        pha
        txa
        asl a
        tax
        lda c_procs,x
        sta c_bp
        lda c_procs+1,x
        sta c_bp+1
        ldy #0
c_next: lda (c_bp),y            ; what, which
        iny
        pha
        and #31
        tax
        pla
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        cmp #6
        bcc @1
        stx c_n
        beq @op
        lda #C_BRS-1            ; (carry set: one more)
        bne @add
@op:    lda #C_OPS-1
@add:   adc c_n
@1:     stx c_n
        tax
        lda c_lo,x
        sta c_jump+1
        lda c_hi,x
        sta c_jump+2
        ldx c_n
        lda c_a
        clc
c_jump: jmp $FFFF               ; (changed; X which, A its A)

c_ld:   lda c_v,x
        bcc c_seta
c_st:   sta c_v,x
        bcc c_next
c_ldi:  txa
c_seta: sta c_a
        jmp c_next
c_inc:  inc c_v,x
        bcc c_next
c_dec:  jsr c_byte
        dec c_v,x
        lda c_v,x
        jmp c_seta
c_ldb:  jsr c_byte
        txa
        jmp c_seta
c_byte: pha                     ; X the next byte
        lda (c_bp),y
        iny
        tax
        pla
        rts
c_ret:  pla
        sta c_bp+1
        pla
        sta c_bp
        pla
        tay
        lda c_bp+1
        bne c_next
        lda c_a
        rts

; array[i + offset]: c_t what i is
c_ldk:  ldx #0
        stx c_t
        beq c_ldy
c_ldx:  lda c_v,x
        sta c_t
c_ldy:  jsr c_addr
c_get:  lda $FFFF,x
        jmp c_seta
c_stk:  ldx #0
        stx c_t
        jsr c_addr
        jmp c_put0
c_stx:  iny
        jsr c_byte
        dey
        dey
        lda c_v,x
        sta c_t
        jsr c_addr
        iny
c_put0: lda c_a
c_put:  sta $FFFF,x
        jmp c_next
c_addr: jsr c_byte              ; the array's address into both, X what is added
        txa
        and #31
        sta c_n
        txa
        lsr a
        lsr a
        lsr a
        lsr a
        and #$0E
        tax
        lda c_n
        clc
        adc c_arrays,x
        sta c_get+1
        sta c_put+1
        lda c_arrays+1,x
        adc #0
        sta c_get+2
        sta c_put+2
        ldx c_t
        rts

c_shl:  asl a
        jmp c_seta
c_shr:  lsr a
        jmp c_seta
c_msg:  jsr c_byte
        jsr clay_msg
        jmp c_next
c_fail: jsr c_byte
        jsr clay_msg
        ldx clay_sp
        txs
        lda #13
        jmp CHROUT
clay_msg:
        lda clay_text,x
        beq @1
        jsr CHROUT
        inx
        bne clay_msg
@1:     rts

c_nat:  jsr c_byte              ; a native one: A and X its A
        tya
        pha
        txa
        pha
        asl a
        tax
        lda c_nats,x
        sta @go+1
        lda c_nats+1,x
        sta @go+2
        lda c_a
        tax
@go:    jsr $FFFF
        sta c_a
        pla
        bpl @1
        lda #0                  ; (yes or no: its carry)
        rol a
        sta c_a
@1:     pla
        tay
        jmp c_next

; A and the second: a variable, or the byte itself
c_addv: jsr c_var
c_add1: clc
        adc c_t
        jmp c_seta
c_addi: jsr c_imm
        jmp c_add1
c_subv: jsr c_var
c_sub1: sec
        sbc c_t
        jmp c_seta
c_subi: jsr c_imm
        jmp c_sub1
c_andv: jsr c_var
c_and1: and c_t
        jmp c_seta
c_andi: jsr c_imm
        jmp c_and1
c_orav: jsr c_var
c_ora1: ora c_t
        jmp c_seta
c_orai: jsr c_imm
        jmp c_ora1
c_eorv: jsr c_var
c_eor1: eor c_t
        jmp c_seta
c_eori: jsr c_imm
        jmp c_eor1
c_var:  jsr c_byte
        pha
        lda c_v,x
        sta c_t
        pla
        rts
c_imm:  jsr c_byte
        stx c_t
        rts

c_eqv:  jsr c_var
        jmp c_eq1
c_eqi:  jsr c_imm
c_eq1:  cmp c_t
        beq c_jmp
        bne c_not
c_jz:   tax
        beq c_jmp
        bne c_not
c_jnz:  tax
        bne c_jmp
        beq c_not
c_nev:  jsr c_var
        jmp c_ne1
c_nei:  jsr c_imm
c_ne1:  cmp c_t
        bne c_jmp
        beq c_not
c_ltv:  jsr c_var
        jmp c_lt1
c_lti:  jsr c_imm
c_lt1:  cmp c_t
        bcc c_jmp
        bcs c_not
c_gev:  jsr c_var
        jmp c_ge1
c_gei:  jsr c_imm
c_ge1:  cmp c_t
        bcs c_jmp
c_not:  iny
        jmp c_next
c_jmp:  lda (c_bp),y
        tay
        jmp c_next

C_WHAT = 0
C_OPS = 6
C_BRS = C_OPS + 21
.define C_ALL c_ld, c_st, c_ldi, c_inc, c_call, c_ldx, c_ret, c_ldb, c_dec, c_ldk, c_stx, c_stk, c_shl, c_shr, c_msg, c_fail, c_nat, c_addi, c_subi, c_andi, c_orai, c_eori, c_addv, c_subv, c_andv, c_orav, c_eorv, c_jmp, c_jz, c_jnz, c_eqi, c_nei, c_lti, c_gei, c_eqv, c_nev, c_ltv, c_gev
c_lo:   .lobytes C_ALL
c_hi:   .hibytes C_ALL
"""
