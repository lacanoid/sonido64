; ===========================================================================
; fdir.inc - a directory through the file API (docs/FILEAPI.md, step 3):
; f_dir's lines (xdos64's library at 1 MHz inside the call, else the stub,
; fstub.inc with FS_DIR) made one record, the same for every drive: a
; 1541/1571/1581 and their CBM partitions, sd2iec, CMD, the Ultimate's
; software IEC drive, VICE's host folder.
;
;   fdr_open   A = the name's length, X/Y its address ("$", "$:PAT*",
;              "$=P" a partition list), fdr_fcb+FC_DEV the drive: carry
;              and A the error (the file stays to be closed)
;   fdr_next   the next line as fdr_rec: carry clear; carry set, A = FE_EOF
;              at the listing's end, or the error
;   fdr_close  the file closed
;
; The record, fdr_rec (DE_N bytes):
;   DE_NAME   FDR_NMAX (16; Bench 26), the name without its quotes
;             (spaces after it); the header's: the disk's or the
;             directory's, its padding off
;   DE_TEXT   5, what follows the name: the type's letters ("PRG", "DIR",
;             a partition's "NAT"), the header's ID and DOS type ("ID 2A");
;             without "*" and "<"
;   DE_NLEN   the name's length (0-16)
;   DE_KIND   DEK_FILE 0, DEK_HEAD 1 (the first line), DEK_FREE 2
;             (no quotes: BLOCKS FREE; DE_BLK the blocks free, $FFFF: 16
;             MB or more)
;   DE_FLAG   DEF_LOCK ("<"), DEF_SPLAT ("*", not closed), DEF_SEP (a
;             separator, fakedir.inc's rule), DEF_DIR (to go into: DIR, a
;             CBM partition, a row of "$=P")
;   DE_TYPE   DET_DEL 0, SEQ, PRG, USR, REL, CBM, DIR 6, DET_OTHER 7,
;             DET_PART 8 (a row of "$=P")
;   DE_BLK    2, the blocks (a "$=P" row: the partition's number)
;   DE_LOFF, DE_LLEN  a separator's label: its start in DE_NAME and its
;             length (0: no label, the end of a fake folder)
;
; Needs f_call (fcall.inc, FC_DIR), fstub.inc's names (FS_NOCODE for the
; names alone). FDR_NOTYPE leaves DE_TYPE (0) and DEF_DIR out, 82 bytes
; (Bench and the choosers go by DE_TEXT). FDR_LFN the file's number (2); FDR_LMAX a line's bytes
; (40); fdr_line and fdr_rec in CHBSS with CH_SEGS (the chooser's), in BSS
; with FDR_BSS, else here.
; ===========================================================================

.ifndef FDR_NMAX
FDR_NMAX  = 16                  ; a name's bytes kept (Bench: 26, sd2iec's)
.endif
DE_NAME   = 0
DE_TEXT   = FDR_NMAX
DE_NLEN   = FDR_NMAX+5
DE_KIND   = FDR_NMAX+6
DE_FLAG   = FDR_NMAX+7
DE_TYPE   = FDR_NMAX+8
DE_BLK    = FDR_NMAX+9
DE_LOFF   = FDR_NMAX+11
DE_LLEN   = FDR_NMAX+12
DE_N      = FDR_NMAX+13
DEK_FILE  = 0
DEK_HEAD  = 1
DEK_FREE  = 2
DEF_LOCK  = $80
DEF_SPLAT = $40
DEF_SEP   = $20
DEF_DIR   = $10
DET_CBM   = 5
DET_DIR   = 6
DET_OTHER = 7
DET_PART  = 8
.ifndef FDR_LMAX
FDR_LMAX  = 40                  ; a line's bytes at most (a 1581's: 32)
.endif
.ifndef FDR_LFN
FDR_LFN   = 2
.endif

fdr_open:
        sta fdr_fcb+FC_NLEN
        stx fdr_fcb+FC_NAME
        sty fdr_fcb+FC_NAME+1
.ifndef FDR_NOTYPE
        stx @n+1                ; "$=": a partition list
        sty @n+2
        ldx #0
        cmp #2
        bcc :+
        ldy #1
@n:     lda $FFFF,y
        cmp #'='
        bne :+
        ldx #DET_PART
:       stx fdr_pt
.endif
        ldx #DEK_HEAD           ; the first line: the header
        stx fdr_hd
        ldy #FN_OPEN
        jsr fdr_call
        bcs @r
        lda #2                  ; the load address
        ldy #FN_READ
        bne fdr_rd
@r:     rts

; fdr_rd: f_call Y with fdr_fcb, the length A
fdr_rd: sta fdr_fcb+FC_LEN
        bne fdr_call
fdr_close:
        ldy #FN_CLOSE
fdr_call:
        lda #<fdr_fcb
        ldx #>fdr_fcb
        jmp f_call

fdr_next:
        lda #FDR_LMAX
        ldy #FN_DIR
        jsr fdr_rd
        bcc :+
        rts
:
        lda #0                  ; (cut at FDR_LMAX: a 0 after it)
        sta fdr_line,x
        ldx #DE_N-1             ; the record: spaces, then zeros
