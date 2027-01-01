#!/usr/bin/env python3
"""clay.py: CLAY64 (docs/languages/CLAY64.md) to ca65's assembler.

    python3 tools/clay.py [-d] [-m FIRST] NAME.clay OUT.s [INC ...]    constants from INC files too
"""
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from clay64.front import ClayError, Module     # noqa: E402
from clay64 import dense, native               # noqa: E402


def constants(files):
    out = {}
    for f in files:
        for m in re.finditer(r'^([A-Z][A-Z0-9_]*)\s*=\s*(\$[0-9A-Fa-f]+|\d+)\s*(?:;|$)', open(f, encoding='utf-8').read(), re.M):
            out[m[1]] = int(m[2][1:], 16) if m[2][0] == '$' else int(m[2])
    return out


def main(a):
    first, back = 'start', native
    if a[0] == '-d':                    # (all of it as byte code)
        back, a = dense, a[1:]
    if a[0] == '-m':                    # (another procedure than start is the first)
        first, a = a[1], a[2:]
    try:
        m = Module(open(a[0], encoding='utf-8').read(), os.path.basename(a[0]), constants(a[2:]), os.path.dirname(a[0]))
        open(a[1], 'w').write(back.Unit(m, first).asm())
    except ClayError as e:
        sys.exit(str(e))


if __name__ == '__main__':
    main(sys.argv[1:])
