#!/usr/bin/env python3
"""romuse.py ROM_INC OUT SOURCE...

docs/ROM.md: which ROM routines the programs use. From common/rom.inc
(section 2, the undocumented routines, with their "reads:" and "writes:"
lines) and the sources (the set tools/syscheck.py gets, *.s and *.inc,
plus the languages' *.asm): per undocumented routine, the programs using
it; per program, its routines and the zero page and low RAM they touch;
the KERNAL jump table entries each program uses. A program is a *.s file
(apps/kling/*.s together: KLING) with the *.inc files it includes, whatever
.if around them (so a little more than any one build). The languages'
own assembler takes plain addresses: there, JSR/JMP targets in the ROMs,
written as a number or a name the file defines, are listed with the line.
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from syscheck import symbols

ADDR = re.compile(r'\$([0-9A-Fa-f]{2,4})(?:-\$([0-9A-Fa-f]{2,4}))?')

def undocumented(path):
    """section 2 of rom.inc: name -> {addr, for, reads, writes, data}"""
    out, sec, cur, key = {}, 0, None, None
    for line in open(path):
        if line.startswith('; 2. Undocumented'): sec = 2
        elif line.startswith('; 3.'): sec = 3
        if sec != 2: continue
        m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*\$([0-9A-Fa-f]+)\s*;?\s*(.*)', line)
        if m:
            cur = out[m.group(1)] = {'addr': int(m.group(2), 16), 'for': m.group(3).strip(),
                                     'reads': '', 'writes': '', 'data': False}
            key = 'for'
            continue
        m = re.match(r'^\s+;\s*(reads:|writes:|data:)?\s*(.*)', line)
        if cur and m:
            if m.group(1):
                key = m.group(1)[:-1]
                if key == 'data': cur['data'] = True; key = None; continue
            if key: cur[key] = (cur[key] + ' ' + m.group(2).strip()).strip()
        elif not line.strip() or line.startswith(';'):
            cur = None
    return out

def units(path):
    """rom.inc's units: "; --- NAME, $LO-$HI", then what it does and "RAM: ..." """
    out, cur = [], None
    for line in open(path):
        m = re.match(r'^; --- (.*), \$([0-9A-F]{4})-\$([0-9A-F]{4})\s*$', line)
        if m:
            cur = [m.group(1), int(m.group(2), 16), int(m.group(3), 16), '']
            out.append(cur)
        elif cur and line.startswith(';     '): cur[3] += ' ' + line[1:].strip()
        else: cur = None
    return out

def lowram(text):
    """the addresses below $0400 named in a reads/writes text"""
    s = set()
    for a, b in ADDR.findall(text):
        lo = int(a, 16); hi = int(b, 16) if b else lo
        s.update(x for x in range(lo, hi + 1) if x < 0x400)
    return s

def ranges(s):
    out, xs = [], sorted(s)
    i = 0
    while i < len(xs):
        j = i
        while j + 1 < len(xs) and xs[j + 1] == xs[j] + 1: j += 1
        w = 2 if xs[j] < 0x100 else 4
        a = f'${xs[i]:0{w}X}'
        out.append(a if i == j else f'{a}-${xs[j]:0{2 if xs[j] < 0x100 else 4}X}')
        i = j + 1
    return ', '.join(out)

def code(path):
    """the lines of a source, strings and comments taken out"""
    out = []
    for line in open(path, errors='replace'):
        res, q = '', None
        for ch in line.rstrip('\n'):
            if q:
                if ch == q: q = None
                continue
            if ch in '"\'': q = ch; continue
            if ch == ';': break
            res += ch
        out.append(res)
    return out

def includes(path):
    return re.findall(r'^\s*\.include\s+"([^"]+)"', open(path, errors='replace').read(), re.M)

def program_files(root, by_name):
    """root's files, with the includes found among the sources"""
    seen, todo = [], [root]
    while todo:
        f = todo.pop()
        if f in seen: continue
        seen.append(f)
        for inc in includes(f):
            cands = by_name.get(inc, [])
            here = [c for c in cands if os.path.dirname(c) == os.path.dirname(root)]
            todo += (here or [c for c in cands if c.startswith('common/')] or cands)[:1]
    return seen

