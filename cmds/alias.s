; ===========================================================================
; alias - CLI's defined commands from the shell (docs/COMMANDS.md, ALIAS;
; the user, 2026-12-29: "add (external) cli command alias to set and show
; cli defined commands, possibly load or merge another set of commands. it
; can update cli.app"):
;
;   ALIAS             the commands: the name, what it runs
;   ALIAS NAME        that one (else those that start so)
;   ALIAS NAME WHAT   NAME set: WHAT as CLI.APP has it ($%, *:PIP % /M;
;                     NAME=WHAT too)
;   ALIAS /D NAME     NAME taken out
;   ALIAS /M FILE     merged: FILE's commands put in, over the same names
;   ALIAS /L [FILE]   the set changed for FILE's; none: CLI's own again
;   ALIAS /S FILE     the set saved as FILE too
;
; A switch comes first: what a command runs may end with one of its own.
; FILE: a program file as CLI.APP (.APP added), on the current drive (9:NAME
; another), then where CLI.APP is.
;
; CLI.APP is read whole to SET, its lines taken out and put in there (its
; notes, title and letters stay), and written as CLI.NEW; that one good, the
; old is scratched and the new renamed. CLI reads it when it comes back.
; ===========================================================================

        .include "sys.inc"
        .include "curdrv.inc"
        .include "proginfo.inc"
HM_NOCODE = 1                   ; (home's names; the paths made here)
        .include "home.inc"

.define ALIAS_VERSION "0.01"

KEY_RETURN = $0D
TOK_REM = $8F                   ; a resource line: REMX and a space
RES_AT  = $A000                 ; the address the file says (tools/lines.py)
SET     = $3000                 ; CLI.APP (after BSS)
SET_MAX = $4000 - $2F00 - 2     ; what CLI has room for (INFO_BUF, BAT_BUF)
FBUF    = $5000                 ; the other file
NM_MAX  = 16                    ; a name
TX_MAX  = 200                   ; a line's text
LF      = 2
LF_C    = 15

        .segment "ZEROPAGE"
p:      .res 2
q:      .res 2
r:      .res 2

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIOATKH #T", "NAME,COMMAND/F,/D,/M,/L,/S"

        .segment "CODE"

start:  tsx
        stx sp_save
        cur_drive
        sta cdrv
        lda FA                  ; CLI's drive (KEEP's), else the program's
        bit BUF
        bmi :+
        ldx k_sig
        cpx #'S'
        bne :+
        lda k_shdev
:       cmp #8
        bcs :+
        lda #8
:       sta sdrv
        jsr get_set
        lda BUF
        bmi list                ; (a token: run from BASIC)
        ldy COUNT
        jsr skip
        beq list
        cmp #'/'
        bne st_nm
        iny
        lda BUF,y
        sta sw
        iny
        jsr skip
        ldx #SW_N-1
:       lda sw_c,x
        cmp sw
        beq st_sw
        dex
        bpl :-
bad:    ldx #t_bad-t_msg
        jmp fail
st_sw:  lda sw_h,x
        pha
        lda sw_l,x
        pha
        rts
st_nm:  jsr name
        jsr skip
        cmp #'='                ; NAME=WHAT
        bne :+
        iny
        jsr skip
:       lda BUF,y
        beq show
; NAME WHAT: set
        ldx nl                  ; the text: the name, a space, the rest
:       lda nm-1,x
        sta tx-1,x
        dex
        bne :-
        ldx nl
        lda #' '
:       sta tx,x
        inx
        lda BUF,y
        beq :+
        iny
        bne :-
:       stx tl
        jsr put
        jsr save
        jsr find
        jmp line

; ---------------------------------------------------------------------------
; list: all of them; show: nm, else those that start with it
list:   lda #0
        sta nl
        beq sh1
show:   jsr find
        bcs sh1
        jmp line
sh1:    lda #0
        sta cnt
        jsr first
@l:     beq @e
        jsr starts
        bcs @n
        inc cnt
        jsr line
        jsr more
        beq @x
@n:     jsr next
        jmp @l
@e:     lda cnt
        beq not
