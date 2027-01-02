; ===========================================================================
; sys.inc - the ROM entry points and system variables our programs use
;
; What the programs include. A subset of rom.inc, the reference where names
; and addresses are settled first (and from which these lines are copied):
;   - documented: the KERNAL jump table and the RAM vectors, whole (the
;     stable interface);
;   - undocumented routines and system variables: only those the code uses.
; To use another one: take it from rom.inc (add it there first if it is
; not there), with the same name and value. tools/syscheck.py, run by
; make, checks that every name here is in rom.inc with the same value, and
; warns about undocumented names and variables here that nothing uses.
; ===========================================================================

; ---------------------------------------------------------------------------
; Documented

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
IBSOUT  = $0326                 ; CHROUT
IGONE   = $0308                 ; BASIC: run a statement
IEVAL   = $030A                 ; BASIC: evaluate a term
CINV    = $0314                 ; IRQ
CBINV   = $0316                 ; BRK
NMINV   = $0318                 ; NMI
IOPEN   = $031A                 ; the KERNAL's I/O routines, $031A-$0333
ICLOSE  = $031C                 ; CLOSE
ICHKIN  = $031E                 ; CHKIN
ICKOUT  = $0320                 ; CHKOUT
ICLRCH  = $0322                 ; CLRCHN
ICLALL  = $032C                 ; CLALL
ILOAD   = $0330
ISAVE   = $0332
TBUFFR  = $033C                 ; the tape buffer, $033C-$03FB (free with no tape)


; ---------------------------------------------------------------------------
; Undocumented routines (stock ROMs), used

; --- BASIC TABLES, $A000-$A389
RESLST  = $A09E                 ; the keywords, in token order; the last
                                ; letter of each with bit 7 set
ERRPTRS = $A328                 ; (our name) the error messages' addresses,
                                ; a word each from error 1; each message's
                                ; last letter with bit 7 set

; --- BASIC MEMORY, $A38A-$A473
BLTU    = $A3B8                 ; move a block up (bltu in the 1994 map)

; --- BASIC EDIT, $A474-$A741
READY   = $A474                 ; print READY. and go to the main loop
INSLIN  = $A4A2                 ; (our name) the main loop's line insert
LNKPRG  = $A533                 ; set every line's link (linkprg in the
                                ; 1994 map)
RUNC    = $A659                 ; clear the variables, as RUN
STXTPT  = $A68E                 ; the text pointer to the program's start
LISTCH  = $A6F3                 ; (our name) LIST: print A, go on

; --- BASIC STATEMENTS, $A742-$AA7F
NEWSTT  = $A7AE                 ; run the next statement
LINGET  = $A96B                 ; read a line number into LINNUM

; --- BASIC EXPRESSIONS, $AD1E-$B07F
PIVAL   = $AEA8                 ; constants (MFLPT): pi

; --- BASIC VARIABLES, $B080-$B464
GIVAYF  = $B391                 ; FAC = the signed integer A (high) Y (low)
SNGFLT  = $B3A2                 ; FAC = Y (0-255)

; --- BASIC FLOATING POINT, $B849-$BFFF
; BASIC's floating point (names as in c64ref's c64disasm, Microsoft's
; source). FAC is the accumulator ($61-$66), ARG the second ($69-$6E); a
; number in memory is 5 bytes (MFLPT), its address in A (low) and Y
; (high), for MOVMF in X (low) and Y. An error (overflow, division by
; zero, illegal quantity) goes to ERROR, through IERROR, X its number
FSUB    = $B850                 ; FAC = mem - FAC
FADD    = $B867                 ; FAC = mem + FAC
FONE    = $B9BC                 ; 1
LOG     = $B9EA                 ; FAC = LOG(FAC), natural
FMULT   = $BA28                 ; FAC = mem * FAC
CONUPK  = $BA8C                 ; ARG = mem
FDIV    = $BB0F                 ; FAC = mem / FAC
MOVFM   = $BBA2                 ; FAC = mem
MOVMF   = $BBD4                 ; mem (X/Y) = FAC, rounded
ABS     = $BC58                 ; FAC = ABS(FAC)
FCOMP   = $BC5B                 ; compare FAC with mem: A = 0, 1 (FAC
                                ; greater), $FF (FAC less)
QINT    = $BC9B                 ; FAC to a 32-bit integer in FACHO..
INT     = $BCCC                 ; FAC = INT(FAC), the floor
FIN     = $BCF3                 ; the number at TXTPTR (after CHRGET) to FAC
LINPRT  = $BDCD                 ; print the number X (low) A (high)
FHALF   = $BF11                 ; 0.5
SQR     = $BF71                 ; FAC = SQR(FAC)
FPWRT   = $BF7B                 ; FAC = ARG ^ FAC (A = FACEXP before)
NEGOP   = $BFB4                 ; FAC = -FAC
EXP     = $BFED                 ; FAC = e ^ FAC

; --- BASIC FUNCTIONS IN THE KERNAL, $E000-$E0F8
RND     = $E097                 ; FAC = RND(FAC)

