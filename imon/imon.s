; ===========================================================================
; imon - a very small command-line shell, for trying out running
; programs with arguments and coming back (docs/SHELL.md)
;
;   NAME ARGS     load NAME from the current drive and RUN it; the
;                 command line stays in BUF, COUNT points at the ARGS
;   "NAME" ARGS   the same, for a name with spaces (or one that is a
;                 command below)
;   $             the directory
;   @ [CMD]       send CMD to the drive, show its status
;   #N            the current drive is N (8-30); imon says its kind
;                 (DRIVE 9: 1541, from its DOS's ROM: M-R $E5C5)
;   NAME /?       (imon) READ.R64 NAME.MD: the help page, as CLI's HELP
;   X             back to BASIC
;   ?             a short help: one line
;
; When the program ends, the launcher (common/launcher.inc) loads imon
; again, which says how the program ended.
;
; Built with CLI (make: build/CLI.prg) it is CLI, the bigger shell
; (docs/COMMANDS.md): at each start it loads its program file CLI.APP
; (a resource) from its drive, whose lines that start with a letter are
; the defined commands, or uses its built-in set (the same lines,
; data/amon/amon.app.txt). A typed word that is not one
; of the commands above is looked up there first: a name, or its unique
; start, and what it runs, with % the rest of the line, %1 %2 a word of
; it (%1[TEXT]: TEXT when there is no first word). CLI also has
;   T NAME        the file NAME, shown (TYPE)
;   $PATTERN      the directory, only the names that match
;   *:NAME, 8:NAME  a program from the drive CLI came from, or drive 8
;   ?             also lists the defined commands' names
;   NAME ?        NAME's template (its REMX ?? line), not run
;   NAME /?       HELP NAME: CLI.APP's HELP, READ on NAME.MD (CLI128:
;                 its own HELP, the page typed, c128/help128.inc)
; It also leaves the switches typed (/A-/Z) at ARG_MASK for the program
; (common/args.inc).
; Built with CLI and C128 (make: build/cli128.prg) it is CLI128, CLI in
; the C128's own mode (c128/sys.inc, c128/cli.cfg; docs/C128.md): all of
; the above but xdos64's REU part (xd_put, rx_keep).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
.ifdef AMON
        .include "amon_version.inc"
        .include "amon_config.inc"
.ifndef C128                    ; (CLI128: no xdos64, no REU part)
ULT_XDOS = 1                    ; (xdos64's names: the stub, the REU's)
        .include "ultapi.inc"
.endif
.else
        .include "version.inc"
        .include "config.inc"
.endif


KEY_RETURN = $0D
LINE_MAX   = 88                 ; BUF holds 89 with the $00

; ---------------------------------------------------------------------------
; BASIC stub: 10 SYS 2061

        .segment "LOADADDR"
.ifdef C128
        .word $1C01             ; (BASIC 7's start)
.else
        .word $0801
.endif

        .segment "EXEHDR"
.ifdef AMON
        prog_info "+PNCEIODAXTKLH #TKLCNHR"
.else
        prog_info "+PNCEIODATKXLH #TKL"
.endif

.ifdef AMON
        .segment "ZEROPAGE"
p:      .res 2                  ; a line of the defined commands
q:      .res 2                  ; (xd_put: where it copies to)
.endif

        .segment "CODE"

start:  tsx                     ; X returns to BASIC from here
        stx sp_save
.ifndef C128
        lda R6510               ; the ROMs, if PATCH64's were on: this RAM
        ora #$07                ;  is ours too (docs/PATCH64.md)
        sta R6510
.endif
.ifdef C128
        lda #0                  ; file names in bank 0 (BASIC's RUN leaves
        tax                     ;  FNBANK at 1: OPEN, as T's and HELP's,
        jsr SETBNK              ;  read the name from RAM bank 1)
.endif
        lda FA                  ; the drive imon came from
        cmp #8
        bcs :+
        lda #8
:       sta drive
        sta sh_drive
        lda #$FF
        sta ended
