#!/usr/bin/env python3
"""RUN64 MASM64 in the simulator (mtest.py), its bytes compared with ca65's
for the same source. python3 tests.py [PART ...]: ops sums fuzz own errors
names disasm line step stop files examples table dnames local include make
sym go (all when none is given)"""
import sys, os, re, random
D = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, D)
from mtest import *
from asm6502 import OPS
fails = count = 0
PROG, TABLE, FARAT = ('MASM128', 'C128.SYM', '9000') if M128 else ('MASM64', 'C64.SYM', 'C000')
FREEAT, SPRAT = ('9000', '0E00') if M128 else ('6400', '02C0')     # free between the source and the names; a sprite's place


def hx(s):
    """bytes in hex: the program's page $C0, $C1 where it is"""
    return ''.join({'C0': '13', 'C1': '14'}.get(b, b) for b in re.findall('..', s)) if M128 else s


def check(name, cond, info=''):
    global fails, count
    count += 1
    if not cond:
        fails += 1
        print('FAIL %s: %s' % (name, info))


ARG = dict(imp='', acc=' A', imm=' #$12', zp=' $34', zpx=' $34,X', zpy=' $34,Y', abs=' $1234', absx=' $1234,X',
           absy=' $1234,Y', ind=' ($1234)', indx=' ($34,X)', indy=' ($34),Y', rel=' *+5')


def same(name, src, theirs=None):
    """our bytes and ca65's"""
    a, c = masm(src)
    b = ca65(theirs or src)
    if b is None:
        check(name, False, 'ca65: ' + ca65.err)
    elif a != b:
        i = next((i for i in range(min(len(a or b''), len(b))) if a[i] != b[i]), -1)
        check(name, False, '%s; first at %d: %s / %s\n%s' % (c.said[:300], i, (a or b'')[i:i + 6].hex(), b[i:i + 6].hex(), c.halt))
    else:
        check(name, True)


def t_ops():
    """every instruction in every mode"""
    alls = [m + ARG[k] for m in sorted(OPS) for k in OPS[m]]
    check('151 instructions', len(alls) == 151, len(alls))
    for i in range(0, 151, 50):
        same('instructions %d on' % i, alls[i:i + 50])
    same('ASL LSR ROL ROR alone', ['ASL', 'LSR', 'ROL', 'ROR'], ['ASL A', 'LSR A', 'ROL A', 'ROR A'])
    same('the zero page\'s end', ['LDA $FF', 'LDA $100', 'LDA 255,X', 'LDA 256,X', 'LDX $FF,Y', 'LDX $100,Y', 'LDA $00FF', 'LDA $10,Y',
                                  'JMP $10', 'JSR $20', 'LDA %11111111', 'LDA %100000000'])
    same('names: before (zero page), after (two bytes)', [
        'EARLY = $20', 'LDA EARLY', 'LDA EARLY,X', 'STX EARLY,Y', 'LDA (EARLY),Y', 'LDA LATE', 'LDA LATE,X', 'STX LATE,Y', 'STY LATE,X', 'LDA (LATE,X)',
        'LDA #LATE', 'LDA <HERE', 'LDA >HERE', 'LDA <LATE', 'LATE = $30', 'HERE: LDA LATE', 'LDA HERE', 'LDA HERE-$C000', 'NEXT = LATE+1', 'LDA NEXT'])
    same('a name given from a later one', ['A1 = B1', 'LDA A1', 'B1 = $20', 'LDA B1'])
    same('branches as far as they go', ['FIRST: NOP'] + ['.RES 125'] + ['BNE FIRST', 'BEQ LAST', '.RES 127', 'LAST: BCC *', 'BCS *+2', 'BMI LAST', 'BVC LAST+1'])
    same('a sum that begins with a character', ['.BYTE "A"+1,"B" + 2,"C","D"', '.BYTE "E" ; E', '.BYTE "FG","H"-1', 'FOO:', 'BYTES NOP'], [".BYTE 'A'+1,'B'+2,'C','D'", ".BYTE 'E'", ".BYTE 'F','G','H'-1", 'FOO:', 'BYTES: NOP'])
    same('labels back and on', ['START: LDX #0', 'LOOP: LDA TEXT,X', 'BEQ DONE', 'STA $0400,X', 'INX', 'BNE LOOP', 'DONE: JMP START', 'TEXT: .BYTE "HELLO",0',
                                '.WORD START,DONE,TEXT', '.BYTE <TEXT,>TEXT'])
    same('*= and .ORG', ['LDA #1', '.RES 5', '.RES 3,$EA', 'HERE: JMP HERE'])
    same('lower case', ['loop: lda #1', 'Name = 5', 'ldx #name', 'jmp LOOP'], ['loop: lda #1', 'ldx #5', 'jmp loop'])


SUMS = '''1+2*3
2*3+1
10-3-2
100/7/2
-5
-5+3
1-2*3
$FF&$0F
$F0|$0F
$FF^$0F
1+2|4
6&3*2
1<<4
$100>>4
1<<4+1
<$1234
>$1234
<$1234+1
>$1234+$100
<($1234+$FF)
(1+2)*3
((2))
2*(3+4)-1
%1010+$A+10
'A'
'A'+1
-(1+2)*-2
*
*+2
*-*
5**
300*200
65535
-32768
100/-7
-100/7
$FFFF/$100
<-1
>-2
HERE-*
HERE+HERE/$100
HERE&$FF'''.split('\n')


def t_sums():
    same('sums', [x for s in SUMS for x in ('.WORD (' + s + ')&$FFFF',)] + ['HERE: NOP'])
    for s, v in (('"A"', 65), ('"A"+1', 66), ("'A", 65), ("'A+1", 66), ('$c000/256', 192)):
        a, c = masm(['.WORD ' + s])
        check(s, a == bytes([v & 255, v >> 8]), (a, c.said))


