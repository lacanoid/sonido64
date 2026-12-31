; ===========================================================================
; pip - the file tool (docs/PIP.md): copies, prints, lists, dumps files.
; run64's pip done again (docs/FROM-RUN64.md), its name, its arguments
; and /A kept.
;
;   PIP NAME            the file printed (control codes shown reversed)
;   PIP NAME /A         ... an ASCII file: ASCII <-> PETSCII, lower case
;   PIP NAME /N         ... each line's number before it (with /A too)
;   PIP NAME /H         its bytes, 8 a line, as Supermon's M: the address
;                       (a PRG: from its load address; else the offset),
;                       the hex, the characters
;   PIP NAME /M         a screen at a time, back and forth, as unix's less
;                       (pipmore.inc; CLI.APP's MORE)
;   PIP DEST=SRC        a copy (run64's order), or PIP SRC DEST (COPY's,
;   PIP SRC [TO] DEST    AmigaDOS's); N: before a name, drive N (9:NAME);
;                       DEST a drive alone (9:): the same name; SRC with
;                       * or ? copies each file it matches; /A converts;
;                       /F (force): a file of DEST's name scratched first
;                       (without it the drive's 63, FILE EXISTS, as before);
;                       /V: the copy read back and compared;
;                       /Q: each file asked first (Y, N, A all, Q stop)
;   PIP A=B+C+D         B, C, D joined into A (or B,C,D; PIP B C D A): a
;                       PRG's load address kept from the first file only
;   PIP 9:=A,B, PIP A B 9:  several sources to a drive: each copied
;   PIP $ [N:][PATTERN] the directory, the fake folders (separators,
;   PIP $ [N:]FOLDER/    common/fakedir.inc) as Bench shows them: the
;                       files in no folder, then each folder's line, its
;                       files under it; FOLDER/: that folder's files alone.
;                       /L: each PRG's load address and machine
;                       (common/loadaddr.inc); /B: each file read through,
;                       its size in bytes (and /L's)
;   PIP                 a loop at PIP>, a command a line, RETURN alone
;                       ends it (docs/DUP.md, Its prompt)
;
; The drive pip was loaded from (8 if lower), unless a name says N:.
; RUN/STOP breaks every long operation, SPACE pauses the output
; (common/more.inc). The error channel is read after every open and
; command: an answer of 20 or more is shown and the command ends (a copy's
; half-written file scratched). The directory is read once into memory
; (TAB, after the variables); a copy goes through CBUF, from TAB's end to
; $BFFF (BASIC's ROM switched out while it copies: 41.5 KB), read
; with CHRIN a buffer at a time (with JiffyDOS: LOADed whole when it fits).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "curdrv.inc"   ; cur_drive

.define PIP_VERSION "0.09"

.import __TABLE_RUN__
TAB      = __TABLE_RUN__        ; the directory read: 32 bytes an entry,
                                ;  from a page's start (pip.cfg)
CBUF_END = MEM_UNDERBASIC_END + 1 ; a copy's buffer: from TAB's end (cbuf)
TAB_MAX  = >CBUF_END - 8        ;  (the table's last page + 1, at most)

E_BLK  = 0                      ; an entry: its blocks (2 bytes),
E_TYP  = 2                      ;  its type (3 letters),
E_FL   = 5                      ;  1 splat (*), $80 a separator,
E_LEN  = 6                      ;  its name's length (a separator: its
E_NAME = 7                      ;  label's, 0 none), the name (16)

LF_IN  = 2                      ; the file read (its secondary too)
LF_OUT = 3                      ; the file written
LF_C1  = 15                     ; the command channel: the source's drive
LF_C2  = 14                     ;  the destination's, another drive
PM     = 48                     ; a path's place in pth (2 of them)
NM     = 17                     ; a name's place in nm (2 of them)
WMAX   = 8                      ; words on a line
SMAX   = 8                      ; sources of a copy
COLS   = 39                     ; a line's last column + 1 (no wrap)

        .segment "ZEROPAGE"
ep:     .res 2                  ; an entry in TAB
np:     .res 2                  ; a name (fakedir.inc's FD_P); a text
bp:     .res 2                  ; in CBUF: the end of what was read
wp:     .res 2                  ; in CBUF: what is written
FD_P = np

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIODATKLH #T", "FROM,TO,/A,/B,/F,/H,/L,/M,/Q,/V"

        .segment "CODE"

start:  tsx
        stx sp_save
        lda FA                  ; (its own: /M's help pages)
        sta own
        cur_drive               ; CLI's current drive, else its own
        sta drive
        jsr jiffy               ; LOAD only when it is faster (fast)
        lda BUF                 ; a token: run from BASIC, the loop
        bmi repl
        jsr do_line
        bne quit                ; (Z set: no arguments)
        .include "repl.inc"     ; repl: PIP>, a line, do_line; quit

ULT_XDOS = 1
        .include "ultapi.inc"   ; xcall: the assigns (sp_as)
        .include "args.inc"     ; args_mask, args_word, arg_test

; ---------------------------------------------------------------------------
; do_line: the command in BUF from COUNT. Z set when it has no words.
; abort comes back from it (from any depth), the files closed

do_line:
        tsx
        stx cmd_sp
        lda R6510               ; (a copy switches BASIC's ROM out)
        sta r01
        lda #0
        sta nw
        sta ns
        sta pat
        sta dst_open
        sta col
        sta q_all
        lda #TAB_MAX
        sta tab_end
        lda #LF_C1
        sta dcl
        sta dch
        jsr args_mask           ; the switches
        ldy COUNT
@w:     jsr args_word           ; the words, WMAX at most; "TO" left out
        beq @wd
        ldx nw
        cpx #WMAX
        bcs @w
        lda ag_we
        sec
        sbc ag_w
        cmp #2
        bne @k
        ldx ag_w
        lda BUF,x
        cmp #'T'
        bne @k
        lda BUF+1,x
        cmp #'O'
        beq @w
@k:     ldx nw
        lda ag_w
        sta w_at,x
        lda ag_we
        sta w_end,x
        lda ag_q
        sta w_q,x
        inc nw
        bne @w
@wd:    lda nw
        bne :++
        arg_test 'M'            ; MORE alone
        bne :+
        rts                     ; (Z set)
:       ldx #t_nofile-t_msg
        jsr msg
        jmp done
:       ldx w_at
        lda BUF,x
        cmp #'$'
        bne :+
        jsr do_dir
        jmp done
:       arg_test 'H'
        beq :+
        jsr do_hex
        jmp done
:       arg_test 'M'
        beq :+
        jsr do_more
        jmp done
:       ldx w_at                ; DEST=SRC...: "=" in the first word
:       lda w_q
        bne @nq
        lda BUF,x
        cmp #'='
        beq @eq
        inx
        cpx w_end
        bcc :-
@nq:    lda nw                  ; one word: printed
        cmp #2
        bcs :+
        jsr do_print
        jmp done
:       tax                     ; SRC ... DEST: DEST the last word
        dex
        stx tmp4
        lda w_at,x
        sta d_at
        lda w_end,x
        sta d_end
        ldx #0
        beq @ws
@eq:    lda w_at                ; DEST up to "=", the sources after it
        sta d_at
        stx d_end
        inx
        ldy w_end
        lda #0
        jsr add_srcs
        lda nw
        sta tmp4
        ldx #1
@ws:    stx wi                  ; the words before tmp4: sources
        cpx tmp4
        bcs @cp
        lda w_q,x
        pha
        ldy w_end,x
        lda w_at,x
        tax
        pla
        jsr add_srcs
        ldx wi
        inx
        bne @ws
@cp:    lda ns
        bne :+
        ldx #t_nofile-t_msg
        jsr msg
        jmp done
:       jsr do_copy
done:   jsr close_all
        lda r01
        sta R6510
        lda #1                  ; (Z clear)
        rts

; add_srcs: BUF[X..Y) (A not 0: quoted, one name) split at "+" and ","
; into the sources (s_at, s_end; ns); empty parts left out
add_srcs:
        sty wend
        sta tmp
@n:     stx wst
@c:     cpx wend
        bcs @e
        lda tmp
        bne :+
        lda BUF,x
        cmp #'+'
        beq @e
        cmp #','
        beq @e
:       inx
        bne @c
@e:     cpx wst
        beq @nx
        ldy ns
        cpy #SMAX
        bcs @nx
        lda wst
        sta s_at,y
        txa
        sta s_end,y
        inc ns
@nx:    inx
        cpx wend
        bcc @n
        beq @n
        rts

; abort: back from do_line, everything closed (a half-written file
; scratched)
abort:  ldx cmd_sp
        txs
        jmp done

; stopped: RUN/STOP: STOPPED, then abort
stopped:
        jsr CLRCHN
        lda #$0D
        jsr out
        ldx #t_stop-t_msg
        jsr msg
        jmp abort

; close_all: the files, a half-written one scratched, the command channels
close_all:
        jsr CLRCHN
        lda #0
        sta QTSW
        lda #LF_IN
        jsr CLOSE
        lda #LF_OUT
        jsr CLOSE
        lda dst_open
        beq :+
        lda #0
        sta dst_open
        jsr scr_x
:       lda #LF_C2
        jsr CLOSE
        lda #LF_C1
        jmp CLOSE

; scr_x: S:NAME (xnm) on the destination's command channel, the drive's
; answer read
scr_x:  ldx dcl
        jsr CHKOUT
        bcs @r
        lda #'S'
        jsr CHROUT
        lda pln+1               ; (S//FOLDER/:NAME)
        bne :+
        lda #':'
        jsr CHROUT
:       ldx #0
@s:     lda xnm,x
        jsr CHROUT
        inx
        cpx xln
        bcc @s
        jsr CLRCHN
        ldx dcl
        jmp st_get
@r:     rts

; ---------------------------------------------------------------------------
; Names and drives

; spec: the word BUF[X..Y) as [N:][PATH:]NAME into name tgt (0, 1): its
; drive drv,tgt (N 8-30, else defdrv), the name at nm + tgt * NM, ln,tgt its
; length (16 at most); the path, to its ":", at pth + tgt * PM, pln,tgt its
; length (0: none). PATH: is //FOLDER/: or an assign's name, MUS:
; (docs/PLACES.md), which gives the drive too; MUS:BACH/NAME: a folder there
spec:   sty wend
        stx wst
        ldy tgt
        lda defdrv
        sta drv,y
        lda #0
        sta pln,y
        sta num
@d:     cpx wend
        bcs @nod
        lda BUF,x
        sec
        sbc #'0'
        cmp #10
        bcs @col
        sta tmp
        lda num
        asl a
        asl a
        adc num
        asl a
        adc tmp
        sta num
        inx
        bne @d
@col:   cpx wst                 ; digits, then ":", a drive 8-30
        beq @nod
        lda BUF,x
        cmp #':'
        bne @nod
        lda num
        cmp #8
        bcc @nod
        cmp #31
        bcs @nod
        sta drv,y
        inx
        stx wst
@nod:   lda #<BUF               ; what is left, at np, sl long
        clc
        adc wst
        sta np
        lda #>BUF
        adc #0
        sta np+1
        lda wend
        sec
        sbc wst
        sta sl
        jsr sp_find
        ldy sp_c
        beq @name
        ldy #0
        lda (np),y
        cmp #'A'                ; (a letter: an assign's name?)
        bcc @path
        jsr sp_as
        bcs @path
        jsr sp_find
        ldy sp_c
        beq @name
@path:  lda sp_c                ; (no room: no such file)
        cmp sp_s
        bcs :+
        lda sp_s
:       cmp #PM
        bcs @long
        ldx #0
        lda tgt
        beq :+
        ldx #PM
:       stx tmp
        ldy #0
:       lda (np),y
        sta pth,x
        inx
        iny
        cpy sp_c
        bcc :-
        cpy sp_s                ; a folder after the ":": before it
        bcs @pe
        lda pth
        ldy tgt
        beq :+
        lda pth+PM
:       ldy sp_c
        cmp #'/'
        bne @pe
        dex
:       lda (np),y
        sta pth,x
        inx
        iny
        cpy sp_s
        bcc :-
        lda #':'
        sta pth,x
        inx
@pe:    txa
        sec
        sbc tmp
        ldx tgt
        sta pln,x
@name:  ldx #0                  ; the name, from Y
        lda tgt
        beq :+
        ldx #NM
:       lda #0
        sta tmp
:       cpy sl
        bcs :+
        lda (np),y
        sta nm,x
        inx
        iny
        inc tmp
        lda tmp
        cmp #16
        bcc :-
:       ldx tgt
        lda tmp
        sta ln,x
        rts
@long:  ldx #t_nofile-t_msg
        jsr msg
        jmp abort

; sp_find: in (np), sl long: sp_c, sp_s after its last ":", "/" (0: none)
sp_find:
        ldy #0
        sty sp_c
        sty sp_s
@l:     cpy sl
        bcs @r
        lda (np),y
        iny
        cmp #':'
        bne :+
        sty sp_c
:       cmp #'/'
        bne @l
        sty sp_s
        beq @l
@r:     rts

; sp_as: (np), sl long, NAME:REST with NAME an assign's: np, sl what its
; drive takes, drv,tgt that drive. Else (or without xdos64) carry set.
; Asked for as NAME:REST*, the "*" left out again: of NAME: alone the core
; gives the path without its ":"
sp_as:  lda XSIG
        cmp #'X'
        bne @no
        lda XSIG+1
        cmp #'U'
        bne @no
        ldy sl
        lda (np),y              ; (what follows in BUF: put back)
        sta tmp2
        lda #'*'
        sta (np),y
        iny
        tya
        ldx np
        ldy np+1
        jsr SETNAM
        ldy tgt
        ldx drv,y
        lda #1                  ; (channel 15's names are left alone)
        ldy #0
        jsr SETLFS
        lda #FAS_NTH
        ldx #0
        xcall "f_assign"
        php
        ldy sl
        lda tmp2
        sta (np),y
        plp
        bcs @no
        lda FNADR+1             ; (as it was: not an assign's form)
        cmp #>AS_BUF
        bne @no
        sta np+1
        lda FNADR
        sta np
        ldy FNLEN
        dey
        sty sl
        ldy tgt
        lda FA
        sta drv,y
        clc
        rts
@no:    sec
        rts

; ob_nm: obuf = name 0 (X 0) or 1 (X 1), its path before it; ob_ep: obuf =
; the entry's name, name 0's path before it, ob_epx name X's; ob_ch: A
; after it
ob_nm:  jsr ob_pt
        lda ln,x
        sta tmp
        lda #0
        cpx #0
        beq :+
        lda #NM
:       tax
:       dec tmp
        bmi ob_r
        lda nm,x
        sta obuf,y
        inx
        iny
        bne :-
ob_ep:  ldx #0
ob_epx: jsr ob_pt
        tya
        tax
        ldy #E_LEN
        lda (ep),y
        sta tmp
        ldy #E_NAME
:       dec tmp
        bmi :+
        lda (ep),y
        sta obuf,x
        inx
        iny
        bne :-
:       stx obl
        rts
; ob_pt: name X's path to obuf, Y its length; X kept
ob_pt:  stx tmp2
        lda pln,x
        sta tmp
        cpx #0
        beq :+
        ldx #PM
:       ldy #0
:       cpy tmp
        bcs :+
        lda pth,x
        sta obuf,y
        inx
        iny
        bne :-
:       ldx tmp2
        rts
ob_r:   sty obl
        rts
ob_ch:  ldx obl
        sta obuf,x
        inc obl
        rts

        .include "dosch.inc"    ; f_open, st_get, st_chk, pr_st, copen

; ---------------------------------------------------------------------------
; The directory: read into TAB

; dir_set: the directory's name, "$:" (or "$", name 0's path) and name 0
; (the pattern; none after a path: "*"), or "$"
dir_set:
        lda ln                  ; (g_match: the pattern)
        sta pat
        lda #'$'
        sta dnm
        ldx #0
        jsr ob_nm
        ldx #0                  ; (X in obuf, Y in dnm)
        ldy #1
        lda pln
        bne :+
        lda ln
        beq @e
        lda #':'
        sta dnm,y
        iny
:       cpx obl
        beq :+
        lda obuf,x
        sta dnm,y
        inx
        iny
        bne :-
:       lda ln
        bne @e
        lda #'*'
        sta dnm,y
        iny
@e:     sty dnl
        rts

; dir_read: drive ddrv's directory (dnm) into TAB (eend: after the last
; entry), the header (hdr) and the blocks free line (ftxt, fblk) kept;
; the drive's answer read after it. Talked to on the bus (TALK, ACPTR)
; as CLI's $ is (imon/imon.s, cmd_dir: right on a U64 in turbo mode)
dir_read:
        lda #<TAB
        sta ep
        lda #>TAB
        sta ep+1
        lda #0
        sta hdrl
        sta ftl
        sta nln
        sta d_brk
        sta STATUS
        lda ddrv
        jsr LISTEN
        lda #$F0
        jsr SECOND
        ldx #0
:       lda dnm,x
        jsr CIOUT
        inx
        cpx dnl
        bcc :-
        jsr UNLSN
        lda ddrv
        jsr TALK
        lda #$60
        jsr TKSA
        jsr ACPTR               ; the load address
        jsr ACPTR
@line:  jsr ACPTR               ; the link: the end when the file is
        ldx STATUS
        bne @done
        jsr ACPTR
        ldx STATUS
        bne @done
        jsr ACPTR               ; the line number: the blocks
        sta lnum
        jsr ACPTR
        sta lnum+1
        ldx STATUS
        bne @done
        ldy #0
@t:     jsr ACPTR               ; the text, to its 0
        cmp #0
        beq @eol
        ldx STATUS
        bne @done
        cpy #40
        bcs @t
        sta lbuf,y
        iny
        bne @t
@eol:   sty llen
        jsr d_parse
        jsr STOP
        bne @line
        inc d_brk
@done:  lda ep
        sta eend
        lda ep+1
        sta eend+1
        jsr UNTLK               ; the channel closed
        lda ddrv
        jsr LISTEN
        lda #$E0
        jsr SECOND
        jsr UNLSN
        lda d_brk
        beq :+
        jmp stopped
:       ldx #LF_C1
        jmp st_chk

; d_parse: a line of the listing (lbuf, llen; lnum): the first the header,
; one without a name the blocks free, any other an entry in TAB
d_parse:
        ldx nln
        inc nln
        cpx #0
        bne @q
        ldx llen                ; the header
        stx hdrl
:       lda lbuf,x
        sta hdr,x
        dex
        bpl :-
        rts
@q:     ldx #0                  ; to the name's quote
:       cpx llen
        bcc :+
        jmp @free
:       lda lbuf,x
        inx
        cmp #'"'
        bne :--
        lda ep+1                ; TAB full: no more
        cmp tab_end
        bcc :+
        rts
:
        ldy #E_NAME
@n:     cpx llen
        bcs @ne
        lda lbuf,x
        inx
        cmp #'"'
        beq @ne
        cpy #E_NAME+16
        bcs @n
        sta (ep),y
        iny
        bne @n
@ne:    tya
        sec
        sbc #E_NAME
        sta tmp                 ; its length
        ldy #E_BLK
        lda lnum
        sta (ep),y
        iny
        lda lnum+1
        sta (ep),y
        lda #0
        sta fl
:       lda lbuf,x              ; the type, after the spaces
        inx
        cmp #' '
        beq :-
        cmp #'*'
        bne :+
        inc fl                  ; (not closed)
        lda lbuf,x
        inx
:       ldy #E_TYP
        sta (ep),y
        iny
        lda lbuf,x
        sta (ep),y
        iny
        lda lbuf+1,x
        sta (ep),y
        lda ep                  ; a separator? (its label moved to the
        clc                     ;  name's start)
        adc #E_NAME
        sta np
        lda ep+1
        adc #0
        sta np+1
        lda tmp
        jsr fd_sep
        ldy #E_LEN
        sta (ep),y
        bcc :+
        lda fl
        ora #$80
        sta fl
:       ldy #E_FL
        lda fl
        sta (ep),y
        lda ep                  ; the next
        clc
        adc #32
        sta ep
        bcc @r
        inc ep+1
@r:     rts
@free:  lda lnum                ; BLOCKS FREE.
        sta fblk
        lda lnum+1
        sta fblk+1
        ldx llen
        stx ftl
:       lda lbuf,x
        sta ftxt,x
        dex
        bpl :-
        rts

; next_ep: ep to the next entry; Z set at eend
next_ep:
        lda ep
        clc
        adc #32
        sta ep
        bcc ep_end
        inc ep+1
ep_end: lda ep
        cmp eend
        bne :+
        lda ep+1
        cmp eend+1
:       rts
first_ep:
        lda #<TAB
        sta ep
        lda #>TAB
        sta ep+1
        jmp ep_end

; g_match: carry set when the entry's name matches the pattern (name 0,
; pat its length; 0: every name): * any characters, ? one. The drives'
; own matching is not enough: a 1541 takes nothing after a * ($:*.MD
; lists every file)
g_match:
        lda pat
        beq @y
        ldy #E_LEN
        lda (ep),y
        sta gn
        lda #0
        sta gi
        sta gj
        lda #$FF
        sta gs
@l:     ldx gi
        lda gj
        cmp gn
        bcs @end
        cpx pat
        bcs @bk
        lda nm,x
        cmp #'*'
        beq @st
        cmp #'?'
        beq @one
        pha
        lda gj
        clc
        adc #E_NAME
        tay
        pla
        cmp (ep),y
        bne @bk
@one:   inc gi
        inc gj
        bne @l
@st:    stx gs                  ; a *: try it empty first, then longer
        inc gi
        lda gj
        sta gm
        jmp @l
@bk:    ldx gs
        bmi @no
        inx
        stx gi
        inc gm
        lda gm
        sta gj
        jmp @l
@end:   cpx pat                 ; the name used up: only *s left?
        bcs @y
        lda nm,x
        cmp #'*'
        bne @no
        inx
        bne @end
@y:     sec
        rts
@no:    clc
        rts

; is_file: carry set when the entry is a file to read (PRG, SEQ, USR, not
; a separator); A its type's letter
is_file:
        ldy #E_FL
        lda (ep),y
        bmi @no
        ldy #E_TYP
        lda (ep),y
        cmp #'P'
        beq @y
        cmp #'S'
        beq @y
        cmp #'U'
        beq @y
@no:    clc
        rts
@y:     sec
        rts

; ---------------------------------------------------------------------------
; $: the directory, with its fake folders

do_dir: lda drive
        sta defdrv
        sta ddrv
        lda #1
        sta dnl                 ; "$"
        lda #0
        sta fln
        lda #'$'
        sta dnm
        ldx w_at                ; the first word, past its "$"
        inx
        ldy w_end
        jsr d_arg
        lda #1
        sta wi
:       ldx wi                  ; the other words
        cpx nw
        bcs :+
        lda w_end,x
        tay
        lda w_at,x
        tax
        jsr d_arg
        inc wi
        bne :-
:       lda ddrv
        ldy #LF_C1
        jsr copen
        jsr dir_read
        ldx hdrl                ; the header as the drive gives it
        beq :+
        jsr pr_lbuf_hdr
:       lda fln                 ; the files in no folder (not with
        bne :+                  ;  FOLDER/)
        lda #1
        jsr walk
:       lda #2                  ; the folders and their files
        jsr walk
        lda fblk                ; 664 BLOCKS FREE.
        sta n24
        lda fblk+1
        sta n24+1
        lda #0
        sta n24+2
        jsr pr24
        lda #' '
        jsr out
        ldx #0
:       cpx ftl
        bcs :+
        lda ftxt,x
        jsr out
        inx
        bne :-
:       jmp crlf

pr_lbuf_hdr:
        ldx #0
:       lda hdr,x
        jsr out
        inx
        cpx hdrl
        bcc :-
        jmp crlf

; d_arg: a word after $: [N:] the drive, then a pattern or FOLDER/
d_arg:  stx tmp
        cpy tmp
        beq @r
        lda ddrv
        sta defdrv
        lda #0
        sta tgt
        jsr spec
        lda drv
        sta ddrv
        lda pln                 ; (a path: no fake folders there)
        bne @set
        ldx ln
        beq @r
        lda nm-1,x
        cmp #'/'
        beq @fold
@set:   jmp dir_set
@fold:  dex
        stx fln
@r:     rts

; walk: the entries, pass A: 1 the files in no folder, 2 each folder's
; line and its files (with FOLDER/: that folder's files alone)
walk:   sta pass
        lda #0
        sta infold
        sta match
        jsr first_ep
@e:     bne :+
        rts
:       ldy #E_FL
        lda (ep),y
        bpl @file
        ldy #E_LEN              ; a separator: a folder (no label: back
        lda (ep),y              ;  at the top)
        sta infold
        lda #0
        sta match
        lda infold
        beq @nx
        lda pass
        cmp #2
        bne @nx
        lda fln
        beq @line
        cmp infold              ; FOLDER/: this one?
        bne @nx
        ldy #E_NAME
        ldx #0
:       lda (ep),y
        cmp nm,x
        bne @nx
        iny
        inx
        cpx fln
        bcc :-
        inc match
        bne @nx
@line:  jsr pr_name             ; TEXTS            DIR
        lda #17
        jsr tab
        ldx #t_dir-t_msg
        jsr msg
        jsr more
        bne @nx
        jmp abort
@file:  lda pass
        cmp #2
        beq :+
        lda infold              ; pass 1: the files in no folder
        bne @nx
        lda #0
        beq @pf
:       lda infold              ; pass 2: a folder's
        beq @nx
        lda fln
        beq @in
        lda match
        beq @nx
        lda #0
        beq @pf
@in:    lda #2                  ; (under its folder's line)
@pf:    sta ind
        jsr g_match
        bcc @nx
        jsr e_read
        jsr pr_file
@nx:    jsr next_ep
        jmp @e

; pr_name: the entry's name (or label)
pr_name:
        ldy #E_LEN
        lda (ep),y
        clc
        adc #E_NAME
        sta tmp
        ldy #E_NAME
:       cpy tmp
        bcs :+
        lda (ep),y
        jsr out
        iny
        bne :-
:       rts

; tab: spaces up to column A
tab:    cmp col
        beq :+
        bcc :+
        pha
        lda #' '
        jsr out
        pla
        bne tab
:       rts

; e_read: with /L (a PRG) or /B (any file): the file opened and read: its
; load address (la, la_ok), with /B its bytes (n24, sz_ok); a failed open:
; e_err, the drive's answer in sbuf
e_read: lda #0
        sta la_ok
        sta sz_ok
        sta e_err
        jsr is_file
        bcc @r0
        sta ftype
        arg_test 'B'
        bne @go
        arg_test 'L'
        beq @r0
        lda ftype
        cmp #'P'
        beq @go
@r0:    rts
@go:    jsr ob_ep
        lda #LF_IN
        ldx ddrv
        ldy #LF_C1
        jsr f_open
        bcc :+
        inc e_err
        lda #LF_IN
        jmp CLOSE
:       ldx #LF_IN
        jsr CHKIN
        lda #0
        sta n24
        sta n24+1
        sta n24+2
@b:     jsr CHRIN
        ldx n24+1               ; the first two bytes: the load address
        bne :+
        ldx n24+2
        bne :+
        ldx n24
        cpx #2
        bcs :+
        sta la,x
:       inc n24
        bne :+
        inc n24+1
        bne :+
        inc n24+2
:       lda STATUS
        bne @end
        jsr STOP
        bne :+
        jmp stopped
:       arg_test 'B'
        bne @b
        lda n24                 ; /L alone: two bytes
        cmp #2
        bcc @b
@end:   jsr CLRCHN
        lda #LF_IN
        jsr CLOSE
        arg_test 'B'
        beq :+
        inc sz_ok
:       lda ftype
        cmp #'P'
        bne @r
        lda n24+2
        ora n24+1
        bne :+
        lda n24
        cmp #2
        bcc @r
:       inc la_ok
@r:     rts

; pr_file: the entry's line at indent ind:
;   NAME             PRG   12 $0801 C64
pr_file:
        lda ind
        jsr tab
        jsr pr_name
        lda ind
        clc
        adc #16
        jsr tab
        ldy #E_FL               ; "*" not closed
        lda (ep),y
        lsr a
        lda #' '
        bcc :+
        lda #'*'
:       jsr out
        ldy #E_TYP
:       lda (ep),y
        jsr out
        iny
        cpy #E_TYP+3
        bcc :-
        lda sz_ok
        beq :+
        lda #6                  ; bytes
        bne @w
:       ldy #E_BLK              ; blocks
        lda (ep),y
        sta n24
        iny
        lda (ep),y
        sta n24+1
        lda #0
        sta n24+2
        lda #5
@w:     jsr pr24w
        lda la_ok
        beq @cr
        lda #' '                ; $0801 C64
        jsr out
        lda #'$'
        jsr out
        lda la+1
        jsr hex2
        lda la
        jsr hex2
        lda #' '
        jsr out
        lda la
        ldx la+1
        jsr la_name
        sta np
        stx np+1
        ldy #0
:       lda (np),y
        beq @cr
        ldx col                 ; cut at the line's end
        cpx #COLS
        bcs @cr
        jsr out
        iny
        bne :-
@cr:    jsr crlf
        lda e_err
        beq :+
        jsr pr_st               ; why it could not be read
:       jsr more
        bne :+
        jmp abort
:       rts

; ---------------------------------------------------------------------------
; Printing a file; its bytes in hex

; open1: name 0 (the word w_at) opened to read on its drive (LF_IN), its
; command channel open (LF_C1); the drive's error shown and abort
open1:  lda drive
        sta defdrv
        lda #0
        sta tgt
        ldx w_at
        ldy w_end
        jsr spec
        lda drv
        sta ddrv
        ldy #LF_C1
        jsr copen
        ldx #0
        jsr ob_nm
o1_open:
        lda #LF_IN
        ldx ddrv
        ldy #LF_C1
        jsr f_open
        jsr st_chk1
        ldx #LF_IN
        jmp CHKIN
st_chk1:
        bcc :+
        jsr pr_st
        jmp abort
:       rts

do_print:
        jsr open1
        arg_test 'A'
        beq :+
        lda #14                 ; ASCII: the lower case set
        jsr CHROUT
        ldx #LF_IN
        jsr CHKIN
:       lda #0
        sta pn
        sta pn+1
        jsr ln_due
@c:     jsr CHRIN
        tax
        lda STATUS
        sta fst
        txa
        jsr conv_a
        sta lastc
        lda lnew                ; /N: a line begins: its number
        beq :++
        inc pn
        bne :+
        inc pn+1
:       lda pn
        sta n24
        lda pn+1
        sta n24+1
        lda #0
        sta lnew
        sta n24+2
        lda #4
        jsr pr24w
        lda #' '
        jsr out
:       lda lastc
        ldx #$FF                ; control codes shown, reversed (run64's
        cmp #9                  ;  pip; a TAB as it is)
        bne :+
        inx
:       stx QTSW
        jsr CHROUT
        jsr STOP
        bne :+
        jmp stopped
:       lda lastc
        cmp #$0D
        bne @nx
        jsr ln_due
        jsr CLRCHN              ; a line: SPACE pauses (GETIN reads the
        lda #0                  ;  keyboard)
        sta col
        jsr more
        bne :+
        jmp abort
:       ldx #LF_IN
        jsr CHKIN
@nx:    lda fst
        beq @c
        jsr CLRCHN
        lda #0
        sta QTSW
        lda lastc
        cmp #$0D
        beq :+
        jsr crlf
:       ldx #LF_C1              ; a read error?
        jmp st_chk

; ln_due: with /N the next character begins a line
ln_due: arg_test 'N'
        sta lnew
        rts

; conv_a: with /A, A converted ASCII <-> PETSCII (as run64's pip, both
; ways): the cases swapped, LF and CR, \ _ { | } and their PETSCII
conv_a: tax
        arg_test 'A'
        bne :+
        txa
        rts
:       txa
conv:   ldx #4
:       cmp cv_a,x
        beq @p
        cmp cv_p,x
        beq @a
        dex
        bpl :-
        cmp #$0A
        beq @cr
        cmp #$0D
        beq @lf
        cmp #$C1                ; PETSCII's capitals: A-Z
        bcc :+
        cmp #$DB
        bcs @r
        and #$7F
        rts
:       cmp #'A'
        bcc @r
        cmp #'Z'+1
        bcc @sw
        cmp #'a'
        bcc @r
        cmp #'z'+1
        bcs @r
@sw:    eor #$20
        rts
@p:     lda cv_p,x
        rts
@a:     lda cv_a,x
        rts
@cr:    lda #$0D
        rts
@lf:    lda #$0A
@r:     rts

; do_hex: the file's bytes, 8 a line: .:0801 0B 08 0A 00 9E 32 30 36 ..
do_hex: lda drive
        sta defdrv
        lda #0
        sta tgt
        ldx w_at
        ldy w_end
        jsr spec
        lda drv
        sta ddrv
        ldy #LF_C1
        jsr copen
        jsr dir_set             ; its type, from the directory
        jsr dir_read
        lda #0
        sta addr
        sta addr+1
        sta fst
        jsr first_ep
        beq :+
        ldy #E_TYP
        lda (ep),y
:       sta tmp4                ; ('P' a PRG)
        ldx #0
        jsr ob_nm
        jsr o1_open
        lda tmp4
        cmp #'P'
        bne @line
        jsr CHRIN               ; a PRG: its load address
        sta addr
        jsr CHRIN
        sta addr+1
        lda STATUS
        sta fst
@line:  ldx #0
        lda fst
        bne @show
:       stx tmp
        jsr CHRIN
        ldx tmp
        sta hb,x
        inx
        lda STATUS
        sta fst
        bne @show
        cpx #8
        bcc :-
@show:  stx hn
        jsr CLRCHN
        lda hn
        beq @end
        lda #'.'
        jsr out
        lda #':'
        jsr out
        lda addr+1
        jsr hex2
        lda addr
        jsr hex2
        ldx #0
:       lda #' '
        jsr out
        cpx hn
        bcs @sp
        lda hb,x
        jsr hex2
        jmp @nb
@sp:    jsr out
        jsr out
@nb:    inx
        cpx #8
        bcc :-
        lda #' '
        jsr out
        ldx #0
:       lda hb,x                ; the characters: a control code as "."
        tay
        and #$7F
        cmp #$20
        tya
        bcs :+
        lda #'.'
:       jsr out
        lda #0
        sta QTSW
        inx
        cpx hn
        bcc :--
        jsr crlf
        lda addr
        clc
        adc #8
        sta addr
        bcc :+
        inc addr+1
:       jsr more
        bne :+
        jmp abort
:       lda fst
        bne @end
        ldx #LF_IN
        jsr CHKIN
        jmp @line
@end:   ldx #LF_C1
        jmp st_chk

; ---------------------------------------------------------------------------
; Copying

do_copy:
        lda R6510               ; BASIC's ROM out: the buffer to $BFFF
        and #$FE                ;  (done puts it back)
        sta R6510
        arg_test 'A'
        sta conv_on
        lda drive
        sta defdrv
        lda #1                  ; DEST: name 1
        sta tgt
        ldx d_at
        ldy d_end
        jsr spec
        lda #0
        sta si
        lda ln+1                ; a drive alone, or one source: each
        beq @each               ;  source copied by itself
        lda ns
        cmp #2
        bcc @each
        jmp do_cat
@each:  jsr src_spec
        jsr c_sep
        jsr close_all
        inc si
        lda si
        cmp ns
        bcc @each
        rts

; src_spec: source si into name 0 (its drive drv); carry set when the
; name has * or ?
src_spec:
        lda #0
        sta tgt
        ldx si
        ldy s_end,x
        lda s_at,x
        tax
        jsr spec
        ldx ln
        beq @n
:       lda nm-1,x
        cmp #'*'
        beq @y
        cmp #'?'
        beq @y
        dex
        bne :-
@n:     clc
        rts
@y:     lda ln+1                ; wildcards: to a drive only
        beq :+
        ldx #t_todrv-t_msg
        jsr msg
        jmp abort
:       sec
        rts

; chans: the command channels, one for each drive (dcl the destination's)
chans:  lda #LF_C1
        sta dcl
        lda drv
        sta ddrv
        ldy #LF_C1
        jsr copen
        lda drv+1
        cmp drv
        beq :+
        ldy #LF_C2
        sty dcl
        jsr copen
:       rts

; src_dir: the directory entries name 0 names (TAB, up to page tab_end);
; ?NO FILE and abort when none
src_dir:
        jsr dir_set
        jsr dir_read
        jsr first_ep
        bne :+
        ldx #t_nofile-t_msg
        jsr msg
        jmp abort
:       rts

; c_sep: name 0's files, each copied to drive drv+1 (its name, or name 1)
c_sep:  jsr chans
        jsr src_dir
        ldx eend+1              ; the buffer: after the table
        inx
        stx cbuf
@f:     jsr g_match
        bcc :+
        jsr is_file
        bcc :+
        jsr ask_q
        bcc :+
        jsr is_file             ; (A its type again: ask_q took it, so 0.06
        jsr c_one               ;  and 0.07 copied nothing)
:       jsr next_ep
        bne @f
        rts

; ask_q: /Q: COPY NAME? (Y/N/A/Q), a key: Y (carry set) copies it, N
; (carry clear) skips it, A copies it and the rest unasked, Q or RUN/STOP
; stops; other keys ignored. Without /Q, or after A: carry set
ask_q:  arg_test 'Q'
        beq @y
        lda q_all
        bne @y
        ldx #t_copyq-t_msg      ; COPY NAME? (Y/N/A/Q)
        jsr msg
        jsr pr_name
        ldx #t_ynaq-t_msg
        jsr msg
        lda #0
        sta NDX
@k:     jsr GETIN
        ldx #4
:       cmp t_keys,x
        beq :+
        dex
        bpl :-
        bmi @k
:       cpx #3                  ; Q, RUN/STOP
        bcs @q
        jsr out
        jsr crlf
        dex                     ; Y -1, N 0, A 1
        beq @n
        bmi @y
        stx q_all
@y:     sec
        rts
@n:     clc
        rts
@q:     jmp stopped

; do_cat: the sources joined into name 1, in order; one drive for them all
do_cat: jsr src_spec
        lda drv
        sta cdrv
        lda #>TAB + 1           ; one entry each: the buffer from TAB's
        sta tab_end             ;  next page
        sta cbuf
@s:     lda drv
        cmp cdrv
        beq :+
        ldx #t_onedrv-t_msg
        jsr msg
        jmp abort
:       lda si
        bne :+
        jsr chans
:       jsr src_dir
        jsr is_file
        bcs :+
        ldx #t_nofile-t_msg
        jsr msg
        jmp abort
:       ldx si
        bne :+
        jsr c_dst               ; the first: DEST opened, its type
        jmp @r
:       sta ftype
        ldx #0                  ; a PRG after a PRG: its load address
        cmp #'P'                ;  left out
        bne :+
        cmp ftype0
        bne :+
        inx
:       stx skip2
        jsr c_src
@r:     inc si
        lda si
        cmp ns
        bcs :+
        jsr src_spec
        jmp @s
:       jmp c_end

; c_one: the entry copied to drive drv+1 (its name, or name 1)
c_one:  jsr c_dst
        jmp c_end

; xn_ob: obuf = xnm, the file written
xn_ob:  ldx xln
        stx obl
        dex
:       lda xnm,x
        sta obuf,x
        dex
        bpl :-
        rts

; c_dst: the destination opened to write: name 1 (or the entry's name),
; the entry's type (A); then the entry read into the buffer (c_src)
c_dst:  sta ftype
        sta ftype0
        ldx #1                  ; DEST,T,W
        lda ln+1
        bne :+
        jsr ob_epx
        jmp :++
:       jsr ob_nm
:       ldx obl                 ; (kept for scratching it)
        stx xln
        dex
:       lda obuf,x
        sta xnm,x
        dex
        bpl :-
        arg_test 'F'            ; /F: one of that name scratched first
        beq @tw
        lda drv                 ; the file itself: not scratched
        cmp drv+1
        bne @scr
        jsr ob_ep
        ldx obl
        cpx xln
        bne @scr
:       lda obuf-1,x
        cmp xnm-1,x
        bne @scr
        dex
        bne :-
        ldx #t_same-t_msg
        jsr msg
        jmp abort
@scr:   jsr scr_x
        jsr xn_ob
@tw:    jsr ob_tw
        lda #LF_OUT
        ldx drv+1
        ldy dcl
        jsr f_open
        jsr st_chk1
        inc dst_open
        lda #0
        sta n24
        sta n24+1
        sta n24+2
        sta pieces
        sta skip2
        sta bp
        lda cbuf
        sta bp+1
        ; (falls into c_src)

; c_src: the entry's file read into the buffer from bp, written out a
; buffer at a time when it does not fit; skip2: its first two bytes left
; out. LOADed when it fits (and no /A): bytes 2 on with LOAD to bp + 2,
; the first two read first (CHRIN); else read with CHRIN
c_src:  lda bp                  ; (c_one1: where this file starts)
        sta np
        lda bp+1
        sta np+1
        jsr c_rd
        ; (falls into c_one1)

; c_one1: a file of one block read as X 00 02 X is one byte, X: a CBM
; drive sends a block holding one byte so (its link, 00 02, between two
; copies of the byte; the empty file the DOS writes, a CR, is one)
c_one1: ldy #E_BLK+1
        lda (ep),y
        bne @r
        dey
        lda (ep),y
        cmp #1
        bne @r
        lda bp
        sec
        sbc np
        cmp #4
        bne @r
        lda bp+1
        sbc np+1
        bne @r
        ldy #1
        lda (np),y
        bne @r
        iny
        lda (np),y
        cmp #2
        bne @r
        iny
        lda (np),y
        ldy #0
        cmp (np),y
        bne @r
        lda np
        ldx np+1
        clc
        adc #1
        bcc :+
        inx
:       sta bp
        stx bp+1
@r:     rts

c_rd:   jsr pr_name             ; NAME
        lda #' '
        jsr out
        jsr ob_ep               ; NAME,T
        lda #','
        jsr ob_ch
        lda ftype
        jsr ob_ch
        lda fast                ; LOADed? (JiffyDOS: a stock KERNAL's
        beq @chr                ;  LOAD is no faster than CHRIN, and
        arg_test 'A'            ;  the second open would cost more)
        bne @chr
        ldy #E_FL
        lda (ep),y              ; (not closed: its size not known)
        bne @chr
        ldy #E_BLK+1
        lda (ep),y
        bne @chr
        dey
        lda #>CBUF_END - 1      ; its blocks against the pages left
        sec
        sbc bp+1
        cmp (ep),y
        bcc @chr
        beq @chr
        lda skip2
        bne @ld
        jsr rd2                 ; the first two bytes
        ldy #0
:       cpy hn
        bcs :+
        lda hb,y
        sta (bp),y
        iny
        bne :-
:       tya
        jsr bp_add
        lda fst                 ; all of it?
        bne @r
@ld:    lda #0                  ; the rest: LOAD
        jsr ld_bp
        stx bp
        sty bp+1
@r:     rts
@chr:   lda #LF_IN
        ldx drv
        ldy #LF_C1
        jsr f_open
        jsr st_chk1
        lda #0
        sta fst
        lda skip2
        beq @fl
        ldx #LF_IN              ; (two bytes left out)
        jsr CHKIN
        jsr CHRIN
        jsr CHRIN
        lda STATUS
        sta fst
        bne @end
@fl:    jsr fill
        lda fst
        bne @end
        jsr flush
        jmp @fl
@end:   jsr CLRCHN
        lda #LF_IN
        jsr CLOSE
        ldx #LF_C1
        jmp st_chk

; jiffy: fast 1 when the KERNAL is JiffyDOS's ("JIFFY" in $E000-$FFFF,
; as common/detect.inc's det_jiffy), else 0
jiffy:  ldy #0
        sty np
        sty fast
        lda #>MEM_UNDERKERNAL
        sta np+1
@at:    ldy #4
:       lda (np),y
        cmp t_jiffy,y
        bne @nx
        dey
        bpl :-
        inc fast
        rts
@nx:    inc np
        bne @at
        inc np+1
        bne @at
        rts

; bp_add: bp + A
bp_add: clc
        adc bp
        sta bp
        bcc :+
        inc bp+1
:       rts

; rd2: the file obuf read on drive ddrv (channel dch): its first two bytes
; at most into hb (hn of them), fst set at its end; closed
rd2:    lda #LF_IN
        ldx ddrv
        ldy dch
        jsr f_open
        jsr st_chk1
        ldx #LF_IN
        jsr CHKIN
        ldx #0
        stx fst
:       stx hn
        jsr CHRIN
        ldx hn
        sta hb,x
        inx
        lda STATUS
        sta fst
        bne :+
        cpx #2
        bcc :-
:       stx hn
        jsr CLRCHN
        lda #LF_IN
        jmp CLOSE

; ld_bp: the file obuf LOADed (A 0) or VERIFYed (A 1) on drive ddrv at
; bp (secondary 0: its first two bytes not stored); X/Y its end; an error
; (the drive's answer on channel dch) shown, then abort
ld_bp:  pha
        lda obl
        ldx #<obuf
        ldy #>obuf
        jsr SETNAM
        lda #0
        ldx ddrv
        ldy #0
        jsr SETLFS
        lda MSGFLG              ; no SEARCHING, LOADING
        sta tmp
        lda #0
        sta MSGFLG
        pla
        ldx bp
        ldy bp+1
        jsr LOAD
        php
        lda tmp
        sta MSGFLG
        plp
        bcc :+
        ldx dch
        jsr st_chk
        jmp stopped             ; (no error: RUN/STOP)
:       rts

; fill: the file LF_IN read into the buffer from bp until it is full or
; the file ends (fst set); RUN/STOP checked a page at a time
fill:   ldx #LF_IN
        jsr CHKIN
        ldy #0
@rd:    jsr CHRIN
        ldx conv_on
        beq :+
        jsr conv
:       ldy #0
        sta (bp),y
        inc bp
        bne :+
        inc bp+1
        lda bp+1
        cmp #>CBUF_END
        bcs @x
        jsr STOP
        beq @st
:       lda STATUS
        beq @rd
        sta fst
        jmp CLRCHN
@x:     lda STATUS
        sta fst
        jmp CLRCHN
@st:    jmp stopped

; flush: the buffer (cbuf to bp) written to LF_OUT, the destination's
; answer read (a full disk: shown, abort)
flush:  lda bp+1
        cmp cbuf
        bne :+
        lda bp
        beq @r
:       inc pieces
        ldx #LF_OUT
        jsr CHKOUT
        lda #0
        sta wp
        ldx cbuf
        stx wp+1
        tay
@wr:    lda (wp),y
        jsr CHROUT
        inc wp
        bne :+
        inc wp+1
        jsr STOP
        beq @st
:       lda wp
        cmp bp
        bne @wr
        lda wp+1
        cmp bp+1
        bne @wr
        jsr CLRCHN
        lda bp+1                ; the bytes counted
        sec
        sbc cbuf
        sta tmp
        lda n24
        clc
        adc bp
        sta n24
        lda n24+1
        adc tmp
        sta n24+1
        bcc :+
        inc n24+2
:       lda #0
        sta bp
        lda cbuf
        sta bp+1
        ldx dcl
        jsr st_get
        bcs :+
@r:     rts
:       jsr pr_st               ; 72, DISK FULL: the DOS keeps the half
        lda sbuf                ;  file's blocks when it is scratched:
        cmp #'7'                ;  VALIDATE gives them back
        bne :+
        lda sbuf+1
        cmp #'2'
        bne :+
        ldx #t_lost-t_msg
        jsr msg
:       jmp abort
@st:    jmp stopped

; c_end: the rest written, the destination closed (both drives' answers),
; NNNN BYTES; /V: read back and compared
c_end:  lda pieces
        sta one                 ; (0: all of it in the buffer)
        lda bp
        sta vend
        lda bp+1
        sta vend+1
        jsr flush
        lda #LF_OUT
        jsr CLOSE
        ldx dcl
        jsr st_chk
        jsr pr24                ; 1234 BYTES
        ldx #t_bytes-t_msg
        jsr msg
        lda #0
        sta dst_open
        arg_test 'V'
        bne :+
        jmp @cr
:       lda one
        beq :+
        ldx #t_vbig-t_msg       ; more than the buffer: not compared
        jmp @m
:       jsr xn_ob               ; DEST,T read back
        lda #','
        jsr ob_ch
        lda ftype0
        jsr ob_ch
        lda drv+1
        sta ddrv
        lda dcl
        sta dch
        jsr rd2
        lda #0                  ; its first two bytes
        sta bp
        lda cbuf
        sta bp+1
        ldy #0
        lda vend                ; one byte: the drive sends X 00 02 X
        cmp #1                  ;  (c_one1)
        bne :+
        lda vend+1
        cmp cbuf
        bne :+
        lda hb+1
        bne @bad
        lda hb
        cmp (bp),y
        bne @bad
        beq @vok
:       cpy hn
        bcs :+
        lda hb,y
        cmp (bp),y
        bne @bad
        iny
        bne :-
:       tya
        jsr bp_add
        lda fst
        beq @vr
        lda bp                  ; it ended: here too?
        cmp vend
        bne @bad
        lda bp+1
        cmp vend+1
        bne @bad
        beq @vok
@vr:    lda #1                  ; the rest: VERIFY
        jsr ld_bp
        lda STATUS
        and #$10
        bne @bad
        cpx vend
        bne @bad
        cpy vend+1
        bne @bad
@vok:   ldx #t_vok-t_msg
@m:     jsr msg
@cr:    jsr crlf
        lda drv
        sta ddrv
        lda #LF_C1
        sta dch
        rts
@bad:   ldx #t_vbad-t_msg       ; a bad copy: scratched (close_all)
        jsr msg
        jsr crlf
        inc dst_open
        jmp abort

; ob_tw: ",T,W" after the name in obuf (T: ftype)
ob_tw:  lda #','
        jsr ob_ch
        lda ftype
        jsr ob_ch
        lda #','
        jsr ob_ch
        lda #'W'
        jmp ob_ch

; ---------------------------------------------------------------------------
; Output

        .include "textout.inc"  ; out, msg, hex2, pr24

        .include "more.inc"     ; SPACE pauses
        .include "pipmore.inc"  ; do_more: NAME /M
        .include "fakedir.inc"  ; fd_sep: a separator, its label
        .include "loadaddr.inc" ; la_name: the machine of a load address

        .segment "RODATA"
t_msg:
t_title:  .byte "PIP V", PIP_VERSION, $0D, 0
t_prompt: .byte "PIP>", 0
t_nodrv:  .byte "?NO DRIVE", $0D, 0
t_same:   .byte "?SAME FILE", $0D, 0
t_nofile: .byte "?NO FILE", $0D, 0
t_todrv:  .byte "?TO A DRIVE (9:)", $0D, 0
t_stop:   .byte "STOPPED", $0D, 0
t_bytes:  .byte " BYTES", 0
t_vok:    .byte " VERIFIED", 0
t_vbig:   .byte " ?TOO BIG FOR /V", 0
t_vbad:   .byte " ?VERIFY ERROR", 0
t_lost:   .byte "?BLOCKS LOST: DUP VALIDATE", $0D, 0
t_onedrv: .byte "?SOURCES ON ONE DRIVE", $0D, 0
t_dir:    .byte "DIR", $0D, 0
t_copyq:  .byte "COPY ", 0
t_ynaq:   .byte "? (Y/N/A/Q) ", 0
t_keys:   .byte "YNAQ", 3
        .assert * - t_msg <= 256, error, "msg: the texts in 256 bytes"
t_jiffy: .byte $4A, $49, $46, $46, $59 ; "JIFFY" (PETSCII)
cv_a:   .byte $5C, $5F, $7B, $7C, $7D   ; \ _ { | } in ASCII
cv_p:   .byte $BF, $A4, $B3, $DD, $AB   ;  and in PETSCII (run64's pip)

        .segment "TABLE"
        .res 1                  ; (TAB: here, from a page's start)

        .segment "BSS"
sp_save: .res 1
cmd_sp:  .res 1
drive:   .res 1                 ; pip's drive (it came from)
defdrv:  .res 1                 ; a name's drive when it gives none
ddrv:    .res 1                 ; the drive read (the directory, a file)
dcl:     .res 1                 ; the destination's command channel
dst_open: .res 1                ; a file being written (scratched if broken)
nw:      .res 1                 ; the words: how many, where in BUF
w_at:    .res WMAX
w_end:   .res WMAX
w_q:     .res WMAX              ;  (quoted)
ns:      .res 1                 ; the sources: how many, where in BUF
s_at:    .res SMAX
s_end:   .res SMAX
si:      .res 1                 ;  (the one copied)
d_at:    .res 1                 ; the destination, where in BUF
d_end:   .res 1
r01:     .res 1                 ; R6510 as it was
dch:     .res 1                 ; the channel of the drive ddrv
tab_end: .res 1                 ; TAB's end (a page)
cbuf:    .res 1                 ; the buffer's first page
cdrv:    .res 1                 ; (joined: the sources' drive)
ftype0:  .res 1                 ; the destination's type
skip2:   .res 1                 ; a file's first two bytes left out
pieces:  .res 1                 ; buffers written before the last
one:     .res 1
vend:    .res 2                 ; /V: the buffer's end
conv_on: .res 1                 ; /A on a copy
fast:    .res 1
q_all:   .res 1                 ; /Q: A typed, the rest unasked
pat:     .res 1                 ; g_match: the pattern's length, its
gn:      .res 1                 ;  name's, where in each, the last *
gi:      .res 1
gj:      .res 1
gs:      .res 1
gm:      .res 1                 ; JiffyDOS: files that fit are LOADed
wi:      .res 1
wst:     .res 1
wend:    .res 1
tgt:     .res 1
num:     .res 1
tmp:     .res 1
tmp2:    .res 1
tmp3:    .res 1
tmp4:    .res 1
drv:     .res 2                 ; names 0 and 1: drive, length, text
ln:      .res 2
nm:      .res 2 * NM
pth:     .res 2 * PM            ;  and path
pln:     .res 2
sl:      .res 1                 ; spec: what it reads, its last ":", "/"
sp_c:    .res 1
sp_s:    .res 1
obuf:    .res PM + 24           ; a name as opened (PATH:NAME,P,W)
obl:     .res 1
xnm:     .res PM + 17                ; the file written
xln:     .res 1
dnm:     .res PM + 20                ; the directory's name ($:PATTERN)
dnl:     .res 1
fln:     .res 1                 ; FOLDER/: its length (name 0)
sbuf:    .res 40                ; the drive's answer
slen:    .res 1
lbuf:    .res 42                ; a line of the listing
llen:    .res 1
lnum:    .res 2
nln:     .res 1
d_brk:     .res 1
hdr:     .res 42
hdrl:    .res 1
ftxt:    .res 42
ftl:     .res 1
fblk:    .res 2
eend:    .res 2
fl:      .res 1
pass:    .res 1
infold:  .res 1
match:   .res 1
ind:     .res 1
col:     .res 1
la:      .res 2
la_ok:   .res 1
sz_ok:   .res 1
e_err:   .res 1
n24:     .res 3
fst:     .res 1
pn:      .res 2                 ; /N: the line's number, due
lnew:    .res 1
lastc:   .res 1
ftype:   .res 1
addr:    .res 2
hb:      .res 8
hn:      .res 1
fd_a:    .res 1                 ; (fakedir.inc)
fd_b:    .res 1
fd_c:    .res 1