:       lda #0
        cpx #DE_NLEN
        bcs :+
        lda #' '
:       sta fdr_rec,x
        dex
        bpl :--
        lda fdr_hd
        sta fdr_rec+DE_KIND
        lsr fdr_hd
        lda fdr_line+2
        sta fdr_rec+DE_BLK
        lda fdr_line+3
        sta fdr_rec+DE_BLK+1
        ldy #3
@pre:   iny                     ; before the name
        lda fdr_line,y
        beq @free
        cmp #$22
        bne @pre
        ldx #0
@nm:    iny                     ; the name
        lda fdr_line,y
        beq @ne
        cmp #$22
        beq @nq
        cpx #FDR_NMAX
        bcs @nm
        sta fdr_rec+DE_NAME,x
        inx
        bne @nm
@nq:    iny
@ne:    lda fdr_rec+DE_KIND     ; the header's: its padding off
        beq @nl
:       dex
        bmi :+
        lda fdr_rec+DE_NAME,x
        cmp #' '
        beq :-
:       inx
@nl:    stx fdr_rec+DE_NLEN
        ldx #0
@af:    lda fdr_line,y          ; after it: the type ("*", "<": flags)
        beq @ty
        iny
        cmp #'*'
        bne :+
        lda #DEF_SPLAT
        bne @fl
:       cmp #'<'
        bne :+
        lda #DEF_LOCK
@fl:    ora fdr_rec+DE_FLAG
        sta fdr_rec+DE_FLAG
        bne @af
:       cpx #0                  ; (the spaces before it skipped)
        bne :+
        cmp #' '
        beq @af
:       cpx #5
        bcs @af
        sta fdr_rec+DE_TEXT,x
        inx
        bne @af
@free:  lda #DEK_FREE
        sta fdr_rec+DE_KIND
@ok:    clc
@r:     rts
@ty:    lda fdr_rec+DE_KIND
        bne @ok
.ifndef FDR_NOTYPE
        ldy fdr_pt              ; the type: "$=P"'s rows, else its letters
        bne @tk
        ldx #0
:       lda fdr_rec+DE_TEXT
        cmp fdr_types,x
        bne @tn
        lda fdr_rec+DE_TEXT+1
        cmp fdr_types+1,x
        bne @tn
        lda fdr_rec+DE_TEXT+2
        cmp fdr_types+2,x
        beq @tk
@tn:    inx
        inx
        inx
        iny
        cpy #DET_OTHER
        bcc :-
@tk:    sty fdr_rec+DE_TYPE
        cpy #DET_CBM
        bcc @sep
        cpy #DET_OTHER
        beq @sep
        lda #DEF_DIR
        ora fdr_rec+DE_FLAG
        sta fdr_rec+DE_FLAG
.endif
; a separator: the name starts and ends with two or more of one of - = *
; (fakedir.inc's rule); its label between the runs and the spaces
@sep:   ldy fdr_rec+DE_NLEN
        dey
        dey
        bmi @ok
        lda fdr_rec+DE_NAME,y
        ldx #2
:       cmp fdr_runs,x
        beq :+
        dex
        bpl :-
        bmi @ok
:       cmp fdr_rec+DE_NAME+1,y
        bne @ok
        cmp fdr_rec+DE_NAME
        bne @ok
        cmp fdr_rec+DE_NAME+1
        bne @ok
        sta fdr_c
        lda #DEF_SEP
        ora fdr_rec+DE_FLAG
        sta fdr_rec+DE_FLAG
        ldx #$FF
:       inx                     ; the label's first
        cpx fdr_rec+DE_NLEN
        bcs @ok              ; (none: DE_LLEN 0)
        jsr @strip
        beq :-
        stx fdr_rec+DE_LOFF
        ldx fdr_rec+DE_NLEN
:       dex                     ; its last
        jsr @strip
        beq :-
        inx
        txa
        sec
        sbc fdr_rec+DE_LOFF
        sta fdr_rec+DE_LLEN
        clc
        rts
@strip: lda fdr_rec+DE_NAME,x   ; Z set: the run's or a space
        cmp #' '
        beq :+
        cmp fdr_c
:       rts

.ifndef FDR_NOTYPE
fdr_types: .byte "DELSEQPRGUSRRELCBMDIR"
.endif
fdr_runs:  .byte "-=*"
fdr_fcb:   .byte 0, FDR_LFN, 0, 8, 0, 0, 0, 0, 0, 0, <fdr_line, >fdr_line
.ifndef FDR_NOTYPE
fdr_pt:    .byte 0              ; DET_PART: a partition list
.endif
fdr_c:     .byte 0              ; the separator's character
fdr_hd:    .byte 0              ; DEK_HEAD: the first line next

.ifdef CH_SEGS
        .pushseg
        .segment "CHBSS"
.elseif .defined(FDR_BSS)
        .pushseg
        .segment "BSS"
.endif
fdr_line:  .res FDR_LMAX+1      ; f_dir's line
fdr_rec:   .res DE_N            ; the record
.if .defined(CH_SEGS) .or .defined(FDR_BSS)
        .popseg
.endif
