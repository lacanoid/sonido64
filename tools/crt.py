#!/usr/bin/env python3
"""crt.py BIN CRT NAME [TYPE]

Wraps an 8 KB ROM image (ROML, $8000) as a VICE .crt file: the 64-byte
header ("C64 CARTRIDGE", hardware TYPE, default 19 Magic Desk; EXROM
active, GAME inactive: an 8 KB cartridge) and one CHIP packet (ROM, bank 0,
$8000, 8 KB). KICK64 (cart/kick64.s, docs/CARTRIDGE.md).
"""
import struct, sys

src, dst, name = sys.argv[1:4]
hwtype = int(sys.argv[4]) if len(sys.argv) > 4 else 19
rom = open(src, 'rb').read()
if len(rom) != 0x2000:
    sys.exit(f'{src}: {len(rom)} bytes, not 8192')
hdr = (b'C64 CARTRIDGE   ' + struct.pack('>IHH', 0x40, 0x0100, hwtype)
       + bytes([0, 1, 0]) + bytes(5) + name.upper().encode('ascii')[:32].ljust(32, b'\0'))
chip = b'CHIP' + struct.pack('>IHHHH', 0x10 + len(rom), 0, 0, 0x8000, len(rom)) + rom
open(dst, 'wb').write(hdr + chip)
