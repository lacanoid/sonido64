; ===========================================================================
; lineed.inc - the line editor of the text fields (docs/GUI.md, Typing
; text): a little of the C64's screen editor on one line of a buffer, so
; a name is changed without typing it all again. The program keeps its
; own drawing (the cursor's cell shown its own way), its accept and
; cancel keys and its filter of the characters allowed.
;
;   CRSR right / left  the cursor along the text (not past its end)
;   HOME               the cursor to the start
;   DEL                the character left of the cursor out, the rest
;                      closing up
;   a character        inserted at the cursor, the rest moved right
;                      (refused when the field is full); not typed over
;                      as on the C64's screen: our fields have no INST,
;                      so a fix is CRSR to the place, DEL, type
;
; State (BSS): le_len the text's length, le_pos the cursor (0..le_len),
; le_max the most le_len may be. With LE_FIXED (CHECKLIST) also le_min,
; the first place that may change (what is before it fixed), and
; le_tail, bytes after le_len that move along with it (the rest of a line
; after an answer); le_max then bounds le_len + le_tail.
; The buffer's address is kept in the code (le_rd, le_wr: no zero page,
; so the code must be in RAM); a program with one field only defines
; LE_BUF, its buffer, instead (le_init's A/Y then not used: smaller).
;
;   le_init   A/Y the buffer; the cursor at le_len (the program sets
;             le_len and le_max first; LE_FIXED: le_min, le_tail 0)
;   le_key    A a key: carry clear when it was one of the keys above but
;             a character (done; the program draws again), carry set
;             when not (A as it was)
;   le_type   A a character (the program's filter passed): typed at the
;             cursor (inserted); nothing when the field is full
; X and Y are changed. About 120 bytes of code
; (LE_FIXED about 30 more), 3 of variables (5).
; ===========================================================================

LE_KRIGHT = $1D
LE_KLEFT  = $9D
LE_KHOME  = $13
LE_KDEL   = $14

        .pushseg
        .segment "BSS"
le_pos:  .res 1
le_len:  .res 1
le_max:  .res 1
.ifdef LE_FIXED
le_min:  .res 1
le_tail: .res 1
.endif
        .popseg

.macro le_get                  ; A = the buffer's byte Y
  .ifdef LE_BUF
        lda LE_BUF,y
  .else
        jsr le_rd
  .endif
.endmacro
.macro le_put                   ; the buffer's byte Y = A
  .ifdef LE_BUF
        sta LE_BUF,y
  .else
        jsr le_wr
  .endif
.endmacro

le_init:
.ifndef LE_BUF
        sta le_rd+1
        sta le_wr+1
        sty le_rd+2
        sty le_wr+2
.endif
        lda le_len
        sta le_pos
.ifdef LE_FIXED
        lda #0
        sta le_min
        sta le_tail
.endif
        rts

le_key: ldx le_pos
        cmp #LE_KLEFT
        bne @r
.ifdef LE_FIXED
        cpx le_min
.else
        cpx #0
.endif
        beq @ok
        dec le_pos
@ok:    clc
        rts
@r:     cmp #LE_KRIGHT
        bne @h
        cpx le_len
        bcs @ok
        inx
        stx le_pos
        rts                     ; (carry clear)
@h:     cmp #LE_KHOME
        bne @d
.ifdef LE_FIXED
        lda le_min
.else
        lda #0
.endif
        sta le_pos
        bcs @ok
@d:     cmp #LE_KDEL
        bne @no
.ifdef LE_FIXED
        cpx le_min
.else
        txa
.endif
        beq @ok
        dec le_pos              ; the one before the cursor out
        dec le_len
.ifdef LE_FIXED
        jsr le_end
.endif
        ldy le_pos
:       cpy le_e
        bcs @ok
        iny
        le_get
        dey
        le_put
        iny
        bne :-
@no:    sec
        rts

.ifndef LE_BUF
; le_rd, le_wr: A = the buffer's byte Y, the buffer's byte Y = A
le_rd:  lda $FFFF,y
        rts
le_wr:  sta $FFFF,y
        rts
.endif

.ifdef LE_FIXED
; le_end: le_e = where the text and the tail end
le_end: lda le_len
        clc
        adc le_tail
        sta le_e
        rts
        .pushseg
        .segment "BSS"
le_e:   .res 1
        .popseg
.else
le_e = le_len
.endif

le_type:
        pha                     ; the rest moved on (and the tail)
.ifdef LE_FIXED
        jsr le_end
.endif
        ldy le_e
        cpy le_max
        bcs @full               ; full: refused
:       cpy le_pos
        beq :+
        dey
        le_get
        iny
        le_put
        dey
        bpl :-
:       pla
        le_put
        inc le_pos
        inc le_len
        rts
@full:  pla
        rts
