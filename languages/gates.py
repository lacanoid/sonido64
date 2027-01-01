"""The C128 builds that run with the KERNAL's ROM out ($3E: RAM up to $FEFF
but the I/O), for memory at $C000-$CFFF: APL128, COBOL128. Tables there must
not be read by the KERNAL (names, buffers)."""
import re
from asm6502 import c128names

def gates(chunks, more={}):
    """(C128) each JSR and JMP to the KERNAL goes through a gate: its ROM
    switched in, what was there before (in a routine the KERNAL calls: the
    ROM) put back; A, X, Y and the flags as they are, both ways. more: the
    editor's parts (editor.PARTS), changed where they are"""
    names = {k for k, v in c128names().items() if 0xC000 <= v != 0xFF00}
    alias = {}                          # fk_open = OPEN (fstub.inc's)
    for c in chunks:
        for m in re.finditer(r'^(\w+)[ \t]*=[ \t]*(\w+)[ \t]*(?:;.*)?$', c, re.M):
            if m.group(2) in names:
                alias[m.group(1)] = m.group(2)
    used = set()
    def gate(m):
        n = alias.get(m.group(3), m.group(3))
        if n not in names:
            return m.group(0)
        used.add(n)
        return m.group(1) + m.group(2) + ' kg_' + n
    out = [re.sub(r'^((?:\w+:)?[ \t]*)(JSR|JMP)[ \t]+(\w+)(?=[ \t]*(?:;.*)?$)', gate, c, flags=re.M) for c in chunks]
    for k in more:
        more[k] = re.sub(r'^((?:\w+:)?[ \t]*)(JSR|JMP)[ \t]+(\w+)(?=[ \t]*(?:;.*)?$)', gate, more[k], flags=re.M)
    left = [ln for c in out + list(more.values()) for ln in c.split('\n')     # none past its gate
            for m in [re.match(r'^(?:\w+:)?[ \t]*(?:JSR|JMP)[ \t]+(\w+)', ln)]
            if m and (m.group(1) in names or m.group(1) in alias)]
    assert not left, left
    g = '\n; ---------------- the KERNAL\'s gates (abuild.py) ----------------\n'
    for n in sorted(used):
        g += 'kg_%s: PHA\n        JSR kgin\n        JSR %s\n        JMP kgout\n' % (n, n)
    g += """kgin:   PHA                     ; the configuration kept in the gate's PHA
        TXA
        PHA
        TSX
        LDA MMU_CR
        STA $0105,X
        LDA #$0E
        STA MMU_CR
        PLA
        TAX
        PLA
        RTS
kgout:  PHP
        PHA
        TXA
        PHA
        TSX
        LDA $0104,X
        STA MMU_CR
        LDA $0103,X             ; the flags in its place
        STA $0104,X
        PLA
        TAX
        PLA
        PLP
        PLP
        RTS

"""
    return [out[0] + g] + out[1:]      # (low: an NMI has BASIC's ROM in from $4000 up)
