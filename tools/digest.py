#!/usr/bin/env python3
"""digest.py [DIR] [--state FILE] [--all]
What is new in the results fetched from the Ultimate (build/results/, by
tools/u64get.py), in a few lines, for reading at a glance:
  .FBK  one line a feedback record: the program and what was typed
  .CHK  a checklist: its counts, and only what changed since the checklist
        before it: marks set or changed, notes, answers, the user's own items
  .RES  ISHOWSPEED's results: the drive and the tests timed
  empty files (a failed send) counted, not listed
A file is new when it was not digested before: the names digested, and each
checklist's marks, are kept in FILE (--state, else DIR/.digest-seen.json).
--all: everything again, as if nothing had been digested.
"""
import json, os, re, sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
import checkread, fbread                                    # noqa: E402

STATE = {' ': '[ ]', 'x': '[x]', '!': '[!]', '?': '[?]', '*': '[*]', '-': '[-]', '\u2190': '[\u2190]', '/': '[\u2190]', '~': '[~]'}   # ('/': 0.18's)


def chk_entries(path):
    """{key: (state, text, note, answers)} of a .CHK file (its .ANS applied
    when one is beside it), and its #BUILD"""
    data = open(path, 'rb').read()
    for a in (os.path.splitext(path)[0] + '.ANS', os.path.splitext(path)[0] + '.ans'):
        if os.path.exists(a):
            data, _ = checkread.apply_ans(data, open(a, 'rb').read())
            break
    if b'\r' in data or any(0xC1 <= c <= 0xDA for c in data):
        text = checkread.pet2asc(data)
    else:
        text = checkread.text_of(data)
    lines = text.split('\n')
    build = next((l[6:].strip() for l in lines if l.upper().startswith('#BUILD')), '')
    out = {}
    for e in checkread.parse(lines):
        key = (e['heading'] + ': ' + e['text'])[:120]
        answers = [checkread.answer(l) for k, l in e['blanks'] if k == 'a']
        out[key] = (e['state'], e['text'], e['note'] or '', [a for a in answers if a])
    return out, build


def short(s, n=70):
    return s if len(s) <= n else s[:n - 1] + '…'


def digest_chk(path, prev, prev_build):
    """the lines for a checklist; PREV the marks of the one before (a new
    release's list starts with every mark open: going back to [ ] is said
    only within one build)"""
    cur, build = chk_entries(path)
    items = [v for v in cur.values() if v[0] is not None]
    n = {s: sum(v[0] == s for v in items) for s in STATE}
    head = (f'CHK {os.path.basename(path)} ({build or "no build"}): {len(items)} items, '
            + ', '.join(f'{n[s]} {STATE[s]}' for s in 'x\u2190!?*-~' if n[s]) + f', {n[" "]} open')
    w = [head]
    for key, (st, text, note, ans) in cur.items():
        p = prev.get(key)
        pst, pnote, pans = (p[0], p[2], p[3]) if p else (' ' if st is not None else None, '', [])
        label = short(key)
        if text.startswith('+ ') and not p:
            w.append(f'  NEW ITEM {STATE.get(st, "")} {short(text)}')
        elif st != pst and st is not None and (st != ' ' or build == prev_build):
            w.append(f'  {STATE.get(pst, "   ")}->{STATE[st]} {label}')
        if note and note != pnote:
            w.append(f'      > {short(note, 90)}')
        if ans and ans != pans:
            w.append(f'      answered: {", ".join(ans)}  ({short(key, 50)})')
    if len(w) == 1:
        w.append('  (no changes since the checklist before)')
    return w, {k: list(v) for k, v in cur.items()}, build


def digest_fbk(path):
    data = open(path, 'rb').read()
    w = []
    for lines, _screen in fbread.records(data):
        _kind, prog, _build, line = (fbread.petscii(x) for x in lines)
        w.append(f'FBK {prog.strip()}: {line.strip() or "(empty)"}')
    return w or [f'FBK {os.path.basename(path)}: (no record found)']


def digest_res(path):
    txt = path + '.txt'
    if os.path.exists(txt):
        rows = [l for l in open(txt).read().splitlines() if l.startswith('| ') and '---' not in l]
        if len(rows) > 1:
            drive = rows[1].split('|')[1].strip()
            return [f'RES {os.path.basename(path)}: {drive}: {len(rows) - 1} tests '
                    '(the table: ' + os.path.basename(txt) + ')']
    return [f'RES {os.path.basename(path)}']


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    d = args[0] if args else os.path.join(os.path.dirname(TOOLS), 'build', 'results')
    sp = os.path.join(d, '.digest-seen.json')
    if '--state' in sys.argv:
        sp = sys.argv[sys.argv.index('--state') + 1]
        args = [a for a in args if a != sp]
        d = args[0] if args else d
    st = {'seen': [], 'chk': {}}
    if os.path.exists(sp) and '--all' not in sys.argv:
        st = json.load(open(sp))
    seen = set(st['seen'])
    files = [f for f in os.listdir(d) if os.path.isfile(os.path.join(d, f))
             and re.search(r'\.(chk|fbk|res)(~\d+)?$|~\d+\.(chk|fbk|res)$', f, re.I)]
    files.sort(key=lambda f: os.path.getmtime(os.path.join(d, f)))
    new = [f for f in files if f not in seen]
    empty = [f for f in new if os.path.getsize(os.path.join(d, f)) == 0]
    out = []
    if empty:
        out.append(f'{len(empty)} empty file(s) (a failed send): {empty[0]} ... {empty[-1]}')
    for f in new:
        p = os.path.join(d, f)
        if f in empty:
            continue
        if '.chk' in f.lower():
            w, st['chk'], st['build'] = digest_chk(p, {k: tuple(v) for k, v in st['chk'].items()},
                                                   st.get('build', ''))
        elif '.fbk' in f.lower():
            w = digest_fbk(p)
        else:
            w = digest_res(p)
        out += w
    print('\n'.join(out) if out else f'nothing new in {d}')
    st['seen'] = sorted(seen | set(new))
    json.dump(st, open(sp, 'w'))


if __name__ == '__main__':
    main()
