; ===========================================================================
; rom.inc - the C64's ROM entry points and system variables, in one place
;
; The reference: names and addresses are settled here first. The programs
; include sys.inc, the subset they use, copied from here; never bare ROM
; or system addresses in the code. Three parts:
;
;   1. Documented: the KERNAL jump table ($FF81-$FFF3) and the RAM vectors,
;      as in the Commodore 64 Programmer's Reference Guide. Stable across
;      ROM versions; use these first.
;   2. Undocumented: routines inside the BASIC and KERNAL ROMs at their
;      fixed addresses, widely used but not an official interface. Right
;      for the stock C64 ROMs (and JiffyDOS, which keeps them); a changed
;      ROM may move them. After each, "reads:" and "writes:" lines: the
;      zero page and low RAM it uses, named as in the ROM memory map;
;      "(traced in c64disasm)" where we followed the code in c64ref's
;      c64disasm: every access, through the routines it calls, to its
;      RTS (an error, through IERROR, not followed); the names as in
;      c64ref's c64mem. tools/romuse.py makes docs/ROM.md from them: which
;      programs use what, and the zero page each touches.
;   3. System variables: zero page and low RAM the ROM keeps.
;
; Names, in this order of preference:
;   1. pagetable.com's c64ref maps: c64mem (RAM), c64disasm (with
;      Commodore's BASIC source) and kernal (the jump table);
;   2. the Commodore 64 ROM Memory Map V1.2b, 1994, and its equate list
;      (zimmers.net/anonftp/pub/cbm/maps/C64rom.txt and C64rom.lib; the
;      KERNAL names as in C64rom.lib);
;   3. where neither names it, a name of ours, marked "(our name)".
; The tables here are kept whole; the programs do not include this file.
; ===========================================================================

; ---------------------------------------------------------------------------
; 1. Documented

; KERNAL jump table
CINT    = $FF81                 ; screen editor and VIC-II to start
IOINIT  = $FF84                 ; CIAs, SID volume, ... to start
RAMTAS  = $FF87                 ; clear page 0-3, find the RAM top
RESTOR  = $FF8A                 ; the vectors $0314-$0333 to start
VECTOR  = $FF8D                 ; read or set the vectors $0314-$0333
SETMSG  = $FF90                 ; KERNAL messages on/off
SECOND  = $FF93                 ; secondary address after LISTEN
TKSA    = $FF96                 ; secondary address after TALK
MEMTOP  = $FF99                 ; read or set the top of RAM
MEMBOT  = $FF9C                 ; read or set the bottom of RAM
SCNKEY  = $FF9F                 ; scan the keyboard
SETTMO  = $FFA2                 ; IEEE time-out
ACPTR   = $FFA5                 ; a byte from the serial bus
CIOUT   = $FFA8                 ; a byte to the serial bus
UNTLK   = $FFAB                 ; UNTALK
UNLSN   = $FFAE                 ; UNLISTEN
LISTEN  = $FFB1
TALK    = $FFB4
READST  = $FFB7                 ; the I/O status
SETLFS  = $FFBA                 ; file number, device, secondary
SETNAM  = $FFBD                 ; the file name
OPEN    = $FFC0                 ;
CLOSE   = $FFC3                 ;
CHKIN   = $FFC6                 ; input from a file
CHKOUT  = $FFC9                 ; output to a file
CLRCHN  = $FFCC                 ; input and output back to default
CHRIN   = $FFCF                 ; read a byte
CHROUT  = $FFD2                 ; write a byte
LOAD    = $FFD5                 ;
SAVE    = $FFD8
SETTIM  = $FFDB                 ; set the clock
RDTIM   = $FFDE                 ; read the clock
STOP    = $FFE1                 ; RUN/STOP pressed?
GETIN   = $FFE4                 ; a key from the buffer
CLALL   = $FFE7                 ; forget all files (a CLOSE to a
                                ; missing drive leaves its file in the table)
UDTIM   = $FFEA                 ; the clock and the STOP key
KSCREEN = $FFED                 ; SCREEN: columns and rows
PLOT    = $FFF0                 ; read or set the cursor
IOBASE  = $FFF3                 ; the address of the I/O block

; 6510 vectors
RESETV  = $FFFC                 ; (our name) the reset vector: the KERNAL's
                                ; start (a reset in software: JMP (RESETV))
BCOLDV  = $A000                 ; (our name) BASIC's cold start vector (BASIC
                                ; ROM): JMP (BCOLDV) as the KERNAL's reset ends
BWARMV  = $A002                 ; (our name) BASIC's warm start vector (BASIC
                                ; ROM): JMP (BWARMV) as RUN/STOP + RESTORE ends
NMIV    = $FFFA                 ; (our name) the NMI vector (in the RAM under
                                ; the KERNAL: used while the KERNAL is out)

; RAM vectors
IERROR  = $0300                 ; BASIC: an error (X), or READY with X=$80
IMAIN   = $0302                 ; BASIC: the main loop (a typed line)
ICRNCH  = $0304                 ; BASIC: tokenize
IQPLOP  = $0306                 ; BASIC: LIST a token
IGONE   = $0308                 ; BASIC: run a statement
IEVAL   = $030A                 ; BASIC: evaluate a term
USRPOK  = $0310                 ; BASIC: USR's JMP, to $0311/$0312
CINV    = $0314                 ; IRQ
CBINV   = $0316                 ; BRK
NMINV   = $0318                 ; NMI
IOPEN   = $031A                 ; the KERNAL's I/O routines, $031A-$0333
ICLOSE  = $031C                 ; CLOSE
ICHKIN  = $031E                 ; CHKIN
ICKOUT  = $0320                 ; CHKOUT
ICLRCH  = $0322                 ; CLRCHN
ICLALL  = $032C                 ; CLALL
IBSOUT  = $0326                 ; CHROUT
ILOAD   = $0330
ISAVE   = $0332
TBUFFR  = $033C                 ; the tape buffer, $033C-$03FB (free with no tape)

; ---------------------------------------------------------------------------
; 2. Undocumented (stock ROMs)

