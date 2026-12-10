; ===========================================================================
; chooser.inc - a file chooser: a small Minibench in the ROM font
; (docs/GUI.md, Choosing a file)
;
; chooser: the directory of drive ch_drive as a list; the user chooses a
; file. Directories and disk images (sd2iec, CMD) are gone into with
; "CD:NAME", the parent with "CD" + left arrow; drives 8-11 with the keys
; 8 9 0 1. At the end the drive's directory is put back where it was, and
; the file is given as a path from there (sd2iec / CMD syntax):
; ch_out/ch_olen = NAME or /DIR/SUB/:NAME (a left arrow for a parent), and
; ch_drive its drive. Carry set: cancelled (RUN/STOP), or no drive
; (ch_nodrv = 1).
;
; Needs: sys.inc; four zero-page pointers ch_p, ch_q, ch_t, ch_c and the
; title, ch_t_title ("DRIVE" ending at column 35, $00 at the end), from
; the program; the screen at $0400, the ROM font. Keys as Minibench's.
; ===========================================================================

CH_MAX    = 144                 ; entries kept
CH_ROWS   = 21                  ; list rows (2-22)
CH_DEPTH  = 8                   ; directories deep
CH_SCREEN = $0400
CH_COLRAM = $D800

chooser:
        lda #0
        sta ch_depth
        sta ch_nodrv
        lda #1                  ; no cursor
        sta BLNSW
        jsr ch_there
        bcc :+
        lda #<ch_t_nodrv
        ldy #>ch_t_nodrv
        jsr ch_msg_now
        inc ch_nodrv            ; (for the caller)
        sec
        rts
:       jsr ch_read
ch_loop:
        jsr ch_draw
:       jsr GETIN
        beq :-
        ldx #ch_nkeys-1
:       cmp ch_keys,x
        beq :+
        dex
        bpl :-
        bmi ch_loop
:       txa                     ; to the action: it ends with jmp ch_loop,
        asl a                   ; or returns from chooser with RTS
        tax
        lda ch_acts+1,x
        pha
        lda ch_acts,x
        pha
        rts

ch_keys: .byte $11, $91, $1D, $9D, $86, $87, $13, $0D, $14, $5F
        .byte '8', '9', '0', '1', $03
ch_nkeys = * - ch_keys
ch_acts: .word ch_down-1, ch_up-1, ch_pgdn-1, ch_pgup-1, ch_pgup-1
        .word ch_pgdn-1, ch_home-1, ch_return-1, ch_parent-1, ch_parent-1
        .word ch_d8-1, ch_d9-1, ch_d10-1, ch_d11-1, ch_cancel-1

ch_down: ldx ch_sel
        inx
        cpx ch_n
        bcs :+
        stx ch_sel
:       jmp ch_loop
ch_up:  lda ch_sel
        beq :+
        dec ch_sel
:       jmp ch_loop
ch_pgdn: lda ch_n
        beq :++
        lda ch_sel
        clc
        adc #CH_ROWS
        bcs :+
        cmp ch_n
        bcc :++
:       ldx ch_n
        dex
        txa
:       sta ch_sel
        jmp ch_loop
ch_pgup: lda ch_sel
        sec
        sbc #CH_ROWS
        bcs :+
        lda #0
:       sta ch_sel
        jmp ch_loop
ch_home: lda #0
        sta ch_sel
        jmp ch_loop

ch_d8:  lda #8
        .byte $2C
ch_d9:  lda #9
        .byte $2C
ch_d10: lda #10
        .byte $2C
ch_d11: lda #11
        pha
        jsr ch_restore          ; this drive's directory back first
        pla
        sta ch_drive
        lda #0
        sta ch_n
        sta ch_hlen
        jsr ch_there
        bcc :+
        lda #<ch_t_nodrv
        ldy #>ch_t_nodrv
        jsr ch_msg_now
        jmp ch_loop
:       jsr ch_read
        jmp ch_loop

ch_cancel:
        jsr ch_restore
        sec
        rts

; RETURN: a directory or an image is gone into; a file is the answer
ch_return:
        lda ch_n
        bne :+
        jmp ch_loop
:       lda ch_sel              ; "." stays, ".." is the parent (VICE)
        jsr ch_name_at
        ldy #0
        lda (ch_p),y
        cmp #'.'
        bne @go
        lda ch_len
        cmp #1
        bne :+
        jmp ch_loop
:       cmp #2
        bne @go
        iny
        lda (ch_p),y
        cmp #'.'
        bne @go
        jmp ch_parent
