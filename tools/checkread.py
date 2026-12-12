#!/usr/bin/env python3
"""checkread.py - the results of a checklist (docs/CHECKLIST.md), as the user
marked it in CHECKLIST on the C64: what to act on.

    checkread.py DISK.d81|DISK.d64 [NAME]   the list NAME (RELEASE.CHK) on
                                            the disk image, read with c1541
    checkread.py FILE [ANSWERS]             the list itself (PETSCII, or
                                            ASCII text; as SEND sends it), and
                                            its answers file (NAME.ANS, beside
                                            it: taken without being named)
On a disk image, NAME.ANS is read too when it is there: CHECKLIST 0.07
saves only the answers, in a small file beside the list (docs/CHECKLIST.md,
The answers file); they are applied to the list as CHECKLIST applies them.
    options: --ascii  print the whole list as ASCII text instead
             --all    list the items that work too

Prints the build first (the "#BUILD NAME Dn Vv" line CHECKLIST 0.04 writes
when it saves or sends: the disk's name, the drive it ran from, its
version), then the counts, then the items not understood [*] (the user did not
understand the question: rewrite it), broken [!], needing more work [←]
(works partly, CHECKLIST 0.19: the back arrow, PETSCII $5F; [/] as 0.18
wrote it is read the same), those that don't matter
[-] (done, briefly), those not sure [?], the
answers to the questions (a blank: four or more underscores, filled in as
_ANSWER_, shown as [ANSWER]), the notes ("    > " lines, joined: a note
typed longer than a line wraps onto more, CHECKLIST 0.18) on the other items, and the items
still open [ ], each under its heading.
"""
import glob, os, re, subprocess, sys, tempfile

def pet2asc(data):
    """PETSCII text (the lower and upper case set) -> ASCII: the inverse of
    tools/asc2pet.py ($41-$5A a-z, $C1-$DA and $61-$7A A-Z, $A4 _, $5F
    ←, CR a line end)."""
    out = []
    for c in data:
        if c == 0x0D:
            out.append('\n')
        elif c == 0x0A:
            pass
        elif 0x41 <= c <= 0x5A:
            out.append(chr(c + 0x20))
        elif 0xC1 <= c <= 0xDA:
            out.append(chr(c - 0x80))
        elif 0x61 <= c <= 0x7A:
            out.append(chr(c - 0x20))
        elif c == 0xA4:
            out.append('_')
        elif c == 0x5F:
            out.append('\u2190')        # the back arrow: [←] needs more work
        elif c == 0xA0:
            out.append(' ')
        elif 0x20 <= c <= 0x40 or c in (0x5B, 0x5D, 0x5E):   # ($5E: the up arrow, ^)
            out.append(chr(c))
        else:
            out.append('?')
    return ''.join(out)

LARR = '\u2190'     # the back arrow, PETSCII $5F: [←] needs more work

def text_of(data):
    """an ASCII (or UTF-8: the source's ←) list as text"""
    try:
        return data.decode('utf-8')
    except UnicodeDecodeError:
        return data.decode('latin-1')

def c1541():
    for p in sorted(glob.glob('/Applications/vice-*/bin/c1541')) + ['c1541']:
        if p == 'c1541' or os.path.exists(p):
            return p

