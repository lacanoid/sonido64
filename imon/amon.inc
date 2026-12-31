; ===========================================================================
; amon.inc - what CLI has more than imon (imon.s built with CLI):
; the defined commands (docs/COMMANDS.md), TYPE, a directory pattern,
; a drive before a program's name
; ===========================================================================

; ---------------------------------------------------------------------------
; The defined commands: a resource (docs/RESOURCES.md), numbered lines,
; each a link (2 bytes), a number (2), the text, a 0; a link whose high
; byte is 0 ends them. A resource line's text starts with REMX and a
; space (the REM token, X, a space; then the resource's text); other
; lines (line 0's PRINT"RUN64 RESOURCE":END) are passed over. The links
; are not followed (the file is loaded where its own address does not
; say): a line ends at its 0.

TOK_REM = $8F                   ; BASIC's REM token (REMX)

; load_info: CLI.APP from CLI's drive, or the built-in set; info 1
; when the file was read
load_info:
        lda #<amon_set
        sta cmds
        lda #>amon_set
        sta cmds+1
        lda #0
        sta info
.ifdef BATCH
        lda sh_drive            ; in home's SYSTEM, when there is a home
        jsr hm_ok               ;  (fd_at's place), else the name alone
        bcs @own
        ldx #.strlen(INFO_FILE)
        stx fd_len
:       lda info_name,x
        sta fd_buf,x
        dex
        bpl :-
        inx
        stx fd_nm
        stx fd_pl
        stx fd_buf+.strlen(INFO_FILE)
        lda k_dev               ; (kept)
        pha
        ldx #FD_SYS
        jsr fd_at
        pla
        sta k_dev
        lda k_len
        ldx #<BUF
        ldy #>BUF
        bne @nm
@own:   lda #.strlen(INFO_FILE)
        ldx #<info_name
        ldy #>info_name
@nm:    jsr SETNAM
        lda sh_drive
        ldx #<INFO_BUF
        ldy #>INFO_BUF
        jsr fload
        bcs @r
.else
        lda sh_drive
        jsr there_a
        bcs @r
        lda #.strlen(INFO_FILE)
        ldx #<info_name
        ldy #>info_name
        jsr SETNAM
        lda #1
        ldx sh_drive
        ldy #0                  ; at INFO_BUF, not at its own address
        jsr SETLFS
        lda MSGFLG              ; no SEARCHING or LOADING
        pha
        lda #0
        sta MSGFLG
        ldx #<INFO_BUF
        ldy #>INFO_BUF
        jsr LOAD
        stx p
        sty p+1
        pla                     ; (keeps the carry)
        sta MSGFLG
        bcs @err
        lda STATUS
        and #$BF
        bne @err
        ldy #0                  ; two 0s after it: it ends even if cut
        tya
        sta (p),y
        iny
        sta (p),y
.endif
        lda #<INFO_BUF
        sta cmds
        lda #>INFO_BUF
        sta cmds+1
        inc info
@r:     rts
.ifndef BATCH
@err:   lda #0                  ; the drive's error read, so its light stops
        jsr SETNAM
        lda #15
        ldx sh_drive
        tay
        jsr SETLFS
        jsr OPEN
        bcs @c
        ldx #15
        jsr CHKIN
        bcs @c
:       jsr CHRIN
        cmp #KEY_RETURN
        beq @c
        jsr READST
        beq :-
@c:     jsr CLRCHN
        lda #15
        jmp CLOSE
.endif

; first: p at the first command (a REMX line whose text, after REMX and
; its space, starts with a letter: the others are the program file's
; title ?, executable ^, assigns =, documents . and ,, letters + ! #,
; notes ;; lines that are not REMX are passed over); next: p at the
; next one; both: Z set when there is none (the end), else Y at the line's text
; past its spaces and A its first character
first:  lda cmds
        sta p
        lda cmds+1
        sta p+1
        jmp at
.ifdef BATCH
next:   jsr adv                 ; (adv: a batch file's lines too)
.else
next:   ldy #4
:       lda (p),y
        beq :+
        iny
        bne :-
:       iny                     ; past the 0
        tya
        clc
        adc p
        sta p
        bcc at
        inc p+1
.endif
at:     ldy #1
        lda (p),y
        beq @r                  ; the end
        ldy #4
        lda (p),y
        cmp #TOK_REM            ; REMX: a resource line
        bne next
        iny
        lda (p),y
        cmp #'X'
        bne next
        iny                     ; (its space, passed over)
:       iny
        lda (p),y
        cmp #' '
        beq :-
        cmp #'A'                ; not a letter: not a command
        bcc next
        cmp #'Z'+1
        bcs next
        ldx #1                  ; (Z clear)
@r:     rts

; define: the word at Y in the line: when it names a defined command, or
; is the unique start of one, the line becomes what that command runs.
; Back: Y, A the command to do (Y = 0 when the line was changed); carry
; set when the word was the start of more than one (told)
define: sty wst
        jsr w_first             ; its end: a space, an option (DIR/L)
:       jsr w_ch
        beq :+
        iny
        bne :-
:       sty wend
        jsr skip_sp
        sty ast                 ; what follows it
        lda #0
        sta nmatch
        jsr first
@line:  beq @end
        sty tpos
        ldx wst
:       cpx wend
        beq :+
        lda (p),y
        cmp line,x
        bne @next
        inx
        iny
        bne :-
:       lda (p),y               ; the whole name: this one
        beq @take
        cmp #' '
        beq @take
        inc nmatch              ; its start: one, unless there are more
        lda p
        sta mp
        lda p+1
        sta mp+1
        lda tpos
        sta mtpos
@next:  jsr next
        jmp @line
@end:   lda nmatch
        beq @no
        cmp #1
        beq @prefix
        lda #<txt_ambig
        ldy #>txt_ambig
        jsr puts
        sec
        rts
@no:    ldy wst
        lda line,y
        clc
        rts
@prefix:
        lda mp
        sta p
        lda mp+1
        sta p+1
        ldy mtpos
        sty tpos
@take:  ldy tpos                ; past the name and the spaces after it
:       lda (p),y
        beq :+
        cmp #' '
        beq :+
        iny
        bne :-
:       lda (p),y
        cmp #' '
        bne :+
        iny
        bne :-
:       ldx #0                  ; X: in exp, Y: in the definition
        stx used
@t:     lda (p),y
        beq @tend
        cmp #'%'
        bne @ch
        inc used
        iny
        lda (p),y
        sec
        sbc #'1'
        cmp #9
        bcs :+
        sta wn                  ; %1-%9: a word
        iny
        stx xb
        jsr put_word
        lda (p),y              ; %1[TEXT]: TEXT when the word is not
        cmp #'['                ;  there (HELP: %1[HELP].MD)
        bne @t
        cpx xb
        bne @sk
@df:    iny
        lda (p),y
        beq @t
        cmp #']'
        beq @de
        jsr put
        jmp @df
@sk:    iny
        lda (p),y
        beq @t
        cmp #']'
        bne @sk
@de:    iny
        jmp @t
:       jsr put_args            ; %: all of it
        jmp @t
@ch:    jsr put
        iny
        bne @t
@tend:  lda used                ; no %: what was typed goes at the end
        bne @done
        ldy ast
        lda line,y
        beq @done
        lda #' '
        jsr put
        jsr put_args
@done:
to_line:
        lda #0
        sta exp,x
        ldx #0                  ; the line it makes is the line
:       lda exp,x
        sta line,x
        beq :+
        inx
        bne :-
:       ldy #0
        lda line
        clc
        rts

; put: A to exp at X, unless it is full
put:    cpx #LINE_MAX
        bcs :+
        sta exp,x
        inx
:       rts

; put_args: what was typed after the name (from ast)
put_args:
        sty sv
        ldy ast
put_rest:                       ; (from Y)
        lda line,y
        beq :+
        jsr put
        iny
        bne put_rest
:       ldy sv
        rts

; put_word: its word wn (0: the first)
put_word:
        sty sv
        ldy ast
        lda wn
        sta cnt
        jsr w_arg
@w:     lda cnt
        beq @copy
:       jsr w_ch                ; past a word
        beq :+
        iny
        bne :-
:       jsr skip_sp
        dec cnt
        jmp @w
@copy:  jsr w_ch
        beq @r
        jsr put
        iny
        bne @copy
@r:     ldy sv
        rts

; list_names: the defined commands' names, on a line
list_names:
        jsr first
@l:     beq @e
:       lda (p),y
        beq :+
        cmp #' '
        beq :+
        sty sv
        jsr CHROUT
        ldy sv
        iny
        bne :-
:       lda #' '
        jsr CHROUT
@n:     jsr next
        jmp @l
@e:     lda #KEY_RETURN
        jmp CHROUT

; ---------------------------------------------------------------------------

.ifdef BATCH
; Home: run64 in a folder of a big drive (docs/INSTALL.md): "*:NAME" there
HM_LINE  = 1
HM_DEV   = sh_drive
        .include "home.inc"
; hm_kept: HOME kept in CLI's file (so in the REU with it), and back when
; the program took it with the tape buffer
hm_keep:
        ldx #HM_N-1
:       lda HM_MARK,x
        sta hm_k,x
        dex
        bpl :-
hm_r1:  rts
hm_back:
        lda HM_MARK
        cmp #HM_SET
        beq hm_r1
        lda hm_k
        cmp #HM_SET
        bne hm_r1
        ldx #HM_N-1
:       lda hm_k,x
        sta HM_MARK,x
        dex
        bpl :-
        rts
hm_k:   .res HM_N, 0
.endif

; spec: a drive before a program's name: "*:" CLI's own, "8:" drive 8;
; ldev the drive to load from (else the current one), Y past it
spec:
.ifdef BATCH
        lda #0
        sta sp_h
        sta sp_n
.endif
        lda drive
        sta ldev
        lda line,y
        cmp #'*'
        bne @num
        lda line+1,y
        cmp #':'
        bne @r
        lda sh_drive
        sta ldev
.ifdef BATCH
        jsr hm_ok               ; (home there: sp_h, cmd_run)
        bcs :+
        lda #3
        sta sp_h
:
.endif
        iny
        iny
@r:     rts
@num:   sty num+1
        jsr number              ; a drive, 8-30, then ":"
        bcs @back
        lda line,y
        cmp #':'
        bne @back
        lda num
        sta ldev
.ifdef BATCH
        sta sp_n                ; (that drive: find looks nowhere else)
.endif
        iny
        rts
@back:  ldy num+1
        rts

.ifdef BATCH
; find: the program in BUF (k_len, COUNT) on k_dev, or where it is: NAME
; in the current folder (home, for "*:NAME"), unless NAME.BAT is there,
; then in C:, ACC:, APP:, SYSTEM and home, each NAME then NAME.R64 (docs/INSTALL.md, Programs in folders).
; Found: BUF, k_len, COUNT and k_dev say where. Nowhere: all as it was.
; These are assigns, else the folders C, ACCS, APPS in home; with
; neither an assign nor home (a system on a disk) nothing more is asked of
; the drive than sh_r64 does. "8:NAME" or a path: there alone. X:NAME with
; an assign X: is there
FD_N    = FD_HOME+1             ; the places: C:, ACC:, APP:, SYSTEM, home
find:   ldx #88
:       lda BUF,x
        sta fd_buf,x
        dex
        bpl :-
        ldy k_len
        sty fd_len
        lda sp_n
        bne @here
:       lda BUF-1,y             ; the bare name: after the last ":"
        cmp #':'
        beq :+
        dey
        bne :-
:       sty fd_nm
        tya
        beq @bare
        lda sp_h                ; (a path: home's, by "*:", or typed)
        bne @bare
        lda BUF                 ; a letter: an assign's name?
        cmp #'A'
        bcc @here
        lda #0
        sta fd_pl
        lda fd_len
        ldx #<fd_buf
        ldy #>fd_buf
        jsr fd_as
        bcs @here
@here:  jmp sh_r64
@bare:  ldx #0                  ; anywhere else to look?
        stx fd_pl
:       stx fd_i
        jsr fd_at
        php
        jsr fd_back
        plp
        bcc @look
        ldx fd_i
        inx
        cpx #FD_N
        bne :-
        beq @here
@look:  jsr fd_try
        beq fd_r
        jsr fd_back             ; NAME.BAT here comes first (the load then
        lda sp_h                ;  says not there: bt_nf runs it)
        bne @go
        ldx k_len
        ldy #0
:       lda bat_ext,y
        sta BUF,x
        inx
        iny
        cpy #4
        bne :-
        stx k_len
        jsr sh_there
        beq fd_back
@go:    ldx #0
        stx fd_pl
@l:     stx fd_i
        jsr fd_at
        bcs @nx
        jsr fd_try
        beq fd_r
        inc fd_pl               ; (the name's next place)
        ldx fd_i
        bpl @l
@nx:    ldx fd_i
        inx
        cpx #FD_N
        bne @l
; fd_back: the command line as it was
fd_back:
        ldx #88
:       lda fd_buf,x
        sta BUF,x
        dex
        bpl :-
        lda fd_len
        sta k_len
        sta COUNT
        lda ldev
        sta k_dev
fd_r:   rts

; fd_try: NAME, then NAME.R64, there: Z set
fd_try: lda #$FF                ; (sh_r64 asks nothing when it has a ".")
        sta sh_t
        jsr sh_r64
        lda sh_t
        beq :+
        jsr sh_there
:       rts

fd_xd   = has_xd
fd_exp  = exp
FD_LDEV = ldev
        .include "progfind.inc"
.endif

.ifdef BATCH
; as_rest: Y at a name in the line, NAME:REST with NAME an assign's
; (DEM:, MUS:BACH*; docs/PLACES.md): its path put there instead, NAME: alone
; as NAME:*, and drive its drive until the next line (as_drv: loop puts the
; other back); carry clear. Else carry set. Y kept; the line without quotes
as_rest:
        jsr unquote
        sty sv
        lda line,y
        cmp #'A'                ; (a letter first)
        bcc @no
        ldx #0
@n:     lda line,y              ; the name, to its ":"
        beq @no
        cmp #' '
        beq @no
        cmp #'/'
        beq @no
        cmp #':'
        beq @w
        jsr put
        iny
        bne @n
@no:    ldy sv
        sec
        rts
@w:     jsr put                 ; the rest of the word
        iny
        lda line,y
        beq @e
        cmp #' '
        beq @e
        cmp #'/'                ; (an option, "/L": one letter)
        bne @w
        lda line+1,y
        beq @s
        lda line+2,y
        beq @e
        cmp #' '
        beq @e
        cmp #'/'
        beq @e
@s:     lda #'/'
        bne @w
@e:     lda exp-1,x
        cmp #'/'                ; (MUS:BACH/)
        beq @s1
        cmp #':'
        bne :+
@s1:    lsr as_f                ; (as_cmd: a folder's whole contents? never)
        bcc @s2
        jmp as_bad
@s2:    lda #'*'
        jsr put
:       sty as_e
        lda drive
        sta ldev
        lda #0
        sta fd_buf              ; (nothing after it)
        sta fd_len
        sta fd_pl
        txa
        ldx #<exp
        ldy #>exp
        jsr fd_as
        bcs @no
        ldx #0
:       lda BUF,x
        beq :+
        jsr put
        bne :-
:       ldy as_e
        jsr put_rest            ; (Y: sv)
        lda #0
        sta exp,x
        tax
:       lda exp,x
        cpy #LINE_MAX
        bcc :+
        lda #0
:       sta line,y
        inx
        iny
        cmp #0
        bne :--
        lda drive
        sta as_drv
        lda k_dev
        sta drive
        ldy sv
        clc
        rts

; as_cmd: Y at a drive command S:, R:, MD:, RD: (DELETE, RENAME, MAKEDIR)
; whose name has a path, a short name's or its own: the line as drives take
; it, "S:GAM:OLD" "S//RUN64/APPS/GAMES/:OLD", on the short name's drive
; (as_rest). R:NEW=OLD: the path before both; NEW may say the same place
; again (RENAME GAM:A GAM:B), no other. A place without a name (DELETE
; GAM:) is refused. Any other line: as it was. Y at the command after
as_cmd: lda line,y
        ldx #as_cn
:       cmp as_cl-1,x
        beq @is
        dex
        bne :-
        rts
@is:    jsr unquote
        sty as_b
@l:     lda line,y              ; letters, then ":"
        iny
        cmp #':'
        beq @p
        cmp #'A'
        bcs @l
@q:     ldy as_b
        rts
@bad:   jmp as_bad
@p:     sty as_p
        sty as_o
        sty as_x
@e:     lda line,y              ; "NEW=": OLD after it
        beq @w
        iny
        cmp #'='
        bne @e
        sty as_o
@w:     ldy as_p                ; NEW's own place, to as_x
@w1:    cpy as_o
        bcs @w2
        lda line,y
        iny
        jsr as_sep
        bne @w1
        sty as_x
        beq @w1
@w2:    ldx as_p                ; none: nothing to compare or take out
        cpx as_x
        beq @go
        ldy as_o                ; the same as OLD's?
:       lda line,x
        cmp line,y
        bne @bad
        iny
        inx
        cpx as_x
        bne :-
:       lda line,y              ; (and no folder more in OLD's)
        beq :+
        iny
        jsr as_sep
        bne :-
        beq @bad
:       ldy as_p                ; taken out
:       lda line,x
        sta line,y
        beq :+
        inx
        iny
        bne :-
:       lda as_o
        clc
        adc as_p
        sec
        sbc as_x
        sta as_o
@go:    lda #1
        sta as_f
        ldy as_o
        jsr as_rest
        lsr as_f
        ldy as_o                ; a path: to its ":"
        lda line,y
        cmp #'/'
        bne @q2
:       iny
        lda line,y
        beq @q2
        cmp #':'
        bne :-
        iny
        sty as_x
        ldx #0
        ldy as_b                ; the command, without its ":"
        lda as_p
        sbc #1                  ; (C set)
        jsr as_cp
        ldy as_o
        cpy as_p
        beq :+
        lda as_x                ; the path before NEW too
        jsr as_cp
        ldy as_p
        lda as_o
        jsr as_cp
:       lda #0
        sta sv
        jsr put_rest            ; (from as_o)
        cpx #LINE_MAX
        bcs as_bad              ; (never a part of a name)
        jmp to_line
@q2:    ldy as_b
        rts
; as_bad: ?FILE NAME, and the next line
as_bad: lda #0
        sta as_f
        lda #<txt_noname
        ldy #>txt_noname
        jsr puts
        jmp loop
as_cl:  .byte "SRM"
as_cn   = * - as_cl

; as_sep: Z set: A is ":" or "/"
as_sep: cmp #':'
        beq :+
        cmp #'/'
:       rts
; as_cp: the line from Y to before A, to exp
as_cp:  sta as_e
:       cpy as_e
        bcs :+
        lda line,y
        jsr put
        iny
        bne :-
:       rts
; as_cd: CD, the drive command "CD:NAME/NAME": into the folder, a step at a
; time (CD//, CD:FOLDER, CD and the left arrow for "..": every drive with
; folders takes these), quiet but for an error, then the drive's status. A
; short name's drive stays the current one. "-": back to where CD last came
; from (pw). Carry set: not CD:, Y kept.
; No drive says where it is, so CLI keeps it: cw the current drive and its
; path from the root ("//RUN64/C/", 0 at once: not known), pw the one
; before; Bench gives the first (/Dn //PATH/). A program that changes the
; folder is not seen
as_cd:  lda line,y
        cmp #'C'
        bne @no
        lda line+1,y
        cmp #'D'
        bne @no
        lda line+2,y
        cmp #':'
        beq :+
@no:    sec
        rts
:       iny
        iny
        iny
        jsr cw_syn
        ldx #CW_N-1             ; where we are, for pw
:       lda cw,x
        sta pn,x
        dex
        bpl :-
        lda #0
        sta cerr
        sta mv
        lda line,y
        cmp #'-'
        bne @go
        lda line+1,y
        bne @go
        lda pw                  ; "-"
        beq @none
        ldx pw+1
        beq :+
        ldx pw+3                ; ("//": a root, or a drive with no folders)
        bne @path
:       cmp drive
        bne @swd                ; another drive: it is where it was
        ldx pw+1
        bne @path
@none:  lda #'?'
        sta cerr
        lda #<txt_nocd
        ldy #>txt_nocd
        jsr puts
        clc
        rts
@swd:   sta drive
        ldx #CW_N-1
:       lda pw,x
        sta cw,x
        dex
        bpl :-
        bmi @ok
@path:  ldx drive               ; its path typed instead
        stx as_drv
        sta drive
        sty sv
        ldx #0
:       lda pw+1,x
        sta line,y
        beq :+
        inx
        iny
        bne :-
:       ldy sv
@go:    jsr as_rest             ; (a short name's path)
        jsr cw_syn
        lda #$80
        sta quiet
        lda line,y              ; a path: from the root
        cmp #'/'
        bne @seg
        ldx #3
        sta exp,x
        inx
        iny
        jsr @send
@seg:   ldx #3
@c:     lda line,y              ; a folder's name
        iny
        cmp #0
        beq @last
        cmp #'/'
        beq @f
        cmp #':'
        beq @f
        jsr put
        bne @c
@f:     cpx #3
        beq @seg
        lda #':'
        jsr @send
        jmp @seg
@last:  cpx #3
        beq @ok
        lda exp+3               ; (NAME: alone: its "*")
        cmp #'*'
        beq @ok
        lda #':'
        jsr @send
@ok:    lda #0
        sta quiet
        sta as_drv              ; (this drive from now on)
        jsr SETNAM
        jsr open15
@old:   lda mv                  ; moved: pw is where it was
        bne :+
        lda drive
        cmp pn
        beq @r
:       ldx #CW_N-1
:       lda pn,x
        sta pw,x
        dex
        bpl :-
@r:     clc
        rts
@send:  sta exp+2               ; "CD:", "CD/"
        sty as_e
        lda #'C'
        sta exp
        lda #'D'
        sta exp+1
        lda #0                  ; (the name's end)
        sta exp,x
        cpx #5                  ; ".."
        bne :+
        lda exp+3
        cmp #'.'
        bne :+
        cmp exp+4
        bne :+
        lda #$5F                ; the left arrow
        sta exp+2
        ldx #3
:       txa
        ldx #<exp
        ldy #>exp
        jsr SETNAM
        jsr open15
        lda cerr
        beq cw_put
        pla                     ; an error, shown: the drive as it was
        pla
        lda #0
        sta quiet
        lda as_drv
        beq @old
        cmp drive
        beq @old
        ldx #CW_N-1             ; (another drive's: ours has not moved)
:       lda pn,x
        sta cw,x
        dex
        bpl :-
        clc
        rts

; cw_put: the step in exp has been taken: cw's path with it
cw_put: inc mv
        ldx #0                  ; its end
:       lda cw+1,x
        beq :+
        inx
        bne :-
:       lda exp+2
        cmp #'/'
        bne @up
        sta cw+1                ; "//"
        sta cw+2
        ldx #2
        bne @end
@up:    cpx #0                  ; (not known: it stays so)
        beq @x
        cmp #$5F
        bne @add
        cpx #2                  ; (the root)
        beq @x
        dex                     ; the last name off
:       dex
        lda cw+1,x
        cmp #'/'
        bne :-
        inx
        bne @end
@add:   ldy #0
:       lda exp+3,y
        beq :+
        sta cw+1,x
        iny
        inx
        cpx #CW_MAX-1
        bcc :-
        ldx #0                  ; too long: not known
        beq @end
:       lda #'/'
        sta cw+1,x
        inx
@end:   lda #0
        sta cw+1,x
@x:     ldy as_e
        rts

; cw_syn: cw for the current drive: another one, its path not known (Y kept)
cw_syn: lda drive
        cmp cw
        beq :+
        sta cw
        lda #0
        sta cw+1
:       rts

; st_put: open15's: A of the status shown, unless quiet and it is no error
st_put: bit quiet
        bpl @o
        pha
        lda cfirst
        beq :+
        pla
        pha
        cmp #'2'
        bcc :+
        lsr quiet
:       pla
        bit quiet
        bmi :+
@o:     jmp CHROUT
:       rts
.endif

; dir_pip: Y past "$": with a switch there (/B, /L: "/", a letter, then
; no letter; not //DIR/) the line becomes "*:PIP $8: ...", pip's
; listing from CLI's drive of the current one (docs/PIP.md; the user: "let
; the built in stay for dir, use it if give a switch"): carry set, Y = 0.
; Else carry clear, Y kept
dir_pip:
        sty sv
@f:     lda line,y
        beq @no
        iny
        cmp #'/'
        bne @f
        lda line,y              ; a letter
        sec
        sbc #'A'
        cmp #26
        bcs @f
        lda line+1,y            ; then the word's end, or another
        beq @is
        cmp #' '
        beq @is
        cmp #'/'
        bne @f
@is:
.ifdef BATCH
        ldy sv                  ; (DIR DEM: /L)
        jsr as_rest
.endif
        ldx #dp_n-1             ; "*:PIP $"
:       lda dp_txt,x
        sta exp,x
        dex
        bpl :-
        ldx #dp_n
        lda drive               ; the current drive, 8-30
        ldy #'0'-1
        sec
:       iny
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        tya
        cmp #'0'
        beq :+
        jsr put
:       pla
        jsr put
        lda #':'
        jsr put
        lda #' '
        jsr put
        ldy sv                  ; then what followed the "$"
        jsr put_rest
        jsr to_line             ; the line it makes is the line
.ifdef BATCH
        lda as_drv              ; (CLI's own drive, for after PIP)
        beq :+
        sta drive
:
.endif
        sec
        rts
@no:    ldy sv
.ifdef BATCH
        jsr as_rest             ; (DIR DEM:)
.endif
        clc
        rts
dp_txt: .byte "*:PIP $"
dp_n = * - dp_txt

; dir_name: Y past "$": the directory's name in exp ("$", "$:PATTERN", or
; "$" and the rest when it has a ":", as "$//DIR/:*"), nlen its length
dir_name:
        jsr unquote             ; (DIR "MY*")
        lda #'$'
        sta exp
        ldx #1
        lda line,y
        beq @e
        sty sv                  ; a ":" in it?
:       lda line,y
        beq :+
        cmp #':'
        beq @copy
        iny
        bne :-
:       lda #':'
        sta exp,x
        inx
@copy:  ldy sv
        jsr put_rest
@e:     stx nlen
        rts

; unquote: the line from Y without its quotes; Y kept
unquote:
        sty num
        tya
        tax
:       lda line,y
        iny
        cmp #'"'
        beq :-
        sta line,x
        inx
        cmp #0
        bne :-
        ldy num
        rts

; cmd_type: "T NAME": the file shown as it is (PETSCII text)
cmd_type:
.ifdef BATCH
        jsr as_rest             ; (T MUS:NOTES)
.endif
        jsr rest_name
        bne :+
        lda #<txt_noname
        ldy #>txt_noname
        jmp puts
:        jsr there
        bcs @nodrv
        lda #2
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        bcs @fail
        ldx #2
        jsr CHKIN
        bcs @fail
@c:     jsr CHRIN
        pha
        jsr READST
        bne @st
        pla
        jsr CHROUT
        jsr more               ; (SPACE pauses, more.inc)
        bne @c
        beq @done
@st:    and #$BF                ; the end: its last character
        bne @bad
        pla
        jsr CHROUT
@done:  jsr CLRCHN
        lda #2
        jsr CLOSE
        lda #KEY_RETURN
        jmp CHROUT
@bad:   pla                     ; not found, or the drive failed: its
        jsr CLRCHN              ; status
        lda #2
        jsr CLOSE
        lda #0
        jsr SETNAM
        jmp open15
@fail:  jsr CLRCHN
        lda #2
        jsr CLOSE
@nodrv: lda #<txt_nodrv
        ldy #>txt_nodrv
        jmp puts

; tq_help: tmpl_q's NAME /?: the line HELP NAME, run
tq_help:
        lda BUF+1,y
        cmp #'?'
        beq :+
@r:     rts
:       iny
        iny
        jsr ag_sp
        bne @r
        ldx #hl_n-1
:       lda hl_txt,x
        sta line,x
        dex
        bpl :-
        ldx #hl_n
        ldy #0
:       lda BUF,y               ; the name, up to a "."
        cmp #'.'
        beq :+
        sta line,x
        inx
        cmp #'/'                ; (GAM:BALLS, APPS/READ: from after its
        beq @re                 ;  last ":" or "/")
        cmp #':'
        bne @k
@re:    ldx #hl_n
@k:     iny
        cpy k_len
        bcc :-
:       lda #0
        sta line,x
        tay
        lda line
        jmp cmd_line

; tq_b: a byte of the file (Z set when 0); at its end, or an error,
; to tq_none, or the drive's status
tq_b:   jsr CHRIN
        ldy STATUS
        bne :+
        cmp #0
        rts
:       tya
        and #$BF
        beq tq_none
        jsr tq_end              ; not there, or the drive failed: its
        lda #0                  ;  status
        jsr SETNAM
        jsr open15
        jmp loop
tq_none:
        jsr tq_end
        lda #<txt_notmpl
        ldy #>txt_notmpl
        jmp tq_put
tq_end: jsr CLRCHN
        lda #2
        jmp CLOSE
tq_nodrv:
        jsr tq_end
        lda #<txt_nodrv
        ldy #>txt_nodrv
        jsr puts
        jmp loop

; tmpl_q: "NAME ?", the ? alone (quoted, "?" is an argument as any
; other): the program's template, its line REMX ??TEMPLATE (line 11,
; prog_info: docs/RESOURCES.md), printed from the file's first lines
; instead of running it (NO TEMPLATE when there is none: the lines after
; the SYS line that are not REMX end the search); back to the loop. A
; file not there: the drive's status. "NAME /?", the /? alone: the line
; becomes HELP NAME (NAME up to its ".": READ.R64 /? is HELP READ), run as
; typed (CLI.APP's HELP: READ on NAME.MD). Else back as it was
tmpl_q: ldy COUNT
        jsr ag_sp
        cmp #'/'
        bne :+
        jmp tq_help
:       cmp #'?'
        bne @r
        iny
        jsr ag_sp
        beq :+                  ; (not run: back to the loop)
@r:     rts
:       lda ldev                ; NAME, or NAME.R64 when NAME is not there
        sta k_dev
.ifdef BATCH
        jsr find
.else
        jsr sh_r64
.endif
        lda k_len
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda k_dev
        jsr there_a
        bcs tq_nodrv
        lda #2
        ldx k_dev
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs tq_nodrv
        ldx #2
        jsr CHKIN
        bcs tq_nodrv
        jsr tq_b                ; the load address
        jsr tq_b
@line:  jsr tq_b                ; the link (its high byte 0: the end)
        jsr tq_b
        beq tq_none
        jsr tq_b                ; the number
        jsr tq_b
        ldx #0
@c:     jsr tq_b
        beq @line               ; (a line shorter than the mark)
        cmp tq_mark,x
        bne @mis
        inx
        cpx #5
        bne @c
@pr:    jsr tq_b                ; the template
        beq @done
        jsr CHROUT
        jmp @pr
@done:  jsr tq_end
        jmp tq_more
@mis:   cpx #2                  ; REMX of another kind, or the SYS line:
        bcs @sk                 ;  the next line; any other: the end
        cmp #$9E
        bne @none
@sk:    jsr tq_b
        bne @sk
        beq @line
@none:  jmp tq_none

tq_put: jsr puts                ; (NO TEMPLATE)
tq_more:
        lda #<txt_more          ; its help page: NAME /?
        ldy #>txt_more
        jsr puts
        jmp loop

tq_mark: .byte TOK_REM, "X ??"  ; a template line's first 5 bytes

ARGS_MASK_AT = ARG_MASK         ; the switches, left for the program
        .include "args.inc"

        .include "amon_info.inc" ; the built-in set (data/amon/amon.app.txt)

hl_txt: .byte "HELP "           ; NAME /? (tq_help)
hl_n = * - hl_txt

info_name: .byte INFO_FILE
txt_ambig:   .byte "?WHICH ONE", KEY_RETURN, 0
txt_noname:  .byte "?FILE NAME", KEY_RETURN, 0
txt_notmpl:  .byte "NO TEMPLATE", 0
txt_more:    .byte KEY_RETURN, "MORE WITH /?", KEY_RETURN, 0

        .segment "BSS"
cmds:   .res 2                  ; the defined commands
info:   .res 1                  ; 1: from CLI.APP
wst:    .res 1                  ; the typed word: its start, its end
wend:   .res 1
ast:    .res 1                  ; what follows it
nmatch: .res 1                  ; definitions it is the start of
mp:     .res 2                  ; the last of them
mtpos:  .res 1
tpos:   .res 1
used:   .res 1                  ; a % in the definition
wn:     .res 1
cnt:    .res 1
xb:     .res 1                  ; exp's place before a %N
sv:     .res 1
.ifdef BATCH
sp_h:   .res 1                  ; 3: "*:" and home on CLI's drive ("//:")
sp_n:   .res 1                  ; not 0: "8:" was typed
fd_buf: .res 89                 ; (find) the command line as it was,
fd_len: .res 1                  ;  its name's length,
fd_nm:  .res 1                  ;  where the bare name starts
fd_i:   .res 1                  ; the place looked in
.endif
ldev:   .res 1                  ; the drive a program is loaded from
nlen:   .res 1
.ifdef BATCH
as_drv: .res 1                  ; as_rest: the drive to go back to (0: none)
quiet:  .res 1                  ; bit 7: open15 shows errors only
as_e:   .res 1
as_f:   .res 1                  ; (as_cmd: 1: NAME: alone is an error)
as_b:   .res 1                  ; (as_cmd: the command, the name, OLD, a
as_p:   .res 1                  ;  path's end)
as_o:   .res 1
as_x:   .res 1
cerr:   .res 1                  ; a command's error ("?", the drive's 20-69)
cfirst: .res 1                  ; (open15: its first character)
pn:     .res CW_N               ; (as_cd: where it started)
mv:     .res 1                  ; (as_cd: a step was taken)
fdev:   .res 1                  ; (fload: the drive)
.endif

        .segment "CODE"

; ---------------------------------------------------------------------------
; xdos64's REU part, carried (docs/XDOS.md, Builds): the nucleus, the stub
; and the REU's code, put when xdos64 is not there, so CLI is kept in the
; REU from its first start and comes back from there after a program

.ifdef C128                     ; (CLI128: no xdos64 in C128 mode)
xd_put:
rx_keep:
        rts
        .include "help128.inc"  ; (CLI128's HELP: no READ in C128 mode)
.else
XD_RUN = $4000                  ; where xdosemb.bin runs (xdosemb.cfg)

; xd_put: when there is no xdos64 (its stub's signature), xdosemb.bin to
; XD_RUN and run: with an REU it puts the nucleus, the stub and the REU's
; code, says so, and returns; without one it puts nothing (the launcher
; then runs from the tape buffer)
xd_put: jsr has_xd
        beq @r
   lda #<xd_emb
        sta p
        lda #>xd_emb
        sta p+1
        lda #<XD_RUN
        sta q
        lda #>XD_RUN
        sta q+1
        ldx #>(XD_EMB_N+255)    ; whole pages (a little more: no harm)
        ldy #0
:       lda (p),y
        sta (q),y
        iny
        bne :-
        inc p+1
        inc q+1
        dex
        bne :-
        jmp XD_RUN
@r:     rts

; rx_keep: CLI and prev (MEM_TPA-prev_end), kept in the REU under its
; SHELL_FILE, when xdos64 has an REU (as Minibench does): the launcher
; then brings it back from there instead of loading it. At the first
; start, and again before each program: the previous line (prev, for
; "!") is in the file, so it comes back with CLI
rx_keep:
        jsr has_xd              ; (no xdos64: no REU, nothing put)
        bne @r
        ldx #.strlen(SHELL_FILE)
        stx rx_nlen
        dex
:       lda sh_file,x
        sta rx_name,x
        dex
        bpl :-
        lda #<keep_end          ; CLI, its prev and bst (MEM_TPA, not
        sta rx_end              ;  TXTTAB: a program may have moved it;
        lda #>keep_end          ;  CLI is loaded there)
        sta rx_end+1
        lda #<MEM_TPA
        sta rx_start
        lda #>MEM_TPA
        sta rx_start+1
        xcall "rx_put"          ; (no REU: carry set, nothing kept)
@r:     rts

; has_xd: Z set when xdos64's stub is there ("XU")
has_xd: lda XSIG
        cmp #'X'
        bne :+
        lda XSIG+1
        cmp #'U'
:       rts

; ---------------------------------------------------------------------------
; Batch files (docs/COMMANDS.md, Batch files): NAME.BAT, numbered lines as
; CLI.APP's, each a command line; ; a note, - before a line: on whatever
; happens; %0-%9 the batch's name and its words. The file is loaded whole
; at BAT_BUF, again from the disk after each program (no REU copy: a
; batch edited meanwhile is seen, 2026-12-18); the line number
; run last is the bookmark. Its state, bst, outlasts a program in two
; places: in CLI's copy in the REU (rx_keep keeps it with CLI) and at
; MEM_BATKEEP, under the I/O (with a mark and a sum; page 2 is SCREEN's
; and the pointer's, docs/MEMORY.md): what CLI finds when it is back

BL_MAX  = 45                    ; "NAME ARGS" kept, at most (then a 0)
bs_mark = bst                   ; "B"
bs_sum  = bst+1                 ; the sum of the rest (bs_add)
bs_dev  = bst+2                 ; the batch's drive; 0: none running;
                                ;  BS_CMDS: commands after a ;, in bs_line
bs_last = bst+3                 ; the number of the line run last
bs_off  = bst+5                 ; the next line: its place in the file,
bs_nxt  = bst+7                 ;  its number (the seek, with BS_SEEK)
bs_flag = bst+9                 ; BS_SEEK, BS_ON
bs_line = bst+10                ; the name and the words after it, a 0
BS_N    = 10 + BL_MAX + 1
        .assert <BAT_BUF = 0, error, "BAT_BUF: on a page"
BS_SEEK = $80                   ; the file in memory as when bs_off was kept
BS_ON   = $40                   ; this line started with "-": on anyway
BK_BAT  = MEM_BATKEEP           ; bst's copy (under the I/O: bk_on)
BK_LINE = MEM_BATKEEP + BS_N    ; the last program's line, 32 bytes, a 0
        .assert BK_LINE + 33 = MEM_BATKEEP_END + 1, error, "batch: MEM_BATKEEP"
P_IORAM = $34                   ; R6510: all RAM (the RAM under the I/O)
k_batch = k_state+1             ; (KEEP, CLI's) a batch ran the program

; bt_cmd: ". NAME ARGS" (EXECUTE is defined so): the batch started
bt_cmd: jsr bs_copy
        lda #<txt_rest
        ldy #>txt_rest
        bcs @msg
        lda #<txt_noname
        ldy #>txt_noname
        ldx bs_line
        beq @msg
        lda drive
        jsr bt_begin
        bcc @r
        lda #<txt_nobat
        ldy #>txt_nobat
@msg:   jmp puts
@r:     rts

; bs_copy: the rest of the line, from Y, to bs_line, X its length; carry
; set when it is too long
bs_copy:
        ldx #0
:       lda line,y
        sta bs_line,x
        beq :+
        iny
        inx
        cpx #BL_MAX+1
        bcc :-
        rts
:       clc
        rts

; bt_startup: at CLI's first start, STARTUP.BAT from its drive, if there;
; not with C= held
bt_startup:
        lda #0
        sta bs_dev
        lda SHFLAG
        and #2                  ; (C=)
        bne @r
        ldx #7
:       lda txt_st,x
        sta bs_line,x
        dex
        bpl :-
        lda sh_drive
        jmp bt_begin
@r:     rts

; bt_begin: start the batch bs_line from drive A: its file loaded; carry
; set when it is not there (no batch then)
bt_begin:
        sta bs_dev
        jsr bt_file
        bcs @no
        lda #0
        sta bs_flag
        sta bs_last
        sta bs_last+1
        sta cerr
        sta bs_off              ; (no seek to the first line)
        sta bs_off+1
        lda #$FF
        sta bs_nxt+1
        clc
        rts
@no:    lda #0
        sta bs_dev
        rts

; bt_file: NAME.BAT (bs_line's first word) from bs_dev, loaded at BAT_BUF;
; carry set when not
bt_file:
        ldx #0
:       lda bs_line,x
        beq :+
        cmp #' '
        beq :+
        sta exp,x
        inx
        cpx #13
        bcc :-
        rts                     ; (too long: carry set)
:       ldy #0
:       lda bat_ext,y
        sta exp,x
        inx
        iny
        cpy #4
        bne :-
        txa
        ldx #<exp
        ldy #>exp
        jsr SETNAM
        lda bs_dev
        ldx #<BAT_BUF
        ldy #>BAT_BUF
        ; (on into fload)

; fload: the file named (SETNAM) from drive A to X/Y, not to its own
; address; carry clear: p its end, two 0s put after it; set: not loaded
; (the drive's error read, so its light stops)
fload:  stx p
        sty p+1
        sta fdev
        jsr there_a
        bcs @r
        lda #1
        ldx fdev
        ldy #0
        jsr SETLFS
        lda MSGFLG              ; no SEARCHING or LOADING
        pha
        lda #0
        sta MSGFLG
        ldx p
        ldy p+1
        jsr LOAD
        stx p
        sty p+1
        pla                     ; (keeps the carry)
        sta MSGFLG
        bcs @err
        lda STATUS
        and #$BF
        bne @err
        tay                     ; two 0s after it: it ends even if cut
        sta (p),y
        iny
        sta (p),y
        clc
@r:     rts
@err:   lda #0
        jsr SETNAM
        lda #15
        ldx fdev
        tay
        jsr SETLFS
        jsr OPEN
        bcs @c
        ldx #15
        jsr CHKIN
        bcs @c
:       jsr CHRIN
        cmp #KEY_RETURN
        beq @c
        jsr READST
        beq :-
@c:     jsr CLRCHN
        lda #15
        jsr CLOSE
        sec
        rts

; adv: p at the next line (past this one's 0)
adv:    ldy #4
:       lda (p),y
        beq :+
        iny
        bne :-
:       iny
        tya
        clc
        adc p
        sta p
        bcc :+
        inc p+1
:       rts

; p_sp: Y past the spaces at (p)
p_sp:   lda (p),y
        cmp #' '
        bne :+
        iny
        bne p_sp
:       rts

; bt_step: in the loop, a batch running: after a command's error (cerr,
; unless its line started with -) or RUN/STOP, stopped (told); else its
; next line (the first with a higher number than the one run last), its
; %N put in, shown after the prompt, is the line: carry clear, Y = 0, A
; its first character. Carry set: none (the end: the batch is done)
bt_step:
        lda bs_dev
        beq @none
        bpl @bat
        lda cerr                ; CMD ; CMD: the next one, unless the last
        bne @left               ;  had an error, or RUN/STOP
        jsr STOP
        beq @left
        ldx #BL_MAX
:       lda bs_line,x
        sta line,x
        dex
        bpl :-
        inx
        stx bs_dev
        ldy #0
        jsr split
        beq bt_step             ; (nothing between two ;)
        jmp @show
@left:  jmp bt_left
@none:  sec
        rts
@bat:
        lda cerr
        beq :+
        bit bs_flag
        bvs :+
        jmp bt_err
:       jsr STOP
        bne @find
        lda #<txt_btbrk
        ldy #>txt_btbrk
        jmp bt_msg
@find:  bit bs_flag             ; the file not loaded again: the next
        bpl @scan               ;  line's place first (the seek), if it is
        lda bs_off              ; (BAT_BUF on a page)
        sta p
        clc
        lda #>BAT_BUF
        adc bs_off+1
        sta p+1
        ldy #1
        lda (p),y
        beq @scan
        iny
        lda (p),y
        cmp bs_nxt
        bne @scan
        iny
        lda (p),y
        cmp bs_nxt+1
        beq @got
@scan:  lda #<BAT_BUF           ; else from the start: the first line
        sta p                   ;  with a higher number
        lda #>BAT_BUF
        sta p+1
@sl:    ldy #1
        lda (p),y
        beq @end
        iny
        lda bs_last
        cmp (p),y
        iny
        lda bs_last+1
        sbc (p),y
        bcc @got
        jsr adv
        jmp @sl
@end:   lda #0                  ; the end: done
        sta bs_dev
        sec
        rts
@got:   ldy #2
        lda (p),y
        sta bs_last
        iny
        lda (p),y
        sta bs_last+1
        ldx #BL_MAX             ; the words for %N: put_word's (line, ast)
:       lda bs_line,x
        sta line,x
        dex
        bpl :-
        inx
        stx ast
        lda bs_flag
        and #<~BS_ON
        sta bs_flag
        ldy #4
        jsr p_sp
        cmp #'-'
        bne :+
        lda bs_flag
        ora #BS_ON
        sta bs_flag
        iny
        jsr p_sp
:       ldx #0                  ; X: in exp
@c:     lda (p),y
        beq @ce
        iny
        cmp #'%'
        bne @put
        lda (p),y
        sec
        sbc #'0'
        cmp #10
        bcs @pc
        iny
        sta wn
        jsr put_word
        jmp @c
@pc:    lda #'%'
@put:   jsr put
        jmp @c
@ce:    jsr to_line             ; (X kept: put's)
        jsr adv                 ; the next line's place and number
        lda p
        sta bs_off
        lda p+1
        sec
        sbc #>BAT_BUF
        sta bs_off+1
        ldy #2
        lda (p),y
        sta bs_nxt
        iny
        lda (p),y
        sta bs_nxt+1
        lda bs_flag
        ora #BS_SEEK
        sta bs_flag
        lda line
        beq @nx                 ; an empty line, a note: the next
        cmp #';'
        bne :+
@nx:    jmp @find
:
@show:  jsr prompt              ; shown as if typed
        lda #<line
        ldy #>line
        jsr puts
        lda #KEY_RETURN
        jsr CHROUT
        lda #0
        sta cerr
        tay
        lda line
        clc
        rts

; bt_left: the commands not run after an error or RUN/STOP, told
bt_left:
        lda #<txt_left
        ldy #>txt_left
        jsr puts
        lda #<bs_line
        ldy #>bs_line
        jsr puts
        jmp bt_off

; split: Y at a command in line: when a ; follows it (first, or after a
; space; not in quotes), the line ends there and the rest is kept as
; bs_line, bs_dev BS_CMDS, so it outlasts a program as a batch's state
; does (bt_step runs it). Back: Y as it was, A the command (Z set: none);
; carry set when the rest is too long (told)
BS_CMDS = $80
split:  sty num
        jsr w_arg
@s:     jsr w_ch
        cmp #0
        beq @r
        cmp #';'
        bne @n
        bit wq                  ; (in quotes)
        bmi @n
        cpy num
        beq @f
        lda line-1,y
        cmp #' '
        beq @f
@n:     iny
        bne @s
@f:     sty cnt
        iny
        jsr skip_sp
        jsr bs_copy
        bcc :+
        lda #<txt_rest
        ldy #>txt_rest
        jsr puts
        sec
        rts
:       lda #0
        sta bs_flag
        sta cerr
        txa
        beq :+                  ; (a ; at the end: nothing more)
        lda #BS_CMDS
:       sta bs_dev
        ldy cnt                 ; the line's end, the spaces before it too
:       lda #0
        sta line,y
        cpy num
        beq @r
        dey
        lda line,y
        cmp #' '
        beq :-
@r:     ldy num
        clc
        lda line,y
        rts

; bt_msg: the text A/Y, NAME.BAT and the line's number: the batch stopped
bt_err: bit bs_dev
        bpl :+
        jmp bt_left
:
        lda #<txt_bterr
        ldy #>txt_bterr
bt_msg: jsr puts
        ldx #0
:       lda bs_line,x
        beq :+
        cmp #' '
        beq :+
        jsr CHROUT
        inx
        bne :-
:       lda #<bat_ext
        ldy #>bat_ext
        jsr puts
        ldx bs_last
        lda bs_last+1
        jsr LINPRT
bt_off: lda #KEY_RETURN
        jsr CHROUT
        lda #0
        sta bs_dev
        sec
        rts

; bs_add: A = the sum of bst's bytes after the mark and the sum
bs_add: lda #0
        ldx #BS_N-1
        clc
:       adc bst,x
        dex
        cpx #1
        bne :-
        rts

; bk_on: the RAM under the I/O in (interrupts off) for BK_BAT, BK_LINE;
; bk_off: back as it was
bk_on:  sei
        lda R6510
        sta bk_p
        lda #P_IORAM
        sta R6510
        rts
bk_off: lda bk_p
        sta R6510
        cli
        rts

; bt_prog: before a program: the state kept (bst, its copy at BK_BAT), and
; the line (for NAME.BAT when NAME is not there: bt_nf)
bt_prog:
        jsr bk_on
        lda bs_dev
        sta k_batch
        beq :++
        jsr bs_add
        sta bs_sum
        lda #'B'
        sta bs_mark
        ldx #BS_N-1
:       lda bst,x
        sta BK_BAT,x
        dex
        bpl :-
:       lda #0
        sta BK_LINE+32
        ldx #31
:       lda BUF,x
        sta BK_LINE,x
        dex
        bpl :-
        jmp bk_off

; bs_load: bst as kept, CLI's own (from the REU) or else BK_BAT's; Z set
; when it is valid
bs_load:
        jsr bs_ok
        beq bs_r
        jsr bk_on
        ldx #BS_N-1
:       lda BK_BAT,x
        sta bst,x
        dex
        bpl :-
        jsr bk_off
bs_ok:  jsr bs_add
        cmp bs_sum
        bne bs_r
        lda bs_mark
        cmp #'B'
bs_r:   rts

; bt_nf: back from a program that was not there (FILE NOT FOUND): NAME.BAT,
; when it is, runs instead (carry clear; a batch running is replaced);
; else carry set. First cerr cleared: in BSS, past what rx_keep keeps, so
; after a program it holds what the program left there
bt_nf:  lda #0
        sta cerr
        lda ended
        cmp #$F4
        bne @no
        sta bs_mark             ; (CLI's bst spoilt: bs_load takes BK_BAT's)
        jsr bk_on
        ldx #32
:       lda BK_LINE,x
        sta bs_line,x
        dex
        bpl :-
        jsr bk_off
        lda k_dev
        jmp bt_begin
@no:    sec
        rts

; bt_back: back from a program a batch ran: the state again, the file
; again from the disk (the program may have changed it: txed64 on the
; batch itself; so no seek: its place may be another line now); a
; program's error stops it (told), unless its line started with -
bt_back:
        lda k_batch
        beq @off
        jsr bs_load
        bne @lost
        lda ended
        cmp #$80
        beq @go
        bit bs_flag
        bvs @go
        jmp bt_err
@go:    lda bs_dev
        bmi @r                  ; (CMD ; CMD: no file)
        lda bs_flag
        and #<~BS_SEEK
        sta bs_flag
        jsr bt_file
        bcc @r
@lost:  lda #<txt_lost
        ldy #>txt_lost
        jsr puts
        lda #0
@off:   sta bs_dev
@r:     rts

txt_st:    .byte "STARTUP", 0
bat_ext:   .byte ".BAT ", 0
txt_bterr: .byte "-- ERROR IN ", 0
txt_btbrk: .byte "-- BREAK IN ", 0
txt_left:  .byte "-- NOT RUN: ", 0
txt_rest:  .byte "?LINE TOO LONG", KEY_RETURN, 0
txt_lost:  .byte "-- BATCH LOST", KEY_RETURN, 0
txt_nobat: .byte "?NO BATCH FILE", KEY_RETURN, 0

xd_emb: .incbin "xdosemb.bin"
XD_EMB_N = * - xd_emb
.endif