@go:    jsr ch_enterable
        bcs @file
        ldx ch_depth            ; going down: back where it came up from?
        beq @push
        dex
        lda ch_kind,x
        beq @push               ; (0: went down)
        jsr ch_same
        bne @push
        dec ch_depth            ; yes: that step is undone
        jsr ch_cd_sel
        bcc @read
        inc ch_depth
        jmp ch_loop
@push:  ldx ch_depth
        cpx #CH_DEPTH
        bcs @deep
        lda #0
        sta ch_kind,x
        jsr ch_store            ; the name, to come back up past it
        inc ch_depth
        jsr ch_cd_sel
        bcc @read
        dec ch_depth            ; (did not go in)
        jmp ch_loop
@read:  jsr ch_read
        jmp ch_loop
@deep:  lda #<ch_t_deep
        ldy #>ch_t_deep
        jsr ch_msg_now
        jmp ch_loop
@file:  jsr ch_result           ; the answer, from where it started
        jsr ch_restore
        clc
        rts

; DEL, left arrow: the parent
ch_parent:
        ldx ch_depth
        beq @up
        dex
        lda ch_kind,x
        bne @up
        dec ch_depth            ; back out of one gone into
        jsr ch_cd_up
        bcc @read
        inc ch_depth
        jmp ch_loop
@up:    ldx ch_depth            ; above where it started: keep this
        cpx #CH_DEPTH           ; directory's name (its header) to come
        bcs @r                  ; back into it
        lda ch_hlen             ; (no name: it could not come back)
        beq @top
        lda #1
        sta ch_kind,x
        lda ch_hlen
        sta ch_clen,x
        jsr ch_slot_x
        ldy #0
:       cpy ch_hlen
        beq :+
        lda ch_head,y
        sta (ch_q),y
        iny
        bne :-
:       inc ch_depth
        jsr ch_cd_up
        bcc @read
        dec ch_depth            ; (at the top already)
@r:     jmp ch_loop
@top:   lda #<ch_t_top
        ldy #>ch_t_top
        jsr ch_msg_now
        jmp ch_loop
@read:  jsr ch_read
        jmp ch_loop

; ch_restore: undo the directory changes, back to where it started
ch_restore:
        lda ch_depth
        beq @r
        dec ch_depth
        ldx ch_depth
        lda ch_kind,x
        bne @down
        jsr ch_cd_up            ; it went down: up
        jmp ch_restore
@down:  jsr ch_cd_comp          ; it went up: down into the kept name
        jmp ch_restore
@r:     rts

; ch_result: ch_out = the path to the chosen file (from the start)
ch_result:
        ldy #0
        ldx #0
        cpx ch_depth
        beq @name
@comp:  lda #'/'
        sta ch_out,y
        iny
        lda ch_kind,x
        beq :+
        lda #$5F                ; went up: the left arrow
        sta ch_out,y
        iny
        bne @next
:       stx ch_i
        jsr ch_slot_x
        lda ch_clen,x
        sta ch_j
        tya
        tax                     ; X: in ch_out
        ldy #0
:       cpy ch_j
        beq :+
        lda (ch_q),y
        sta ch_out,x
        inx
        iny
        bne :-
:       txa
        tay
        ldx ch_i
@next:  inx
        cpx ch_depth
        bne @comp
        lda #'/'
        sta ch_out,y
        iny
        lda #':'
        sta ch_out,y
        iny
@name:  sty ch_k
        lda ch_sel
        jsr ch_name_at
        ldx ch_k
        ldy #0
:       cpy ch_len
        beq :+
        lda (ch_p),y
        sta ch_out,x
        inx
        iny
        bne :-
:       stx ch_olen
        rts

; ---------------------------------------------------------------------------
; Directories

; ch_enterable: carry clear when entry ch_sel is a directory (DIR), a CBM
; partition, or a disk image (a name ending ".D" and two characters)
ch_enterable:
        ldx ch_sel
        lda ch_t1,x
        cmp #'D'
        beq @yes
        cmp #'C'
        beq @yes
        txa
        jsr ch_name_at
        ldy ch_len
        cpy #5
        bcc @no
        dey
        dey
        dey
        lda (ch_p),y
        cmp #'D'
        bne @no
        dey
        lda (ch_p),y
        cmp #'.'
        bne @no
@yes:   clc
        rts
@no:    sec
        rts