; By functional unit, in the order of the ROMs: the KERNAL's units are its
; source files' (EDITOR, SERIAL4.0, ...); BASIC's are ours, from its
; source's order. Each: its addresses, what it does, the RAM that is its
; own. These entry points stay where they are in a ROM patched with
; PATCH64 (docs/PATCH64.md): our programs call them.

; --- BASIC TABLES, $A000-$A389
;     the start vectors, statement and function addresses, keywords, error
;     messages, OK texts
RESLST  = $A09E                 ; the keywords, in token order; the last
                                ; letter of each with bit 7 set
                                ; data: no RAM
ERRPTRS = $A328                 ; (our name) the error messages' addresses,
                                ; a word each from error 1; each message's
                                ; last letter with bit 7 set
                                ; data: no RAM

; --- BASIC MEMORY, $A38A-$A473
;     the stack looked through (FOR, GOSUB), a block moved up, room
;     checked, errors
;     RAM: LOWTR $5F, HIGHTR $5A, HIGHDS $58, STREND $31, FRETOP $33,
;     CHANNL $13
BLTU    = $A3B8                 ; move a block up (bltu in the 1994 map):
                                ; LOWTR-HIGHTR (end + 1) to end at HIGHDS,
                                ; from the top down; A/Y = the new STREND
                                ; reads: LOWTR $5F-$60, HIGHTR $5A-$5B,
                                ;   HIGHDS $58-$59; REASON: A/Y against
                                ;   FRETOP $33-$34 (else the strings
                                ;   collected, then ?OUT OF MEMORY through
                                ;   IERROR)
                                ; writes: STREND $31-$32, INDEX $22, LOWTR-
                                ;   HIGHTR, HIGHDS (traced in the ROM)

; --- BASIC EDIT, $A474-$A741
;     READY and the main loop, a line put in, links, CRUNCH, a line found,
;     NEW, CLR, LIST
;     RAM: LINNUM $14, TXTTAB-MEMSIZ $2B-$38, TXTPTR $7A, COUNT $0B,
;     GARBFL $0F, BUF $0200
READY   = $A474                 ; print READY. and go to the main loop
                                ; writes: (no return) BASIC's main loop; first
                                ;   the string stack TEMPPT-LASTPT $16-$17 and
                                ;   TEMPST $19-$1B (the READY. text), MSGFLG
                                ;   $9D, then BUF, TXTPTR $7A-$7B, CURLIN+1
                                ;   $3A and what is typed (traced in
                                ;   c64disasm)
INSLIN  = $A4A2                 ; (our name) the main loop's line insert,
                                ; after LINGET and CRUNCH: Y the line's length
                                ; (CRUNCH's Y: the text + 5), LINNUM its
                                ; number, BUF its text
                                ; reads: LINNUM $14-$15, BUF, TXTTAB-VARTAB
                                ; writes: (no return: the main loop, through
                                ;   IMAIN) COUNT $0B, as FNDLIN, RUNC, BLTU
                                ;   and LNKPRG, $01FC-$01FF, the program
                                ;   (traced in the ROM)
LNKPRG  = $A533                 ; set every line's link (linkprg in the
                                ; 1994 map)
                                ; reads: TXTTAB $2B-$2C, the program
                                ; writes: INDEX $22-$23, the links (traced in
                                ;   c64disasm)
CRUNCH  = $A579                 ; tokenize the input buffer: JMP (ICRNCH)
                                ; reads: BUF, TXTPTR $7A-$7B
                                ; writes: BUF, COUNT $0B, ENDCHR $08, DORES
                                ;   $0F, BUFPTR $71, TXTPTR $7A-$7B (left just
                                ;   before BUF) (traced in c64disasm)
FNDLIN  = $A613                 ; find line number LINNUM ($14/$15)
                                ; reads: LINNUM $14-$15, TXTTAB $2B-$2C, the
                                ;   program
                                ; writes: LOWTR $5F-$60 (traced in c64disasm)
RUNC    = $A659                 ; clear the variables, as RUN
                                ; reads: TXTTAB $2B-$2C, VARTAB $2D-$2E,
                                ;   MEMSIZ $37-$38
                                ; writes: TXTPTR $7A-$7B, ARYTAB-STREND
                                ;   $2F-$32, FRETOP $33-$34, TEMPPT $16,
                                ;   OLDTXT+1 $3E, DATPTR $41-$42, SUBFLG $10;
                                ;   CLALL (LDTND-DFLTO $98-$9A; to a serial
                                ;   device STATUS $90, C3PO-BSOUR $94-$95,
                                ;   $A3, $A5); the stack reset (S to $01FA),
                                ;   only the return address kept
                                ;   ($01F9-$01FA), the caller's frames gone
                                ;   (traced in c64disasm)
STXTPT  = $A68E                 ; the text pointer to the program's start
                                ; reads: TXTTAB $2B-$2C
                                ; writes: TXTPTR $7A-$7B
LISTCH  = $A6F3                 ; (our name) LIST: print A as it is and go
                                ; on with the line (IQPLOP's way back for a
                                ; byte not to be listed as a keyword)
                                ; reads: A, LOWTR $5F-$60, Y the place in it
                                ; writes: (no return) as QPLOP (traced in the
                                ;   ROM)
