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
; anything is written: the old -APPS stays. Its override lines (=.MID
; *://:KLANG.R64, PREFS's TYPES page) are kept, before the apps' lines,
; those whose app is still there and claims the kind (0.03).
;
; Not Minibench's code: built from mb/apps.inc (its reader, its table and
; ap_save, with an APPS_CMD build) it came to 2546 bytes, 11 blocks, and
; the .d64 has 7 free; this one makes the file directly, without a table.
; The reading and writing are cmds/appscan.inc (0.02), shared with PREFS's
; SCAN (its APPS page); the telling is here: out, crlf, tell_end, stop_chk.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"

.define UPDATEDB_VERSION "0.04"

COL_WORDS = 11                  ; a report line: the name, then from here
COL_MAX   = 39                  ;  the words, up to here (no wrapped line)
IMG       = $3000               ; -APPS, made here (cmds/appscan.inc)
NEW       = $5000               ;  the apps' lines, read
NEW_PAGES = $20
OVB       = $7000               ;  the override lines kept

        .segment "ZEROPAGE"
wp:     .res 2                  ; -APPS: where the next byte goes
op:     .res 2                  ; a line of -APPS (cmds/appscan.inc)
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
:       jsr img_load            ; the override lines kept (PREFS's TYPES)
        jsr ov_get
        jsr dir_read            ; the .R64 files
        jsr read_status
        bne :+
        jsr pr_status           ; (no drive, no disk: its answer)
        jmp quit
:       lda nfiles              ; 9 .R64 FILES
        jsr pr_num
        ldx #t_files-t_msg
        jsr msg
        jsr as_build            ; -APPS made, each app told
        jsr ov_merge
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

; tell_end: a file read (cmds/appscan.inc): Z set, the drive's answer;
; not an app, said so; then a new line
tell_end:
        bne :+
        jsr crlf                ; not read: the drive's answer
        jmp pr_status
:       lda is_app
        bne :+
        ldx #t_notapp-t_msg          ; (NOT AN APP)
        jsr msg
:       jmp crlf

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
        jmp prt16

; pr_status: the drive's answer (d_buf, d_n)
pr_status:
        ldx #0
:       cpx d_n
        bcs crlf
        lda d_buf,x
        jsr CHROUT
        inx
        bne :-

        .include "decimal.inc"   ; prt16: our own LINPRT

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

        .include "appscan.inc"

        .segment "BSS"
sp_save:  .res 1
tp:       .res 2
drive:    .res 1                ; the drive scanned, -APPS's
