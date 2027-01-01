#!/usr/bin/env python3
"""dBase III .DBF files on the host (docs/languages/XBASE.md): to and from CSV, a
check of the format, and the COBOL examples' tables.

    dbf.py tocsv FILE.DBF [OUT.CSV]      the records (and a DELETED column
                                         when any is marked) as CSV
    dbf.py fromcsv IN.CSV OUT.DBF SPEC   SPEC: NAME:C:10,SCORE:N:3[:DEC],...
    dbf.py check FILE.DBF                the header against the format,
                                         the fields and records listed

Text in the file is ASCII (a PC reads it as it is); on the C64 COBOL turns
a-z into PETSCII's $C1-$DA and back (its capitals are ASCII's). See
languages/dbf.inc for the C64's side.
"""
import csv, datetime, struct, sys

def write(fields, records, date=None):
    """fields: [(name, type 'C' 'N' 'D' 'L', width, decimals)], records:
    lists of values (or (deleted, values)); -> the file's bytes"""
    date = date or datetime.date.today()
    rlen = 1 + sum(f[2] for f in fields)
    out = bytearray(struct.pack('<BBBBIHH20x', 3, date.year - 1900, date.month, date.day,
                                len(records), 32 + 32 * len(fields) + 1, rlen))
    for name, typ, width, dec in fields:
        assert len(name) <= 10 and typ in 'CNDL' and 0 < width < 256
        out += struct.pack('<11sc4xBB14x', name.upper().encode('ascii'), typ.encode(), width, dec)
    out.append(0x0D)
    for r in records:
        deleted, vals = r if isinstance(r, tuple) else (False, r)
        out.append(0x2A if deleted else 0x20)
        for (name, typ, width, dec), v in zip(fields, vals):
            if typ == 'N':
                t = ('%.*f' % (dec, float(v)) if dec else '%d' % int(v)) if str(v).strip() != '' else ''
                t = t.rjust(width)
            else:
                t = str(v).ljust(width)
            assert len(t) == width, (name, v)
            out += t.encode('ascii')
    out.append(0x1A)
    return bytes(out)

def read(data):
    """-> (fields, [(deleted, [values as text, trailing spaces off])], date)"""
    ver, y, m, d, n, hlen, rlen = struct.unpack('<BBBBIHH', data[:12])
    fields, p = [], 32
    while data[p] != 0x0D:
        name, typ, width, dec = struct.unpack('<11sc4xBB', data[p:p + 18])
        fields.append((name.split(b'\0')[0].decode('ascii'), typ.decode(), width, dec))
        p += 32
    recs, p = [], hlen
    for i in range(n):
        r = data[p:p + rlen]
        p += rlen
        vals, q = [], 1
        for f in fields:
            vals.append(r[q:q + f[2]].decode('ascii').rstrip())
            q += f[2]
        recs.append((r[0] == 0x2A, vals))
    return fields, recs, datetime.date(1900 + y, m, d)

def check(data):
    """the format's rules, exactly (dBase III, no memo): a list of what is
    wrong (empty: a file a PC tool opens)"""
    bad = []
    if len(data) < 33:
        return ['shorter than a header']
    ver, y, m, d, n, hlen, rlen = struct.unpack('<BBBBIHH', data[:12])
    if ver != 3: bad.append('version byte %02X, not 03' % ver)
    if not (1 <= m <= 12 and 1 <= d <= 31): bad.append('date %d-%d-%d' % (y, m, d))
    if any(data[12:32]): bad.append('reserved header bytes 12-31 not zero')
    p, nf, width = 32, 0, 1
    while p < len(data) and data[p] != 0x0D:
        f = data[p:p + 32]
        name = f[:11]
        if b'\0' not in name or any(name[name.index(b'\0'):]): bad.append('field %d: name not NUL-padded' % nf)
        nm = name.split(b'\0')[0]
        if not nm or not all(chr(c).isupper() or chr(c).isdigit() or c == 0x5F for c in nm) or not chr(nm[0]).isalpha():
            bad.append('field %d: name %r' % (nf, nm))
        if chr(f[11]) not in 'CNDL': bad.append('field %d: type %r' % (nf, chr(f[11])))
        if any(f[12:16]) or any(f[18:32]): bad.append('field %d: reserved bytes not zero' % nf)
        if f[11] == ord('N') and (f[16] > 19 or f[17] > max(0, f[16] - 2)): bad.append('field %d: N %d,%d' % (nf, f[16], f[17]))
        if f[11] == ord('C') and f[17]: bad.append('field %d: C with decimals' % nf)
        width += f[16]
        nf += 1
        p += 32
    if hlen != 32 + 32 * nf + 1: bad.append('header length %d, %d fields' % (hlen, nf))
    if rlen != width: bad.append('record length %d, the fields %d' % (rlen, width))
    end = hlen + n * rlen
    if len(data) != end + 1 or data[end:] != b'\x1a': bad.append('%d bytes, %d records: not ended by $1A' % (len(data), n))
    if not bad:
        fields, recs, _ = read(data)
        for i in range(n):
            r = data[hlen + i * rlen: hlen + (i + 1) * rlen]
            if r[0] not in (0x20, 0x2A): bad.append('record %d: flag %02X' % (i + 1, r[0]))
            if any(c < 32 or c > 126 for c in r): bad.append('record %d: not ASCII text' % (i + 1))
            q = 1
            for f in fields:
                t = r[q:q + f[2]].decode('latin-1')
                q += f[2]
                if f[1] == 'N' and t.strip():
                    try: float(t)
                    except ValueError: bad.append('record %d, %s: %r not a number' % (i + 1, f[0], t))
    return bad