QPLOP   = $A71A                 ; LIST: print a token (IQPLOP points here;
                                ; the 1994 map's qplop is $A717 before it)
                                ; reads: the token in A, DORES $0F
                                ; writes: (no return: carries on LIST's loop
                                ;   from LOWTR $5F-$60 to BASIC's warm start)
                                ;   LSTPNT $49, DORES $0F, LOWTR $5F-$60, as
                                ;   LINPRT for the line numbers; CHROUT
                                ;   (traced in c64disasm)

; --- BASIC STATEMENTS, $A742-$AA7F
;     FOR, the next statement, RUN, GOTO, GOSUB, IF, ON, a line number,
;     LET
;     RAM: CURLIN-OLDTXT $39-$3E, FORPNT $49, TXTPTR $7A, the stack
NEWSTT  = $A7AE                 ; run the next statement
                                ; writes: (no return) runs the program: OLDTXT
                                ;   $3D-$3E, CURLIN $39-$3A, TXTPTR $7A-$7B,
                                ;   then BASIC's state (traced in c64disasm)
LINGET  = $A96B                 ; read a line number into LINNUM
                                ; reads: TXTPTR $7A-$7B (CHRGET $73), the
                                ;   digit in A
                                ; writes: LINNUM $14-$15, CHARAC $07, INDEX
                                ;   $22, TXTPTR $7A-$7B; 64000 or more a
                                ;   syntax error (traced in c64disasm)
TIMSET  = $A9E7                 ; (our name) TI$ = the six digits at INDEX ($22)
                                ; writes: FAC $61-$66, FACOV $70, $71, ARG

; --- BASIC PRINT AND INPUT, $AA80-$AD1D
;     PRINT, strings out, GET, INPUT, READ
;     RAM: CHANNL $13, INPPTR $43, DATPTR $41, INPFLG $11

; --- BASIC EXPRESSIONS, $AD1E-$B07F
;     NEXT, an expression worked out, the comparisons, AND, OR
;     RAM: VALTYP $0D, INTFLG $0E, OPMASK $4D, DEFPNT $4E
PIVAL   = $AEA8                 ; constants (MFLPT): pi
                                ; data: no RAM

; --- BASIC VARIABLES, $B080-$B464
;     DIM, a variable found or made, arrays, FRE, POS, DEF FN, numbers
;     from integers
;     RAM: VARNAM $45, VARPNT $47, ARYTAB $2F, STREND $31, DIMFLG $0C,
;     SUBFLG $10
GETTIM  = $AF84                 ; (our name) the clock into FAC, for FOUTIM
                                ; writes: FACHO $62-$65
PTRGET  = $B08B                 ; the variable at TXTPTR found, or made: A/Y,
                                ;  VARPNT its value (VALTYP, INTFLG its type)
GIVAYF  = $B391                 ; FAC = the signed integer A (high) Y (low)
                                ; writes: FAC $61-$66, FACOV $70, VALTYP $0D
SNGFLT  = $B3A2                 ; FAC = Y (0-255)
                                ; writes: FAC $61-$66, FACOV $70, VALTYP $0D

; --- BASIC STRINGS, $B465-$B7EA
;     STR$, a string made, the garbage collected, CHR$ to ASC and VAL
;     RAM: TEMPPT-TEMPST $16-$21, INDEX $22, FRETOP $33, FRESPC $35,
;     DSCPNT $50

; --- BASIC PEEK AND POKE, $B7EB-$B848
;     two numbers read, PEEK, POKE, WAIT
;     RAM: LINNUM $14

; --- BASIC FLOATING POINT, $B849-$BFFF
;     the arithmetic, LOG, compared, text to a number and back, SQR,
;     powers, EXP (to $E042)
;     RAM: FAC $61-$66, ARG $69-$6E, ARISGN-FACOV $6F-$70, RESHO $26-$2A,
;     INDEX $22, $57-$60, BITS $68, FBUFFR $0100
; BASIC's floating point (names as in c64ref's c64disasm, Microsoft's
; source). FAC is the accumulator ($61-$66), ARG the second ($69-$6E); a
; number in memory is 5 bytes (MFLPT), its address in A (low) and Y
; (high), for MOVMF in X (low) and Y. An error (overflow, division by
; zero, illegal quantity) goes to ERROR, through IERROR, X its number
FADDH   = $B849                 ; FAC = FAC + 0.5
FSUB    = $B850                 ; FAC = mem - FAC
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it), the number at A/Y
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23, OLDOV $56, ARG $69-$6E, ARISGN
                                ;   $6F (traced in c64disasm)
FADD    = $B867                 ; FAC = mem + FAC
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it), the number at A/Y
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23, OLDOV $56, ARG $69-$6E, ARISGN
                                ;   $6F (traced in c64disasm)
FONE    = $B9BC                 ; 1
                                ; data: no RAM
LOG     = $B9EA                 ; FAC = LOG(FAC), natural
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23, RESHO $26-$2A, OLDOV $56,
                                ;   TEMPF1-TEMPF2 $57-$60, SGNFLG $67, ARG
                                ;   $69-$6E, ARISGN $6F, POLYPT $71-$72
                                ;   (traced in c64disasm)
FMULT   = $BA28                 ; FAC = mem * FAC
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it), the number at A/Y
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23, RESHO $26-$29, ARG $69-$6E,
                                ;   ARISGN $6F (traced in c64disasm)
CONUPK  = $BA8C                 ; ARG = mem
                                ; reads: FACEXP $61, FACSGN $66
                                ; writes: INDEX $22-$23, ARG $69-$6E, ARISGN
                                ;   $6F
MUL10   = $BAE2                 ; FAC = FAC * 10
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, OLDOV $56,
                                ;   ARG $69-$6E, ARISGN $6F (traced in
                                ;   c64disasm)
DIV10   = $BAFE                 ; FAC = FAC / 10
                                ; reads: FAC $61-$66, FACOV $70
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23, RESHO $26-$2A, ARG $69-$6E,
                                ;   ARISGN $6F (traced in c64disasm)
FDIV    = $BB0F                 ; FAC = mem / FAC
                                ; reads: FAC $61-$66, FACOV $70, the number at
                                ;   A/Y
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23, RESHO $26-$2A, ARG $69-$6E,
                                ;   ARISGN $6F (traced in c64disasm)
MOVFM   = $BBA2                 ; FAC = mem
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23
MOVMF   = $BBD4                 ; mem (X/Y) = FAC, rounded
                                ; reads: FAC $61-$66, FACOV $70
                                ; writes: FAC $61-$66, FACOV $70 (rounded),
                                ;   INDEX $22-$23
MOVFA   = $BBFC                 ; FAC = ARG
                                ; reads: ARG $69-$6E
                                ; writes: FAC $61-$66, FACOV $70
MOVAF   = $BC0C                 ; ARG = FAC, rounded
                                ; reads: FAC $61-$66, FACOV $70
                                ; writes: FAC $61-$66, FACOV $70, ARG
                                ;   $69-$6E
ROUND   = $BC1B                 ; FAC rounded to its 4 mantissa bytes
                                ; reads: FAC $61-$66, FACOV $70
                                ; writes: FAC $61-$65, FACOV $70
SIGN    = $BC2B                 ; A = the sign of FAC: $FF, 0, 1
                                ; reads: FACEXP $61, FACSGN $66
