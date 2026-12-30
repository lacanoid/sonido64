; ===========================================================================
; updatedb - PREFS's SCAN (Bench's until 0.78) from the shell: the apps table, -APPS,
; made again from every app (NAME.R64) on a drive (docs/SHELL.md,
; Commands; docs/RESOURCES.md, Minibench's apps table)
;
;   UPDATEDB          the drive UPDATEDB was loaded from (8 if lower)
;   UPDATEDB /D9      drive 9 (or UPDATEDB 9)
;   UPDATEDB /Q       quiet: only the errors, the warnings and the count
; Its template: DRIVE/N,/D/N,/Q.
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
; those whose app is still there and claims the kind (0.03). At the end
; (0.06): the apps and the kinds they claim, counted, and the time it took
; (TI's jiffies, to a tenth of a second); before it, a line for each app
; of the old -APPS whose NAME.R64 is not on the disk (dropped).
;
; Not Minibench's code: built from mb/apps.inc (its reader, its table and
; ap_save, with an APPS_CMD build) it came to 2546 bytes, 11 blocks, and
; the .d64 has 7 free; this one makes the file directly, without a table.
; The reading and writing are cmds/appscan.inc (0.02), shared with PREFS's
; SCAN (its APPS page); the telling is here: out, crlf, tell_end, stop_chk.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
ULT_XDOS = 0                    ; (ultapi.inc: xcall)
        .include "ultapi.inc"
        .include "keep.inc"

; UPDATEDB 0.10: -ICONS too, the programs' icons for DESK (docs/DESK.md)
.define UPDATEDB_VERSION "0.10"
.define ARGS_TEMPLATE "DRIVE/N,/D/N,/Q"

COL_WORDS = 11                  ; a report line: the name, then from here
COL_MAX   = 39                  ;  the words, up to here (no wrapped line)
IMG       = $3000               ; -APPS, made here (cmds/appscan.inc)
NEW       = $5000               ;  the apps' lines, read
NEW_PAGES = $20
OVB       = $7000               ;  the override lines kept
ICB       = $7800               ; the programs' icons, to $9FFF
AS_ICONS  = 1

        .segment "ZEROPAGE"
wp:     .res 2                  ; -APPS: where the next byte goes
op:     .res 2                  ; a line of -APPS (cmds/appscan.inc)
ptr:    .res 2                  ; a file's name; a word
lp:     .res 2                  ; a line of -APPS; a text

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS ...
        prog_info "+PNCEIODATKLH #T", ARGS_TEMPLATE

        .segment "CODE"

start:  tsx
        stx sp_save
        lda FA                  ; the drive UPDATEDB came from (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta drive
        jsr args
        sei                     ; the time it starts (TI, the low 2 bytes)
        lda TIME+2
        sta t0
        lda TIME+1
        sta t0+1
        cli
        lda quiet
        bne :+
        ldx #t_title-t_msg           ; UPDATEDB 0.01  DRIVE 8
        jsr msg
        jsr pr_drv
        jsr crlf
:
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
        jmp nl
:       jsr img_load            ; the override lines kept (PREFS's TYPES)
        jsr ov_get
        jsr dir_read            ; the .R64 files
        jsr read_status
        bne :+
        jsr pr_status           ; (no drive, no disk: its answer)
        jmp quit
:       lda quiet
        bne :+
        lda nfiles              ; 9 .R64 FILES
        jsr pr_num
        ldx #t_files-t_msg
        jsr msg
:       jsr ic_init
        jsr as_build            ; -APPS made, each app told
        jsr gone                ; the old -APPS's apps not on the disk
        jsr kinds
        jsr ov_merge
        jsr save
        php                     ; 9 APPS, 31 KINDS IN 2.4 SECONDS
        lda napps
        jsr pr_num
        ldx #t_apps-t_msg
        jsr msg
        lda nkinds+1
        ldx nkinds
        jsr prt16
        ldx #t_nkinds-t_msg
        jsr msg
        jsr pr_time
        plp                     ; -APPS SAVED
        bne @fail
        ldx #t_saved-t_msg
        jsr msg
        jsr ic_build            ; -ICONS SAVED, 29 ICONS (DESK's)
        jsr ic_save
        bne @fail
        ldx #t_isaved-t_msg
        jsr msg
        lda nicons
        jsr pr_num
        ldx #t_nicons-t_msg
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

; gone: each app of the old -APPS (at IMG until ov_merge: its ^ lines,
; ^*://:NAME.R64) whose NAME.R64 is not among the disk's .R64 files:
; GONE: NAME.R64, NOT ON THE DISK (it is dropped from the new one)
r64:    .byte ".R64"
gone:   lda #<IMG
        ldx #>IMG
        jsr op_set
@l:     jsr op_line
        bcc :+
        rts
:       cmp #'^'
        beq :+
        jmp @n
:       sty g_at
:       lda (op),y              ; the name: after the last ":"
        beq @en
        iny
        cmp #'/'                ; (or its folder in APPS: LANGS/)
        beq @at
        cmp #':'
        bne :-
@at:    sty g_at
        beq :-                  ; (always: the CMP's)
@en:    tya
        sec
        sbc g_at
        sta g_n
        ldx #3                  ; only a .R64 (an app from a .APP, CLI,
:       dey                     ;  is not scanned: left out unsaid)
        lda (op),y
        cmp r64,x
        bne @nx
        dex
        bpl :-
        lda #0
        sta fi
@f:     lda fi                  ; one of the files?
        cmp nfiles
        bcs @warn
        tax
        lda f_len,x
        cmp g_n
        bne @nf
        txa
        jsr name_addr
        ldy #0
:       sty g_j
        lda (ptr),y
        sta g_t
        tya
        clc
        adc g_at
        tay
        lda (op),y
        cmp g_t
        bne @nf
        ldy g_j
        iny
        cpy g_n
        bne :-
        beq @n                  ; (there)
@nf:    inc fi
        bne @f
@warn:  ldx #t_gone-t_msg       ; GONE: NAME.R64, NOT ON THE DISK
        jsr msg
        ldy g_at
:       lda (op),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       ldx #t_notd-t_msg
        jsr msg
        jsr nl
@nx:
@n:     jsr op_next
        jmp @l

; kinds: nkinds, the kinds the apps claim: NEW's . and , lines
kinds:  lda #0
        sta nkinds
        sta nkinds+1
        lda #<NEW
        ldx #>NEW
        jsr op_set
@l:     jsr op_line
        bcs @r
        cmp #'.'
        beq :+
        cmp #','
        bne @n
:       inc nkinds
        bne @n
        inc nkinds+1
@n:     jsr op_next
        jmp @l
@r:     rts

; pr_time: " IN 2.4 SECONDS": TI's jiffies since t0 (60 a second, PAL
; and NTSC), in tenths
pr_time:
        sei
        lda TIME+2
        sec
        sbc t0
        sta tp
        lda TIME+1
        sbc t0+1
        sta tp+1
        cli
        lda #6                  ; tenths
        jsr div
        lda #10                 ; seconds, and a tenth
        jsr div
        pha
        ldx #t_in-t_msg
        jsr msg
        lda tp+1
        ldx tp
        jsr prt16
        lda #'.'
        jsr CHROUT
        pla
        ora #'0'
        jsr CHROUT
        ldx #t_secs-t_msg
        jsr msg
        jmp nl

; div: tp = tp / A, A the remainder
div:    sta g_t
        lda #0
        ldx #16
:       asl tp
        rol tp+1
        rol a
        cmp g_t
        bcc :+
        sbc g_t
        inc tp
:       dex
        bne :--
        rts

; tell_end: a file read (cmds/appscan.inc): Z set, the drive's answer;
; not an app, said so; then a new line
tell_end:
        bne :+
        jsr crlf                ; not read: the drive's answer
        jmp pr_status
:       lda is_app
        ora quiet
        bne :+
        ldx #t_notapp-t_msg          ; (NOT AN APP)
        jsr msg
:       jmp crlf

; ---------------------------------------------------------------------------
; The arguments: /Dn or n, the drive (8-30)

args:   lda #0
        sta quiet
        lda BUF                 ; a token: run from BASIC, no arguments
        bmi @r
        ldy COUNT               ; /Q: quiet
:       lda BUF,y
        beq :+
        iny
        cmp #'/'
        bne :-
        lda BUF,y
        cmp #'Q'
        bne :-
        lda #$80
        sta quiet
        bne :-
:       ldy COUNT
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

; out: A printed, counted (/Q: counted only)
out:    inc col
        bit quiet
        bmi :+
        jmp CHROUT
:       rts

; crlf: a new line of the telling (/Q: none); nl: a new line
crlf:   lda #0
        sta col
        bit quiet
        bmi :+
nl:     lda #$0D
        jmp CHROUT
:       rts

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
        bcs nl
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
t_nkinds: .byte " KINDS", 0
t_in:     .byte " IN ", 0
t_secs:   .byte " SECONDS", 0
t_gone:   .byte "GONE: ", 0
t_notd:   .byte ", NOT ON THE DISK", 0
t_saved:  .byte "-APPS SAVED", $0D, 0
t_isaved: .byte "-ICONS SAVED, ", 0
t_nicons: .byte " ICONS", $0D, 0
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
quiet:    .res 1                ; /Q: $80
t0:       .res 2                ; TI at the start
nkinds:   .res 2
g_at:     .res 1                ; gone: the name's place in the line,
g_n:      .res 1                ;  its length,
g_j:      .res 1                ;  a character of it
g_t:      .res 1
