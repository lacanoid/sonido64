; ===========================================================================
; prefs.inc - the tiny preferences in KEEP (docs/PREFERENCES.md, The
; smallest ones in KEEP): read by every program, filled by the shells,
; changed by PREFS (PREFS.R64)
;
; KEEP_TINY ($0136-$013E, sys.inc), 9 bytes, kept through a reset:
;   $0136        bit 0 KT_XTRIED (sys.inc: XDOS64 tried at a start, not
;                found since; the session's, not on disk); the rest kept
;                for more (0)
;   KEEP_MARK    $0137: "P" when the bytes after it are there (filled by a
;                shell, or from the boot sector, where the same 8 bytes are
;                kept: BB_MARK)
;   KEEP_DRIVES  $0138-$0139: drives 8-11, a nybble each (8 the low of
;                $0138): bit 3 clear: bits 0-2 the drive's kind (KK_ in
;                caps.inc, KICK64's finding); set: the slot of its driver,
;                resident (DRIVERn, while DRV_MAP has its bit); 0 not known
;   KEEP_DRIVE   $013A: the default drive, 8 + the low nybble (8-23);
;                bit 4 KD_NOFX; bit 5 KD_NOSTAY; bit 6 KD_KICK (sys.inc:
;                KICK64's state, not a preference: never saved, bb_write);
;                bit 7 KD_SHELL4
;   KEEP_PREFS2  $013B: K2_ fields below
;   KEEP_COLS    $013C: border (high nybble), background (low);
;                $013D: text colour (high nybble), the mouse pointer (low)
;   KEEP_PREFS   $013E: KP_ bits below
; Valid when KEEP_MARK has its "P" (the shells set it, and clear it when
; KEEP had no "SH"). Used so far: the
; colours (prefs_colours, the pointer: ports.inc), TURBO (Minibench), the
; key repeat (prefs_repeat); the rest is kept for the programs to come.
;
;   jsr prefs_repeat   (shells, PREFS_SECTOR) RPTFLG from K2_REP (the
;                      shells at their start, PREFS on USE; A used)
;   ACTIVITY           (a macro) the border flickers at a step of long
;                      work, when KP_ACT is set
;   jsr prefs_ok       (shells, PREFS_SECTOR) carry set: the tiny preferences are there (A, X
;                      kept; Y used); prefs_ptr and prefs_colours test the
;                      mark themselves (the bytes: every program has them)
;   jsr prefs_ptr      X = the pointer's shape, A its colour: the arrow's
;                      from KEEP (ports.inc)
;   jsr prefs_colours  the system's colours back (border, background,
;                      COLOR) when they are there: sys_back calls it, and
;                      the shells going back to BASIC (A, Y used)
; With PREFS_SECTOR = the address of BB_N (34) bytes:
;   jsr bb_read        A = a drive: its boot sector's (track 1, sector 0)
;                      first BB_N bytes to PREFS_SECTOR (U1, one read of
;                      the drive's buffer); carry clear when read and it is
;                      run64's (CBM at 0, RUN64 at 7)
;   jsr bb_take        the sector's preferences into KEEP: ours (BB_MARK
;                      and 7 bytes: KEEP_MARK-KEEP_PREFS) when they are there
;                      (carry clear), else run64's colours at bytes 18-20
;                      (carry set)
; With PREFS_WRITE too:
;   jsr bb_write       PREFS_SECTOR's bytes 18-33 into the sector (U1
;                      again, B-P to 18, those 16 bytes, U2: the rest of
;                      the sector as it is on the disk); carry clear when
;                      written (bb_st: the drive's answer's two digits:
;                      "26" write protected). bb_read first, for bb_dev
; Included once (several includes are one).
; ===========================================================================

.ifndef PREFS_INC
PREFS_INC = 1

KEEP_TINY_N = 9
        .assert KEEP_TINY+KEEP_TINY_N = MEM_KEEP_END+1, error, "KEEP is $0110-$013E"
        .assert KEEP_MARK = KEEP_TINY+1, error, "KEEP_TINY: the mark"
; KEEP_PREFS
KP_TURBO = $03                  ; bits 0-1: turbo 0 OFF, 1 AUTO, 2 ON
KP_ACT   = $04                  ; activity on the border
KP_NOCORE = $08                 ; xdos64 not loaded at start (0: Bench, RUN64
                                ;  and KICK64 run XDOS64 first: the default)
