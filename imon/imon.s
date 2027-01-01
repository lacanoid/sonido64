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
;   #N            the current drive is N (8-30)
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
CW_MAX     = 48                 ; (CLI) the current folder's path, at most
CW_N       = CW_MAX+2           ;  (its drive, a 0)

; ---------------------------------------------------------------------------
; BASIC stub: 10 SYS 2061

        .segment "LOADADDR"
.ifdef C128
        .word $1C01             ; (BASIC 7's start)
.else
        .word $0801
.endif

.ifdef C128                    ; its title
 .ifdef AMON
        .include "cli128.r64.inc"
 .else
        .include "imon128.r64.inc"
 .endif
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
.ifdef BATCH
        lda #0
        sta as_drv
        sta quiet
.endif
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
.ifdef BATCH
        bne :+
        jsr split
        jmp @nw
:       cmp #'/'                ; //PATH/: the folder it is in (Bench's)
        bne @nw
        ldx drive
        stx cw
        ldx #0
:       lda line,y
        sta cw+1,x
        beq @nw
        iny
        inx
        cpx #CW_MAX
        bcc :-
        lda #0                  ; (too long)
        sta cw+1
@nw:
.else
        bne :+
        jsr split
:
.endif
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
; The loop: a prompt, a line, a command. JMP LOOP from any depth is the way
; out of a command: the stack starts anew here

loop:   ldx sp_save
        txs
.ifdef BATCH
        lda as_drv              ; (a short name's drive, for one command)
        beq :+
        sta drive
        lda #0
        sta as_drv
:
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
        jsr exec
        jmp loop

; exec: A the command's first character, at Y: one of ours (cm_ch), its
; routine with Y at what follows it (past the spaces) and A the character
; there; T and X only as a word alone. Anything else is a program
exec:   ldx #CM_N-1
@f:     cmp cm_ch,x
        beq @is
        dex
        bpl @f
@run:   jmp cmd_run
@is:    cpx #CM_WORDS
        bcs @go
        lda line+1,y
        beq @go
        cmp #' '
        bne @run
@go:    iny
        lda cm_hi,x
        pha
        lda cm_lo,x
        pha
        jmp skip_sp             ; (its RTS goes to the routine)

; cmd_help: "?": the help line (CLI: then the defined commands' names)
cmd_help:
        lda #<txt_help
        ldy #>txt_help
.ifdef AMON
        jsr puts
        jmp list_names
.else
        jmp puts
.endif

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
        sty num+1
        jsr number
        lda line,y
        cmp #'>'
        bne :+
        iny
        rts
:       ldy num+1
        rts

; number: the decimal number at Y in the line: num, Y past it; carry set
; when it is no drive's (8-30), or none at all
number: lda #0
@l:     sta num
        lda line,y
        sec
        sbc #'0'
        cmp #10
        bcs @e
        iny
        sta digit
        lda num
        cmp #4                  ; (40 and more: $FF, and stays so)
        bcs @big
        asl a
        asl a
        adc num
        asl a
        adc digit
        bcc @l
@big:   lda #$FF
        bne @l
@e:     lda num
        sec
        sbc #8
        cmp #31-8
        rts

; skip_sp: Y past any spaces in the line
skip_sp:
:       lda line,y
        cmp #' '
        bne :+
        iny
        bne :-
:       rts

; The one idea of a word, for all that cuts up the line. w_first at a
; command word, w_arg at an argument, then w_ch once for each character:
; A the character at Y, Z set at the word's end: the line's end, a space,
; and for a command word an option's "/" (INFO/F). In quotes nothing ends
; it ("MY FILE", "A/B"), and a word that begins with "/" is a path.
; wq: bit 7 in quotes, bit 6 a "/" is part of the word
w_first:
        lda line,y
        cmp #'/'
        beq w_arg
        lda #0
        .byte $2C               ; (BIT: the next skipped)
w_arg:  lda #$40
        sta wq
        rts
w_ch:   lda line,y
        cmp #'"'
        bne :+
        lda wq
        eor #$80
        sta wq
        lda #'"'
:       bit wq
        bmi :+
        cmp #' '
        beq @r
        bvs :+
        cmp #'/'
        beq @r
:       cmp #0
@r:     rts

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
        jsr w_first             ; NAME, or "NAME"
@c:     jsr w_ch
        beq @named
        iny
        cmp #'"'
        beq @c
        sta BUF,x
        inx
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
:       lda drive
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
        jsr number
        bcs :+
        lda num
        sta drive
        rts
:       lda #<txt_unit
        ldy #>txt_unit
        jmp puts

; cmd_drive: "@ CMD": send the command (if any), show the status
cmd_drive:
.ifdef BATCH
        jsr as_cd               ; CD NAME: (a short name): done there
        bcs :+
        rts
:       jsr as_cmd              ; DELETE GAM:OLD: the line as the drive takes it
.endif
        jsr rest_name           ; (on into open15)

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
.ifdef BATCH
        jsr st_put
.else
        jsr CHROUT
.endif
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
.ifdef BATCH
        jsr st_put
.else
        jsr CHROUT
.endif
        jmp @end
@nodrv: pla
@fail:  jsr CLRCHN
        lda #<txt_nodrv
        ldy #>txt_nodrv
        jsr puts
@end:   jsr CLRCHN
        lda #15
        jmp CLOSE

; rest_name: the rest of the line, from Y, as a file name (SETNAM), CLI
; without its quotes (DELETE "MY FILE"); Z set when it is empty
rest_name:
.ifdef AMON
        jsr unquote
.endif
        sty num
:       lda line,y
        beq :+
        iny
        bne :-
:       tya
        sec
        sbc num
        pha
        lda num
        clc
        adc #<line
        tax
        lda #>line
        adc #0
        tay
        pla
        pha
        jsr SETNAM
        pla
        rts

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
        jsr dir_pip             ; with a switch: pip's listing
        bcc :+
        jmp cmd_run
:       jsr dir_name            ; "$", or "$:PATTERN"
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
        bpl :+
        jmp @nodrv
:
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
.ifdef AMON
        lda #0                  ; (something was listed)
        sta nlen
.endif
        jsr more               ; (SPACE pauses, more.inc)
        bne @line
@done:  jsr UNTLK               ; the channel closed
        lda drive
        jsr LISTEN
        lda #$E0
        jsr SECOND
.ifdef C128
.ifdef AMON
        jsr UNLSN
        lda nlen                ; (nothing: the drive says why)
        beq :+
        jmp open15
:       rts
.else
        jmp UNLSN
.endif
@nodrv: jsr UNLSN
.else
        jsr UNLSN
.ifdef AMON
        jsr bus_fast
        lda nlen                ; (nothing: the drive says why)
        beq :+
        jmp open15
:       rts
.else
        jmp bus_fast
.endif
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
        .byte "NAME ARGS, $, @CMD, #N, X, ?", KEY_RETURN, 0
.endif
; Our own commands (exec): the character, its routine. The first
; CM_WORDS are letters, commands only as a word alone
.macro cm_table what
        .byte what(cmd_exit-1)
.ifdef AMON
        .byte what(cmd_type-1)
.endif
        .byte what(cmd_dir-1), what(cmd_drive-1), what(cmd_unit-1)
        .byte what(cmd_help-1)
.ifdef AMON
        .byte what(cmd_run-1)
.endif
.ifdef BATCH
        .byte what(bt_cmd-1)
.endif
.endmacro
.ifdef AMON
cm_ch:  .byte "XT$@#?^"
CM_WORDS = 2
.else
cm_ch:  .byte "X$@#?"
CM_WORDS = 1
.endif
.ifdef BATCH
        .byte "."
.endif
CM_N = * - cm_ch
cm_lo:  cm_table .lobyte
cm_hi:  cm_table .hibyte
txt_ready:  .byte "-- END", KEY_RETURN, 0
txt_err:    .byte "-- ERROR ", 0
txt_noload: .byte "-- NOT LOADED: ", 0
txt_e4:     .byte "FILE NOT FOUND", KEY_RETURN, 0
txt_e5:     .byte "DEVICE NOT PRESENT", KEY_RETURN, 0
txt_long:   .byte "?NAME TOO LONG", KEY_RETURN, 0
.ifdef BATCH
txt_nocd: .byte "?NO PREVIOUS FOLDER", KEY_RETURN, 0
.endif
txt_unit:   .byte "?DRIVE 8-30", KEY_RETURN, 0
txt_nodrv:  .byte "?NO DRIVE", KEY_RETURN, 0
.ifdef HIST
txt_noprev: .byte "?NO PREVIOUS", KEY_RETURN, 0
.endif

        .segment "CODE"
.ifdef AMON
MORE_FILE = 1                   ; (T: from a file)
.endif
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
digit:    .res 1                ; (number)
wq:       .res 1                ; (w_ch: in quotes, a path)
line:     .res LINE_MAX+1
.ifdef AMON
exp:      .res LINE_MAX+1       ; the line a defined command makes
.ifdef C128
tmpl:     .res LINE_MAX+1       ; (help128.inc)
.endif
.endif
.ifdef HIST                     ; the previous line, for "!": CLI's is in
        .segment "DATA"         ;  its file, so kept with it in the REU
.ifdef BATCH
cw:       .res CW_N, 0          ; the current drive, its path (as_cd)
pw:       .res CW_N, 0          ;  and the one before
.endif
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