; ch_same: Z set when entry ch_sel is named as ch_comp[depth-1]
ch_same:
        ldx ch_depth
        dex
        jsr ch_slot_x
        lda ch_sel
        jsr ch_name_at
        ldx ch_depth
        dex
        lda ch_clen,x
        cmp ch_len
        bne @r
        tay
:       dey
        bmi @eq
        lda (ch_p),y
        cmp (ch_q),y
        beq :-
        rts                     ; (Z clear)
@eq:    lda #0
@r:     rts

; ch_store: ch_comp[X] = the name of entry ch_sel
ch_store:
        stx ch_i
        lda ch_sel
        jsr ch_name_at
        ldx ch_i
        lda ch_len
        sta ch_clen,x
        jsr ch_slot_x
        ldy ch_len
:       dey
        bmi :+
        lda (ch_p),y
        sta (ch_q),y
        jmp :-
:       rts

; ch_slot_x: ch_q = ch_comp + X * 16 (X kept)
ch_slot_x:
        txa
        asl a
        asl a
        asl a
        asl a
        clc
        adc #<ch_comp
        sta ch_q
        lda #>ch_comp
        adc #0
        sta ch_q+1
        rts

; ch_name_at: A = entry: ch_p its name, ch_len its length
ch_name_at:
        tax
        lda ch_elen,x
        sta ch_len
        lda #0
        sta ch_p+1
        txa
        asl a
        rol ch_p+1
        asl a
        rol ch_p+1
        asl a
        rol ch_p+1
        asl a
        rol ch_p+1
        clc
        adc #<ch_names
        sta ch_p
        lda ch_p+1
        adc #>ch_names
        sta ch_p+1
        rts

; ch_cd_sel: "CD:" + the entry's name; carry set on an error (shown)
ch_cd_sel:
        lda ch_sel
        jsr ch_name_at
        jmp ch_cd_p
; ch_cd_comp: "CD:" + ch_comp[ch_depth]
ch_cd_comp:
        ldx ch_depth
        jsr ch_slot_x
        lda ch_q
        sta ch_p
        lda ch_q+1
        sta ch_p+1
        lda ch_clen,x
        sta ch_len
ch_cd_p:
        ldy #0
        ldx #3
:       cpy ch_len
        beq :+
        lda (ch_p),y
        sta ch_cmd,x
        inx
        iny
        bne :-
:       lda #':'
        sta ch_cmd+2
        txa
        jmp ch_command
; ch_cd_up: "CD" + left arrow
ch_cd_up:
        lda #$5F
        sta ch_cmd+2
        lda #3
; ch_command: send ch_cmd (A bytes) to the drive, "CD" first; carry set
; on an error, then shown on row 23
ch_command:
        pha
        lda #'C'
        sta ch_cmd
        lda #'D'
        sta ch_cmd+1
        pla
        ldx #<ch_cmd
        ldy #>ch_cmd
        jsr SETNAM
        lda #15
        ldx ch_drive
        tay
        jsr SETLFS
        jsr OPEN
        bcs @fail
        ldx #15
        jsr CHKIN
        bcs @fail
        ldy #0
@rd:    jsr CHRIN               ; the status line
        sta ch_j+1
        cpy #39
        bcs :+
        sta ch_line,y
        iny
:       jsr READST
        bne :+
        lda ch_j+1
        cmp #$0D
        bne @rd
:       sty ch_k
        jsr CLRCHN
        lda #15
        jsr CLOSE
        ldy ch_k
        beq @fail2
        lda ch_line             ; "00": fine; 20 and up: an error
        cmp #'2'
        bcc @ok
        lda #0
        sta ch_line-1,y         ; (its carriage return off)
        lda #<ch_line
        ldy #>ch_line
        jsr ch_msg_now
        sec
        rts
@ok:    clc
        rts
@fail:  jsr CLRCHN
        lda #15
        jsr CLOSE
@fail2: sec
        rts

; ch_there: carry set when the drive does not answer (the KERNAL would
; wait for it for ever when talked to)
ch_there:
        lda #0
        sta STATUS
        lda ch_drive
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a
        rts

; ch_read: the directory into the entries
ch_read:
        lda #0
        sta ch_n
        sta ch_sel
        sta ch_top
        sta ch_hlen
        sta ch_i                ; 0: the header line next
        lda #<ch_t_none         ; row 23: no message
        ldy #>ch_t_none
        jsr ch_msg_now
        lda #1
        ldx #<ch_dollar
        ldy #>ch_dollar
        jsr SETNAM
        lda #2
        ldx ch_drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @done
        ldx #2
        jsr CHKIN
        bcs @done
        jsr CHRIN               ; the load address
        jsr CHRIN
