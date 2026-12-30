#!/usr/bin/env python3
"""u64cfg.py OUT: the Ultimate's settings for run64, one file, run64.cfg
(make u64 puts it into run64's folder there; the user, 2026-12-30: "only one
.cfg file for the entire run64, with 8 voices and REU").

Firmware 3.15 and later: RUN64 run from the Ultimate's menu applies the .cfg
of its own name first (1541ultimate v3.15a: userinterface/configio.cc,
S_load_associated_config); on the file itself the menu can load it too. The
format is the menu's "Save to File" one: [store] lines, then Item=Value. Not
written to flash: they last until a reset from flash or power off.
docs/DEVICES.md, The U64's .cfg.

Every item below is in the firmware's source with these exact names and
values; unknown ones are skipped (so it does no harm on an Ultimate II).
"""
import sys

SETTINGS = [
    # io/c64/c64.cc: c64_config, store "C64 and Cartridge Settings"
    ('C64 and Cartridge Settings', [
        ('RAM Expansion Unit', 'Enabled'),     # en_dis_geo: Disabled/Enabled/GeoRAM Mode
        ('REU Size', '16 MB'),                 # reu_size: 128 KB ... 16 MB
        ('Command Interface', 'Enabled'),      # en_dis: UCI ($DF1C), xdos64, SEND, NETUTIL, PALETTE
    ]),
    # u64/u64_config.cc: u64_sid_addressing_cfg. Each UltiSID at four
    # addresses: $D400 $D420 $D440 $D460 and $D500 ... $D560, 8 SIDs, 24
    # voices (common/sidfind.inc finds them). The sockets are left as they are
    ('SID Addressing', [
        ('UltiSID 1 Address', '$D400'),
        ('UltiSID 2 Address', '$D500'),
        ('UltiSID Range Split', '1/4 (A5,A6)'),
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


def main():
    lines = ['; run64: REU, 8 SIDs, the mouse (tools/u64cfg.py; docs/DEVICES.md)']
    for store, items in SETTINGS:
        lines.append(f'[{store}]')
        lines += [f'{k}={v}' for k, v in items]
        lines.append('')
    # CR LF as the menu's own files are read; a last line end (3.15a reads
    # no line without one)
    with open(sys.argv[1], 'w', newline='\r\n') as f:
        f.write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    main()