def spec(s):
    out = []
    for f in s.split(','):
        p = f.split(':')
        out.append((p[0].upper(), p[1].upper(), int(p[2]), int(p[3]) if len(p) > 3 else 0))
    return out

def people(n=150, seed=64):
    """the COBOL examples' table (PEOPLE.DAT, PEOPLE.DBF): invented people,
    a score, a name, a city, a year; the same every time"""
    import random
    rnd = random.Random(seed)
    first = ('ADA ALAN ANNA BORIS CARLA DARKO EMA FRANC GRACE HANS IDA IGOR '
             'JANA JURE KARL LARA LUKA MAJA MARK MIA NIKO NINA OTO PIA ROK '
             'SARA TIM TINA UROS VERA ZORA ZOE BOB EVA JAN LEA MAX NEJC SIMON TEA').split()
    towns = ('KRANJ,BLED,PIRAN,KOPER,CELJE,PTUJ,IZOLA,BOVEC,IDRIJA,KAMNIK,'
             'MARIBOR,NOVO MESTO,TRIESTE,GRAZ,VILLACH,ZAGREB,RIJEKA,PULA').split(',')
    fields = [('SCORE', 'N', 3, 0), ('NAME', 'C', 10, 0), ('CITY', 'C', 12, 0), ('BORN', 'N', 4, 0)]
    recs = [[rnd.randrange(1000), '%s %s.' % (rnd.choice(first), chr(65 + rnd.randrange(26))),
             rnd.choice(towns), 1940 + rnd.randrange(70)] for _ in range(n)]
    return fields, recs

def dat_line(r):
    """a record as COBOL's line file has it (the FD: SCORE PIC 999, FILLER,
    NAME X(10), FILLER, CITY X(12), FILLER, BORN 9999)"""
    return '%03d %-10s %-12s %04d' % tuple(r)

if __name__ == '__main__':
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    if a[0] == 'tocsv':
        fields, recs, _ = read(open(a[1], 'rb').read())
        f = open(a[2], 'w', newline='') if len(a) > 2 else sys.stdout
        w = csv.writer(f)
        dl = any(d for d, _ in recs)
        w.writerow([x[0] for x in fields] + (['DELETED'] if dl else []))
        for d, v in recs:
            w.writerow(v + (['*' if d else ''] if dl else []))
    elif a[0] == 'fromcsv':
        rows = list(csv.reader(open(a[1], newline='')))
        open(a[2], 'wb').write(write(spec(a[3]), rows[1:]))
    elif a[0] == 'check':
        data = open(a[1], 'rb').read()
        bad = check(data)
        if bad:
            sys.exit('\n'.join(bad))
        fields, recs, date = read(data)
        print('%s: dBase III, %s, %d records (%d deleted), %d bytes each; %s' % (
            a[1], date, len(recs), sum(d for d, _ in recs), 1 + sum(f[2] for f in fields),
            ', '.join('%s %s %d%s' % (f[0], f[1], f[2], ',%d' % f[3] if f[3] else '') for f in fields)))
    else:
        sys.exit(__doc__)
