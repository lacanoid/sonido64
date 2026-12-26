; chordname.inc: the name of the notes held (CARDS, ORGEL, MIDIPLAY)
;
;       jsr crd_clear            none
;       lda NOTE : jsr crd_add   a MIDI note, for each held (X, Y kept)
;       jsr crd_find             C clear: crd_root (0-11, C 0) and crd_type (its
;                               place in crd_types), A = crd_n, the different
;                               notes; C set: no chord of ours
;
; The bass is the lowest note. It is tried as the root first, so C E G A
; is C6 over C and Am7 over A; then the notes above it. crd_bass (0-11) is not
; crd_root: an inversion, "C/E". The octaves and the doublings do not count.
; The names: crd_txt_lo, crd_txt_hi by type, 0 at the end, to follow the root's.
;
; The code goes into the segment in use; its variables into BSS, the tables
; into RODATA; with CRD_OV defined (MIDIPLAY) into VISOV. With
; CRD_UPPER the names for a font without small letters (MIN7, MAJ7), as
; ASCII. About 220 bytes of code and tables.

        .pushseg
        .segment "BSS"
crd_low:  .res 1                 ; the lowest note
crd_bass: .res 1                 ;  within the octave
crd_root: .res 1
crd_type: .res 1
crd_n:    .res 1
crd_m:    .res 2                 ; the notes, a bit each from crd_root (bit 0)
crd_x:    .res 1
crd_t:    .res 1

        .popseg
crd_clear:
        lda #0
        sta crd_m
        sta crd_m+1
        sta crd_n
        lda #$FF
        sta crd_low
        rts

crd_add: stx crd_x
        cmp crd_low
        bcs :+
        sta crd_low
:       jsr crd_mod
        tax
        cpx #8
        bcs :+
        lda crd_bit,x
        ora crd_m
        sta crd_m
        bne :++
:       lda crd_bit-8,x
        ora crd_m+1
        sta crd_m+1
:       ldx crd_x
        rts

crd_mod: cmp #12                 ; A within its octave
        bcc :+
        sbc #12
        bcs crd_mod              ; (always)
:       rts

crd_find:
        lda crd_low
        jsr crd_mod
        sta crd_bass
        sta crd_t
        lda #0
        sta crd_root
        ldx #12                 ; counted
:       lsr crd_m+1              ; (turned once round: as it was)
        ror crd_m
        bcc :+
        inc crd_n
        lda crd_m+1
        ora #$08
        sta crd_m+1
:       dex
        bne :--
:       lda crd_t                ; the bass to bit 0
        beq @try
        jsr crd_turn
        dec crd_t
        jmp :-
@try:   lda crd_bass
        sta crd_root
        lda #12
        sta crd_t
@root:  lda crd_m                ; a root is a note held
        lsr a
        bcc @next
        ldx #CRD_TYPES-1
:       lda crd_m
        cmp crd_lo,x
        bne :+
        lda crd_m+1
        cmp crd_hi,x
        beq @found
:       dex
        bpl :--
@next:  jsr crd_turn
        inc crd_root
        lda crd_root
        jsr crd_mod
        sta crd_root
        dec crd_t
        bne @root
        lda crd_n
        sec
        rts
@found: stx crd_type
        lda crd_n
        clc
        rts

crd_turn:                        ; the notes a semitone down, round
        lsr crd_m+1
        ror crd_m
        bcc :+
        lda crd_m+1
        ora #$08
        sta crd_m+1
:       rts

        .pushseg
.ifdef CRD_OV
        .segment "VISOV"
.else
        .segment "RODATA"
.endif
crd_bit: .byte 1, 2, 4, 8, 16, 32, 64, 128
; the types: the semitones from the root
CRD_MAJ  = 0
CRD_MIN  = 1
CRD_DIM  = 2
CRD_AUG  = 3
        ;     maj  m    dim  aug  sus4 sus2 7    maj7
        ;     m7   m7b5 dim7 6    m6   mmaj 7    add9 7sus4
crd_lo:  .byte $91, $89, $49, $11, $A1, $85, $91, $91
        .byte $89, $49, $49, $91, $89, $89, $11, $95, $A1
CRD_TYPES = * - crd_lo
crd_hi:  .byte $00, $00, $00, $01, $00, $00, $04, $08
        .byte $04, $04, $02, $02, $02, $08, $04, $00, $04
        .define CRDT crd_t0, crd_t1, crd_t2, crd_t3, crd_t4, crd_t5, crd_t6, crd_t7, crd_t8, crd_t9, crd_t10, crd_t11, crd_t12, crd_t13, crd_t14, crd_t15, crd_t16
crd_txt_lo: .lobytes CRDT
crd_txt_hi: .hibytes CRDT
        .assert * - crd_txt_hi = CRD_TYPES, error, "chordname: a name for each type"
.ifdef CRD_UPPER
crd_t1:  .byte "MIN"
crd_t0:  .byte 0
crd_t2:  .byte "DIM", 0
crd_t3:  .byte "AUG", 0
crd_t4:  .byte "SUS4", 0
crd_t5:  .byte "SUS2", 0
crd_t14:
crd_t6:  .byte "7", 0
crd_t7:  .byte "MAJ7", 0
crd_t8:  .byte "MIN7", 0
crd_t9:  .byte "MIN7B5", 0
crd_t10: .byte "DIM7", 0
crd_t11: .byte "6", 0
crd_t12: .byte "MIN6", 0
crd_t13: .byte "MINMAJ7", 0
crd_t15: .byte "ADD9", 0
crd_t16: .byte "7SUS4", 0
.else
crd_t1:  fcode "m"
crd_t0:  .byte 0
crd_t2:  fcode "dim"
        .byte 0
crd_t3:  fcode "aug"
        .byte 0
crd_t4:  fcode "sus4"
        .byte 0
crd_t5:  fcode "sus2"
        .byte 0
crd_t14:                         ; (without its fifth)
crd_t6:  fcode "7"
        .byte 0
crd_t7:  fcode "maj7"
        .byte 0
crd_t8:  fcode "m7"
        .byte 0
crd_t9:  fcode "m7b5"
        .byte 0
crd_t10: fcode "dim7"
        .byte 0
crd_t11: fcode "6"
        .byte 0
crd_t12: fcode "m6"
        .byte 0
crd_t13: fcode "m(maj7)"
        .byte 0
crd_t15: fcode "add9"
        .byte 0
crd_t16: fcode "7sus4"
        .byte 0
.endif
        .popseg
