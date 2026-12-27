; ===========================================================================
; vary.inc - trying variations (part of main.s; docs/SPEC.md, section 4)
;
;   V            random variation of the chosen effect
;   slots A-D    four per effect: SHIFT+1-4 store, CTRL+1-4 play,
;                C=+1-4 recall (and play)
;   I            the ideas page: the list shows ideas instead of effects;
;                SPACE plays one (with the chosen effect's voice), U uses
;                it (copies it into the effect), A adds it as a new effect,
;                DEL deletes it (made ones only), M makes ten more of the
;                kind K chooses
;
; The ideas list shares the list code: sel/isel, ltop/itop and
; fx_count/idea_n are pairs, indexed with X = lmode (0 effects, 1 ideas).
; ===========================================================================

IDEA_FIXED = 6
IDEA_MAX = 56                   ; the six fixed ones and 50 made (64 until
                                ;  0.58: room for the wheel)
NKINDS = 5                      ; short, tone, noise, near, any
SLOT_ROW = 21
SLOT_STORE_COL = 7
SLOT_RECALL_COL = 15
SLOT_A_COL = 24
CIA1_TA = $DC04

; ---------------------------------------------------------------------------
; Random numbers: a 16-bit xorshift (7, 9, 8)

rand:   lda rnd+1
        lsr a
        lda rnd
        ror a
        eor rnd+1
        sta rnd+1
        ror a
        eor rnd
        sta rnd
        eor rnd+1
        sta rnd+1
        rts

        .pushseg                ; (only at the start: INIT, main.s)
        .segment "INIT"
; rand_seed: from the clock and the raster line (never 0)
rand_seed:
        lda CIA1_TA
        eor $A2
        sta rnd
        lda VIC_RASTER
        ora #1
        sta rnd+1
        rts

        .popseg

; below: num = a random number 0 .. m_a-1 (m_a 16 bits, not 0); keeps X
below:  stx rx
        jsr rand
        lda rnd
        sta m_b
        lda rnd+1
        sta m_b+1
        jsr mul16
        lda m_r+2
        sta num
        lda m_r+3
        sta num+1
        ldx rx
        rts

; pm16: num = a random number -n .. n, n = A/X (lo/hi)
pm16:   sta pm_n
        stx pm_n+1
        asl a                   ; 2n + 1
        sta m_a
        txa
        rol a
        sta m_a+1
        inc m_a
        bne :+
        inc m_a+1
:       jsr below
        lda num
        sec
        sbc pm_n
        sta num
        lda num+1
        sbc pm_n+1
        sta num+1
        rts

; range8: A = a random number lo (A) .. hi (Y)
range8: sta r_lo
        tya
        sec
        sbc r_lo
        clc
        adc #1
        sta m_a
        lda #0
        adc #0
        sta m_a+1
        jsr below
        lda num
        clc
        adc r_lo
        rts

; pick: A = a random number 0 .. A-1
pick:   sta m_a
        lda #0
        sta m_a+1
        jsr below
        lda num
        rts

; chance: carry set with probability A/256
chance: sta r_lo
        jsr rand
        lda rnd+1
        cmp r_lo
        bcc :+
        clc
        rts
:       sec
        rts

; ---------------------------------------------------------------------------
; Changing a row at ptr by a random amount (random variation, near ideas)

; vpitch: the pitch +- A/X, kept within Y*256 .. $FFFF
vpitch: sty r_lo
        jsr pm16
        ldy #2
        lda (ptr),y
        clc
        adc num
        sta vt
        iny
        lda (ptr),y
        adc num+1
        sta vt+1
        lda num+1               ; overflow: carry without a borrow
        bmi @neg
        bcc @ok
        lda #$FF                ; above $FFFF
        sta vt
        sta vt+1
        bne @ok
@neg:   bcs @ok
        lda #0                  ; below 0
        sta vt+1
@ok:    lda vt+1
        cmp r_lo
        bcs :+
        lda r_lo                ; below the lowest
        sta vt+1
        lda #0
        sta vt
:       ldy #2
        lda vt
        sta (ptr),y
        iny
        lda vt+1
        sta (ptr),y
        rts

; vslide: the slide +- A/X (wraps, as the field does)
vslide: jsr pm16
        ldy #4
        lda (ptr),y
        clc
        adc num
        sta (ptr),y
        iny
        lda (ptr),y
        adc num+1
        sta (ptr),y
        rts

; vlen: the length +- max(1, length >> A), within 1-255
vlen:   tax
        ldy #6
        lda (ptr),y
:       lsr a
        dex
        bne :-
        cmp #0
        bne :+
        lda #1
:       ldx #0
        jsr pm16
        ldy #6
        lda (ptr),y
        clc
        adc num
        tax
        lda num+1
        adc #0                  ; the high byte of length + num
        bmi @low
        bne @high
        txa
        bne @set
@low:   lda #1
        bne @set
@high:  lda #255
        bne @set
        txa
@set:   sta (ptr),y
        rts

; vrel: the release +- A, within 0-15
vrel:   ldx #0
        jsr pm16
        ldy #8
        lda (ptr),y
        and #$0F
        clc
        adc num
        bpl :+
        lda #0
:       cmp #16
        bcc :+
        lda #15
:       sta r_lo
        lda (ptr),y
        and #$F0
        ora r_lo
        sta (ptr),y
        rts

; V: random variation: small changes to pitch, slide, length and release
k_vary: jsr sel_row
        lda #<$0C00
        ldx #>$0C00
        ldy #$01
        jsr vpitch
        lda #<$0300
        ldx #>$0300
        jsr vslide
        lda #2
        jsr vlen
        lda #1
        jsr vrel
        jmp changed

; ---------------------------------------------------------------------------
; Slots A-D

; slot_addr: X = slot 0-3 -> ptr2 = its 12 bytes for the chosen effect
; (slots + sel*48 + X*12); keeps X
slot_addr:
        lda sel
        sta ptr2
        lda #0
        sta ptr2+1
        asl ptr2                ; sel * 16
        rol ptr2+1
        asl ptr2
        rol ptr2+1
        asl ptr2
        rol ptr2+1
        asl ptr2
        rol ptr2+1
        lda ptr2                ; * 3 = sel * 48
        sta vt
        lda ptr2+1
        sta vt+1
        asl ptr2
        rol ptr2+1
        lda ptr2
        clc
        adc vt
        sta ptr2
        lda ptr2+1
        adc vt+1
        sta ptr2+1
        lda ptr2
        clc
        adc slot_off,x
        sta ptr2
        lda ptr2+1
        adc #0
        sta ptr2+1
        lda ptr2
        clc
        adc #<slots
        sta ptr2
        lda ptr2+1
        adc #>slots
        sta ptr2+1
        rts

; slot_has: X = slot; Z clear when it holds something
slot_has:
        ldy sel
        lda slot_used,y
        and slot_bit,x
        rts

; slot_store: X = slot: keep the chosen effect's bytes in it
slot_store:
        jsr slot_addr
        jsr fx_row
        ldy #11
:       lda (ptr),y
        sta (ptr2),y
        dey
        bpl :-
        ldy sel
        lda slot_used,y
        ora slot_bit,x
        sta slot_used,y
        lda #0
        sta arm
        jmp draw_slots

; slot_play: X = slot: play it (the chain as set)
slot_play:
        jsr slot_has
        beq slot_none
        jsr slot_addr
        lda chain
        sta pl_chain
        jmp play_scratch

; slot_recall: X = slot: it becomes the chosen effect's bytes
slot_recall:
        jsr slot_has
        beq slot_none
        jsr slot_addr
        jsr fx_row
        ldy #11
:       lda (ptr2),y
        sta (ptr),y
        dey
        bpl :-
        lda #0
        sta arm
        jmp changed

slot_none:
        lda #0
        sta arm
        jsr draw_slots
        lda #<txt_empty
        ldx #>txt_empty
        jmp msg

; slot_click: X = slot clicked: store, recall or play, as armed
slot_click:
        lda lmode               ; slots: effects only
        beq :+
        rts
:       lda arm
        cmp #1
        beq slot_store
        cmp #2
        beq slot_recall
        bne slot_play

slot_a: ldx #0
        beq slot_click
slot_b: ldx #1
        bne slot_click
slot_c: ldx #2
        bne slot_click
slot_d: ldx #3
        bne slot_click

; the STORE and RECALL buttons: the next slot clicked is stored / recalled
arm_store:
        lda #1
        bne :+
arm_recall:
        lda #2
:       ldx lmode               ; slots: effects only
        beq :+
        rts
:       cmp arm
        bne :+
        lda #0                  ; clicked again: not armed
:       sta arm
        jmp draw_slots

; slot_keys: A = a key; SHIFT/CTRL/C= + 1-4 act and do not come back
; here (they return to do_key's caller); any other key: rts
slot_keys:
        ldx lmode               ; slots: effects only
        bne @no
        ldx #11
:       cmp slot_keytab,x
        beq @f
        dex
        bpl :-
@no:    rts
@f:     pla
        pla
        txa
        and #3
        pha
        txa
        lsr a
        lsr a
        tay
        pla
        tax
        cpy #1
        bcc @st
        beq @pl
        jmp slot_recall
@st:    jmp slot_store
@pl:    jmp slot_play

; draw_slots: the colours of row 21: STORE / RECALL in COL_ON while armed;
; a slot grey when it holds something, cyan when it is the effect as it is
draw_slots:
        lda #COL_BTN
        ldx arm
        cpx #1
        bne :+
        lda #COL_ON
:       ldx #SLOT_STORE_COL
        ldy #7
        jsr recolour
        lda #COL_BTN
        ldx arm
        cpx #2
        bne :+
        lda #COL_ON
:       ldx #SLOT_RECALL_COL
        ldy #8
        jsr recolour
        ldx #3
@s:     jsr slot_has
        beq @empty
        jsr slot_addr
        jsr fx_row
        ldy #11
:       lda (ptr),y
        cmp (ptr2),y
        bne @full
        dey
        bpl :-
        lda #COL_SEL
        bne @c
@full:  lda #COL_BTN
        bne @c
@empty: lda #COL_PAPER
@c:     pha
        txa
        pha
        asl a
        asl a
        adc #SLOT_A_COL
        tax
        pla
        sta vt
        pla
        ldy #3
        jsr recolour
        ldx vt
        dex
        bpl @s
        rts

; recolour: colour A for Y cells of row 21 from column X
recolour:
        sta COLRAM+SLOT_ROW*40,x
        inx
        dey
        bne recolour
        rts

; ---------------------------------------------------------------------------
; Ideas

; idea_addr: A = idea -> ptr2 = its 12 bytes, ptr3 = its name
idea_addr:
        pha
        jsr mul12
        clc
        adc #<idea_tab
        sta ptr2
        txa
        adc #>idea_tab
        sta ptr2+1
        pla
        jsr mul8
        clc
        adc #<idea_names
        sta ptr3
        txa
        adc #>idea_names
        sta ptr3+1
        rts

; mul12 / mul8: A -> A/X = A * 12 / A * 8
mul12:  sta vt
        ldx #0
        stx vt+1
        asl a                   ; * 3
        rol vt+1
        adc vt
        bcc :+
        inc vt+1
:       ldx vt+1
        stx vt+1
        asl a                   ; * 4
        rol vt+1
        asl a
        rol vt+1
        ldx vt+1
        rts
mul8:   ldx #0
        stx vt+1
        asl a
        rol vt+1
        asl a
        rol vt+1
        asl a
        rol vt+1
        ldx vt+1
        rts

; ideas_init: the six ready-made ideas
ideas_init:
        ldx #IDEA_FIXED*12-1
:       lda fixed_rows,x
        sta idea_tab,x
        dex
        bpl :-
        ldx #IDEA_FIXED*8-1
:       lda fixed_names,x
        sta idea_names,x
        dex
        bpl :-
        lda #IDEA_FIXED
        sta idea_n
        rts

; I: the ideas page on / off
k_ideas:
        jsr hex_cancel
        lda lmode
        eor #1
        sta lmode
        jsr draw_buttons
        jmp draw_effect         ; the fields: the idea or the effect

; SPACE on the ideas page: play the idea (its chain within the ideas, as
; N sets); idea_play_v: a copy on voice A (0-2), no chain
idea_play:
        ldx chain
        jmp play_sel
idea_play_v:
        pha
        lda isel
        jsr idea_addr
        ldy #11
:       lda (ptr2),y
        sta ibuf,y
        dey
        bpl :-
        pla
        sta ibuf
        lda #<ibuf
        sta ptr2
        lda #>ibuf
        sta ptr2+1
        lda #0
        sta pl_chain
        jsr play_scratch
        lda isel                ; the voices show the idea's name
        sta scratch_of
        inc scratch_idea
        rts

; U: the idea's sound into the chosen effect (its voice and chain kept)
idea_use:
        lda isel
        jsr idea_addr
        jsr fx_row
        ldy #10
:       lda (ptr2),y
        sta (ptr),y
        dey
        bne :-
        jmp changed

; A: the idea as a new effect at the end of the list, opened for editing
idea_add:
        lda fx_count
        cmp #MAX_FX
        bcc :+
        lda #<txt_full
        ldx #>txt_full
        jmp msg
:       lda isel
        jsr idea_addr
        lda fx_count
        jsr row_addr
        ldy #10
:       lda (ptr2),y
        sta (ptr),y
        dey
        bpl :-
        ldy #11
        lda #$FF                ; no chain
        sta (ptr),y
        ldy #0                  ; the name: letters and digits, capitals
        ldx #0
@nm:    lda (ptr3),y
        cmp #'0'
        bcc @skip
        cmp #'Z'+1
        bcs @skip
        cmp #'9'+1
        bcc :+
        cmp #'A'
        bcc @skip
:       sta nbuf,x
        inx
@skip:  iny
        cpy #8
        bne @nm
        lda #' '
:       cpx #8
        beq :+
        sta nbuf,x
        inx
        bne :-
:       cpx #8                  ; made unique: 2, 3, ... after the name
        bcc :+                  ; (or in place of its last character)
        ldx #7
:       stx nlen
        lda #'2'
        sta nk
@uniq:  jsr name_used
        bcc @put
        ldx nlen
        lda nk
        sta nbuf,x
        inc nk
        jmp @uniq
@put:   lda fx_count
        jsr mul8
        clc
        adc #<fx_names
        sta ptr3
        txa
        adc #>fx_names
        sta ptr3+1
        ldy #7
:       lda nbuf,y
        sta (ptr3),y
        dey
        bpl :-
        ldx fx_count
        lda #0
        sta slot_used,x
        stx sel
        inc fx_count
        lda #0
        sta lmode
        jsr show_sel
        jsr draw_buttons
        jsr draw_status
        jsr changed
        lda #<txt_idea_added
        ldx #>txt_idea_added
        jmp msg

; name_used: carry set when nbuf is the name of an effect
name_used:
        lda #<fx_names
        sta ptr3
        lda #>fx_names
        sta ptr3+1
        ldx fx_count
        beq @no
@e:     ldy #7
:       lda (ptr3),y
        cmp nbuf,y
        bne @n
        dey
        bpl :-
        sec
        rts
@n:     lda ptr3
        clc
        adc #8
        sta ptr3
        bcc :+
        inc ptr3+1
:       dex
        bne @e
@no:    clc
        rts

; DEL: delete the idea (made ones only)
idea_del:
        lda isel
        cmp #IDEA_FIXED
        bcs :+
        lda #<txt_fixed
        ldx #>txt_fixed
        jmp msg
:       jsr idea_addr           ; move the ones after it down
        lda ptr2
        sta dst
        lda ptr2+1
        sta dst+1
        lda ptr2
        clc
        adc #12
        sta ptr
        lda ptr2+1
        adc #0
        sta ptr+1
        lda idea_n
        sec
        sbc isel
        sec
        sbc #1
        jsr mul12
        jsr copy_mem
        lda isel
        jsr idea_addr
        lda ptr3
        sta dst
        lda ptr3+1
        sta dst+1
        lda ptr3
        clc
        adc #8
        sta ptr
        lda ptr3+1
        adc #0
        sta ptr+1
        lda idea_n
        sec
        sbc isel
        sec
        sbc #1
        jsr mul8
        jsr copy_mem
        dec idea_n
        ldx #0                  ; chains: past it one less, to it none
        stx qi
@ch:    lda qi
        cmp idea_n
        bcs @chd
        jsr mul12
        clc
        adc #<(idea_tab+11)
        sta ptr
        txa
        adc #>(idea_tab+11)
        sta ptr+1
        ldy #0
        lda (ptr),y
        cmp #$FF
        beq @nx
        cmp isel
        bcc @nx
        beq @none
        sbc #1
        .byte $2C               ; (skips the lda)
@none:  lda #$FF
        sta (ptr),y
@nx:    inc qi
        bne @ch
@chd:   lda isel
        cmp idea_n
        bcc :+
        dec isel
:       ldx #1
        jsr show_sel_x
        jmp draw_effect

; CLEAR (SHIFT+CLR/HOME) on the ideas page: the made ideas go, the six
; ready-made ones are as at the start
idea_clear:
        jsr ideas_init
        lda #0
        sta isel
        sta itop
        jsr draw_effect
        lda #<txt_cleared
        ldx #>txt_cleared
        jmp msg

; K: the kind of ideas M makes
idea_kind:
        ldx kind
        inx
        cpx #NKINDS
        bcc :+
        ldx #0
:       stx kind
        jmp draw_list

; M: ten more ideas of the chosen kind; the first one plays
idea_more:
        lda idea_n
        cmp #IDEA_MAX
        bcc :+
        lda #<txt_noroom
        ldx #>txt_noroom
        jmp msg
:       sta isel
        lda #10
        sta mi
@m:     lda idea_n
        cmp #IDEA_MAX
        bcs @d
        jsr new_idea
        inc idea_n
        dec mi
        bne @m
@d:     ldx #1
        jsr show_sel_x
        jsr draw_list
        jmp idea_play

; new_idea: make idea idea_n (bytes and name), of the chosen kind
new_idea:
        jsr rand                ; (a little more random: the frame count)
        lda kind
        cmp #4
        bne :+
        lda #4                  ; any: short, short, tone or noise
        jsr pick
        cmp #1
        bcc :+
        sbc #1
:       sta nkind
        lda idea_n
        jsr idea_addr           ; ptr2: the new row, ptr3: its name
        lda ptr2
        sta ptr
        lda ptr2+1
        sta ptr+1
        jsr fx_row_ptr2         ; ptr2: the chosen effect
        lda nkind
        cmp #3
        bne @made
        ; near: the chosen effect, changed a step
        ldy #11
:       lda (ptr2),y
        sta (ptr),y
        dey
        bpl :-
        lda #<$1000
        ldx #>$1000
        ldy #$02
        jsr vpitch
        lda #<$0400
        ldx #>$0400
        jsr vslide
        lda #1
        jsr vlen
        lda #2
        jsr vrel
        lda #64                 ; a quarter of the time, another waveform
        jsr chance
        bcc :+
        lda #4
        jsr pick
        tax
        lda wave_bits,x
        ldy #1
        sta (ptr),y
:       ldy #1
        lda (ptr),y
        and #$40
        beq :+
        ldy #9
        lda (ptr),y
        and #$0F
        bne :+
        lda #8
        sta (ptr),y
:       lda #4                  ; names: the "near" group
        jmp @name

@made:  ldy #0                  ; the chosen effect's voice
        lda (ptr2),y
        sta (ptr),y
        lda nkind               ; the waveform
        cmp #2
        bne :+
        lda #$80                ; noise
        bne @w
:       cmp #1
        bne :+
        lda #3                  ; tone: triangle, saw, pulse
        jsr pick
        tax
        lda tone_waves,x
        bne @w
:       lda #4                  ; short: noise, noise, triangle, pulse
        jsr pick
        tax
        lda short_waves,x
@w:     ldy #1
        sta (ptr),y
        sta nwave
        ldy #2                  ; pitch: a whole high byte
        lda #0
        sta (ptr),y
        lda nwave
        bpl :+
        lda #$0C
        ldy #$70
        bne :++
:       lda #$06
        ldy #$40
:       jsr range8
        ldy #3
        sta (ptr),y
        sta nph
        ldx nkind               ; the length
        lda dur_lo,x
        ldy dur_hi,x
        jsr range8
        ldy #6
        sta (ptr),y
        sta ndur
        lda nwave               ; falling, mostly
        bpl :+
        lda #217                ; noise: 85%
        bne :++
:       lda #154                ; 60%
:       jsr chance
        ror ndir                ; bit 7: falling
        lda nph                 ; slide: $40 .. max($80, pitch / max(2, length))
        sta dv+1
        lda #0
        sta dv
        lda ndur
        cmp #2
        bcs :+
        lda #2
:       jsr div16
        lda dv+1
        bne :+
        lda dv
        cmp #$80
        bcs :+
        lda #$80
        sta dv
:       lda dv                  ; m_a = hi - $40 + 1
        sec
        sbc #$3F
        sta m_a
        lda dv+1
        sbc #0
        sta m_a+1
        jsr below
        lda num
        clc
        adc #$40
        sta num
        bcc :+
        inc num+1
:       bit ndir
        bpl :+
        lda #0                  ; falling: negative
        sec
        sbc num
        sta num
        lda #0
        sbc num+1
        sta num+1
:       ldy #4
        lda num
        sta (ptr),y
        iny
        lda num+1
        sta (ptr),y
        lda nkind               ; attack (high nibble), decay 0
        beq :+
        lda #5                  ; 0, 0, 0, 1, 2
        jsr pick
        sec
        sbc #2
        bcs :++
:       lda #0
:       asl a
        asl a
        asl a
        asl a
        ldy #7
        sta (ptr),y
        lda nkind               ; sustain F, release
        bne :+
        lda #0
        ldy #3
        bne :++
:       lda #1
        ldy #6
:       jsr range8
        ora #$F0
        ldy #8
        sta (ptr),y
        lda #0                  ; pulse width: for pulse only
        ldy nwave
        cpy #$40
        bne :+
        lda #2
        ldy #12
        jsr range8
:       ldy #9
        sta (ptr),y
        lda #0                  ; loop: some tones warble
        ldx nkind
        cpx #1
        bne :+
        lda #77                 ; 30%
        jsr chance
        lda #0
        bcc :+
        lda #2
        ldy #5
        jsr range8
:       ldy #10
        sta (ptr),y
        ldy #11
        lda #$FF
        sta (ptr),y
        lda nwave               ; names by waveform
        ldx #0
        cmp #$80
        beq :+
        inx
        cmp #$10
        beq :+
        inx
        cmp #$20
        beq :+
        inx
:       txa
@name:  tax                     ; group X: pick one of its names
        stx ngrp
        lda nm_count,x
        jsr pick
        ldx ngrp
        clc
        adc nm_first,x
        jsr mul8
        clc
        adc #<nm_tab
        sta ptr3
        txa
        adc #>nm_tab
        sta ptr3+1
        ldy #7
:       lda (ptr3),y
        sta nbuf,y
        dey
        bpl :-
        ldx #8                  ; its length
:       lda nbuf-1,x
        cmp #' '
        bne :+
        dex
        bne :-
:       stx nlen
        ; how many made ideas start with it: then " 2", " 3", ...
        lda #0
        sta nk
        lda #IDEA_FIXED
        sta mj
@cnt:   lda mj
        cmp idea_n
        bcs @cd
        jsr idea_name_ptr       ; ptr3 -> idea mj's name
        ldy nlen
        dey
:       lda (ptr3),y
        cmp nbuf,y
        bne :+
        dey
        bpl :-
        inc nk
:       inc mj
        bne @cnt
@cd:    lda nk
        beq @copy
        inc nk                  ; the number: nk + 1, 1 or 2 digits
        lda nk
        ldx #0
:       cmp #10
        bcc :+
        sbc #10
        inx
        bne :-
:       ora #'0'
        sta nd+1
        txa
        ora #'0'
        sta nd
        ldy #2                  ; digits: 2 if 10 or more
        cpx #0
        bne :+
        dey
:       sty ndig
        tya                     ; start at min(length, 7 - digits)
        eor #$FF
        sec
        adc #7
        cmp nlen
        bcc :+
        lda nlen
:       tax
        lda #' '
        sta nbuf,x
        inx
        lda ndig
        cmp #2
        bne :+
        lda nd
        sta nbuf,x
        inx
:       lda nd+1
        sta nbuf,x
@copy:  ldy #7                  ; the name -> the idea (ptr3)
        lda idea_n
        jsr idea_addr
:       lda nbuf,y
        sta (ptr3),y
        dey
        bpl :-
        rts

; idea_name_ptr: ptr3 -> the name of idea mj
idea_name_ptr:
        lda mj
        jsr mul8
        clc
        adc #<idea_names
        sta ptr3
        txa
        adc #>idea_names
        sta ptr3+1
        rts

; sel_row_ptr2: ptr2 -> the chosen effect's row (ptr kept)
fx_row_ptr2:
        lda ptr
        pha
        lda ptr+1
        pha
        jsr fx_row
        lda ptr
        sta ptr2
        lda ptr+1
        sta ptr2+1
        pla
        sta ptr+1
        pla
        sta ptr
        rts

; div16: dv = dv / A (16 / 8 bits)
div16:  sta dvs
        ldx #16
        lda #0
@l:     asl dv
        rol dv+1
        rol a
        bcs @s
        cmp dvs
        bcc @n
@s:     sbc dvs
        inc dv
@n:     dex
        bne @l
        rts

; idea_keys: A = a key on the ideas page: those act and do not come back
; here; any other key: rts
idea_keys:
        ldx #NIKEYS-1
:       cmp ikeys,x
        beq @f
        dex
        bpl :-
        rts
@f:     pla
        pla
        txa
        asl a
        tax
        lda iacts+1,x
        pha
        lda iacts,x
        pha
        rts

        .segment "RODATA"

ikeys:  .byte KEY_SPACE, 'U', 'A', KEY_DEL, 'M', 'K', KEY_CLR
NIKEYS = * - ikeys
iacts:  .word idea_play-1, idea_use-1, idea_add-1, idea_del-1, idea_more-1, idea_kind-1, idea_clear-1

slot_keytab:
        .byte '!', $22, '#', '$'        ; SHIFT+1-4: store
        .byte $90, $05, $1C, $9F        ; CTRL+1-4: play
        .byte $81, $95, $96, $97        ; C=+1-4: recall
slot_off: .byte 0, 12, 24, 36
slot_bit: .byte 1, 2, 4, 8

tone_waves:  .byte $10, $20, $40
short_waves: .byte $80, $80, $10, $40
dur_lo: .byte 1, 2, 2              ; short, tone, noise
dur_hi: .byte 5, 12, 20

; names of made ideas: noise, triangle, saw, pulse, near
nm_first: .byte 0, 8, 13, 17, 22
nm_count: .byte 8, 5, 4, 5, 5
nm_tab: .byte "PUFF    THUD    POP     CRACK   HISS    BURST   WHUMP   SPLAT   "
        .byte "BLIP    BOOP    PLINK   DROP    BLOOP   "
        .byte "ZAP     BUZZ    ZIP     TWANG   "
        .byte "BEEP    CORK    CHIRP   BLEEP   PIP     "
        .byte "NEARBY  COUSIN  TWIN    ECHO    SHADE   "

; the ready-made ideas (from the web editor)
fixed_rows:
        .byte 2,$80,$00,$30,$00,$FA, 3,$00,$F1,$00,$00,$FF  ; noise, quick downward sweep
        .byte 2,$80,$00,$60,$00,$F0, 1,$00,$F0,$00,$00,$FF  ; one frame of bright noise
        .byte 2,$80,$00,$18,$00,$FD, 4,$00,$F2,$00,$00,$FF  ; low noise, a little longer
        .byte 2,$10,$00,$10,$00,$08, 3,$00,$F1,$00,$00,$FF  ; triangle blip rising
        .byte 2,$40,$00,$28,$00,$F8, 3,$00,$F1,$08,$00,$FF  ; pulse sweeping down fast
        .byte 2,$80,$00,$40,$00,$F4, 2,$00,$F3,$00,$00,$FF  ; noise falling, short tail
fixed_names:
        .byte "SOFT POPCLICK   THUMP   BUBBLE  CORK    CRACKLE "

kind_names: fcode "SHORTTONE NOISENEAR ANY  "

txt_empty:   stext "THAT SLOT IS EMPTY"
txt_full:    stext "THE TABLE IS FULL"
txt_idea_added: stext "ADDED AT THE END OF THE LIST"
txt_fixed:   stext "A READY-MADE IDEA STAYS"
txt_cleared: stext "IDEAS CLEARED"
txt_noroom:  stext "NO ROOM FOR MORE IDEAS: DELETE SOME"

        .segment "CODE"
