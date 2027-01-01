"""Tiny two-pass 6502 assembler used by the F64 Fortran compiler.

Syntax (one statement per line):
    label:                  define a label at the current address
    NAME = expr             define a constant
    LDA #expr / #<expr / #>expr     immediate
    LDA expr  / expr,X / expr,Y     zero page or absolute (zp only for known values < 256)
    LDA (zp),Y / (zp,X) / JMP (expr) indirect
    ASL / ASL A             accumulator
    .byte e, e, "text"      bytes (strings copied raw)
    .word e, e              little-endian words
    .res n                  n zero bytes
    .bss                    from here on, reserve space only (nothing emitted)
    .ifdef NAME / .ifndef NAME / .else / .endif   (NAME given in defines)
    .include "FILE"         the file's text here (from languages/ or common/:
                            expand(); common/fstub.inc, docs/FILEAPI.md)
Expressions: [<|>] term {(+|-) term}; term = $hex | %bin | decimal | symbol
Comments start with ';'.
"""
import os, re

OPS = {
    # mnemonic: {mode: opcode}
    'ADC': dict(imm=0x69, zp=0x65, zpx=0x75, abs=0x6D, absx=0x7D, absy=0x79, indx=0x61, indy=0x71),
    'AND': dict(imm=0x29, zp=0x25, zpx=0x35, abs=0x2D, absx=0x3D, absy=0x39, indx=0x21, indy=0x31),
    'ASL': dict(acc=0x0A, zp=0x06, zpx=0x16, abs=0x0E, absx=0x1E),
    'BCC': dict(rel=0x90), 'BCS': dict(rel=0xB0), 'BEQ': dict(rel=0xF0), 'BMI': dict(rel=0x30),
    'BNE': dict(rel=0xD0), 'BPL': dict(rel=0x10), 'BVC': dict(rel=0x50), 'BVS': dict(rel=0x70),
    'BIT': dict(zp=0x24, abs=0x2C),
    'BRK': dict(imp=0x00), 'CLC': dict(imp=0x18), 'CLD': dict(imp=0xD8), 'CLI': dict(imp=0x58),
    'CLV': dict(imp=0xB8),
    'CMP': dict(imm=0xC9, zp=0xC5, zpx=0xD5, abs=0xCD, absx=0xDD, absy=0xD9, indx=0xC1, indy=0xD1),
    'CPX': dict(imm=0xE0, zp=0xE4, abs=0xEC),
    'CPY': dict(imm=0xC0, zp=0xC4, abs=0xCC),
    'DEC': dict(zp=0xC6, zpx=0xD6, abs=0xCE, absx=0xDE),
    'DEX': dict(imp=0xCA), 'DEY': dict(imp=0x88),
    'EOR': dict(imm=0x49, zp=0x45, zpx=0x55, abs=0x4D, absx=0x5D, absy=0x59, indx=0x41, indy=0x51),
    'INC': dict(zp=0xE6, zpx=0xF6, abs=0xEE, absx=0xFE),
    'INX': dict(imp=0xE8), 'INY': dict(imp=0xC8),
    'JMP': dict(abs=0x4C, ind=0x6C),
    'JSR': dict(abs=0x20),
    'LDA': dict(imm=0xA9, zp=0xA5, zpx=0xB5, abs=0xAD, absx=0xBD, absy=0xB9, indx=0xA1, indy=0xB1),
    'LDX': dict(imm=0xA2, zp=0xA6, zpy=0xB6, abs=0xAE, absy=0xBE),
    'LDY': dict(imm=0xA0, zp=0xA4, zpx=0xB4, abs=0xAC, absx=0xBC),
    'LSR': dict(acc=0x4A, zp=0x46, zpx=0x56, abs=0x4E, absx=0x5E),
    'NOP': dict(imp=0xEA),
    'ORA': dict(imm=0x09, zp=0x05, zpx=0x15, abs=0x0D, absx=0x1D, absy=0x19, indx=0x01, indy=0x11),
    'PHA': dict(imp=0x48), 'PHP': dict(imp=0x08), 'PLA': dict(imp=0x68), 'PLP': dict(imp=0x28),
    'ROL': dict(acc=0x2A, zp=0x26, zpx=0x36, abs=0x2E, absx=0x3E),
    'ROR': dict(acc=0x6A, zp=0x66, zpx=0x76, abs=0x6E, absx=0x7E),
    'RTI': dict(imp=0x40), 'RTS': dict(imp=0x60),
    'SBC': dict(imm=0xE9, zp=0xE5, zpx=0xF5, abs=0xED, absx=0xFD, absy=0xF9, indx=0xE1, indy=0xF1),
    'SEC': dict(imp=0x38), 'SED': dict(imp=0xF8), 'SEI': dict(imp=0x78),
    'STA': dict(zp=0x85, zpx=0x95, abs=0x8D, absx=0x9D, absy=0x99, indx=0x81, indy=0x91),
    'STX': dict(zp=0x86, zpy=0x96, abs=0x8E),
    'STY': dict(zp=0x84, zpx=0x94, abs=0x8C),
    'TAX': dict(imp=0xAA), 'TAY': dict(imp=0xA8), 'TSX': dict(imp=0xBA), 'TXA': dict(imp=0x8A),
    'TXS': dict(imp=0x9A), 'TYA': dict(imp=0x98),
}
SIZE = dict(imp=1, acc=1, imm=2, zp=2, zpx=2, zpy=2, abs=3, absx=3, absy=3, ind=3, indx=2, indy=2, rel=2)
ZP2ABS = dict(zp='abs', zpx='absx', zpy='absy')


