; ===========================================================================
; piano.inc - pianos on the screen, with the C64's letters on their keys
; (docs/ORGEL.md, The picture), from KLANG 0.31's drawing (docs/KLANG.md,
; The piano's picture): one or two keyboards of 38 white keys, a cell each,
; in rows of the VIC's extended background colour mode between two raster
; splits. First used by ORGEL; KLANG, CARDS and MIDIPLAY have their own yet.
;
; A keyboard K (0, 1) shows the notes kb_base,K (a C) to + KB_NOTES-1:
;   kb_lw + KB_NOTES*K   the letter on each note's key (0 none, else 1 +
;                        its place in kb_i: the typing keys' order below)
;   kb_lit + KB_NOTES*K  each key lit: 0 no, 1 held, 2 held by the pedal
; and is drawn on the rows kb_row,K on: kb_mode,K 0 not shown, 1 low (3
; rows), 2 tall (6 rows).
;
;   kb_glyphs  the characters made at KB_CHARS (512 bytes the VIC sees, on
;              a 2 KB boundary); once, before kb_on
;   kb_draw    both keyboards whole, the paper around them
;   kb_cell    keyboard kb_k's column X drawn again
;   kb_show    the splits on (the raster IRQ: the program's IRQ jumps to
;              kb_split when it is not its own; kb_split ends at irq_x)
;   kb_hide    the splits off, the rows blank (a load, another page)
;   kb_hit     the key under the pointer: Y the keyboard, A the note's
;              place from kb_base; carry set: none
;
; The mode: the white key is the cell's background ($D021 white, or $D022
; to $D024: keyboard 0's colour, 1's, the pedal's), the black key its ink.
; A black key is 6 pixels over the line between two white keys: 4 in its
; white key's cell, 2 in the next. The letters: 5 x 5 on the white keys'
; fronts, 3 x 5 left out of the black ones.
;
; The program gives: SCREEN, COLRAM, VIC_CTRL1, VIC_RASTER, VIC_MEMSETUP,
; VIC_BG0, VIC_IMR, VIC_IRR, at (dp, ep the cell at row X, column Y), dp,
; ep (zero page), FONT_MEM ($D018 for the text), COL_INK, COL_PAPER,
; CH_BLOCK, mc_col, mc_row, px (the pointer), KB_CHARS, KB_TOP and KB_ROWS
; (the rows of the mode); the rows above and
; below it are blank (CH_BLOCK), all across; and 8 bytes of $FF at
; KB_SOLID (CH_BLOCK's place after KB_CHARS).
; ===========================================================================

KB_W     = 38                   ; white keys, from column KB_COL
KB_COL   = 1
KB_NOTES = 65                   ; C to the E five octaves above
KB_LINE  = 51+KB_TOP*8          ; the mode's first raster line
KB_ENDL  = KB_LINE+KB_ROWS*8    ; the line after it
.if THEME_IS_DARK
KB_WHITE = 15                   ; the white keys: light grey on the dark
.else
KB_WHITE = 1
.endif
KB_MEM   = <((SCREEN >> 6) | ((KB_CHARS >> 10) & $0E))
KG_BODY  = 0                    ; the characters: 0-2 the black keys' tops
KG_END   = 3                    ;  (at the right; both sides; the left),
KG_FRONT = 6                    ;  3-5 their ends, a white key's front,
KG_WHITE = 7                    ;  a white key's middle
KB_NWL = 20                     ; the letters: the white keys', the black's
KB_NBL = 14
KG_WL    = 8                    ;  the fronts with letters (KB_NWL)
KG_PAPER = CH_BLOCK & $3F       ;  beside the piano: all ink, where the
                                ;  text's blank cell (CH_BLOCK) looks for
                                ;  its character in this mode: a row of
                                ;  them is the same in both, so the splits
                                ;  come anywhere in it
KG_BL    = KG_PAPER+1           ;  the tops with letters: 0's, then 1's
        .assert KG_WL+KB_NWL <= KG_PAPER, error, "piano.inc: KG_PAPER taken"
        .assert KG_BL+2*KB_NBL <= 64, error, "piano.inc: 64 characters"

; g5, g3: a letter drawn in the source: five rows of 5 (or 3) pixels
.macro kg_row str, wid
        .local v
        v .set 0
        .repeat wid, i
          .if .strat(str, i) = $23
            v .set v | (1 << (wid-1-i))
          .endif
        .endrep
        .byte v
.endmacro
.macro g5 r1, r2, r3, r4, r5
        kg_row r1, 5
        kg_row r2, 5
        kg_row r3, 5
        kg_row r4, 5
        kg_row r5, 5
.endmacro
.macro g3 r1, r2, r3, r4, r5
        kg_row r1, 3
        kg_row r2, 3
        kg_row r3, 3
        kg_row r4, 3
        kg_row r5, 3
.endmacro

        .pushseg
        .segment "RODATA"
; the typing keys, in the layouts' order: Z S X D C V G B H N J M , L . ; /
; then Q 2 W 3 E R 5 T 6 Y 7 U I 9 O 0 P; each its letter's character: a
; white key's 0-19, a black key's 0-13
kb_i:   .byte 0, 0, 1, 1, 2, 3, 2, 4, 3, 5, 4, 6, 7, 5, 8, 6, 9
        .byte 10, 7, 11, 8, 12, 13, 9, 14, 10, 15, 11, 16, 17, 12, 18, 13, 19
kb_top:                         ; each column: 0 a black key at the right,
        .repeat KB_W, i         ;  1 one at both sides, 2 at the left
        .if (i .mod 7) = 0 || (i .mod 7) = 3
        .byte 0
        .elseif (i .mod 7) = 2 || (i .mod 7) = 6
        .byte 2
        .else
        .byte 1
        .endif
        .endrep
kb_semi:                        ; each column's white key, from kb_base
        .repeat KB_W, i
        .byte (i / 7)*12 + (i .mod 7)*2 - ((i .mod 7) / 3) + ((i .mod 7) / 6)
        .endrep
kb_white: .byte 0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6      ; a note's column
kb_kind:  .byte 0, 2, 4, 1, 0, 1, 2, 3, 4       ; the rows: low, tall
KK_BL = 0                       ;  the black keys' tops with their letters,
KK_B  = 1                       ;  without, their ends, white, the fronts
KK_E  = 2
KK_W  = 3
KK_F  = 4
kb_kf:  .byte 0, 0, 3           ; (kb_mode's first in kb_kind, its rows)
kb_kn:  .byte 0, 3, 6
kb_ecm: .byte $00, $40, $C0, 0, $00, $80, $C0, 0  ; the background: the
kb_ink: .byte 0, 6, 8, 0, 5, 8  ; keyboard's, its state's; a lit black key
kb_bgs: .byte 3, 13, 7          ; $D022-$D024: 0's (cyan), 1's (green), the
        .popseg                 ;  pedal's (yellow)

; kb_glyphs: the characters. Run once: with KB_ONCE its code and letters go
; into the segment ONCE (ORGEL: a place lent at the start)
.ifdef KB_ONCE
        .pushseg
        .segment "ONCE"
.else
        .pushseg
        .segment "RODATA"
.endif
kg_base: .byte $0F, $CF, $C1    ; the tops (each row of the character)
kg_ends: .byte $0F,$0F,$0F,$0F,$0F,$0F,$07,$01
        .byte $CF,$CF,$CF,$CF,$CF,$CF,$87,$01
        .byte $C1,$C1,$C1,$C1,$C1,$C1,$81,$01
kg_w:   g5 "#####","...#.","..#..",".#...","#####"      ; Z
        g5 "#...#",".#.#.","..#..",".#.#.","#...#"      ; X
        g5 ".####","#....","#....","#....",".####"      ; C
        g5 "#...#","#...#","#...#",".#.#.","..#.."      ; V
        g5 "####.","#...#","####.","#...#","####."      ; B
        g5 "#...#","##..#","#.#.#","#..##","#...#"      ; N
        g5 "#...#","##.##","#.#.#","#...#","#...#"      ; M
        g5 ".....",".....",".....","..#..",".#..."      ; ,
        g5 ".....",".....",".....",".##..",".##.."      ; .
        g5 "....#","...#.","..#..",".#...","#...."      ; /
        g5 ".###.","#...#","#.#.#","#..#.",".##.#"      ; Q
        g5 "#...#","#...#","#.#.#","##.##","#...#"      ; W
        g5 "#####","#....","####.","#....","#####"      ; E
        g5 "####.","#...#","####.","#..#.","#...#"      ; R
        g5 "#####","..#..","..#..","..#..","..#.."      ; T
        g5 "#...#",".#.#.","..#..","..#..","..#.."      ; Y
        g5 "#...#","#...#","#...#","#...#",".###."      ; U
        g5 ".###.","..#..","..#..","..#..",".###."      ; I
        g5 ".###.","#...#","#...#","#...#",".###."      ; O
        g5 "####.","#...#","####.","#....","#...."      ; P
        .assert * - kg_w = KB_NWL*5, error, "kg_w"
kg_b:   g3 "###","#..","###","..#","###"        ; S
        g3 "##.","#.#","#.#","#.#","##."        ; D
        g3 "###","#..","#.#","#.#","###"        ; G
        g3 "#.#","#.#","###","#.#","#.#"        ; H
        g3 "..#","..#","..#","#.#","###"        ; J
        g3 "#..","#..","#..","#..","###"        ; L
        g3 "...",".#.","...",".#.","#.."        ; ;
        g3 "##.","..#",".#.","#..","###"        ; 2
        g3 "##.","..#",".#.","..#","##."        ; 3
        g3 "###","#..","##.","..#","##."        ; 5
        g3 "#..","#..","###","#.#","###"        ; 6
        g3 "###","..#",".#.",".#.",".#."        ; 7
        g3 "###","#.#","###","..#","..#"        ; 9
        g3 "###","#.#","#.#","#.#","###"        ; 0
        .assert * - kg_b = KB_NBL*5, error, "kg_b"
.ifndef KB_ONCE
        .popseg
.endif
kb_glyphs:
        ldx #0
@t:     lda kg_base,x           ; 0-2: eight rows alike
        pha
        txa
        asl a
        asl a
        asl a
        tay
        pla
        jsr @fill
        inx
        cpx #3
        bne @t
        ldx #23                 ; 3-5
:       lda kg_ends,x
        sta KB_CHARS+KG_END*8,x
        dex
        bpl :-
        ldy #KG_FRONT*8         ; the front, the paper, the middle
        lda #$01
        jsr @fill
        lda #$FF
        ldy #7
:       sta KB_CHARS+KG_PAPER*8,y
        dey
        bpl :-
        ldy #KG_WHITE*8
        lda #$01
        jsr @fill
        lda #$FF
        sta KB_CHARS+KG_FRONT*8+7
        lda #<(KB_CHARS+KG_WL*8) ; the fronts with letters
        sta dp
        lda #>(KB_CHARS+KG_WL*8)
        sta dp+1
        ldx #0
@w:     ldy #0
        lda #$01
        sta (dp),y
:       iny
        lda kg_w,x
        asl a
        asl a
        ora #$01
        sta (dp),y
        inx
        cpy #5
        bne :-
        lda #$01
        iny
        sta (dp),y
        lda #$FF
        iny
        sta (dp),y
        jsr @next
        cpx #KB_NWL*5
        bne @w
        lda #<(KB_CHARS+KG_BL*8)
        sta dp
        lda #>(KB_CHARS+KG_BL*8)
        sta dp+1
        lda #0                  ; the tops with letters, both kinds
@b:     sta kb_t
        tay
        lda kg_base,y
        sta kb_wc
        ldx #0
@l:     ldy #0
        lda kb_wc
        sta (dp),y
:       iny
        lda kg_b,x
        eor #$FF
        and kb_wc
        sta (dp),y
        inx
        cpy #5
        bne :-
        lda kb_wc
        iny
        sta (dp),y
        iny
        sta (dp),y
        jsr @next
        cpx #KB_NBL*5
        bne @l
        lda kb_t
        eor #1
        bne @b
        rts
@next:  lda dp
        clc
        adc #8
        sta dp
        bcc :+
        inc dp+1
:       rts
@fill:  pha
        lda #8
        sta kb_c
        pla
:       sta KB_CHARS,y
        iny
        dec kb_c
        bne :-
        rts

.ifdef KB_ONCE
        .popseg
.endif

; kb_draw: the rows cleared, the keyboards shown drawn
kb_draw:
        jsr kb_fill
        lda #1
@k:     sta kb_k
        tax
        lda kb_mode,x
        beq @n
        ldx #KB_W-1
:       stx kb_c
        jsr kb_cell
        ldx kb_c
        dex
        bpl :-
@n:     lda kb_k
        eor #1
        beq @k
        rts

; kb_fill: the mode's rows blank (in both modes)
kb_fill:
        ldx #KB_TOP
@r:     ldy #0
        jsr at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        inx
        cpx #KB_TOP+KB_ROWS
        bne @r
        rts

; kb_cell: column X of keyboard kb_k
kb_cell:
        stx kb_c
        lda kb_top,x
        sta kb_y
        ldy kb_semi,x           ; the white key, the black one at its right
        lda kb_k
        beq :+
        tya
        clc
        adc #KB_NOTES
        tay
:       lda kb_k
        asl a
        asl a
        ora kb_lit,y
        tax
        lda kb_ecm,x
        sta kb_wc
        ldx kb_lw,y             ; its letter
        beq :+
        lda kb_i-1,x
        clc
        adc #<(KG_WL-KG_FRONT)
        tax
:       txa
        clc
        adc #KG_FRONT
        sta kb_wl
        ldx #0
        stx kb_bl
        lda kb_y
        cmp #2
        beq @bk                 ; (none)
        ldx kb_lw+1,y
        stx kb_bl
        ldx kb_lit+1,y
        lda kb_k
        beq :+
        inx
        inx
        inx
:       lda kb_lit+1,y
        beq :+
        lda #0                  ; lit: without the last one's side
        sta kb_y
:       lda kb_ink,x
        tax
@bk:    stx kb_bc
        ldy kb_k
        ldx kb_mode,y
        lda kb_kf,x
        sta kb_kp
        lda kb_kn,x
        sta kb_n
        lda kb_c
        clc
        adc #KB_COL
        pha
        ldx kb_row,y
        tay
        jsr at
        pla
@row:   ldx kb_kp
        inc kb_kp
        lda kb_bc
        ldy kb_kind,x
        beq @bl
        dey
        beq @b
        dey
        beq @e
        dey
        beq @w
        lda kb_wl               ; the front
        bne @wput
@w:     lda #KG_WHITE
@wput:  ldx #0
        beq @put
@bl:    ldx kb_bl               ; a letter on it
        beq @b
        ldy kb_i-1,x
        tya
        clc
        adc #KG_BL
        ldx kb_y
        beq @bc
        clc
        adc #KB_NBL
        bne @bc
@b:     lda kb_y
        jmp @bc
@e:     lda kb_y
        clc
        adc #KG_END
@bc:    ldx kb_bc
@put:   ora kb_wc
        ldy #0
        sta (dp),y
        txa
        sta (ep),y
        lda dp
        clc
        adc #40
        sta dp
        sta ep
        bcc :+
        inc dp+1
        inc ep+1
:       dec kb_n
        bne @row
        rts

; kb_note: the place A (0-KB_NOTES-1) -> X its column (a black key: the
; one at its left)
kb_note:
        ldx #0
:       cmp #12
        bcc :+
        sbc #12
        pha
        txa
        clc
        adc #7
        tax
        pla
        jmp :-
:       tay
        txa
        clc
        adc kb_white,y
        tax
        rts

kb_hit: lda mc_col
        sec
        sbc #KB_COL
        bcc @no
        cmp #KB_W
        bcs @no
        tax
        ldy #1                  ; the keyboard whose rows these are
@k:     lda mc_row
        sec
        sbc kb_row,y
        bcc @n
        stx kb_t
        ldx kb_mode,y
        cmp kb_kn,x
        bcs @nx
        adc kb_kf,x
        tax
        lda kb_kind,x
        sta kb_wl
        ldx kb_t
        lda kb_semi,x
        sta kb_y
        lda kb_wl               ; on the black keys' rows: a black key's
        cmp #KK_W               ;  four pixels at the right, two at the
        bcs @r                  ;  left?
        lda px
        and #7
        cmp #4
        lda kb_top,x
        bcc @l
        cmp #2
        beq @r
        inc kb_y
        bne @r
@l:     tax
        beq @r
        lda px
        and #7
        cmp #2
        bcs @r
        dec kb_y
@r:     lda kb_y
        clc
        rts
@nx:    ldx kb_t
@n:     dey
        bpl @k
@no:    sec
        rts

; kb_show: the colours, the splits on
kb_show:
        ldx #2
:       lda kb_bgs,x
        sta VIC_BG0+1,x
        dex
        bpl :-
        php
        sei
        lda #1
        sta kb_st
        lda #KB_LINE-7
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$3F
        sta VIC_CTRL1
        lda #1
        sta VIC_IRR
        sta VIC_IMR
        sta kb_on
        plp
        rts

; kb_hide: the splits off, the rows blank text
kb_hide:
        php
        sei
        lda #0
        sta kb_on
        sta VIC_IMR
        lda #$0F
        sta VIC_IRR
        lda VIC_CTRL1
        and #$3F
        sta VIC_CTRL1
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        plp
        jmp kb_fill

; kb_split: (the raster IRQ) into the mode in the blank row above it, back
; into the text's in the blank row below: no line to hit
kb_split:
        lda #1
        sta VIC_IRR
        lda kb_st
        lsr a
        bne @end
        inc kb_st
        lda #KB_ENDL+1
        sta VIC_RASTER
        lda #KB_MEM
        sta VIC_MEMSETUP
        lda VIC_CTRL1
        and #$7F
        ora #$40
        sta VIC_CTRL1
        lda #KB_WHITE
        sta VIC_BG0
        jmp irq_x
@end:   lda #1
        sta kb_st
        lda #KB_LINE-7
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$3F
        sta VIC_CTRL1
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        jmp irq_x
KB_SOLID = KB_CHARS+CH_BLOCK*8  ; (between the two writes: the text's mode
                                ;  with these characters: 8 x $FF there)

        .pushseg
        .segment "BSS"
kb_base: .res 2                 ; each keyboard's first note
kb_row:  .res 2                 ;  first row on the screen
kb_mode: .res 2
.ifdef KB_LSEG                  ; (HARMONIX)
        .segment "BSS3"
.endif
kb_lw:   .res KB_NOTES*2+1      ; (one more: column 37's black key, none)
kb_lit:  .res KB_NOTES*2+1
        .segment "BSS"
kb_on:   .res 1
kb_st:   .res 1                 ; the next split: 1 into, 2 out of the mode
kb_k:    .res 1
kb_c:    .res 1
kb_y:    .res 1
kb_t:    .res 1
kb_n:    .res 1
kb_kp:   .res 1
kb_wc:   .res 1
kb_wl:   .res 1
kb_bc:   .res 1
kb_bl:   .res 1
        .popseg
