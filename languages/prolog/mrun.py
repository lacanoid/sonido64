"""PROLOG's part of manualtest.py: a block's lines are the program, as in a file, and are typed with numbers
in front; a line that begins with ?- is a question, and one that is a command (run, list, ...) is typed as it
is. What comes back is what PROLOG says, without the lines typed and without `ready.`. Each answer that may
have others gets a ; (at most 20), or with keys: those, then RETURN."""
import re
import ptest

LANG, EXT = 'prolog', '.PL'
TYPED = re.compile(r'\?-|(list|run|new|load|save|renum|dir|drive|help)\b(?!.*\.$)')


def answers(program, keys, files):
    """what came back for each line that is no program line"""
    disk = {(n if '.' in n else n + EXT).upper().encode(): ('S', ptest.petscii(t).replace('\n', '\r').encode('latin-1') + b'\r')
            for n, t in files.items()}
    lines, asked, n = [], [], 0
    for l in program.split('\n'):
        if TYPED.match(l):
            lines.append(l)
            asked.append(l)
        else:
            n += 10
            lines.append('%d %s' % (n, l))
    c = ptest.run(lines + ['bye'], keys=''.join(keys) + '\r' * 20 if keys else '', answers=0 if keys else 20,
                  disk=disk, steps=100_000_000)
    rest, out = '\n' + c.text.split('ready.\n', 1)[-1], []
    for l in asked + ['bye']:
        head, _, rest = rest.partition('\n' + l + '\n')
        out.append(head)
        rest = '\n' + rest
    out = [re.sub(r'\n\nready\.(?=\n|$)', '', x).strip('\n') + '\n' for x in out[1:]]
    return out if c.halt == 'returned' else out + ['[%s]\n' % c.halt]


def run(program, keys, files):
    return ''.join(answers(program, keys, files))
