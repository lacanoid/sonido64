#!/usr/bin/env python3
"""u64name.py FILE: the name a build's file gets on the Ultimate (make u64):
the disks RUN64-..., e.g. build/sonido64.d81 -> run64-main.d81, build/midi.d81
-> run64-midi.d81, build/plain.d64 -> run64-plain.d64, build/c128.d81 ->
run64-c128.d81; anything else (kick64.crt) its own name."""
import os, sys
base = os.path.basename(sys.argv[1]).lower()
stem, ext = os.path.splitext(base)
if ext in ('.d64', '.d71', '.d81'):
    stem = {'sonido64': 'main'}.get(stem, stem)
    print(f'run64-{stem}{ext}')
else:
    print(base)
