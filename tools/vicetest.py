#!/usr/bin/env python3
"""Drive KLING in VICE through the binary monitor, for tests.

    vicetest.py X64SC PRG LBL MODEL SCRIPT          (the rules: docs/VICE.md)

LBL is the ld65 -Ln label file, - for none. The monitor's port is a free one, found at the start, or VICETEST_PORT (and
the one after it): taken already, the test ends at once; it never joins a VICE
it did not start. MODEL is pal or ntsc. SCRIPT is a list of steps separated by ';':
    wait S        let the emulator run S seconds (real time)
    key TEXT      type TEXT (PETSCII; \\r = RETURN, \\x03 = STOP)
    mem LABEL N   print N bytes at LABEL (from the ld65 -Ln label file)
    peek ADDR N   print N bytes at a hex address
    ram ADDR N    the same from the RAM (under the ROMs too)
    dpeek ADDR N  print N bytes of drive 8's memory (a true drive)
    poke ADDR B.. write hex bytes at a label or hex address
    fake_ports    read_ports copies $02A7 (port 2), $02A8 (port 1), $02A9
                  (POT X), $02AA (POT Y) instead: tests set those bytes
                  (with PORTS_IRQ into ir_p2, ir_p1: the IRQ's read_ports);
                  a name there twice: the lower; "fake_ports hi" the higher
                  (SCREEN MOUSE's, under the KERNAL)
    wheel N       N notches of a Micromys wheel (N < 0: up), as pulses on the
                  fake port 1 ($02A8, after fake_ports): $08 (down) or $04 (up)
                  low 50 ms, then 50 ms high, the other bits kept
    screen        print the text screen
    vdc           print the C128's 80-column screen (x128: the VDC's RAM at
                  $0000, read as the lower case set: 1-26 a-z, $41-$5A A-Z)
    vdcpeek ADDR N  print N bytes of the VDC's RAM (x128; $0800 on: the
                  attributes)
    regs          print the CPU's registers
    reset N       VICE's reset: 0 soft (the reset line), 1 hard (a power cycle)
    pc ADDR       set the CPU's PC (FE66: as RUN/STOP + RESTORE, the KERNAL's NMI)
    idle          until the KERNAL's cursor waits for a key (30 s at most)
    until HEX B N until the byte at HEX is B (hex) or more ("=B": just B), N s at most
    io HEX b..    write bytes as the CPU does (the I/O chips' registers)
    stopkey 1     RUN/STOP held, for programs that read the port ($DC01); 0: let go
    joy PORT HEX  a joystick's lines (needs a joystick device in that port); FF: none
    warp 1        warp on; 0: off
    pcs S sHEX xHEX ..  for S seconds, each store to (s) and each run of (x) an
                  address: the registers and the stack ("eff", "kerr": xdos64's)
    nmi stop      as nmi, with RUN/STOP held (STKEY)
    nmi           an NMI as the CPU takes it (RESTORE pressed): PC and P pushed,
                  I set, PC from the vector at $FFFA as the CPU sees it now
    sprite ADDR   print the 24 x 21 sprite at a hex address (# = set)
    png FILE      save the screen as VICE shows it (320 x 200, sprites too)
    pngb FILE     the same with the border: the whole frame VICE draws
    pngv FILE     x128: the VDC's picture (80 columns), its border too
    attach FILE   another disk image in drive 8 (a disk swap: through VICE's
                  text monitor on VICETEST_PORT + 1)
    watch LO HI   count the CPU's stores to LO-HI (hex; e.g. D400 D43F, the
                  SIDs), without stopping; again: counted from 0 again
    hits          print the stores counted since watch
PRG may be a .d64 or .d81 (a copy: the test writes to it); VICE then autostarts
its first file, with the drive emulated exactly.
MODEL is pal or ntsc, then any further VICE options after commas;
"rom" there: the program uses the ROM font (imon), waited for by its name;
"boot": the disk attached, not autostarted (a C128 boots it: X64SC = x128).
"nowait": the start not waited for (a program with no title: BOXES).
"faketurbo": VICE as an Ultimate 64 with its turbo registers on, enough to
test the 1 MHz switch for files (docs/SYS.md, Turbo: the test). At every
BASIC SYS (a program's start; the emulator stopped there by a checkpoint)
the RAM, under the ROMs too, is patched: each LDA/LDX/LDY/STA/STX/STY of
$D031 to $0313 (unused; the speed's stand-in, 0 at the start), turbo.inc's
tb_find to "the speed switches" (LDA $0313, LDX #0, SEC, RTS) and
uci_detect to "a U64" (MK_U64 in uci_kind, RTS; its first command never
sent). Serial bus bytes (the KERNAL's ACPTR and CIOUT, as its jump table
says: CHRIN and CHROUT on a file, LOAD, SAVE, OPEN's name) are counted, and
those while $0313 is not 0 (at speed) apart; so are the stores to $0313.
    turbo         print them: "turbo bytes N at-speed M speed-writes W now V
                  patched P"; "turbo 0": counted from 0 again
The program has started when the title is on screen. The screen is read
as text with the chars14_mac layout (UI pieces as symbols: o/* check box,
(/@ radio button, ^ v arrows).
"""
import socket, struct, subprocess, sys, time