class AsmError(Exception):
    pass


INCLUDE_DIRS = [os.path.dirname(os.path.abspath(__file__)),
                os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'common')]


def expand(text):
    """.include "FILE" lines replaced by the file's text (the build scripts
    call it on rt.asm, so their own scans see the included labels too)."""
    out = []
    for ln in text.split('\n'):
        m = re.match(r'^\s*\.include\s+"([^"]+)"', ln)
        if not m:
            out.append(ln)
            continue
        for d in INCLUDE_DIRS:
            f = os.path.join(d, m.group(1))
            if os.path.exists(f):
                out.append(expand(open(f).read()))
                break
        else:
            raise AsmError('no include file %s' % m.group(1))
    return '\n'.join(out)


def _split_operands(s):
    """Split on commas outside of double quotes."""
    out, cur, q = [], '', False
    for ch in s:
        if ch == '"':
            q = not q
        if ch == ',' and not q:
            out.append(cur.strip()); cur = ''
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


def sysnames(path):
    """NAME = $hex lines of an include (c128/sys.inc): {NAME: value}."""
    out = {}
    for ln in open(path):
        m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*\$([0-9A-Fa-f]+)', ln)
        if m:
            out[m.group(1)] = int(m.group(2), 16)
    return out


def c128names():
    """The C128 mode's names, the repo's c128/sys.inc (docs/C128.md)."""
    import os
    return sysnames(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'c128', 'sys.inc'))


