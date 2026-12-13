; ===========================================================================
; updatedb - Minibench's SCAN (F7) from the shell: the apps table, -APPS,
; made again from every app (NAME.R64) on a drive (docs/SHELL.md,
; Commands; docs/RESOURCES.md, Minibench's apps table)
;
;   UPDATEDB          the drive UPDATEDB was loaded from (8 if lower)
;   UPDATEDB /D9      drive 9 (or UPDATEDB 9)
;
; Reads the directory (the current one, "$"), then every NAME.R64 (PRG)
; in it, to BASIC's end: its SYS line (an app), line 20 (REMX +... !...
; #...: its letters) and its REMX lines (. and ,: the documents it
; opens). Each is told as it is read, a line an app: its name, the kinds
; it claims, its letters (a long one goes on on the next line, under the
; first word). -APPS is made in memory as Minibench's SCAN writes it
; (mb/apps.inc, ap_save: line 0 the stub, app n lines 100 x (n + 1) on:
; ^*://:NAME.R64, its letters, a line for each kind; REMX lines, at
; $A000), then written: //:-APPS scratched, then written, the drive's
; answer read after each command and each file. RUN/STOP stops it before
; anything is written: the old -APPS stays.
;
; Not Minibench's code: built from mb/apps.inc (its reader, its table and
; ap_save, with an APPS_CMD build) it came to 2546 bytes, 11 blocks, and
; the .d64 has 7 free; this one makes the file directly, without a table.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"

.define UPDATEDB_VERSION "0.01"

MAX_FILES = 64                  ; the .R64 files of a directory, at most
NAME_LEN  = 16                  ; a file's name
COL_WORDS = 11                  ; a report line: the name, then from here
COL_MAX   = 39                  ;  the words, up to here (no wrapped line)
IMG       = $3000               ; -APPS, made here
RES_AT    = $A000               ; ... as if at $A000 (tools/lines.py)
TOK_SYS   = $9E                 ; BASIC's SYS token (a program's line 10)
TOK_REM   = $8F                 ; BASIC's REM token (REMX: a resource line)

        .segment "ZEROPAGE"
wp:     .res 2                  ; -APPS: where the next byte goes
tp:     .res 2
ptr:    .res 2                  ; a file's name; a word
lp:     .res 2                  ; a line of -APPS; a text

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS ...
        prog_info "+PNCEIODATKLH #T"

        .segment "CODE"

start:  tsx
        stx sp_save
        lda FA                  ; the drive UPDATEDB came from (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta drive
        jsr args
        ldx #t_title-t_msg           ; UPDATEDB 0.01  DRIVE 8
        jsr msg
        jsr pr_drv
        jsr crlf
        lda #0                  ; a drive there? (as INFO asks: a file
        sta STATUS              ;  opened on one that is not there can
        lda drive               ;  hang in CHKIN)
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        bit STATUS              ; ($80: no answer)
        bpl :+
        ldx #t_nodrv-t_msg      ; ?NO DRIVE
        jsr msg
        jmp crlf
:       jsr dir_read            ; the .R64 files
        jsr read_status
        bne :+
        jsr pr_status           ; (no drive, no disk: its answer)
        jmp quit
:       lda nfiles              ; 9 .R64 FILES
        jsr pr_num
        ldx #t_files-t_msg
        jsr msg
        lda #<IMG               ; -APPS: line 0, the stub
        sta wp
        lda #>IMG
        sta wp+1
        lda #0
        sta ln
        sta ln+1
        sta ln_base
        sta ln_base+1
        sta napps
        sta fi
        jsr ln_head
        ldx #t_stub-t_put
        ldy #T_STUB_N
        jsr put_n
        jsr ln_end
@file:  lda fi                  ; each file read, told
        cmp nfiles
        bcs :+
        jsr app
        inc fi
        bne @file
