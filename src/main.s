; ===========================================================================
; main.s - Sonido64: SID sound effect editor for the Commodore 64
;
; Step 2: the JOUST64 driver plays the JOUST64 table. A raster IRQ calls
; snd_frame 50 times a second (every frame on PAL; on NTSC every sixth call
; is skipped, as in JOUST64), then the KERNAL IRQ (keyboard scan).
;
; Text is written as screen codes (upper case / graphics character set);
; strings in this source must be upper case (scrcode macro, cbm.mac).
; Effect names are kept as PETSCII and converted when shown.
; ===========================================================================

        .macpack cbm
        .include "version.inc"

        .import sound_init, sfx_play, sfx_stop, snd_frame
        .import ntsc, sv_id, sv_dur
        .import j64_rows, j64_names
        .importzp j64_count       ; a constant, 1-255
        .import __BSS_RUN__, __BSS_SIZE__
        .export fx_tab

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1 = $D011
VIC_RASTER = $D012
VIC_MEM = $D018
VIC_IRR = $D019
VIC_IMR = $D01A
VIC_BORDER = $D020
VIC_BG0 = $D021
CIA1_ICR = $DC0D
CINV    = $0314                 ; KERNAL IRQ vector
KERNAL_IRQ = $EA31              ; keyboard scan, clock; ends with RTI
GETIN   = $FFE4
BLNSW   = $CC                   ; cursor blink off when not 0
CHRSET_UPPER = $15              ; screen $0400, upper case/graphics chars
IRQ_LINE = 250                  ; below the text, on PAL and NTSC

MAX_FX  = 255
LIST_TOP = 1                    ; effect list: rows 1-23
LIST_ROWS = 23
PANEL   = 16                    ; right panel column

COL_BLACK = 0
COL_CYAN = 3
COL_LGREY = 15

KEY_STOP = $03
KEY_RETURN = $0D
KEY_DOWN = $11
KEY_UP  = $91
KEY_SPACE = $20

; ---------------------------------------------------------------------------

        .segment "ZEROPAGE"
scr:    .res 2                  ; screen output position
ptr:    .res 2                  ; data pointer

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
        cld
        jsr clear_bss
        lda #$80                ; disable SHIFT+C= charset switch
        sta $0291
        lda #1
        sta BLNSW               ; no cursor
        lda #CHRSET_UPPER
        sta VIC_MEM
        lda #COL_BLACK
        sta VIC_BORDER
        sta VIC_BG0

        jsr detect_system
        jsr sound_init
        jsr load_builtin
        jsr irq_init            ; ends with CLI

        jsr clear_screen
        jsr draw_static
        jsr draw_list
        jsr draw_chosen

main_loop:
        lda frame               ; once a frame
@w:     cmp frame
        beq @w
        jsr draw_voices
        jsr GETIN
        beq main_loop
        jsr do_key
        jmp main_loop

; ---------------------------------------------------------------------------
; do_key: A = PETSCII key

do_key:
        cmp #'A'                ; A-W: play effect 0-22 and choose it
        bcc @not_letter
        cmp #'Z'+1
        bcs @not_letter
        sec
        sbc #'A'
        cmp fx_count
        bcs @done
        sta sel
        jsr play_sel
        jmp redraw
@not_letter:
        cmp #KEY_DOWN
        bne @n1
        ldx sel
        inx
        cpx fx_count
        bcs @done
        cpx #LIST_ROWS
        bcs @done
        stx sel
        jmp redraw
@n1:    cmp #KEY_UP
        bne @n2
        lda sel
        beq @done
        dec sel
        jmp redraw
@n2:    cmp #KEY_SPACE
        beq play_sel
        cmp #KEY_RETURN
        beq play_sel
        cmp #KEY_STOP
        beq stop_all
@done:  rts

redraw: jsr draw_list
        jmp draw_chosen

play_sel:
        lda sel
        jmp sfx_play

stop_all:
        ldx #2
@l:     txa
        jsr sfx_stop            ; keeps X
        dex
        bpl @l
        rts

; ---------------------------------------------------------------------------
; Raster IRQ: once per video frame.

irq_init:
        sei
        lda #$7F                ; CIA 1 timer IRQ off: the raster drives all
        sta CIA1_ICR
        lda CIA1_ICR
        lda #<irq
        sta CINV
        lda #>irq
        sta CINV+1
        lda #IRQ_LINE
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$7F                ; raster line bit 8 = 0
        sta VIC_CTRL1
        lda #1
        sta VIC_IMR
        sta VIC_IRR
        cli
        rts

irq:    lda #1
        sta VIC_IRR             ; acknowledge
        inc frame
        lda ntsc
        beq @play
        inc ntsc_cnt            ; NTSC: skip every sixth call -> 50 a second
        lda ntsc_cnt
        cmp #6
        bne @play
        lda #0
        sta ntsc_cnt
        beq @skip
@play:  jsr snd_frame
@skip:  jmp KERNAL_IRQ

; ---------------------------------------------------------------------------
; load_builtin: the JOUST64 table into the working table