KP_QUIET = $10                  ; the system's sounds off
KP_DARK  = $20                  ; the dark theme
KP_80COL = $40                  ; 80 columns (a C128's VDC)
KP_PORT2 = $80                  ; the mouse in port 2
; KEEP_DRIVE's high nybble
KD_NOFX  = $10                  ; the effects off (Bench's grow and TV)
KD_NOSTAY = $20                 ; KICK64 not back at every reset (its STAY off)
KD_SHELL4 = $80                 ; the shell to start is 4 + K2_SHELL (4 CARDS, 5 the disk's: BB_SHELL)
; KEEP_PREFS2: four fields of 2 bits
K2_SHELL = $03                  ; the shell to start: 0 Bench, 1 imon, 2 CLI, 3 DESK
                                ;  (4 CARDS, 5 the disk's own: KD_SHELL4, this 0, 1)
K2_MSPD  = $0C                  ; the mouse's speed: 0 normal, 1 fast, 2 faster, 3 slow
K2_DCLK  = $30                  ; double-click time: 0 normal, 1 long, 2 longer, 3 short
K2_REP   = $C0                  ; key repeat: 0 the cursors and space (the
                                ;  KERNAL's), 1 all keys, 2 none

PF_BORDER = $D020               ; (the VIC-II's)
PF_BG     = $D021

; ACTIVITY: at a step of long work (a directory entry, 256 bytes read byte
; by byte): the border's colour up one when KP_ACT is set, so the work is
; seen to move; the program puts its border back when the work ends.
; 9 bytes; A used (docs/PREFERENCES.md, Activity on the border)
.macro ACTIVITY
        lda KEEP_PREFS
        and #KP_ACT
        beq :+
        inc PF_BORDER
:
.endmacro

; the boot sector (run64's, boot/bootsect.s): our bytes in the
; room after run64's name, so one read has run64's and ours
BB_CTL   = 17                   ; run64's bootctl ($80 80 columns, $40 C64)
BB_BG    = 18                   ; run64's colours: background, text, border
BB_FG    = 19                   ;  (bit 7: not set)
BB_EXC   = 20
BB_NAME  = 21                   ; run64's program to boot, to a 0 (":*");
                                ;  ours count only when the 0 is before
BB_MARK  = $1A                  ;  BB_MARK (a name of at most 4): "P", then
BB_OURS_N = 8                   ;  KEEP_MARK .. KEEP_PREFS: 8 bytes with the
                                ;  mark, to $21 (run64's code starts at $22)
BB_N     = $22                  ; the bytes read
BB_SHELL = $F0                  ; the disk's own shell, its name to a 0 (runboot.inc)
BB_P     = 'P'

.if .defined(SHELL_ID) .or .defined(PREFS_SECTOR)   ; (the shells, PREFS)
prefs_repeat:
        lda KEEP_PREFS2         ; K2_REP: 0 the KERNAL's, 1 all ($80), 2
        and #K2_REP             ;  none ($40)
        cmp #$40
        bne :+
        asl a
        bne @s
:       lsr a
@s:     sta RPTFLG
        rts

prefs_ok:
        ldy KEEP_MARK
        cpy #BB_P
        beq @r                  ; (carry set)
        clc
@r:     rts
.endif

; prefs_ptr: X = the pointer's shape (ports.inc), A its theme colour: for
; the arrow (0) A = the system's pointer colour when KEEP has it
prefs_ptr:
        cpx #0
        bne @r
        ldy KEEP_MARK
        cpy #BB_P
        bne @r
        lda KEEP_COLS+1
        and #$0F
@r:     rts

prefs_colours:
        ldy KEEP_MARK
        cpy #BB_P
        bne @r
        lda KEEP_COLS
        sta PF_BG
        lsr a
        lsr a
        lsr a
        lsr a
        sta PF_BORDER
        lda KEEP_COLS+1
        lsr a
        lsr a
        lsr a
        lsr a
        sta COLOR
@r:     rts

.ifdef PREFS_SECTOR
BB_LF = 2                       ; the buffer's file (and its channel)
BB_CF = 15                      ; the command channel

bb_read:
        sta bb_dev
        jsr bb_open
        bcs bb_done
        ldx #bb_u1-bb_cmds
        jsr bb_cmd
        bcs bb_done
        ldx #BB_LF
        jsr CHKIN
        bcs bb_done
        ldy #0
:       jsr CHRIN
        sta PREFS_SECTOR,y
        iny
        cpy #BB_N
        bne :-
        jsr bb_done
        ldx #2                  ; "CBM" at 0, "RUN64" at 7
:       lda PREFS_SECTOR,x
        cmp bb_cbm,x
        bne @no
        dex
        bpl :-
        ldx #4
:       lda PREFS_SECTOR+7,x
        cmp bb_r64,x
        bne @no
        dex
        bpl :-
        clc
        rts
@no:    sec
        rts

; bb_done: the files closed (carry kept)
bb_done:
        php
        jsr CLRCHN
        lda #BB_LF
        jsr CLOSE
        lda #BB_CF
        jsr CLOSE
        plp
        rts

; bb_open: the buffer (#) and the command channel on bb_dev; carry set
; when the drive is not there
bb_open:
        lda #1
        ldx #<bb_hash
        ldy #>bb_hash
        jsr SETNAM
        lda #BB_LF
        ldx bb_dev
        ldy #BB_LF
        jsr SETLFS
        jsr OPEN
        lda #0
        jsr SETNAM
        lda #BB_CF
        ldx bb_dev
        ldy #BB_CF
        jsr SETLFS
        jsr OPEN
        jsr READST              ; (no drive: bit 7)
        cmp #$80
        rts

; bb_cmd: the command at bb_cmds+X (to its 13) to the drive, then its
; answer: carry clear when "00" (bb_st, bb_st+1: the two digits)
bb_cmd: txa
        pha
        ldx #BB_CF
        jsr CHKOUT
        pla
        tax
        bcs @r
:       lda bb_cmds,x
        jsr CHROUT
        inx
        cmp #13
        bne :-
        jsr CLRCHN
        ldx #BB_CF
        jsr CHKIN
        bcs @r
        jsr CHRIN
        sta bb_st
        jsr CHRIN
        sta bb_st+1
:       jsr READST              ; the rest of the answer, to its end
        bne :+
        jsr CHRIN
        cmp #13
        bne :-
:       jsr CLRCHN
        lda bb_st
        ora bb_st+1
        cmp #'0'+1              ; (both '0': carry clear)
@r:     rts

bb_take:
        ldx #BB_MARK-BB_NAME-1  ; ours: run64's name ends before them
:       lda PREFS_SECTOR+BB_NAME,x
        beq :+
        dex
        bpl :-
        bmi @run64
:       lda PREFS_SECTOR+BB_MARK
        cmp #BB_P
        bne @run64
        ldx #BB_OURS_N-1
:       lda PREFS_SECTOR+BB_MARK,x
        sta KEEP_MARK,x
        dex
        bpl :-
        clc
        rts
@run64: lda KEEP_COLS           ; run64's: the colours (bit 7: none set)
        ldx PREFS_SECTOR+BB_BG
        bmi :+
        and #$F0
        sta KEEP_COLS
        txa
        and #$0F
        ora KEEP_COLS
:       ldx PREFS_SECTOR+BB_EXC
        bmi :+
        and #$0F
        sta KEEP_COLS
        txa
        asl a
        asl a
        asl a
        asl a
        ora KEEP_COLS
:       sta KEEP_COLS
        lda PREFS_SECTOR+BB_FG
        bmi :+
        asl a
        asl a
        asl a
        asl a
        sta bb_st
        lda KEEP_COLS+1
        and #$0F
        ora bb_st
        sta KEEP_COLS+1
:       sec
        rts

  .ifdef PREFS_WRITE
bb_write:
        lda PREFS_SECTOR+BB_MARK+KEEP_DRIVE-KEEP_MARK
        and #<~KD_KICK          ; (KICK64's state: not on the disk)
        sta PREFS_SECTOR+BB_MARK+KEEP_DRIVE-KEEP_MARK
        jsr bb_open
        bcs @d
        ldx #bb_u1-bb_cmds      ; the sector into this buffer (the one
        jsr bb_cmd              ;  bb_read used is gone with its file)
        bcs @d
        ldx #bb_bp-bb_cmds      ; the buffer's pointer to byte 18
        jsr bb_cmd
        bcs @d
        ldx #BB_LF
        jsr CHKOUT
        bcs @d
        ldy #BB_BG
:       lda PREFS_SECTOR,y
        jsr CHROUT
        iny
        cpy #BB_N
        bne :-
        jsr CLRCHN
        ldx #bb_u2-bb_cmds
        jsr bb_cmd
@d:     jmp bb_done
  .endif

bb_hash: .byte "#"
bb_cmds:
bb_u1:  .byte "U1:2,0,1,0", 13
  .ifdef PREFS_WRITE
bb_bp:  .byte "B-P:2,18", 13
bb_u2:  .byte "U2:2,0,1,0", 13
  .endif
bb_cbm: .byte "CBM"
bb_r64: .byte "RUN64"

        .pushseg
        .segment "BSS"
bb_dev: .res 1
bb_st:  .res 2
        .popseg
.endif                          ; (PREFS_SECTOR)
.endif                          ; (PREFS_INC)
