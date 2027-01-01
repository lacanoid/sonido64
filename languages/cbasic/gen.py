#!/usr/bin/env python3
"""The patterns CBASIC would write, for the few statements speed.bas needs:
a toy of its second pass (docs/languages/CBASIC.md), to measure its speed.
  gen.py FASTDIV(0/1) speed.bas > speed.s     speed.bas: BASIC, one line each
Build (here): python3 gen.py 1 speed.bas > /tmp/speed.s
  ca65 -I . -I ../../common -o /tmp/speed.o /tmp/speed.s
  ld65 -C bas.cfg -o /tmp/speed.prg /tmp/speed.o     (check.s the same way)
Numbers: whole constants are integers. FASTDIV: INT(A/B) by rt_idiv, and
POKE k+A by rt_adrk."""
import re, sys
FAST = sys.argv[1] == '1'
src = [l.strip() for l in open(sys.argv[2]) if l.strip()]
out, consts, vars_, arrays, strs, tmp = [], {}, set(), {}, [], [0, 0]
jumps = set(); lab = [0]
def o(s): out.append('        ' + s)
def L(s): out.append(s + ':')
def tok(s):
    return re.findall(r'"[^"]*"|\d+|<=|>=|<>|[A-Z]+\$?|[^\sA-Z]', s)
KW = ('TO', 'STEP', 'THEN')
def const(n):
    n = int(n); name = 'k%d' % n if n >= 0 else 'km%d' % -n
    consts[name] = n; return name
class E:                                    # an expression's tree
    def __init__(s, t): s.t, s.i = t, 0
    def pk(s): return s.t[s.i] if s.i < len(s.t) else ''
    def nx(s): s.i += 1; return s.t[s.i-1]
    def add(s):
        a = s.mul()
        while s.pk() in ('+', '-'): a = (s.nx(), a, s.mul())
        return a
    def mul(s):
        a = s.atom()
        while s.pk() in ('*', '/'): a = (s.nx(), a, s.atom())
        return a
    def atom(s):
        x = s.nx()
        if x == '(': a = s.add(); s.nx(); return a
        if x.isdigit(): return ('k', const(x))
        if x == 'TI': return ('ti',)
        if x in ('INT', 'PEEK'): s.nx(); a = s.add(); s.nx(); return (x, a)
        if s.pk() == '(': s.nx(); a = s.add(); s.nx(); return ('el', x, a)
        vars_.add(x); return ('v', 'v_' + x)
def temp():
    tmp[0] += 1; tmp[1] = max(tmp); return 't%d' % tmp[0]
RT = {'+': 'rt_add', '-': 'rt_sub', '*': 'rt_mul', '/': 'rt_div'}
def binop(rt, a, b):
    if b[0] in ('k', 'v'): ev(a); o('OP %s, %s' % (rt, b[1])); return
    l = temp(); r = temp()
    ev(a); o('STV %s' % l); ev(b); o('STV %s' % r); o('LDV %s' % l); o('OP %s, %s' % (rt, r))
    tmp[0] -= 2
def ev(e):
    k = e[0]
    if k in ('k', 'v'): o('LDV %s' % e[1])
    elif k == 'ti': o('jsr rt_ti')
    elif k in RT: binop(RT[k], e[1], e[2])
    elif k == 'INT':
        if FAST and e[1][0] == '/': binop('rt_idiv', e[1][1], e[1][2])
        else: ev(e[1]); o('jsr rt_int')
    elif k == 'el': ev(e[2]); o('OP rt_idx, a_' + e[1]); o('jsr rt_ld')
    elif k == 'PEEK': adr(e[1]); o('ldy #0'); o('lda (AD),y'); o('sta AL'); o('sty AH'); o('sty AT')
def adr(e):
    if e[0] == 'k': o('lda #<%d' % consts[e[1]]); o('ldy #>%d' % consts[e[1]]); o('sta AD'); o('sty AD+1'); return
    if FAST and e[0] == '+' and e[1][0] == 'k':
        n = consts[e[1][1]]; ev(e[2]); o('lda #<%d' % n); o('ldy #>%d' % n); o('jsr rt_adrk'); return
    ev(e); o('jsr rt_adr')