def fuzz(seed):
    r = random.Random(seed)
    n = r.randrange(20, 60)
    labs = ['L%d' % i for i in range(r.randrange(3, 12))]
    eq = {'E%d' % i: r.choice([r.randrange(256), r.randrange(256), r.randrange(65536)]) for i in range(5)}
    src, at = [], sorted(r.sample(range(n), len(labs)))
    early = [e for e in eq if r.random() < .5]
    src += ['%s = $%X' % (e, eq[e]) for e in early]
    def num(top):
        v = r.randrange(top)
        return r.choice(['$%X' % v, '%d' % v, '%' + bin(v)[2:]])
    def adr():
        k = r.random()
        if k < .4: return r.choice(labs) + r.choice(['', '', '+1', '-2', '+%d*2' % r.randrange(9)])
        if k < .7: return r.choice(sorted(eq))
        return num(r.choice([256, 65536]))
    def byt():
        k = r.random()
        if k < .3: return r.choice('<>') + r.choice(labs + sorted(eq))
        if k < .4: return "'%s'" % r.choice('ABC+*1')
        return num(256)
    for i in range(n):
        lab = labs[at.index(i)] + ': ' if i in at else ''
        k = r.random()
        if k < .1: s = '.BYTE ' + ','.join(byt() for _ in range(r.randrange(1, 5)))
        elif k < .2: s = '.WORD ' + ','.join(adr() for _ in range(r.randrange(1, 4)))
        else:
            m = r.choice(sorted(OPS))
            mode = r.choice([x for x in OPS[m]])
            if mode in ('zp', 'zpx', 'abs', 'absx', 'absy'):
                x = {'zpx': ',X', 'absx': ',X', 'absy': ',Y'}.get(mode, '')
                s = m + ' ' + (adr() if 'abs' in OPS[m] and (x == '' or 'abs' + x[1].lower() in OPS[m]) else num(256)) + x
            elif mode == 'zpy': s = m + ' ' + num(256) + ',Y'
            elif mode == 'imm': s = m + ' #' + byt()
            elif mode == 'ind': s = m + ' (%s)' % adr()
            elif mode == 'indx': s = m + ' (%s,X)' % num(256)
            elif mode == 'indy': s = m + ' (%s),Y' % num(256)
            elif mode == 'rel': s = m + ' *%s%d' % (r.choice('+-'), r.randrange(100))
            elif mode == 'acc': s = m + ' A'
            else: s = m
        if r.random() < .2: s += ' ; A NOTE'
        src.append(lab + s)
    return src + ['%s = %d' % (e, eq[e]) for e in eq if e not in early]


def t_fuzz():
    for seed in range(60):
        same('random program %d' % seed, fuzz(seed))


OWN = [                                 # (Turbo Assembler's forms, and what ca65 spells otherwise)
    ('labels without a colon', ['LOOP LDA #1', ' BNE LOOP', 'ALONE', 'JMP ALONE'], hx('A901D0FC4C04C0')),
    ('*= before the first byte', ['*= $C100', 'HERE JMP HERE'], hx('4C00C1')),
    ('* = with spaces', ['* = $C100', 'HERE: JMP HERE'], hx('4C00C1')),
    ('*=*+N: room', ['LDA #1', 'BUF *= *+3', 'RTS', '.WORD BUF'], None),
    ('.ORG', ['.ORG $C200', 'NOP'], 'EA'),
    ('.TEXT .BYT .BYTE', ['.TEXT "HI",13,"A"', '.BYT 1,2', '.BYTE "X;Y" ; NOTE'], '48490D410102583B59'),
    ('.SCREEN', ['.SCREEN "HELLO @1",32'], '08050C0C0F20003120'),
    ('.RES', ['.RES 2', '.RES 2,$FF'], '0000FFFF'),
    ('#-1', ['LDA #-1', '.BYTE -128'], 'A9FF80'),
    ('a character', ['LDA #"A"', "LDA #'A'", "CMP #'A", 'CMP #";"'], 'A941A941C941C93B'),
    ('no spaces', ['LDA#1', 'STA$D020', 'X1=5', 'LDX#X1'], 'A9018D20D0A205'),
    ('spaces', ['   LDA   #  1 +  2  ', 'STA   $0400 , X', 'LDA ( $FB ) , Y', 'NAME   =   4'], 'A9039D0004B1FB'),
    ('a note, an empty line', ['; NOTHING', ' ', 'NOP;', 'NOP ; "'], 'EAEA'),
    ('a zero page by *=', ['*= $FB', 'PTR *= *+2', '*= $C000', 'LDA (PTR),Y', 'STA PTR'], 'B1FB85FB'),
    ('long names, _', ['ABCDEFGHIJKLMNO1 = 1', 'ABCDEFGHIJKLMNO2 = 2', 'A_B = 3', '_X = 4', '.BYTE ABCDEFGHIJKLMNO1,ABCDEFGHIJKLMNO2,A_B,_X'], '01020304'),
    ('names X and Y', ['X = 1', 'Y = 2', 'LDA X,X', 'LDA #Y'], 'B501A902'),
    ('an instruction in a name', ['LDAX LDA #1', 'BNE LDAX'], 'A901D0FC'),
]


def t_own():
    for name, src, want in OWN:
        a, c = masm(src)
        if want is None:                # (the room keeps what was there)
            check(name, a and a[:2].hex() == 'a901' and a[5:].hex() == hx('6002C0').lower(), (a, c.said))
        else:
            check(name, a == bytes.fromhex(want), (a and a.hex(), c.said))
    a, c = masm(['*= $%s' % FREEAT, 'NOP'])
    check('a program between the source and the names', a == b'\xEA' and '$%s-$%s' % (FREEAT, FREEAT) in c.said, c.said)
    a, c = masm(['*= $%s' % SPRAT, '.RES 63,1'])
    check('a sprite at $' + SPRAT, a == b'\1' * 63, c.said)
    c = run(number(['LDA #1', 'STA $C100', 'RTS', 'SECOND LDA #2', 'STA $C100', 'RTS']) + ['RUN', 'M C100 C100', 'RUN SECOND', 'M C100 C100', 'EXIT'])
    check('RUN NAME', ':C100 01' in c.text and ':C100 02' in c.text and c.halt == 'returned', c.text[-400:])