load_builtin:
        lda #<j64_count
        sta fx_count
        lda #<j64_rows
        ldx #>j64_rows
        jsr @copy_setup
        lda #<fx_tab
        sta dst
        lda #>fx_tab
        sta dst+1
        lda #<(j64_count*12)
        ldx #>(j64_count*12)
        jsr copy_mem
        lda #<j64_names
        ldx #>j64_names
        jsr @copy_setup
        lda #<fx_names
        sta dst
        lda #>fx_names
        sta dst+1
        lda #<(j64_count*8)
        ldx #>(j64_count*8)
        jmp copy_mem
@copy_setup:
        sta ptr
        stx ptr+1
        rts

; copy_mem: copy A (low) / X (high) bytes from (ptr) to (dst)
copy_mem:
        sta cnt
        stx cnt+1
        lda dst                 ; (dst) through scr (free here)
        sta scr
        lda dst+1
        sta scr+1
        ldy #0
@l:     lda cnt
        ora cnt+1
        beq @d
        lda (ptr),y
        sta (scr),y
        iny
        bne :+
        inc ptr+1
        inc scr+1
:       lda cnt
        bne :+
        dec cnt+1
:       dec cnt
        jmp @l
@d:     rts

; clear_bss: zero all BSS (driver state included)
clear_bss:
        lda #<__BSS_RUN__
        sta ptr
        lda #>__BSS_RUN__
        sta ptr+1
        ldx #>__BSS_SIZE__
        ldy #0
        tya
@pg:    cpx #0
        beq @rest
@l:     sta (ptr),y
        iny
        bne @l
        inc ptr+1
        dex
        jmp @pg
@rest:  cpy #<__BSS_SIZE__
        beq @d
        sta (ptr),y
        iny
        jmp @rest
@d:     rts

; ---------------------------------------------------------------------------
; detect_system: ntsc = 1 on a 60 Hz machine (262 or 263 raster lines),
; 0 on PAL (312 lines): PAL gets past line $120, NTSC wraps to 0 before.

detect_system:
        lda #0
        sta ntsc
@w1:    lda VIC_RASTER
        bne @w1
@w2:    lda VIC_CTRL1
        bpl @w2                 ; wait until line >= 256
@w3:    lda VIC_RASTER
        cmp #$20
        bcs @pal
        lda VIC_CTRL1
        bmi @w3
        inc ntsc
@pal:   rts

; ---------------------------------------------------------------------------
; Screen output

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

; set_pos: X = row, A = column
set_pos:
        clc
        adc row_lo,x
        sta scr
        lda row_hi,x
        adc #0
        sta scr+1
        rts

; put_char: A = screen code (reverse bit from rvs), then the next column.
; Keeps X.
put_char:
        ora rvs
        ldy #0
        sta (scr),y
        inc scr
        bne :+
        inc scr+1
:       rts

put_space:
        lda #$20
        jmp put_char

; read_byte: A = (ptr), ptr + 1. Keeps X.
read_byte:
        ldy #0
        lda (ptr),y
        inc ptr
        bne :+
        inc ptr+1
:       rts

; print_texts: ptr -> entries (row, column, screen codes, $FF), $FF at end
print_texts:
@ent:   jsr read_byte
        cmp #$FF
        beq @done
        tax
        jsr read_byte
        jsr set_pos
@ch:    jsr read_byte
        cmp #$FF
        beq @ent
        jsr put_char
        jmp @ch
@done:  rts

; print_hex: A as two hex digits
print_hex:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @nib
        pla
        and #$0F
@nib:   cmp #10
        bcc @dig
        sbc #9                  ; carry set: 10 -> 1 = "A"
        jmp put_char
@dig:   ora #$30
        jmp put_char

; print_dec3: A as 3 decimal digits, leading zeros as spaces
print_dec3:
        ldx #0
@h:     cmp #100
        bcc @ht
        sbc #100
        inx
        bne @h
@ht:    stx dg_h
        ldx #0
@t:     cmp #10
        bcc @tt
        sbc #10
        inx
        bne @t
@tt:    stx dg_t
        sta dg_o
        lda dg_h
        bne @p3
        jsr put_space
        lda dg_t
        bne @p2
        jsr put_space
        jmp @p1
@p3:    ora #$30
        jsr put_char
        lda dg_t
@p2:    ora #$30
        jsr put_char
@p1:    lda dg_o
        ora #$30
        jmp put_char

; print_name: A = effect; its 8-character name
print_name:
        ldx #0
        stx ptr+1
        asl a
        rol ptr+1
        asl a
        rol ptr+1
        asl a
        rol ptr+1
        clc
        adc #<fx_names
        sta ptr
        lda ptr+1
        adc #>fx_names
        sta ptr+1
        ldx #8
@l:     jsr read_byte
        jsr petscii_to_screen
        jsr put_char
        dex
        bne @l
        rts

; petscii_to_screen: A = PETSCII -> screen code
petscii_to_screen:
        cmp #$40
        bcc @r                  ; space, digits, punctuation: the same
        cmp #$60
        bcs @hi
        and #$3F                ; letters
        rts
