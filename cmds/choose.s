; ===========================================================================
; choose - choose a file, then print its path (an example of the file
; chooser, common/chooser.inc; docs/GUI.md, Choosing a file)
;
;   CHOOSE [DRIVE]
;
; Prints the chosen file as it can be loaded, "/GAMES/:FOO",8 (the path
; from the directory it started in), or nothing when RUN/STOP cancels.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

SCREEN   = $0400
SPR_DATA = $3E00                ; the pointer (block $F8)
CIA1_PRA = $DC00                ; keyboard columns, joystick 2

.define CHOOSE_VERSION "0.21"

        .segment "ZEROPAGE"
ch_p:   .res 2
ch_q:   .res 2
ch_t:   .res 2
ch_c:   .res 2

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDAFKH #T"

        .segment "CODE"

VIC_MEMSETUP = $D018           ; the screen and character set's places

start:  jsr sys_init            ; what quit gives back (app.inc)
        lda FA                  ; the current drive
        cmp #8
        bcs :+
        lda #8
:       sta ch_drive
        lda BUF                 ; arguments? (a token: run from BASIC)
        bmi @go
        ldy COUNT
:       lda BUF,y               ; skip spaces
        cmp #' '
        bne :+
        iny
        bne :-
:       lda #0
        sta num
:       lda BUF,y               ; a drive number
        sec
        sbc #'0'
        cmp #10
        bcs :+
        sta digit
        lda num                 ; num * 10 + digit
        asl a
        asl a
        adc num
        asl a
        adc digit
        sta num
        iny
        bne :-
:       lda num
        cmp #8
        bcc @go
        cmp #31
        bcs @go
        sta ch_drive
@go:
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set:
                                ;  the glyphs are drawn in it (in the
        and #$F1                ;  lower case set the close box's cross
        ora #$04                ;  is a V)
        sta VIC_MEMSETUP
        jsr chooser
        php
        jsr sys_tvoff           ; the TV switched off (xdos64's fx_quit)
        jsr sys_back            ; the machine as it was (app.inc), a
        plp                     ;  clear screen for the answer
        bcc @ok
        lda ch_nodrv
        beq @end
        lda #<txt_nodrv
        ldy #>txt_nodrv
        jsr puts
        jmp @end
@ok:    lda #$22                ; "PATH",DRIVE
        jsr CHROUT
        ldy #0
:       cpy ch_olen
        beq :+
        lda ch_out,y
        jsr CHROUT
        iny
        bne :-
:       lda #$22
        jsr CHROUT
        lda #','
        jsr CHROUT
        ldx ch_drive
        lda #0
        jsr LINPRT
        lda #$0D
        jsr CHROUT
@end:   ldx qu_sp            ; (from any depth)
        txs
        rts

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_TVOFF  = 1
APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent (past the BSS and the pointer)
        .include "app.inc"

; puts: print the text at A/Y ($00 at the end)
puts:   sta ch_t
        sty ch_t+1
        ldy #0
:       lda (ch_t),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       rts

txt_nodrv: .byte "?NO DRIVE", $0D, 0
ch_t_title: .byte "CHOOSE V", CHOOSE_VERSION, "                  DRIVE", 0

PORTS_WHEEL = 1                 ; the wheel scrolls the list
        .include "ports.inc"
        .include "chooser.inc"

        .segment "BSS"
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
num:     .res 1
digit:   .res 1
