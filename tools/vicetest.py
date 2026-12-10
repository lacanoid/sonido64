#!/usr/bin/env python3
"""Drive Sonido64 in VICE through the binary monitor, for tests.

    vicetest.py X64SC PRG LBL MODEL SCRIPT

MODEL is pal or ntsc. SCRIPT is a list of steps separated by ';':
    wait S        let the emulator run S seconds (real time)
    key TEXT      type TEXT (PETSCII; \\r = RETURN, \\x03 = STOP)
    mem LABEL N   print N bytes at LABEL (from the ld65 -Ln label file)
    peek ADDR N   print N bytes at a hex address
    poke ADDR B.. write hex bytes at a label or hex address
    fake_ports    read_ports copies $02A7 (port 2), $02A8 (port 1), $02A9
                  (POT X), $02AA (POT Y) instead: tests set those bytes
    screen        print the text screen
    regs          print the CPU's registers
    sprite ADDR   print the 24 x 21 sprite at a hex address (# = set)
PRG may be a .d64 (a copy: the test writes to it); VICE then autostarts
its first file, with the drive emulated exactly.
MODEL is pal or ntsc, then any further VICE options after commas;
"rom" there: the program uses the ROM font (umon64), waited for by its name.
The program has started when the title is on screen. The screen is read
as text with the chars14_mac layout (UI pieces as symbols: o/* check box,
(/@ radio button, ^ v arrows).
"""
import os
import socket, struct, subprocess, sys, time

x64, prg, lbl, model, script = sys.argv[1:6]
labels = {}
for line in open(lbl):
    _, addr, name = line.split()
    labels[name.lstrip('.')] = int(addr, 16)