@hi:    cmp #$C0
        bcc @q
        and #$7F                ; shifted letters / graphics
        rts
@q:     lda #$3F                ; "?"
@r:     rts

; row_addr: A = effect -> ptr = its row in fx_tab
row_addr:
        tax
        lda #<fx_tab
        sta ptr
        lda #>fx_tab
        sta ptr+1
        cpx #0
        beq @d
@l:     lda ptr
        clc
        adc #12
        sta ptr
        bcc :+
        inc ptr+1
:       dex
        bne @l
@d:     rts

; ---------------------------------------------------------------------------
; The screen

draw_static:
        ldx #39                 ; title bar
@t:     lda title,x
        ora #$80
        sta SCREEN,x
        lda #COL_CYAN
        sta COLRAM,x
        dex
        bpl @t
        lda #<texts
        sta ptr
        lda #>texts
        sta ptr+1
        jsr print_texts
        ldx #24                 ; PAL / NTSC, bottom right
        lda #36
        jsr set_pos
        ldx #3
        lda ntsc
        beq :+
        ldx #7
:       stx cnt
        ldx #4
@s:     txa
        pha
        ldx cnt
        lda sysnames-3,x
        jsr put_char
        inc cnt
        pla
        tax
        dex
        bne @s
        rts

; draw_list: the effects, the chosen one in reverse
draw_list:
        lda #0
        sta li
@l:     lda li
        cmp fx_count
        bcs @d
        cmp #LIST_ROWS
        bcs @d
        ldx #0
        cmp sel
        bne :+
        ldx #$80
:       stx rvs
        clc
        adc #LIST_TOP
        tax
        lda #0
        jsr set_pos
        lda li                  ; its key: A-W
        clc
        adc #1
        jsr put_char
        jsr put_space
        lda li
        jsr print_dec3
        jsr put_space
        lda li
        jsr print_name
        jsr put_space
        inc li
        jmp @l
@d:     lda #0
        sta rvs
        rts

; draw_chosen: number, name and 12 bytes of the chosen effect
draw_chosen:
        ldx #10
        lda #PANEL
        jsr set_pos
        lda sel
        jsr print_dec3
        jsr put_space
        lda sel
        jsr print_name
        lda #0
        sta li
@ln:    lda li                  ; two lines of 6 bytes
        clc
        adc #11
        tax
        lda #PANEL
        jsr set_pos
        lda sel
        jsr row_addr
        lda li
        asl a                   ; * 6
        adc li
        asl a
        sta cnt                 ; byte index
        clc
        adc #6
        sta cnt+1
@b:     ldy cnt
        lda (ptr),y
        jsr print_hex
        jsr put_space
        inc cnt
        lda cnt
        cmp cnt+1
        bne @b
        inc li
        lda li
        cmp #2
        bne @ln
        rts

; draw_voices: what each SID voice is playing (rows 16-18)
draw_voices:
        lda #0
        sta li
@l:     lda li
        clc
        adc #16
        tax
        lda #PANEL+1
        jsr set_pos
        lda li
        clc
        adc #$31                ; "1"-"3"
        jsr put_char
        jsr put_space
        ldx li
        lda sv_dur,x
        beq @idle
        lda sv_id,x
        jsr print_dec3
        jsr put_space
        ldx li
        lda sv_id,x
        jsr print_name
        jsr put_space
        ldx li
        lda sv_dur,x
        jsr print_dec3
        jmp @n
@idle:  lda #16
        sta cnt
@sp:    jsr put_space
        dec cnt
        bne @sp
@n:     inc li
        lda li
        cmp #3
        bne @l
        rts

; ---------------------------------------------------------------------------

        .segment "RODATA"

title:  scrcode "SONIDO64  SID SOUND EFFECT EDITOR  V"
        scrcode VERSION
        .res 40 - (* - title), $20
sysnames:
        scrcode " PAL"
        scrcode "NTSC"

.macro text row, col, str
        .byte row, col
        scrcode str
        .byte $FF
.endmacro

texts:
        text  2, PANEL, "A-W    PLAY EFFECT"
        text  3, PANEL, "CRSR   CHOOSE"
        text  4, PANEL, "SPACE  PLAY CHOSEN"
        text  5, PANEL, "STOP   STOP ALL"
        text  9, PANEL, "CHOSEN EFFECT"
        text 15, PANEL, "VOICE EFFECT    LEFT"
        text 24, 0, "JOUST64 DRIVER  50 HZ"
        .byte $FF

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrepeat
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrepeat

; ---------------------------------------------------------------------------

        .segment "BSS"

fx_count: .res 1                ; effects in the table
fx_tab:   .res MAX_FX*12        ; the table being edited (the driver reads it)
fx_names: .res MAX_FX*8         ; their names, PETSCII

frame:    .res 1                ; + 1 every video frame
ntsc_cnt: .res 1
sel:      .res 1                ; the chosen effect
rvs:      .res 1                ; $80: reverse text
li:       .res 1
cnt:      .res 2
dst:      .res 2
dg_h:     .res 1
dg_t:     .res 1
dg_o:     .res 1