.ifdef BATCH
        ldx #LINE_MAX           ; the arguments (xd_put takes COUNT)
:       lda BUF,x
        sta line,x
        dex
        bpl :-
        lda COUNT
        sta ast
.endif
.ifdef AMON
        jsr xd_put              ; xdos64's REU part, when xdos64 is not
.endif                          ;  there (before sh_start: its nucleus)
        jsr sh_start            ; the launcher; back from a program?
        cmp #1
        bne @first
.ifndef C128
        sei                     ; the KERNAL's cursor as new: a program
        lda #0                  ;  that left it blinking (on its own
        sta BLNON               ;  screen, or while READY printed) left
        lda COLOR               ;  a colour of its screen as the one
        sta GDCOL               ;  under it (a white cursor); our text
        lda #1                  ;  then prints over its cell, without a
        sta BLNSW               ;  blink until CHRIN turns it on
        cli
.endif
.ifdef BATCH
        lda k_shdev             ; (home's CLI.APP: from its own drive)
        sta sh_drive
        jsr hm_back
.endif
.ifdef AMON
        jsr load_info
        lda k_state             ; the current drive (k_dev: the program's)
.else
        lda k_dev
.endif
        sta drive
        lda k_shdev
        sta sh_drive
        lda k_err
        sta ended
        lda #$FF                ; (reported)
        sta k_err
.ifdef BATCH
        jsr bt_nf               ; NAME not there, NAME.BAT is: run it
        bcc loop
.endif
        jsr report
.ifdef BATCH
        jsr bt_back             ; a batch running: on with it
.endif
        jmp loop
@first:
.ifdef AMON
.ifndef C128
        lda #0
        sta bs_dev
        ldy ast                 ; CLI /Dn (Bench's C): drive n the current
        lda line+1,y            ;  one (sh_drive, CLI's own, stays)
        cmp #'/'
        bne :+
        iny
        iny
        iny
        jsr cmd_unit
:       jsr skip_sp             ; CLI ; CMD ; CMD: run them (bt_step)
        cmp #';'
        bne :+
        jsr split
:
.endif
        jsr rx_keep             ; CLI in the REU: back from there
        jsr load_info
.endif
        lda #<txt_hello         ; (CLI: quiet about its commands, from
        ldy #>txt_hello         ;  CLI.APP or built in; ? lists them)
        jsr puts
.ifdef BATCH
        lda bs_dev              ; (commands given: those instead)
        bne :+
        jsr bt_startup          ; STARTUP.BAT, unless C= is held
:
.endif
        jmp loop

; ---------------------------------------------------------------------------
; The loop: a prompt, a line, a command

loop:
.ifdef BATCH
        jsr bt_step             ; a batch running: its next line, shown
        bcs :+
        jmp cmd_line
:       jsr prompt
        jmp rdline
prompt:
.endif
        ldx drive               ; "8> "
        lda #0
        jsr LINPRT
        lda #'>'
        jsr CHROUT
        lda #' '
        jsr CHROUT
.ifdef BATCH
        rts
rdline:
.endif
        ldx #0                  ; the line (CHRIN: the screen editor)
@rd:    jsr CHRIN
        cmp #KEY_RETURN
        beq @eol
        cpx #LINE_MAX
        bcs @rd
        sta line,x
        inx
        bne @rd
@eol:   lda #0
        sta line,x
        lda #KEY_RETURN
        jsr CHROUT
        jsr skip_prompt         ; a line typed again over an old prompt
        jsr skip_sp
        lda line,y
        beq loop
.ifdef HIST
        jsr again               ; "!": the previous line, else this one
        bcs loop                ;  kept as the previous (none: told)
        lda line,y
.endif
.ifdef BATCH
        jsr split               ; CMD ; CMD: the first, the rest kept
        bcs :+
        bne cmd_line
:       jmp loop
.endif
.ifdef AMON
cmd_line:                       ; (NAME /?: HELP NAME, from tmpl_q)
.ifdef C128
        jsr h_try               ; HELP: the page shown (c128/help128.inc)
        bcc :+
        jmp loop
:
.endif
        jsr define              ; a defined command: the line it runs
        bcc :+
        jmp loop
:
.endif
.ifdef BATCH
        jsr bt_cmd              ; . NAME, EXECUTE NAME: a batch file
.endif
.ifdef AMON
        cmp #'^'                ; ^NAME ARGS (RUN): the program, never a
        bne :+                  ;  command of the same name
        iny
        jsr skip_sp
        jmp cmd_run
:
.endif
        cmp #'$'
        bne :+
.ifdef AMON
        jsr dir_pip             ; with a switch: pip's listing
        bcc @dsw
        jmp cmd_run
@dsw:
.endif
        jsr cmd_dir
        jmp loop
:       cmp #'@'
        bne :+
        iny
        jsr cmd_drive
        jmp loop
:       cmp #'#'
        bne :+
        iny
        jsr cmd_unit
        jmp loop
:       cmp #'?'
        bne :+
        lda #<txt_help
        ldy #>txt_help
        jsr puts
.ifdef AMON
        jsr list_names
.endif
        jmp loop
:
.ifdef AMON
        cmp #'T'
        bne :++
        lda line+1,y
        beq :+
        cmp #' '
        bne :++
:       iny
        jsr cmd_type
        jmp loop
:       lda line,y
.endif
        cmp #'X'
        bne :+
        lda line+1,y
        beq cmd_exit
        cmp #' '
        beq cmd_exit
:       jmp cmd_run

cmd_exit:
        jsr prefs_colours       ; the system's colours (KEEP's, if there)
        jsr sh_leave            ; started by another shell: back to it
        ldx sp_save
        txs
        rts

.ifdef HIST
; again: "!" alone (spaces around it allowed): the previous line, prev,
; becomes the line, shown first as a shell does, and Y = 0; carry set
; when there is none (told). Any other line is kept in prev, from Y
; (past the prompt and the spaces); Y and A as they were.
again:  sty num
        cmp #'!'
        bne @keep
        iny
        jsr skip_sp
        lda line,y
        bne @keep               ; "!" and more: a line as any other
        lda prev
        bne :+
        lda #<txt_noprev
        ldy #>txt_noprev
        jsr puts
        sec
        rts
:       ldx #$FF                ; prev to the line
:       inx
        lda prev,x
        sta line,x
        bne :-
        lda #<prev
        ldy #>prev
        jsr puts
        lda #KEY_RETURN
        jsr CHROUT
        ldy #0                  ; (prev starts past the spaces)
        clc
        rts
@keep:  ldy num                 ; the line to prev
        ldx #0
:       lda line,y
        sta prev,x
        beq :+
        iny
        inx
        bne :-
:       ldy num
        clc
        rts
.endif
; skip_prompt: Y = where the command starts: after "8> " if the line
; starts with one (digits, then ">"), else 0
skip_prompt:
        ldy #0
        jsr skip_sp
        tya
        tax
:       lda line,x
        cmp #'0'
        bcc :+
        cmp #'9'+1
        bcs :+
        inx
        bne :-
:       cmp #'>'
        bne :+
        inx
        txa
        tay
:       rts

; skip_sp: Y past any spaces in the line
skip_sp:
:       lda line,y
        cmp #' '
        bne :+
        iny
        bne :-
:       rts

; Running a program: the command line into BUF as "NAME ARGS", the name's
; length to the launcher and COUNT, then the launcher's l_run

cmd_run:
.ifdef AMON
        jsr spec                ; *: or 8: before the name: ldev
.endif
        ldx #0                  ; X: in BUF
.ifdef BATCH
        lda sp_h                ; *: in a folder: "//:" first (hm_line
        beq :+                  ;  puts the path in)
        lda #'/'
        sta BUF
        sta BUF+1
        lda #':'
        sta BUF+2
        ldx #3
:
.endif
        lda line,y
        cmp #'"'
        bne @plain
        iny
@q:     lda line,y              ; "NAME": up to the closing quote
        beq @named
        iny
        cmp #'"'
        beq @named
        sta BUF,x
        inx
        bne @q
@plain: lda line,y              ; NAME: up to a space, or an option's "/"
        cmp #'/'                ;  (INFO/F), but a path ("/" first) to a space
        beq :+
        lda #'/'
        .byte $2C               ; (BIT: the next skipped)
:       lda #' '
        sta num
@c:     lda line,y
        beq @named
        cmp #' '
        beq @named
        cmp num
        beq @named
        sta BUF,x
        inx
        iny
        bne @c
@named:
.ifdef BATCH
        txa                     ; ("//:" not counted)
        sec
        sbc sp_h
        cmp #17
.else
        cpx #17
.endif
        bcc :+
        lda #<txt_long
        ldy #>txt_long
        jsr puts
        jmp loop
:       stx k_len
        stx COUNT               ; the arguments start here
        lda line,y              ; NAME/F: the program gets NAME /F
        cmp #'/'
        bne :+
        lda #' '
        sta BUF,x
        inx
:       lda line,y              ; the rest of the line as it is
        cpx #LINE_MAX           ; (a full line and the space: cut)
        bcc :+
        lda #0
:       sta BUF,x
        beq :+
        inx
        iny
        bne :--
.ifdef AMON
:
.ifdef BATCH
        lda ldev
        jsr hm_line
        jsr hm_keep
.endif
        jsr args_mask           ; the switches for the program, ARG_MASK
        jsr tmpl_q              ; NAME ?: its template, not run
.ifdef BATCH
        jsr bt_prog             ; the batch's state kept, and the line
.endif
        jsr rx_keep             ; CLI kept again: prev with it
        lda drive               ; kept for when CLI is back
        sta k_state
        lda ldev
.else
:       jsr help_q              ; NAME /?: READ.R64 NAME.MD instead
        lda drive
.endif
        sta k_dev
.ifdef BATCH
        jsr find                ; here, else in C:, ACC:, APP:, SYSTEM, home
.endif
        lda sh_drive            ; the program comes back to imon
        jsr sh_self
        ldx #$FA                ; a fresh stack for BASIC
        txs
.ifdef BATCH
        jsr sh_arm              ; (find looked for NAME.R64)
        jmp (sh_lrun)
.elseif .defined(AMON)
        jsr sh_r64
        jsr go64_prep           ; (CLI128: C64 programs too)
        jsr sh_arm
        jmp (sh_lrun)
.else
        jmp sh_run
.endif

; report: how the program ended (after the launcher brought us back)
report: lda ended
        cmp #$80
        bne :+
        lda #<txt_ready         ; READY: it ended
        ldy #>txt_ready
        jmp puts
:       cmp #$F0
        bcc :+
        and #$0F                ; not loaded: the KERNAL's error
        pha
        lda #<txt_noload
        ldy #>txt_noload
        jsr puts
        pla
        cmp #4
        bne @n5
        lda #<txt_e4
        ldy #>txt_e4
        jmp puts
@n5:    cmp #5
        bne @nn
        lda #<txt_e5
        ldy #>txt_e5
        jmp puts
@nn:    tax                     ; another: its number
        lda #0
        jsr LINPRT
        lda #KEY_RETURN
        jmp CHROUT
:       pha                     ; a BASIC error: its number
        lda #<txt_err
        ldy #>txt_err
        jsr puts
        pla
        tax
        lda #0
        jsr LINPRT
        lda #KEY_RETURN
        jmp CHROUT

; ---------------------------------------------------------------------------
; Drive commands

; cmd_unit: "#N": the current drive
cmd_unit:
        lda #0
        sta num
:       lda line,y
        sec
        sbc #'0'
        cmp #10
        bcs :+
        pha                     ; num = num * 10 + digit
        lda num
        cmp #26                 ; (past 255: kept at 255, refused)
        bcc @m
        pla
        lda #$FF
        sta num
        iny
        bne :-
@m:     asl
        asl
        adc num
        asl
        sta num
        pla
        adc num
        sta num
        iny
        bne :-
:       lda num
        cmp #8
        bcc @bad
        cmp #31
        bcs @bad
        sta drive
.ifndef AMON
        jmp unit_kind           ; (imon: DRIVE 9: 1541)
.else
        rts
.endif
@bad:   lda #<txt_unit
        ldy #>txt_unit
        jmp puts

.ifndef AMON
; unit_kind: "DRIVE 9: 1541": the two bytes at $E5C5 in its DOS's ROM, as
; xdos64's built-in driver asks them (dv_chg): "54" a 1541, "57" a 1570 or
; 1571; anything else (a 1581, sd2iec, the Ultimate's IEC drive): OTHER
unit_kind:
        jsr there
        bcs @no
        lda #<txt_dkind
        ldy #>txt_dkind
        jsr puts
        ldx drive
        lda #0
        jsr LINPRT
        lda #':'
        jsr CHROUT
        lda #' '
        jsr CHROUT
        lda #NMR
        ldx #<mr_kind
        ldy #>mr_kind
        jsr SETNAM
        lda #15
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        ldx #15
        jsr CHKIN
        jsr CHRIN
        sta num
        jsr CHRIN
        sta num+1
        jsr CLRCHN
        lda #15
        jsr CLOSE
        lda num                 ; "5" and "4" or "7": 15n1
        cmp #'5'
        bne @oth
        lda num+1
        cmp #'4'
        beq :+
        cmp #'7'
        bne @oth
:       sta txt_15n1+2
        lda #<txt_15n1
        ldy #>txt_15n1
        jmp puts
@oth:   lda #<txt_other
        ldy #>txt_other
        jmp puts
@no:    lda #<txt_nodrv
        ldy #>txt_nodrv
        jmp puts

; help_q: the arguments "/?" alone: the line becomes READ.R64 NAME.MD
; (NAME up to a "."), run instead, as CLI's HELP does
help_q: ldy COUNT
:       lda BUF,y
        iny
        cmp #' '
        beq :-
        cmp #'/'
        bne @r
        lda BUF,y
        cmp #'?'
        bne @r
        lda BUF+1,y
        bne @r
        ldx #$FF                ; READ.R64, a space
:       inx
        lda txt_read,x
        sta line,x
        bne :-
        ldy #0                  ; the name, to a "."
:       lda BUF,y
        cmp #'.'
        beq :+
        sta line,x
        inx
        iny
        cpy k_len
        bcc :-
:       ldy #$FF                ; ".MD" and its 0
:       iny
        lda txt_md,y
        sta line,x
        inx
        cmp #0
        bne :-
        pla                     ; (run instead: the new line)
        pla
        ldy #0
        jmp cmd_run
@r:     rts
.endif

; cmd_drive: "@ CMD": send the command (if any), show the status
cmd_drive:
        jsr skip_sp
        sty num                 ; where the command starts
.ifdef AMON
        tya                     ; (its quotes out: DELETE "MY FILE")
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
.endif
        ldx #0                  ; its length: up to the $00
:       lda line,y
        beq :+
        iny
        inx
        bne :-
:       txa
        pha
        lda num
        clc
        adc #<line
        tax
        lda #>line
        adc #0
        tay
        pla
        jsr SETNAM
        jmp open15

open15: jsr there
        bcs @fail
        lda #15
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        bcs @fail
        ldx #15
        jsr CHKIN
        bcs @fail
.ifdef BATCH
        lda #1                  ; (its first character)
        sta cfirst
.endif
:       jsr CHRIN               ; the status line
        pha
        jsr READST
        bne @st
        pla
        jsr CHROUT
.ifdef BATCH
        lsr cfirst              ; an error 20-69: a command's error, for
        bcc @n2                 ;  a batch (cerr)
        cmp #'2'
        bcc @n2
        cmp #'7'
        bcs @n2
        sta cerr
@n2:
.endif
        cmp #KEY_RETURN
        bne :-
        beq @end
@st:    and #$BF                ; the end of the file: the last character
        bne @nodrv              ; anything else: no drive, or it timed out
        pla
        jsr CHROUT
        jmp @end
@nodrv: pla
@fail:  jsr CLRCHN
        lda #<txt_nodrv
        ldy #>txt_nodrv
        jsr puts
@end:   jsr CLRCHN
        lda #15
        jmp CLOSE

; there: carry set when the current drive does not answer (the KERNAL
; would wait for it for ever when talked to)
there:  lda drive
there_a:                        ; (the drive in A)
        ldx #0
        stx STATUS
.ifndef C128
        jsr bus_slow
.endif
        jsr LISTEN
        lda #$6F                ; channel 15
        jsr SECOND
        jsr UNLSN
.ifndef C128
        jsr bus_fast
.endif
        lda STATUS
        asl a                   ; bit 7: no device
        rts

; bus_slow, bus_fast: imon's own TALK and LISTEN (there, cmd_dir) at
; 1 MHz on a U64 in turbo, the speed found put back after (at 48 MHz a
; byte read from the bus at a time comes in wrong now and then; xdos64's
; guard slows only the KERNAL's file vectors: docs/XDOS.md, The turbo).
; $D031 reads $FF without a U64's turbo registers (a C64, a C128, VICE):
; nothing written. A kept. (Not in C128 mode: no $D031 there.)
.ifndef C128
TB_REG = $D031                  ; the U64's speed: 0 1 MHz ... 15 full
bus_slow:
        pha
        lda TB_REG
        sta bus_v
        cmp #$FF
        beq :+
        lda #0
        sta TB_REG
:       pla
        rts
bus_fast:
        lda bus_v
        cmp #$FF
        beq :+
        sta TB_REG
:       rts
.endif

; cmd_dir: "$": the directory, as LIST shows it. Talked to on the serial
; bus directly (TALK, ACPTR), as run64's kmon64 does, the status checked
; after every byte: stops at the first error instead of printing what
; came after it. Through OPEN and CHRIN, and with the drive first asked
; whether it is there, the listing came out wrong on a U64 in turbo mode
; (the 48 MHz bus reads: now at 1 MHz, bus_slow). A drive that is not there: STATUS bit 7 after
; LISTEN.
cmd_dir:
.ifdef AMON
        jsr dir_name            ; "$", or "$:PATTERN"
.endif
        lda #0
        sta STATUS
.ifndef C128
        jsr bus_slow            ; (at 1 MHz: bus_fast at the end)
.endif
        lda drive               ; the name, to the drive's channel 0
        jsr LISTEN
        lda #$F0
        jsr SECOND
        lda STATUS
        bmi @nodrv
.ifdef AMON
        ldx #0
:       cpx nlen
        beq :+
        lda exp,x
        jsr CIOUT
        inx
        bne :-
:
.else
        lda #'$'
        jsr CIOUT
.endif
        jsr UNLSN
        lda drive               ; then the directory from it
        jsr TALK
        lda #$60
        jsr TKSA
        jsr ACPTR               ; the load address
        jsr ACPTR
@line:  jsr ACPTR               ; the link: done when the file is
        ldx STATUS
        bne @done
        jsr ACPTR
        ldx STATUS
        bne @done
        jsr ACPTR               ; the line number: the blocks
        sta num
        jsr ACPTR
        ldx STATUS
        bne @done
        ldx num
        jsr LINPRT
        lda #' '
        jsr CHROUT
@text:  jsr ACPTR               ; the text, to its 0
        cmp #0
        beq @eol
        ldx STATUS
        bne @done
        jsr CHROUT
        jmp @text
@eol:   lda #KEY_RETURN
        jsr CHROUT
        jsr more               ; (SPACE pauses, more.inc)
        bne @line
@done:  jsr UNTLK               ; the channel closed
        lda drive
        jsr LISTEN
        lda #$E0
        jsr SECOND
.ifdef C128
        jmp UNLSN
@nodrv: jsr UNLSN
.else
        jsr UNLSN
        jmp bus_fast
@nodrv: jsr UNLSN
        jsr bus_fast
.endif
        lda #<txt_nodrv
        ldy #>txt_nodrv
        jmp puts

; ---------------------------------------------------------------------------

; puts: print the text at A/Y (ending in $00)
puts:   sta @p+1
        sty @p+2
        ldx #0
@p:     lda $FFFF,x
        beq :+
.ifdef BATCH
        cpx #0                  ; a text starting with "?": an error, for
        bne @c                  ;  a batch (cerr)
        cmp #'?'
        bne @c
        sta cerr
@c:
.endif
        jsr CHROUT
        inx
        bne @p
:       rts

.ifdef AMON
        .include "amon.inc"
.endif

        .segment "RODATA"

txt_hello:
.if .defined(AMON) .and .defined(C128)
        .byte "RUN64 CLI128 V", CLI128_VERSION, KEY_RETURN
.elseif .defined(AMON)
        .byte "RUN64 CLI V", AMON_VERSION, KEY_RETURN
.elseif .defined(C128)
        .byte "IMON V", IMON_VERSION, " (C128, A TEST)", KEY_RETURN
.else
        .byte "IMON V", IMON_VERSION, KEY_RETURN
.endif
txt_help:
.if .defined(AMON) .and .defined(C128)
        .byte "HELP [NAME], NAME /?, $ @ # T ! X ?", KEY_RETURN, 0
.elseif .defined(AMON)
        .byte "HELP: COMMAND OR $ @ # T ! X ?", KEY_RETURN, 0
.else
        .byte "NAME ARGS, NAME /?, $, @CMD, #N, X, ?", KEY_RETURN, 0
txt_dkind:  .byte "DRIVE ", 0
txt_other:  .byte "OTHER", KEY_RETURN, 0
txt_read:   .byte "READ.R64 ", 0
txt_md:     .byte ".MD", 0
txt_15n1:   .byte "15X1", KEY_RETURN, 0
mr_kind:    .byte "M-R", $C5, $E5, 2
NMR = * - mr_kind
.endif
txt_ready:  .byte "-- END", KEY_RETURN, 0
txt_err:    .byte "-- ERROR ", 0
txt_noload: .byte "-- NOT LOADED: ", 0
txt_e4:     .byte "FILE NOT FOUND", KEY_RETURN, 0
txt_e5:     .byte "DEVICE NOT PRESENT", KEY_RETURN, 0
txt_long:   .byte "?NAME TOO LONG", KEY_RETURN, 0
txt_unit:   .byte "?DRIVE 8-30", KEY_RETURN, 0
txt_nodrv:  .byte "?NO DRIVE", KEY_RETURN, 0
.ifdef HIST
txt_noprev: .byte "?NO PREVIOUS", KEY_RETURN, 0
.endif

        .segment "CODE"
        .include "more.inc"
.if .defined(AMON) .and .defined(C128)
        .include "go64.inc"
.endif
        .include "launcher.inc"

        .segment "BSS"
sp_save:  .res 1
drive:    .res 1
sh_drive: .res 1
ended:    .res 1
.ifndef C128
bus_v:    .res 1                ; (bus_slow: the speed found)
.endif
num:      .res 2
line:     .res LINE_MAX+1
.ifdef AMON
exp:      .res LINE_MAX+1       ; the line a defined command makes
tmpl:     .res LINE_MAX+1       ; its definition
.endif
.ifdef HIST                     ; the previous line, for "!": CLI's is in
        .segment "DATA"         ;  its file, so kept with it in the REU
prev:     .byte 0               ;  (rx_keep before each program, up to
        .segment "PREVX"        ;  prev_end); only its first byte, 0, in
          .res LINE_MAX         ;  the file: the rest after the file's
prev_end:                       ;  end (PREVX, bss), 88 bytes less to load
        .assert prev_end - prev = LINE_MAX+1, error, "prev: not in one piece"
.ifdef BATCH
bst:      .res BS_N             ; the batch's state: kept with CLI (amon.inc)
bk_p:     .res 1                ; R6510 while BK_BAT is read (bk_on)
.endif
keep_end:                       ; (rx_keep: CLI kept up to here)
.endif
