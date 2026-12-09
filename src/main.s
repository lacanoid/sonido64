; ===========================================================================
; main.s - Sonido64: SID sound effect editor for the Commodore 64
;
; Step 1: BASIC stub, screen set-up, title line, PAL/NTSC detection.
; Text is written as screen codes (upper case / graphics character set);
; strings in this source must be upper case (scrcode macro, cbm.mac).
; ===========================================================================

        .macpack cbm
        .include "version.inc"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1 = $D011
VIC_RASTER = $D012
VIC_BORDER = $D020
VIC_BG0 = $D021
VIC_MEM = $D018
CHRSET_UPPER = $15              ; screen $0400, upper case/graphics chars

COL_BLACK = 0
COL_WHITE = 1
COL_CYAN = 3
COL_LGREY = 15

; ---------------------------------------------------------------------------
; BASIC stub: 10 SYS 2061

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        .word @next             ; link to next line
        .word 10                ; line number
        .byte $9E               ; SYS token
        .byte "2061"            ; = start (checked below)
        .byte 0                 ; end of line
@next:  .word 0                 ; end of program

; ---------------------------------------------------------------------------

        .segment "CODE"

start:
        .assert start = 2061, error, "SYS address in the BASIC stub is wrong"
        sei
        lda #$80                ; disable SHIFT+C= charset switch
        sta $0291
        lda #CHRSET_UPPER
        sta VIC_MEM
        lda #COL_BLACK
        sta VIC_BORDER
        sta VIC_BG0
        cli

        jsr detect_system
        jsr clear_screen

        ; title line (row 0), reverse video bar across the screen
        ldx #39
@title: lda title,x
        ora #$80
        sta SCREEN,x
        lda #COL_CYAN
        sta COLRAM,x
        dex
        bpl @title

        ; system name at the right end of the status line (row 24)
        ldx #3
        lda ntsc
        beq @pal
        ldx #7
@pal:   ldy #3
@sys:   lda sysnames,x
        sta SCREEN + 24*40 + 36,y
        dex
        dey
        bpl @sys

main_loop:
        jmp main_loop

; ---------------------------------------------------------------------------
; clear_screen: spaces everywhere, light grey text

clear_screen:
        ldx #0
@l:     lda #$20
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #COL_LGREY
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne @l
        rts

; ---------------------------------------------------------------------------
; detect_system: ntsc = 1 on a 60 Hz machine (262 or 263 raster lines),
; 0 on PAL (312 lines). Finds the highest raster line reached: on PAL the
; counter passes $137 (311); on NTSC it never gets past $106 (262).

detect_system:
        lda #0
        sta ntsc
@w1:    lda VIC_RASTER          ; wait for line $100+ region to be left
        bne @w1                 ; (line 0 or $100: low byte 0)
@w2:    lda VIC_CTRL1
        bpl @w2                 ; wait until raster bit 8 is set (line >= 256)
@w3:    lda VIC_RASTER
        cmp #$20                ; PAL reaches $120+, NTSC wraps before
        bcs @pal
        lda VIC_CTRL1
        bmi @w3                 ; still >= 256: keep looking
        inc ntsc                ; wrapped to line 0 before $120: NTSC
@pal:   rts

; ---------------------------------------------------------------------------

        .segment "RODATA"

title:  scrcode "SONIDO64  SID SOUND EFFECT EDITOR  V"
        scrcode VERSION
        .res 40 - (* - title), $20
sysnames:
        scrcode " PAL"
        scrcode "NTSC"

        .segment "BSS"

ntsc:   .res 1