class Assembler:
    def __init__(self, origin, defines=(), names=None):
        """defines: the names .ifdef sees (e.g. {'C128'}); names: values
        that replace a NAME = ... line's (the C128 build's system names)."""
        self.origin = origin
        self.defines = set(defines)
        self.names = names or {}

    def _cond(self, lines):
        """.ifdef/.ifndef/.else/.endif: skipped lines become empty."""
        out, stack = [], []
        for ln in lines:
            w = ln.split(';', 1)[0].split()
            d = w[0].lower() if w else ''
            if d in ('.ifdef', '.ifndef'):
                on = (w[1] in self.defines) == (d == '.ifdef')
                stack.append([on, all(s[0] for s in stack)])
                out.append('')
                continue
            if d == '.else':
                stack[-1][0] = not stack[-1][0]
                out.append('')
                continue
            if d == '.endif':
                stack.pop()
                out.append('')
                continue
            out.append(ln if all(s[0] for s in stack) else '')
        if stack:
            raise AsmError(".ifdef without .endif")
        return out

    def _eval(self, expr, symbols, final):
        """Evaluate expression. Returns (value, known_now)."""
        e = expr.strip()
        part = None
        if e.startswith('<'):
            part, e = 'lo', e[1:].strip()
        elif e.startswith('>'):
            part, e = 'hi', e[1:].strip()
        tokens = re.findall(r"'.'|\$[0-9A-Fa-f]+|%[01]+|\d+|[A-Za-z_.][A-Za-z_0-9.]*|[+\-]", e)
        if ''.join(tokens) != e.replace(' ', ''):
            raise AsmError("bad expression: %r" % expr)
        val, sign, known, expect_term = 0, 1, True, True
        for t in tokens:
            if t in '+-':
                if expect_term and t == '-':
                    sign = -sign
                    continue
                sign = 1 if t == '+' else -1
                expect_term = True
                continue
            if t.startswith("'"):
                v = ord(t[1])
            elif t.startswith('$'):
                v = int(t[1:], 16)
            elif t.startswith('%'):
                v = int(t[1:], 2)
            elif t.isdigit():
                v = int(t)
            elif t in symbols:
                v = symbols[t]
            else:
                if final:
                    raise AsmError("undefined symbol: %s" % t)
                v, known = 0, False
            val += sign * v
            sign, expect_term = 1, False
        if part == 'lo':
            val &= 0xFF
        elif part == 'hi':
            val = (val >> 8) & 0xFF
        return val, known

    def _parse(self, line):
        """Return (label, kind, data) for one source line."""
        q = False
        for i, ch in enumerate(line):
            if ch == '"':
                q = not q
            elif ch == ';' and not q:
                line = line[:i]
                break
        line = line.rstrip()
        s = line.strip()
        if not s:
            return None, None, None
        label = None
        m = re.match(r'^([A-Za-z_.][A-Za-z_0-9.]*):\s*(.*)$', s)
        if m:
            label, s = m.group(1), m.group(2).strip()
        if not s:
            return label, None, None
        m = re.match(r'^([A-Za-z_.][A-Za-z_0-9.]*)\s*=\s*(.+)$', s)
        if m:
            return label, 'equ', (m.group(1), m.group(2))
        if s.startswith('.'):
            parts = s.split(None, 1)
            return label, 'dir', (parts[0].lower(), parts[1] if len(parts) > 1 else '')
        parts = s.split(None, 1)
        return label, 'op', (parts[0].upper(), parts[1].strip() if len(parts) > 1 else '')

    def _mode(self, mn, operand):
        """Return (mode, expr) syntactically."""
        o = operand.replace(' ', '')
        if mn in ('BCC', 'BCS', 'BEQ', 'BMI', 'BNE', 'BPL', 'BVC', 'BVS'):
            return 'rel', o
        if o == '' or o.upper() == 'A':
            return ('acc' if 'acc' in OPS[mn] else 'imp'), None
        if o.startswith('#'):
            return 'imm', o[1:]
        m = re.match(r'^\((.+),[Xx]\)$', o)
        if m:
            return 'indx', m.group(1)
        m = re.match(r'^\((.+)\),[Yy]$', o)
        if m:
            return 'indy', m.group(1)
        m = re.match(r'^\((.+)\)$', o)
        if m:
            return 'ind', m.group(1)
        m = re.match(r'^(.+),([XxYy])$', o)
        if m:
            return ('zp' + m.group(2).lower()), m.group(1)
        return 'zp', o

    def assemble(self, source):
        lines = self._cond(expand(source).split('\n'))
        parsed = []
        for n, ln in enumerate(lines, 1):
            try:
                p = self._parse(ln)
                if p[1] == 'equ' and p[2][0] in self.names:
                    p = (p[0], 'equ', (p[2][0], '$%04X' % self.names[p[2][0]]))
                parsed.append(p)
            except Exception as ex:
                raise AsmError("line %d: %s" % (n, ex))
        symbols = dict(self.names)      # (C128: its names, for code under .ifdef)
        own = set()                     # the labels the source defined
        decisions = {}
        self.branch_errors = []
        # Pass 1: addresses and addressing-mode decisions
        for pas in (1, 2):
            pc = self.origin
            out = bytearray()
            emitting = True
            for idx, (label, kind, data) in enumerate(parsed):
                try:
                    if label:
                        if pas == 1 and label in own:
                            raise AsmError("duplicate label %s" % label)
                        if pas == 1 and label in self.names:
                            raise AsmError("label %s is a system name (c128/sys.inc)" % label)
                        own.add(label)
                        symbols[label] = pc
                    if kind is None:
                        continue
                    final = pas == 2
                    if kind == 'equ':
                        v, known = self._eval(data[1], symbols, final)
                        if known:
                            symbols[data[0]] = v
                        continue
                    if kind == 'dir':
                        d, arg = data
                        if d == '.org':
                            pc, _ = self._eval(arg, symbols, True)
                            continue
                        if d == '.padto':
                            n, _ = self._eval(arg, symbols, True)
                            if pas == 2 and n < pc:
                                raise AsmError("code reaches $%04X, past .padto $%04X" % (pc, n))
                            pad = max(0, n - pc)
                            if emitting:
                                out += bytes(pad)
                            pc += pad
                            continue
                        if d == '.align':
                            n, _ = self._eval(arg, symbols, True)
                            pad = (-pc) % n
                            if emitting:
                                out += bytes(pad)
                            pc += pad
                            continue
                        if d == '.bss':
                            emitting = False
                            continue
                        if d == '.res':
                            n, _ = self._eval(arg, symbols, True)
                            if emitting:
                                out += bytes(n)
                            pc += n
                            continue
                        if d in ('.byte', '.word'):
                            for item in _split_operands(arg):
                                if item.startswith('"'):
                                    bs = item[1:-1].encode('latin-1')
                                    out += bs; pc += len(bs)
                                    continue
                                v, _ = self._eval(item, symbols, final)
                                if d == '.byte':
                                    out.append(v & 0xFF); pc += 1
                                else:
                                    out += bytes([v & 0xFF, (v >> 8) & 0xFF]); pc += 2
                            continue
                        raise AsmError("unknown directive %s" % d)
                    mn, operand = data
                    if mn not in OPS:
                        raise AsmError("unknown mnemonic %s" % mn)
                    mode, expr = self._mode(mn, operand)
                    if pas == 1:
                        if mode in ZP2ABS:
                            v, known = self._eval(expr, symbols, False)
                            if not (known and 0 <= v < 256 and mode in OPS[mn]):
                                mode = ZP2ABS[mode]
                        decisions[idx] = mode
                    mode = decisions[idx]
                    if mode not in OPS[mn]:
                        raise AsmError("%s does not support mode %s" % (mn, mode))
                    op = OPS[mn][mode]
                    size = SIZE[mode]
                    if final:
                        out.append(op)
                        if expr is not None:
                            v, _ = self._eval(expr, symbols, True)
                            if mode == 'ind' and v & 255 == 255:
                                raise AsmError('JMP (%s): $%04X, the 6502 reads its high byte from the page start' % (expr, v))
                            if mode == 'rel':
                                off = v - (pc + 2)
                                if not -128 <= off <= 127:
                                    self.branch_errors.append("line %d (%s): branch out of range (%d)" % (idx + 1, lines[idx].strip(), off))
                                out.append(off & 0xFF)
                            elif size == 2:
                                if mode != 'imm' and not 0 <= v < 256:
                                    raise AsmError("zero-page operand out of range")
                                if mode == 'imm' and not -256 < v < 256:        # (LDX #NAME, NAME not in the zero page)
                                    raise AsmError("#$%04X does not fit a byte: #< or #>?" % v)
                                out.append(v & 0xFF)
                            else:
                                out += bytes([v & 0xFF, (v >> 8) & 0xFF])
                    pc += size
                except AsmError as ex:
                    raise AsmError("asm line %d (%s): %s" % (idx + 1, lines[idx].strip(), ex))
        if self.branch_errors:
            raise AsmError("\n".join(self.branch_errors))
        return bytes(out), symbols