def from_image(path, name, must=True):
    with tempfile.TemporaryDirectory() as d:
        out = os.path.join(d, 'list')
        for t in ',u', ',s', ',p':      # (c1541 wants the type)
            subprocess.run([c1541(), '-attach', path, '-read', name.lower() + t, out],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if os.path.exists(out):
                return open(out, 'rb').read()
        if must:
            sys.exit(f'{path}: no file "{name}" on it')
        return None

def ck(line):
    """A line's id: the sum CHECKLIST makes of its bytes (ck_line): 16 bits
    rotated left, each byte EORed in; never 0."""
    c = 0
    for b in line:
        c = ((c << 1) & 0xFFFF) | (c >> 15)
        c ^= b
    return c or 1

def ans_name(name):
    """NAME.CHK -> NAME.ANS (as CHECKLIST's ans_name)"""
    i = name.rfind('.')
    if i >= 0 and i >= len(name) - 4:
        return name[:i] + '.ANS'
    return name[:12] + '.ANS'

def apply_ans(chk, ans):
    """The list's bytes with the answers applied (CHECKLIST's load_ans,
    ans_rec, find_rec); and how many were dropped (their lines gone)."""
    lines = chk.split(b'\r')
    if lines and lines[-1] == b'':
        lines.pop()
    ids = [ck(l) for l in lines]
    dropped = 0

    def find(c, oi):
        own = [i for i, x in enumerate(ids) if x]
        if oi < len(own) and ids[own[oi]] == c:
            return own[oi]
        return next((i for i, x in enumerate(ids) if x == c), None)

    for rec in ans.split(b'\r'):
        if not rec:
            continue
        try:
            assert len(rec) >= 8 and rec[7:8] == b' ' and rec[:1] in (b'=', b'+')
            h = bytes(c & 0x7F for c in rec[1:7]).decode()
            c, oi = int(h[:4], 16), int(h[4:], 16)
        except (AssertionError, ValueError):
            dropped += 1
            continue
        text = rec[8:48]
        if rec[:1] == b'=':
            i = find(c, oi)
            if i is None:
                dropped += 1
            else:
                lines[i] = text
            continue
        if c == 0:
            i = 0
        else:
            a = find(c, oi)
            if a is None:
                dropped += 1
                continue
            i = a + 1
        while i < len(ids) and ids[i] == 0:
            i += 1
        lines.insert(i, text)
        ids.insert(i, 0)
    return b'\r'.join(lines) + b'\r', dropped

def is_item(l):
    return len(l) >= 3 and l[0] == '[' and l[2] == ']' and l[1] in ' xX\u2190/!?*-'

def is_note(l):
    return l.startswith('    >')

def is_run(l):
    """'    ^NAME ARGS': the program the entry is about (CHECKLIST runs it)"""
    return l.startswith('    ^')

def blank(l):
    """'q': a question not answered (a blank: 4 or more underscores), 'a':
    answered (the answer between two single underscores), None"""
    m = re.search(r'_{4,}', l)
    if m:
        return 'q'
    if re.search(r'(?<!_)_[^_]+_(?!_)', l):
        return 'a'
    return None

def answer(l):
    m = re.search(r'(?<!_)_([^_]+)_(?!_)', l)
    return m.group(1) if m else None

def parse(lines):
    """entries: dicts with state (' ' x ! ? or None: a question that is not
    an item), text (the lines joined), note, answers, questions, heading"""
    entries, heading, cur = [], '', None
    for i, l in enumerate(lines):
        nxt = lines[i + 1] if i + 1 < len(lines) else ''
        if nxt and set(nxt) <= set('-=') and len(nxt) >= 2 and not is_item(l):
            heading = l.strip()
            cur = None
            continue
        if is_item(l) or (not l.startswith('    ') and blank(l)):
            cur = dict(state=('\u2190' if l[1] == '/' else l[1].lower())    # ([/]: 0.18's)
                       if is_item(l) else None,
                       lines=[l[4:] if is_item(l) else l], note=None,
                       heading=heading, blanks=[])
            entries.append(cur)
            if blank(l):
                cur['blanks'].append((blank(l), l))
        elif cur and is_note(l):
            t = l[5:].strip()           # (a note's lines joined)
            cur['note'] = f"{cur['note']} {t}" if cur['note'] else t
        elif cur and is_run(l):
            cur['run'] = l[5:].strip()      # (not part of the text)
        elif cur and l.startswith('    ') and l.strip():
            cur['lines'].append(l.strip())
            if blank(l):
                cur['blanks'].append((blank(l), l))
        else:
            cur = None
    for e in entries:
        e['text'] = re.sub(r'(?<!_)_([^_]+)_(?!_)', r'[\1]',
                           ' '.join(x.strip() for x in e['lines']))
    return entries

def show(e, with_note=True):
    h = f'{e["heading"]}: ' if e['heading'] else ''
    s = f'  {h}{e["text"]}'
    if with_note and e['note']:
        s += f'\n      > {e["note"]}'
    return s

def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    if not args:
        sys.exit(__doc__)
    path = args[0]
    name = args[1] if len(args) > 1 else 'RELEASE.CHK'
    ans = None
    if path.lower().endswith(('.d64', '.d81', '.d71')):
        data = from_image(path, name)
        title = f'{path}: {name}'
        ans = from_image(path, ans_name(name), must=False)
        aname = ans_name(name)
    else:
        data = open(path, 'rb').read()
        title = path
        aname = args[1] if len(args) > 1 else os.path.splitext(path)[0] + '.ANS'
        for a in (aname, os.path.splitext(path)[0] + '.ans'):
            if os.path.exists(a):
                ans, aname = open(a, 'rb').read(), a
                break
    if ans is not None:
        data, dropped = apply_ans(data, ans)
        title += f' + {aname}' + (f' ({dropped} old answers dropped)' if dropped else '')
    if b'\r' in data or any(0xC1 <= c <= 0xDA for c in data):
        text = pet2asc(data)
    else:
        text = text_of(data)
    if '--ascii' in sys.argv:
        sys.stdout.write(text)
        return
    lines = text.split('\n')
    if lines and lines[-1] == '':
        lines.pop()
    builds = [l[len('#BUILD'):].strip() for l in lines if l.upper().startswith('#BUILD')]
    print('build: ' + (builds[0] if builds else '(no #BUILD line: saved by CHECKLIST before 0.04)'))
    entries = parse(lines)
    items = [e for e in entries if e['state'] is not None]
    n = {s: sum(e['state'] == s for e in items) for s in ' x\u2190!?*-'}
    print(f'{title}: {len(items)} items: {n["x"]} work [x], {n[LARR]} need more work [{LARR}], '
          f'{n["!"]} broken [!], '
          f'{n["?"]} not sure [?], {n["*"]} not understood [*], '
          f'{n["-"]} doesn\'t matter [-] (done), {n[" "]} open [ ]')

    def group(label, pick, with_note=True):
        es = [e for e in entries if pick(e)]
        if es:
            print(f'\n{label} ({len(es)})')
            for e in es:
                print(show(e, with_note))

    group('NOT UNDERSTOOD [*] (the question: rewrite it)', lambda e: e['state'] == '*')
    group('NEW FROM YOU (items the user added: "+ ")',
          lambda e: e['state'] is not None and e['text'].startswith('+ '))
    group('BROKEN [!]', lambda e: e['state'] == '!')
    group('NEEDS MORE WORK [\u2190] (works partly)', lambda e: e['state'] == '\u2190')
    group('NOT SURE [?]', lambda e: e['state'] == '?')
    qs = [(e, k, l) for e in entries if e['state'] != '-' for k, l in e['blanks']]
    if qs:
        print(f'\nANSWERS ({sum(k == "a" for _, k, _ in qs)} of {len(qs)})')
        for e, k, l in qs:
            h = f'{e["heading"]}: ' if e['heading'] else ''
            q = l[4:] if is_item(l) else l.strip()
            if k == 'a':
                q = re.sub(r'(?<!_)_([^_]+)_(?!_)', r'[\1]', q)
            print(f'  {h}{q}' + ('' if k == 'a' else '   (not answered)'))
    group('NOTES (on the other items)',
          lambda e: e['note'] and e['state'] not in ('!', '\u2190', '?', '*'))
    group("NEVER MIND [-] (done: not worth testing)",
          lambda e: e['state'] == '-', False)
    if '--all' in sys.argv:
        group('WORKS [x]', lambda e: e['state'] == 'x', False)
    group('OPEN [ ] (not tried)', lambda e: e['state'] == ' ', False)

if __name__ == '__main__':
    main()
