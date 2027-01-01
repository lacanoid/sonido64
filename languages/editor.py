#!/usr/bin/env python3
"""The languages' editor (editor.asm), one source built into each of them:
the prompt, the numbered lines, LIST and its scrolling, RENUM, LOAD, SAVE,
DIR, the shell (docs/languages/EDITORS.md).

A build calls take('SNOBOL', EXT='".SNO"', ...) and gets comp.asm with the
editor in it, as that language wants it. What it wants different is marked in
editor.asm:

    ;@IF SNOBOL* PROLOG         these only (SNOBOL*: SNOBOL128 too)
    ;@ELIF MASM64
    ;@ELSE                      all others, FORTRAN too
    ;@IFNOT SNOBOL*             all but these
    ;@FI

and a @NAME@ is a value the build gives: BANNER, TITLE, FILE (what the shell
starts again), EXT, HELP, MINUS, EDMODE (the modes set at the start). One that is not given stays as it is, and the
assembler stops at it. Blocks may be one in another."""
import os, re

D = os.path.dirname(os.path.abspath(__file__))
LANGS = ('FORTRAN', 'FORTRAN128', 'COBOL', 'COBOL128', 'APL', 'FORTH', 'ALJABR64', 'XBASE', 'XBASE128', 'CBASIC', 'CBASIC128', 'MASM64', 'MASM128', 'SNOBOL', 'SNOBOL128', 'PROLOG')


def options(text, lang):
    """the ;@ blocks as lang wants them"""
    def mine(names, where):
        yes = False
        for n in names.split():
            star = n.endswith('*')
            n = n.rstrip('*')
            assert n in LANGS, '%s: no language %s' % (where, n)
            yes |= lang == n or star and lang == n + '128'
        return yes
    out, stack = [], []                 # each: [on around it, one was taken, on now]
    for i, ln in enumerate(text.split('\n'), 1):
        m = re.match(r';@(IFNOT|IF|ELIF|ELSE|FI)\b(.*)', ln)
        if not m:
            if all(s[2] for s in stack):
                out.append(ln)
            continue
        op, where = m[1], 'editor.asm:%d' % i
        if op in ('IF', 'IFNOT'):
            on = mine(m[2], where) == (op == 'IF')
            stack.append([op, on, on])
            continue
        assert stack, where + ': no ;@IF for this'
        s = stack[-1]
        if op == 'FI':
            stack.pop()
        else:
            assert s[0] != 'ELSE', where + ': after ;@ELSE'
            s[0] = op
            s[2] = not s[1] and (op == 'ELSE' or mine(m[2], where))
            s[1] |= s[2]
    assert not stack, 'editor.asm: a ;@FI is missing'
    return '\n'.join(out)


# what is seldom used lies under the I/O on the C64 (parts.py): a block between
# ;@PART n and ;@ENDPART goes there, all of one number together, and runs at
# EDPAT. Its first labels are called from outside: each gets a stub
PARTED = {'FORTRAN': 'names.asm', 'COBOL': 'cobol/names.asm', 'CBASIC': 'cbasic/names.asm', 'MASM64': 'masm/names.asm',
          'SNOBOL': 'snobol/names.asm', 'PROLOG': 'prolog/names.asm'}
ENTRIES = {1: 'c_names c_lname c_go', 2: 'c_dir c_auto c_zero c_nums c_renum'}
NAMECH = {'FORTRAN': '_', 'COBOL': '-', 'CBASIC': '$%', 'MASM64': '_', 'SNOBOL': '._', 'PROLOG': '_'}
PARTS = {}                              # the last take()'s: {1: text, 2: text}


def parts():
    return [PARTS[n] for n in sorted(PARTS)]


def base(lang):
    return {'MASM128': 'MASM64'}.get(lang, lang.replace('128', ''))


def partout(ed, lang):
    """the ;@PART blocks: out, with stubs"""
    PARTS.clear()
    out, n = [], 0
    for ln in ed.split('\n'):
        m = re.match(r';@PART (\d)$', ln)
        if m:
            n = int(m[1])
            if base(lang) in PARTED and n not in PARTS:
                PARTS[n] = ''
                out.append(';@STUB %d' % n)
        elif ln == ';@ENDPART':
            n = 0
        elif n and base(lang) in PARTED:
            PARTS[n] += ln + '\n'
        else:
            out.append(ln)
    for n in PARTS:
        es = [e for e in ENTRIES[n].split() if re.search(r'^%s:' % e, PARTS[n], re.M)]
        for e in es:                    # (c_dir outside, p_dir in the part)
            PARTS[n] = re.sub(r'^%s:' % e, 'p' + e[1:] + ':', PARTS[n], flags=re.M)
        PARTS[n] = ''.join('        CPX #%d\n        BNE p%dx%d\n        JMP %s\np%dx%d:\n' % (i, n, i, 'p' + e[1:], n, i) if i < len(es) - 1
                           else '        JMP p%s\n' % e[1:] for i, e in enumerate(es)) + PARTS[n]
        stub = '; (parts.py) part %d, from under the I/O\n' % n
        for i, e in enumerate(es):
            stub += '%-7s LDX #%d\n' % (e + ':', i) + ('        .byte $2C\n' if i < len(es) - 1 else '')
        if lang == 'FORTRAN':           # (its own ioget: real.asm's iotab, comp.asm's rsum)
            stub += '        STX EDPX\n        LDY #24\n        JSR sumck\n        LDX EDPX\n        JMP HLPEND\n' if n == 1 else '        LDY #15\n        LDA #30\n        JMP edpart\n'
        else:
            stub += '        LDY #%d\n        JMP edpart\n' % (n - 1)
        if n == min(PARTS):
            stub += """edpart: STX EDPX
@IO@        LDX EDPX
        JMP EDPAT
EDPX:   .byte 0
""".replace('@IO@', '        PHA\n        JSR ioget\n        PLA\n        TAY\n        JSR sumck\n' if lang == 'FORTRAN' else '        JSR ioget\n')
        out[out.index(';@STUB %d' % n)] = stub.rstrip('\n')
    return '\n'.join(out)


def take(lang, **values):
    """comp.asm with the editor of this language in it"""
    assert lang in LANGS, lang
    comp = open(os.path.join(D, 'comp.asm')).read()
    assert comp.count(';@EDITOR\n') == 1
    ed = options(open(os.path.join(D, 'editor.asm')).read(), lang)
    inc = '        .include "edpage.inc"\n'        # (in the text, so a build sees its calls of the KERNAL: gates.py)
    assert ed.count(inc) <= 1
    ed = ed.replace(inc, open(os.path.join(D, '..', 'common', 'edpage.inc')).read())
    b = base(lang)
    if b in PARTED:
        values.update(NAMETEST=open(os.path.join(D, PARTED[b])).read(),
                      NAMECH=''.join("        CMP #%d\n        BEQ ngc8\n" % {'_': 164}.get(c, ord(c)) for c in NAMECH[b]))
    for k, v in dict(dict(MINUS="'-'", EDMODE='0'), **values).items():
        ed = ed.replace('@%s@' % k, v)
    return comp.replace(';@EDITOR\n', partout(ed, lang))


def text(lang, **values):
    """only the editor: from cold: to the lexer (it ends before ;@EDITOR's place)"""
    c = take(lang, **values)
    a = c.index('cold:   JSR basout')
    return c[a:c.index('; ===================================================================\n; lexer', a)]
