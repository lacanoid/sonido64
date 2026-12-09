; ===========================================================================
; fields.inc - the 13 fields of an effect: read, change, show (part of main.s)
;
; A field's value is a 16-bit number (fv). Left/right add a small step,
; + and - a big one; the result is kept in the field's range (the slide is
; signed and stops at -$8000 / $7FFF). Waveform and re-gate are switches.
; ===========================================================================

F_VOICE  = 0
F_WAVE   = 1
F_PITCH  = 2
F_SLIDE  = 3
F_LENGTH = 4
F_PULSE  = 5
F_ATTACK = 6
F_DECAY  = 7
F_SUST   = 8
F_REL    = 9
F_LOOP   = 10
F_REGATE = 11
F_NEXT   = 12
NFIELDS  = 13
FIELD_TOP = 2                   ; screen row of the first field
FCOL     = 14                   ; label column
VCOL     = 22                   ; value column
RCOL     = 30                   ; readable value column

; value kinds
K_BYTE  = 0                     ; the byte
K_WORD  = 1                     ; two bytes, low first
K_HI    = 2                     ; high nibble
K_LO    = 3                     ; low nibble
K_LOOP  = 4                     ; bits 0-6
K_NEXT  = 5                     ; byte + 1: none = 0, effect n = n + 1
K_NONE  = 6                     ; switches

;                VOICE   WAVE   PITCH  SLIDE  LENGTH PULSE  ATT   DEC   SUST  REL   LOOP  REGATE NEXT
fld_kind:  .byte K_NEXT, K_NONE,K_WORD,K_WORD,K_BYTE,K_LO,  K_HI, K_LO, K_HI, K_LO, K_LOOP,K_NONE,K_NEXT
fld_byte:  .byte 0,      1,     2,     4,     6,     9,     7,    7,    8,    8,    10,   10,    11
fld_min:   .byte 0,      0,     0,     0,     1,     0,     0,    0,    0,    0,    0,    0,     0
fld_maxl:  .byte 3,      0,     $FF,   0,     255,   15,    15,   15,   15,   15,   127,  0,     0
fld_maxh:  .byte 0,      0,     $FF,   0,     0,     0,     0,    0,    0,    0,    0,    0,     0
fld_sml:   .byte 1,      0,     $10,   $08,   1,     1,     1,    1,    1,    1,    1,    0,     1
fld_bigl:  .byte 1,      0,     $00,   $80,   10,    4,     4,    4,    4,    4,    10,   0,     10
fld_bigh:  .byte 0,      0,     $01,   0,     0,     0,     0,    0,    0,    0,    0,    0,     0

wave_bits: .byte $10, $20, $40, $80

