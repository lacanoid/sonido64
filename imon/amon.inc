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
        lda #<INFO_BUF
        sta cmds
        lda #>INFO_BUF
        sta cmds+1
        inc info
@r:     rts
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
        cmp #'"'                ; a quoted name, or one of CLI's own
        beq @no
        ldx #ownlen-1
:       cmp own,x
        beq @no
        dex
        bpl :-
:       lda line,y              ; the word's end
        beq :+
        cmp #' '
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
:       ldx #0                  ; the definition, to tmpl
:       lda (p),y
        sta tmpl,x
        beq :+
        iny
        inx
        cpx #LINE_MAX
        bcc :-
        lda #0
        sta tmpl,x
:       ldx #0                  ; X: in exp
        ldy #0                  ; Y: in tmpl
        sty used
@t:     lda tmpl,y
        beq @tend
        cmp #'%'
        bne @ch
        inc used
        iny
        lda tmpl,y
        sec
        sbc #'1'
        cmp #9
        bcs :+
        sta wn                  ; %1-%9: a word
        iny
        stx xb
        jsr put_word
        lda tmpl,y              ; %1[TEXT]: TEXT when the word is not
        cmp #'['                ;  there (HELP: %1[HELP].MD)
        bne @t
        cpx xb
        bne @sk
@df:    iny
        lda tmpl,y
        beq @t
        cmp #']'
        beq @de
        jsr put
        jmp @df
@sk:    iny
        lda tmpl,y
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
@done:  lda #0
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
:       lda line,y
        beq :+
        jsr put
        iny
        bne :-
:       ldy sv
        rts

; put_word: its word wn (0: the first)
put_word:
        sty sv
        ldy ast
        lda wn
        sta cnt
@w:     lda cnt
        beq @copy
:       lda line,y              ; past a word
        beq @r
        cmp #' '
        beq :+
        iny
        bne :-
:       jsr skip_sp
        dec cnt
        jmp @w
@copy:  lda line,y
        beq @r
        cmp #' '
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

; spec: a drive before a program's name: "*:" CLI's own, "8:" drive 8;
; ldev the drive to load from (else the current one), Y past it
spec:   lda drive
        sta ldev
        lda line,y
        cmp #'*'
        bne @num
        lda line+1,y
        cmp #':'
        bne @r
        lda sh_drive
        sta ldev
        iny
        iny
@r:     rts
@num:   sty sv
        lda #0
        sta num
:       lda line,y
        sec
        sbc #'0'
        cmp #10
        bcs :+
        sta cnt                 ; num = num * 10 + digit
        lda num
        asl a
        asl a
        adc num
        asl a
        adc cnt
        sta num
        iny
        bne :-
:       cpy sv                  ; digits, then ":", a drive 8-30
        beq @back
        lda line,y
        cmp #':'
        bne @back
        lda num
        cmp #8
        bcc @back
        cmp #31
        bcs @back
        sta ldev
        iny
        rts
@back:  ldy sv
        rts

; dir_pip: Y at "$": with a switch after it (/B, /L: "/", a letter, then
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
        lda line+1,y            ; then none
        sec
        sbc #'A'
        cmp #26
        bcc @f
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
        iny
:       lda line,y
        beq :+
        jsr put
        iny
        bne :-
:       sta exp,x
        tax                     ; (0) the line it makes is the line
:       lda exp,x
        sta line,x
        beq :+
        inx
        bne :-
:       ldy #0
        sec
        rts
@no:    ldy sv
        clc
        rts
dp_txt: .byte "*:PIP $"
dp_n = * - dp_txt

; dir_name: Y at "$": the directory's name in exp ("$", "$:PATTERN", or
; "$" and the rest when it has a ":", as "$//DIR/:*"), nlen its length
dir_name:
        lda #'$'
        sta exp
        ldx #1
        iny
        jsr skip_sp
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
:       lda line,y
        beq @e
        jsr put
        iny
        bne :-
@e:     stx nlen
        rts

; cmd_type: "T NAME": the file shown as it is (PETSCII text)
cmd_type:
        jsr skip_sp
        sty sv
        ldx #0                  ; the name's length
:       lda line,y
        beq :+
        iny
        inx
        bne :-
