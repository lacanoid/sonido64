; ===========================================================================
; appscan.inc - the apps table, -APPS, made again from every app (NAME.R64)
; in the current directory of a drive: UPDATEDB's (cmds/updatedb.s) and
; PREFS's SCAN (cmds/prefs.s, its APPS page); docs/RESOURCES.md, Minibench's
; apps table
;
; dir_read: the directory ("$"; run64 in a folder: C:, ACC: ... and home,
; progfind.inc) read, its NAME.R64 files (PRG) kept
; (nfiles); then the drive's answer with read_status. as_build: each read
; to BASIC's end: its SYS line (an app), line 20 (REMX +... !... #...: its
; letters) and its REMX lines (. and ,: the documents it opens), -APPS
; made at IMG as Minibench's SCAN wrote it (line 0 the stub, app n lines
; 100 x (n + 1) on: ^*://:NAME.R64, its letters, a line for each kind;
; REMX lines, at $A000), each file told as it is read, made at NEW;
; ov_merge then makes -APPS at IMG from it, the override lines (=.MID
; *://:KLANG.R64, PREFS's TYPES page) at OVB before the apps' lines, those
; whose app in NEW claims the kind. img_load: the -APPS there to IMG;
; ov_get: its override lines to OVB, kept through a SCAN. save: //:-APPS
; scratched, then written; Z clear when the drive refused it.
;
; The program including it gives: the zero page pointers wp, lp, ptr and
; op, tp (2 bytes, the zero page or not); drive; IMG, NEW (NEW_PAGES
; pages) and OVB (on a page each); COL_WORDS,
; COL_MAX (the words told from, to); and the telling (the hook): out (A
; told, Y kept, col counted), crlf (col 0), col, stop_chk (RUN/STOP:
; close2, then out of it), tell_end (after each file: A = read_status's,
; Z set when the drive said other than 00; is_app). pr_words and pr_word
; tell a line's words with out and crlf.
;
; AS_ICONS = 1 (UPDATEDB's): -ICONS too (docs/DESK.md): the programs' icon
; lines (%), read with the rest, kept at ICB (to $9FFF); ic_build then
; makes -ICONS at IMG from them and from the old -ICONS (read to NEW): an
; entry there whose program has no icon of its own now stays. ic_save
; writes it. op2, iw: 2 bytes each.
; ===========================================================================

MAX_FILES = 64                  ; the .R64 files of a directory, at most
NAME_LEN  = 16                  ; a file's name
.ifdef AS_ICONS
D_MAX     = 253                 ; a line's text
.else
D_MAX     = 79
.endif
RES_AT    = $A000               ; -APPS made as if at $A000 (tools/lines.py)
TOK_SYS   = $9E                 ; BASIC's SYS token (a program's line 10)
TOK_REM   = $8F                 ; BASIC's REM token (REMX: a resource line)

        .segment "CODE"

; as_build: the apps' lines made at NEW (to wp) from the nfiles found,
; each told (their links not used: ov_merge makes them again)
as_build:
        lda #<NEW
        sta wp
        lda #>NEW
        sta wp+1
        lda #0
        sta ln
        sta ln+1
        sta ln_base
        sta ln_base+1
        sta napps
        sta fi
@file:  lda fi                  ; each file read, told
        cmp nfiles
        bcs :+
        jsr app
        inc fi
        bne @file
:       lda #0                  ; the end: a 0 link
        jsr put
        jmp put
        .assert >NEW + NEW_PAGES + >(RES_AT-IMG) < 256, error, "as_build: no 0 link"

; ---------------------------------------------------------------------------
; The override lines (docs/RESOURCES.md, Minibench's apps table)

; img_load: //:-APPS from the drive to IMG (its address passed over), a 0
; link after it; carry set when it is not there (IMG then empty). The
; drive's answer read
img_load:
        lda #T_W_N-4
        ldx #<t_apps_f
        ldy #>t_apps_f
        jsr hm_name
        jsr SETNAM
        lda #1
        ldx drive
        ldy #0                  ; (to IMG, not to its $A000)
        jsr SETLFS
        lda #0
        ldx #<IMG
        ldy #>IMG
        jsr LOAD
        bcc :+
        ldx #<IMG
        ldy #>IMG
:       stx lp
        sty lp+1
        php
        lda #0
        tay
        sta (lp),y
        iny
        sta (lp),y
        jsr read_status
        plp
        rts

; ov_get: the override lines of the -APPS at IMG to OVB: their texts, a 0
; after each, a 0 after the last
ov_get: lda #<OVB
        sta wp
        lda #>OVB
        sta wp+1
        lda #<IMG
        ldx #>IMG
        jsr op_set
@l:     jsr op_line
        bcs @e
        cmp #'='
        bne @n
:       lda (op),y              ; (Y: 7, the text)
        jsr put
        iny
        tax
        bne :-
@n:     jsr op_next
        jmp @l
@e:     lda #0
        jmp put

; ov_merge: -APPS made at IMG: line 0 the stub; the override lines at OVB
; whose app NEW has, claiming the kind (lines 1 on); NEW's REMX lines but
; override lines, their numbers kept
ov_merge:
        lda #<IMG
        sta wp
        lda #>IMG
        sta wp+1
        lda #0
        sta ln
        sta ln+1
        jsr ln_head
        ldx #t_stub-t_put
        ldy #T_STUB_N
        jsr put_n
        jsr ln_end
        lda #<OVB
        sta ptr
        lda #>OVB
        sta ptr+1
@ov:    ldy #0
        lda (ptr),y
        beq @apps
        jsr ov_ok
        bcc @nx
        jsr ln_next
        ldy #0
:       lda (ptr),y
        beq :+
        jsr put
        iny
        bne :-
:       jsr ln_end
@nx:    ldy #$FF                ; past its 0
:       iny
        lda (ptr),y
        bne :-
        sec
        tya
        adc ptr
        sta ptr
        bcc @ov
        inc ptr+1
        bne @ov
@apps:  lda #<NEW
        ldx #>NEW
        jsr op_set
@l:     jsr op_line
        bcs @end
        beq @n                  ; (not REMX)
        cmp #'='
        beq @n
        ldy #2                  ; its number
        lda (op),y
        sta ln
        iny
        lda (op),y
        sta ln+1
        jsr ln_start
        ldy #7
:       lda (op),y
        beq :+
        jsr put
        iny
        bne :-
:       jsr ln_end
@n:     jsr op_next
        jmp @l
@end:   lda #0
        jsr put
        jmp put

; ov_ok: the override at ptr ("=.MID *://:KLANG.R64"): carry set when NEW
; has the app (a ^ line, the text after the space) and one of its lines
; is the kind (the text between = and the space)
ov_ok:  ldy #0
:       iny
        lda (ptr),y
        beq @no
        cmp #' '
        bne :-
        iny
        sty ov_s
        lda #0
        sta ov_in
        lda #<NEW
        ldx #>NEW
        jsr op_set
@l:     jsr op_line
        bcs @no
        beq @n
        cmp #'^'
        bne @doc
        lda #8                  ; the app's?
        ldx ov_s
        jsr ov_eq
        lda #0
        rol a
        sta ov_in
        bpl @n
@doc:   lda ov_in               ; one of its lines: the kind?
        beq @n
        lda #7
        ldx #1
        jsr ov_eq
        bcs @r
@n:     jsr op_next
        jmp @l
@no:    clc
@r:     rts

; ov_eq: the text at op + A and that at ptr + X (it ends at a 0 or a
; space): carry set when the same
ov_eq:  sta ov_a
        stx ov_p
@c:     ldy ov_a
        lda (op),y
        sta ov_t
        ldy ov_p
        lda (ptr),y
        cmp #' '
        bne :+
        lda #0
:       cmp ov_t
        bne @no
        tax
        beq @yes
        inc ov_a
        inc ov_p
        bne @c
@no:    clc
        rts
@yes:   sec
        rts

; op_set: op = A/X; op_line: the line at op: carry set at the end (a 0
; link); else A = its text's first character (Z clear, Y = 7) when it is
; a REMX line, else 0; op_next: op to the next line (past its 0)
op_set: sta op
        stx op+1
        rts
op_line:
        ldy #1
        lda (op),y
        sec
        beq @r
        ldy #4
        lda (op),y
        cmp #TOK_REM
        bne @no
        iny
        lda (op),y
        cmp #'X'
        bne @no
        ldy #7
        lda (op),y
        clc
        rts
@no:    lda #0
        clc
@r:     rts
op_next:
        ldy #4
:       lda (op),y
        beq :+
        iny
        bne :-
:       iny
        tya
        clc
        adc op
        sta op
        bcc :+
        inc op+1
:       rts

; ---------------------------------------------------------------------------
; The directory: the PRG files whose names end in .R64, kept (nfiles,
; f_len, f_names)

dir_read:
        lda #0
        sta nfiles
        sta fd_i
        sta f_sub
        lda #'*'
        sta fd_buf
        lda #0
        sta fd_buf+1
        sta fd_nm
        lda #1
        sta fd_len
        lda drive               ; (home's folders, wherever the drive is)
        sta fd_dev
        jsr hm_ok
        bcs @flat
@pl:    ldx fd_i                ; C:, ACC:, APP:, SYSTEM, home last: what is in more
        cpx #FD_SYS             ; (no apps in SYSTEM)
        beq @nx
        jsr @dir                ;  than one is taken from the first, as
@nx:    inc fd_i                ;  when it is run (progfind.inc)
        lda fd_i
        cmp #FD_HOME+1
        bcc @pl
        lda #FD_APP             ; then APP:'s folders, LANGS, DEMOS, GAMES
        sta fd_i
@sub:   ldy #0
        ldx f_sub
:       lda t_sub,x
        sta fd_buf,y
        inx
        iny
        cpy #SUB_N
        bcc :-
        stx f_sub
        lda #'*'
        sta fd_buf,y
        iny
        sty fd_len
        lda #0
        sta fd_buf,y
        sta fd_pl
        ldx #FD_APP
        jsr @dir
        lda f_sub
        cmp #3*SUB_N
        bcc @sub
@r:     rts
@dir:   jsr fd_at
        bcs @r
        ldx k_len
:       lda BUF-1,x             ; "$" before it
        sta BUF,x
        dex
        bne :-
        lda #'$'
        sta BUF
        ldy k_len
        iny
        tya
        ldx #<BUF
        ldy #>BUF
        jmp dr_one
@flat:  lda #FD_HOME
        sta fd_i
        lda drive
        sta k_dev
        lda #1
        ldx #<t_dollar
        ldy #>t_dollar
dr_one: jsr open2_0
        bcs @end
@line:  jsr getline             ; (the header line: no PRG after its
        bcs @end                ;  name)
        jsr dir_file
        jsr stop_chk
        jmp @line
@end:   jmp close2

; open2: the file fi opened as 2 for reading, where it was found, its
; address read; carry set when it is not there; open2_0: as named (SETNAM's
; A/X/Y), on k_dev
open2:  ldx #0
        ldy fi                  ; (its folder in APP: first)
        lda f_sb,y
        beq :++
        tay
:       lda t_sub-SUB_N,y
        sta fd_buf,x
        iny
        inx
        cpx #SUB_N
        bcc :-
:       ldy #0
:       lda (ptr),y
        sta fd_buf,x
        inx
        iny
        cpy f_n
        bne :-
        lda #0
        sta fd_buf,x
        sta fd_nm
        stx fd_len
        ldx fi
        lda f_pl,x
        sta fd_i
        tax
        jsr fd_at
        lda k_len
        ldx #<BUF
        ldy #>BUF
        bcc open2_0
        lda drive               ; (no home: the bare name)
        sta k_dev
        lda f_n
        ldx ptr
        ldy ptr+1
open2_0: jsr SETNAM
        lda #2
        ldx k_dev
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @r
        ldx #2
        jsr CHKIN
        bcs @r
        jsr getb                ; the address (a file not there: an error)
        jsr getb
        lda STATUS
        cmp #1                  ; (carry set: not 0)
@r:     rts

; open_ch: the file named opened as 2 on the drive, secondary address Y
open_ch:
        lda #2
        ldx drive
        jsr SETLFS
        jmp OPEN

; close2: channel 2 closed
close2: jsr CLRCHN
        lda #2
        jmp CLOSE

; getline: a line of the BASIC program read (d_buf, d_n: its text, at
; most 79 characters, then a 0); carry set at the end (a 0 link, an error)
getline:
        lda STATUS
        bne @end
        jsr getb                ; the link: 0 at the end
        sta tp
        jsr getb
        ora tp
        beq @end
        jsr getb                ; the number (the blocks, in "$")
        jsr getb
        ldx #0                  ; the text, to its 0 (what is past D_MAX
:       jsr getb                ;  read, not kept)
        beq :+
        cpx #D_MAX
        bcs @more
        sta d_buf,x
        inx
@more:  lda STATUS
        beq :-
:       stx d_n
        lda #0                  ; (a 0 after it: pr_words)
        sta d_buf,x
        clc
        rts
@end:   sec
        rts

; dir_file: a directory line (d_buf, d_n): "NAME" PRG, kept if NAME ends
; in .R64 (its letters in any PETSCII case)
dir_file:
        lda nfiles
        cmp #MAX_FILES
        bcs @q
        ldx #0
:       cpx d_n                 ; the first quote
        bcs @q
        lda d_buf,x
        inx
        cmp #$22
        bne :-
        stx tp
        lda nfiles
        jsr name_addr
        ldy #0
@nm:    ldx tp                  ; the name, to the second quote
        cpx d_n
        bcs @q
        lda d_buf,x
        inc tp
        cmp #$22
        beq @end
        cpy #NAME_LEN
        bcs @q
        sta (ptr),y
        iny
        bne @nm
@q:     rts
@end:   sty tp+1                ; its length
        ldx nfiles
        tya
        sta f_len,x
        ldx tp
:       cpx d_n                 ; the type: past the spaces and a *
        bcs @r
        lda d_buf,x
        inx
        cmp #' '
        beq :-
        cmp #'*'
        beq :-
        cmp #'P'
        bne @r
        ldy tp+1                ; .R64 at its end
        cpy #5
        bcc @r
        ldx #3
:       dey
        lda (ptr),y
        cmp #$40                ; (a letter in any case as one)
        bcc :+
        and #$5F
:       cmp t_r64,x
        bne @r
        dex
        bpl :--
        ldx nfiles              ; found in a place before: that one
        lda fd_i
        sta f_pl,x
        lda f_sub               ; (0; else past its folder's name in t_sub)
        sta f_sb,x
        lda ptr
        sta lp
        lda ptr+1
        sta lp+1
@dup:   dex
        bmi @new
        lda f_len,x
        cmp tp+1
        bne @dup
        txa
        pha
        jsr name_addr
        pla
        tax
        ldy tp+1
:       dey
        bmi @r
        lda (ptr),y
        cmp (lp),y
        beq :-
        bne @dup
@new:   inc nfiles
@r:     rts

; name_addr: A = a file -> ptr = its name (f_names + A x 16)
name_addr:
        ldx #0
        stx ptr+1
        asl a
        rol ptr+1
        asl a
        rol ptr+1
        asl a
        rol ptr+1
        asl a
        rol ptr+1
        adc #<f_names
        sta ptr
        lda ptr+1
        adc #>f_names
        sta ptr+1
        rts
        .assert NAME_LEN = 16 && MAX_FILES <= 64, error, "name_addr: x 16"

; ---------------------------------------------------------------------------
; An app: the file fi read, its lines into -APPS, told

app:    jsr stop_chk
        lda #0
        sta is_app
        sta let_on              ; (col 0: each line ends with crlf)
.ifdef AS_ICONS
        sta ic_on
.endif
        lda fi                  ; told: its name, without .R64
        jsr name_addr
        ldx fi
        lda f_len,x
        sta f_n
        sec
        sbc #4
        sta tp
        ldy #0
:       lda (ptr),y
        jsr out
        iny
        cpy tp
        bne :-
        jsr open2               ; read it, to BASIC's end
        bcs @shut
@line:  jsr getline
        bcs @shut
        lda d_buf
        cmp #TOK_SYS            ; its SYS line: an app
        bne :+
        jsr app_spec
:       lda is_app
        beq @line
        lda d_n                 ; REMX and a space, then the text
        cmp #4
        bcc @line
        lda d_buf
        cmp #TOK_REM
        bne @line
        lda d_buf+1
        cmp #'X'
        bne @line
        lda d_buf+3             ; its kind
.ifdef AS_ICONS
        cmp #'%'
        bne :+
        jsr ic_line
        jmp @line
:
.endif
        ldx #4
:       cmp t_kinds,x
        beq :+
        dex
        bpl :-
        lda #0                  ; (another kind: passed over)
        sta let_on
        beq @line
:       cpx #2
        bcs @let
        jsr doc_line            ; . ,
        jmp @line
@let:   jsr let_line            ; + ! #
        jmp @line
@shut:  jsr close2
        jsr read_status
        jmp tell_end            ; (the program's: told)

; put_spec: "^*://:" and the program fi's folder in APP:, if it is in one
put_spec:
        ldx #t_spec-t_put
        ldy #T_SPEC_N
        jsr put_n
        ldx fi
        lda f_sb,x
        beq :+
        clc
        adc #t_sub-t_put-SUB_N
        tax
        ldy #SUB_N
        jmp put_n
:       rts

; app_spec: its SYS line: an app; its lines from 100 x (n + 1), the
; first ^*://:NAME.R64
app_spec:
        sta is_app
        inc napps
        lda ln_base
        clc
        adc #100
        sta ln_base
        sta ln
        lda ln_base+1
        adc #0
        sta ln_base+1
        sta ln+1
        jsr ln_start
        jsr put_spec
        ldy #0                  ; (ptr: its name still, from app)
:       lda (ptr),y
        jsr put
        iny
        cpy f_n
        bne :-
        jmp ln_end

; let_line: a + ! # line: its letters, after those of the line before if
; that was a letters line too (a space between), else a line of its own
let_line:
        lda let_on
        beq @new
        lda wp                  ; back over the last line's 0
        bne :+
        dec wp+1
:       dec wp
        lda #' '
        jsr put
        jmp @text
@new:   inc let_on
        jsr ln_next
@text:  ldx #3
:       lda d_buf,x
        jsr put
        inx
        cpx d_n
        bne :-
        jsr ln_end
        lda #<(d_buf+3)         ; told: its words
        sta ptr
        lda #>(d_buf+3)
        sta ptr+1
        jmp pr_words

; doc_line: a . , line: each word that starts with . or , a line of its
; own, told
doc_line:
        lda #0                  ; (a letters line after it: a new line)
        sta let_on
        ldx #3
@w:     cpx d_n
        bcs @r
        lda d_buf,x
        inx
        cmp #' '                ; (spaces passed over)
        beq @w
        dex
        cmp #'.'
        beq @k
        cmp #','
        beq @k
:       inx                     ; (not a kind, a space: passed over)
        cpx d_n
        bcs @r
        lda d_buf,x
        cmp #' '
        bne :-
        inx
        bne @w
@k:     stx d_x
        jsr ln_next
        ldx d_x
        lda wp                  ; (told: the word, from -APPS)
        sta ptr
        lda wp+1
        sta ptr+1
:       lda d_buf,x
        cmp #' '
        beq :+
        jsr put
        inx
        cpx d_n
        bcc :-
:       stx d_x
        jsr ln_end
        jsr pr_word
        ldx d_x
        bne @w
@r:     rts

; ln_next: the next line's number, the line started
ln_next:
        inc ln
        bne ln_start
        inc ln+1
; ln_start: a line started: ln_head, then REMX and a space
ln_start:
        jsr ln_head
        lda #TOK_REM
        jsr put
        lda #'X'
        jsr put
        lda #' '
        bne put
; ln_head: a line started (lp): its link (made by ln_end), its number
ln_head:
        lda wp
        sta lp
        lda wp+1
        sta lp+1
        jsr put
        jsr put
        lda ln
        jsr put
        lda ln+1
        jmp put
; ln_end: the line's 0, then its link: the next line's address, as at
; RES_AT
ln_end: lda #0
        jsr put
        ldy #0
        lda wp
        sta (lp),y
        iny
        lda wp+1
        clc
        adc #>(RES_AT-IMG)
        sta (lp),y
        rts
        .assert <IMG = 0 && <RES_AT = 0, error, "ln_end: IMG, RES_AT on a page"
; put_n: Y bytes from t_put + X into -APPS
put_n:  lda t_put,x
        jsr put
        inx
        dey
        bne put_n
        rts
; put: A into -APPS (A, X, Y kept)
put:    sty d_y
        ldy #0
        sta (wp),y
        ldy d_y
        inc wp
        bne :+
        inc wp+1
:       rts

; save: //:-APPS scratched, then written from IMG to wp, at RES_AT; Z
; clear when the drive refused it (d_buf its answer)
save:   lda #T_SCR_N            ; S//:-APPS (its answer not looked at)
        ldx #<t_scr
        ldy #>t_scr
        jsr hm_name
        jsr cmd_status
        lda #T_W_N
        ldx #<t_apps_f
        ldy #>t_apps_f
sv_as:  jsr hm_name
        jsr SETNAM
        ldy #2
        jsr open_ch
        bcs @end
        ldx #2
        jsr CHKOUT
        bcs @end
        lda #<RES_AT
        jsr CHROUT
        lda #>RES_AT
        jsr CHROUT
        lda #<IMG
        sta lp
        lda #>IMG
        sta lp+1
        ldy #0
@b:     lda (lp),y
        jsr CHROUT
        inc lp
        bne :+
        inc lp+1
:       lda lp
        cmp wp
        bne @b
        lda lp+1
        cmp wp+1
        bne @b
@end:   jsr close2
        jsr read_status
        eor #1
        rts

.ifdef AS_ICONS
; ---------------------------------------------------------------------------
; -ICONS (docs/DESK.md)

ic_init:
        lda #<ICB
        sta iw
        lda #>ICB
        sta iw+1
        rts
; ic_swap: wp and iw changed over; ic_line: d_buf's icon line to ICB, the
; program's ^ line before its first
ic_swap:
        ldx #1
:       lda wp,x
        ldy iw,x
        sta iw,x
        sty wp,x
        dex
        bpl :-
        rts
ic_line:
        lda iw+1                ; (no room: left out)
        cmp #$9E
        bcs @r
        jsr ic_swap
        lda ic_on
        bne @t
        inc ic_on
        jsr ln_start
        jsr put_spec
        lda fi                  ; (ptr: its name)
        jsr name_addr
        ldy #0
:       lda (ptr),y
        jsr put
        iny
        cpy f_n
        bne :-
        jsr ln_end
@t:     jsr ln_start
        ldx #3
:       lda d_buf,x
        jsr put
        inx
        cpx d_n
        bne :-
        jsr ln_end
        jmp ic_swap
@r:     rts

; ic_build: -ICONS at IMG (to wp)
ic_build:
        jsr ic_swap             ; the end of the new ones
        lda #0
        jsr put
        jsr put
        lda #t_icons_n          ; the old ones, to NEW
        ldx #<t_icons
        ldy #>t_icons
        jsr hm_name
        jsr SETNAM
        lda #1
        ldx drive
        ldy #0
        jsr SETLFS
        lda #0
        ldx #<NEW
        ldy #>NEW
        jsr LOAD
        bcc :+
        ldx #<NEW
        ldy #>NEW
:       stx lp
        sty lp+1
        lda #0
        sta nicons
        tay
        sta (lp),y
        iny
        sta (lp),y
        jsr read_status
        lda #<IMG
        sta wp
        lda #>IMG
        sta wp+1
        lda #0
        sta ln
        sta ln+1
        sta ln_base
        sta ln_base+1
        jsr ln_head
        ldx #t_stub-t_put
        ldy #T_STUB_N
        jsr put_n
        jsr ln_end
        lda #<ICB
        ldx #>ICB
        clc                     ; (all of them)
        jsr @list
        lda #<NEW
        ldx #>NEW
        sec                     ; (those ICB does not have)
        jsr @list
        lda #0
        jsr put
        jmp put
@list:  ror ic_old
        jsr op_set
@l:     jsr op_line
        bcs @end
        beq @n
        cmp #'^'
        bne @c
        lda #0
        sta ic_on
        bit ic_old
        bpl :+
        jsr ic_has
        bcs @n
:       inc ic_on
        inc nicons
        lda ln_base
        clc
        adc #100
        sta ln_base
        sta ln
        lda ln_base+1
        adc #0
        sta ln_base+1
        sta ln+1
        jsr ln_start
        jmp @t
@c:     lda ic_on
        beq @n
        jsr ln_next
@t:     ldy #7
:       lda (op),y
        beq :+
        jsr put
        iny
        bne :-
:       jsr ln_end
@n:     jsr op_next
        jmp @l
@end:   rts

; ic_has: carry set when ICB has the program of the ^ line at op
ic_has: lda op
        sta op2
        clc
        adc #8
        sta ptr
        lda op+1
        sta op2+1
        adc #0
        sta ptr+1
        lda #<ICB
        ldx #>ICB
        jsr op_set
@l:     jsr op_line
        bcs @no
        cmp #'^'
        bne :+
        lda #8
        ldx #0
        jsr ov_eq
        bcs @r
:       jsr op_next
        jmp @l
@no:    clc
@r:     php
        lda op2
        ldx op2+1
        jsr op_set
        plp
        rts

; ic_save: //:-ICONS written, as save
ic_save:
        lda #t_iscr_n
        ldx #<t_iscr
        ldy #>t_iscr
        jsr hm_name
        jsr cmd_status
        lda #t_iw_n
        ldx #<t_icons
        ldy #>t_icons
        jmp sv_as
.endif

; ---------------------------------------------------------------------------
; Telling

; pr_words: the words at ptr (to its 0), each with pr_word
pr_words:
        ldy #0
        lda (ptr),y
        beq @r
        cmp #' '
        beq :+
        jsr pr_word
        dey
:       iny
        tya
        clc
        adc ptr
        sta ptr
        bcc pr_words
        inc ptr+1
        bne pr_words
@r:     rts

; pr_word: the word at ptr (to a space or 0), after a space; on the next
; line, from COL_WORDS, when it would go past COL_MAX. Y = its length
pr_word:
        ldy #0
:       lda (ptr),y
        beq :+
        cmp #' '
        beq :+
        iny
        bne :-
:       sty w_len
        tya
        sec
        adc col
        cmp #COL_MAX+1
        bcc :+
        jsr crlf
:       lda col                 ; to the column of the words
        cmp #COL_WORDS
        bcs :+
        lda #' '
        jsr out
        jmp :-
:       lda #' '
        jsr out
        ldy #0
:       cpy w_len
        beq :+
        lda (ptr),y
        jsr out
        iny
        bne :-
:       rts

; ---------------------------------------------------------------------------
; The drive

; getb: A = the next byte of channel 2 (Z set when 0); its status in
; STATUS (READST's)
getb:   jsr CHRIN
        cmp #0
        rts

; read_status: the drive's error channel into d_buf (d_n); A = d_ok, 1
; when 00 (Z clear); cmd_status: A = length, X/Y -> a command for the
; drive, then the same
read_status:
        lda #0
cmd_status:
        jsr SETNAM
        lda #0
        sta d_ok
        sta d_n
        lda #15
        tay
        ldx drive
        jsr SETLFS
        jsr OPEN
        bcs @close
        ldx #15
        jsr CHKIN
        bcs @close
        ldx #0
:       jsr CHRIN
        cmp #$0D
        beq :+
        sta d_buf,x
        inx
        lda STATUS
        bne :+
        cpx #39
        bcc :-
:       stx d_n
        cpx #2
        bcc @close
        lda d_buf
        cmp #'0'
        bne @close
        lda d_buf+1
        cmp #'0'
        bne @close
        inc d_ok
@close: jsr CLRCHN
        lda #15
        jsr CLOSE
        lda d_ok
        rts

HM_NAMES = 1
HM_DEV   = drive
        .include "home.inc"     ; (run64 in a folder: -APPS there)
FD_XDHERE = 1
FD_LDEV  = fd_dev
        .include "progfind.inc" ; (0.86: its apps in C:, ACC: ... and there)

        .segment "CODE"         ; (written: the name after it)

        .segment "RODATA"
t_kinds:  .byte ".,+!#"         ; the kinds read: documents, letters
t_r64:    .byte ".R64"
t_dollar: .byte "$"
t_put:                          ; (put_n)
t_stub:   .byte $99, $22, "RUN64 RESOURCE", $22, ":", $80  ; PRINT ... :END
T_STUB_N = * - t_stub
t_spec:   .byte "^*://:"
T_SPEC_N = * - t_spec
t_sub:    .byte "LANGS/DEMOS/GAMES/"    ; APPS's folders (docs/INSTALL.md)
SUB_N     = 6
t_scr:    .byte "S"             ; S//:-APPS, then //:-APPS,P,W
t_apps_f: .byte "//:-APPS"
T_SCR_N = * - t_scr
          .byte ",P,W"
T_W_N = * - t_apps_f
.ifdef AS_ICONS
t_iscr:   .byte "S"
t_icons:  .byte "//:-ICONS"
t_icons_n = * - t_icons
t_iscr_n = * - t_iscr
          .byte ",P,W"
t_iw_n = * - t_icons
.endif

        .segment "BSS"
.ifdef AS_ICONS
op2:      .res 2
iw:       .res 2                ; ICB: where the next byte goes
ic_on:    .res 1                ; 1: the program's ^ line is written
ic_old:   .res 1                ; bit 7: the old -ICONS's
nicons:   .res 1
.endif
f_pl:     .res MAX_FILES        ; each file's place (progfind.inc's)
f_sb:     .res MAX_FILES        ; its folder in APP: (0: none)
f_sub:    .res 1                ; the one read now
fd_buf:   .res 89               ; (progfind.inc)
fd_exp:   .res 40
fd_len:   .res 1
fd_nm:    .res 1
fd_i:     .res 1
fd_dev:   .res 1
nfiles:   .res 1                ; the .R64 files
f_len:    .res MAX_FILES        ;  each one's name's length
f_names:  .res MAX_FILES*NAME_LEN
fi:       .res 1                ; the file being read
f_n:      .res 1
napps:    .res 1                ; the apps found
is_app:   .res 1                ; not 0: its SYS line seen
let_on:   .res 1                ; not 0: the line before was its letters
ln:       .res 2                ; the line's number
ln_base:  .res 2                ;  the app's first
d_n:      .res 1                ; d_buf's characters
d_ok:     .res 1                ; 1: the drive said 00
d_x:      .res 1
d_y:      .res 1
d_buf:    .res D_MAX+1          ; a line; the drive's answer
col:      .res 1                ; the report line's column
w_len:    .res 1
ov_s:     .res 1                ; ov_ok: where the app's name starts
ov_in:    .res 1                ;  1: in that app's lines
ov_a:     .res 1                ; ov_eq: the two texts' places
ov_p:     .res 1
ov_t:     .res 1
