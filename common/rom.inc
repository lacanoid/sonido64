; ===========================================================================
; rom.inc - the C64's ROM entry points and system variables, in one place
;
; Every program here takes its ROM addresses from this file, never as bare
; numbers in the code. Three parts:
;
;   1. Documented: the KERNAL jump table ($FF81-$FFF3) and the RAM vectors,
;      as in the Commodore 64 Programmer's Reference Guide. Stable across
;      ROM versions; use these first.
;   2. Undocumented: routines inside the BASIC and KERNAL ROMs at their
;      fixed addresses, widely used but not an official interface. Right
;      for the stock C64 ROMs (and JiffyDOS, which keeps them); a changed
;      ROM may move them. Marked "used" when a program here calls it.
;   3. System variables: zero page and low RAM the ROM keeps.
;
; Symbols cost nothing when unused, so the tables are kept whole.
; ===========================================================================

; ---------------------------------------------------------------------------
; 1. Documented

; KERNAL jump table
SCINIT  = $FF81                 ; CINT: screen editor and VIC-II to start
IOINIT  = $FF84                 ; CIAs, SID volume, ... to start
RAMTAS  = $FF87                 ; clear page 0-3, find the RAM top
RESTOR  = $FF8A                 ; the vectors $0314-$0333 to start
VECTOR  = $FF8D                 ; read or set the vectors $0314-$0333
SETMSG  = $FF90                 ; KERNAL messages on/off (used)
SECOND  = $FF93                 ; secondary address after LISTEN
TKSA    = $FF96                 ; secondary address after TALK
MEMTOP  = $FF99                 ; read or set the top of RAM
MEMBOT  = $FF9C                 ; read or set the bottom of RAM
SCNKEY  = $FF9F                 ; scan the keyboard (used)
SETTMO  = $FFA2                 ; IEEE time-out
ACPTR   = $FFA5                 ; a byte from the serial bus
CIOUT   = $FFA8                 ; a byte to the serial bus
UNTLK   = $FFAB                 ; UNTALK
UNLSN   = $FFAE                 ; UNLISTEN
LISTEN  = $FFB1
TALK    = $FFB4
READST  = $FFB7                 ; the I/O status (used)
SETLFS  = $FFBA                 ; file number, device, secondary (used)
SETNAM  = $FFBD                 ; the file name (used)
OPEN    = $FFC0                 ; (used)
CLOSE   = $FFC3                 ; (used)
CHKIN   = $FFC6                 ; input from a file (used)
CHKOUT  = $FFC9                 ; output to a file (used)
CLRCHN  = $FFCC                 ; input and output back to default (used)
CHRIN   = $FFCF                 ; read a byte (used)
CHROUT  = $FFD2                 ; write a byte (used)
LOAD    = $FFD5                 ; (used)
SAVE    = $FFD8
SETTIM  = $FFDB                 ; set the clock
RDTIM   = $FFDE                 ; read the clock
STOP    = $FFE1                 ; RUN/STOP pressed?
GETIN   = $FFE4                 ; a key from the buffer (used)
CLALL   = $FFE7                 ; forget all files (used: a CLOSE to a
                                ; missing drive leaves its file in the table)
UDTIM   = $FFEA                 ; the clock and the STOP key (used)
KSCREEN = $FFED                 ; SCREEN: columns and rows
PLOT    = $FFF0                 ; read or set the cursor
IOBASE  = $FFF3                 ; the address of the I/O block

; RAM vectors
IERROR  = $0300                 ; BASIC: an error (X), or READY with X=$80 (used)
IMAIN   = $0302                 ; BASIC: the main loop (a typed line)
ICRNCH  = $0304                 ; BASIC: tokenize
IQPLOP  = $0306                 ; BASIC: LIST a token
IGONE   = $0308                 ; BASIC: run a statement
IEVAL   = $030A                 ; BASIC: evaluate a term
CINV    = $0314                 ; IRQ (used)
CBINV   = $0316                 ; BRK
NMINV   = $0318                 ; NMI
IOPEN   = $031A                 ; the KERNAL's I/O routines, $031A-$0333
ILOAD   = $0330
ISAVE   = $0332

; ---------------------------------------------------------------------------
; 2. Undocumented (stock ROMs)

; BASIC
RESLST  = $A09E                 ; the keywords, in token order; the last
                                ; letter of each with bit 7 set
READY   = $A474                 ; print READY. and go to the main loop
LINKPRG = $A533                 ; set every line's link (used)
CRUNCH  = $A579                 ; tokenize the input buffer, through ICRNCH
FNDLIN  = $A613                 ; find line number LINNUM ($14/$15)
RUNC    = $A659                 ; clear the variables, as RUN (used)
STXTPT  = $A68E                 ; the text pointer to the program's start (used)
QPLOP   = $A717                 ; LIST: print a token, through IQPLOP
NEWSTT  = $A7AE                 ; run the next statement (used)
LINGET  = $A96B                 ; read a line number into LINNUM
LINPRT  = $BDCD                 ; print the number X (low) A (high)

; KERNAL
WARMST  = $E37B                 ; BASIC's warm start (RUN/STOP + RESTORE)
CLRSCR  = $E544                 ; clear the screen, cursor home (used)
IRQ_KERNAL = $EA31              ; the KERNAL's IRQ: clock, keys, cursor (used)
IRQ_END = $EA81                 ; the end of an IRQ: registers back, RTI

; ---------------------------------------------------------------------------
; 3. System variables

TXTTAB  = $2B                   ; the start of the BASIC program (used)
VARTAB  = $2D                   ; its end: the variables start (used)
ARYTAB  = $2F                   ; the arrays
STREND  = $31                   ; the end of the arrays
FRETOP  = $33                   ; the bottom of the strings
MEMSIZ  = $37                   ; the top of BASIC's memory
LINNUM  = $14                   ; a line number (FNDLIN, LINGET)
STKEY   = $91                   ; $7F while RUN/STOP is held (used)
FA      = $BA                   ; the device last used (used)
NDX     = $C6                   ; keys in the buffer (used)
BLNSW   = $CC                   ; cursor blink off when not 0 (used)
BUF     = $0200                 ; BASIC's input buffer, 89 bytes