ERRORS = [
    ('LDA #1 2', 'TOO MUCH ON THE LINE'), ('LDA', 'AN ADDRESS IS MISSING'), ('LDA #', 'A NUMBER OR A NAME IS MISSING'),
    ('LDA FOO', 'NO SUCH NAME: FOO'), ('LDA #256', 'MORE THAN A BYTE: USE < OR >'), ('.BYTE $FFD2', 'MORE THAN A BYTE: USE < OR >'),
    ('.WORD 65535+1', 'MORE THAN 65535'), ('LDA $12345', 'NUMBER TOO BIG'), ('LDA 65536', 'NUMBER TOO BIG'), ('LDA 12AB', 'NOT A NUMBER'),
    ('LDA %102', 'NOT A NUMBER'), ('LDA $', 'A NUMBER OR A NAME IS MISSING'), ('INX #1', 'NOT WITH THIS INSTRUCTION'),
    ('RTX', 'NO INSTRUCTION; A LABEL NEEDS A : AFTER'), ('FOO ; A SLIP', 'NO INSTRUCTION; A LABEL NEEDS A : AFTER'), ('.BYTE "AB"+1', 'TOO MUCH ON THE LINE'),
    ('STA #1', 'NOT WITH THIS INSTRUCTION'), ('LDX $1000,X', 'NOT WITH THIS INSTRUCTION'), ('LDA ($1000)', 'NOT WITH THIS INSTRUCTION'),
    ('STX $1000,Y', 'MUST BE 0 TO 255 (ZERO PAGE)'), ('LDA ($1000),Y', 'MUST BE 0 TO 255 (ZERO PAGE)'),
    ('LDA ($10),X', '(ADDRESS,X) OR (ADDRESS),Y ONLY'), ('LDA ($10,Y)', '(ADDRESS,X) OR (ADDRESS),Y ONLY'), ('LDA ($10', ') IS MISSING'),
    ('LDA $10,Z', 'X OR Y IS MISSING'), ('BNE *+200', 'TOO FAR FOR A BRANCH (127)'), ('BNE *-127', 'TOO FAR FOR A BRANCH (127)'),
    ('LDA #5/0', 'DIVISION BY ZERO'), ('LDA #((((((((1))))))))', 'TOO MANY BRACKETS'), ('LDA #(1', ') IS MISSING'), ('LAD #1', 'NOT AN INSTRUCTION: LAD'),
    ('LOOP: LAD', 'NOT AN INSTRUCTION: LAD'), ('LAD FOO', 'NOT AN INSTRUCTION: LAD'), ('*= LATER', 'NAMES HERE MUST COME EARLIER', 'LATER NOP'),
    ('.RES LATER', 'NAMES HERE MUST COME EARLIER', 'LATER NOP'), ('LOOP NOP', 'NAME TWICE: LOOP', 'LOOP NOP'), ('A = 5', 'A IS THE REGISTER'),
    ('LDA = 5', "AN INSTRUCTION'S NAME: LDA"), ('.BITE 1', 'NO SUCH WORD: BITE'), ('.TEXT "HELLO', 'A QUOTE IS MISSING'), ('5 LDA', 'A NAME STARTS WITH A LETTER'),
    ('?', 'WHAT IS THIS?'), ('BNE @LOOP', 'NO SUCH NAME: @LOOP'), ('BNE @', 'A NAME IS MISSING AFTER THE @'), ('@ABCDEFGHIJKLMN NOP', 'NAME TOO LONG: ABCDEFGHIJKLMN'),
    ('.INCLUDE FOO', 'A QUOTE IS MISSING'), ('.INCLUDE "FOO"', 'CANNOT READ: FOO'), ('.INCLUDE "FOO', 'A QUOTE IS MISSING'), ('ABCDEFGHIJKLMNOPQ = 1', 'NAME TOO LONG: ABCDEFGHIJKLMNOP'),
    ('LDA ABCDEFGHIJKLMNOPQ', 'NAME TOO LONG: ABCDEFGHIJKLMNOP'), ('F1 = F2', 'NOT KNOWN YET: F2', 'F2 = F3', 'F3 = 1'),
    ('*= $1000', 'MEMORY IN USE: $C000', None), ('STA (5),Y+1', 'TOO MUCH ON THE LINE'), ('LDA #1+', 'A NUMBER OR A NAME IS MISSING'),
]


def t_errors():
    for t in ERRORS:
        line, msg, rest = t[0], t[1], list(t[2:])
        if rest == [None]:
            continue
        two = msg.startswith('NAME TWICE')
        a, c = masm(['NOP', line] + rest + ['NOP'])
        want = '?%s IN %d\n1 ERROR\n' % (msg, 30 if two else 20)
        got = c.said[c.said.find('?'):]
        check(line, a is None and got.startswith(want), repr(c.said))
    for adr in ('$1000', '$9FFF+2+$1F00', '$CC00', '$0400', '$D000'):
        a, c = masm(['*= ' + adr, 'NOP', 'NOP'])
        check('*= ' + adr, a is None and re.search(r'\?MEMORY IN USE: \$[0-9A-F]{4} IN 20\n1 ERROR\nFREE: \$[0-9A-F]{4}-\$BEFF, \$C000-\$C[8B]FF', c.said), c.said)
    a, c = masm(['LDA FOO', 'NOP', 'LDA #300', 'BAR:', 'STA #1', 'JMP BAR'])
    check('all the errors in one go, each with its line', a is None and c.said.split('LINES')[1].split('\n\n')[0].strip('\n').split('\n')[:4] == [
        '?NO SUCH NAME: FOO IN 10', '?MORE THAN A BYTE: USE < OR > IN 30', '?NOT WITH THIS INSTRUCTION IN 50', '3 ERRORS'], c.said)
    a, c = masm(['LDA <LATE+$FF', 'HERE NOP', 'LATE NOP'])
    check('a size that changes', a is None and '?NAMES GIVEN TOO LATE FOR: HERE IN 20' in c.said, c.said)
    a, c = masm(['LDA FOO'] * 15)
    check('ten at most', c.said.count('?NO SUCH') == 10 and '10 ERRORS' in c.said, c.said)
    a, c = masm(['; NOTHING'])
    check('no bytes', a is None and 'NO BYTES' in c.said, c.said)
    c = run(['RUN', 'EXIT'])
    check('no source', 'NO BYTES' in c.text, c.text)
    c = run(['FOO', 'M ZZZ', 'EXIT'])
    check('at the prompt', '?SYNTAX ERROR' in c.text and '?NO SUCH NAME: ZZZ\n' in c.text, c.text)


