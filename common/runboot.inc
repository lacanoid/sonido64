; ===========================================================================
; runboot.inc - RUN64's work, shared by RUN64 (cmds/run64.s, a program at
; $0801) and KICK64 (cart/kick64.s, the boot cartridge): the tiny
; preferences into KEEP, KEEP's launcher part made valid, the colours, one
; line, then the shell (or XDOS64 first, READY hooked) by the launcher
; (common/launcher.inc, LAUNCH_ONLY) from the tape buffer. docs/RUN64.md.
;
;   jsr rb_keep     KEEP's tiny preferences: KEEP's own (its "SH" and the
;                   mark), else filled from the colours as they are now
;   (then the includer reads the boot sector: lda drive, jsr bb_read,
;   bcs :+, jsr bb_take)
;   jmp rb_go       KEEP's launcher part, the colours, t_hello, the shell;
;                   it ends with jmp RB_RUN (l_run unless the includer
;                   sets another that ends in l_run: KICK64 clears its
;                   copy at $8000 first)
;
; The includer gives: drive (the boot drive), sector (BB_N bytes, the
; boot sector's), t_hello (the line, $93 first, a 0 at its end), and
; includes caps.inc, sys.inc. This file includes prefs.inc (PREFS_SECTOR
; = sector) and launcher.inc (LAUNCH_ONLY: the LAUNCH segment).
; ===========================================================================

PREFS_SECTOR = sector
        .include "prefs.inc"
LAUNCH_ONLY = 1                 ; (the launcher's resident part only)
        .include "launcher.inc"
        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__

        .segment "CODE"

.ifndef RB_RUN
RB_RUN = l_run
.endif

BT_PTR   = 2                    ; the pointer's colour (red, the light
                                ; theme's: launcher.inc SH_PTR)
BT_PREFS = 1                    ; TURBO AUTO, the rest 0 (SH_PREFS)

; rb_keep: the tiny preferences: KEEP's when it has them (and its "SH"),
; else as prefs_fill (common/launcher.inc) makes them
rb_keep:
        lda k_sig
        cmp #'S'
        bne @fill
        lda k_sig+1
        cmp #'H'
        bne @fill
        lda KEEP_MARK
        cmp #BB_P
        beq @r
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
@r:     rts

; rb_go: KEEP's launcher part, the colours, the line, the shell
rb_go:  lda #'S'                ; KEEP's launcher part: valid, fresh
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
        jsr rb_shell            ; (X: its name in sh_names)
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
.ifndef C128                    ; (KICK128 in C128 mode: no core)
        lda KEEP_PREFS          ; the core first? (unless KP_NOCORE)
        and #KP_NOCORE
        bne @shell
        lda KEEP_TINY           ; (tried: Bench does not run it again)
        ora #KT_XTRIED
        sta KEEP_TINY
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
.endif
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
        jmp RB_RUN

; rb_shell: X = the shell's name in sh_names (KEEP_PREFS2's K2_SHELL)
rb_shell:
        lda KEEP_PREFS2
        and #K2_SHELL
        tax
        lda sh_at,x
        tax
        rts

; the shells by K2_SHELL: 0 Bench, 1 imon, 2 CLI, 3 another (UBENCH for
; now: the name is not kept yet)
.ifdef C128                     ; (KICK128 in C128 mode: the C128 builds;
sh_at:  .byte sh_am-sh_names, sh_im-sh_names, sh_am-sh_names, sh_am-sh_names
sh_names:                       ;  no Bench: CLI128)
sh_im:  .byte "IMON128", 0
sh_am:  .byte "CLI128", 0
.else
sh_at:  .byte sh_mb-sh_names, sh_im-sh_names, sh_am-sh_names, sh_mb-sh_names
sh_names:
sh_mb:  .byte "UBENCH", 0
sh_im:  .byte "IMON", 0
sh_am:  .byte "CLI", 0
t_core: .byte "XDOS64"
.endif
