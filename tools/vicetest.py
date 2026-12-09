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
The program has started when the title bar is on screen.
"""
import socket, struct, subprocess, sys, time

x64, prg, lbl, model, script = sys.argv[1:6]
labels = {}
for line in open(lbl):
    _, addr, name = line.split()
    labels[name.lstrip('.')] = int(addr, 16)

PORT = 6510
vice = subprocess.Popen([x64, '-default', '-' + model, '-sounddev', 'dummy',
                         '-binarymonitor', '-binarymonitoraddress', f'ip4://127.0.0.1:{PORT}',
                         '-autostartprgmode', '1', '-autostart', prg],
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

def scr2asc(c):
    c &= 0x7F
    if c == 0: return '@'
    if c < 27: return chr(c + 64)
    if c < 64: return chr(c)
    return '#'

# wait for the title bar ("S" reversed = $93)
for _ in range(200):
    if mem(0x0400, 1) == b'\x93': break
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
    else:
        sys.exit('unknown step ' + step)
cmd(0xBB)     # quit
vice.wait(timeout=10)