; --- BASIC TRIGONOMETRY, $E264-$E37A
COS     = $E264                 ; FAC = COS(FAC), radians
SIN     = $E26B                 ; FAC = SIN(FAC)
PI2     = $E2E0                 ; pi/2
ATN     = $E30E                 ; FAC = ATN(FAC)

; --- BASIC START, $E37B-$E4FF
BASSFT  = $E37B                 ; BASIC's warm start (RUN/STOP + RESTORE)
NERROR  = $E38B                 ; (our name) IERROR's value after a reset:
                                ; BASIC's own error handler
INITCZ  = $E3BF                 ; BASIC's RAM to start: CHRGET, the pointers
                                ; (initcz in the 1994 map)
INITMS  = $E422                 ; the power-on message and BYTES FREE, then
                                ; NEW (initms)
INITV   = $E453                 ; BASIC's vectors $0300-$030B to start (initv)

; --- KERNAL EDITOR, $E500-$ED08
CLSR    = $E544                 ; clear the screen, cursor home
LP2     = $E5B4                 ; the first key out of the keyboard buffer
MOVLIN  = $E9C8                 ; (our name) a screen row copied, colours too
SETPNT  = $E9F0                 ; (our name) PNT to row X's start
CLRLN   = $E9FF                 ; clear row X
KEY     = $EA31                 ; the KERNAL's IRQ: clock, keys, cursor
CHRIN_DEV = $F157               ; (our name) CHRIN from a device other than 0
CHROUT_DEV = $F1D5              ; (our name) CHROUT to one other than the screen
IRQ_END = $EA81                 ; the end of an IRQ: registers back, RTI
KBD_NORM = $EB81                ; the keys' codes by matrix place, 64 (KERNAL 3; our names)
KBD_SHIFT = $EBC2               ; the same, with SHIFT
KBD_CBM = $EC03                 ; the same, with C=
KBD_CTRL = $EC78                ; the same, with CTRL
LDTB2   = $ECF0                 ; the screen rows' addresses, low bytes

; --- KERNAL SERIAL, $ED09-$EEBA
SER_LO  = $ED09                 ; (our name) the KERNAL's serial bus code,
                                ; from talk ($ED09) to the 1 ms delay's end

; --- KERNAL RS-232 OUT, $EEBB-$EF58
SER_HI  = $EEBB                 ; (our name) the end of it

; --- KERNAL NMI, $FE43-$FF42
NMI_KERNAL = $FE47              ; (our name) the KERNAL's NMI routine: NMINV
                                ; as RESTOR sets it
NMI_STOP = $FE5E                ; (our name) the NMI after its cartridge
                                ; test: RUN/STOP + RESTORE
; ---------------------------------------------------------------------------
; System variables, used

D6510   = $00                   ; the CPU port's directions ($2F after IOINIT)
R6510   = $01                   ; the CPU port: ROMs in or out
STACK   = $0100                 ; (our name) the stack's page, $0100-$01FF
COUNT   = $0B                   ; an index into BUF: after a shell runs a
                                ; program, where its arguments start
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
CHRGET  = $73                   ; the next character at TXTPTR (TXTPTR + 1)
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
RVS     = $C7                   ; reverse on when not 0
LXSP    = $C9                   ; the KERNAL's input: the row it began on (halved at
                                ; each new line, down by 1 at a scroll), its column
LSTX    = $C5                   ; the key the last scan found ($40: none), for key repeat
SFDX    = $CB                   ; the key found by the scan ($40: none)
PNT     = $D1                   ; the cursor's (logical) line on the screen (2 bytes)
TBLX    = $D6                   ; the cursor's row (0-24)
PNTR    = $D3                   ; the cursor's column in its (logical) line
LNMX    = $D5                   ; the cursor's logical line's last column (39 or 79)
QTSW    = $D4                   ; in quotes when not 0
INSRT   = $D8                   ; inserts pending
LDTB1   = $D9                   ; the screen line link table (bit 7: a start)
USER    = $F3                   ; the cursor's colour RAM line (2 bytes)
LINNUM  = $14                   ; a line number (FNDLIN, LINGET)
BLNSW   = $CC                   ; cursor blink off when not 0
BLNON   = $CF                   ; the blinking cursor shown now when not 0
GDBLN   = $CE                   ; the character under the blinking cursor
KEEP    = $0110                 ; (our name) $0110-$013E, the bottom of the
                                ; stack page: BASIC's number output ends at
                                ; $010F, its stack stops at $013F, the
                                ; KERNAL uses it only for tape, a reset
                                ; leaves it: the shells keep their data here
BUF     = $0200                 ; BASIC's input buffer, 89 bytes
KEYD    = $0277                 ; the keyboard buffer, 10 keys (NDX of them)
COLOR   = $0286                 ; the cursor's colour
GDCOL   = $0287                 ; the colour under the blinking cursor
AUTODN  = $0292                 ; not 0: a wrapping line pushes the rows down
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
