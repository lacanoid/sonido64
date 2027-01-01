"""manualtest.py: runs the examples of the reference manuals (docs/languages/manuals/NAME.md)
in the simulator, so that what they show is true.

    python3 manualtest.py NAME [N ...]     all examples of a manual, or those with these numbers
    python3 manualtest.py NAME -v N        what example N printed

An example is a code block whose next block is ```text: what it prints. Every line of that must come
in the output, one right after the other (spaces at the ends do not count); a line `...` stands for any lines
left out. A block with no ```text after it is not run. Before a block, HTML comments (not seen on the page):

    <!-- keys: 5 | 7 -->     what is typed while it runs, a line each
    <!-- file: SHAPES -->    the block is a file on the disk for the examples after it
    <!-- skip: why -->       not run

The language's own part is mrun.py in its folder: LANG, the fences' name; run(program, keys, files) ->
the output as text, program the block's text and files {name: text}; optional, EXT for the files."""
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = {'FORTRAN': '.', 'COBOL': 'cobol', 'APL': 'apl', 'FORTH': 'forth', 'ALJABR64': 'aljabr', 'XBASE': 'xbase',
          'CBASIC': 'cbasic', 'MASM64': 'masm', 'SNOBOL': 'snobol', 'PROLOG': 'prolog'}


def blocks(text):
    """[(line number, fence name, text, {comment: value})]"""
    out, notes, lines, i = [], {}, text.split('\n'), 0
    while i < len(lines):
        l = lines[i]
        m = re.match(r'<!-- (\w+): (.*?) -->', l)
        if m:
            notes[m[1]] = m[2]
        elif l.startswith('```'):
            j = i + 1
            while not lines[j].startswith('```'):
                j += 1
            out.append((i + 1, l[3:].strip(), '\n'.join(lines[i + 1:j]), notes))
            notes, i = {}, j
        elif l.strip():
            notes = {}
        i += 1
    return out


def found(want, got):
    """want's lines in got's, one after the other; '...' any lines between"""
    got = [l.rstrip() for l in got.split('\n')]
    at = 0
    for part in re.split(r'^\.\.\.$', want, flags=re.M):
        part = [l.rstrip() for l in part.strip('\n').split('\n')]
        if part == ['']:
            continue
        for k in range(at, len(got) - len(part) + 1):
            if got[k:k + len(part)] == part:
                at = k + len(part)
                break
        else:
            return False
    return True


def main():
    name, rest = sys.argv[1], sys.argv[2:]
    verbose, only = '-v' in rest, {int(x) for x in rest if x.isdigit()}
    d = os.path.join(HERE, FOLDER[name])
    os.chdir(d)
    sys.path[:0] = [d, HERE]
    sys.path.append(os.path.join(HERE, 'aljabr'))
    import mpushim
    mpushim.install()                       # (py65's stand-in, when it is not installed)
    spec = importlib.util.spec_from_file_location('mrun', os.path.join(d, 'mrun.py'))
    lang = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(lang)
    bl = blocks(open(os.path.join(HERE, '..', 'docs', 'languages', 'manuals', name + '.md'), encoding='utf-8').read())
    files, n, fails, alone = {}, 0, 0, 0
    for k, (line, fence, text, notes) in enumerate(bl):
        if fence != lang.LANG:
            continue
        if 'file' in notes:
            files[notes['file']] = text
        if 'skip' in notes or k + 1 == len(bl) or bl[k + 1][1] != 'text':
            alone += 'file' not in notes
            continue
        n += 1
        if only and n not in only:
            continue
        keys = [x.strip() for x in notes['keys'].split('|')] if 'keys' in notes else []
        got = lang.run(text, keys, dict(files))
        ok = found(bl[k + 1][2], got)
        fails += not ok
        if verbose or not ok:
            print('%d, line %d: %s\n%s\n--- it printed:\n%s\n' % (n, line, 'ok' if ok else 'FAIL', bl[k + 1][2], got[-1500:]))
    print('%s: %d examples, %d without output, FAILURES: %d' % (name, n, alone, fails))
    sys.exit(fails > 0)


main()