def main():
    rom, outp, sources = sys.argv[1], sys.argv[2], sys.argv[3:]
    syms = symbols(rom)
    und = undocumented(rom)
    kern = {n: v for n, (v, sec) in syms.items() if sec == 'doc' and 0xFF81 <= v <= 0xFFF3}
    rom_range = lambda v: 0xA000 <= v <= 0xBFFF or 0xE000 <= v <= 0xE4FF or \
        v in {u['addr'] for u in und.values()}
    ca = [f for f in sources if not f.endswith('.asm') and os.path.basename(f) not in ('rom.inc', 'sys.inc')]
    # (languages/*/build.asm: made by a build, so not in every checkout)
    asm = [f for f in sources if f.endswith('.asm') and os.path.basename(f) != 'build.asm']
    by_name = {}
    for f in ca: by_name.setdefault(os.path.basename(f), []).append(f)

    progs = {}
    if any(f.startswith('apps/kling/') and f.endswith('.s') for f in ca):
        progs['kling'] = [f for f in ca if f.startswith('apps/kling/') and f.endswith('.s')]
    for f in ca:
        if f.endswith('.s') and not f.startswith('apps/kling/'):
            progs[os.path.basename(f)[:-2]] = [f]
    files = {p: sorted(set(sum((program_files(r, by_name) for r in roots), [])))
             for p, roots in progs.items()}

    uses, kuses, literal = {}, {}, []
    lines_of = {f: code(f) for f in ca}
    for p, fs in files.items():
        words = set(re.findall(r'[A-Za-z_][A-Za-z0-9_]*', '\n'.join(sum((lines_of[f] for f in fs), []))))
        uses[p] = [n for n in und if n in words]
        kuses[p] = [n for n in kern if n in words]
    for f in ca:
        for i, l in enumerate(lines_of[f], 1):
            m = re.search(r'\b(jsr|jmp)\s+\(?\$([0-9A-Fa-f]{4})\b', l, re.I)
            if m and rom_range(int(m.group(2), 16)):
                literal.append(f'{f}:{i} `{l.strip()}`')

    # the languages: FORTRAN rt+comp+real, COBOL +cob, APL +apl1-4 (their build scripts)
    lang = {}
    base = [f for f in asm if os.path.basename(f) in ('rt.asm', 'comp.asm', 'editor.asm')]
    cob = [f for f in asm if f.endswith('cobol/cob.asm')]
    apl = [f for f in asm if '/apl/' in f]
    for name, fs in (('FORTRAN', base + [f for f in asm if os.path.basename(f) in ('real.asm', 'cplx.asm')]), ('COBOL', base + cob), ('APL', base + cob + apl)):
        if fs: lang[name] = fs
    lang_hits = {}
    for name, fs in lang.items():
        defs, hits, kh = {}, [], set()
        for f in fs:
            for l in code(f):
                m = re.match(r'^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*\$([0-9A-Fa-f]+)', l)
                if m: defs[m.group(1)] = int(m.group(2), 16)
        for f in fs:
            for i, l in enumerate(code(f), 1):
                m = re.search(r'\b(jsr|jmp)\s+\(?(\$[0-9A-Fa-f]{4}|[A-Za-z_][A-Za-z0-9_]*)', l, re.I)
                if not m: continue
                t = m.group(2)
                v = int(t[1:], 16) if t[0] == '$' else defs.get(t)
                if v is None: continue
                if rom_range(v):
                    rn = next((n for n, u in und.items() if u['addr'] == v), None)
                    hits.append((v, rn or t, f'{f}:{i}'))
                kn = next((n for n, a in kern.items() if a == v), None)
                if kn: kh.add(kn)
        lang_hits[name] = (hits, kh)
        for v, rn, _ in hits:
            if rn in und:
                uses.setdefault(name, [])
                if rn not in uses[name]: uses[name].append(rn)
        kuses[name] = [n for n in kern if n in kh]

    users = {n: [p for p in uses if n in uses[p]] for n in und}
    used = [n for n in und if users[n]]
    o = []
    o.append('# ROM: the BASIC and KERNAL routines the programs use\n')
    o.append('Made by `make docindex` (`tools/romuse.py`) from `common/rom.inc` and the sources; do not edit. '
             'Programs may call the undocumented routines inside the BASIC and KERNAL ROMs, '
             'but we keep evidence of what we use, and of the zero page each touches, '
             'so a program knows what to save and what it need not swap in and out '
             '(the user, 2026-12-13: "it\'s not really well documented anywhere"). '
             'The routines, their addresses and the RAM they read and write are settled in `common/rom.inc`, '
             'section 2; "(traced in c64disasm)" there marks lists we made by following the code in c64ref\'s c64disasm. '
             'Note BITS $68: FADD and all built on it (FOUT, LINPRT, LOG, ...) shift it in and need it 0, as BASIC keeps it. '
             'Later, our own implementation of a routine can come in behind a build define '
             '(say `ROM_OWN_FOUT`), for a machine without BASIC\'s ROM.\n')
    o.append(f'{len(used)} of the {len(und)} undocumented routines and tables are used, '
             f'by {sum(1 for p in uses if uses[p])} of the {len(uses)} programs.\n')
    o.append('## The undocumented routines used\n')
    o.append('| Name | Address | For | Reads | Writes | Used by |')
    o.append('|---|---|---|---|---|---|')
    for n in used:
        u = und[n]
        w = 'data, no RAM' if u['data'] else u['writes']
        o.append(f"| {n} | ${u['addr']:04X} | {u['for']} | {u['reads']} | {w} | {', '.join(users[n])} |")
    unused = [n for n in und if not users[n]]
    if unused: o.append(f"\nNot used: {', '.join(unused)}.\n")
    o.append('## By unit\n')
    o.append("The ROMs by functional unit (the KERNAL's are its source files'), with the entry points our programs use: "
             'these stay where they are in a patched ROM ([PATCH64.md](PATCH64.md)).\n')
    o.append('| Unit | Addresses | Bytes | What it does | Its RAM | Our entry points |')
    o.append('|---|---|---|---|---|---|')
    for name, lo, hi, text in units(rom):
        what, _, ram = text.strip().partition(' RAM: ')
        es = ' '.join(f"{n} ${und[n]['addr']:04X}" for n in sorted(used, key=lambda n: und[n]['addr']) if lo <= und[n]['addr'] <= hi)
        o.append(f"| {name} | ${lo:04X}-${hi:04X} | {hi - lo + 1} | {what} | {ram or '-'} | {es or '-'} |")
    o.append('')
    o.append('## By program\n')
    o.append('The zero page and low RAM (below $0400) the program\'s undocumented routines read or write, together.\n')
    o.append('| Program | Routines | Zero page and low RAM |')
    o.append('|---|---|---|')
    for p in uses:
        if not uses[p]: continue
        z = set()
        for n in uses[p]: z |= lowram(und[n]['reads'] + ' ' + und[n]['writes'])
        o.append(f"| {p} | {', '.join(uses[p])} | {ranges(z) or '-'} |")
    none = [p for p in uses if not uses[p]]
    if none: o.append(f"\nNone: {', '.join(none)}.\n")
    o.append('## The KERNAL jump table, by program\n')
    for p in kuses:
        if kuses[p]: o.append(f"- **{p}**: {' '.join(kuses[p])}")
    o.append('')
    o.append('## The languages\' sources\n')
    o.append('Their assembler takes plain addresses; JSR and JMP into $A000-$BFFF, $E000-$E4FF '
             'or an undocumented routine of rom.inc:\n')
    for name, (hits, _) in lang_hits.items():
        hs = '; '.join(f'{rn} ${v:04X} ({w})' for v, rn, w in hits) or 'none'
        o.append(f"- **{name}** ({', '.join(lang[name])}): {hs}")
    o.append('')
    if literal:
        o.append('## Bare ROM addresses in the run64 sources\n')
        o += [f'- {x}' for x in literal]
        o.append('')
    open(outp, 'w').write('\n'.join(o).rstrip('\n') + '\n')

if __name__ == '__main__':
    main()
