; ===========================================================================
; instupd.inc - INSTALLER: the run64 there already (docs/INSTALL.md)
;
; What is there is told by its INSTALL.INF, written last by an install that
; finished. dst_info shows its version under the folder's; upd_ask reads it
; whole, marks the lines of ours that are in it to the letter (bit 7 of the
; line's first character: the same name, size, sum) and asks as fits: an
; update, the same again, back to an older one. A marked file is not copied
; when it is there (upd_same); the list there goes before the first file
; does (p_copy), so a stopped update is no finished install.
; ===========================================================================
        .pushseg
        .segment "HICODE"

; dst_new: another folder: dst_info looks again
dst_new:
        lda #$FF
        sta dst_sn
; dst_info: what the chosen drive's folder has, under the folder's name;
; nothing done when the drive is the one looked at last. By the path, the
; drive's own directory stays as it is
dst_info:
        lda dst
        cmp dst_sn
        bne :+
        rts
:
        sta dst_sn
        lda #FLD_ROW+1
        ldx #2
        ldy #COL_PAPER
        jsr row_col
        lda dst
        bne :+
        rts
:
        say FLD_ROW+1, 2, t_there
        lda VIC_SPENA           ; (no sprite over the bus)
        pha
        lda #0
        sta VIC_SPENA
        sta old
        lda dst
        ldx #LF_DST
        jsr ch_open
        ldy #0                  ; "//RUN64/SYSTEM/:INSTALL.INF,S,R", else
@try:   sty inf_y                ;  as before: "//RUN64/:INSTALL.INF,S,R"
        cmdt t_root
        jsr c_text
        ldy #0
:       lda fold,y
        sta cbuf,x
        inx
        iny
        cpy flen
        bcc :-
        ldy inf_y
:       lda t_linf,y
        beq :+
        sta cbuf,x
        inx
        iny
        bne :-
:       txa
        ldx dst
        stx fcb+FC_DEV
        jsr f_opn2
        bcc :+
        ldy inf_y
        bne :++
        jsr f_close
        jsr status_get
        ldy #t_linf2-t_linf
        bne @try
:
        lda #<FBUF
        sta bp
        lda #>FBUF
        sta bp+1
        ldy #FN_READ            ; (its label only)
        lda #OLD_N
        ldx #0
        jsr f_rw
        jsr old_get
:       jsr f_close
        jsr status_get          ; (its light off)
        ldx #LF_DST
        jsr ch_close
        pla
        sta VIC_SPENA
        lda #<t_nothing
        ldx #>t_nothing
        ldy old
        beq @t
        lda #<old
        ldx #>old
        jsr puts
        lda inf_ok              ; (nothing to compare it with)
        beq old_r
        jsr old_cmp
        asl a
        tay
        lda t_olds,y
        ldx t_olds+1,y
@t:     jmp puts
old_r:  rts

; old_get: old = the label of the list in FBUF, up to its ","; "" when it
; is not one of ours
old_get:
        ldx #0
        lda FBUF
        cmp #'R'
        bne @e
:       lda FBUF,x
        cmp #','
        beq @e
        sta old,x
        inx
        cpx #OLD_N-1
        bcc :-
        ldx #0
@e:     lda #0
        sta old,x
        rts

; old_cmp: A = 0 the disk's release is the one there, 1 a newer, 2 an older
old_cmp:
        ldx #0
:       lda INF,x
        cmp #','
        beq @e
        cmp old,x
        bne @d
        inx
        bne :-
@e:     lda old,x
        beq @r
@old:   lda #2
@r:     rts
@d:     bcc @old
        lda #1
        rts

; upd_ask: home there (or a flat drive's directory), the current one: its
; list read, ours marked, asked. Carry set: no
upd_ask:
        lda #0
        sta old
        sta FBUF
        sta inf_y                ; in SYSTEM, else in home (before 0.86 was)
        lda flat
        bne :+
        cmdt c_sys
        jsr command
        bcs :+
        inc inf_y
:       jsr inf_name
        lda dst
        jsr f_in
        php
        lda inf_y
        beq :+
        cmdt c_up
        jsr command
:       plp
        bcs @none
        lda fend                ; its end: a 0
        sta bp
        lda fend+1
        sta bp+1
        ldy #0
        tya
        sta (bp),y
        jsr old_get
        lda old
        bne @is
@none:  jsr all                 ; none: everything
        lda flat
        bne @yes                ; (asked already)
        lda #<t_qthere
        ldx #>t_qthere
        jmp ask
@yes:   clc
        rts
@is:    lda #1                  ; (the room: most of it is taken already)
        sta was
        jsr mark
        lda #<t_nil
        ldx #>t_nil
        jsr status_e
        jsr old_cmp
        cmp #1
        bcc @same
        beq @new
        jsr old_ver             ; 0.86 IS THERE: BACK TO 0.85? (Y/N)
        lda #<t_back
        ldx #>t_back
        jsr puts
        jsr new_ver
        jmp @q
@same:  lda nch
        bne :+
        jsr old_ver             ; 0.86 IS THERE. COPY IT AGAIN? (Y/N)
        lda #<t_again
        ldx #>t_again
        jsr puts
        jsr ask1
        bcc all
        rts
:       lda #<t_upd             ; UPDATE 0.86: 23 FILES? (Y/N)
        ldx #>t_upd
        jsr puts
        jmp @n
@new:   lda #<t_upd             ; UPDATE 0.85 TO 0.86: 40 FILES? (Y/N)
        ldx #>t_upd
        jsr puts
        jsr old_ver
        lda #<t_to
        ldx #>t_to
        jsr puts
@n:     jsr new_ver
        lda #':'
        jsr putc
        lda #' '
        jsr putc
        lda nch
        jsr put_files
@q:     lda #<t_yn
        ldx #>t_yn
        jsr puts
        jmp ask1

; all: every file, whatever is there. Carry clear
all:    lda #0
        sta FBUF
        jsr mark
        clc
        rts

; put_files: "23 FILES", "1 FILE"
put_files:
        pha
        ldx #0
        jsr put_num
        lda #<t_file
        ldx #>t_file
        jsr puts
        pla
        cmp #1
        beq :+
        lda #'S'
        jmp putc
:       rts

; old_ver, new_ver: the number after "RUN64 " of each
old_ver:
        lda #<(old+6)
        ldx #>(old+6)
        jmp puts
new_ver:
        jsr inf_start
        lda #6                  ; (INF is a page's start)
        sta ip
        jmp put_lab1

; mark: the lines of INF that are in the list at FBUF (0 at its end)
; marked, the others not; need, files: what is left to copy; nch: how many
; differ (RUN64 is copied always: home's name is in it)
mark:   jsr inf_head
        lda files
        sta nch
        lda #<FBUF
        sta cp
        lda #>FBUF
        sta cp+1
@l:     ldy #0
        lda (ip),y
        and #$7F
        sta (ip),y
        beq @r
        jsr find
        bcs :+
        ldy #0
        lda (ip),y
        ora #$80
        sta (ip),y
:       lda cp                  ; (inf_line: num's th only, but cp is lent)
        pha
        lda cp+1
        pha
        jsr inf_line
        pla
        sta cp+1
        pla
        sta cp
        bcs @r
        lda l_same
        beq @l
        lda l_type
        cmp #'X'
        beq @l
        dec nch
        jsr is_run64
        beq @l
        dec files
        lda need
        sec
        sbc blk
        sta need
        bcs @l
        dec need+1
        bcc @l                  ; (always)
@r:     rts

; find: the line at ip looked for in the list at FBUF, from cp on and
; round (the lists have the same order, mostly): carry clear: there, cp
; after it
find:   lda cp
        sta f_s
        lda cp+1
        sta f_s+1
        lda #2                  ; (the list's end met twice: not there)
        sta f_w
@t:     ldy #0
@c:     lda (ip),y
        cmp (cp),y
        bne @d
        cmp #KEY_RETURN
        beq @hit
        iny
        bne @c
@hit:   iny
        jsr @on
        clc
        rts
@d:     lda (cp),y              ; on to the next line
        beq @end
        iny
        cmp #KEY_RETURN
        bne @d
        jsr @on
@f:     lda cp
        cmp f_s
        bne @t
        lda cp+1
        cmp f_s+1
        bne @t
@no:    sec
        rts
@end:   dec f_w
        beq @no
        lda #<FBUF
        sta cp
        lda #>FBUF
        sta cp+1
        bne @f                  ; (always)
@on:    tya
        clc
        adc cp
        sta cp
        bcc :+
        inc cp+1
:       rts

; upd_same: the line just read: nothing to do for it? Carry clear: none (it
; is marked, and there). Set: to be copied; one marked but gone counted
upd_same:
        lda l_same
        beq @y
        lda l_type
        cmp #'X'                ; (scratched by the last one)
        beq @n
        jsr is_run64
        beq @y
        lda dst
        jsr there
        bcc @n
        inc files
        lda need
        clc
        adc blk
        sta need
        bcc @y
        inc need+1
@y:     sec
        rts
@n:     clc
        rts

; is_run64: Z: the line is RUN64 (in SYSTEM; the starter in home is made
; apart: starters)
is_run64:
        lda l_nlen
        cmp #N_RUN64
        bne @r
        tax
:       lda l_name-1,x
        cmp t_run64-1,x
        bne @r
        dex
        bne :-
@r:     rts

t_root:  .byte "//", 0
        .pushseg
        .segment "RODATA"
t_linf:  .byte "/SYSTEM/:INSTALL.INF,S,R", 0
t_linf2: .byte "/:INSTALL.INF,S,R", 0
        .segment "BSS"
inf_y:   .res 1
        .popseg
t_there: .byte "THERE:  ", 0
t_nothing: .byte "NO FINISHED RUN64", 0
t_olds:  .word t_o0, t_o1, t_o2
t_o0:    .byte ", THE SAME", 0
t_o1:    .byte ", OLDER", 0
t_o2:    .byte ", NEWER", 0
t_upd:   .byte "UPDATE ", 0
t_to:    .byte " TO ", 0
t_back:  .byte " IS THERE: BACK TO ", 0
t_again: .byte " IS THERE. COPY IT AGAIN? (Y/N)", 0
t_file:  .byte " FILE", 0
t_yn:    .byte "? (Y/N)", 0

        .segment "HIBSS"
OLD_N = 16
old:     .res OLD_N             ; the label of the one there, "" none
dst_sn:  .res 1                 ; the drive dst_info looked at
nch:     .res 1                 ; how many files differ
f_s:     .res 2
f_w:     .res 1
l_same:  .res 1                 ; $80: the line is marked
        .popseg