ABS     = $BC58                 ; FAC = ABS(FAC)
                                ; writes: FACSGN $66
FCOMP   = $BC5B                 ; compare FAC with mem: A = 0, 1 (FAC
                                ; greater), $FF (FAC less)
                                ; reads: FAC $61-$66, FACOV $70, the number at
                                ;   A/Y
                                ; writes: INDEX2 $24-$25 (traced in c64disasm)
QINT    = $BC9B                 ; FAC to a 32-bit integer in FACHO..
                                ; reads: FAC $61-$66, FACOV $70
                                ; writes: FACHO-FACLO $62-$65, BITS $68 (left
                                ;   0), FACOV $70 (traced in c64disasm)
INT     = $BCCC                 ; FAC = INT(FAC), the floor
                                ; reads: FAC $61-$66, FACOV $70
                                ; writes: FAC $61-$66, FACOV $70, CHARAC $07,
                                ;   BITS $68 (traced in c64disasm)
FIN     = $BCF3                 ; the number at TXTPTR (after CHRGET) to FAC
                                ; reads: TXTPTR $7A-$7B (CHRGET $73), BITS $68
                                ;   (0, as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23, RESHO $26-$2A, OLDOV $56,
                                ;   DECCNT-EXPSGN $5D-$60, SGNFLG $67, ARG
                                ;   $69-$6E, ARISGN $6F, TXTPTR $7A-$7B
                                ;   (traced in c64disasm)
LINPRT  = $BDCD                 ; print the number X (low) A (high)
                                ; reads: TEMPPT-LASTPT $16-$18, FRETOP $33-$34
                                ;   (compared only), BITS $68 (0, as BASIC
                                ;   keeps it)
                                ; writes: CHARAC-ENDCHR $07-$08, VALTYP $0D,
                                ;   TEMPPT-LASTPT $16-$17 and a descriptor at
                                ;   TEMPPT (TEMPST $19-$1B when empty; pushed
                                ;   and dropped), INDEX $22-$25, FDECPT $47,
                                ;   OLDOV $56, DECCNT-TENEXP $5D-$5E, FAC
                                ;   $61-$66, BITS $68, ARG $69-$6E, ARISGN
                                ;   $6F, FACOV $70, FBUFPT $71-$72, the digits
                                ;   at $00FF-$0109 (not copied to the string
                                ;   space); CHROUT (traced in c64disasm)
FOUT    = $BDDD                 ; FAC as text at $0100 (A/Y), 0 at its end
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$25, RESHO $26-$2A, FDECPT $47, OLDOV
                                ;   $56, DECCNT-TENEXP $5D-$5E, BITS $68, ARG
                                ;   $69-$6E, ARISGN $6F, FBUFPT $71, the text
                                ;   at $0100-$010F (traced in c64disasm)
FOUTIM  = $BE68                 ; (foutim in the 1994 map) the clock's six digits,
                                ; a 0 behind them, at $00FF: DEXP $5E 0, $71
                                ; $FF, DECCNT $5D 6, Y $24, FAC from GETTIM
                                ; writes: FAC, $00FF-$0105
FHALF   = $BF11                 ; 0.5
                                ; data: no RAM
SQR     = $BF71                 ; FAC = SQR(FAC)
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, CHARAC $07,
                                ;   INDEX $22-$25, RESHO $26-$2A, TEMPF3
                                ;   $4E-$52, OLDOV $56, TEMPF1-TEMPF2 $57-$60,
                                ;   SGNFLG $67, BITS $68, ARG $69-$6E, ARISGN
                                ;   $6F, POLYPT $71-$72 (traced in c64disasm)
FPWRT   = $BF7B                 ; FAC = ARG ^ FAC (A = FACEXP before)
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it), ARG $69-$6E
                                ; writes: FAC $61-$66, FACOV $70, CHARAC $07,
                                ;   INDEX $22-$25, RESHO $26-$2A, TEMPF3
                                ;   $4E-$52, OLDOV $56, TEMPF1-TEMPF2 $57-$60,
                                ;   SGNFLG $67, BITS $68, ARG $69-$6E, ARISGN
                                ;   $6F, POLYPT $71-$72 (traced in c64disasm)
NEGOP   = $BFB4                 ; FAC = -FAC
                                ; reads: FACEXP $61
                                ; writes: FACSGN $66
EXP     = $BFED                 ; FAC = e ^ FAC
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, CHARAC $07,
                                ;   INDEX $22-$23, RESHO $26-$29, OLDOV $56,
                                ;   TEMPF2 $5C-$60, SGNFLG $67, BITS $68, ARG
                                ;   $69-$6E, ARISGN $6F, POLYPT $71-$72
                                ;   (traced in c64disasm)

; --- BASIC FUNCTIONS IN THE KERNAL, $E000-$E0F8
;     EXP's end, polynomials, RND
;     RAM: POLYPT $71, RNDX $8B-$8F and as FLOATING POINT
RND     = $E097                 ; FAC = RND(FAC)
                                ; reads: FAC $61-$66, BITS $68 (0, as BASIC
                                ;   keeps it), RNDX $8B-$8F; the CIA timers
                                ;   for RND(0)
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23, RESHO $26-$29, OLDOV $56, ARG
                                ;   $69-$6E, ARISGN $6F, RNDX $8B-$8F (traced
                                ;   in c64disasm)

; --- BASIC FILES, $E0F9-$E263
;     BASIC's calls into the KERNAL, SYS, SAVE, VERIFY, LOAD, OPEN, CLOSE
;     RAM: SAREG-SPREG $030C-$030F, VERCK $0A, FORPNT $49

; --- BASIC TRIGONOMETRY, $E264-$E37A
;     COS, SIN, TAN, ATN
;     RAM: as FLOATING POINT, TANSGN $12
COS     = $E264                 ; FAC = COS(FAC), radians
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, CHARAC $07,
                                ;   TANSGN $12, INDEX $22-$23, RESHO $26-$2A,
                                ;   OLDOV $56, TEMPF1-TEMPF2 $57-$60, SGNFLG
                                ;   $67, BITS $68, ARG $69-$6E, ARISGN $6F,
                                ;   POLYPT $71-$72 (traced in c64disasm)
