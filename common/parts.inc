; ===========================================================================
; parts.inc - partitions on CMD-style drives: CMD HD, FD, RAMLink, sd2iec,
; the Ultimate's software IEC drive (firmware 3.15a and later). The DOS
; side only, shared (Bench; the installer later): the commands and the
; answers; the program sends them on its own channel 15 (docs/PARTITIONS.md)
;
; Before including: PT_ANS = the buffer the drive's answer is read into
; (channel 15, its bytes as sent), PT_ZP = a zero page pointer (2 bytes).
;
;   pt_gp, PT_GPN     "G-P": the current partition's 31 bytes (CMD's
;                     layout: 0 the type, 1-7 native ... 2 its number,
;                     3-18 its name padded with $A0)
;   pt_dirp, PT_DIRN  "$=P": the partitions listed as a directory (each
;                     its number in the blocks column, its name in quotes)
;   pt_cpstr          A = a partition: "CPn" (n in digits) built; A = its
;                     length, X/Y -> it (answer 02,PARTITION SELECTED; a
;                     bad one 77)
;   pt_gpok           A = the answer's length: carry clear when it is
;                     G-P's (a type 1-$2F first, not a "31,SYNTAX ERROR"
;                     of a drive without partitions); A = its number
;   pt_gpnm           G-P's name to (PT_ZP), NAMEW_PT bytes, 0 after it
; ===========================================================================

NAMEW_PT = 16

pt_gp:   .byte "G-P"
PT_GPN = * - pt_gp
pt_dirp: .byte "$=P"
PT_DIRN = * - pt_dirp

pt_cpstr:
        sta pt_v
        lda #'C'
        sta pt_cbuf
        lda #'P'
        sta pt_cbuf+1
        ldy #2
        ldx #0
@d:     lda #'0'
        sta pt_c
        lda pt_v
@s:     cmp pt_dec,x
        bcc @o
        sbc pt_dec,x
        inc pt_c
        bne @s                  ; (always)
@o:     sta pt_v
        lda pt_c
        cpy #2                  ; a leading 0 left out (not the last)
        bne @p
        cmp #'0'
        bne @p
        cpx #2
        bne @n
@p:     sta pt_cbuf,y
        iny
@n:     inx
        cpx #3
        bne @d
        tya
        ldx #<pt_cbuf
        ldy #>pt_cbuf
        rts
pt_dec: .byte 100, 10, 1

pt_gpok:
        cmp #3
        bcc @no
        lda PT_ANS
        beq @no                 ; (0: no partition there)
        cmp #'0'
        bcs @no
        lda PT_ANS+2
        clc
        rts
@no:    sec
        rts

pt_gpnm:
        ldy #0
:       lda PT_ANS+3,y
        cmp #$A0
        beq @z
        sta (PT_ZP),y
        iny
        cpy #NAMEW_PT
        bcc :-
        rts
@z:     lda #0
:       sta (PT_ZP),y
        iny
        cpy #NAMEW_PT
        bcc :-
        rts

        .pushseg
        .segment "BSS"
pt_cbuf: .res 5                 ; "CP255"
pt_v:    .res 1
pt_c:    .res 1
        .popseg

; ---------------------------------------------------------------------------
; Paths (with PT_PATHS defined; not in Bench): for a "home" (docs/INSTALL.md,
; home_name) and the installer. A string built in PT_SBUF (PT_SBLEN bytes,
; the includer's), pt_sn its length; paths are "SD/RUN64" style, no "/" at
; either end.
;
;   pt_sbclr          the string emptied
;   pt_sbch           A appended
;   pt_sbstr          A = a length, X/Y -> bytes: appended
;   pt_sbget          A = the length, X/Y -> the string (for SETNAM, a
;                     command)
;   pt_rootnm         X/Y -> a path (0 at its end), PT_ZP -> a name, A its
;                     length: "//PATH/:NAME" (sd2iec, CMD; the path empty:
;                     "//:NAME"), then pt_sbget
;   pt_cdseg          X/Y -> a path, A = the how-manyth part (0 first):
;                     "CD:PART" built, carry set when there is no such part
;                     (a drive that takes no path in a name, VICE's host
;                     folder: CD//, or CD← up to the top, then CD:PART for
;                     each part, read the answer after each)
.ifdef PT_PATHS
pt_sbclr:
        lda #0
        sta pt_sn
        rts
pt_sbch:
        ldx pt_sn
        cpx #PT_SBLEN
        bcs :+
        sta PT_SBUF,x
        inc pt_sn
:       rts
pt_sbstr:
        sta pt_sl
        stx pt_sp
        sty pt_sp+1
        ldy #0
:       cpy pt_sl
        bcs @r
        jsr pt_sbyp
        sty pt_sy
        jsr pt_sbch
        ldy pt_sy
        iny
        bne :-
@r:     rts
; pt_sbyp: A = byte Y at pt_sp
pt_sbyp:
        lda pt_sp
        sta @a+1
        lda pt_sp+1
        sta @a+2
@a:     lda $FFFF,y
        rts
pt_sbget:
        lda pt_sn
        ldx #<PT_SBUF
        ldy #>PT_SBUF
        rts

pt_rootnm:
        pha
        stx pt_sp
        sty pt_sp+1
        jsr pt_sbclr
        lda #'/'
        jsr pt_sbch
        lda #'/'
        jsr pt_sbch
        ldy #0
:       jsr pt_sbyp
        beq :+
        sty pt_sy
        jsr pt_sbch
        ldy pt_sy
        iny
        bne :-
:       tya                     ; (a path: "/" after it)
        beq :+
        lda #'/'
        jsr pt_sbch
:       lda #':'
        jsr pt_sbch
        pla
        ldx PT_ZP
        ldy PT_ZP+1
        jsr pt_sbstr
        jmp pt_sbget

pt_cdseg:
        sta pt_sl
        stx pt_sp
        sty pt_sp+1
        jsr pt_sbclr
        ldy #0
@skip:  lda pt_sl               ; past the parts before it
        beq @here
:       jsr pt_sbyp
        beq @none
        iny
        cmp #'/'
        bne :-
        dec pt_sl
        jmp @skip
@here:  jsr pt_sbyp
        beq @none
        lda #'C'
        jsr pt_sbch
        lda #'D'
        jsr pt_sbch
        lda #':'
        jsr pt_sbch
:       jsr pt_sbyp
        beq @end
        cmp #'/'
        beq @end
        sty pt_sy
        jsr pt_sbch
        ldy pt_sy
        iny
        bne :-
@end:   clc
        jmp pt_sbget
@none:  sec
        rts

        .pushseg
        .segment "BSS"
pt_sn:   .res 1
pt_sl:   .res 1
pt_sy:   .res 1
pt_sp:   .res 2
        .popseg
.endif