:       txa
        bne :+
        lda #<txt_noname
        ldy #>txt_noname
        jmp puts
:       pha
        lda sv
        clc
        adc #<line
        tax
        lda #>line
        adc #0
        tay
        pla
        jsr SETNAM
        jsr there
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
        bne @r
        iny
        iny
        jsr ag_sp
        bne @r
        pla                     ; (not run: the line HELP NAME instead)
        pla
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
        iny
        cpy k_len
        bcc :-
:       lda #0
        sta line,x
        tay
        lda line
        jmp cmd_line
@r:     rts

; tq_b: a byte of the file (Z set when 0); at its end, or an error,
; from tmpl_q's depth to tq_none, or the drive's status
tq_b:   jsr CHRIN
        ldy STATUS
        bne :+
        cmp #0
        rts
:       ldx sv
        txs
        tya
        and #$BF
        beq tq_none
        jsr tq_end              ; not there, or the drive failed: its
        lda #0                  ;  status
        jsr SETNAM
        jmp open15
tq_none:
        jsr tq_end
        lda #<txt_notmpl
        ldy #>txt_notmpl
        jmp puts
tq_end: jsr CLRCHN
        lda #2
        jmp CLOSE
tq_nodrv:
        jsr tq_end
        lda #<txt_nodrv
        ldy #>txt_nodrv
        jmp puts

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
        beq tq_help
        cmp #'?'
        bne @r
        iny
        jsr ag_sp
        bne @r
        pla                     ; (not run: back to the loop)
        pla
        jsr tq_show
        jmp loop
@r:     rts
tq_show:
        lda ldev                ; NAME, or NAME.R64 when NAME is not there
        sta k_dev
        jsr sh_r64
        lda k_len
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda ldev
        jsr there_a
        bcs tq_nodrv
        lda #2
        ldx ldev
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs tq_nodrv
        ldx #2
        jsr CHKIN
        bcs tq_nodrv
        tsx
        stx sv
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
        lda #KEY_RETURN
        jmp CHROUT
@mis:   cpx #2                  ; REMX of another kind, or the SYS line:
        bcs @sk                 ;  the next line; any other: the end
        cmp #$9E
        bne @none
@sk:    jsr tq_b
        bne @sk
        beq @line
@none:  jmp tq_none

tq_mark: .byte TOK_REM, "X ??"  ; a template line's first 5 bytes

ARGS_MASK_AT = ARG_MASK         ; the switches, left for the program
        .include "args.inc"

        .include "amon_info.inc" ; the built-in set (data/amon/amon.app.txt)

own:    .byte "$@#?"            ; CLI's own commands: never looked up
ownlen = * - own
hl_txt: .byte "HELP "           ; NAME /? (tq_help)
hl_n = * - hl_txt

info_name: .byte INFO_FILE
txt_ambig:   .byte "?WHICH ONE", KEY_RETURN, 0
txt_noname:  .byte "?FILE NAME", KEY_RETURN, 0
txt_notmpl:  .byte "NO TEMPLATE", KEY_RETURN, 0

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
ldev:   .res 1                  ; the drive a program is loaded from
nlen:   .res 1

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
xd_put: lda XSIG
        cmp #'X'
        bne @put
        lda XSIG+1
        cmp #'U'
        beq @r
@put:   lda #<xd_emb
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
        lda XSIG                ; (no xdos64: no REU, nothing put)
        cmp #'X'
        bne @r
        lda XSIG+1
        cmp #'U'
        bne @r
        ldx #.strlen(SHELL_FILE)
        stx rx_nlen
        dex
:       lda sh_file,x
        sta rx_name,x
        dex
        bpl :-
        lda #<prev_end          ; CLI and its prev (MEM_TPA, not TXTTAB:
        sta rx_end              ;  a program may have moved it; CLI is
        lda #>prev_end          ;  loaded there)
        sta rx_end+1
        lda #<MEM_TPA
        sta rx_start
        lda #>MEM_TPA
        sta rx_start+1
        xcall "rx_put"          ; (no REU: carry set, nothing kept)
@r:     rts

xd_emb: .incbin "xdosemb.bin"
XD_EMB_N = * - xd_emb
.endif
