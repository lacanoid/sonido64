#!/usr/bin/env python3
"""u64cfg.py NAME OUT: the Ultimate's per-title .cfg for a run64 disk (make u64
puts OUT beside the disk, run64-main.d81 + run64-main.cfg: tools/u64name.py).

The user, 2026-12-18: "add a .cfg file for the u64 used to start run64 disks.
in new firmware these can be placed alongside disk images or prg files and
autoload." Firmware 3.15 and later, "Run Disk" on an image: it mounts it, reads
the .cfg of the same name and applies it, then LOAD"*",8,1 and RUN
(1541ultimate v3.15a: filetypes/filetype_d64.cc runDisk_st,
userinterface/configio.cc S_load_associated_config). The format is the menu's
"Save to File" one: [store] lines, then Item=Value. Not written to flash, not
put back: the settings last until a reset from flash or power off (or until
the menu's Auto Save Config saves them). docs/DEVICES.md, The U64's .cfg.

Every item below is in the firmware's source with these exact names and
values (store and item names, enum choices; unknown ones are skipped by the
firmware, so the file does no harm on an Ultimate II). One table: every
disk's file is made from it; PER_DISK adds to it for one disk.
"""
import os, sys

COMMON = [
    # io/c64/c64.cc: c64_config, store "C64 and Cartridge Settings"
    ('C64 and Cartridge Settings', [
        ('RAM Expansion Unit', 'Enabled'),     # en_dis_geo: Disabled/Enabled/GeoRAM Mode
        ('REU Size', '16 MB'),                 # reu_size: 128 KB ... 16 MB
        ('Command Interface', 'Enabled'),      # en_dis: UCI ($DF1C), xdos64, SEND, NETUTIL, PALETTE
    ]),
    # u64/u64_config.cc: u64_cfg, store "U64 Specific Settings" (U64 only)
    ('U64 Specific Settings', [
        ('Mouse Mode', 'Mouse + Wheel'),       # mouse_modes: Cursor/Mouse/Mouse + Cursor/Mouse + Wheel
        ('Mouse Wheel Sensitivity', '1'),      # CFG_SCROLL_FACTOR 1-16: one pulse a notch (GUI.md, the wheel)
        # Turbo Control and CPU Speed left out (0.80): the user's firmware
        # refused "U64 Turbo Registers" ("not a valid choice for item Turbo
        # Control") and Run Disk then hung; without the .cfg it booted. The
        # U64's own turbo settings stay as the user set them.
    ]),
]
# a disk's own values, in place of COMMON's (or added)
PER_DISK = {
    # the plain disk (run64-plain.d64): the U64 as a stock C64, so what
    # the disk is for is what is tried: no REU, no command interface, no
    # turbo, a plain 1351 (u64_config.cc speed_regs "Off", mouse_modes)
    'run64-plain': [
        ('C64 and Cartridge Settings', [
            ('RAM Expansion Unit', 'Disabled'),
            ('Command Interface', 'Disabled'),
        ]),
        ('U64 Specific Settings', [
            ('Mouse Mode', 'Mouse'),
        ]),
    ],
}


def settings(stem):
    stores = {s: dict(items) for s, items in COMMON}
    for s, items in PER_DISK.get(stem, []):
        stores.setdefault(s, {}).update(items)
    return {s: list(d.items()) for s, d in stores.items()}


def main():
    out = sys.argv[2]           # (argv[1]: the disk's name on the Ultimate, without .d64/.d81)
    stem = os.path.splitext(os.path.basename(out))[0]
    lines = [f'; run64: {stem} (tools/u64cfg.py; docs/DEVICES.md)']
    for store, items in settings(stem).items():
        lines.append(f'[{store}]')
        lines += [f'{k}={v}' for k, v in items]
        lines.append('')
    # CR LF as the menu's own files are read; a last line end (3.15a reads
    # no line without one)
    with open(out, 'w', newline='\r\n') as f:
        f.write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