PORT = 6510
opts = model.split(',')       # "pal" or e.g. "pal,-sidenginemodel,257"
vice = subprocess.Popen([x64, '-default', '-' + opts[0]] + [o for o in opts[1:] if o not in ('sound', 'rom')] + ([] if 'sound' in opts else ['-sounddev', 'dummy']) + [
                         '-binarymonitor', '-binarymonitoraddress', f'ip4://127.0.0.1:{PORT}',
                         '-autostartprgmode', '1', '-autostart', prg]
                        + (['-drive8truedrive'] if prg.endswith('.d64') else []),
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
sock = None
for _ in range(100):
    try:
        sock = socket.create_connection(('127.0.0.1', PORT)); break
    except OSError:
        time.sleep(0.1)
if not sock:
    sys.exit('no monitor connection')

rid = 0
def cmd(ctype, body=b''):
    global rid
    rid += 1
    sock.sendall(struct.pack('<BBIIB', 2, 2, len(body), rid, ctype) + body)
    while True:      # skip events until the answer to this request
        hdr = b''
        while len(hdr) < 12:
            hdr += sock.recv(12 - len(hdr))
        _, _, blen, rtype, err, resp_id = struct.unpack('<BBIBBI', hdr)
        data = b''
        while len(data) < blen:
            data += sock.recv(blen - len(data))
        if resp_id == rid:
            if err:
                sys.exit(f'monitor error {err:#x} for command {ctype:#x}')
            return data

def mem(addr, n):
    d = cmd(0x01, struct.pack('<BHHBH', 0, addr, addr + n - 1, 0, 0))
    return d[2:2 + n]
def run():   cmd(0xAA)
def wait(s):
    run(); time.sleep(s)

ROMFONT = 'rom' in opts

def scr2asc(c):
    if ROMFONT:   # the ROM's upper case set; reversed shown as plain
        c &= 0x7F
        if c == 0: return '@'
        if 1 <= c <= 26: return chr(c + 64)
        if 0x1B <= c <= 0x3F: return chr(c + 64) if c < 0x20 else chr(c)
        return '#'
    # chars14_mac: $80-$9F = ASCII $40-$5F, $A0-$BF = $20-$3F, $C0-$DF = $60-$7F,
    # $40-$7F the same with a line on top; the rest are pieces of the UI
    if 0x80 <= c <= 0x9F: return chr(c - 0x40)
    if 0xA0 <= c <= 0xBF: return chr(c - 0x80)
    if 0xC0 <= c <= 0xDF: return chr(c - 0x60)
    if 0x40 <= c <= 0x5F: return chr(c)
    if 0x60 <= c <= 0x7F: return chr(c - 0x40)
    return {0x05: '^', 0x06: 'v', 0x25: '|', 0x32: '=', 0x34: 'o', 0x35: '*',
            0x38: '(', 0x39: '@', 0x3A: '-'}.get(c, '#')

# wait for the title bar ("S" of SONIDO64 or "M" of MINIBENCH in column 2)
for _ in range(200):
    if ROMFONT:   # a ROM-font program: its name anywhere on the screen
        if 'UMON64' in ''.join(scr2asc(c) for c in mem(0x0400, 1000)): break
    elif mem(0x0402, 1) in (b"\x93", b"\x8d"): break
    wait(0.1)
else:
    sys.exit('program did not start')

for step in [s.strip() for s in script.split(';') if s.strip()]:
    op, _, arg = step.partition(' ')
    if op == 'wait':
        wait(float(arg))
    elif op == 'key':
        t = arg.encode().decode('unicode_escape').encode('latin-1')
        cmd(0x72, bytes([len(t)]) + t)
    elif op == 'regs':
        d = cmd(0x31, b'\x00')
        n = struct.unpack('<H', d[:2])[0]
        r, o = {}, 2
        for _ in range(n):
            sz, rid_, val = d[o], d[o+1], struct.unpack('<H', d[o+2:o+4])[0]
            r[rid_] = val; o += sz + 1
        names = {0: 'A', 1: 'X', 2: 'Y', 3: 'PC', 4: 'SP', 5: 'FL'}
        print(' '.join(f'{names[k]}={v:04X}' for k, v in r.items() if k in names))
    elif op == 'mem':
        name, n = arg.split()
        print(name, mem(labels[name], int(n)).hex(' '))
    elif op == 'peek':
        a, n = arg.split()
        print(a, mem(int(a, 16), int(n)).hex(' '))
    elif op == 'poke':
        a, *bs = arg.split()
        a = labels[a] if a in labels else int(a, 16)
        data = bytes(int(b, 16) for b in bs)
        cmd(0x02, struct.pack('<BHHBH', 0, a, a + len(data) - 1, 0, 0) + data)
    elif op == 'fake_ports':
        # read_ports -> copy $02A7 port 2, $02A8 port 1, $02A9 POT X, $02AA POT Y
        code = b''
        for src, dst in ((0x2A7, 'in_p2'), (0x2A8, 'in_p1'), (0x2A9, 'in_potx'), (0x2AA, 'in_poty')):
            code += bytes([0xAD]) + struct.pack('<H', src) + bytes([0x8D]) + struct.pack('<H', labels[dst])
        code += b'\x60'
        a = labels['read_ports']
        cmd(0x02, struct.pack('<BHHBH', 0, 0x2A7, 0x2AA, 0, 0) + bytes([0, 0, 0xFF, 0xFF]))
        cmd(0x02, struct.pack('<BHHBH', 0, a, a + len(code) - 1, 0, 0) + code)
    elif op == 'screen':
        s = mem(0x0400, 1000)
        print('\n'.join(''.join(scr2asc(c) for c in s[r*40:r*40+40]).rstrip() for r in range(25)))
    elif op == 'sprite':
        d = mem(int(arg, 16), 63)
        for r in range(21):
            print(''.join('#' if d[r*3 + b//8] & (0x80 >> (b % 8)) else '.' for b in range(24)))
    elif op == 'png':
        # the text screen as a PNG (2x): screen $0400, colour RAM, the font
        # the VIC-II reads ($D018 in bank 0), background $D021
        import zlib
        pal = [0x000000, 0xFFFFFF, 0x880000, 0xAAFFEE, 0xCC44CC, 0x00CC55,
               0x0000AA, 0xEEEE77, 0xDD8855, 0x664400, 0xFF7777, 0x333333,
               0x777777, 0xAAFF66, 0x0088FF, 0xBBBBBB]
        sc, co = mem(0x0400, 1000), mem(0xD800, 1000)
        fa = (mem(0xD018, 1)[0] & 0x0E) << 10
        if fa in (0x1000, 0x1800):  # the VIC sees the character ROM there
            import glob
            cg = glob.glob(os.path.join(os.path.dirname(os.path.realpath(x64)), '..',
                 '**', 'C64', 'chargen-901225-01.bin'), recursive=True)
            font = open(cg[0], 'rb').read()[fa - 0x1000:fa - 0x1000 + 2048]
        else:
            font = mem(fa, 2048)
        bg = pal[mem(0xD021, 1)[0] & 15]
        rows = []
        for y in range(200):
            line = bytearray()
            for x in range(320):
                i = (y // 8) * 40 + x // 8
                bit = font[sc[i] * 8 + y % 8] & (0x80 >> (x % 8))
                c = pal[co[i] & 15] if bit else bg
                line += bytes([c >> 16, (c >> 8) & 255, c & 255]) * 2
            rows += [line, line]
        raw = b''.join(b'\0' + bytes(r) for r in rows)
        def chunk(t, d):
            return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
        with open(arg, 'wb') as f:
            f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 640, 400, 8, 2, 0, 0, 0))
                    + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))
    else:
        sys.exit('unknown step ' + step)
cmd(0xBB)     # quit
vice.wait(timeout=10)