x64, prg, lbl, model, script = sys.argv[1:6]
labels = {}
dup = {}                      # a name more than once (scopes): all its places
for line in open(lbl) if lbl != '-' else ():
    _, addr, name = line.split()
    labels[name.lstrip('.')] = int(addr, 16)
    dup.setdefault(name.lstrip('.'), []).append(int(addr, 16))

import os
def port_free(p):             # both of them; bound, not connected to: that would stop another's VICE
    for q in (p, p + 1):
        with socket.socket() as t:
            t.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            try: t.bind(('127.0.0.1', q))
            except OSError: return False
    return True
PORT = int(os.environ.get('VICETEST_PORT', 0))
if PORT and not port_free(PORT):
    sys.exit(f'port {PORT} or {PORT + 1} is taken, by another run (not a crash): '
             'leave VICETEST_PORT out and a free one is found')
if not PORT:
    import random
    PORT = next(p for p in (random.randrange(20000, 40000, 2) for _ in range(200)) if port_free(p))
opts = model.split(',')       # "pal" or e.g. "pal,-sidenginemodel,257"
if opts[0] not in ('pal', 'ntsc', 'ntscold', 'paln'):
    sys.exit(f'MODEL starts with pal or ntsc, not "{opts[0]}"')
env = dict(os.environ, SDL_MAC_BACKGROUND_APP='1')   # (macOS: VICE does not take the focus)
vice = subprocess.Popen([x64, '-default', '-' + opts[0]] + [o for o in opts[1:] if o not in ('sound', 'rom', 'boot', 'nowait', 'faketurbo')] + ([] if 'sound' in opts else ['-sounddev', 'dummy']) + [
                         '-binarymonitor', '-binarymonitoraddress', f'ip4://127.0.0.1:{PORT}',
                         '-remotemonitor', '-remotemonitoraddress', f'ip4://127.0.0.1:{PORT + 1}',
                         ] + (['-8', prg] if 'boot' in opts else ['-autostartprgmode', '1', '-autostart', prg])
                        + (['-drive8truedrive'] if prg.endswith(('.d64', '.d81')) else [])
                        + (['-drive8type', '1581'] if prg.endswith('.d81') else []),
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, env=env,
                        start_new_session=True)    # its own group: VICE.sh and x64sc go together
# VICE is stopped when this script ends, however it ends, and in any case after
# 3 minutes (the user: "if not in need, stop vice after 3 minutes"), longer
# only when the script's waits need it (their sum + 60 s) or VICETEST_MAX says
# so: a watchdog of its own session, so it outlives this script if it is killed.
import atexit, signal
def _stop():
    try: os.killpg(vice.pid, signal.SIGKILL)
    except OSError: pass
