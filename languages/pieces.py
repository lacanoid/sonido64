#!/usr/bin/env python3
"""Optional pieces of a language (docs/languages/PARTS.md): what only some
programs need is not in the program's room; RUN links it in when a program asks
for it, MAKE puts in what it used. COBOL's first.

In the source, `;@PIECE NAME` ... `;@ENDPIECE` (several with one NAME go
together). split() takes them out and writes, for each label that is called from
outside, a stub in the resident code, `LABEL: JSR pcget`: pcs.inc loads the piece
then, makes its stubs JMPs, and goes on where the call wanted to go. A piece calls
another one the same way.

library() assembles each piece three times, at $4000, a byte and a page further:
the bytes that differ are its addresses. The library:
  2 bytes: its mark (a sum: the language and its library belong together)
  a piece: where its stubs lead (words, from $4000), its code, its addresses:
           0-$3E a word, so far after the one before; $3F 63 further, nothing there;
           $40+ a low byte, $80+ a high byte (the low one of its address follows), $C0 the end"""
import re
from asm6502 import Assembler

AT = 0x4000


def code(ln):
    """a line without its comment and its strings"""
    return re.sub(r'"[^"]*"|;.*', ' ', ln)


def swap(text, names):
    """each name of names in the code of text -> name + `zp`"""
    if not names:
        return text
    w = re.compile(r'(?<![\w$])(%s)(?!\w)' % '|'.join(map(re.escape, sorted(names, key=len, reverse=True))))
    return ''.join(s if s[:1] in '";' else w.sub(r'\1zp', s) for s in re.split(r'("[^"]*"|;[^\n]*)', text))


def split(src, order):
    """(the resident source, {name: its source}, {name: its labels with stubs});
    ;@PIECETABLE in the source: where the stubs and the tables go"""
    res, pcs, now = [], {n: [] for n in order}, None
    for ln in src.split('\n'):
        m = re.match(r';@PIECE (\w+)$', ln)
        if m:
            assert now is None and m[1] in pcs, ln
            now = m[1]
        elif ln == ';@ENDPIECE':
            assert now
            now = None
        elif now and not re.match(r'^\w+ *= ', ln):     # (its constants stay outside: both may use them)
            pcs[now].append(ln)
        else:
            res.append(ln)
    assert now is None
    res = '\n'.join(res)
    pcs = {n: '\n'.join(t) + '\n' for n, t in pcs.items()}
    own = {n: set(re.findall(r'^(\w+):', t, re.M)) for n, t in pcs.items()}
    stubs, out = {}, {}
    for n in order:
        used = set()
        for where, t in [('', res)] + [(k, v) for k, v in pcs.items() if k != n]:
            for ln in t.split('\n'):
                c = code(ln)
                for w in set(re.findall(r'(?<![\w$])[A-Za-z_]\w*', c)) & own[n]:
                    assert re.search(r'(JSR|JMP) +%s *$|[#, ]+[<>]%s\b|\.word .*\b%s\b' % (w, w, w), c), '%s, not by a call or its address: %s (in %s)' % (w, ln, where or 'the language')
                    used.add(w)
        stubs[n] = sorted(used)
        out[n] = swap(pcs[n], used)
    t = 'PCN = %d\n' % len(order) + ''.join('PC_%s = %d\n' % (n, i) for i, n in enumerate(order)) + 'PCAT = $%04X\npcstub:\n' % AT
    for i, n in enumerate(order):
        t += 'pcs%d:\n' % i + ''.join('%s: JSR pcget\n' % w for w in stubs[n])
    t += 'pcs%d:\n' % len(order)
    ns = range(len(order))
    t += 'pcsl:   .byte %s\npcsh:   .byte %s\n' % (','.join('<pcs%d' % i for i in range(len(order) + 1)), ','.join('>pcs%d' % i for i in range(len(order) + 1)))
    t += ''.join('%s:  .res %d\n' % (x, len(order)) for x in ('pcofl', 'pcofh', 'pcszl', 'pcszh')) + 'pcid:   .res 2\n'
    assert res.count(';@PIECETABLE') == 1
    return res.replace(';@PIECETABLE', t), out, stubs


