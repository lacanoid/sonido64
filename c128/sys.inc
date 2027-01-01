; ===========================================================================
; c128/sys.inc - the C128 mode's system names (TEST: docs/C128.md)
;
; The same names as common/sys.inc, with the C128's values; first on the
; include path of a C128 build (-I c128 -I common), so a program's source
; does not change. The KERNAL's jump table is the C64's (copied from
; common/sys.inc); the BASIC routines and the zero page are the 128's
; (from run64's defs128.inc, kmon128's, and the C128 ROM map). Only what
; imon, CLI128, PREFS128, VI128, KICK128 and the languages' C128
; builds (languages/: their build reads this file) use: a name missing here fails the build,
; not a wrong address. Not in rom.inc yet, so syscheck.py does not see it.
; ===========================================================================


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
DFLTN   = $99                   ; the input device (0 the keyboard)
GETIN   = $FFE4                 ; a key from the buffer
CLALL   = $FFE7                 ; forget all files (a CLOSE to a
UDTIM   = $FFEA                 ; the clock and the STOP key
KSCREEN = $FFED                 ; SCREEN: columns and rows
PLOT    = $FFF0                 ; read or set the cursor
IOBASE  = $FFF3                 ; the address of the I/O block
SWAPPER = $FF5F                 ; (128) the other screen (40/80 columns)
DLCHR   = $FF62                 ; (128) the VDC's character sets from the ROM
SETBNK  = $FF68                 ; (128) the banks of LOAD's data (A) and name (X)
PRIMM   = $FF7D                 ; (128) print the text after the call, to a 0
JRUN_A_PROGRAM = $AF99          ; (128) BASIC: RUN the program loaded
MON_BRK = $B003                 ; (our name, 128) the monitor, entered by a BRK
COLADJ  = $CE5C                 ; (our name, 128) the VIC's colours as the VDC's (16 bytes)
VDCOUT  = $CDCC                 ; (our name, 128) A into the VDC's register X

IERROR  = $0300                 ; BASIC: an error (X), or READY with X=$80
IMAIN   = $0302
LNKPRG  = $4F4F                 ; set every line's link
RUNC    = $51F3                 ; clear the variables, as RUN
STXTPT  = $5254                 ; the text pointer to the program's start
NEWSTT  = $AF90                 ; run the next statement (BASIC's jump)
LINPRT  = $8E32                 ; print the number X (low) A (high)
TBUFFR  = $0B00                 ; the tape buffer (and the boot sector's)

COUNT   = $0D                   ; (run64's) an index into BUF
TXTTAB  = $2D                   ; the start of the BASIC program
VARTAB  = $2F                   ; (not its end on the 128: TEXT_TOP)
TEXT_TOP = $1210                ; (128) the program's end
STATUS  = $90
MSGFLG  = $9D
STKEY   = $91
TIME    = $A0
FA      = $BA
NDX     = $D0                   ; keys in the buffer
INDSTA  = $FF77                 ; (128) A to the byte at (STAVEC's),Y in the configuration X
STAVEC  = $02B9                 ; (128) INDSTA's: the zero page address to go through
INDFET  = $FF74                 ; (128) A: the byte at (A),Y in the configuration X (1: bank 1)
INTRET  = $FF33                 ; (128) the KERNAL's end of an interrupt: $FF00 Y X A back, RTI
B7_BANK = $03D5                 ; (128) BASIC 7: BANK's number, SYS's too
GRAPHM  = $D8                   ; (128) the 40-column screen's mode (0: text): the IRQ writes it every frame
MODE80  = $D7                   ; (128) $80: the 80-column screen
PNT     = $E0                   ; (128) the cursor's line on the screen (2
                                ;  bytes; on 80 columns in the VDC's RAM)
PNTR    = $EC                   ; (128) the cursor's column in its line
KEEP    = $0BC8                 ; (our name) KEEP's launcher part (38 bytes): in
                                ;  the tape buffer after the launcher's code,
                                ;  as BASIC 7 uses $0110-$0136 (its DOS
                                ;  commands, PRINT USING; $011C at its cold
                                ;  start; docs/C128.md)
ARG_MASK = $0BEE                ; (our name) CLI's switches (4 bytes), after it
MEM_KEEP_END = $013E            ; (our names) KEEP's end and the tiny
KEEP_TINY   = $0136             ;  preferences, as on the C64
KEEP_MARK   = $0137             ;  (common/prefs.inc, docs/PREFERENCES.md)
KEEP_DRIVE  = $013A
KD_KICK     = $40               ; (our name, KEEP_DRIVE bit 6) KICK64 staying
KEEP_PREFS2 = $013B
KEEP_COLS   = $013C
KEEP_PREFS  = $013E
COLOR   = $F1                   ; (128) the text colour (the C64's $0286)
RVS     = $F3                   ; (128) reverse on (the C64's $C7)
QTSW    = $F4                   ; (128) quote mode (the C64's $D4)
INSRT   = $F5                   ; (128) inserts pending (the C64's $D8)
LXSP    = $E8                   ; (128) the row the input began on, down by 1 at a scroll (the C64's $C9); a
                                ; cursor key: SEC, ROR (bit 7: none; scrolls not counted then)
MODE    = $F7                   ; (128) LOCKS: bit 7 C=+SHIFT locked (the C64's
                                ;  MODE, $0291)
CINV    = $0314                 ; the IRQ vector, as on the C64
RS232I  = $0C00                 ; the RS-232 buffers, to $0DFF: free with no such channel open
NMINV   = $0318                 ; NMI, as on the C64
CBINV   = $0316                 ; BRK
SAL     = $AC                   ; the start of a LOAD or SAVE (2 bytes)
EAL     = $AE                   ; the end of a LOAD (2 bytes: the byte after it)
CURMOD  = $0A2B                 ; (128) the VDC's cursor (its register 10)
VM1     = $0A2C                 ; (128) the VIC's text screen and charset
                                ;  ($D018), which the screen editor's IRQ
                                ;  writes every frame
RPTFLG  = $0A22                 ; (128) key repeat: $80 all, $40 none
BUF     = $0200
KEYD    = $034A                 ; the keyboard buffer
KEYCHK  = $033C                 ; (128) the vector the keyboard scan goes
                                ;  through with a key (A) before it is put
                                ;  in the buffer; the function keys and
                                ;  HELP become their texts after it
XMAX    = $0A20                 ; (128) the keyboard buffer's size
BLNSW   = $0A27                 ; (128) the cursor blinks when 0 (40 columns)
KYNDX   = $D1                   ; (128) a function key's text: its bytes left
KEYIDX  = $D2                   ; (128) where the next of them is in PKYBUF
PKYBUF  = $1000                 ; (128) the function keys' lengths (10), then
                                ;  their texts (BASIC 7's KEY)
MMU_CR  = $FF00                 ; (128) the MMU's configuration: 0 bank 15
MMU_LCRA = $FF01                ; (128) a write: bank 0, all RAM
MMU_LCRB = $FF02                ; (128) a write: bank 1, all RAM
MMU_LCRC = $FF03                ; (128) a write: bank 0, the ROMs in, the I/O out

C64MODE = $FF4D                 ; (128) to C64 mode (GO64; the C64 KERNAL's reset)
CURBNK  = $0AC0                 ; (128) the function ROM being looked at (0-3)
PAT     = $0AC1                 ; (128) the function ROMs' IDs found (4 bytes)
PALNTS  = $0A03                 ; (128) $FF PAL, 0 NTSC (the KERNAL's)
SYSTEM_VECTOR = $0A00           ; (128) BASIC 7's warm start (READY), a vector
SPR7_IMAGE = $0FC0              ; (128) sprite 7's shape in BASIC 7's sprite
                                ;  area ($0E00-$0FFF; pointer $3F): the
                                ;  mouse pointer's (sprites 0-6 the programs')

; BASIC 7's ROM ($4000-$BFFF), what CBASIC128 calls (B7_: its own routines have
; the names themselves). The arithmetic is V2's, on FAC ($63) and ARG ($6A);
; what takes a number in memory reads bank 1 (FADD, FMULT ...) or the ROM's
; own side (MOVFM, FCOMP), so the ..T entries are called, ARG filled before
B7_RESLST = $4417               ; the words, as V2's RESLST; V2's first
B7_WORDS2 = $4609               ;  those of two bytes: $FE,
B7_WORDS1 = $46C9               ;  $CE
B7_ERRTXT = $484B               ; the error texts, 1 on, each ending with bit 7
B7_GIVAYF = $793C
B7_RND    = $8434
B7_FSUBT  = $8831
B7_FADDT  = $8848
B7_LOG    = $89CA
B7_FMULTT = $8A27
B7_FDIVT  = $8B4C
B7_ROUND  = $8C47
B7_FCOMP  = $8C87
B7_FLOATC = $8C75               ; FACHO, +1 a number of 16 bits (X $90, C)
B7_QINT   = $8CC7
B7_INT    = $8CFB
B7_FIN    = $8D22               ; the text at B7_TXTPTR, in the bank X
B7_FOUT   = $8E42
B7_SQR    = $8FB7
B7_FPWRT  = $8FC1
B7_EXP    = $9033
B7_COS    = $9409
B7_SIN    = $9410
B7_TAN    = $9459
B7_ATN    = $94B3
B7_INDEX2 = $26                 ; its work pointer
B7_TXTPTR = $3D
B7_GONE   = $4AA2               ; statements from its TXTPTR on, to the end
B7_TRAPNO = $120C               ; TRAP's line, high ($FF none): with one, RUN/
                                ;  STOP is error 30
B7_SNDINI = $4112               ; the SID and PLAY, SOUND as at the start
B7_SPRINI = $418D               ; no sprite moves
B7_TEMPPT = $18
B7_SUBFLG = $12
B7_PTRS   = $2D                 ; TXTTAB VARTAB ARYTAB STREND FRETOP FRESPC
                                ;  MEMSIZ (bank 1's), as V2's
B7_CURLIN = $3B
B7_FGBG = $03E2                 ; GRAPHIC 1's two colours, as its $1C00 has them
B7_GRAPHIC = $76                ; not 0: the bitmap's memory is made
B7_DSDESC = $7A                 ; DS$: length, address
B7_STACK  = $7D                 ; BASIC's own stack's pointer ($0800-$09FF)
B7_RUNMODE = $7F                ; bit 7: a program runs
TBLX     = $EB                 ; the cursor's row, on the whole screen
B7_USRPOK = $1218               ; USR's JMP
VM3     = $0A2E                 ; (128) the VDC's text screen's page,
VM4     = $0A2F                 ;  its attributes' page
