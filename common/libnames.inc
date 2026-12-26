; ===========================================================================
; libnames.inc - an instrument library's names (docs/SOUND.md, The file):
; since version 5 each as long as it is, bit 7 set on its last letter;
; before, 12 letters padded with spaces. A library of an older version is
; packed to the new form where it lies, so only that is met after loading.
; For MIDIPLAY, KLANG and ORGEL.
;
; The includer gives: ip, cp, lp (zero page), lib_n, m1 (2 bytes), m2,
; prod (2), putc (Y may be lost), and nm_ix: 32 bytes, where each 16th name
; begins (its low bytes, then the high ones)
; ===========================================================================
NM_LMAX = 16                    ; a name's letters, as the lists show them

; lib_names: (not with NM_INDEXED: names of the new form, nm_ix filled by the
; includer) the names at ip, A the file's version; ip past them, lp (the
; data's end) moved down with what follows them. Carry set: they do not fit
.ifndef NM_INDEXED
lib_names:
        sta m1
        lda ip                  ; cp: from, ip: to
        sta cp
        lda ip+1
        sta cp+1
        ldx #0
@n:     txa
        and #15
        bne :+
        jsr nm_ixy
        lda ip
        sta nm_ix,y
        lda ip+1
        sta nm_ix+16,y
:       lda m1
        cmp #5
        bcs @copy
        ldy #12                 ; 12 letters: all there?
        jsr @in
        bcc @bad
        ldy #12                 ; its last one that is not a space marked
:       dey                     ;  (none: one space)
        beq :+
        lda (cp),y
        cmp #' '
        beq :-
:       lda (cp),y
        ora #$80
        sta (cp),y
@copy:  ldy #0
:       lda (cp),y
        sta (ip),y
        iny
        cpy #33                 ; (no end: not a library)
        bcs @r
        cmp #$80
        bcc :-
        tya
        clc
        adc ip
        sta ip
        bcc :+
        inc ip+1
:       lda m1
        cmp #5
        bcs :+
        ldy #12
:       tya
        clc
        adc cp
        sta cp
        bcc :+
        inc cp+1
:       inx
        cpx lib_n
        bne @n
        ldy #0
        jsr @in
        bcc @bad
        lda ip                  ; what follows them, down to them
        pha
        lda ip+1
        pha
        ldy #0
@m:     lda cp
        cmp lp
        lda cp+1
        sbc lp+1
        bcs @md
        lda (cp),y
        sta (ip),y
        inc cp
        bne :+
        inc cp+1
:       inc ip
        bne @m
        inc ip+1
        bne @m
@md:    lda ip
        sta lp
        lda ip+1
        sta lp+1
        pla
        sta ip+1
        pla
        sta ip
        clc
@r:     rts
@bad:   sec
        rts
@in:    tya                     ; carry set: cp + Y <= lp
        clc
        adc cp
        sta prod
        lda cp+1
        adc #0
        sta prod+1
        lda lp
        cmp prod
        lda lp+1
        sbc prod+1
        rts

.endif
; nm_ixy: Y = X / 16 (A lost)
nm_ixy: txa
        lsr a
        lsr a
        lsr a
        lsr a
        tay
        rts

; nm_at: ip = instrument A's name
nm_at:  tax
        jsr nm_ixy
        lda nm_ix,y
        sta ip
        lda nm_ix+16,y
        sta ip+1
        txa
        and #15
        tax
        ldy #0
@n:     dex
        bmi @r
@c:     lda (ip),y
        inc ip
        bne :+
        inc ip+1
:       asl a
        bcc @c
        bcs @n
@r:     rts

; nm_show: instrument A's name with putc, Y cells wide (cut, or padded);
; nm_next: the name at ip (after nm_show: the next one), so
nm_show: sty m2
        jsr nm_at
        ldy m2
nm_next:
        sty m2
        lda #0
        sta m1                  ; (1: its end met)
@l:     lda #' '
        ldy m1
        bne @p
        jsr @get
@p:     jsr putc
        dec m2
        bne @l
@rest:  lda m1                  ; (cut: past the rest of it)
        bne @r
        tay
        jsr @get
        jmp @rest
@get:   lda (ip),y
        bpl :+
        inc m1
:       and #$7F
        inc ip
        bne :+
        inc ip+1
:       rts
@r:     rts