def marks(a, b, c):
    """the addresses of code a (b: assembled a byte further, c: a page): (place, kind, low byte)"""
    assert len(a) == len(b) == len(c)
    out, i = [], 0
    while i < len(a):
        lo, hi = b[i] != a[i], c[i] != a[i]
        if lo and not hi:
            assert (b[i] - a[i]) & 255 == 1
            if i + 1 < len(a) and c[i + 1] != a[i + 1]:
                assert (c[i + 1] - a[i + 1]) & 255 == 1
                out.append((i, 0, 0))
                i += 2
                continue
            out.append((i, 1, 0))
        elif hi:
            assert (c[i] - a[i]) & 255 == 1
            out.append((i, 2, None))
        i += 1
    return out


def moved(a, out, lows, d):
    """code a, its addresses moved by d: what pcs.inc does"""
    r = bytearray(a)
    for i, k, _ in out:
        if k == 0:
            v = r[i] + r[i + 1] * 256 + d & 0xFFFF
            r[i], r[i + 1] = v & 255, v >> 8
        elif k == 1:
            r[i] = r[i] + d & 255
        else:
            r[i] = r[i] * 256 + lows[i] + d >> 8 & 255
    return bytes(r)


def library(pcs, stubs, order, syms, defines):
    """(the library's bytes, {table's name: its bytes} for patch())"""
    names = ''.join('%s = $%04X\n' % (k, v) for k, v in syms.items()
                    if isinstance(v, int) and 0 <= v < 0x10000 and re.match(r'[A-Za-z]\w*$', k))
    lib, tab, sizes = bytearray(2), {k: bytearray() for k in ('pcofl', 'pcofh', 'pcszl', 'pcszh')}, {}
    for n in order:
        for l in re.findall(r'^(\w+):', pcs[n], re.M):
            assert l not in syms, '%s: %s is a name outside too' % (n, l)
        asm = lambda at: Assembler(at, defines=set(defines)).assemble(names + pcs[n])
        a, s = asm(AT)
        out = marks(a, asm(AT + 1)[0], asm(AT + 256)[0])
        # a high byte alone: its address's low byte, found by where it turns over
        todo, lows = {i for i, k, _ in out if k == 2}, {}
        for lb in range(256):
            if not todo:
                break
            c = asm(AT + 255 - lb)[0]   # (turned over: its low byte is above lb)
            for i in [i for i in todo if c[i] == a[i]]:
                lows[i] = lb
                todo.discard(i)
        assert not todo
        for at in (0x1C93, 0x7AFF, 0xA0C4):             # the linker's work, against the assembler's
            assert moved(a, out, lows, at - AT) == asm(at)[0], n
        tab['pcofl'].append(len(lib) & 255); tab['pcofh'].append(len(lib) >> 8)
        tab['pcszl'].append(len(a) & 255); tab['pcszh'].append(len(a) >> 8)
        for w in stubs[n]:
            lib += s[w + 'zp'].to_bytes(2, 'little')
        lib += a
        p, l = 0, bytearray()
        for i, k, _ in out:
            while i - p > 62:
                l.append(0x3F)
                p += 63
            l.append(k << 6 | i - p)
            if k == 2:
                l.append(lows[i])
            p = i
        l.append(0xC0)
        lib += l
        sizes[n] = (len(a), len(l))
    v = sum((i % 251 + 1) * b for i, b in enumerate(lib)) + sum(v for k, v in syms.items() if k.startswith('pcs') and isinstance(v, int))
    lib[:2] = bytes([v & 255, v >> 8 & 255])
    tab['pcid'] = lib[:2]
    return bytes(lib), tab, sizes


def patch(prg, syms, tab):
    """the tables into the file"""
    p, base = bytearray(prg), prg[0] | prg[1] << 8
    for k, b in tab.items():
        i = 2 + syms[k] - base
        assert not any(p[i:i + len(b)]), k
        p[i:i + len(b)] = b
    return bytes(p)
