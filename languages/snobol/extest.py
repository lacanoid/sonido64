"""what the examples are to do: (name, the keys, the disk, a test of the output and the disk)"""
T = b'The cat and the dog.\rThe END\r'
T = bytes(b - 32 if 97 <= b <= 122 else b + 128 if 65 <= b <= 90 else b for b in T)       # PETSCII
EXAMPLES = [
    ('hello', ['ADA'], {}, lambda t, d: 'HELLO, ADA\nBACKWARDS: ADA\n' in t),
    ('hello', ['ADA LOVELACE'], {}, lambda t, d: 'HELLO, ADA OF THE LOVELACES\n' in t),
    ('hello', [''], {}, lambda t, d: 'HELLO, NOBODY\n' in t),
    ('words', ['T'], {b'T': ('S', T)}, lambda t, d: '\n7 WORDS\n   3  THE\n   1  CAT\n   1  AND\n   1  DOG\n   1  END\n' in t),
    ('words', ['X'], {}, lambda t, d: 'NO SUCH FILE\n' in t),
    ('rot13', ['HELLO, WORLD', 'URYYB', '.'], {}, lambda t, d: '\nURYYB, JBEYQ\n' in t and '\nHELLO\n' in t),
    ('palin', ['NEVER ODD OR EVEN', 'HELLO', '...', '.'], {}, lambda t, d: 'EVEN\nYES\nHELLO\nNO, IT ENDS OLLEH\n' in t),
    ('dates', ['FROM 24.12.2026 TO 1/2/27.', 'NONE', '.'], {}, lambda t, d: '\nFROM 2026-12-24 TO 2027-02-01.\n' in t),
    ('numbered', ['T', 'N'], {b'T': ('S', b'ONE\rTWO\r')}, lambda t, d: '\n2 LINES\n' in t and d.files[b'N'][1] == b'   1  ONE\r   2  TWO\r'),
]