@x:     rts
not:    ldx #t_not-t_msg
        jmp fail

; line: the command line at p: its name, at column 11 what it runs
line:   jsr at
        ldx #0
@n:     lda (p),y
        beq @cr
        cmp #' '
        beq @g
        jsr CHROUT
        iny
        inx
        bne @n
@g:     lda #' '
        jsr CHROUT
        inx
        cpx #10
        bcc @g
:       iny                     ; past the spaces
        lda (p),y
        cmp #' '
        beq :-
@t:     lda (p),y
        beq @cr
        jsr CHROUT
        iny
        bne @t
@cr:    lda #KEY_RETURN
        jmp CHROUT

; ---------------------------------------------------------------------------
; the switches (Y at what follows; A its first character, Z none)
sw_del: jsr lda_y
        beq @bad
        jsr name
        jsr find
        bcs not
        jsr del
        jsr save
        ldx #0
:       lda nm,x
        jsr CHROUT
        inx
        cpx nl
        bne :-
        ldx #t_gone-t_msg
        jmp msgr
@bad:   jmp bad

sw_mrg: jsr lda_y
        bne :+
        jmp bad
:
        jsr fname
        jsr get_f
        jmp merge

sw_lod: jsr lda_y
        beq @own
        jsr fname
        jsr get_f
        jmp @cl
@own:   lda #<own_set
        ldx #>own_set
        sta fb
        stx fb+1
@cl:    jsr first               ; the commands out
        beq merge
        jsr del
        jmp @cl
merge:  lda fb
        sta q
        lda fb+1
        sta q+1
        lda #0
        sta cnt
@l:     lda q+1                 ; (not a resource: no end)
        cmp #$A0
        bcs @e
        ldy #1                  ; FILE's lines, those that are commands
        lda (q),y
        beq @e
        jsr swapq
        jsr is_cmd
        jsr swapq
        bcs @n
        ldx #0                  ; to tx, its name to nm
@t:     lda (q),y
        sta tx,x
        beq :+
        iny
        inx
        cpx #TX_MAX
        bcc @t
:       stx tl
        ldx #0
:       lda tx,x
        beq :+
        cmp #' '
        beq :+
        sta nm,x
        inx
        cpx #NM_MAX
        bcc :-