SIN     = $E26B                 ; FAC = SIN(FAC)
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, CHARAC $07,
                                ;   TANSGN $12, INDEX $22-$23, RESHO $26-$2A,
                                ;   OLDOV $56, TEMPF1-TEMPF2 $57-$60, SGNFLG
                                ;   $67, BITS $68, ARG $69-$6E, ARISGN $6F,
                                ;   POLYPT $71-$72 (traced in c64disasm)
POLYX   = $E043                 ; FAC = FAC * P(FAC^2): A/Y the table: the degree
                                ;   (a byte), the factors, the highest first
                                ; reads: FAC $61-$66, FACOV $70
                                ; writes: FAC $61-$66, FACOV $70, TEMPF1
                                ;   $57-$5B, INDEX $22-$23, $26-$29, DEGREE
                                ;   $67, ARG $69-$6E, ARISGN $6F, POLYPT
                                ;   $71-$72
TAN     = $E2B4                 ; FAC = TAN(FAC)
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, CHARAC $07,
                                ;   TANSGN $12, INDEX $22-$23, RESHO $26-$2A,
                                ;   TEMPF3 $4E-$52, OLDOV $56, TEMPF1-TEMPF2
                                ;   $57-$60, SGNFLG $67, BITS $68, ARG
                                ;   $69-$6E, ARISGN $6F, POLYPT $71-$72
                                ;   (traced in c64disasm)
PI2     = $E2E0                 ; pi/2
                                ; data: no RAM
ATN     = $E30E                 ; FAC = ATN(FAC)
                                ; reads: FAC $61-$66, FACOV $70, BITS $68 (0,
                                ;   as BASIC keeps it)
                                ; writes: FAC $61-$66, FACOV $70, INDEX
                                ;   $22-$23, RESHO $26-$2A, OLDOV $56,
                                ;   TEMPF1-TEMPF2 $57-$60, SGNFLG $67, ARG
                                ;   $69-$6E, ARISGN $6F, POLYPT $71-$72
                                ;   (traced in c64disasm)

; --- BASIC START, $E37B-$E4FF
;     warm and cold start, CHRGET's copy, the power-on message, patches
;     RAM: $00-$8F set, $0300-$030B
BASSFT  = $E37B                 ; BASIC's warm start (RUN/STOP + RESTORE)
                                ; writes: (no return) CLRCHN, CHANNL $13,
                                ;   TEMPPT $16, OLDTXT+1 $3E, SUBFLG $10, the
                                ;   stack reset, then READY (IERROR with X =
                                ;   $80) (traced in c64disasm)
NERROR  = $E38B                 ; (our name) IERROR's value after a reset:
                                ; BASIC's own error handler
                                ; writes: (a vector value for IERROR, not
                                ;   called) if called: CLRCHN, CHANNL $13,
                                ;   TEMPPT $16, the stack reset, the message,
                                ;   then READY (traced in c64disasm)
INITCZ  = $E3BF                 ; BASIC's RAM to start: CHRGET, the pointers
                                ; (initcz in the 1994 map)
                                ; reads: MEMSTR-MEMSIZ $0281-$0284 (MEMBOT,
                                ;   MEMTOP)
                                ; writes: ADRAY1-2 $03-$06, CHANNL $13, TEMPPT
                                ;   $16, LASTPT+1 $18, TXTTAB $2B-$2C (MEMBOT
                                ;   + 1), FRETOP $33-$34, MEMSIZ $37-$38,
                                ;   FOUR6 $53, JMPER $54 (a JMP), BITS $68,
                                ;   CHRGET $73-$8A, RNDX $8B-$8F, $01FC-$01FD,
                                ;   USRPOK $0310-$0312, a 0 at MEMBOT ($0800);
                                ;   not VARTAB-STREND (traced in c64disasm)
INITMS  = $E422                 ; the power-on message and BYTES FREE, then
                                ; NEW (initms)
                                ; reads: TXTTAB $2B-$2C, FRETOP $33-$34,
                                ;   MEMSIZ $37-$38
                                ; writes: as LINPRT (the BYTES FREE number);
                                ;   then NEW: a 0 link at TXTTAB, VARTAB
                                ;   $2D-$2E, and as RUNC (traced in c64disasm)
INITV   = $E453                 ; BASIC's vectors $0300-$030B to start (initv)
                                ; writes: IERROR-IEVAL $0300-$030B

; --- KERNAL EDITOR, $E500-$ED08
;     EDITOR.1-3: the screen, the cursor, the keyboard, the IRQ, the
;     tables
;     RAM: BLNSW-PNT $CC-$D2, PNTR-USER $D3-$F4, KEYTAB $F5, LSTX $C5, NDX
;     $C6, SFDX $CB, $0277-$0291
CLSR    = $E544                 ; clear the screen, cursor home
                                ; reads: HIBASE $0288; the VIC's background
                                ;   colour (KERNAL 3; KERNAL 2 takes COLOR)
                                ; writes: PNT $D1-$D2, PNTR $D3, LNMX $D5,
                                ;   TBLX $D6, LDTB1 $D9-$F2, USER $F3-$F4, the
                                ;   screen and colours (traced in c64disasm)
LP2     = $E5B4                 ; the first key out of the keyboard buffer
                                ; (A), interrupts on
                                ; reads: KEYD $0277-$0280, NDX $C6
                                ; writes: KEYD, NDX (traced in the ROM)
MOVLIN  = $E9C8                 ; (our name) a screen row copied, colours too:
                                ; from SAL $AC (low) and A (its LDTB1 byte) to
                                ; the row at PNT
                                ; reads: SAL $AC, HIBASE $0288, PNT $D1-$D2
                                ; writes: SAL+1-EAL+1 $AD-$AF, USER $F3-$F4,
                                ;   the row (traced in the ROM)
SETPNT  = $E9F0                 ; (our name) PNT to row X's start
                                ; reads: LDTB1 $D9-$F1, HIBASE $0288
                                ; writes: PNT $D1-$D2 (traced in the ROM)
CLRLN   = $E9FF                 ; clear row X (spaces, the colour COLOR)
                                ; reads: LDTB1, HIBASE, COLOR $0286
                                ; writes: PNT $D1-$D2, USER $F3-$F4, the row
                                ;   (traced in the ROM)
