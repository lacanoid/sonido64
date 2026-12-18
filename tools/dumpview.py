#!/usr/bin/env python3
"""dumpview.py [DUMP | IMAGE.d64/.d81] [--lbl FILE ...] [--build DIR] [--around N]

A crash dump, DUMP-REL-NNN (docs/XDOS.md, The crash dump: RUN64's and
KICK64's development builds, make DEV=1), read with the build's label
files: the header (who took it and how, the crash record, the machine),
the program that was running and its labels (build/NAME.lbl, from the
record's name; --lbl for others), the stack's return addresses as names
(each a JSR's: what it called), a disassembly around them, the zero page
by name (the program's labels, then common/rom.inc's).

DUMP: a file (build/results/DUMP-0.76-001, from make u64get), or a disk
image (its DUMP-* read with c1541); none: the newest in build/results.

The file: a header page (text lines; at $80 the REU's header: "DM", 0, the
record's bytes 3-8, the state P/S, K (KICK64), R (RUN64) or N (xdos64 at
RESTORE: the registers on the stack, from the first byte it wrote), the
flags (1: the I/O pages follow), the bytes the taker wrote; $90 the
REU's bank, the machine's bits, its REU's last bank; $A0 the crash record),
the 64 KB, then $D000-$DDFF (14 pages) when KICK64 took it.
"""
import argparse, glob, os, re, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# --- a 6502 disassembler (the documented opcodes) -------------------------
MODES = {'imp': 1, 'acc': 1, 'imm': 2, 'zp': 2, 'zpx': 2, 'zpy': 2, 'izx': 2,
         'izy': 2, 'rel': 2, 'abs': 3, 'abx': 3, 'aby': 3, 'ind': 3}
OPS = {}
for mn, codes in {
    'ADC': 'imm69 zp65 zpx75 abs6D abx7D aby79 izx61 izy71',
    'AND': 'imm29 zp25 zpx35 abs2D abx3D aby39 izx21 izy31',
    'ASL': 'acc0A zp06 zpx16 abs0E abx1E', 'BIT': 'zp24 abs2C',
    'BPL': 'rel10', 'BMI': 'rel30', 'BVC': 'rel50', 'BVS': 'rel70',
    'BCC': 'rel90', 'BCS': 'relB0', 'BNE': 'relD0', 'BEQ': 'relF0',
    'BRK': 'imp00', 'CMP': 'immC9 zpC5 zpxD5 absCD abxDD abyD9 izxC1 izyD1',
    'CPX': 'immE0 zpE4 absEC', 'CPY': 'immC0 zpC4 absCC',
    'DEC': 'zpC6 zpxD6 absCE abxDE', 'EOR': 'imm49 zp45 zpx55 abs4D abx5D aby59 izx41 izy51',
    'CLC': 'imp18', 'SEC': 'imp38', 'CLI': 'imp58', 'SEI': 'imp78', 'CLV': 'impB8',
    'CLD': 'impD8', 'SED': 'impF8', 'INC': 'zpE6 zpxF6 absEE abxFE',
    'JMP': 'abs4C ind6C', 'JSR': 'abs20',
    'LDA': 'immA9 zpA5 zpxB5 absAD abxBD abyB9 izxA1 izyB1',
    'LDX': 'immA2 zpA6 zpyB6 absAE abyBE', 'LDY': 'immA0 zpA4 zpxB4 absAC abxBC',
    'LSR': 'acc4A zp46 zpx56 abs4E abx5E', 'NOP': 'impEA',
    'ORA': 'imm09 zp05 zpx15 abs0D abx1D aby19 izx01 izy11',
    'TAX': 'impAA', 'TXA': 'imp8A', 'DEX': 'impCA', 'INX': 'impE8', 'TAY': 'impA8',
    'TYA': 'imp98', 'DEY': 'imp88', 'INY': 'impC8',
    'ROL': 'acc2A zp26 zpx36 abs2E abx3E', 'ROR': 'acc6A zp66 zpx76 abs6E abx7E',
    'RTI': 'imp40', 'RTS': 'imp60', 'SBC': 'immE9 zpE5 zpxF5 absED abxFD abyF9 izxE1 izyF1',
    'STA': 'zp85 zpx95 abs8D abx9D aby99 izx81 izy91', 'TXS': 'imp9A', 'TSX': 'impBA',
    'PHA': 'imp48', 'PLA': 'imp68', 'PHP': 'imp08', 'PLP': 'imp28',
    'STX': 'zp86 zpy96 abs8E', 'STY': 'zp84 zpx94 abs8C'}.items():
    for c in codes.split():
        OPS[int(c[-2:], 16)] = (mn, c[:-2])


