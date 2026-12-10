#!/usr/bin/env python3
"""lines.py - a text file of numbered lines ("10 DIR $%") made into a
resource (docs/RESOURCES.md): numbered lines, linked as BASIC keeps a
program, not tokenized.

    lines.py IN.txt OUT.prg [ADDR]    a resource file: a PRG at ADDR
                                      (hex, default A000, txed64's), the
                                      links set for it
    lines.py IN.txt OUT.inc LABEL [ONLY]
                                      the same lines as ca65 source, at
                                      LABEL, the links as labels (a
                                      program's built-in copy; with
                                      ONLY, only the lines whose first
                                      character is in it, as "A-Z": a
                                      program file's commands)

Lines are upper case ASCII (PETSCII is the same for them); blank lines
are skipped; a line without a number is an error.
"""
import re, sys

def read(path):
    out = []
    for n, line in enumerate(open(path, encoding='ascii'), 1):
        line = line.rstrip('\r\n')
        if not line.strip():
            continue
        m = re.match(r'\s*(\d+) ?(.*)$', line)
        if not m:
            sys.exit(f'{path}:{n}: no line number')
        num, text = int(m.group(1)), m.group(2)
        if num > 63999 or (out and num <= out[-1][0]):
            sys.exit(f'{path}:{n}: line number out of order')
        if any(c.islower() for c in text):
            sys.exit(f'{path}:{n}: lower case (the C64 shows upper case)')
        if len(text) > 250:
            sys.exit(f'{path}:{n}: longer than 250 characters')
        out.append((num, text.encode('ascii')))
    return out

def prg(lines, addr):
    body = bytearray()
    for num, text in lines:
        nxt = addr + len(body) + 4 + len(text) + 1
        body += bytes([nxt & 255, nxt >> 8, num & 255, num >> 8]) + text + b'\0'
    body += b'\0\0'
    return bytes([addr & 255, addr >> 8]) + bytes(body)

def inc(lines, label):
    s = [f'; made by tools/lines.py from the resource\'s text: do not edit', f'{label}:']
    for i, (num, text) in enumerate(lines):
        s.append(f'        .word {label}_{i + 1}, {num}')
        s.append('        .byte ' + ', '.join(f'${b:02X}' for b in text + b'\0'))
        s.append(f'{label}_{i + 1}:')
    s.append('        .word 0')
    return '\n'.join(s) + '\n'

if __name__ == '__main__':
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    lines = read(sys.argv[1])
    out = sys.argv[2]
    if out.endswith('.inc'):
        # (the built-in copy without its comments: they are for the file)
        if len(sys.argv) > 4:
            only = re.compile('[' + sys.argv[4] + ']')
            lines = [l for l in lines if only.match(l[1].lstrip().decode())]
        else:
            lines = [l for l in lines if not l[1].lstrip().startswith(b';')]
        open(out, 'w').write(inc(lines, sys.argv[3] if len(sys.argv) > 3 else 'lines'))
    else:
        open(out, 'wb').write(prg(lines, int(sys.argv[3], 16) if len(sys.argv) > 3 else 0xA000))
