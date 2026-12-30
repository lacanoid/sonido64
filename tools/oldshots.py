#!/usr/bin/env python3
"""oldshots.py: how the programs looked before: docs/img/old/ and its page,
docs/EVOLUTION.md, the newest release on top (the user: "keep some old
screenshots in some folder so we can look at evolution"). What the page shows is
written in docs/img/evolution.txt: for each release its few interesting pictures.

    oldshots.py         the page, from the pictures there
    oldshots.py --git   first every older picture in git's history that is
                        not there yet (docs/img/screens, docs/img/programs)

A picture is NAME-RELEASE.png (0.60: before the file RELEASE there was a
date, NAME-1210.png: 10 December 2026). One a release: the last. keep() is
for screenshots.py: the picture it is about to take again goes there when it
is of an earlier release.
"""
import os, re, shutil, subprocess, sys

TOP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OLD = os.path.join(TOP, 'docs/img/old')
NOW = os.path.join(TOP, 'docs/img/programs')
SCREENS = 'docs/img/screens'
# an old name -> the program's name today
NAMES = {'sonido64': 'kling', 'sonido64_ideas': 'kling_ideas', 'minibench': 'bench', 'clock': 'alarmclock',
         'network': 'netutil', 'network_noult': 'netutil_noult', 'harmonic': 'harmonix', 'clock-faces': 'clockfaces'}

def git(*a, text=True):
    return subprocess.run(['git', '-C', TOP, *a], capture_output=True, text=text, check=True).stdout


def release(commit):
    """the release a commit belongs to; before RELEASE was a file: month and day"""
    try:
        return re.search(r'[\d.]+', git('show', commit + ':RELEASE'))[0]
    except (subprocess.CalledProcessError, TypeError):
        return git('log', '-1', '--format=%ad', '--date=format:%m%d', commit).strip()


def today():
    return re.search(r'[\d.]+', open(os.path.join(TOP, 'RELEASE')).read())[0]


def put(name, rel, data):
    os.makedirs(OLD, exist_ok=True)
    with open(os.path.join(OLD, '%s-%s.png' % (NAMES.get(name, name), rel)), 'wb') as f:
        f.write(data)


def keep(name):
    """docs/img/programs/NAME.png is taken again: kept if it is of an earlier release"""
    p = os.path.join(NOW, name + '.png')
    c = git('log', '-1', '--format=%h', '--', p).strip() if os.path.exists(p) else ''
    if c and release(c) != today():
        put(name, release(c), open(p, 'rb').read())


def from_git():
    out = git('log', '--reverse', '--format=@%h', '--diff-filter=AMR', '--name-only', '--', SCREENS, 'docs/img/programs')
    c = ''
    for line in out.split('\n'):
        if line.startswith('@'):
            c = line[1:]
        elif line.endswith('.png'):
            r = release(c)
            if r != today():
                put(os.path.basename(line)[:-4], r, git('show', '%s:%s' % (c, line), text=False))


def news():
    """docs/img/evolution.txt: `= RELEASE words`, then `PICTURE | words` lines, the newest release first"""
    out = []
    for line in open(os.path.join(TOP, 'docs/img/evolution.txt')):
        line = line.strip()
        if line.startswith('= '):
            r, _, w = line[2:].partition(' ')
            out.append((r, w, []))
        elif line and not line.startswith('#'):
            n, _, w = line.partition(' | ')
            out[-1][2].append((n, w))
    return out


def picture(n, r):
    """as it was in release r: kept by keep(), else still today's"""
    if n[0] == '@':
        return 'img/' + n[1:]
    for p in ('img/old/%s-%s.png' % (n, r), 'img/programs/%s.png' % n):
        if os.path.exists(os.path.join(TOP, 'docs', p)):
            return p
    sys.exit('evolution.txt: no picture ' + n)


def page():
    dates = dict(re.findall(r'^## ([\d.]+) \((\d{4}-\d\d-\d\d)\)', ''.join(open(os.path.join(TOP, f'docs/CHANGELOG{x}.md')).read() for x in ('', '-OLD')), re.M))
    out = ['# How run64 grew, in pictures', '',
           'The newest on top. Every program as it is today: [SCREENSHOTS.md](SCREENSHOTS.md); all that changed, in words: '
           '[CHANGELOG.md](CHANGELOG.md).', '',
           '<!-- made by tools/oldshots.py from img/evolution.txt: write there -->', '']
    count = 0
    for r, w, pics in news():
        day = dates.get(r) or ('2026-%s-%s' % (r[:2], r[2:]) if '.' not in r else 'in progress, December 2026')
        out += ['## %s' % (r + ' (' + day + ')' if '.' in r else day), '', w, '', '<table>']
        for i in range(0, len(pics), 2):
            out.append('<tr>')
            for n, words in pics[i:i + 2]:
                p = picture(n, r)
                out.append('<td width="50%%" valign="top"><a href="%s"><img src="%s" alt="%s" width="400"></a><br>%s</td>'
                           % (p, p, words.replace('"', "'"), words))
            out.append('</tr>')
        out += ['</table>', '']
        count += len(pics)
    with open(os.path.join(TOP, 'docs/EVOLUTION.md'), 'w') as f:
        f.write('\n'.join(out))
    print('docs/EVOLUTION.md:', count, 'pictures')


if __name__ == '__main__':
    if '--git' in sys.argv:
        from_git()
    page()
