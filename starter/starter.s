; ===========================================================================
; starter - a run64 program to begin with (docs/NEW-PROGRAM.md): the title
; bar, a button, the status line, a frame loop, a file's name taken from
; the command line, the machine given back at the end. Copy the folder,
; rename it, put your own work where it says YOURS.
;
;   STARTER ["NAME"]
; ===========================================================================
        .include "sys.inc"              ; ROM and system names
        .include "proginfo.inc"
THEME_MODES = 3                         ; light and dark
        .include "theme.inc"            ; colours by meaning
GLYPHS_FONT = 1                         ; the ROM's upper case set
        .include "glyphs.inc"

.define STARTER_VERSION "0.01"

SCREEN     = $0400
COLRAM     = $D800
VIC_SPREN  = $D015
VIC_CTRL1  = $D011
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_BORDER = $D020
VIC_BG0    = $D021
FRAME_LINE = 251                        ; below the text: a frame's start
KEY_STOP   = $03
KEY_CQ     = $AB                        ; C= + Q

; a text in reversed screen codes, as the system shows it (black ink,
; paper from the colour RAM), and a 0
.macro rtext s
        .repeat .strlen(s), i
        .if .strat(s, i) >= $40
        .byte (.strat(s, i) - $40) | $80
        .else
        .byte .strat(s, i) | $80
        .endif
        .endrepeat
        .byte 0
.endmacro

        .segment "ZEROPAGE"             ; $22-$29
p:      .res 2

        .segment "LOADADDR"
        .word $0801
        .include "starter.r64.inc"      ; its title and extension, for Bench
        .segment "EXEHDR"
        ; the letters (docs/SYS.md): PAL, NTSC, C128 in C64 mode, ends
        ; cleanly, vectors kept, drives left alone, arguments, keyboard
        ; alone; writes the TPA only
        prog_info "+PNCEIDAK #T"

        .segment "CODE"
start:  jsr sys_init                    ; the machine kept (app.inc)
        lda FA                          ; the drive it came from
        cmp #8
        bcs :+
        lda #8
:       sta drive
        jsr take_name                   ; before anything uses BUF
        jsr draw
        lda #0
        sta pos

; the main loop, once a frame
loop:   lda #FRAME_LINE
:       cmp VIC_RASTER
        bne :-
:       cmp VIC_RASTER                  ; (this line over: once only)
        beq :-
        jsr work
        jsr GETIN
        beq loop
        cmp #KEY_STOP
        beq quit
        cmp #KEY_CQ
        beq quit
        cmp #'Q'
        bne loop
quit:   jmp sys_quit                    ; all given back, to the shell

; work: YOURS, a frame's work (here a mark going along row 12)
work:   ldx pos
        lda #$A0                        ; (a reversed space: paper)
        sta SCREEN+12*40,x
        inx
        cpx #40
        bcc :+
        ldx #0
:       stx pos
        lda #$AA                        ; (a reversed *)
        sta SCREEN+12*40,x
        rts

; take_name: the first word after the program's name (quotes left out,
; "NAME" or NAME), nlen long, 0: none. args.inc does more (docs/SHELL.md)
take_name:
        lda #0
        sta nlen
        bit BUF                         ; started with RUN: no arguments
        bmi @r
        ldy COUNT
@sp:    lda BUF,y
        beq @r
        iny
        cmp #' '
        beq @sp
        ldx #' '                        ; it ends at a space, or its quote
        cmp #$22
        bne :+
        tax
        lda BUF,y
        iny
:       stx t
        ldx #0
@c:     cmp #0
        beq @e
        cmp t
        beq @e
        sta name,x
        inx
        cpx #NAME_MAX
        bcs @e
        lda BUF,y
        iny
        bne @c
@e:     stx nlen
@r:     rts

; draw: the whole screen
draw:   lda #0
        sta VIC_SPREN
        lda #$14                        ; the screen at $0400, the ROM's font
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        ldx #0
@clr:   lda #$A0
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #COL_PAPER
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne @clr
        ldx #39                         ; the title bar and the status line
@bar:   lda #CH_STRIPES
        sta SCREEN,x
        lda #COL_TITLE_ROM
        sta COLRAM,x
        lda #COL_BTN
        sta COLRAM+24*40,x
        dex
        bpl @bar
        lda #CH_CLOSE
        sta SCREEN
        lda #COL_CLOSE
        sta COLRAM
        ldx #0
:       lda t_title,x
        beq :+
        sta SCREEN+1,x
        inx
        bne :-
:       ldx #0                          ; the button QUIT, its key lit
:       lda t_quit,x
        beq :+
        sta SCREEN+40+1,x
        lda #COL_BTN
        sta COLRAM+40+1,x
        inx
        bne :-
:       lda #COL_KEY
        sta COLRAM+40+1
        ldx nlen                        ; the status line: the file's name
        beq @none
        ldx #0
:       lda name,x
        jsr pet2scr
        sta SCREEN+24*40+1,x
        inx
        cpx nlen
        bne :-
        rts
@none:  lda t_none,x
        beq @r
        sta SCREEN+24*40+1,x
        inx
        bne @none
@r:     rts

; pet2scr: A a PETSCII character -> its reversed screen code (X, Y kept)
pet2scr:
        cmp #$40
        bcc :+
        cmp #$80
        and #$1F
        bcc :+
        ora #$40
:       ora #$80
        rts

        .segment "RODATA"
t_title: rtext .concat(" STARTER  V", STARTER_VERSION, " ")
t_quit:  rtext "QUIT"
t_none:  rtext "NO FILE"

NAME_MAX = 32
        .segment "BSS"
drive:  .res 1
pos:    .res 1
t:      .res 1
nlen:   .res 1
name:   .res NAME_MAX

        .segment "CODE"                 ; (code: not left in BSS)
        .include "app.inc"              ; sys_init, sys_quit (at the end)