atexit.register(_stop)
signal.signal(signal.SIGALRM, lambda *a: sys.exit(1))
signal.signal(signal.SIGTERM, lambda *a: sys.exit(1))
_need = sum(float(t.split()[1]) for t in script.split(';') if t.strip().startswith('wait ') and len(t.split()) > 1) + 60
_max = int(os.environ.get('VICETEST_MAX', max(180, int(_need))))
subprocess.Popen(['/bin/sh', '-c', f'sleep {_max}; kill -9 -{vice.pid} 2>/dev/null'],
                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
sock = None
for _ in range(100):
    try:
        sock = socket.create_connection(('127.0.0.1', PORT)); break
    except OSError:
        if vice.poll() is not None:
            break
        time.sleep(0.1)
def gone():                   # VICE is not there any more: say how it went
    try: vice.wait(timeout=3)
    except subprocess.TimeoutExpired:
        sys.exit('VICE closed the connection but is still running')
    c = vice.returncode
    n = -c if c < 0 else c - 128 if 128 < c < 160 else 0
    if n in (signal.SIGKILL, signal.SIGTERM):
        sys.exit(f'VICE was STOPPED from outside (signal {n}), it did not crash: '
                 f'this script\'s watchdog after {_max} s, or somebody\'s kill')
    if n:
        sys.exit(f'VICE CRASHED (signal {n})')
    sys.exit(f'VICE ended by itself (exit code {c}): an option it does not know, or a quit')
if not sock:
    if vice.poll() is not None: gone()
    sys.exit('no monitor connection after 10 s')
def recv(n):
    try: d = sock.recv(n)
    except OSError: d = b''
    if not d: gone()
    return d

rid = 0
def cmd(ctype, body=b''):
    global rid
    rid += 1
    try: sock.sendall(struct.pack('<BBIIB', 2, 2, len(body), rid, ctype) + body)
    except OSError: gone()
    while True:      # skip events until the answer to this request
        hdr = b''
        while len(hdr) < 12:
            hdr += recv(12 - len(hdr))
        _, _, blen, rtype, err, resp_id = struct.unpack('<BBIBBI', hdr)
        data = b''
        while len(data) < blen:
            data += recv(blen - len(data))
        if resp_id == 0xFFFFFFFF and rtype == 0x11 and FAKETURBO:
            PENDING.append(struct.unpack('<I', data[:4])[0])
        if resp_id == rid:
            if err:
                sys.exit(f'monitor error {err:#x} for command {ctype:#x}')
            return data

BANK_RAM = None
def mem(addr, n, bank=0, space=0):
    d = cmd(0x01, struct.pack('<BHHBH', 0, addr, addr + n - 1, space, bank))
    return d[2:2 + n]
def ram_bank():          # the bank id of all RAM (under the ROMs too)
    global BANK_RAM
    if BANK_RAM is None:
        d = cmd(0x82); o = 2
        for _ in range(struct.unpack('<H', d[:2])[0]):
            sz = d[o]; bid, ln = struct.unpack('<HB', d[o+1:o+4])
            if d[o+4:o+4+ln] == b'ram':
                BANK_RAM = bid
            o += sz + 1
    return BANK_RAM
def vdc_bank():          # x128: the monitor's bank of the VDC's RAM
    d = cmd(0x82); o = 2
    for _ in range(struct.unpack('<H', d[:2])[0]):
        sz = d[o]; bid, ln = struct.unpack('<HB', d[o+1:o+4])
        if d[o+4:o+4+ln] == b'vdc':
            return bid
        o += sz + 1
    sys.exit('no vdc bank (not x128?)')
def vdc2asc(c):
    c &= 0x7F
    if c == 0: return '@'
    if 1 <= c <= 26: return chr(c + 96)
    if 0x41 <= c <= 0x5A: return chr(c)
    if 0x20 <= c <= 0x3F: return chr(c)
    return {0x1B: '[', 0x1D: ']', 0x1E: '^', 0x1F: '_'}.get(c, '#')
def run():
    cmd(0xAA)
    pump()
def wait(s):
    run()
    end = time.time() + s
    while FAKETURBO and time.time() < end:     # a SYS may stop it meanwhile:
        import select                           #  its events read as they come
        if select.select([sock], [], [], max(0, end - time.time()))[0]:
            event()
            pump()
    time.sleep(max(0, end - time.time()))
def event():                           # one message from VICE, unasked
    hdr = b''
    while len(hdr) < 12:
        hdr += recv(12 - len(hdr))
    _, _, blen, rtype, err, resp_id = struct.unpack('<BBIBBI', hdr)
    data = b''
    while len(data) < blen:
        data += recv(blen - len(data))
    if resp_id == 0xFFFFFFFF and rtype == 0x11:
        PENDING.append(struct.unpack('<I', data[:4])[0])

def cp_set(lo, hi, op, stop):          # a checkpoint: op 4 exec, 2 store
    d = cmd(0x12, struct.pack('<HHBBBB', lo, hi, int(stop), 1, op, 0))
    return struct.unpack('<I', d[:4])[0]
def cp_hits(n):
    return struct.unpack('<I', cmd(0x11, struct.pack('<I', n))[13:17])[0]
def tb_patch():                        # (faketurbo) the RAM as a U64's
    bank = ram_bank()
    m = bytearray()
    for a in range(0, 0x10000, 0x4000):
        m += mem(a, 0x4000, bank)
    w = {}
    for i in range(0x0200, 0xFFF0):
        b = m[i:i + 11]
        if b[0] in (0xAD, 0xAE, 0xAC, 0x8D, 0x8E, 0x8C) and b[1:3] == b'\x31\xd0':
            w[i + 1] = bytes([TB_STAND & 0xFF, TB_STAND >> 8])
        elif b[:5] == b'\xad\x1d\xdf\xc9\xc9' and b[5] == 0xD0 and b[7] == 0x20 and b[10] == 0xD0:
            w[i] = bytes([0xAD, TB_STAND & 0xFF, TB_STAND >> 8, 0xA2, 0, 0x38, 0x60])
        elif (b[:3] == b'\xa9\x00\x8d' and m[i + 5:i + 11] == b'\xad\x1d\xdf\xc9\xc9\xd0'):
            w[i + 5] = bytes([0xA9, 1, 0x8D, b[3], b[4], 0x60])
    if os.environ.get("VICETEST_TBLOG"): print("patch", " ".join(f"{a:04X}" for a in sorted(w)), file=sys.stderr)
    for a, d in w.items():
        cmd(0x02, struct.pack('<BHHBH', 0, a, a + len(d) - 1, 0, bank) + d)
    TB_PATCHED[0] += len(w)
def pump():                            # checkpoints hit: a SYS, patched
    while PENDING:
        n = PENDING.pop(0)
        if n == TB.get('sys'):
            tb_patch()
            cmd(0xAA)
def tb_setup():
    TB['sys'] = (lambda w: cp_set(w + 1, w + 1, 4, True))(
        struct.unpack('<H', mem(0xA00C + 2 * (0x9E - 0x80), 2))[0])   # BASIC's SYS
    tgt = [struct.unpack('<H', mem(v + 1, 2))[0] for v in (0xFFA5, 0xFFA8)]  # ACPTR, CIOUT
    TB['bytes'] = [cp_set(t, t, 4, False) for t in tgt]
    TB['fast'] = []
    for t in tgt:
        n = cp_set(t, t, 4, False)
        # (the KERNAL in: not xdos64's library, at the same addresses in the RAM)
        e = f'(@cpu:${TB_STAND:04x} != $00) && ((@cpu:$0001 & $02) != $00)'.encode()
        cmd(0x22, struct.pack('<IB', n, len(e)) + e)
        TB['fast'].append(n)
    TB['writes'] = cp_set(TB_STAND, TB_STAND, 2, False)
    TB['base'] = [0, 0, 0]
def tb_report():
    v = [sum(cp_hits(n) for n in TB['bytes']), sum(cp_hits(n) for n in TB['fast']), cp_hits(TB['writes'])]
    return [a - b for a, b in zip(v, TB['base'])], v

ROMFONT = 'rom' in opts
FAKETURBO = 'faketurbo' in opts
TB_STAND = 0x0313             # the speed's stand-in ($D031's), unused RAM
TB = {}                       # checkpoint numbers: sys, bytes, fast, writes
TB_PATCHED = [0]
PENDING = []                  # checkpoints hit (stopping): handled by pump()
if FAKETURBO:
    tb_setup()
TEXTMON = []
WATCH = []

def scr2asc(c):
    if ROMFONT:   # the ROM's upper case set; reversed shown as plain
        c &= 0x7F
        if c == 0: return '@'
        if 1 <= c <= 26: return chr(c + 64)
        if 0x1B <= c <= 0x3F: return chr(c + 64) if c < 0x20 else chr(c)
        if 0x41 <= c <= 0x5A: return chr(c)   # capitals in the lower case set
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

# wait for the title bar ("K" of KLING, "S" of SONIDO64 before 0.55, "M" of MINIBENCH, "B" of BENCH or "U" of UBENCH in column 2)
for _ in range(0 if 'nowait' in opts else 600 if FAKETURBO else 200):
    if ROMFONT:   # a ROM-font program: its name anywhere on the screen
        s = ''.join(scr2asc(c) for c in mem(0x0400, 1000))
        if 'IMON V' in s or 'CLI V' in s or 'INFO V' in s or 'BENCH' in s or 'TXED64 V' in s or 'XDOS' in s or 'CLOCK  V' in s or 'LISSAJOUS  V' in s or 'BALLS  V' in s or 'PUZZLE  V' in s or 'KEYCAPS  V' in s or 'MIDIPLAY  V' in s or 'KLANG  V' in s: break
    elif mem(0x0402, 1) in (b"\x8b", b"\x93", b"\x8d", b"\x82", b"\x95"): break   # (K: KLING; U: UBENCH)
    wait(0.1)
else:
    if 'nowait' not in opts: sys.exit('program did not start')

for step in [s.strip() for s in script.split(';') if s.strip()]:
    op, _, arg = step.partition(' ')
    if op == 'wait':
        wait(float(arg))
    elif op == 'key':
        t = arg.encode().decode('unicode_escape').encode('latin-1')
        cmd(0x72, bytes([len(t)]) + t)
    elif op == 'idle':        # until the KERNAL's cursor waits for a key (30 s at most)
        n = 0
        for _ in range(200):
            wait(0.15)
            # (the keys waiting, the cursor on: NDX, BLNSW; a C128's NDX, BLNON at $D0, $0A27)
            kb, bl = (0xD0, 0x0A27) if x64.endswith('x128') else (0xC6, 0xCC)
            n = n + 1 if mem(kb, 1)[0] == 0 and mem(bl, 1)[0] == 0 else 0
            if n == 3: break
        else: print('NOT IDLE')
    elif op == 'regs':
        d = cmd(0x31, b'\x00')
        n = struct.unpack('<H', d[:2])[0]
        r, o = {}, 2
        for _ in range(n):
            sz, rid_, val = d[o], d[o+1], struct.unpack('<H', d[o+2:o+4])[0]
            r[rid_] = val; o += sz + 1
        names = {0: 'A', 1: 'X', 2: 'Y', 3: 'PC', 4: 'SP', 5: 'FL'}
        print(' '.join(f'{names[k]}={v:04X}' for k, v in r.items() if k in names))
    elif op == 'pc':          # the CPU to this address (e.g. FE66: RUN/STOP + RESTORE)
        v = int(arg, 16)
        cmd(0x32, b'\x00' + struct.pack('<H', 1) + bytes([3, 3]) + struct.pack('<H', v))
    elif op == 'nmi':         # PCH PCL P pushed, I set, PC from $FFFA
        d = cmd(0x31, b'\x00')
        r, o = {}, 2
        for _ in range(struct.unpack('<H', d[:2])[0]):
            r[d[o+1]] = struct.unpack('<H', d[o+2:o+4])[0]; o += d[o] + 1
        pc, sp, fl = r[3], r[4] & 0xFF, r[5] & 0xFF
        frame = bytes([(fl & ~0x10) | 0x20, pc & 0xFF, pc >> 8])
        a = 0x100 + ((sp - 2) & 0xFF)
        cmd(0x02, struct.pack('<BHHBH', 0, a, a + 2, 0, 0) + frame)
        v = mem(0xFFFA, 2)
        if arg == 'stop':       # RUN/STOP held: STKEY
            cmd(0x02, struct.pack('<BHHBH', 0, 0x91, 0x91, 0, 0) + b'\x7f')
        cmd(0x32, b'\x00' + struct.pack('<H', 3)
            + bytes([3, 4]) + struct.pack('<H', (sp - 3) & 0xFF)
            + bytes([3, 5]) + struct.pack('<H', fl | 0x04)
            + bytes([3, 3]) + struct.pack('<H', v[0] | v[1] << 8))
        print(f'nmi at PC={pc:04X} SP={sp:02X} -> {v[0] | v[1] << 8:04X}')
    elif op == 'mem':
        name, n = arg.split()
        print(name, mem(labels[name], int(n)).hex(' '))
    elif op == 'peek':
        a, n = arg.split()
        print(a, mem(int(a, 16), int(n)).hex(' '))
    elif op == 'until':         # until ADDR B MAX: the byte there B or more (=B: exactly), MAX seconds
        a, b, n = arg.split()
        ex = b.startswith('='); b = int(b.lstrip('='), 16); t_u = time.time()
        while True:
            wait(0.4)
            v = mem(int(a, 16), 1)[0]
            if (v == b if ex else v >= b): break
            if time.time() - t_u > float(n): print('until', arg, 'NOT, is %02x' % v); break
    elif op == 'dpeek':         # dpeek ADDR N: drive 8's memory
        a, n = arg.split()
        print('drive', a, mem(int(a, 16), int(n), 0, 1).hex(' '))
    elif op == 'ram':           # ram ADDR N: the RAM, under the ROMs too
        a, n = arg.split()
        print(a, mem(int(a, 16), int(n), ram_bank()).hex(' '))
    elif op == 'ramw':          # ramw HEX b..: written to the RAM, under the ROMs and the I/O too
        a, *bs = arg.split(); a = int(a, 16); data = bytes(int(b, 16) for b in bs)
        cmd(0x02, struct.pack('<BHHBH', 0, a, a + len(data) - 1, 0, ram_bank()) + data)
    elif op == 'io':                   # io HEX b..: written as the CPU would
        a, *bs = arg.split(); a = int(a, 16); data = bytes(int(b, 16) for b in bs)
        cmd(0x02, struct.pack('<BHHBH', 1, a, a + len(data) - 1, 0, 0) + data)
    elif op == 'warp':        # warp 1 / 0
        run()
        if not TEXTMON:
            TEXTMON.append(socket.create_connection(('127.0.0.1', PORT + 1)))
        tm = TEXTMON[0]
        tm.settimeout(10)
        tm.sendall(b'warp on\n' if int(arg) else b'warp off\n')
        got = b''
        while not got.rstrip().endswith(b')'):
            got += tm.recv(1000)
        tm.sendall(b'x\n')
        time.sleep(0.3)
    elif op == 'stopkey':     # stopkey 1: port B's line 7 held low by the port itself; 0: let go
        v = 0x80 if int(arg) else 0
        cmd(0x02, struct.pack('<BHHBH', 1, 0xDC03, 0xDC03, 0, 0) + bytes([v]))
        cmd(0x02, struct.pack('<BHHBH', 1, 0xDC01, 0xDC01, 0, 0) + bytes([0x00]))
    elif op == 'joy':                  # joy PORT HEX: lines (device 37), $FF none
        cmd(0xA2, struct.pack('<HH', int(arg.split()[0]) - 1, int(arg.split()[1], 16)))
    elif op == 'poke':
        a, *bs = arg.split()
        a = labels[a] if a in labels else int(a, 16)
        data = bytes(int(b, 16) for b in bs)
        cmd(0x02, struct.pack('<BHHBH', 0, a, a + len(data) - 1, 0, 0) + data)
    elif op == 'fake_ports':
        # read_ports -> copy $02A7 port 2, $02A8 port 1, $02A9 POT X, $02AA POT Y
        # "fake_ports hi": a name that is there twice (SCREEN: the driver's
        # and SCREEN MOUSE's under the KERNAL), the higher one; else the lower
        pick = max if arg.strip() == 'hi' else min
        code = b''
        # (PORTS_IRQ: read_ports is the IRQ's, into ir_p1, ir_p2)
        for src, dst in ((0x2A7, 'p2'), (0x2A8, 'p1'), (0x2A9, 'potx'), (0x2AA, 'poty')):
            dst = 'ir_' + dst if 'ir_' + dst in labels else 'in_' + dst
            code += bytes([0xAD]) + struct.pack('<H', src) + bytes([0x8D]) + struct.pack('<H', pick(dup[dst]))
        code += b'\x60'
        a = pick(dup['read_ports'])
        cmd(0x02, struct.pack('<BHHBH', 0, 0x2A7, 0x2AA, 0, 0) + bytes([0, 0, 0xFF, 0xFF]))
        cmd(0x02, struct.pack('<BHHBH', 0, a, a + len(code) - 1, 0, ram_bank() if a >= 0xA000 else 0) + code)
    elif op == 'wheel':       # Micromys pulses: 50 ms low, 50 ms high a notch
        n = int(arg)
        bit = 0x08 if n > 0 else 0x04
        for _ in range(abs(n)):
            for on in (True, False):
                b = mem(0x2A8, 1)[0]
                b = (b | bit) if on else (b & ~bit)
                cmd(0x02, struct.pack('<BHHBH', 0, 0x2A8, 0x2A8, 0, 0) + bytes([b]))
                wait(0.05)
    elif op == 'reset':       # reset 0: soft (the CPU's reset line), 1: hard (power cycle)
        cmd(0xCC, bytes([int(arg or 0)]))
    elif op == 'screen':
        s = mem(0x0400, 1000)
        print('\n'.join(''.join(scr2asc(c) for c in s[r*40:r*40+40]).rstrip() for r in range(25)))
    elif op == 'vdc':
        v = mem(0, 2000, vdc_bank())
        print('\n'.join(''.join(vdc2asc(c) for c in v[r*80:r*80+80]).rstrip() for r in range(25)))
    elif op == 'vdcpeek':
        a, n = arg.split()
        print('vdc', a, mem(int(a, 16), int(n), vdc_bank()).hex(' '))
    elif op == 'sprite':
        d = mem(int(arg, 16), 63)
        for r in range(21):
            print(''.join('#' if d[r*3 + b//8] & (0x80 >> (b % 8)) else '.' for b in range(24)))
    elif op in ('png', 'pngb', 'pngv'):
        # the picture VICE shows (the VIC-II's display, border and sprites
        # included), from the binary monitor's display and palette commands
        import zlib
        vic = 0 if op == 'pngv' else 1          # (pngv: the VDC)
        d = cmd(0x84, bytes([vic, 0]))          # VIC-II, 8 bits per pixel
        flen = struct.unpack('<I', d[:4])[0]
        dw, dh, xo, yo, iw, ih, bpp = struct.unpack('<HHHHHHB', d[4:17])
        blen = struct.unpack('<I', d[17:21])[0]
        buf = d[4 + flen:4 + flen + blen]
        pd = cmd(0x91, bytes([vic]))
        n = struct.unpack('<H', pd[:2])[0]
        pal, k = [], 2
        for _ in range(n):
            sz = pd[k]; pal.append(bytes(pd[k + 1:k + 4])); k += 1 + sz
        if op != 'png':                         # the whole frame, border too
            xo, yo, iw, ih = 0, 0, dw, dh
        elif sys.argv[1].endswith('x64sc'):     # (x64sc says 4 pixels left and a line below the screen)
            xo, yo = xo + 4, yo - 1
        rows = []
        for y in range(yo, yo + ih):
            row = buf[y * dw + xo:y * dw + xo + iw]
            rows.append(b'\0' + b''.join(pal[c] if c < len(pal) else pal[0] for c in row))
        raw = b''.join(rows)
        def chunk(t, d):
            return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
        with open(arg, 'wb') as f:
            f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', iw, ih, 8, 2, 0, 0, 0))
                    + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))
    elif op == 'watch':       # a store checkpoint that does not stop
        lo, hi = (int(v, 16) for v in arg.split())
        if WATCH:
            cmd(0x13, struct.pack('<I', WATCH.pop()))
        d = cmd(0x12, struct.pack('<HHBBBB', lo, hi, 0, 1, 2, 0))
        WATCH.append(struct.unpack('<I', d[:4])[0])
    elif op == 'turbo':       # (faketurbo) the bus's bytes, at speed
        d, v = tb_report()
        print(f'turbo bytes {d[0]} at-speed {d[1]} speed-writes {d[2]} now {mem(TB_STAND, 1)[0]} patched {TB_PATCHED[0]}')
        if arg.strip() == '0':
            TB['base'] = v
    elif op == 'pcs':         # pcs SECS A B ..: stops at stores (sXXXX) / exec (xXXXX), logged
        import select
        f = arg.split(); names = {}
        for x in f[1:]:
            v = int(x[1:], 16); names[cp_set(v, v, 2 if x[0] == 's' else 4, True)] = x
        PENDING.clear(); FAKETURBO = True
        t0 = time.time(); cmd(0xAA)
        while time.time() - t0 < float(f[0]):
            if not PENDING:
                if select.select([sock], [], [], 0.5)[0]: event()
                continue
            got = {names.get(PENDING.pop(0), '?') for _ in range(len(PENDING))}
            d = cmd(0x31, b'\0'); o = 2; r = {}
            for _ in range(struct.unpack('<H', d[:2])[0]):
                r[d[o+1]] = struct.unpack('<H', d[o+2:o+4])[0]; o += d[o] + 1
            sp = r.get(4, 0) & 255; st = mem(0x100, 256)
            print(f"{time.time()-t0:6.2f} {got} PC {r.get(3,0):04X} A {r.get(0,0):02X} X {r.get(1,0):02X} SP {sp:02X} stack {st[sp+1:sp+9].hex(' ')} eff {mem(0xCDB7,2).hex()} kerr {mem(0x116,2).hex()}")
            cmd(0xAA)
        for n in names: cmd(0x13, struct.pack('<I', n))
    elif op == 'hits':
        d = cmd(0x11, struct.pack('<I', WATCH[0]))
        print('stores', struct.unpack('<I', d[13:17])[0])
    elif op == 'attach':        # a disk swap: VICE's text monitor attaches it
        run()                   # (it takes commands only while running;
        if not TEXTMON:         #  its connection stays open: closed, VICE
            TEXTMON.append(socket.create_connection(('127.0.0.1', PORT + 1)))
        t = TEXTMON[0]          #  keeps stopping)
        t.settimeout(10)
        t.sendall(f'attach "{arg}" 8\n'.encode())
        got = b''               # until its prompt, "(C:$xxxx) "
        while not got.rstrip().endswith(b')'):
            got += t.recv(1000)
        t.sendall(b'x\n')
        time.sleep(0.3)
    else:
        sys.exit('unknown step ' + step)
cmd(0xBB)     # quit (its own VICE: see PORT)
vice.wait(timeout=10)