; get_field: X = field -> fv (ptr = the chosen effect's row)
get_field:
        jsr sel_row
        lda #0
        sta fv+1
        ldy fld_byte,x
        lda (ptr),y
        sta fv
        lda fld_kind,x
        cmp #K_WORD
        bne @n1
        iny
        lda (ptr),y
        sta fv+1
        rts
@n1:    cmp #K_HI
        bne @n2
        lda fv
        lsr a
        lsr a
        lsr a
        lsr a
        sta fv
        rts
@n2:    cmp #K_LO
        bne @n3
        lda fv
        and #$0F
        sta fv
        rts
@n3:    cmp #K_LOOP
        bne @n4
        lda fv
        and #$7F
        sta fv
        rts
@n4:    cmp #K_NEXT
        bne @r
        inc fv                  ; $FF (none) -> 0
@r:     rts

; set_field: X = field, nv -> the row (ptr set by get_field)
set_field:
        ldy fld_byte,x
        lda fld_kind,x
        cmp #K_BYTE
        bne @n1
        lda nv
        sta (ptr),y
        rts
@n1:    cmp #K_WORD
        bne @n2
        lda nv
        sta (ptr),y
        iny
        lda nv+1
        sta (ptr),y
        rts
@n2:    cmp #K_HI
        bne @n3
        lda nv
        asl a
        asl a
        asl a
        asl a
        sta pc_t
        lda (ptr),y
        and #$0F
        ora pc_t
        sta (ptr),y
        rts
@n3:    cmp #K_LO
        bne @n4
        lda (ptr),y
        and #$F0
        ora nv
        sta (ptr),y
        rts
@n4:    cmp #K_LOOP
        bne @n5
        lda (ptr),y
        and #$80
        ora nv
        sta (ptr),y
        rts
@n5:    lda nv                  ; K_NEXT
        sec
        sbc #1
        sta (ptr),y
        rts

; adjust: A = 0 small step up, 1 small down, 2 big up, 3 big down
adjust:
        sta adj
        ldx field
        cpx #F_WAVE
        bne :+
        jmp wave_step
:       cpx #F_REGATE
        bne :+
        jsr sel_row
        ldy #10
        lda (ptr),y
        eor #$80
        sta (ptr),y
        jmp changed
:       lda adj                 ; the step
        and #2
        bne @big
        lda fld_sml,x
        sta dl
        lda #0
        sta dl+1
        beq @sign
@big:   lda fld_bigl,x
        sta dl
        lda fld_bigh,x
        sta dl+1
@sign:  lda adj
        lsr a
        bcc @pos
        lda #0                  ; negative step
        sec
        sbc dl
        sta dl
        lda #0
        sbc dl+1
        sta dl+1
@pos:   jsr get_field
        clc
        lda fv
        adc dl
        sta nv
        lda fv+1
        adc dl+1
        sta nv+1
        php                     ; keep C and V of the add
        pla
        sta addp
        cpx #F_SLIDE
        bne @unsigned
        lda addp
        and #$40                ; V: signed overflow
        beq @set                ; signed: stop at the ends
        lda #$FF
        sta nv
        lda #$7F
        sta nv+1
        bit dl+1
        bpl @set
        lda #0
        sta nv
        lda #$80
        sta nv+1
        bne @set
@unsigned:
        lda fld_maxl,x          ; the top (next: the number of effects)
        sta mx
        lda fld_maxh,x
        sta mx+1
        cpx #F_NEXT
        bne :+
        ldy lmode               ; the effects, or the ideas
        lda fx_count,y
        sta mx
:       lsr addp                ; C of the add
        bit dl+1
        bmi @down
        bcs @max                ; past $FFFF
        lda mx+1                ; nv > top?
        cmp nv+1
        bcc @max
        bne @set
        lda mx
        cmp nv
        bcs @set
@max:   lda mx
        sta nv
        lda mx+1
        sta nv+1
        jmp @set
@down:  bcc @min                ; below 0
        lda nv+1
        bne @set
        lda nv
        cmp fld_min,x
        bcs @set
@min:   lda fld_min,x
        sta nv
        lda #0
        sta nv+1
@set:   jsr set_field
        jmp changed

; wave_step: the waveform field. Steps through triangle, saw, pulse, noise
; (a combination goes to triangle, or noise when stepping down).
wave_step:
        jsr sel_row
        ldy #1
        lda (ptr),y
        ldx #3
@f:     cmp wave_bits,x
        beq @found
        dex
        bpl @f
        ldx #0                  ; not a single waveform
        lda adj
        lsr a
        bcc @put
        ldx #3
        bne @put
@found: lda adj
        lsr a
        bcs @dn
        inx
        txa
        and #3
        tax
        jmp @put
@dn:    dex
        txa
        and #3
        tax
@put:   lda wave_bits,x
        ldy #1
        sta (ptr),y
        jmp changed

; wave_toggle: A = 0-3, switch triangle / saw / pulse / noise
wave_toggle:
        tax
        jsr sel_row
        ldy #1
        lda (ptr),y
        eor wave_bits,x
        sta (ptr),y
        jmp changed

; ---------------------------------------------------------------------------
; draw_fields: the 13 fields of the chosen effect, the current one marked

draw_fields:
        lda #0
        sta fi
@l:     lda fi
        clc
        adc #FIELD_TOP
        tax
        lda #FCOL
        jsr set_pos
        ldx #COL_PAPER
        lda fi
        cmp field
        bne :+
        ldx #COL_SEL
:       stx pcolor
        lda fi                  ; the label: 8 characters
        asl a
        asl a
        asl a
        tax
        ldy #8
@lb:    lda labels,x
        sty pc_y
        jsr put_char
        ldy pc_y
        inx
        dey
        bne @lb
        lda #COL_PAPER
        sta pcolor
        lda #40-VCOL
        jsr put_spaces
        lda #VCOL
        jsr at_col
        jsr @call
        inc fi
        lda fi
        cmp #NFIELDS
        bne @l
        jmp draw_hint
@call:  lda fi
        asl a
        tax
        lda draw_tab+1,x
        pha
        lda draw_tab,x
        pha
        jsr sel_row
        rts                     ; to draw_fN, which returns to the loop

draw_tab:
        .word df_voice-1, df_wave-1, df_pitch-1, df_slide-1, df_length-1
        .word df_pulse-1, df_attack-1, df_decay-1, df_sust-1, df_rel-1
        .word df_loop-1, df_regate-1, df_next-1

; each df_ starts with ptr = the row and the output at the value column

; voice: four radio buttons, "(o)1 ( )2 ( )3 ( )ANY" (byte 0: 0-2, or
; -1 = any voice)
df_voice:
        ldy #0
        lda (ptr),y
        sta pc_w
        ldx #0
@v:     lda #CH_RADIO
        cpx pc_w
        bne :+
        lda #CH_RADIO_ON
:       jsr put_char
        txa
        clc
        adc #CH_0+1             ; "1"-"3"
        jsr put_char
        jsr put_space
        inx
        cpx #3
        bne @v
        lda #CH_RADIO
        ldx pc_w
        bpl :+
        lda #CH_RADIO_ON
:       jsr put_char
        lda #<txt_any
        ldx #>txt_any
        jmp print_txt

; waveform: four check boxes, a box and a name each (4 columns)
df_wave:
        ldy #1
        lda (ptr),y
        sta pc_w
        ldx #0
@w:     lda pc_w
        and wave_bits,x
        beq :+
        lda #CH_BOX_ON
        bne :++
:       lda #CH_BOX
:       jsr put_char
        txa                     ; name x: 3 characters at x * 3
        sta pc_y
        asl a
        adc pc_y
        sta pc_y
        lda #3
        sta pc_n
@c:     ldy pc_y
        lda wave_names,y
        jsr put_char
        inc pc_y
        dec pc_n
        bne @c
        inx
        cpx #4
        bne @w
        rts

df_pitch:
        lda hex_on
        beq :+
        lda field               ; typing into this field?
        cmp #F_PITCH
        bne :+
        jmp draw_hexentry
:       ldy #3
        lda (ptr),y
        sta m_a+1
        jsr print_hex
        ldy #2
        lda (ptr),y
        sta m_a
        jsr print_hex
        lda #RCOL
        jsr at_col
        lda #<3849              ; Hz = value * 985248 / 2^24
        ldx #>3849
        jsr mul_hi
        ldx #5
        jsr print_u16w
        lda #<txt_hz
        ldx #>txt_hz
        jmp print_txt

df_slide:
        lda hex_on
        beq :+
        lda field
        cmp #F_SLIDE
        bne :+
        jmp draw_hexentry
:       ldy #5
        lda (ptr),y
        sta sgn
        sta m_a+1
        ldy #4
        lda (ptr),y
        sta m_a
        bit sgn
        bpl @p
        lda #0                  ; size of a negative slide
        sec
        sbc m_a
        sta m_a
        lda #0
        sbc m_a+1
        sta m_a+1
        lda #CH_MINUS
        bne @s
@p:     lda #CH_PLUS
@s:     jsr put_char
        lda m_a+1
        jsr print_hex
        lda m_a
        jsr print_hex
        lda #RCOL-2
        jsr at_col
        lda #<38486             ; tenths of Hz
        ldx #>38486
        jsr mul_hi
        jsr print_tenths
        lda #<txt_hz
        ldx #>txt_hz
        jmp print_txt

df_length:
        ldy #6
        lda (ptr),y
        jsr print_hex
        lda #RCOL
        jsr at_col
        ldy #6
        lda (ptr),y
        jmp print_ms

df_pulse:
        ldy #9
        lda (ptr),y
        and #$0F
        sta pc_w
        jsr print_hex1
        lda #RCOL
        jsr at_col
        ldy #1
        lda (ptr),y
        and #$40
        bne :+
        lda #<txt_dash          ; only with pulse
        ldx #>txt_dash
        jmp print_txt
:       ldx pc_w
        lda pw_pct,x
        jmp print_pct

df_attack:
        ldy #7
        lda (ptr),y
        lsr a
        lsr a
        lsr a
        lsr a
        pha
        jsr print_hex1
        pla
        ldx #<att_txt
        ldy #>att_txt
        jmp print_env

df_decay:
        ldy #7
        lda (ptr),y
        and #$0F
        pha
        jsr print_hex1
        pla
        ldx #<dr_txt
        ldy #>dr_txt
        jmp print_env

df_sust:
        ldy #8
        lda (ptr),y
        lsr a
        lsr a
        lsr a
        lsr a
        pha
        jsr print_hex1
        lda #RCOL
        jsr at_col
        pla
        tax
        lda sus_pct,x
        jmp print_pct

df_rel:
        ldy #8
        lda (ptr),y
        and #$0F
        pha
        jsr print_hex1
        pla
        ldx #<dr_txt
        ldy #>dr_txt
        jmp print_env

df_loop:
        ldy #10
        lda (ptr),y
        and #$7F
        sta pc_w
        jsr print_hex
        lda #RCOL
        jsr at_col
        lda pc_w
        bne :+
        lda #<txt_off
        ldx #>txt_off
        jmp print_txt
:       jmp print_ms

; re-gate: a check box
df_regate:
        ldy #10
        lda (ptr),y
        bmi :+
        lda #CH_BOX
        jmp put_char
:       lda #CH_BOX_ON
        jmp put_char

df_next:
        ldy #11
        lda (ptr),y
        sta pc_w
        jsr print_hex
        lda #RCOL-2
        jsr at_col
        lda pc_w
        cmp #$FF
        bne :+
        lda #<txt_none
        ldx #>txt_none
        jmp print_txt
:       ldy lmode
        cmp fx_count,y
        bcc :+
        lda #<txt_bad
        ldx #>txt_bad
        jmp print_txt
:       jsr print_dec3
        jsr put_space
        lda pc_w
        ldy lmode
        beq :+
        jmp print_iname
:       jmp print_name

; print_ms: A = frames, as "nnnnn MS" (20 ms a frame)
print_ms:
        sta m_a
        lda #0
        sta m_a+1
        lda #20
        sta m_b
        lda #0
        sta m_b+1
        jsr mul16
        lda m_r
        sta num
        lda m_r+1
        sta num+1
        ldx #5
        jsr print_u16w
        lda #<txt_ms
        ldx #>txt_ms
        jmp print_txt

; print_pct: A = percent, as "nnnnn %"
print_pct:
        sta num
        lda #0
        sta num+1
        ldx #5
        jsr print_u16w
        lda #<txt_pct
        ldx #>txt_pct
        jmp print_txt

; print_env: A = 0-15, X/Y = a table of 8-character texts; at RCOL
print_env:
        asl a
        asl a
        asl a
        clc
        stx ptr3
        adc ptr3
        sta ptr3
        tya
        adc #0
        sta ptr3+1
        lda #RCOL
        jsr at_col
        ldx #8
        jmp print_n

; print_txt: A/X -> screen codes ending with $FF
print_txt:
        sta ptr3
        stx ptr3+1
        ldy #0
@l:     lda (ptr3),y
        cmp #$FF
        beq @d
        sty pc_y
        jsr put_char
        ldy pc_y
        iny
        bne @l
@d:     rts

; draw_hexentry: the value being typed, in reverse
draw_hexentry:
        lda #COL_EDIT
        sta pcolor
        lda field
        cmp #F_SLIDE
        bne @d
        lda #CH_PLUS
        ldx hex_neg
        beq :+
        lda #CH_MINUS
:       jsr put_char
@d:     ldx #0
@l:     cpx hex_len
        bcs @blank
        lda hex_d,x
        jsr print_hex1
        jmp @n
@blank: lda #CH_UNDER
        jsr put_char
@n:     inx
        cpx #4
        bne @l
        lda #COL_PAPER
        sta pcolor
        rts

; draw_hint: what the keys do on this field (row 15)
draw_hint:
        ldx #FIELD_TOP+NFIELDS
        lda #FCOL
        jsr set_pos
        lda #40-FCOL
        jsr put_spaces
        lda #FCOL
        jsr at_col
        ldx #4                  ; 4: typing hex
        lda hex_on
        bne @p
        ldx #1
        lda field
        cmp #F_WAVE
        beq @p
        inx
        cmp #F_PITCH
        beq @p
        inx
        cmp #F_SLIDE
        beq @p
        rts
@p:     lda hint_lo-1,x
        pha
        lda hint_hi-1,x
        tax
        pla
        jmp print_txt

        .segment "RODATA"

labels: fcode "VOICE   "
        fcode "WAVE    "
        fcode "PITCH   "
        fcode "SLIDE   "
        fcode "LENGTH  "
        fcode "PULSE   "
        fcode "ATTACK  "
        fcode "DECAY   "
        fcode "SUSTAIN "
        fcode "RELEASE "
        fcode "LOOP    "
        fcode "REGATE  "
        fcode "NEXT    "
wave_names:
        fcode "TRISAWPULNOI"

.macro stext str
        fcode str
        .byte $FF
.endmacro
txt_hz:   stext " HZ"
txt_ms:   stext " MS"
txt_pct:  stext " %"
txt_dash: stext "    -"
txt_off:  stext "  OFF"
txt_none: stext "NONE"
txt_bad:  stext "?"

hint_lo: .byte <hint1, <hint2, <hint3, <hint4
hint_hi: .byte >hint1, >hint2, >hint3, >hint4
txt_any: stext "ANY"
hint1:  stext "1-4: TRI, SAW, PULSE, NOISE"
hint2:  stext "0-F TYPE HEX"
hint3:  stext "0-F TYPE HEX, - SIGN"
hint4:  stext "RETURN SET, DEL BACK"

; attack times; decay and release are 3 times as long
att_txt:
        fcode "    2 MS", "    8 MS", "   16 MS", "   24 MS"
        fcode "   38 MS", "   56 MS", "   68 MS", "   80 MS"
        fcode "  100 MS", "  250 MS", "  500 MS", "  800 MS"
        fcode "    1 S ", "    3 S ", "    5 S ", "    8 S "
dr_txt:
        fcode "    6 MS", "   24 MS", "   48 MS", "   72 MS"
        fcode "  114 MS", "  168 MS", "  204 MS", "  240 MS"
        fcode "  300 MS", "  750 MS", "  1.5 S ", "  2.4 S "
        fcode "    3 S ", "    9 S ", "   15 S ", "   24 S "
sus_pct: .byte 0, 7, 13, 20, 27, 33, 40, 47, 53, 60, 67, 73, 80, 87, 93, 100
pw_pct:  .byte 0, 6, 13, 19, 25, 31, 38, 44, 50, 56, 63, 69, 75, 81, 88, 94

        .segment "CODE"
