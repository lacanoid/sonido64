# twins.py: POLYDBF and EDITDBF made from POLYSORT and EDITDAT (python3 twins.py)
import sys
def twin(s):
    for a, b in (('PEOPLE.DAT', 'PEOPLE.DBF'), ('SORTED.DAT', 'SORTED.DBF'), ('EDITDAT', 'EDITDBF'),
                 ('PROGRAM-ID. POLYSORT', 'PROGRAM-ID. POLYDBF'), ('"POLYSORT 1', '"POLYDBF 1'), ('* POLYSORT 1', '* POLYDBF 1')):
        s = s.replace(a, b)
    return s

if __name__ == '__main__':
    for a, b in (('polysort', 'polydbf'), ('editdat', 'editdbf')):
        open('examples/%s.cbl' % b, 'w').write(twin(open('examples/%s.cbl' % a).read()))
