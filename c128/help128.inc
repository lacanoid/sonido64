; ===========================================================================
; help128.inc - CLI128's HELP (docs/CLI.md, HELP; docs/C128.md): there
; is no READ in C128 mode, so CLI128 shows the page itself. HELP NAME
; (and NAME /?, which CLI makes HELP NAME) types NAME.MD from CLI128's
; drive a screen at a time, HELP alone CLI128.MD. Words wrapped at the
; screen's width (80 or 40), the Markdown marks dropped (` ** and a
; link's (NAME.MD)), a # line reversed. SPACE or RETURN the next screen,
; DEL the one before, RUN/STOP or Q back to the prompt, as in less (the
; user: "q should quit and backspace should go back, like on unix less");
; at the end, the prompt below it. Back: the file opened again and the
; pages before laid out unseen (h_out), so nothing kept but a count.
; Included in amon.inc (CLI with C128); uses line, exp, tmpl, sv, puts,
; there_a, open15 and the drive's names of imon.s.
; ===========================================================================

H_ROWS = 24                     ; text rows a screen; the 25th: the prompt
KEY_ESC = $1B
H_DEL   = $14                   ; INST/DEL

; h_try: MORE NAME (0.86; the user: "like unix less"), or
; HELP: Y at the line's word, A its first letter. HELP (the whole word)
; with a name or none: the page shown, carry set; else carry clear, A
; and Y as they were
h_try:  ldx sh_drive            ; (the pages: from CLI128's drive)
        stx h_drv
        ldx #0
        stx h_raw
        cmp #'M'                ; MORE NAME: a text as it is, from the
        bne @h                  ;  current drive
        sty sv
:       lda line,y
        cmp h_mtxt,x
        bne @back
        iny
        inx
        cpx #h_mtxtn
        bne :-
        jsr skip_sp
        lda line,y
        beq @back               ; (no name: CLI.APP's says it)
        lda drive
        sta h_drv
        inc h_raw
        ldx #0
:       lda line,y
        beq :+
        cmp #' '
        beq :+
        sta exp,x
        iny
        inx
        cpx #16
        bcc :-
:       jmp @show
@h:     cmp #'H'
        bne @no
        sty sv
        ldx #0
:       lda line,y
        cmp hl_txt,x            ; "HELP " (amon.inc), the space or the end
        bne :+
        iny
        inx
        cpx #hl_n
        bne :-
        beq @yes
:       cpx #hl_n-1
        bne @back
        cmp #0
        beq @yes
@back:  ldy sv
        lda line,y
@no:    clc
        rts
@yes:   jsr skip_sp
        ldx #0                  ; the name, CLI128 when there is none
        lda line,y
        bne @nm
:       lda h_def,x
        sta exp,x
        inx
        cpx #h_defn
        bne :-
        beq @md
@nm:    lda line,y
        beq @md
        cmp #' '
        beq @md
        sta exp,x
        iny
        inx
        cpx #16
        bcc @nm
@md:    ldy #0                  ; then .MD (txt_md)
:       lda h_md,y
        sta exp,x
        inx
        iny
        cpy #3
        bne :-
@show:  stx nlen
        jsr h_show
        sec
        rts

; h_open: the file exp (nlen) from sh_drive opened as 2, the input; its
; first byte in h_un. Carry set: no drive; else Z clear: not there
h_open: lda nlen
        ldx #<exp
        ldy #>exp
        jsr SETNAM
        lda #2
        ldx h_drv
        tay
        jsr SETLFS
        jsr OPEN
        bcs @r
        ldx #2
        jsr CHKIN
        bcs @r
        jsr CHRIN               ; its first byte: there or not
        sta h_un
        jsr READST
        and #$BF
        clc
@r:     rts

; h_show: the file exp (nlen) from sh_drive, a screen at a time
h_show: lda h_drv
        jsr there_a
        bcs @nd
        jsr h_open
        bcs @nd
        bne :+
        jmp @there
@nd:    jmp @nodrv
:
        jsr h_close             ; not there: in HELP here? (run64 in a
        ldx nlen                ;  folder of a big drive)
:       lda exp-1,x
        sta exp-1+h_dirn,x
        dex
        bne :-
        ldx #h_dirn
:       lda h_dir-1,x
        sta exp-1,x
        dex
        bne :-
        lda nlen
        clc
        adc #h_dirn
        sta nlen
        jsr h_open
        bcs @nodrv
        beq @there
        jsr h_close
        lda nlen                ; no: the name again, its status
        sec
        sbc #h_dirn
        sta nlen
        ldx #0
:       lda exp+h_dirn,x
        sta exp,x
        inx
        cpx nlen
        bne :-
        jsr h_open
        jsr h_close             ; said, and the drive's status
        lda #<h_none
        ldy #>h_none
        jsr puts
        ldx #0
:       lda exp,x
        jsr CHROUT
        inx
        cpx nlen
        bne :-
        lda #KEY_RETURN
        jsr CHROUT
        lda drive
        pha
        lda h_drv
        sta drive
        lda #0
        jsr SETNAM
        jsr open15
        pla
        sta drive
        rts
@nodrv: jsr h_close
        lda #<txt_nodrv
        ldy #>txt_nodrv
        jmp puts
@there: lda #0
        sta h_tgt               ; (from the first page)
        tsx                     ; (h_get at the end: back to h_eof)
        stx h_sp
        lda COLOR               ; (80 columns: its bit 7 the letters' set)
        sta h_col
        ldx #80-1               ; a line's room: the width less one, so
        bit MODE80              ;  a full line is not wrapped by the
        bmi :+                  ;  screen editor too
        ldx #40-1
:       stx h_w
        lda #$0E                ; the lower and upper case set (the pages
        jsr CHROUT              ;  are mixed-case PETSCII)
h_top:  lda #0                  ; (again from h_chk's DEL, the file reopened)
        sta h_end
        sta wn                  ; (wn: the word's length)
        sta h_pg
        jsr h_cls
@c:     jsr h_get
        ldx h_raw               ; (MORE: no marks)
        bne @ch
        cmp #$C0                ; ` (asc2pet's code mark): dropped
        beq @c
        cmp #'*'                ; ** dropped, a * alone kept
        bne @lk
        jsr h_get
        cmp #'*'
        beq @c
        sta h_un
        lda #'*'
        bne @ch
@lk:    cmp #']'                ; [TEXT](NAME.MD): the (NAME.MD) dropped
        bne @hd
        jsr h_put
        jsr h_get
        cmp #'('
        beq :+
        sta h_un
        bne @c
:       jsr h_get
        cmp #')'
        bne :-
        beq @c
@hd:    cmp #'#'                ; a # line, as the first thing on a line:
        bne @ch                 ;  reversed, the #s and a space dropped
        ldx cnt
        bne @ch
        ldx wn
        bne @ch
:       jsr h_get
        cmp #'#'
        beq :-
        cmp #' '
        beq :+
        sta h_un
:       lda #$12                ; (RVS on, until the line's RETURN)
        jsr h_out
        jmp @c
@ch:    cmp #KEY_RETURN
        bne @sp
        jsr h_flush
        jsr h_nl
        jmp @c
@sp:    cmp #' '
        bne @w
        jsr h_flush
        lda cnt                 ; a space, when there is room for it
        cmp h_w
        bcs @c
        jsr h_chk
        lda #' '
        jsr h_out
        inc cnt
        jmp @c
@w:     jsr h_put
        jmp @c

; h_eof: the end of the file (from h_get): the last word, the prompt
; on the next line
h_eof:  ldx h_sp
        txs
        jsr h_flush
        lda cnt
        beq h_done
        lda #KEY_RETURN
        jsr CHROUT
h_done: lda h_col               ; the letters' set as it was (80 columns)
        sta COLOR
h_close:
        jsr CLRCHN
        lda #2
        jmp CLOSE

; h_get: the next byte of the file; at its end (or an error) to h_eof
h_get:  lda h_un                ; a byte given back
        beq :+
        ldx #0
        stx h_un
        rts
:       lda h_end
        bne h_eof
        jsr CHRIN
        pha
        jsr READST
        beq :+
        sta h_end               ; (the last byte, then the end)
        and #$BF
        bne h_eof               ; (an error: the end now)
:       pla
        rts

; h_put: a letter to the word (tmpl); a word as long as a line goes out
h_put:  ldx wn
        cpx h_w
        bcc :+
        pha
        jsr h_flush
        pla
        ldx wn
:       sta tmpl,x
        inc wn
        rts

; h_flush: the word, on a new line when it does not fit on this one
h_flush:
        lda wn
        beq @r
        clc
        adc cnt
        bcs :+
        cmp h_w
        bcc @p
        beq @p
:       jsr h_nl
@p:     jsr h_chk
        ldx #0
:       lda tmpl,x
        jsr h_out
        inc cnt
        inx
        cpx wn
        bne :-
        lda #0
        sta wn
@r:     rts

; h_nl: a new line (none at a new screen's top)
h_nl:   jsr h_chk
        bcs :+
        lda #KEY_RETURN
        jsr h_out
        inc num
        lda #0
        sta cnt
:       rts

; h_out: CHROUT, but nothing on a page before h_tgt (going back)
h_out:  pha
        lda h_pg
        cmp h_tgt
        pla
        bcc :+
        jmp CHROUT
:       rts

; h_chk: at the screen's last row, the prompt: SPACE or RETURN a new
; screen (carry set), DEL the one before, RUN/STOP or Q back to CLI's
; prompt; else carry clear. On a page before h_tgt: the next, unseen
h_chk:  lda num
        cmp #H_ROWS
        bcc @r
        lda h_pg
        cmp h_tgt
        bcs :+
        inc h_pg
        jmp h_cls
:       lda #<h_more
        ldy #>h_more
        jsr puts
        jsr CLRCHN              ; (GETIN from the keyboard, not the file)
:       jsr GETIN
        cmp #' '
        beq :+
        cmp #KEY_RETURN
        bne :++
:       inc h_pg
        ldx #2                  ; the next screen
        jsr CHKIN
        jmp h_cls
:       cmp #H_DEL
        bne :+
        ldx h_pg                ; the screen before (none before the first)
        beq :---
        dex
        stx h_tgt
        ldx h_sp
        txs
        jsr h_close
        jsr h_open              ; the file from its start again
        bcs :++                 ; (gone meanwhile: back to the prompt)
        bne :++
        jmp h_top
:       cmp #'Q'
        beq :+
        cmp #MORE_STOPKEY
        bne :----
:       ldx h_sp                ; back: the prompt's line cleared
        txs
        sec
        jsr PLOT
        clc
        ldy #0
        jsr PLOT
        lda #KEY_ESC            ; (ESC Q: the line cleared, from the cursor)
        jsr CHROUT
        lda #'Q'
        jsr CHROUT
        jmp h_done
@r:     rts
h_cls:  lda #$93                ; a clear screen, the cursor at its top
        jsr CHROUT
        lda #0
        sta num                 ; (num: the row)
        sta cnt                 ; (cnt: the column)
        sec
        rts

h_def:  .byte "CLI128"          ; HELP alone: CLI128.MD
h_defn = * - h_def
h_md:   .byte ".MD"
h_dir:  .byte "/HELP/:"        ; (from the current folder)
h_dirn = * - h_dir
h_none: .byte "?NOT THERE: ", 0
h_mtxt: .byte "MORE "
h_mtxtn = * - h_mtxt
h_more: .byte $12, " ", $D3, $D0, $C1, $C3, $C5, ": MORE, ", $C4, $C5, $CC
        .byte ": BACK, ", $D1, ": QUIT ", $92, 0
                                ; (" SPACE: more, DEL: back, Q: quit ")

        .segment "BSS"
h_drv:  .res 1                  ; the drive read
h_raw:  .res 1                  ; 1: MORE, not HELP
h_un:   .res 1                  ; a byte given back (0: none)
h_end:  .res 1                  ; the file's end seen
h_sp:   .res 1                  ; the stack at the start
h_col:  .res 1                  ; COLOR at the start
h_w:    .res 1                  ; a line's room
h_pg:   .res 1                  ; the page on the screen (0 the first)
h_tgt:  .res 1                  ; the page to show: those before unseen
        .segment "CODE"