def t_names():
    src = ['N%d = %d' % (i, i) for i in range(500)] + ['.WORD N0,N17,N255,N256,N499']
    a, c = masm(src, steps=400_000_000)
    check('500 names', a == b'\0\0\x11\0\xff\0\0\1\xf3\1', (a, c.said[-200:], c.halt))
    src = ['LONGNAME%d = %d' % (i, i) for i in range(560)]
    a, c = masm(src, steps=600_000_000)
    check('too many names' if not M128 else '560 names: room', a == b'' or '560 LINES: NO BYTES' in c.said if M128 else a is None and re.search(r'\?TOO MANY NAMES ERROR IN \d+', c.said) and 'READY' in c.said, (c.said[-200:], c.halt))


def t_disasm():
    by = {}
    for m in OPS:
        for k in OPS[m]:
            by[OPS[m][k]] = (m, k)
    lens = dict(imp=1, acc=1, abs=3, absx=3, absy=3, ind=3)
    mem, want = bytearray(), []
    for op in range(256):
        a = 0x6000 + len(mem)
        if op in by:
            n = lens.get(by[op][1], 2)
            b = bytes([op, 0x85 if by[op][1] == 'rel' and op & 0x20 else 0x34, 0x12][:n])
        else:
            b = bytes([op])
        want.append((a, b, op in by))
        mem += b
    def put(c):
        c.mem[0x6000:0x6000 + len(mem)] = mem
    c = run(['D 6000 %X' % (0x6000 + len(mem) - 1), 'EXIT'], before=put)
    rows = [l for l in c.text.split('\n') if re.match(r'\.[0-9A-F]{4} ', l)]
    check('D: 256 rows', len(rows) == 256, len(rows))
    src = []
    for (a, b, ok), row in zip(want, rows):
        head = '.%04X  %-9s ' % (a, ' '.join('%02X' % x for x in b))
        check('D: %02X' % b[0], row.startswith(head) and (row[len(head):].strip() == '???') == (not ok), row)
        src += ['.org $%04X' % a, row[len(head):].strip() if ok else '.byte $%02X' % b[0]]
    check('D\'s text assembled by ca65: the same bytes', ca65(['.org $6000'] + src) == bytes(mem), ca65.err)
    c = run(['D 6000', 'D', 'EXIT'], before=put)
    rows = [l for l in c.text.split('\n') if re.match(r'\.[0-9A-F]{4} ', l)]
    check('D: 20 rows, then on', len(rows) == 40 and rows[20][1:5] == '%04X' % want[20][0], (len(rows), rows[20:21]))


def t_line():
    q = lambda s: re.sub(r'(?<![0-9A-F])C([234][0-9A-F]{2})(?![0-9A-F])', r'9\1', s).replace('0900', '2900') if M128 else s     # (free there)
    hi = 0x9000 if M128 else 0xC000
    ins = [m + ARG[k] for m in sorted(OPS) for k in OPS[m] if k != 'rel']
    b = ca65([q('.org $C400')] + ins)
    a, lines = hi + 0x400, []
    lens = dict(imp=1, acc=1, abs=3, absx=3, absy=3, ind=3)
    for i in ins:
        lines.append('A %X %s' % (a, i))
        m, k = i.split(' ')[0], next(k for k in ARG if ARG[k] == i[3:])
        a += lens.get(k, 2)
    c = run(lines + list(map(q, ['A C300 BNE C2F0', 'A C300 BNE $C2F0', 'A C310 .BYTE 1,2,"A"', 'A C320', 'A 0900 NOP', 'A C330 LDA #300',
                     ':C340 01 02 FF', 'M C340 C340', '.C350  A9 00     LDA #$42', ':0900 11', 'EXIT'])))
    check('A: all but the branches', bytes(c.mem[hi + 0x400:hi + 0x400 + len(b)]) == b, c.text[-300:])
    check('A: a branch', bytes(c.mem[hi + 0x300:hi + 0x302]).hex() == 'd0ee', bytes(c.mem[hi + 0x300:hi + 0x302]).hex())
    check('A: .BYTE', bytes(c.mem[hi + 0x310:hi + 0x313]) == b'\1\2A')
    check('A: not over MASM64', c.text.count('?%s IS THERE\n' % PROG) == 2, c.text[-600:])
    check('A: an error', '?MORE THAN A BYTE: USE < OR >\n' in c.text)
    check(': puts bytes', q(':C340 01 02 FF') in c.text.split(q('M C340 C340'))[1])
    check('. a row of D\'s typed over', bytes(c.mem[hi + 0x350:hi + 0x352]).hex() == 'a942', c.text[-300:])
    check('and out', c.halt == 'returned', c.halt)


STEP = ['PTR = $FB', '*= $C000', 'START LDA #<DATA', 'STA PTR', 'LDA #>DATA', 'STA PTR+1', 'LDY #2', 'LOOP LDA (PTR),Y', 'STA $C100,Y', 'STA $02',
        'DEY', 'BPL LOOP', 'JSR SUB', 'JMP (VEC)', 'NOP', 'BACK LDA $02', 'STA $C103', 'LDA #>AFTER', 'PHA', 'LDA #<AFTER', 'PHA', 'PHP', 'RTI', 'NOP',
        'AFTER LDX #5', 'TXA', 'PHA', 'LDA #"!"', 'JSR $FFD2', 'BRK', 'PLA', 'SEC', 'ADC #1', 'STA $C104', 'JMP $FFD2', 'SUB PHA', 'LDA #7', 'STA $C105', 'PLA', 'RTS',
        'DATA .BYTE 11,22,33', 'VEC .WORD BACK']


