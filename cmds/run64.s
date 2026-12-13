; ===========================================================================
; run64 - the disk's first file (docs/RUN64.md): what LOAD"*",8 and the
; C128's boot sector (":*") load. Used once, then the shell has the machine.
;
;   0 IF PEEK(65532)<>226 AND PEEK(791)<>12 THEN PRINT"RUN64 NEEDS A
;     C64":END
;   1 SYS 2xxx
;
; Line 0 is BASIC, so it runs on any Commodore 8-bit wherever its BASIC
; puts the program (a VIC-20 or a Plus/4 relocates LOAD"*",8 to its own
; BASIC start): the reset vector's low byte, $E2 on a C64 (or a C128 in
; C64 mode), as run64's uname tells the machines. Or a C128 booted by
; run64's boot sector (data/boot): its BRK vector ($0316) at $0C00, its
; autostart64. There the SYS finds the zeros the boot sector left at
; $0800-$08FF: a BRK, so autostart64 copies RUN64 to C64 mode and RUNs
; it there (as it did Minibench's SYS before). On a C64 line 1 runs:
;
; 1. the machine's quick tests (common/detect.inc: PAL or NTSC, C128,
;    JiffyDOS, the REU). 0.01: not kept anywhere (the capabilities' place
;    is the nucleus's page, which only xdos64 sets up and protects); for
;    RUN64's own choices later (the fast loader).
; 2. the tiny preferences into KEEP (common/prefs.inc): those KEEP has
;    (kept through a reset) or the colours as they are now, then the boot
;    sector of the drive RUN64 came from (bb_read: U1 of track 1 sector
;    0, its first 34 bytes): ours after the mark, else run64's colours.
;    KEEP's launcher part made valid ("SH", no shell to go back to, k_id
;    0), so a shell starting next takes KEEP as it is (sh_start: no fill).
; 3. the colours set, the screen cleared, one line (RUN64 and its
;    version).
; 4. the shell (K2_SHELL: 0 Bench UBENCH, 1 IMON, 2 AMON; 3 UBENCH for now)
;    loaded and RUN by the launcher (common/launcher.inc, LAUNCH_ONLY, as
;    READ's EDIT): from the tape buffer, over RUN64, exactly as LOAD and
;    RUN would. With KP_CORE: XDOS64 first, READY hooked to the launcher,
;    which then loads the shell (k_shname) as after any program.
; No fast loader yet (0.01).
; ===========================================================================

        .include "sys.inc"

        .include "release.inc"  ; RUN64_RELEASE: the build's release (the Makefile)
        .include "builddate.inc"  ; RUN64_DATE: the day it was built

        .segment "ZEROPAGE"
det_p:  .res 2                  ; (detect.inc)

        .segment "LOADADDR"
        .word $0801

.define T_NOT64 "RUN64 NEEDS A C64"
BT_START = $0801 + 36 + .strlen(T_NOT64) + 12   ; (the two lines' bytes)

        .segment "EXEHDR"
        .word l1, 0             ; 0 IF PEEK(65532)<>226 AND
        .byte $8B, $C2, "(65532)", $B3, $B1, "226", $AF
        .byte $C2, "(791)", $B3, $B1, "12", $A7 ; PEEK(791)<>12 THEN
        .byte $99, $22, T_NOT64, $22, ":", $80, 0
l1:     .word l2, 1             ;    PRINT"...":END
        .byte $9E, .sprintf("%d", BT_START), 0  ; 1 SYS start
l2:     .word 0

        .segment "CODE"

start:  .assert start = BT_START, error, "the SYS address is wrong"
        cld
        lda FA                  ; the drive RUN64 came from (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta drive
        jsr det_mach            ; the tests (A: CAP_MACH's bits)
        sta mach
        ; the tiny preferences: KEEP's when it has them (and its "SH"),
        ; else as prefs_fill (common/launcher.inc) makes them
        lda k_sig
        cmp #'S'
        bne @fill
        lda k_sig+1
        cmp #'H'
        bne @fill
        lda KEEP_MARK
        cmp #BB_P
        beq @sect
@fill:  ldx #KEEP_TINY_N-4      ; (as prefs_fill: the rest 0)
        lda #0
:       sta KEEP_TINY,x
        dex
        bpl :-
        lda #BB_P
        sta KEEP_MARK
        lda PF_BORDER           ; border and background as they are
        asl a
        asl a
        asl a
        asl a
        sta KEEP_COLS
        lda PF_BG
        and #$0F
        ora KEEP_COLS
        sta KEEP_COLS
        lda COLOR               ; the text colour, the pointer red
        asl a
        asl a
        asl a
        asl a
        ora #BT_PTR
        sta KEEP_COLS+1
        lda #BT_PREFS
        sta KEEP_PREFS
@sect:  lda drive               ; the boot sector's, if it is run64's
        jsr bb_read
        bcs :+
        jsr bb_take
:       lda #'S'                ; KEEP's launcher part: valid, fresh
        sta k_sig
        lda #'H'
        sta k_sig+1
        lda #$FF
        sta k_err
        lda #0
        sta k_id                ; (no shell ran anything)
        sta k_uplen             ; (none to go back to)
        jsr prefs_repeat
        jsr prefs_colours
        ldx #0                  ; the screen cleared, one line
:       lda t_hello,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       ; the shell: K2_SHELL's
        lda KEEP_PREFS2
        and #K2_SHELL
        tax
        lda sh_at,x
        tax                     ; X: its name in sh_names
        ldy #0
:       lda sh_names,x
        beq :+
        sta k_shname,y
        inx
        iny
        bne :-
:       sty k_shlen
        lda drive
        sta k_shdev
        sta k_dev
        ldx #0                  ; the launcher to the tape buffer
:       lda __LAUNCH_LOAD__,x
        sta __LAUNCH_RUN__,x
        inx
        cpx #<__LAUNCH_SIZE__
        bne :-
        lda IERROR              ; READY as it is (BASIC's), for l_hook
        sta k_old
        lda IERROR+1
        sta k_old+1
        lda KEEP_PREFS          ; the core first?
        and #KP_CORE
        beq @shell
        ldx #5                  ; XDOS64, READY hooked: then the shell
:       lda t_core,x
        sta BUF,x
        dex
        bpl :-
        ldy #6
        lda #<l_hook
        sta IERROR
        lda #>l_hook
        sta IERROR+1
        bne @run
@shell: ldy k_shlen             ; the shell, READY not hooked: as if
        dey                     ;  loaded and RUN from BASIC
:       lda k_shname,y
        sta BUF,y
        dey
        bpl :-
        ldy k_shlen
@run:   sty k_len               ; the name, no arguments
        sty COUNT
        lda #0
        sta BUF,y
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jmp l_run

BT_PTR   = 2                    ; the pointer's colour (red, the light
                                ; theme's: launcher.inc SH_PTR)
BT_PREFS = 1                    ; TURBO AUTO, the rest 0 (SH_PREFS)

; the shells by K2_SHELL: 0 Bench, 1 imon, 2 amon, 3 another (UBENCH for
; now: the name is not kept yet)
sh_at:  .byte sh_mb-sh_names, sh_im-sh_names, sh_am-sh_names, sh_mb-sh_names
sh_names:
sh_mb:  .byte "UBENCH", 0
sh_im:  .byte "IMON", 0
sh_am:  .byte "AMON", 0
t_core: .byte "XDOS64"
t_hello: .byte $93, "RUN64 ", RUN64_RELEASE, ", ", RUN64_DATE, 13, 0

        .include "caps.inc"
        .include "detect.inc"
PREFS_SECTOR = sector
        .include "prefs.inc"
LAUNCH_ONLY = 1                 ; (the launcher's resident part only)
        .include "launcher.inc"
        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__

        .segment "BSS"
drive:  .res 1
mach:   .res 1                  ; det_mach's bits (CAP_MACH's), not kept
sector: .res BB_N               ; the boot sector's first bytes (bb_read)