@line:  jsr CHRIN               ; the link: the end when the file is
        jsr CHRIN
        jsr READST
        bne @done
        jsr CHRIN               ; the blocks
        jsr CHRIN
        ldy #0
:       jsr CHRIN               ; the text
        beq :+
        cpy #39
        bcs :-
        sta ch_line,y
        iny
        bne :-
:       sty ch_j
        jsr ch_parse
        jsr READST
        beq @line
@done:  jsr CLRCHN
        lda #2
        jmp CLOSE

; ch_parse: one line (ch_line, ch_j bytes): the header, or an entry
ch_parse:
        ldy #0                  ; the first quote
:       cpy ch_j
        bcs @r
        lda ch_line,y
        iny
        cmp #$22
        bne :-
        sty ch_k                ; the name starts here
:       cpy ch_j
        bcs @r
        lda ch_line,y
        cmp #$22
        beq :+
        iny
        bne :-
:       sty ch_j+1              ; the closing quote
        tya
        sec
        sbc ch_k
        cmp #17
        bcs @r
        sta ch_len
        lda ch_i
        bne @entry
        inc ch_i                ; the header: the disk's or directory's
        lda ch_len              ; name
        sta ch_hlen
        ldx ch_k
        ldy #0
:       cpy ch_len
        beq @trim
        lda ch_line,x
        sta ch_head,y
        inx
        iny
        bne :-
@trim:  ldy ch_hlen             ; (without the spaces it is padded with)
        beq @r
        lda ch_head-1,y
        cmp #' '
        bne @r
        dec ch_hlen
        bne @trim
@r:     rts
@entry: lda ch_n
        cmp #CH_MAX
        bcs @r
        lda ch_len
        pha
        lda ch_n
        jsr ch_name_at          ; ch_p: its place
        pla
        ldx ch_n
        sta ch_elen,x
        sta ch_len
        ldx ch_k
        ldy #0
:       cpy ch_len
        beq :+
        lda ch_line,x
        sta (ch_p),y
        inx
        iny
        bne :-
:       ldy ch_j+1              ; the type: after the spaces (and a "*")
        iny
@sp:    cpy ch_j
        bcs @t
        lda ch_line,y
        cmp #' '
        beq :+
        cmp #'*'
        bne @t
:       iny
        bne @sp
@t:     ldx ch_n
        lda ch_line,y
        sta ch_t1,x
        lda ch_line+1,y
        sta ch_t2,x
        lda ch_line+2,y
        sta ch_t3,x
        inc ch_n
        rts

; ---------------------------------------------------------------------------
; The screen

; ch_draw: the title, the header, the list, the keys
ch_draw:
        ldx #0                  ; row 0: the title, reversed
        lda #<ch_t_title
        ldy #>ch_t_title
        jsr ch_text_rev
        lda ch_drive            ; the drive's number in it
        cmp #10
        bcc :+
        lda #$B1                ; (a reversed "1")
        sta CH_SCREEN+37
        lda ch_drive
        sec
        sbc #10
        ora #$B0
        sta CH_SCREEN+38
        bne @head
:       ora #$B0
        sta CH_SCREEN+37
@head:  ldx #1                  ; row 1: the header, in quotes
        jsr ch_row
        jsr ch_clear
        lda #$22
        sta (ch_q),y
        ldx #0
:       cpx ch_hlen
        beq :+
        lda ch_head,x
        jsr ch_scr
        iny
        sta (ch_q),y
        inx
        bne :-
:       iny
        lda #$22
        sta (ch_q),y
        lda ch_sel              ; keep the chosen one on screen
        cmp ch_top
        bcs :+
        sta ch_top
:       sec
        sbc ch_top
        cmp #CH_ROWS
        bcc :+
        lda ch_sel
        sec
        sbc #CH_ROWS-1
        sta ch_top
:       lda #0
        sta ch_i                ; the row in the list
@row:   lda ch_i
        clc
        adc #2
        tax
        jsr ch_row
        jsr ch_clear
        lda ch_i
        clc
        adc ch_top
        cmp ch_n
        bcs @next
        sta ch_k
        jsr ch_name_at          ; " NAME              TYP"
        ldy #0
:       cpy ch_len
        beq :+
        lda (ch_p),y
        jsr ch_scr
        iny
        sta (ch_q),y
        bne :-