def disasm(mem, pc, names):
    """One instruction at pc: (length, text)."""
    op = mem[pc]
    if op not in OPS:
        return 1, f'.BYTE ${op:02X}'
    mn, mode = OPS[op]
    n = MODES[mode]
    b = mem[(pc + 1) & 0xFFFF] if n > 1 else 0
    w = b | (mem[(pc + 2) & 0xFFFF] << 8) if n > 2 else b
    nm = lambda a, digits: names.name(a) or f'${a:0{digits}X}'
    t = {'imp': '', 'acc': 'A', 'imm': f'#${b:02X}', 'zp': nm(b, 2), 'zpx': nm(b, 2) + ',X',
         'zpy': nm(b, 2) + ',Y', 'izx': f'({nm(b, 2)},X)', 'izy': f'({nm(b, 2)}),Y',
         'rel': nm((pc + 2 + (b - 256 if b > 127 else b)) & 0xFFFF, 4),
         'abs': nm(w, 4), 'abx': nm(w, 4) + ',X', 'aby': nm(w, 4) + ',Y',
         'ind': f'({nm(w, 4)})'}[mode]
    return n, (mn + ' ' + t).strip()


# --- names ----------------------------------------------------------------
class Names:
    def __init__(self):
        self.exact = {}         # address: name (the program's first)
        self.sorted = []        # (address, name) of the program's code
        self.lo, self.hi = 0, -1

    def add_lbl(self, path, code=True):
        for line in open(path):
            p = line.split()
            if len(p) == 3:
                a, n = int(p[1], 16), p[2].lstrip('.')
                if n.startswith('__') or n.startswith('@'):
                    continue
                self.exact.setdefault(a, n)
                if code and a >= 0x100:
                    self.sorted.append((a, n))
        self.sorted.sort()
        prog = [x for x, _ in self.sorted if x >= 0x0801]
        self.lo, self.hi = (min(prog), max(prog) + 0x100) if prog else (0, -1)

    def add_inc(self, path):
        for line in open(path):
            if line.startswith('; Memory areas'):
                break           # (then KEEP's bits and the like: not places)
            m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*\$([0-9A-Fa-f]+)', line)
            if m:
                self.exact.setdefault(int(m.group(2), 16), m.group(1))

    def name(self, a):
        return self.exact.get(a)

    def near(self, a):
        """The program's label at or before a: name+offset."""
        best = None
        for la, n in self.sorted:
            if la <= a:
                best = (la, n)
            else:
                break
        if not best or not self.lo <= a <= self.hi:
            return None
        return best[1] + (f'+{a - best[0]}' if a != best[0] else '')


def petscii(bs):
    return ''.join(chr(c) if 32 <= c < 96 else '\r' if c == 13 else ('.' if c else '') for c in bs)


