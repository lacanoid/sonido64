#!/usr/bin/env python3
"""fbread.py FILE [FILE ...]
The feedback sent or saved from the C64 (common/feedback.inc, docs/FEEDBACK.md),
read: for each record the program and its version, the build (the disk's
name and drive), the text typed (up to 198 characters, in lines of 70),
then the screen as it was, 25 lines.

FILE: a record sent to the Ultimate (FEEDBACK-0.58-nnn.FBK, as tools/u64get.py
fetches it), the file FEEDBACK copied off a disk (records one after
another), or a disk image (.d64, .d81): its file FEEDBACK is found and read,
even when it was left open (a "*SEQ": VICE's image as it was at the quit).
"""
import os, sys, textwrap

MAGIC = b'RUN64 FEEDBACK '


def petscii(b):
    """PETSCII (upper case) as text"""
    out = []
    for c in b:
        if 0x20 <= c <= 0x5F:
            out.append(chr(c))
        elif 0xC1 <= c <= 0xDA:
            out.append(chr(c - 0x80))
        else:
            out.append('.')
    return ''.join(out)


def scr(c):
    """A screen code as a character. $80-$FF: $80 + a screen code, the text
    of chars14_mac and the ROM font's reversed (as the programs write it).
    Below $80: chars14_mac's pieces of the UI as symbols, its overlined
    letters ($40-$7F) as letters, else the ROM font's plain text."""
    sym = {0x05: '^', 0x06: 'v', 0x25: '|', 0x32: '=', 0x34: 'o', 0x35: '*',
           0x38: '(', 0x39: '@', 0x3A: '-'}
    if c < 0x80 and c in sym:
        return sym[c]
    if 0x40 <= c <= 0x5F:
        return chr(c)
    if 0x60 <= c <= 0x7F:
        return chr(c - 0x40)
    t = c & 0x7F
    if t == 0:
        return '@'
    if t < 0x20:
        return chr(t + 0x40)              # A-Z [ £ ] ^ _
    if t < 0x40:
        return chr(t)                     # space, digits, punctuation
    if t < 0x60:
        return chr(t + 0x20)              # chars14_mac's lower case
    return '#'


def records(data):
    """[(fields, screen)] from the bytes of one or more records"""
    out, i = [], 0
    while True:
        j = data.find(MAGIC, i)
        if j < 0:
            break
        lines, k = [], j
        for _ in range(4):
            e = data.find(b'\r', k)
            if e < 0:
                return out
            lines.append(data[k:e])
            k = e + 1
        out.append((lines, data[k:k + 1000]))
        i = k + 1000
    return out


def report(lines, screen):
    kind, prog, build, line = (petscii(x) for x in lines)
    text = textwrap.wrap(line, 70) or ['']
    w = [f'program: {prog}', f'build:   {build.strip() or "(the disk name not read)"}',
         f'text:    {text[0]}'] + [f'         {t}' for t in text[1:]] + [ f'({kind})', 'screen:', '+' + '-' * 40 + '+']
    for r in range(25):
        row = screen[r * 40:r * 40 + 40]
        w.append('|' + ''.join(scr(c) for c in row).ljust(40) + '|')
    w.append('+' + '-' * 40 + '+')
    if len(screen) < 1000:
        w.append(f'(the screen cut short: {len(screen)} bytes)')
    return '\n'.join(w)


# --- disk images: the file FEEDBACK
def d64_offset(t, s):
    spt = [21] * 17 + [19] * 7 + [18] * 6 + [17] * 10
    return (sum(spt[:t - 1]) + s) * 256


def from_image(path):
    img = open(path, 'rb').read()
    d81 = path.lower().endswith('.d81')
    off = (lambda t, s: ((t - 1) * 40 + s) * 256) if d81 else d64_offset
    t, s = (40, 3) if d81 else (18, 1)
    seen = set()
    while t and (t, s) not in seen:
        seen.add((t, s))
        sec = img[off(t, s):off(t, s) + 256]
        for e in range(8):
            ent = sec[e * 32:e * 32 + 32]
            name = ent[5:21].rstrip(b'\xa0')
            if ent[2] & 7 == 1 and name == b'FEEDBACK':
                return chain(img, off, ent[3], ent[4])
        t, s = sec[0], sec[1]
    sys.exit(f'{path}: no file FEEDBACK')


def chain(img, off, t, s):
    data, seen = b'', set()
    while t and (t, s) not in seen:
        seen.add((t, s))
        sec = img[off(t, s):off(t, s) + 256]
        if sec[0]:
            data += sec[2:]
        else:
            data += sec[2:sec[1] + 1]
        t, s = sec[0], sec[1]
    return data


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    for path in sys.argv[1:]:
        if path.lower().endswith(('.d64', '.d81')):
            data = from_image(path)
        else:
            data = open(path, 'rb').read()
        recs = records(data)
        if not recs:
            print(f'{path}: no feedback record in it')
        for n, (lines, screen) in enumerate(recs, 1):
            if len(recs) > 1:
                print(f'== {os.path.basename(path)}: {n} of {len(recs)}')
            print(report(lines, screen))


if __name__ == '__main__':
    main()
