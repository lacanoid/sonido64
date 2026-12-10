#!/usr/bin/env python3
"""Write a ca65 string define for a make setting:

    setdef.py FILE NAME VALUE   ->  FILE holds  .define NAME "VALUE"

The file is written only when its text changes, so make rebuilds what
includes it only when the setting does. Prints FILE (for $(shell ...)).
"""
import os, sys

path, name, value = sys.argv[1:4]
text = f'.define {name} "{value.upper()}"\n'
os.makedirs(os.path.dirname(path) or '.', exist_ok=True)
try:
    old = open(path).read()
except OSError:
    old = None
if old != text:
    open(path, 'w').write(text)
print(path)