def t_step():
    c = run(number(STEP) + ['RUN', 'EXIT'])
    m = re.search(r'BRK AT (\$C0..) IN (\d+)\n(PC=.*)\n', c.text)
    line = 10 * (STEP.index('BRK') + 1)
    check('BRK: where, the line, the registers', m and int(m.group(2)) == line and m.group(3).startswith('PC=' + m.group(1)[1:] + ' A=21 X=05'), c.text[-300:])
    want = bytes([11, 22, 33])
    c = run(number(STEP) + ['Z', 'EXIT'])
    check('Z with nothing there', 'NOTHING TO STEP' in c.text)
    c = run(number(STEP) + ['RUN', 'M C100 C100'] + ['Z'] * 6 + ['M C100 C107', 'R', 'EXIT'])
    t = c.text
    check('Z on after a BRK to the end', "THE PROGRAM'S END" in t and 'NO PROGRAM STOPPED' in t, t[-700:])
    got = bytes(c.mem[AT + 0x100:AT + 0x106])
    check('what it did', got == want + bytes([11, 7, 7]), got.hex())
    # from the start, every step; the registers as the CPU has them
    def clear(c):
        c.mem[AT + 0x100:AT + 0x108] = bytes(8)
    lines = number(STEP) + ['RUN'] + ['Z'] * 70 + ['EXIT']
    c = run(lines, before=clear, norun=True)
    t = c.text
    got = bytes(c.mem[AT + 0x100:AT + 0x106])
    check('the whole program by Z', "THE PROGRAM'S END" in t and got == want + bytes([11, 7, 7]), (got.hex(), t[-900:]))
    n = t.split("THE PROGRAM'S END")[0]
    seq = re.findall(r'PC=([0-9A-F]{4}) A=(..) X=(..) Y=(..) S=(..) (\S+)', n)
    check('the stack where it was at the end', seq[-1][4] == seq[0][4], (seq[0], seq[-1]))
    c = run(number(['LDA #5', 'STA $FB', 'LDA #6', 'STA $20', 'BRK']) + ['RUN', 'M FB FB', 'M 20 20', ':FB 77', 'M FB FB', 'EXIT'])
    check('M and : see the stopped program\'s zero page', ':00FB 05' in c.text and ':0020 06' in c.text and ':00FB 77' in c.text, c.text[-500:])
    c = run(number(['SED', 'SEC', 'CLV', 'CLI', 'LDA #$FF', 'BRK']) + ['RUN', 'EXIT'])
    check('the flags', 'N.-.D..C' in c.text, c.text[-200:])


def t_stop():
    c = run(number(['LDX #3', 'HERE INC $C100', 'JMP HERE']) + ['RUN', 'R', 'M C000 C000', 'RUN', 'EXIT'], stop=100)
    check('RUN/STOP: where, the line', re.search(r'BREAK AT \$C00[25] IN [23]0\nPC=C00[25] A=00 X=03', c.text), c.text[-500:])


def text(src):
    return ('\r'.join(src) + '\r').encode()


def t_files():
    d = Disk({b'HELLO.ASM': ('U', text(['LDA #"H"', 'JSR $FFD2', 'RTS'])), b'OTHER': ('S', text(['X']))})
    c = run(['LOAD "HELLO"', 'LIST', 'RUN', '40 NOP', 'SAVE', 'SAVE "NEW"', 'DIR', 'DIR *', 'NEW', 'LIST', 'EXIT'], disk=d)
    t = c.text
    check('LOAD, numbered', '10 LDA #"H"\n20 JSR $FFD2\n30 RTS\n' in t, t[:900])
    check('RUN', '$C000-$C005\nH\nREADY.' in t, t[-900:])
    check('SAVE, SAVE "NEW"', d.files.get(b'NEW.ASM', (0, b''))[1] == text(['LDA #"H"', 'JSR $FFD2', 'RTS', 'NOP']) == d.files[b'HELLO.ASM'][1], d.files)
    a, b = t.split('DIR\n')[1].split('DIR *\n')
    check('DIR: .ASM; DIR *: all', 'HELLO.ASM' in a and 'OTHER' not in a and 'OTHER' in b, a)
    check('and out', c.halt == 'returned', c.halt)
    c = run(['EXIT'], disk=Disk({b'HELLO.ASM': ('U', text(['LDA #"H"', 'JSR $FFD2', 'RTS']))}), args='HELLO /R')
    check('MASM64 HELLO /R', '$C000-$C005\nH\nREADY.' in c.text, c.text)
    c = run(['LIST', 'EXIT'], disk=Disk({b'HELLO.ASM': ('U', text(['RTS']))}), args='HELLO')
    check('MASM64 HELLO', '10 RTS' in c.text and 'ASSEMBLING' not in c.text, c.text)
    c = run(['30 RTS', '10 NOP', '20 NOP', '20', 'RENUM', 'LIST', 'LIST 20-', 'EXIT'])
    check('lines, RENUM', '\n10 NOP\n20 RTS\n' in c.text, c.text)


def t_examples():
    """each assembles; HELLO runs, the others until a key"""
    import glob
    for f in sorted(glob.glob(os.path.join(D, 'examples', '*.asm'))):
        own = f.replace('/examples/', '/examples128/')     # (the C128's own, where it differs)
        f = own if M128 and os.path.exists(own) else f
        src = open(f, encoding='ascii').read().strip('\n').split('\n')
        n = os.path.basename(f)
        check(n + ': lines of 72 at most, upper case', max(map(len, src)) <= 72 and all(l == l.upper() for l in src), max(src, key=len))
        d = SYMD()
        a, c = masm(src, 'MAKE "X"' if n == 'hex.asm' else 'RUN', disk=d)
        if n == 'hex.asm':
            a = b'X' in d.files and bytes(d.files[b'X'][1][2:]) or None
            check(n + ': SYS where START is', a and int(a[a.index(b'\x9e') + 1:a.index(b'\x9e') + 5]) == BASE + a.index(b'\xAD\0\2'), a and a[:12])
        check(n + ' assembles', a is not None, c.said)
        if n == 'hello.asm':
            c = run(number(src) + ['RUN', 'EXIT'])
            check(n + ' runs', 'HELLO' in after(c, 'RUN') and c.halt == 'returned', c.text[-300:])
        if n != 'sprite.asm':           # (two places: ld65 puts them one after the other)
            q = [re.sub(r'#"(.)"', r"#'\1'", re.sub(r'^(@?[A-Z]\w*)(?= +[A-Z.*])', r'\1:', l)).replace('*=', '.ORG').replace('.TEXT', '.BYTE') for l in src]
            b = ca65(eq(x for x in NAMES if not any(l.startswith(x[0] + ' ') for l in src)) + q)
            check(n + ', colons added, by ca65', a == b, ca65.err)


