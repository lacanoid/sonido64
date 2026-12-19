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
;
; With LE_CLIP = 1 (the program includes clip.inc before, docs/CLIPBOARD.md):
;   C= V               the clipboard's text pasted at the cursor, its first
;                      line: put in the keyboard's buffer 10 at a time, so
;                      the program's own loop takes them as typed, through
;                      its filter; at each key after, while NDX is 0, the
;                      next 10 (the field full, a control character or the
;                      end: done). le_init stops a paste.
;                      LE_CLIP = 2: the first 10 alone (KLING's names
;                      of 8): about 40 bytes less.
;
; X and Y are changed. About 120 bytes of code
; (LE_FIXED about 30 more, LE_CLIP about 75 and clip.inc's get), 3 of
; variables (5; LE_CLIP 3 more).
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
.ifdef LE_CLIP
  .if LE_CLIP <> 2
le_cgo:  .res 1                 ; a paste going on: not 0
le_coff: .res 2                 ; where in the text the next 10 come from
  .endif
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
.if .defined(LE_FIXED) .or .defined(LE_CLIP)
        lda #0                  ; (LE_CLIP 2: not needed, 2 bytes)
.endif
.ifdef LE_FIXED
        sta le_min
        sta le_tail
.endif
.ifdef LE_CLIP
  .if LE_CLIP <> 2
        sta le_cgo
  .endif
.endif
        rts

.ifdef LE_CLIP
LE_KPASTE = $BE                 ; C= V
  .if LE_CLIP = 2
; le_fill: a paste's keys, its first 10 at most (LE_CLIP = 2: fields of
; up to 10, KLING's names), into the keyboard's buffer (clip.inc's
; clip_g0: CLIP_GET0 = 1)
le_fill:
        lda #10
        jsr clip_g0
  .else
; le_fill: the next keys of a paste, up to 10, into the keyboard's buffer
; (when it is empty); A kept
le_fill:
        pha
        lda le_cgo
        beq @x
        lda NDX
        bne @x
    .ifdef LE_FIXED
        jsr le_end
    .endif
        lda le_e
        cmp le_max
        bcs @stop               ; the field full: done
        lda le_coff
        sta cb_off
        lda le_coff+1
        sta cb_off+1
        lda #10
        sta cb_max
        lda #0
        sta cb_max+1
  .endif
        lda #'T'
        ldx #<KEYD
        ldy #>KEYD
        jsr clip_get
        bcs @stop               ; no text
        ldx #0
:       cpx cb_len
        beq @n
        lda KEYD,x
        and #$7F                ; a control character: the line's end
        cmp #$20
        bcc @end
        inx
        bne :-
@end:
  .if LE_CLIP = 2
@n:     stx NDX
@stop:  rts
  .else
        lda #0                  ; done after these
        sta le_cgo
@n:     stx NDX
        txa
        clc
        adc le_coff
        sta le_coff
        bcc :+
        inc le_coff+1
:       cpx #10                 ; fewer: the end
        beq @x
@stop:  lda #0
        sta le_cgo
@x:     pla
        rts
  .endif
.endif

le_key:
.ifdef LE_CLIP
        cmp #LE_KPASTE
        bne :+
  .if LE_CLIP = 2
        jsr le_fill
  .else
        lda #0
        sta NDX                 ; (anything typed before: dropped)
        sta le_coff
        sta le_coff+1
        lda #1
        sta le_cgo
        jsr le_fill
  .endif
        clc
        rts
:
  .if LE_CLIP <> 2
        jsr le_fill
  .endif
.endif
        ldx le_pos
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
