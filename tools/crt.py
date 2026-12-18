#!/usr/bin/env python3
"""crt.py BIN CRT NAME [TYPE]

Wraps an 8 KB ROM image (ROML, $8000) as a VICE .crt file: the 64-byte
header ("C64 CARTRIDGE", hardware TYPE, default 19 Magic Desk; EXROM
active, GAME inactive: an 8 KB cartridge) and one CHIP packet (ROM, bank 0,
$8000, 8 KB). KICK64 (cart/kick64.s, docs/CARTRIDGE.md). BIN+BIN2...:
more 8 KB banks, a CHIP packet each (banks 1, 2 ...: KICK64's DEV=1
bank 1, cart/kick64d.s).

TYPE c128: a C128 external function ROM of 16 or 32 KB ("C128 CARTRIDGE",
version 2.0, hardware 0: generic, as VICE's cartconv -t c128 writes it),
one CHIP packet per 16 KB, at $8000 and $C000. KICK128 (cart/kick128.s).
"""
import struct, sys

src, dst, name = sys.argv[1:4]
hwtype = sys.argv[4] if len(sys.argv) > 4 else '19'
rom = b''.join(open(f, 'rb').read() for f in src.split('+'))
name = name.upper().encode('ascii')[:32].ljust(32, b'\0')
if hwtype == 'c128':
    if len(rom) not in (0x4000, 0x8000):
        sys.exit(f'{src}: {len(rom)} bytes, not 16 or 32 KB')
    hdr = b'C128 CARTRIDGE  ' + struct.pack('>IHH', 0x40, 0x0200, 0) + bytes(8) + name
    chips = [(0x8000 + o, rom[o:o + 0x4000]) for o in range(0, len(rom), 0x4000)]
else:
    if len(rom) % 0x2000 or not rom:
        sys.exit(f'{src}: {len(rom)} bytes, not 8 KB banks')
    hdr = (b'C64 CARTRIDGE   ' + struct.pack('>IHH', 0x40, 0x0100, int(hwtype))
           + bytes([0, 1, 0]) + bytes(5) + name)
    chips = [(0x8000, rom[o:o + 0x2000]) for o in range(0, len(rom), 0x2000)]
out = hdr + b''.join(b'CHIP' + struct.pack('>IHHHH', 0x10 + len(c), 0,
                                           0 if hwtype == 'c128' else i, a, len(c)) + c
                     for i, (a, c) in enumerate(chips))
open(dst, 'wb').write(out)