def eq(xs):
    return ['%s = $%X' % (n, a) for n, a, *_ in xs]


def SYMD(**kw):
    """a disk with C64.SYM and the sources given (NAME_EXT)"""
    return Disk(dict({TABLE.encode(): ('P', C64SYM)}, **{}) | {k.replace('_', '.').encode(): ('U', text(v)) for k, v in kw.items()})


def t_table():
    """the C64's names"""
    for i in range(0, len(NAMES), 60):
        xs = NAMES[i:i + 60]
        src = ['LDA ' + n for n, *_ in xs] + ['.WORD ' + n for n, *_ in xs]
        a, c = masm(src, disk=SYMD())
        b = ca65(eq(xs) + src)
        check('names %d on, as ca65 with their values given' % i, a == b, (c.said[-300:], ca65.err[:200]))
    a, c = masm(['LDA BORDER', 'JSR CHROUT', 'LDA NDX', 'BORDER = 5'], disk=SYMD())
    check('your own name wins, given late', a and a.hex() == 'ad0500' + '20d2ff' + ('a5d0' if M128 else 'a5c6'), (a and a.hex(), c.said))
    a, c = masm(['BORDER = 5', 'LDA BORDER', 'STA EXTCOL'], disk=SYMD())
    check('and given first', a and a.hex() == 'a5058d20d0', c.said)
    a, c = masm(['BUFR = TBUFFR+1', '*= BUFR+$BF00', 'HERE LDA #<CHROUT', 'STA BUFR', 'BNE HERE'], disk=SYMD())
    check('in *= and =', a is None and 'MEMORY IN USE: $C23D' not in c.said or a.hex() == 'a9d28d3d03d0f9', (a and a.hex(), c.said))
    a, c = masm(['LDA BORDER'])
    check('no table on the disk: said', a is None and "?NO SUCH NAME: BORDER IN 10\n1 ERROR\n%s (%s NAMES): NOT ON DRIVE 8\n" % (TABLE, TABLE[:-4]) in c.said, c.said)
    a, c = masm(['LDA #1'])
    check('not looked for without need', 'C64' not in c.said and c.mem[SYM['TABIN']] == 0)
    a, c = masm(['LDA BORDERS'], disk=SYMD())
    check('not in the table either', '?NO SUCH NAME: BORDERS IN 10\n1 ERROR\n\n' in c.said, c.said)
    c = run(number(['LDA BORDER']) + ['RUN', 'RUN'] + ['SAVE "X"', 'LOAD "X"', 'EXIT'], disk=SYMD(), norun=True)
    check('kept through SAVE and LOAD', c.mem[SYM['TABIN']] == 1 and bytes((c.view.bank1 if M128 else c.mem)[SYM['TABAT']:SYM['TABAT'] + len(C64SYM) - 2]) == C64SYM[2:], c.text[-300:])
    c = run(number(['LDA BORDER']) + ['RUN', '20 *= $A300', '30 NOP', 'RUN', '30', '20', 'RUN', 'EXIT'], disk=SYMD(), norun=True)
    check('a program in its room: it goes, and comes again', len(re.findall('LINES?, ', c.text)) == 3 and c.mem[SYM['TABIN']] == 1, c.text[-500:])
    c = run(['10 LDA #0', '20 LDX #0', '30 STA $A200,X', '40 INX', '50 BNE *-4', '60 LDA NDX', '70 RTS', 'RUN', '10 LDA #1', 'RUN', 'EXIT'], disk=SYMD())
    check('spoiled by a program: loaded again', c.halt == 'returned' and c.text.count('LINES, $C000-$C00C') == 2, c.text[-400:])
    c = run(['M BORDER', 'M SP0X SP0X', 'A C000 JSR CHROUT', '', 'D C000 C000', 'D CHROUX', 'EXIT'], disk=SYMD())
    check('in the monitor', ':D020' in c.text and ':D000' in c.text and '.C000  20 D2 FF  JSR $FFD2   ;CHROUT\n' in c.text and '?NO SUCH NAME: CHROUX' in c.text, c.text[-900:])
    c = run(['M BORDER', 'EXIT'])
    check('and without a table', "?NO SUCH NAME: BORDER\n%s (%s NAMES): NOT ON DRIVE 8\n" % (TABLE, TABLE[:-4]) in c.text, c.text)
    c = run(number(['A%d = %d' % (i, i) for i in range(560)] + ['LDA A559', 'LDA NDX']) + ['RUN', 'EXIT'], disk=SYMD(), norun=True, steps=900_000_000)
    if M128:                            # (bank 1: room for both)
        check('560 names, and the table', '562 LINES' in c.text and '?' not in after(c, 'RUN'), (c.text[-300:], c.halt))
        return
    check('no room for it: said', "NO ROOM FOR C64.SYM (C64 NAMES)" in c.text and '?NO SUCH NAME: NDX' in c.text, (c.text[-300:], c.halt))