KEY     = $EA31                 ; the KERNAL's IRQ: clock, keys, cursor
                                ; writes: (no return: RTI) R6510 $01 (the tape
                                ;   motor bit: read, changed, written back),
                                ;   TIME $A0-$A2, STKEY $91, CAS1 $C0, LSTX
                                ;   $C5, NDX $C6, SFDX $CB, BLNCT-BLNON
                                ;   $CD-$CF, USER $F3-$F4, KEYTAB $F5-$F6,
                                ;   KEYD $0277-$0280, GDCOL $0287, KOUNT-DELAY
                                ;   $028B-$028C, SHFLAG-LSTSHF $028D-$028E,
                                ;   the cursor's character and colour; through
                                ;   KEYLOG $028F (traced in c64disasm)
CHRIN_DEV = $F157               ; (our name) CHRIN from a device other than 0
CHROUT_DEV = $F1D5              ; (our name) CHROUT to one other than the screen
IRQ_END = $EA81                 ; the end of an IRQ: registers back, RTI (our
                                ; name)
                                ; reads: the stack: Y, X, A
                                ; writes: (no return: RTI)
KBD_NORM = $EB81                ; the keys' codes by matrix place, 64 (KERNAL 3; our names)
                                ; data: no RAM
KBD_SHIFT = $EBC2               ; the same, with SHIFT
                                ; data: no RAM
KBD_CBM = $EC03                 ; the same, with C=
                                ; data: no RAM
KBD_CTRL = $EC78                ; the same, with CTRL
                                ; data: no RAM
LDTB2   = $ECF0                 ; the screen rows' addresses, low bytes
                                ; data: no RAM

; --- KERNAL SERIAL, $ED09-$EEBA
;     SERIAL4.0: talk and listen, a byte out and in, the 1 ms delay
;     RAM: STATUS $90, C3PO $94, BSOUR $95, $A3-$A5
SER_LO  = $ED09                 ; (our name) the KERNAL's serial bus code,
                                ; from talk ($ED09) to the 1 ms delay's end:
                                ; a PC from SER_LO to below SER_HI is in a
                                ; bus transfer (the suspend refuses it)
                                ; data: no RAM

; --- KERNAL RS-232 OUT, $EEBB-$EF58
;     RS232TRANS: the bits sent (in the NMI)
;     RAM: $B4-$B6, $BD, ENABL-RODBE $0293-$029E
SER_HI  = $EEBB                 ; (our name) the end of it (the RS-232 NMI's
                                ; code starts here)
                                ; data: no RAM

; --- KERNAL RS-232 IN, $EF59-$EFE0
;     RS232RCVR: the bits received (in the NMI)
;     RAM: INBIT-RINONE $A7-$AB, $0293-$029C

; --- KERNAL RS-232 FILES, $EFE1-$F0BC
;     RS232INOUT: its CHKOUT, CHROUT, CHKIN, GETIN; the wait before the
;     serial bus
;     RAM: RIBUF-ROBUF $F7-$FA, $0293-$02A1

; --- KERNAL MESSAGES, $F0BD-$F13D
;     MESSAGES: I/O ERROR, SEARCHING, PRESS PLAY ...
;     RAM: MSGFLG $9D

; --- KERNAL CHARACTERS, $F13E-$F20D
;     CHANNELIO: GETIN, CHRIN, CHROUT
;     RAM: DFLTN-DFLTO $99-$9A, CRSW $D0, STATUS $90

; --- KERNAL CHANNELS, $F20E-$F349
;     OPENCHANNEL, CLOSE, CLALL: CHKIN, CHKOUT, CLOSE, CLALL, CLRCHN
;     RAM: LDTND $98, LAT-SAT $0259-$0276, LA-FA $B8-$BA

; --- KERNAL OPEN, $F34A-$F49D
;     OPEN: a file opened (tape, serial, RS-232)
;     RAM: as CHANNELS, FNLEN $B7, FNADR $BB

; --- KERNAL LOAD AND SAVE, $F49E-$F69A
;     LOAD, SAVE: (tape, serial)
;     RAM: STAL-MEMUSS $C1-$C4, SAL-EAL $AC-$AF, VERCK $93, FNLEN-FNADR
;     $B7-$BC

; --- KERNAL TIME AND STOP, $F69B-$F72B
;     TIME, ERRORHANDLER: UDTIM, RDTIM, SETTIM, STOP, the errors
;     RAM: TIME $A0-$A2, STKEY $91