:       lda #0                  ; the end: a 0 link
        jsr put
        jsr put
        jsr save                ; 9 APPS, -APPS SAVED
        php
        lda napps               ; (LINPRT: BASIC's temporaries, wp too)
        jsr pr_num
        ldx #t_apps-t_msg
        jsr msg
        plp
        bne @fail
        ldx #t_saved-t_msg
        jsr msg
        jmp quit
@fail:  ldx #t_nosave-t_msg          ; -APPS NOT SAVED, then the drive's answer
        jsr msg
        jsr pr_status
quit:   ldx sp_save             ; (from any depth)
        txs
        rts

; stop_chk: RUN/STOP held: STOPPED, -APPS KEPT (nothing written), the end
stop_chk:
        jsr STOP
        bne @r
        jsr close2
        ldx #t_stop-t_msg
        jsr msg
        jmp quit
@r:     rts

; ---------------------------------------------------------------------------
; The arguments: /Dn or n, the drive (8-30)

args:   lda BUF                 ; a token: run from BASIC, no arguments
        bmi @r
        ldy COUNT
@sk:    lda BUF,y               ; to the first digit (past /D, spaces)
        beq @r
        iny
        sec
        sbc #'0'
        cmp #10
        bcs @sk
        ldx #0
        stx tp
@dig:   sta tp+1                ; the digits
        lda tp                  ; x 10, + the digit
        asl a
        asl a
        adc tp
        asl a
        adc tp+1
        sta tp
        lda BUF,y
        iny
        sec
        sbc #'0'
        cmp #10
        bcc @dig
        lda tp                  ; 8-30, else as it was
        cmp #8
        bcc @r
        cmp #31
        bcs @r
        sta drive
@r:     rts

; ---------------------------------------------------------------------------
; The directory: the PRG files whose names end in .R64, kept (nfiles,
; f_len, f_names)

dir_read:
        lda #0
        sta nfiles
        lda #1
        ldx #<t_dollar
        ldy #>t_dollar
        jsr open2
        bcs close2
@line:  jsr getline             ; (the header line: no PRG after its
        bcs close2              ;  name)
        jsr dir_file
        jsr stop_chk
        jmp @line

; open2: the file A/X/Y names (SETNAM's) opened as 2 on the drive for
; reading, its address read; carry set when it is not there
open2:  jsr SETNAM
        ldy #0
        jsr open_ch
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
        ldx #0                  ; the text, to its 0
:       jsr getb
        beq :+
        sta d_buf,x
        inx
        cpx #79
        bcc :-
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
        bcs @r
        ldx #0
:       cpx d_n                 ; the first quote
        bcs @r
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
        bcs @r
        lda d_buf,x
        inc tp
        cmp #$22
        beq @end
        cpy #NAME_LEN
        bcs @r
        sta (ptr),y
        iny
        bne @nm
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
        inc nfiles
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
        lda f_n                 ; read it, to BASIC's end
        ldx ptr
        ldy ptr+1
        jsr open2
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
        bne :+
        jsr crlf                ; not read: the drive's answer
        jmp pr_status
:       lda is_app
        bne :+
        ldx #t_notapp-t_msg          ; (NOT AN APP)
        jsr msg
:       jmp crlf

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
        ldx #t_spec-t_put
        ldy #T_SPEC_N
        jsr put_n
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
        jsr cmd_status
        lda #T_W_N
        ldx #<t_apps_f
        ldy #>t_apps_f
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

; out: A printed, counted
out:    inc col
        jmp CHROUT

; crlf: a new line
crlf:   lda #$0D
        jsr CHROUT
        lda #0
        sta col
        rts

; msg: the text at t_msg + X ($00 at the end)
msg:    lda t_msg,x
        beq :+
        jsr CHROUT
        inx
        bne msg
:       rts

; pr_num: A, in as many digits as it needs; pr_drv: the drive's number
pr_drv: lda drive
pr_num: tax
        lda #0
        jmp LINPRT

; pr_status: the drive's answer (d_buf, d_n)
pr_status:
        ldx #0
:       cpx d_n
        bcs crlf
        lda d_buf,x
        jsr CHROUT
        inx
        bne :-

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

        .segment "RODATA"
t_msg:                          ; (msg: the texts, 256 bytes at most)
t_title:  .byte "UPDATEDB ", UPDATEDB_VERSION, " DRIVE ", 0
t_files:  .byte " .R64 FILES", $0D, 0
t_apps:   .byte " APPS, ", 0
t_saved:  .byte "-APPS SAVED", $0D, 0
t_nosave: .byte "NOT SAVED", $0D, 0
t_stop:   .byte "STOPPED, -APPS KEPT", $0D, 0
t_notapp: .byte " NOT AN APP", 0
t_nodrv:  .byte "?NO DRIVE", 0
T_MSG_N = * - t_msg
        .assert T_MSG_N <= 256, error, "msg: the texts in 256 bytes"
t_kinds:  .byte ".,+!#"         ; the kinds read: documents, letters
t_r64:    .byte ".R64"
t_dollar: .byte "$"
t_put:                          ; (put_n)
t_stub:   .byte $99, $22, "RUN64 RESOURCE", $22, ":", $80  ; PRINT ... :END
T_STUB_N = * - t_stub
t_spec:   .byte "^*://:"
T_SPEC_N = * - t_spec
t_scr:    .byte "S"             ; S//:-APPS, then //:-APPS,P,W
t_apps_f: .byte "//:-APPS"
T_SCR_N = * - t_scr
          .byte ",P,W"
T_W_N = * - t_apps_f

        .segment "BSS"
sp_save:  .res 1
drive:    .res 1                ; the drive scanned, -APPS's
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
d_buf:    .res 80               ; a line; the drive's answer
col:      .res 1                ; the report line's column
w_len:    .res 1
