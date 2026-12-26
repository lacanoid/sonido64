; ===========================================================================
; klang_bands.inc - the layers and the chain drawn as bands (0.22, part of
; klang.s, in HICODE; docs/KLANG.md, Bands)
;
; The user: "nice visual display of layered instruments as layers, one
; under another. nice display of chained instruments. possibility to
; change a layer (or chain part) voice/instrument/sound."
;
; The layers page: a band for each sound played at once, one under
; another (the sound itself, layer 1, layer 2); the chain page: its parts
; left to right (number, waveform; between them a link with the frames
; and the arrow), the steps' fields as bands below. Each band starts with
; a rule (the font's letters with a line on top, $40-$7F) and an edge in
; column 19 (CH_CORNER_TR, CH_EDGE_R: a bracket); while it sounds, the
; voice's number at its top in the voice's colour (the scopes' numbers)
; and its envelope as a meter below it; the chain's part playing lit in
; that colour (else grey).
;
; Picking (RETURN on a layer's or a step's sound, or a click on the
; chosen one): the list lights the sound, + - CRSR (SHIFT + -: 16) or a
; click in the list choose another, heard at once (a short note of the
; instrument, pv_play), RETURN keeps it, RUN/STOP puts the old one back.
; ===========================================================================

BD_STRIP = F_COL-1              ; the bands' strips: column 19
WV_COL   = 37                   ; a sound's waveform: columns 37-39
PV_FRAMES = 40                  ; the preview note: 0.8 s held
CH_RULE  = $60                  ; a blank with a line on top (CH_EDGE_T)

; bd_draw: the layers' or the chain's bands (page 1, 2; after
; draw_fields): each sound's waveform after its name, the sound itself's
; band (the layers) or the chain's parts, the rules, the strips
bd_draw:
        ldx fbase               ; the sounds' waveforms, after their names
@w:     lda f_dec,x
        cmp #D_LAY
        bne @nx
        stx bd_f
        jsr fld_ip
        ldx bd_f
        ldy f_off,x
        lda (ip),y
        pha
        lda f_row,x
        tax
        inx
        ldy #WV_COL
        jsr at
        pla
        jsr wv3
        ldx bd_f
@nx:    inx
        cpx fend
        bcc @w
        lda page
        cmp #2
        beq @chn
        ldx #L_ROW+1            ; the layers: the sound itself, first
        ldy #F_COL
        jsr at
        lda cur                 ; (its number is in the title above)
        ldy #NM_LMAX-1
        jsr put_nmy
        lda #CH_BLOCK
        jsr putc
        lda cur
        jsr wv3
        jmp @rule
@chn:   jsr tl_draw
@rule:  lda page                ; the rules: each band's first row, and
        asl a                   ;  the row after the last
        asl a
        tax
        ldy #4
@rr:    sty bd_f
        stx bd_i
        lda bd_rows-4,x
        tax
        ldy #F_COL
        jsr at
        ldy #F_W-1
@rc:    lda (dp),y              ; (a letter, a digit, a blank: the same
        cmp #$80                ;  with a line on top)
        bcc :+
        cmp #$C0
        bcs :+
        eor #$C0
        sta (dp),y
:       dey
        bpl @rc
        ldx bd_i
        inx
        ldy bd_f
        dey
        bne @rr
        lda pick                ; picking: the field in the editing colour
        beq :+
        ldx fsel
        lda f_row,x
        tax
        ldy #F_COL
        jsr at
        ldy #F_W-1
        lda #COL_EDIT
@pc:    sta (ep),y
        dey
        bpl @pc
:       jmp bd_strips

; the bands, a page each: their first rows, the row after the last; their
; heights (the strips)
bd_rows: .byte L_ROW+1, L_ROW+2, L_ROW+7, L_ROW+12     ; the layers
         .byte L_ROW+1, L_ROW+4, L_ROW+8, L_ROW+12     ; the chain
bd_lens: .byte 1, 5, 5, 0
         .byte 2, 4, 4, 0

; tl_draw: the chain's parts on rows 4-5, left to right: each its number
; (its waveform below), between them a link: a line, the frames (WT: when
; the wave table stops), the arrow. pc_col, pn: where they are, how many
tl_draw:
        jsr fld_ip              ; (its 6 bytes: wv3 moves ip)
        ldy #5
:       lda (ip),y
        sta tl_b,y
        dey
        bpl :-
        lda #0
        sta pn
        lda #F_COL
        sta tcol
        lda cur
@p:     sta bd_s
        ldx pn
        lda tcol
        sta pc_col,x
        tay
        ldx #L_ROW+2            ; its waveform
        jsr at
        lda bd_s
        jsr wv3
        ldx #L_ROW+1            ; its number
        ldy tcol
        jsr at
        lda bd_s
        jsr put3
        inc pn
        ldy pn                  ; the next step: bytes 0-1, then 3-4
        cpy #3
        bcs @r
        dey
        beq :+
        ldy #3
:       lda tl_b,y
        cmp lib_n
        bcs @r                  ; (none: the chain ends)
        pha
        lda #CH_HLINE           ; the link (a UI piece: not putc's)
        sty bd_t
        ldy #0
        sta (dp),y
        inc dp                  ; (row 4: no page crossed)
        ldy bd_t
        lda tl_b+1,y
        bne :+
        lda #'W'
        jsr putc
        lda #'T'
        jsr putc
        jmp @a
:       ldx #0
        stx dbi
        jsr d_num
        ldx #0
:       lda dbuf,x
        jsr putc
        inx
        cpx dbi
        bcc :-
@a:     lda #CH_CHAIN
        jsr putc
        lda dp
        sec
        sbc #<(SCREEN+(L_ROW+1)*40)
        sta tcol
        pla
        jmp @p
@r:     rts

; wv3: instrument A's waveform at dp, 3 cells: TRI SAW PUL NOI, or the
; letters of several (T S P N), or OFF; blanks for none (OFF, $FF)
wv3:    ldx #3
        stx bd_n                ; (the cells left)
        cmp lib_n
        bcs @bl
        jsr ins_ip
        ldy #I_WAVE
        lda (ip),y
        and #$F0
        beq @off
        ldx #3
:       cmp wv_bit,x
        beq @one
        dex
        bpl :-
        sta bd_t                ; several: their letters
        ldx #0
@l:     lda bd_t
        and wv_bit,x
        beq :+
        lda wv_let,x
        jsr @c
:       inx
        cpx #4
        bcc @l
        bcs @bl
@off:   ldx #txt_off-txt_waves  ; (OFF: after the names)
        bne @str
@one:   txa                     ; its name: x 3
        sta bd_t
        asl a
        adc bd_t
        tax
@str:   lda txt_waves,x
        jsr @c
        inx
        lda bd_n
        bne @str
        rts
@bl:    lda #CH_BLOCK
        jsr @c
        lda bd_n
        bne @bl
        rts
@c:     ldy bd_n                ; a cell, while there is room
        beq :+
        dec bd_n
        jmp putc
:       rts

; bd_tick: once a frame: the preview's note let go when due; on the
; layers' and the chain's pages the strips (and the parts) lit by the
; voices sounding them
bd_tick:
        lda pv_t
        beq :+
        dec pv_t
        bne :+
        lda pv_n
        jsr note_up
:       lda page
        bne bd_strips
        rts
bd_strips:
        jsr fld_ip              ; (the layers' sounds: bytes 0 and 4,
        ldy #0                  ;  their detunes: 1 and 5)
        jsr @s
        ldy #4
        jsr @s
        ldx #2
@b:     stx bd_b
        jsr bd_find             ; Y: the voice sounding it ($FF: none)
        sty bd_v
        lda #COL_BTN
        sta bd_c
        lda #0
        sta bd_lv
        tya
        bmi :++
        lda sc_lh,y             ; (the scopes' envelope)
        sta bd_lv
        cpy #3
        bcc :+
        tya
        sbc #3
        tay
:       lda v_lit_col,y
        sta bd_c
:       lda page                ; the band's rows
        asl a
        asl a
        adc bd_b
        tax
        lda bd_rows-4,x
        sta bd_r
        lda bd_lens-4,x
        sta bd_n
        lda #0
        sta bd_i
@row:   ldx bd_r
        ldy #BD_STRIP
        jsr at
        ldy #0
        lda bd_i
        bne @m
        ldx bd_v                ; the top: the voice's number, else a
        bmi @t0                 ;  corner (the band's edge)
        txa
        clc
        adc #'1'+$40            ; (with a line on top: $71)
        sta (dp),y
        lda bd_c
        jmp @col
@t0:    lda #CH_CORNER_TR
        sta (dp),y
        lda #COL_PAPER
        jmp @col
@m:     lda bd_n                ; the meter: lit up to the level, else
        sec                     ;  the edge
        sbc bd_i
        sbc #1                  ; (carry set: 0 at the bottom)
        lsr a                   ; (x 64: 0, 64, 128, 192)
        ror a
        ror a
        cmp bd_lv
        bcs @off
        lda #CH_BLOCK
        sta (dp),y
        lda bd_c
        jmp @col
@off:   lda #CH_EDGE_R
        sta (dp),y
        lda #COL_PAPER
@col:   sta (ep),y
        inc bd_r
        inc bd_i
        lda bd_i
        cmp bd_n
        bcc @row
        lda page                ; the chain's part: lit too
        cmp #2
        bne @nb
        ldx bd_b
        cpx pn
        bcs @nb
        ldy pc_col,x
        ldx #L_ROW+1
        jsr at
        ldy #2                  ; (3 cells, rows 4 and 5)
:       lda bd_c
        sta (ep),y
        tya
        clc
        adc #40
        tay
        lda bd_c
        sta (ep),y
        tya
        sec
        sbc #41
        tay
        bpl :-
@nb:    ldx bd_b
        dex
        bmi :+
        jmp @b
:       rts
@s:     tya                     ; (the layer's: 1 + Y / 4)
        lsr a
        lsr a
        tax
        lda (ip),y
        sta bd_s+1,x
        iny
        lda (ip),y
        sta bd_d+1,x
        rts

; bd_find: Y = a voice sounding band bd_b (held, or its envelope not yet
; at 0), $FF none. The layers: band 0 a note's own voice of the chosen
; instrument (cur), 1 and 2 a layer of such a note with that layer's
; sound (bd_s); the chain: a voice of cur that has taken bd_b steps
bd_find:
        ldy nvoices
@v:     dey
        bmi @r
        lda v_state,y
        cmp #1
        beq :+
        lda sc_lh,y
        beq @v
:       lda page
        cmp #2
        beq @ch
        ldx v_lay,y
        lda bd_b
        bne @lay
        txa                     ; the sound itself: a note's own voice
        bne @v
        lda v_hd,y
        cmp cur
        bne @v
@r:     rts
@lay:   txa                     ; a layer: of a note of cur ...
        beq @v
        lda v_hd-1,x
        cmp cur
        bne @v
        ldx bd_b                ; ... with this layer's sound
        lda v_hd,y
        cmp bd_s,x
        bne @v
        lda v_det,y             ;  and detune (two of the same sound)
        cmp bd_d,x
        bne @v
        rts
@ch:    lda v_hd,y              ; the chain: of cur, at this step
        cmp cur
        bne @v
        lda v_cs,y
        cmp bd_b
        bne @v
        rts

; pv_play: the chosen instrument heard at once (a change of a layer's or
; a step's sound): a note, the C above the octave's (Q), held PV_FRAMES
pv_play:
        lda pv_t
        beq :+
        lda pv_n
        jsr note_up
:       lda octave
        asl a
        sta pk_t
        asl a
        adc pk_t                ; (x 6)
        asl a                   ; (x 12)
        adc #24
        sta pv_n
        jsr note_down
        lda #PV_FRAMES
        sta pv_t
        rts

; ---- picking a layer's or a chain step's sound from the list

; k_pick: RETURN: on a layer's or a step's sound, picking starts
k_pick: jsr pk_start
        jmp loop

; pk_start: picking the chosen field's sound (a layer's, a step's; else
; nothing): its entry made if none, the old sound kept (STOP), the list
; lighting the sound
pk_start:
        lda page
        beq @r
        ldx fsel
        lda f_dec,x
        cmp #D_LAY
        bne @r
        jsr fld_ipw
        bcs @r                  ; (no room)
        ldx fsel
        ldy f_off,x
        lda (ip),y
        sta pk_old
        lda dirty
        sta pk_dirty
        inc pick
        jsr draw_ins
        lda #<txt_pick
        ldy #>txt_pick
        jmp msg
@r:     rts

; pk_key: a key while picking (A): + - CRSR the next or the one before
; (SHIFT + -: 16 on), RETURN keeps it, RUN/STOP the old one back; any
; other key ends picking (kept) and does what it does
pk_key: ldx #7
:       cmp pk_keys,x
        beq @mv
        dex
        bpl :-
        cmp #KEY_RETURN
        beq @ok
        cmp #KEY_STOP
        beq @undo
        pha
        jsr pk_end
        pla
        jmp kdisp
@mv:    txa
        and #3
        cmp #3                  ; (carry set: SHIFT + -, 16)
        lda #0
        rol a
        sta fbig
        txa
        lsr a
        lsr a
        sta fdir
        jsr change
        jmp loop
@undo:  lda #0
        sta pick
        jsr fld_ip
        ldx fsel
        ldy f_off,x
        lda pk_old
        sta (ip),y
        jsr chg_done
        lda pk_dirty
        sta dirty
        jsr draw_head
@ok:    jsr pk_end
        jmp loop
pk_keys: .byte '+', KEY_DOWN, KEY_RIGHT, KEY_SPLUS
         .byte '-', KEY_UP, KEY_LEFT, KEY_SMINUS

; pk_end: picking ends, the sound kept; the list lights cur again
pk_end: lda #0
        sta pick
        lda #<txt_help
        ldy #>txt_help
        jsr msg
        jmp draw_ins

; pk_click: a click while picking: not in the list or the banks' letters,
; picking ends (kept)
pk_click:
        lda pick
        beq @r
        lda mc_row
        cmp #L_ROW-1
        bcc pk_end
        cmp #L_ROW+L_ROWS
        bcs pk_end
        lda mc_col
        cmp #L_COL+L_W
        bcs pk_end
@r:     rts

; list_pick: instrument A clicked in the list: chosen; picking, the sound
list_pick:
        ldx pick
        bne :+
        sta cur
        inc redraw
        clc
        rts
:       pha
        jsr fld_ip
        ldx fsel
        ldy f_off,x
        pla
        sta (ip),y
        jsr pv_play
        jsr chg_done
        clc
        rts

; list_sel: lsel = the instrument the list lights: cur, or picking the
; sound picked (OFF: none, the list where it is)
list_sel:
        lda cur
        ldx pick
        beq @r
        jsr fld_ip
        ldx fsel
        ldy f_off,x
        lda (ip),y
@r:     sta lsel
        rts

; fld_click: a click on the fields' side (X the column, mc_row): the field
; on that row chosen; on a sound's name row its sound; on the chain's
; parts (row 4) that step's sound; the chosen sound clicked again: picking
fld_click:
        jsr fld_find
        bcc @r
        cpx fsel
        stx fsel
        bne @new
        jsr pk_start            ; (the chosen one again: picking)
        clc
        rts
@new:   inc redraw
        clc
@r:     rts
; fld_find: carry set: X the field there
fld_find:
        cpx #F_COL+F_W
        bcs @no
        lda mc_row
        ldy page
        cpy #2
        bne @f
        cmp #L_ROW+1
        bne @f
        ldx pn                  ; a part: which
@p:     dex
        beq @no                 ; (the sound itself: nothing)
        bmi @no
        lda mc_col
        sec
        sbc pc_col,x
        cmp #3
        bcs @p
        lda #NFIELDS+NLFIELDS   ; its step's sound: CHAIN 1, CHAIN 2
        dex
        beq :+
        adc #NCFIELDS/2         ; (carry clear)
:       tax
        bne @sel
@f:     ldx fbase
@r:     lda f_row,x
        cmp mc_row
        beq @sel
        clc                     ; the row below: a sound's name
        adc #1
        cmp mc_row
        bne :+
        lda f_dec,x
        cmp #D_LAY
        beq @sel
:       inx
        cpx fend
        bcc @r
@no:    clc
        rts
@sel:   sec
        rts
; wh_go: the wheel (A): over a field, that one chosen and a step up or down;
; else the sound before or after
wh_go:  ldx pick
        bne @list
        jsr mouse_cell
        ldx mc_col
        cpx #F_COL
        bcc @list
        jsr fld_find
        bcc @list
        stx fsel
        lda #0
        sta fbig
        lda wheel               ; (up: more)
        eor #$80
        asl a
        lda #0
        rol a
        sta fdir
        jmp change
@list:  lda wheel
        jmp wh_pick

        .segment "BSS"
pick:      .res 1               ; 1: picking a sound
pk_old:    .res 1               ;  the sound it had (STOP)
pk_dirty:  .res 1
lsel:      .res 1               ; the instrument the list lights
pv_n:      .res 1               ; the preview's note, frames left
pv_t:      .res 1
bd_b:      .res 1               ; (the bands: the band, its voice,
bd_v:      .res 1               ;  colour, level, row, rows, the row in
bd_c:      .res 1               ;  it; the field; scratch)
bd_lv:     .res 1
bd_r:      .res 1
bd_n:      .res 1
bd_i:      .res 1
bd_f:      .res 1
bd_t:      .res 1
bd_s:      .res 3               ; each band's sound, detune (the layers)
bd_d:      .res 3
tl_b:      .res 6               ; (tl_draw: the chain's bytes)
tcol:      .res 1
pn:        .res 1               ; the chain's parts shown, their columns
pc_col:    .res 3
        .segment "HICODE"