; --- KERNAL TAPE, $F72C-$FCE1
;     TAPEFILE, TAPECONTROL, READ, WRITE: the datassette ($FB8E, $FCD1,
;     $FCDB: SAVE's pointer, for the drives too)
;     RAM: $92-$B6, CAS1 $C0, the tape buffer $033C-$03FB, IRQTMP $029F

; --- KERNAL START, $FCE2-$FE42
;     INIT: the reset, the cartridge test, RAMTAS, the vectors, IOINIT,
;     SETNAM, SETLFS, MEMTOP
;     RAM: $00-$01, $0000-$0101 and $0200-$03FF cleared, MEMSTR-MEMSIZ
;     $0281-$0284

; --- KERNAL NMI, $FE43-$FF42
;     RS232NMI: RESTORE, RUN/STOP + RESTORE, the RS-232 timers and rates
;     RAM: NMINV $0318, ENABL $02A1
NMI_KERNAL = $FE47              ; (our name) the KERNAL's NMI routine: NMINV
                                ; as RESTOR sets it
NMI_STOP = $FE5E                ; (our name) the NMI after its cartridge
                                ; test: RUN/STOP + RESTORE
                                ; reads: STKEY $91
                                ; writes: (no return) STKEY $91; on RUN/STOP:
                                ;   RESTOR ($0314-$0333), IOINIT (D6510-R6510
                                ;   $00-$01: the ROMs back in), CINT
                                ;   (DFLTN-DFLTO $99-$9A, BLNSW-BLNCT $CC-$CD,
                                ;   BLNON $CF, PNT-PNTR $D1-$D3, LNMX-TBLX
                                ;   $D5-$D6, LDTB1-USER $D9-$F4, COLOR $0286,
                                ;   XMAX $0289, KOUNT-DELAY $028B-$028C,
                                ;   KEYLOG-MODE $028F-$0291), then BASIC's
                                ;   warm start through ($A002); else the
                                ;   RS-232 NMI ($A7-$AB, $B4-$B6, $BD, $0297,
                                ;   $029B, $029D, $02A1) and RTI (traced in
                                ;   c64disasm)

; --- KERNAL IRQ AND JUMP TABLE, $FF43-$FFFF
;     IRQFILE, VECTORS: the IRQ entry, CINT with the TV standard,
;     $FF81-$FFF5, the 6510 vectors
;     RAM: CINV $0314, PALNTS $02A6
; ---------------------------------------------------------------------------
; 3. System variables

TXTTAB  = $2B                   ; the start of the BASIC program
VARTAB  = $2D                   ; its end: the variables start
ARYTAB  = $2F                   ; the arrays
STREND  = $31                   ; the end of the arrays
FRETOP  = $33                   ; the bottom of the strings
MEMSIZ  = $37                   ; the top of BASIC's memory
CURLIN  = $39                   ; the line number BASIC is running ($FF.. direct)
HIGHDS  = $58                   ; BLTU: the block's new end + 1
HIGHTR  = $5A                   ; BLTU: the block's end + 1
LOWTR   = $5F                   ; BLTU: the block's start
TXTPTR  = $7A                   ; the address BASIC is reading (CHRGET's)
ZP_FREE = $FB                   ; (our name) $FB-$FE, free for programs
FACEXP  = $61                   ; BASIC's floating point accumulator FAC:
FACHO   = $62                   ;  the exponent, the mantissa (4 bytes),
FACSGN  = $66                   ;  the sign
ARGEXP  = $69                   ; ARG, the second: the exponent ...
ARGSGN  = $6E                   ;  ... the sign
CHRGET  = $73                   ; the next character at TXTPTR (TXTPTR + 1)
CHRGOT  = $79                   ; the character at TXTPTR again
RNDX    = $8B                   ; RND's last number (5 bytes)
FBUFFR  = $0100                 ; FOUT's text
COUNT   = $0B                   ; an index into BUF: after a shell runs a
                                ; program, where its arguments start
LINNUM  = $14                   ; a line number (FNDLIN, LINGET)
VALTYP  = $0D                   ; an expression's type: $FF a string
INTFLG  = $0E                   ;  $80 a whole number (A%)
SUBFLG  = $10                   ; PTRGET: not 0: no subscript taken
TEMPPT  = $16                   ; the strings' descriptor stack: its top,
TEMPST  = $19                   ;  its nine bytes
INDEX   = $22                   ; BASIC's work pointer (4 bytes)
VARPNT  = $47                   ; the variable PTRGET found
STATUS  = $90                   ; the I/O status (READST): $80 no device
MSGFLG  = $9D                   ; the KERNAL's messages: $80 shown (direct mode), 0 not
STKEY   = $91                   ; $7F while RUN/STOP is held
TIME    = $A0                   ; the jiffy clock, 3 bytes (high first):
                                ; 60 a second
LDTND   = $98                   ; the number of open files (the KERNAL's table)
DFLTN   = $99                   ; the input device (0 the keyboard)
DFLTO   = $9A                   ; the output device (3 the screen)
FA      = $BA                   ; the device last used
VERCK   = $93                   ; LOAD: 0, VERIFY: 1
MEMUSS  = $C3                   ; where LOAD puts the file (2 bytes: its X, Y)
SA      = $B9                   ; the secondary address (SETLFS)
EAL     = $AE                   ; the end of a LOAD (2 bytes: the byte after it)
SAL     = $AC                   ; the start of a LOAD or SAVE (2 bytes)
FNLEN   = $B7                   ; the file name's length (SETNAM)
FNADR   = $BB                   ; the file name's address (2 bytes, SETNAM)
TAPE1   = $B2                   ; the tape buffer's address (2 bytes; tape only)
NDX     = $C6                   ; keys in the buffer
BLNSW   = $CC                   ; cursor blink off when not 0
BLNON   = $CF                   ; the blinking cursor shown now when not 0
GDBLN   = $CE                   ; the character under the blinking cursor
D6510   = $00                   ; the CPU port's directions ($2F after IOINIT)
R6510   = $01                   ; the CPU port: ROMs in or out
STACK   = $0100                 ; (our name) the stack's page, $0100-$01FF
RVS     = $C7                   ; reverse on when not 0
LXSP    = $C9                   ; the KERNAL's input: the row it began on (halved at
                                ; each new line, down by 1 at a scroll), its column
LSTX    = $C5                   ; the key the last scan found ($40: none), for key repeat
SFDX    = $CB                   ; the key found by the scan ($40: none)
PNT     = $D1                   ; the cursor's (logical) line on the screen (2 bytes)
TBLX    = $D6                   ; the cursor's row (0-24)
SAREG   = $030C                 ; SYS's A, X, Y
SPREG   = $030F                 ;  and P
PNTR    = $D3                   ; the cursor's column in its (logical) line
LNMX    = $D5                   ; the cursor's logical line's last column (39 or 79)
QTSW    = $D4                   ; in quotes when not 0
INSRT   = $D8                   ; inserts pending
LDTB1   = $D9                   ; the screen line link table, 25 bytes: bit 7
                                ; set where a logical line starts
USER    = $F3                   ; the cursor's colour RAM line (2 bytes)
KEEP    = $0110                 ; (our name) $0110-$013E, the bottom of the
                                ; stack page: BASIC's number output ends at
                                ; $010F, its stack stops at $013F, the
                                ; KERNAL uses it only for tape, a reset
                                ; leaves it: the shells keep their data here
BUF     = $0200                 ; BASIC's input buffer, 89 bytes
KEYD    = $0277                 ; the keyboard buffer, 10 keys (NDX of them)
COLOR   = $0286                 ; the cursor's colour
GDCOL   = $0287                 ; the colour under the blinking cursor
AUTODN  = $0292                 ; not 0: a line that wraps pushes the rows
                                ; below down (the screen editor sets it while
                                ; keys are typed)
XMAX    = $0289                 ; the keyboard buffer's size (10)
HIBASE  = $0288                 ; the screen's page (4: $0400), for CINT
RPTFLG  = $028A                 ; key repeat: $80 all keys, $40 none, 0 the usual
KOUNT   = $028B                 ; key repeat: jiffies to the next repeat (4 each)
DELAY   = $028C                 ; key repeat: jiffies before it starts (16 at a press)
SHFLAG  = $028D                 ; SHIFT (1), C= (2), CTRL (4) held
KEYLOG  = $028F                 ; the key decoding's vector (SCNKEY, after the scan)
MODE    = $0291                 ; SHIFT + C= switches the font: $80 = no
ENABL   = $02A1                 ; RS-232's NMI sources on (0: RS-232 idle)
PALNTS  = $02A6                 ; the KERNAL's TV standard: 1 PAL, 0 NTSC

; ---------------------------------------------------------------------------
; Memory areas (our names: docs/SYS.md, Named areas); _END is the last byte

ARG_MASK        = $010C         ; /A-/Z typed in CLI, 4 bytes (args.inc's
                                ; arg_mask) for the program it runs; valid
                                ; when KEEP's k_id is CLI's 'A' (docs/SHELL.md)
MEM_KEEP        = $0110         ; the shells' data, kept through a reset
MEM_KEEP_END    = $013E
KEEP_TINY       = $0136         ; the tiny preferences, 9 bytes to $013E
                                ; (common/prefs.inc, docs/PREFERENCES.md)
KT_XTRIED       = $01           ; (KEEP_TINY bit 0, ours) XDOS64 run at a
                                ; start (Bench, RUN64) and its nucleus not
                                ; found since: not tried again (not saved)
KT_BUS          = $02           ; (bit 1, ours) the Ultimate's drive over the
                                ;  bus: no fast LOAD (docs/FASTDISK.md)
KEEP_MARK       = $0137         ; "P": the tiny preferences are there
KEEP_DRIVES     = $0138         ; drives 8-11, a nybble each (8 $0138's
                                ; low): bit 3 clear, the drive's kind
                                ; (KK_, caps.inc); set, its resident
                                ; driver's slot (DRIVERn); 0 not known
KEEP_DRIVE      = $013A         ; the default drive: 8 + the low nybble
KD_KICK         = $40           ; (KEEP_DRIVE bit 6, ours) KICK64 there and
                                ; staying: its stub at CART_COLD (common/
                                ; cartstub.inc); valid when KEEP_MARK is "P"
KEEP_PREFS2     = $013B         ; the shell, mouse speed, double-click, repeat
KEEP_COLS       = $013C         ; border (high nybble), background (low);
                                ; +1: text colour (high), the pointer (low)
KEEP_PREFS      = $013E         ; turbo (bits 0-1), activity, no xdos64,
                                ; sounds off, dark, 80 columns, port 2
MEM_P2FREE      = $02A7         ; (our name) unused by the KERNAL and BASIC,
MEM_P2FREE_END  = $02FF         ; shared (docs/MEMORY.md, Page 2): vicetest's
                                ; fake ports, to P2_STUB
P2_STUB         = $02AB         ; SCREEN's stub while parked, to P2_SPRITE
P2_SPRITE       = $02C0         ; the pointer's picture, sprite block 11 (LANDER's, too)
                                ; (txed64, SCREEN), to MEM_P2FREE_END
MEM_LAUNCH      = $0334         ; the shells' launcher (the tape buffer)
MEM_LAUNCH_END  = $03ED
MEM_HOME        = $03EE         ; home, run64's folder on a big drive (home.inc)
MEM_HOME_END    = $03FB
MEM_TPA         = $0801         ; the transient program area (TXTTAB-MEMSIZ
MEM_TPA_END     = $9FFF         ; as BASIC starts)
MEM_UNDERBASIC  = $A000         ; the RAM under BASIC's ROM
MEM_UNDERBASIC_END = $BFFF
MEM_UNDERIO     = $D000         ; the RAM under the I/O (what is above it is
MEM_UNDERIO_END = $DCFF         ; the core's: MEM_CLIP, MEM_BATKEEP)
MEM_CLIP        = $DD00         ; (our name) the clipboard's RAM clip, a page
MEM_CLIP_END    = $DDFF         ; under the I/O (docs/CLIPBOARD.md)
MEM_BATKEEP     = $DFA7         ; (our name) CLI's batch state kept, in the
MEM_BATKEEP_END = $DFFF         ; RAM under the I/O (docs/MEMORY.md)
MEM_EDITOR      = $C000         ; a resident program: the editor's resident
MEM_EDITOR_END  = $CBFF         ; build
MEM_DRIVERS     = $C800         ; loaded device drivers, a page each
MEM_DRIVERS_END = $CBFF         ; (DRIVER0-DRIVER3; docs/XDOS.md)
DRIVER0         = $C800         ; the 8 pages $C800-$CFFF, a bit each (our
DRIVER1         = $C900         ; names): DRIVER0-3 loaded drivers,
DRIVER2         = $CA00         ; DRIVER4 the built-in (MEM_CORE), 5-7 the
DRIVER3         = $CB00         ; OS's (DRIVER7 the nucleus); driver.inc
DRIVER4         = $CC00
DRIVER5         = $CD00
DRIVER6         = $CE00
DRIVER7         = $CF00
MEM_CORE        = $CC00         ; the resident parts the nucleus keeps
MEM_CORE_END    = $CEFF
MEM_NUCLEUS     = $CF00         ; the nucleus: the core's last page
MEM_NUCLEUS_END = $CFFF
MEM_UNDERKERNAL = $E000         ; the RAM under the KERNAL
MEM_UNDERKERNAL_END = $FFFF

; The cartridge header the KERNAL's reset and NMI look for (our names): at
; a reset, "CBM80" at $8004 makes it jump through $8000 before anything
; else; RAM there is kept through a reset, so a fake one starts a program
; on a fresh machine (Minibench's boot, docs/MINIBENCH.md)
CART_COLD       = $8000         ; the cold start (reset) address
CART_WARM       = $8002         ; the warm start (NMI, RESTORE) address
CART_SIG        = $8004         ; "CBM80" ($C3 $C2 $CD $38 $30)