def new(): lab[0] += 1; return 'l%d' % lab[0]
def stmt(s, rest):
    t = tok(s)
    if t[0] == 'FOR':
        a = t.index('TO'); b = t.index('STEP') if 'STEP' in t else len(t)
        ev(E(t[3:a]).add()); vars_.add(t[1]); o('STV v_' + t[1])
        ev(E(t[a+1:b]).add()); o('STV f_lim')
        ev(E(t[b+1:]).add() if b < len(t) else ('k', const(1)))
        o('OP rt_for, v_' + t[1])
    elif t[0] == 'NEXT': o('jsr rt_next')
    elif t[0] == 'POKE':
        d = 0
        for c, x in enumerate(t):
            d += (x == '(') - (x == ')')
            if x == ',' and d == 0: break
        v = E(t[c+1:]).add(); adr(E(t[1:c]).add())
        if v[0] == 'k': o('lda #%d' % consts[v[1]])
        else:
            o('lda AD'); o('pha'); o('lda AD+1'); o('pha'); ev(v); o('jsr rt_byte'); o('tax')
            o('pla'); o('sta AD+1'); o('pla'); o('sta AD'); o('txa')
        o('ldy #0'); o('sta (AD),y')
    elif t[0] == 'IF':
        a = t.index('THEN'); c = next(i for i, x in enumerate(t) if x in ('=', '<', '>', '<=', '>=', '<>'))
        x = new(); binop('rt_cmp', E(t[1:c]).add(), E(t[c+1:a]).add())
        no = {'=': ['bne'], '<>': ['beq'], '<': ['bpl'], '>=': ['bmi'], '>': ['beq', 'bmi'], '<=': []}[t[c]]
        for b in no: o('%s %s' % (b, x))
        if t[c] == '<=': y = new(); o('beq ' + y); o('bpl ' + x); L(y)
        if t[a+1].isdigit(): o('jmp n%s' % t[a+1])
        else: stmt(' '.join(t[a+1:]), None)
        L(x)
    elif t[0] == 'GOTO': o('jmp n' + t[1])
    elif t[0] == 'GOSUB':
        o('lda FSP'); o('pha'); o('jsr rt_mark'); o('jsr n' + t[1]); o('pla'); o('sta FSP')
    elif t[0] == 'RETURN': o('rts')
    elif t[0] == 'END': o('jmp done')
    elif t[0] == 'DIM':
        for n, k in re.findall(r'([A-Z]+)\((\d+)\)', s): arrays[n] = int(k) + 1
    elif t[0] == 'PRINT':
        for x in [x for x in t[1:]]:
            if x == ';': continue
            if x[0] == '"': strs.append(x[1:-1]); o('lda #<s%d' % len(strs)); o('ldy #>s%d' % len(strs)); o('jsr rt_prs')
            else: vars_.add(x); o('LDV v_' + x); o('jsr rt_prn')
        if t[-1] != ';': o('lda #13'); o('jsr CHROUT')
    else:
        q = t.index('='); e = E(t[q+1:]).add()
        if q > 1:                                      # an element: its address first
            ev(E(t[2:q-1]).add()); o('OP rt_idx, a_' + t[0])
            if e[0] == 'k': o('LDX_ST %s' % e[1])
            else: o('pha'); o('tya'); o('pha'); ev(e); o('pla'); o('tay'); o('pla'); o('jsr rt_st')
        else: vars_.add(t[0]); ev(e); o('STV v_' + t[0])
for l in src:
    n, s = l.split(' ', 1)
    if s.startswith('REM'): L('n' + n); continue
    L('n' + n)
    if s.startswith('IF'):                             # the rest of the line too
        h, r = s.split('THEN', 1); parts = [h + 'THEN' + r]
        if ':' in r: raise SystemExit('one statement after THEN')
        parts = [s]
    else: parts = re.split(r':(?=(?:[^"]*"[^"]*")*[^"]*$)', s)
    for i, p in enumerate(parts): stmt(p, None)
print('''; made by gen.py from speed.bas
        .include "rom.inc"
        .segment "LOADADDR"
        .word $0801
        .code
        .word nl
        .word 10
        .byte $9E, "2061", 0
nl:     .word 0
        jmp start
.macro  LDX_ST k
        sta AD
        sty AD+1
        LDV k
        lda AD
        ldy AD+1
        jsr rt_st
.endmacro
        .include "rt.inc"
start:  tsx
        stx stk
        jsr rt_init''')
print('body:')
print('\n'.join(out))
print('done:   ldx stk\n        txs\n        rts\nbodyend:\nstk:    .byte 0')
for k, n in consts.items():
    if -32768 <= n <= 32767: print('%s:  INTK %d' % (k, n))
    else:
        e = 0x80 + n.bit_length(); m = n << (32 - n.bit_length())
        print('%s:  .byte %s' % (k, ', '.join('$%02X' % b for b in [e, (m >> 24) & 0x7F, m >> 16 & 255, m >> 8 & 255, m & 255])))
for i, s in enumerate(strs): print('s%d:  .byte "%s", 0' % (i+1, s))
for v in sorted(vars_): print('        VAR v_' + v)
for i in range(tmp[1]): print('        VAR t%d' % (i+1))
for a, n in arrays.items(): print('a_%s:  .word %d\n        .res %d' % (a, n, n*5))
sys.stderr.write('%d statements\n' % sum(len(l.split(':')) for l in src))
