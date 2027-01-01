; CBASIC128: the core's names and its ways into BASIC 7's ROM (docs/languages/CBASIC.md,
; The C128). The ROM covers $4000-$BFFF, where the program lies; so it is in
; only while one of its routines runs. What is here must stay below $4000.
; A number in memory goes to and from the FAC by our own routines: the ROM's
; would read it from bank 1, or from itself.
        .include "sys.inc"
CR_RAM0 = $0E                   ; the MMU: RAM 0 to $BFFF, the I/O, the KERNAL
.define LINPRT linprt7          ; (ours: gates.inc)
ERRJMP  = $03E4                 ; in RAM both banks see (6 bytes): IERROR's way to us
CPLOOP  = $5E                   ; the banks' copy loop (the FAC's place)

; the zero page: none that the arithmetic writes ($0F $14 $24-$2B $49-$54
; $58-$73 $79), nor TXTPTR, which its number reader uses
SD      = $31
W       = $33
L       = $35
AP      = $37
CURLIN  = $39
MEMSIZ  = $3B
ARYTAB  = $18
STREND  = $1A
FRETOP  = $1C
LINNUM  = $20
AT      = $3F
AL      = $40
AH      = $41
P       = $42
AD      = $44
M       = $46
SG      = $48
FSP     = $4A
T       = $4B
FACEXP  = $63
FACHO   = $64
FACMO   = $66
FACLO   = $67
FACSGN  = $68
ARGEXP  = $6A
ARGHO   = $6B
ARGSGN  = $6F
ARISGN  = $70
FACOV   = $71
CHRGOT  = $7A                   ; (ours, as the C64's: hook puts it there; CHRGET
                                ;  before it: gates.inc)
TXTPTR  = CHRGOT+1
BITS    = $03DF
SPREG   = $05                   ; SYS: P, then A X Y
SAREG   = $06
HIBASE  = $0A3B                 ; the 40 columns' screen's page
; the compiler's
PC      = $3F
OPA     = $41
OPK     = $43
PASS    = $44
TMPN    = $45
WP      = $46
VX      = $48
QP      = $4A
