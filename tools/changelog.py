#!/usr/bin/env python3
"""The README's changelog: the last three releases of docs/CHANGELOG.md, each
entry's headline. Run by `make docindex`; the README's part from
"## Changelog" to its end (or the next "## ") is written anew."""
import os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
LAST = 3


def headline(e):
    """an entry's bold start, else its first sentence, without its notes in
    parentheses about who asked and when"""
    e = e.split('\n')[0][2:]
    m = re.match(r'\*\*((?:`[^`]*`|.)+?)\*\*(.*)', e)
    if m and len(m.group(1)) > 12:
        h = m.group(1).rstrip(' .:')
    else:                           # (**Fixed**: what)
        t = m.group(1).rstrip(':') + ':' + re.sub(r'^:?\s*(\([^()]*\))?:?', ' ', m.group(2)) if m else e
        t = re.split(r'(?<=[a-z0-9)`"])[.;](?=\s)', t)[0]
        h = re.sub(r'\s*\((?:the user|0\.8)[^()]*\)', '', t).rstrip(' .:')
    h = re.sub(r'\[([^\]]+)\]\([^)]+\)', r'\1', h)
    return '- ' + h


def main():
    log = open(os.path.join(ROOT, 'docs', 'CHANGELOG.md')).read()
    out = '## Changelog\n\nThe last releases; all of them, with the details: [docs/CHANGELOG.md](docs/CHANGELOG.md).\n'
    for part in log.split('\n## ')[1:1 + LAST]:
        title, body = part.split('\n', 1)
        out += '\n### ' + title + '\n'
        if not re.search(r'^### ', body, re.M):
            out += '\n'
        for g in re.split(r'(?:^|\n)### ', '\n' + body):   # by component, where the release is
            name, _, es = g.partition('\n')
            if name:
                out += '\n**' + name + '**\n\n'
            es = re.split(r'(?:^|\n)- ', es)[1:]
            if es:
                out += '\n'.join(headline('- ' + e) for e in es) + '\n'
    path = os.path.join(ROOT, 'README.md')
    s = open(path).read()
    i = s.index('## Changelog\n')
    j = s.find('\n## ', i + 5)
    new = s[:i] + out + (s[j:] if j >= 0 else '')
    if new != s:
        open(path, 'w').write(new)


main()