:       stx nl
        lda q                   ; (put's too)
        pha
        lda q+1
        pha
        jsr put
        pla
        sta q+1
        pla
        sta q
        inc cnt
@n:     jsr swapq
        jsr adv
        jsr swapq
        jmp @l
@e:     lda cnt
        beq @no
        jsr save
        ldx cnt                 ; 9 COMMANDS IN CLI.APP
        lda #0
        jsr LINPRT
        ldx #t_put-t_msg
        jmp msgr
@no:    ldx #t_none-t_msg
        jmp fail

sw_sav: jsr lda_y
        bne :+
sw_bad: jmp bad
:       jsr fname
        lda fdrv
        jsr there
        jsr links
        lda #0
        jsr fn_mk               ; (a file there: the drive says so)
        lda fdrv
        jsr write
        bcs @e
        ldx #t_saved-t_msg
        jmp msgr
@e:     jmp err

lda_y:  lda BUF,y
        rts

swapq:  ldx #1                  ; p and q changed over (A lost, Y and C kept)
:       lda p,x
        pha
        lda q,x
        sta p,x
        pla
        sta q,x
        dex
        bpl :-
        rts

; ---------------------------------------------------------------------------
; The set's lines, at p. first, next: p at the first, the next command line,
; Z set at the end; at: Y at its text
first:  lda #<SET
        sta p
        lda #>SET
        sta p+1
        jmp fr1
next:   jsr adv
fr1:    ldy #1
        lda (p),y
        beq fr9
        jsr is_cmd
        bcs next
        lda #1
fr9:    rts
at:     ldy #7
:       lda (p),y
        cmp #' '
        bne :+
        iny
        bne :-
:       rts

; is_cmd: the line at p: carry clear when it is a command, Y at its text
is_cmd: ldy #4
        lda (p),y
        cmp #TOK_REM
        bne @no
        iny
        lda (p),y
        cmp #'X'
        bne @no
        jsr at
        cmp #'A'
        bcc @no
        cmp #'Z'+1
        rts
@no:    sec
        rts

; adv: p past its line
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

; starts: carry clear when the text at p, Y starts with nm (Y past it)
starts: ldx #0
:       cpx nl
        beq :+
        lda (p),y
        cmp nm,x
        bne @no
        iny
        inx
        bne :-
:       clc
        rts
@no:    sec
        rts

; find: nm's line: carry clear, p there; else carry set, p at the end.
; ln the number of the line before the end
find:   jsr first
@l:     beq @no
        jsr starts
        bcs @n
        lda (p),y               ; the whole name
        beq @yes
        cmp #' '
        beq @yes
@n:     jsr next
        jmp @l
@yes:   clc
        rts
@no:    sec
        rts

; put: tx (tl) in nm's place, else at the end, ten more than the last
put:    lda #<SET               ; the last line's number, any line's
        sta p
        lda #>SET
        sta p+1
@w:     ldy #1
        lda (p),y
        beq :+
        iny
        lda (p),y
        sta num
        iny
        lda (p),y
        sta num+1
        jsr adv
        jmp @w
:       jsr find
        bcs @new
        ldy #2
        lda (p),y
        sta num
        iny
        lda (p),y
        sta num+1
        jsr del
        jmp ins
@new:   lda num
        clc
        adc #10
        sta num
        bcc ins
        inc num+1
; ins: a line before p, num and tx: the rest up by its length
ins:    lda tl
        clc
        adc #8                  ; link, number, REMX and its space, the 0
        sta ll
        lda end
        clc
        adc ll
        tax
        lda end+1
        adc #0
        cpx #<(SET+SET_MAX)
        tay
        sbc #>(SET+SET_MAX)
        bcc :+
        ldx #t_full-t_msg
        jmp fail
:       stx r                   ; r the new end, q the old
        sty r+1
        lda end
        sta q
        lda end+1
        sta q+1
        stx end
        sty end+1
        ldy #0
@m:     lda q                   ; from the top, down to p
        cmp p
        bne :+
        lda q+1
        cmp p+1
        beq @in
:       lda q
        bne :+
        dec q+1
:       dec q
        lda r
        bne :+
        dec r+1
:       dec r
        lda (q),y
        sta (r),y
        jmp @m
@in:    lda #1                  ; (any link: links makes them)
        sta (p),y
        iny
        sta (p),y
        iny
        lda num
        sta (p),y
        iny
        lda num+1
        sta (p),y
        iny
        lda #TOK_REM
        sta (p),y
        iny
        lda #'X'
        sta (p),y
        iny
        lda #' '
        sta (p),y
        iny
        ldx #0
:       cpx tl
        beq :+
        lda tx,x
        sta (p),y
        iny
        inx
        bne :-
:       lda #0
        sta (p),y
        rts

; del: the line at p out, the rest down (p at the next one)
del:    lda p
        sta r
        sta sv
        lda p+1
        sta r+1
        sta sv+1
        jsr adv
        ldy #0
@m:     lda (p),y
        sta (r),y
        inc r
        bne :+
        inc r+1
:       inc p
        bne :+
        inc p+1
:       lda p
        cmp end
        bne @m
        lda p+1
        cmp end+1
        bne @m
        lda r
        sta end
        lda r+1
        sta end+1
        lda sv
        sta p
        lda sv+1
        sta p+1
        rts

; links: each line's, for RES_AT
links:  lda #<SET
        sta p
        lda #>SET
        sta p+1
@l:     ldy #1
        lda (p),y
        beq @r
        lda p
        sta q
        lda p+1
        sta q+1
        jsr adv
        ldy #0
        lda p
        sec
        sbc #<(SET-RES_AT)
        sta (q),y
        iny
        lda p+1
        sbc #>(SET-RES_AT)
        sta (q),y
        jmp @l
@r:     rts

; ---------------------------------------------------------------------------
; The files. get_set: CLI.APP to SET; not there: line 0 and CLI's own
get_set:
        lda sdrv
        jsr there
        lda #0
        ldy #n_app-n_txt
        jsr mk
        lda sdrv
        ldx #<SET
        ldy #>SET
        jsr load
        bcs @own
        jsr end_at              ; its end: after the two 0s
        lda end
        cmp #<(SET+SET_MAX+1)
        lda end+1
        sbc #>(SET+SET_MAX+1)
        bcs @big
        rts
@big:   ldx #t_full-t_msg
        jmp fail
@own:   lda #<own_set
        sta q
        lda #>own_set
        sta q+1
        ldx #STUB_N-1
:       lda stub,x
        sta SET,x
        dex
        bpl :-
        lda #<(SET+STUB_N)
        sta r
        lda #>(SET+STUB_N)
        sta r+1
        ldy #0
@c:     lda (q),y
        sta (r),y
        inc r
        bne :+
        inc r+1
:       inc q
        bne :+
        inc q+1
:       lda q
        cmp #<own_end
        bne @c
        lda q+1
        cmp #>own_end
        bne @c
; end_at: end = after the end's two 0s
end_at: lda #<SET
        sta p
        lda #>SET
        sta p+1
@l:     ldy #1
        lda (p),y
        beq @e
        jsr adv
        lda p+1
        cmp #>FBUF
        bcc @l
@e:     lda p
        clc
        adc #2
        sta end
        lda p+1
        adc #0
        sta end+1
        rts

; get_f: the file to FBUF, from the drive typed or the current one, else
; from where CLI.APP is
get_f:  lda #<FBUF
        sta fb
        lda #>FBUF
        sta fb+1
        lda fdrv
        jsr there
        lda #0
        jsr fn_mk
        lda fdrv
        jsr load_f
        bcc @r
        lda fgiv                ; (a drive typed: there alone)
        bne @no
        lda #1
        jsr fn_mk
        lda sdrv
        jsr load_f
        bcc @r
@no:    ldx #t_nof-t_msg
        jmp fail
@r:     rts
load_f: ldx #<FBUF
        ldy #>FBUF
; load: nb (nbl) from drive A to X/Y, two 0s after it; carry set: not there
load:   stx p
        sty p+1
        pha
        lda nbl
        ldx #<nb
        ldy #>nb
        jsr SETNAM
        pla
        tax
        stx drv
        lda #1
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
        pla
        sta MSGFLG
        bcs @no
        lda STATUS
        and #$BF
        bne @no
        tay
        sta (p),y
        iny
        sta (p),y
        clc
        rts
@no:    lda #0                  ; the drive's answer read: its light
        sta nbl
        lda drv
        jsr cmd
        sec
        rts

; save: CLI.NEW written, CLI.APP scratched, the new one renamed
save:   jsr links
        lda #'S'
        ldy #n_new-n_txt
        jsr mk
        lda sdrv
        jsr cmd
        lda #0
        ldy #n_new-n_txt
        jsr mk
        lda sdrv
        jsr write
        bcc :+
        jsr err_s               ; the drive's words, kept
        lda #'S'
        ldy #n_new-n_txt
        jsr mk
        lda sdrv
        jsr cmd
        ldx #t_nosv-t_msg
        jmp fail
:       lda #'S'
        ldy #n_app-n_txt
        jsr mk
        lda sdrv
        jsr cmd
        lda #'R'
        ldy #n_ren-n_txt
        jsr mk
        lda sdrv
        jsr cmd
        bcs err
        rts
err:    jsr err_s
        jmp out
err_s:  ldx #0                  ; what the drive said
:       lda sb,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       lda #KEY_RETURN
        jmp CHROUT

; write: SET to nb (,P,W put after it) on drive A; the drive's answer:
; carry set, an error. The command channel stays open to the end: closing
; it closes the drive's files too
write:  sta drv
        ldx nbl
        ldy #0
:       lda t_pw,y
        sta nb,x
        inx
        iny
        cpy #4
        bne :-
        stx nbl
        lda #0
        jsr copn
        lda nbl
        ldx #<nb
        ldy #>nb
        jsr SETNAM
        lda #LF
        ldx drv
        tay
        jsr SETLFS
        jsr OPEN
        jsr stat                ; (refused: seen before the bytes go)
        bcs @c
        ldx #LF
        jsr CHKOUT
        bcs @c
        lda #<RES_AT
        jsr CHROUT
        lda #>RES_AT
        jsr CHROUT
        lda #<SET
        sta p
        lda #>SET
        sta p+1
@b:     ldy #0
        lda (p),y
        jsr CHROUT
        inc p
        bne :+
        inc p+1
:       lda p
        cmp end
        bne @b
        lda p+1
        cmp end+1
        bne @b
        jsr CLRCHN
        lda #LF
        jsr CLOSE
        jsr stat
        jmp cclo
@c:     lda #LF
        jsr CLOSE
        sec
cclo:   php                     ; the command channel closed, C kept
        lda #LF_C
        jsr CLOSE
        plp
        rts

; cmd: nb (nbl) to drive A's command channel, its answer to sb; carry set
; when it is an error (20 or more)
cmd:    sta drv
        lda nbl
        jsr copn
        jsr stat
        jmp cclo
; copn: channel 15 opened to drv, with A characters of nb
copn:   ldx #<nb
        ldy #>nb
        jsr SETNAM
        lda #LF_C
        ldx drv
        ldy #15
        jsr SETLFS
        jmp OPEN
; stat: its answer
stat:   lda #'9'                ; (none: an error)
        sta sb
        ldy #1
        ldx #LF_C
        jsr CHKIN
        bcs @e
        ldy #0
@r:     jsr CHRIN
        cmp #KEY_RETURN
        beq @e
        sta sb,y
        iny
        cpy #39
        bcs @e
        lda STATUS
        beq @r
@e:     lda #0
        sta sb,y
        jsr CLRCHN
        lda sb
        cmp #'2'
        rts

; there: does drive A answer (talked to, one that is not there would hang)
there:  pha
        lda #0
        sta STATUS
        pla
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        bit STATUS
        bpl :+
        ldx #t_nodr-t_msg
        jmp fail
:       rts

; mk: nb = the letter A (0: none), home's path when CLI's drive has home
; (docs/INSTALL.md), n_txt+Y. mk_p: the letter and the path alone
mk:     sty sv
        jsr mk_p
        ldy sv
:       lda n_txt,y
        sta nb,x
        beq :+
        inx
        iny
        bne :-
:       stx nbl
        rts
mk_p:   ldx #0
        tay
        beq :+
        sta nb,x
        inx
:       lda HM_MARK
        cmp #HM_SET
        bne @n
        lda HM_DRV
        cmp sdrv
        bne @n
        lda #'/'
        sta nb,x
        inx
        sta nb,x
        inx
        ldy #0
:       cpy HM_LEN
        beq :+
        lda HM_PATH,y
        sta nb,x
        inx
        iny
        bne :-
:       ldy #0                  ; (its folder SYSTEM)
:       lda n_sys,y
        beq :+
        sta nb,x
        inx
        iny
        bne :-
:       lda #':'
        bne @c
@n:     tya                     ; no home: a command wants its ":"
        beq @r
        lda #':'
@c:     sta nb,x
        inx
@r:     rts

; fname: the file at BUF+Y: fdrv its drive (9:NAME; fgiv: typed), fn, .APP
; put after a name without a "."
fname:  lda cdrv
        sta fdrv
        lda #0
        sta fgiv
        sta num
        sty sv
@d:     lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs @c
        pha
        lda num                 ; num = num * 10 + it
        asl a
        asl a
        adc num
        asl a
        sta num
        pla
        clc
        adc num
        sta num
        iny
        bne @d
@c:     lda BUF,y
        cmp #':'
        bne @n
        lda num
        cmp #8
        bcc @n
        cmp #31
        bcs @n
        sta fdrv
        inc fgiv
        iny
        bne @t
@n:     ldy sv
@t:     ldx #0
        stx num
@l:     lda BUF,y
        beq @e
        cmp #' '
        beq @e
        cmp #'"'
        beq @s
        cmp #'.'
        bne :+
        inc num
:       sta fn,x
        inx
        cpx #40
        bcs @e
@s:     iny
        bne @l
@e:     txa
        beq @bad
        lda num
        bne @r
        ldy #0
:       lda t_ext,y
        sta fn,x
        inx
        iny
        cpy #4
        bne :-
@r:     stx fnl
        rts
@bad:   jmp bad

; fn_mk: nb = fn; A = 1: where CLI.APP is
fn_mk:  ldx #0
        tay
        beq :+
        lda #0
        jsr mk_p
:       ldy #0
:       lda fn,y
        sta nb,x
        inx
        iny
        cpy fnl
        bne :-
        stx nbl
        rts

; name: BUF+Y to nm (nl), Y after it; a letter first
name:   ldx #0
        lda BUF,y
        cmp #'A'
        bcc @bad
        cmp #'Z'+1
        bcs @bad
:       lda BUF,y
        beq :+
        cmp #' '
        beq :+
        cmp #'='
        beq :+
        cpx #NM_MAX
        bcs @bad
        sta nm,x
        inx
        iny
        bne :-
:       stx nl
        rts
@bad:   ldx #t_name-t_msg
; fail: the text at t_msg+X, the end
fail:   jsr msgr
out:    ldx sp_save
        txs
        rts

; skip: Y past the spaces, A there; Z set at the line's end
skip:   lda BUF,y
        cmp #' '
        bne :+
        iny
        bne skip
:       cmp #0
        rts

msgr:   lda t_msg,x
        beq :+
        jsr CHROUT
        inx
        bne msgr
:       lda #KEY_RETURN
        jmp CHROUT

        .include "more.inc"

        .segment "RODATA"
SW_N = 4
sw_c:   .byte "DMLS"
sw_l:   .byte <(sw_del-1), <(sw_mrg-1), <(sw_lod-1), <(sw_sav-1)
sw_h:   .byte >(sw_del-1), >(sw_mrg-1), >(sw_lod-1), >(sw_sav-1)
n_txt:
n_app:  .byte "CLI.APP", 0
n_sys:  .byte "SYSTEM/", 0
n_new:  .byte "CLI.NEW", 0
n_ren:  .byte "CLI.APP=CLI.NEW", 0
t_ext:  .byte ".APP"
t_pw:   .byte ",P,W"
t_msg:
t_bad:  .byte "?BAD ARGUMENT (NAME WHAT, /D /M /L /S)", 0
t_name: .byte "?BAD NAME", 0
t_not:  .byte "?NO SUCH COMMAND", 0
t_none: .byte "?NO COMMANDS IN IT", 0
t_nof:  .byte "?FILE NOT FOUND", 0
t_full: .byte "?NO ROOM FOR MORE", 0
t_nodr: .byte "?NO DRIVE", 0
t_nosv: .byte "NOT SAVED", 0
t_gone: .byte " REMOVED", 0
t_put:  .byte " COMMANDS PUT IN CLI.APP", 0
t_saved: .byte "SAVED", 0
        .assert * - t_msg <= 256, error, "msgr: the texts in 256 bytes"
; line 0, as every resource file's, and CLI's own commands
stub:   .word 1 + 256, 0
        .byte $99, 34, "RUN64 RESOURCE", 34, ":", $80, 0
STUB_N = * - stub
        .include "amon_info.inc"
own_set = amon_set
own_end:

        .segment "BSS"
sp_save: .res 1
cdrv:   .res 1                  ; the current drive
sdrv:   .res 1                  ; CLI's
fdrv:   .res 1                  ; the file's
fgiv:   .res 1
drv:    .res 1
sw:     .res 1
cnt:    .res 1
end:    .res 2                  ; the set's, after its two 0s
fb:     .res 2                  ; the other set
num:    .res 2
ll:     .res 1
sv:     .res 2
nl:     .res 1
nm:     .res NM_MAX
tl:     .res 1
fnl:    .res 1
fn:     .res 48
nbl:    .res 1
nb:     .res 80
sb:     .res 40
tx:     .res TX_MAX+1