def t_dnames():
    at = 0x9000 if M128 else 0x6000     # (free on both)

    def P(s):
        return re.sub(r'(?<![0-9A-F])60([01][0-9A-F])(?![0-9A-F])', r'90\1', s).replace('AD 00 60', 'AD 00 90').replace(';ZP_FREE', ';ZP_FREE+1') if M128 else s

    def run(lines, **kw):
        return globals()['run'](list(map(P, lines)), **kw)

    def put(c):
        b = bytes.fromhex('a5a1' 'ea' 'ad2804' '8d20d0' 'a209' 'b1fb' '0a' 'd0f3' 'bd0104' 'a930' '20c0ff' 'ad0060')
        b = b[:-1] + bytes([at >> 8])
        c.mem[at:at + len(b)] = b
    c = run(number(['LDA NDX', 'MYPLACE = $6000', 'A_LONG_NAME_OF16 = $6002']) + ['RUN', 'D 6000 6018', 'EXIT'], disk=SYMD(), before=put, norun=True)
    want = """.6000  A5 A1     LDA $A1     ;TIME+1
.6002  EA        NOP
.6003  AD 28 04  LDA $0428   ;SCREEN+40
.6006  8D 20 D0  STA $D020   ;BORDER
.6009  A2 09     LDX #$09
.600B  B1 FB     LDA ($FB),Y ;ZP_FREE
.600D  0A        ASL A
.600E  D0 F3     BNE $6003
.6010  BD 01 04  LDA $0401,X ;SCREEN+1
.6013  A9 30     LDA #$30
.6015  20 C0 FF  JSR $FFC0   ;OPEN
.6018  AD 00 60  LDA $6000   ;MYPLACE
"""
    check('D', P(want) in c.text, c.text[-900:])
    rows = want.strip().split('\n')
    c = run(number(['LDA NDX', 'A_LONG_NAME_OF16 = $6003']) + ['RUN', rows[3].replace('D020', 'D021'), rows[7].replace('6003', '6000'), 'D 600E 600E', 'EXIT'], disk=SYMD(), before=put, norun=True)
    check('a row with its name typed over', c.mem[at + 7] == 0x21 and c.mem[at + 15] == 0xF0, c.text[-300:])
    c = run(number(['A_LONG_NAME_OF16 = $6003', 'NOP']) + ['RUN', 'D 600E 6012', 'EXIT'], before=put, norun=True)
    check('a long name, no table', P('.600E  D0 F3     BNE $6003 ;A_LONG_NAME\n.6010  BD 01 04  LDA $0401,X\n') in c.text, c.text[-300:])


def t_local():
    same('@ names', ['ONE: LDX #1', '@LOOP: DEX', 'BNE @LOOP', 'BEQ @END', '@END: RTS', 'TWO: LDX #2', '@LOOP: DEX', 'BNE @LOOP', 'JMP @END', '@END: LDA @LOOP', 'JMP TWO',
                     'THREE = 5', '@LOOP: BNE @LOOP', '@1: BEQ @1'])
    a, c = masm(['@L DEX', 'BNE @L', 'NEXT LDA #1', '@L STA $D020', 'BNE @L'])
    check('without colons', a and a.hex() == 'cad0fda9018d20d0d0fb', c.said)
    a, c = masm(['@L NOP', '@L NOP'])
    check('twice', '?NAME TWICE: @L IN 20\n1 ERROR' in c.said, c.said)
    a, c = masm(['@L NOP', 'FOO NOP', 'BNE @L'])
    check('past a full name', '?NO SUCH NAME: @L IN 30\n1 ERROR' in c.said, c.said)


def t_include():
    parts = ['COL = 7', 'SUB LDA #COL', '@L DEX', ' BNE @L', ' RTS', '.TEXT "HI"']
    flat = ['START JSR SUB', 'JMP DONE'] + parts + ['DONE LDA COL', 'STA BORDER']
    src = ['START JSR SUB', 'JMP DONE', '.INCLUDE "PARTS"', 'DONE LDA COL', 'STA BORDER']
    a, c = masm(src, disk=SYMD(PARTS_ASM=parts))
    b, d = masm(flat, disk=SYMD())
    check('as if typed there', a is not None and a == b, (c.said, c.halt, a, b))
    check('its lines counted', ' 11 LINES, ' in c.said, c.said)
    a, c = masm(['.INCLUDE "PARTS.ASM"', '.INCLUDE "B" ; NOTE', 'BNE B1'], disk=SYMD(PARTS_ASM=parts, B_ASM=['B1 NOP', '.INCLUDE "C"', 'NOP'], C_ASM=['C1 LDA #3']))
    check('two, one with its own', a and a == masm(parts + ['B1 NOP', 'LDA #3', 'NOP', 'BNE B1'])[0], (a, c.said))
    a, c = masm(['.INCLUDE "BAD"', 'STA QQ'], disk=SYMD(BAD_ASM=['NOP', 'LDA #300', '', 'LDX NONE', 'NOP']))
    check('its errors: the line in it', '?MORE THAN A BYTE: USE < OR > IN 20 OF BAD\n?NO SUCH NAME: NONE IN 40 OF BAD\n?NO SUCH NAME: QQ IN 20\n3 ERRORS' in c.said, c.said)
    a, c = masm(['.INCLUDE "ME"'], disk=SYMD(ME_ASM=['NOP', '.INCLUDE "ME"']))
    check('itself: ended', a is None and '?TOO MANY .INCLUDES IN 20 OF ME' in c.said and 'READY' in c.said, c.said)
    a, c = masm(['.INCLUDE "BIG"'], disk=SYMD(BIG_ASM=['; ' + 'X' * 70] * 300))
    check('too big: said', a is None and '?NO ROOM FOR: BIG IN 10' in c.said, c.said)
    d = SYMD()
    d.files[b'E.ASM'] = ('U', b'')
    d.files[b'L.ASM'] = ('U', b'LDA #1\r\nLDA #2')
    a, c = masm(['NOP', '.INCLUDE "L"', '.INCLUDE "E"', 'NOP'], disk=d)
    check('no RETURN at its end, a PC\'s lines, an empty one', a and a.hex() == 'eaa901a902ea', (a, c.said))
    c = run(number(['LDX #1', '.INCLUDE "P"', 'RTS']) + ['RUN', 'G', 'EXIT'], disk=SYMD(P_ASM=['INX', 'BRK', 'INX']))
    check('BRK in it: the line', 'BRK AT $C003 IN 20 OF P\n' in c.text and c.halt == 'returned', c.text[-400:])
    c = run(number(src) + ['RUN', '5 NOP', 'RUN', 'EXIT'], disk=SYMD(PARTS_ASM=parts), norun=True)
    check('again after an edit', c.text.count('LINES, $C000') == 2, c.text[-400:])


