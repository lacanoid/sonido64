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
    lines.py --stub IN.txt OUT.prg [ADDR]
                                      the same, its first line 0
                                      PRINT"RUN64 RESOURCE":END
                                      (tokenized: a resource file loaded
                                      and RUN as a program says what it
                                      is; readers pass it over, its
                                      first byte a token, -APPS's
                                      ap_line among them)
    lines.py --rem IN.txt OUT.inc     an app's resource lines as BASIC
                                      REM lines, for its NAME.R64 (docs/
                                      RESOURCES.md, Apps as NAME.R64):
                                      R64_LEN, their bytes, and the macro
                                      r64_lines that proginfo.inc's
                                      prog_info puts after the SYS line;
                                      notes (;) and ^ lines are left out
                                      (the program is the file itself)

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

REM = 0x8F                      # BASIC's REM token
STUB = (0, b'\x99"RUN64 RESOURCE":\x80')  # 0 PRINT"RUN64 RESOURCE":END

def rem_inc(lines):
    lines = [l for l in lines if l[1][:1] not in (b';', b'^')]
    for num, _ in lines:
        if num <= 20:
            sys.exit('--rem: line numbers from 21 (10 is the SYS, 20 the letters)')
    size = sum(4 + 1 + len(t) + 1 for _, t in lines)
    s = ['; made by tools/lines.py --rem from the app\'s resource lines: do not edit',
         f'R64_LEN = {size}', '.macro r64_lines']
    for i, (num, text) in enumerate(lines):
        s.append(f'        .word r64_l{i + 1}, {num}')
        s.append('        .byte ' + ', '.join(f'${b:02X}' for b in bytes([REM]) + text + b'\0'))
        s.append(f'r64_l{i + 1}:')
    s.append('.endmacro')
    return '\n'.join(s) + '\n'

if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == '--rem':
        if len(sys.argv) != 4:
            sys.exit(__doc__)
        open(sys.argv[3], 'w').write(rem_inc(read(sys.argv[2])))
        sys.exit()
    stub = len(sys.argv) > 1 and sys.argv[1] == '--stub'
    if stub:
        del sys.argv[1]
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    lines = read(sys.argv[1])
    if stub:
        if lines and lines[0][0] == 0:
            sys.exit('--stub: line 0 is the stub\'s')
        lines.insert(0, STUB)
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