:       ldx ch_k
        ldy #19
        lda ch_t1,x
        jsr ch_scr
        sta (ch_q),y
        iny
        lda ch_t2,x
        jsr ch_scr
        sta (ch_q),y
        iny
        lda ch_t3,x
        jsr ch_scr
        sta (ch_q),y
        lda ch_k                ; the chosen one: reversed
        cmp ch_sel
        bne @next
        ldy #39
:       lda (ch_q),y
        ora #$80
        sta (ch_q),y
        dey
        bpl :-
@next:  inc ch_i
        lda ch_i
        cmp #CH_ROWS
        bcc @row
        ldx #24                 ; row 24: the keys
        lda #<ch_t_keys
        ldy #>ch_t_keys
        jmp ch_text_rev

; ch_row: X = row: ch_q = its address on the screen; its colour RAM to
; the cursor colour
ch_row: lda ch_lo,x
        sta ch_q
        sta ch_c
        lda ch_hi,x
        sta ch_q+1
        clc
        adc #>(CH_COLRAM-CH_SCREEN)
        sta ch_c+1
        ldy #39
        lda COLOR
:       sta (ch_c),y
        dey
        bpl :-
        rts

; ch_clear: the row (ch_q) blank; Y = 0
ch_clear:
        ldy #39
        lda #' '
:       sta (ch_q),y
        dey
        bpl :-
        iny
        rts

; ch_text_rev: X = row, A/Y = text ($00 at the end): the row reversed,
; the text from column 1
ch_text_rev:
        sta ch_t
        sty ch_t+1
        jsr ch_row
        ldy #39
        lda #$A0                ; a reversed space
:       sta (ch_q),y
        dey
        bpl :-
        iny
:       lda (ch_t),y
        beq :+
        jsr ch_scr
        ora #$80
        iny
        sta (ch_q),y
        bne :-
:       rts

; ch_msg_now: the text A/Y ($00 at the end) on row 23
ch_msg_now:
        sta ch_t
        sty ch_t+1
        ldx #23
        jsr ch_row
        jsr ch_clear
:       lda (ch_t),y
        beq :+
        jsr ch_scr
        sta (ch_q),y
        iny
        bne :-
:       rts

; ch_scr: PETSCII A to a screen code (the ROM font)
ch_scr: cmp #$20
        bcc @q
        cmp #$40
        bcc @r                  ; space, digits, signs: the same
        cmp #$60
        bcc @a                  ; @, letters, [ \ ] ^ <-: minus $40
        cmp #$A0
        bcc @q
        cmp #$C0
        bcc @b                  ; $A0-$BF: minus $40
        cmp #$E0
        bcc @c                  ; $C0-$DF: minus $80
@q:     lda #'?'
@r:     rts
@a:     and #$3F
        rts
@b:     sec
        sbc #$40
        rts
@c:     and #$7F
        rts

ch_lo:  .repeat 25, i
        .byte <(CH_SCREEN + i*40)
        .endrepeat
ch_hi:  .repeat 25, i
        .byte >(CH_SCREEN + i*40)
        .endrepeat

ch_dollar:  .byte "$"
ch_t_keys:  .byte "RETURN OPEN  ", $5F, " UP  8 9 0 1 DRIVE  STOP", 0
ch_t_nodrv: .byte "NO DRIVE", 0
ch_t_deep:  .byte "TOO DEEP", 0
ch_t_top:   .byte "NOT ABOVE HERE: THIS DIRECTORY HAS NO NAME", 0
ch_t_none:  .byte 0

        .segment "BSS"
ch_drive: .res 1
ch_nodrv: .res 1                ; 1: the drive did not answer at the start
ch_n:     .res 1
ch_sel:   .res 1
ch_top:   .res 1
ch_i:     .res 1
ch_j:     .res 2
ch_k:     .res 1
ch_len:   .res 1
ch_depth: .res 1
ch_kind:  .res CH_DEPTH         ; 0 went down, 1 went up
ch_clen:  .res CH_DEPTH
ch_comp:  .res CH_DEPTH*16      ; the names
ch_hlen:  .res 1
ch_head:  .res 16
ch_cmd:   .res 3+16
ch_line:  .res 40
ch_olen:  .res 1
ch_out:   .res 2+CH_DEPTH*17+16
ch_elen:  .res CH_MAX
ch_t1:    .res CH_MAX
ch_t2:    .res CH_MAX
ch_t3:    .res CH_MAX
ch_names: .res CH_MAX*16
        .segment "CODE"