def t_make():
    def made(src, line='MAKE "P"', disk=None, more=(), steps=80_000_000):
        d = disk or SYMD()
        c = run(number(src) + [line] + list(more) + ['EXIT'], disk=d, steps=steps)
        b = d.files.get(b'P', (None, None))[1]
        return b if b is None else bytes(b), c
    b, c = made(['LDA #65', 'JSR CHROUT', 'RTS'])
    head = bytes.fromhex('011c0b1c0a009e37313831000000' if M128 else '01080b080a009e32303631000000')
    check('no *=: 10 SYS %d first' % (BASE + 12), b == head + bytes.fromhex('a94120d2ff60') and '$%04X-$%04X' % (BASE, BASE + 17) in c.text, (b, c.text[-300:]))
    m = Machine([], [], Disk({}), None, max_steps=100000)
    m.load_prg(b)
    check('  it runs', 'A' in m.run(BASE + 12))
    b, c = made(['*= $1000', 'START LDA #1', 'JMP LATER', '*= $1010', 'LATER STA BORDER', 'RTS', '*= $1008', '.BYTE 1,2'])
    a = bytes.fromhex('a9014c1010') + b'\0\0\0\1\2' + bytes(6) + bytes.fromhex('8d20d060')
    check('*= up and down, the holes 0', b == b'\0\x10' + a, (b, c.text[-300:]))
    r = random.Random(5)
    data = [b for _ in range(700) for b in [r.randrange(256)] * 10]
    big = ['*= $%04X' % BASE, '.WORD LAST'] + ['.RES 10,%d' % b for b in data[::10]] + ['LAST RTS']
    b, c = made(big, steps=900_000_000)
    check('over MASM64 itself, 7 KB, three windows', b == bytes([1, BASE >> 8, 0x5B, (BASE + 7002) >> 8]) + bytes(data) + b'\x60', (b and len(b), c.text[-300:], c.halt))
    b, c = made(['*= $C000', '.RES 3072,5'])
    check('one window full', b == bytes([0, AT >> 8]) + b'\5' * 3072, b and len(b))
    b, c = made(['*= $%s' % SPRAT, '.BYTE 1', '*= $%s' % FARAT, 'NOP'])
    check('parts far apart: refused', b is None and '?ITS PARTS ARE TOO FAR APART: $%s-$%s\n' % (SPRAT, FARAT) in c.text, c.text[-300:])
    b, c = made(['LDA #300'])
    check('an error: no file', b is None and '1 ERROR' in c.text)
    b, c = made(['NOP'], more=['MAKE "P"', 'Z', 'SYM'])
    check('again: written over; nothing to step after it', b == head + b'\xEA' and 'NOTHING TO STEP' in c.text and c.halt == 'returned', c.text[-300:])
    b, c = made(['.INCLUDE "Q"', 'RTS'], disk=SYMD(Q_ASM=['NOP']))
    check('with an .INCLUDE: its own name kept', b == head + b'\xEA\x60', (b, c.text[-300:]))
    c = run(number(['BRK']) + ['RUN', 'MAKE "P"', 'R', 'EXIT'], disk=SYMD())
    check('with a program stopped', 'NO PROGRAM STOPPED' in c.text and c.halt == 'returned', c.text[-300:])
    a, c = masm(['*= $1000', 'NOP'])
    check('RUN says so', 'MAKE WRITES IT TO THE DISK' in c.said, c.said)


def t_sym():
    src = ['START LDA #1', 'LOOP BNE LOOP', '@L BNE @L', 'BORD = $D020', 'STA BORD', 'STA BGCOL0', 'ALSO = $C000', 'BIG_NAME_OF_16_L = $1234', 'MINUS = -1']
    d = SYMD()
    c = run(number(src) + ['SYM', 'RUN', 'SYM', 'SYM LOOP', 'SYM BORDER', 'SYM "OUT"', 'EXIT'], disk=d, norun=True)
    check('before RUN', 'NO NAMES: RUN FIRST' in c.text)
    check('SYM: by value', 'SYM\n$1234 BIG_NAME_OF_16_L\n$C000 START         $C000 ALSO\n$C002 LOOP          $D020 BORD\n\nREADY' in c.text, c.text[-800:])
    check('SYM NAME', 'SYM LOOP\n$C002\n' in c.text and 'SYM BORDER\n$D020\n' in c.text, c.text[-500:])
    f = d.files.get(b'OUT.SYM')
    got = f and names.parse(bytes(f[1]))
    check('SYM "OUT": a table', got == (1, 0, [('BIG_NAME_OF_16_L', 0x1234, 'name', 1), ('START', AT, 'name', 1), ('ALSO', AT, 'name', 1), ('LOOP', AT + 2, 'name', 1), ('BORD', 0xD020, 'name', 1)]), got)
    c = run(['SYM *', 'EXIT'], disk=SYMD())
    rows = re.findall(r'\$([0-9A-F]{4}) (\w+)', c.text.split('SYM *')[1])
    rows = [(a.replace('C000', '1300') if M128 else a, n) for a, n in rows]
    check('SYM *: the table', rows == [('%04X' % a, n) for n, a, *_ in sorted(NAMES, key=lambda x: x[1])], rows[:4])


def t_go():
    c = run(number(['LDX #5', 'BRK', 'INX', 'STX $C100', 'BRK', 'LDA #"!"', 'JSR $FFD2', 'RTS']) + ['RUN', 'G', 'M C100 C100', 'G', 'R', 'G', 'G C003', 'Z', 'Z', 'Z', 'Z', 'G', 'EXIT'])
    t = c.text
    check('G on after BRK, to the end', re.search(r'BRK AT \$C002 IN 20\n.*?G\nBRK AT \$C007 IN 50\nPC=C007 A=00 X=06.*?:C100 06.*?G\n!\n?\nREADY\.\nR\nNO PROGRAM', t, re.S), t[-1500:])
    check('G after the end: from the start', re.search(r'STOPPED\n\nREADY\.\nG\nBRK AT \$C002', t), t[-900:])
    check('G ADDRESS', re.search(r'G (?:C0|13)03\nBRK AT \$C007', t), t[-900:])
    check('and out', c.halt == 'returned', c.halt)
    c = run(number(['LDX #3', 'HERE INC $C100', 'JMP HERE']) + ['RUN', 'G', 'EXIT'], stop=100)
    check('RUN/STOP after G', c.text.count('BREAK AT') == 2, c.text[-400:])


PARTS = dict((k[2:], v) for k, v in list(globals().items()) if k.startswith('t_'))
if __name__ == '__main__':
    for p in sys.argv[1:] or PARTS:
        n, f = count, fails
        PARTS[p]()
        print('%-7s %4d checks, %d failed' % (p, count - n, fails - f))
    sys.exit(1 if fails else 0)
