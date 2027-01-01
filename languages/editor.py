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
starts again), EXT, HELP, MINUS. One that is not given stays as it is, and the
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


def take(lang, **values):
    """comp.asm with the editor of this language in it"""
    assert lang in LANGS, lang
    comp = open(os.path.join(D, 'comp.asm')).read()
    assert comp.count(';@EDITOR\n') == 1
    ed = options(open(os.path.join(D, 'editor.asm')).read(), lang)
    for k, v in dict(dict(MINUS="'-'"), **values).items():
        ed = ed.replace('@%s@' % k, v)
    return comp.replace(';@EDITOR\n', ed)


def text(lang, **values):
    """only the editor: from cold: to the lexer (it ends before ;@EDITOR's place)"""
    c = take(lang, **values)
    a = c.index('cold:   JSR basout')
    return c[a:c.index('; ===================================================================\n; lexer', a)]
