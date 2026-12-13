; ===========================================================================
; fxpart - xdos64's effects part, FX (docs/XDOS.md, Effects): fx.inc's
; ZOOM, TV and FADE, for any program. xdos64 keeps it in the REU as the
; block FX; fx_get (RXLIB) brings it by one DMA into a buffer the caller
; lends (FX_PAGES pages on a page boundary), relocates it there, and the
; caller then calls the buffer: the effect runs with the interrupts on (its
; pointer, its sounds) and returns.
;
; Linked twice (xdos/fxpart.cfg, at $1000 and $2000): tools/fxreloc.py
; finds the high bytes that differ and writes build/fxpart.bin: the code as
; linked at $0000, then a bitmap of those bytes (a bit a byte of code).
; fx_get adds the buffer's page to each. The variables follow the code, on
; the bitmap (it is done with once the code is relocated).
;
; FXE_QUIT (fx_quit, a program's last step; the user, 2026-12-13: "there
; should be a transition when a GUI program quits (tv off, for example)"):
; the TV off to black, the border black first, white line, the standard
; length; SFX_CLOSE played (unless KP_QUIET), by the part itself once a
; frame (FX_FRAME), since the caller's interrupts are off.
;
;   0  JMP the entry
;   3  the code's length (the bitmap's offset)
;
; The entry: the parameters at fxp_eff ... (common/ultapi.inc), the screen
; at $0400; 13 frames by default (260 ms), the grow eased in, cubed
; (fx_ease 3, fx_es 255); then it waits while xdos64's sound plays
; (sfx_busy, at most 50 frames); zero page $FB-$FE used and put back;
; carry clear.
; ===========================================================================

        .include "sys.inc"
        .include "caps.inc"
ULT_XDOS = 1
        .include "ultapi.inc"
        .include "theme.inc"            ; (fx.inc's defaults; FX_XP used)

SCREEN   = $0400
COLRAM   = $D800
VIC_BORDER = $D020
FX_ZP    = $FB                  ; (kept: fx_zs)
FX_XP    = 1
FX_ZOOM  = 1
FX_TV    = 1
FX_FADE  = 1
FX_EASE  = 1                    ; the grow's curve: in, cubed, full
FX_N_PAL = 13                   ; 260 ms (NTSC 15, 250 ms; the user,
                                ;  2026-12-13: "about 250ms")
FX_BLANK = $A0
app_caps = CAP_MACH             ; (CM_PAL: bit 7)
FX_FRAME = fq_frame             ; (fx.inc's fx_wait: the quit's sound)
FQ_QUIET = $10                  ; (common/prefs.inc's KP_QUIET, KEEP_PREFS)

        .segment "CODE"
        jmp entry
        .word __CODE_SIZE__

        .include "fx.inc"

entry:  ldx #3                  ; the zero page kept
:       lda FX_ZP,x
        sta fx_zs,x
        dex
        bpl :-
        ldx #3                  ; dir, paper, row, col: as fx.inc's
:       lda fxp_dir,x
        sta fx_dir,x
        dex
        bpl :-
        lda fxp_dur
        sta fx_dur
        lda fxp_bord            ; FXP_BEND + a colour: the border at the
        cmp #FXP_BEND           ;  end, not first
        bcc :+
        lda #0
:       sta fx_bord
        lda #255
        sta fx_es
        lda #0                  ; the TV, the fade: as the frames go
        sta fx_ease
        sta fq_on
        lda fxp_eff
        cmp #FXE_QUIT
        bne :+
        jsr fq_set
        lda #FXE_TV
:       tax
        bne :+
        lda #3                  ; the grow accelerating (the user, 2026-12-13:
        sta fx_ease             ;  "more acceleration"): in, p*p*p
        jsr fx_zoom
        jmp @x
:       cmp #FXE_TV
        bne :+
        jsr fx_tv
        jmp @x
:       cmp #FXE_FADE
        bne @x
        jsr fx_fade
@x:     lda fxp_bord            ; the border at the end (the user,
        cmp #FXP_BEND           ;  2026-12-13: "border should be set to
        bcc :+                  ;  the right final color immediately when
        sta VIC_BORDER          ;  the transition ends"; the low nybble)
:       jsr fx_wait             ; the last picture a frame at least
        lda #50                 ; the sound heard to its end (the user,
        sta fx_i                ;  2026-12-13: "effects also let you play
@w:     xcall "sfx_busy"        ;  sound effect in its entirety before i/o
        beq @q                  ;  interrupts it"): at most a second more
        jsr fx_wait
        dec fx_i
        bne @w
@q:     ldx #3
:       lda fx_zs,x
        sta FX_ZP,x
        dex
        bpl :-
        clc
        rts

; fq_set: the quit's TV: off, to black, the border black first, the TV's
; black and white (the same in both themes); its sound, by the part
fq_set: ldx #1
        stx fx_dir
        stx fxp_bright
        dex
        stx fx_paper
        stx fx_dur
        stx fxp_dark
        lda #FX_BORD            ; (+ black; fxp_bord too: not FXP_BEND)
        sta fx_bord
        sta fxp_bord
        dec fq_on
        xcall "sfx_init"        ; (X = 0: the built-in table) the SID as
        lda KEEP_PREFS          ;  the driver wants it: the program's
        and #FQ_QUIET           ;  notes cut
        bne :+
        lda #SFX_CLOSE
        xcall "sfx_play"
:       rts
; fq_frame: once a frame, for the quit: the sound driver's step
fq_frame:
        bit fq_on
        bpl :+
        xcall "sfx_frame"
:       rts

        .assert fx_paper = fx_dir+1 && fx_row = fx_dir+2 && fx_col = fx_dir+3, error, "fx.inc's dir, paper, row, col"
        .assert fxp_paper = fxp_dir+1 && fxp_row = fxp_dir+2 && fxp_col = fxp_dir+3, error, "fxp_dir ... fxp_col"

        .segment "BSS"
fx_zs:  .res 4
fq_on:  .res 1                  ; $FF: the quit, its sound by the part

        .import __CODE_SIZE__, __BSS_SIZE__
