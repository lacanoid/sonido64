import sys
def twin(s):
    for a, b in (('PEOPLE.DAT', 'PEOPLE.DBF'), ('SORTED.DAT', 'SORTED.DBF'), ('EDITDAT', 'EDITDBF'),
                 ('PROGRAM-ID. POLYSORT', 'PROGRAM-ID. POLYDBF'), ('"POLYSORT 1', '"POLYDBF 1'), ('* POLYSORT 1', '* POLYDBF 1')):
        s = s.replace(a, b)
    return s