def find_dump(arg):
    if arg is None:
        files = sorted(glob.glob(os.path.join(ROOT, 'build', 'results', 'DUMP-*')),
                       key=os.path.getmtime)
        files = [f for f in files if not f.endswith('.txt')]
        if not files:
            sys.exit('no DUMP-* in build/results: give a file or a disk image')
        return files[-1]
    if arg.lower().endswith(('.d64', '.d81')):
        out = subprocess.run(['c1541', arg, '-list'], capture_output=True, text=True).stdout
        names = re.findall(r'"(dump-[^"]*)"', out, re.I)
        if not names:
            sys.exit(f'{arg}: no DUMP-* on it')
        tmp = os.path.join(tempfile.mkdtemp(), names[-1])
        subprocess.run(['c1541', arg, '-read', names[-1], tmp], capture_output=True)
        return tmp
    return arg


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('dump', nargs='?')
    ap.add_argument('--lbl', action='append', default=[], help='more label files')
    ap.add_argument('--build', default=os.path.join(ROOT, 'build'))
    ap.add_argument('--around', type=int, default=6, help='instructions before and after')
    a = ap.parse_args()
    path = find_dump(a.dump)
    d = open(path, 'rb').read()
    if len(d) < 256 + 65536 or d[0x80:0x82] != b'DM':
        sys.exit(f'{path}: not a crash dump')
    h, mem = d[:256], bytearray(d[256:256 + 65536])
    io = d[256 + 65536:256 + 65536 + 14 * 256] if h[0x8B] & 1 else b''
    rec = h[0xA0:0xA0 + 79]
    how = {ord('K'): 'KICK64, before the reset\'s work', ord('R'): 'RUN64, after the reset and its own load',
           ord('N'): 'xdos64 at RESTORE, the program running'}.get(h[0x8A], '?')
    lost = [(h[0x8C] | h[0x8D] << 8, h[0x8E] | h[0x8F] << 8, 'the taker')]
    if h[0x8A] == ord('R'):
        lost += [(0x0002, 0x0101, 'the reset (RAMTAS)'), (0x0200, 0x03FF, 'the reset (RAMTAS)'),
                 (0x0400, 0x07E7, 'the screen (CINT)')]
    name = petscii(rec[11:11 + min(rec[10], 16)])
    print(f'{os.path.basename(path)}: ' + ' / '.join(l for l in petscii(h[:0x80]).split('\r') if l))
    print(f'taken by {how}; {"saved" if h[0x89] == ord("S") else "taken"}; REU bank {h[0x90]}')
    # (the user: "dump from reset is not necessarily a bug report. with restore beforehand it is more so.")
    if h[0x8A] == ord('N'):
        print('kind: a bug report: RESTORE pressed while the program ran (its registers and PC below)')
    else:
        print('kind: a reset while a program ran: not necessarily a bug (no registers; RESTORE first makes it a report)')
    print('lost: ' + ', '.join(f'${f:04X}-${t:04X} ({w})' for f, t, w in lost))
    t = rec[6] | rec[7] << 8 | rec[8] << 16
    print(f'the program: {name}, drive {rec[9]}, start number {rec[4] | rec[5] << 8}, '
          f'started at {t // 216000:02d}:{t // 3600 % 60:02d}:{t // 60 % 60:02d} (the jiffy clock)')
    print(f'KEEP at its start: {rec[32:79].hex(" ")}')
    regs = None
    if h[0x8A] == ord('N'):     # $01 Y X A, the BRK's 3, then the NMI's P PCL PCH
        f = lost[0][0]
        regs = dict(port=mem[f] & 0x3F, Y=mem[f + 1], X=mem[f + 2], A=mem[f + 3], P=mem[f + 7],
                    PC=mem[f + 8] | mem[f + 9] << 8, SP=(f + 9) & 0xFF)
        p = regs['P']
        fl = ''.join(c if p & (0x80 >> i) else c.lower() for i, c in enumerate('NV-BDIZC'))
        print(f"the registers at RESTORE: PC=${regs['PC']:04X} A=${regs['A']:02X} X=${regs['X']:02X} "
              f"Y=${regs['Y']:02X} SP=${regs['SP']:02X} P=${p:02X} ({fl}) $01=${regs['port']:02X}")

    names = Names()
    base = re.sub(r'^.*:', '', name).lower()
    base = re.sub(r'\.(r64|prg)$', '', base)
    lbls = [os.path.join(a.build, base + '.lbl')] + a.lbl
    used = [f for f in lbls if os.path.exists(f)]
    for f in used:
        names.add_lbl(f)
    for inc in ('rom.inc',):
        p = os.path.join(ROOT, 'common', inc)
        if os.path.exists(p):
            names.add_inc(p)
    print('labels: ' + (', '.join(f for f in used) or 'none (--lbl FILE)'))

    def is_lost(x):
        return next((w for f, t, w in lost if f <= x <= t), None)

    # the stack: return addresses (a JSR's: the byte 2 before is $20)
    print('\nthe stack: return addresses (the oldest at the top of the page)')
    seen = []
    for i in range(0x1FE, 0x0FF, -1):
        r = mem[i] | mem[i + 1] << 8
        j = (r - 2) & 0xFFFF
        if r < 0x0200 or mem[j] != 0x20:
            continue
        tgt = mem[j + 1] | mem[j + 2] << 8
        if names.sorted and not (names.near(j) and (names.near(tgt) or names.name(tgt)
                                                     or tgt >= 0xA000)):
            continue
        w = is_lost(i) or is_lost(j)
        print(f'  ${i:04X}: ${r + 1:04X} {names.near(r + 1) or ""} after JSR '
              f'{names.name(tgt) or f"${tgt:04X}"}{"  (" + w + ")" if w else ""}')
        seen.append((j, tgt))
    if not seen:
        print('  none found')
    else:
        j, tgt = seen[-1]
        print(f'the deepest: {names.near(j) or f"${j:04X}"} called '
              f'{names.name(tgt) or names.near(tgt) or f"${tgt:04X}"} (${tgt:04X}): '
              f'it was there, or in what that called')
    if h[0x8A] == ord('R'):
        print('  (RUN64 took it: the stack\'s top is the boot\'s own, LOAD and RUN)')

    def listing(start, n_after, mark=None):
        pc = start
        for _ in range(n_after):
            n, t = disasm(mem, pc, names)
            lab = names.name(pc)
            print(f'  {">" if pc == mark else " "} ${pc:04X} {mem[pc:pc + n].hex(" "):9s} '
                  f'{(lab + ":") if lab else "":14s}{t}')
            pc = (pc + n) & 0xFFFF

    if regs:
        pc = regs['PC']
        print(f'\nwhere it was at RESTORE: ${pc:04X} {names.near(pc) or names.name(pc) or ""}'
              ' (the next instruction to run):')
        lab = [x for x, _ in names.sorted if pc - 48 <= x <= pc]
        listing(lab[0] if lab else max(0, pc - 2 * a.around), 3 * a.around, pc)

    for j, tgt in seen[-3:]:
        print(f'\nthe call at ${j:04X} ({names.near(j) or "?"}), then what it called, '
              f'${tgt:04X} ({names.name(tgt) or names.near(tgt) or "?"}):')
        start = max(0, j - 3 * a.around // 2)
        listing(start, a.around * 2, j)
        if not start <= tgt < j + 3 * a.around:
            print('   ...')
            listing(tgt, a.around)
        w = is_lost(j) or is_lost(tgt)
        if w:
            print(f'  (here: {w}: not the program\'s bytes)')

    print('\nthe zero page by name:')
    zp = sorted((x, n) for x, n in names.exact.items() if x < 0x100)
    line = []
    for x, n in zp:
        line.append(f'{n}=${mem[x]:02X}')
    for k in range(0, len(line), 6):
        print('  ' + '  '.join(line[k:k + 6]))
    if io:
        if h[0x8A] == ord('N'):
            io = io[:12 * 256]  # (RESTORE: to $DBFF, the CIAs not read)
        print('\nthe VIC ($D000-$D02E): ' + io[:0x2F].hex(' '))
        print(f'  border {io[0x20] & 15}, background {io[0x21] & 15}, $D011 ${io[0x11]:02X}, $D018 ${io[0x18]:02X}')


if __name__ == '__main__':
    main()
