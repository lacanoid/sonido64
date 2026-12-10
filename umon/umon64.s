; ===========================================================================
; umon64 - a very small command-line shell, for trying out running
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
;
; When the program ends, the launcher (common/launcher.inc) loads umon64
; again, which says how the program ended.
; ===========================================================================

        .include "sys.inc"
        .include "version.inc"
        .include "config.inc"

        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__

KEY_RETURN = $0D
LINE_MAX   = 88                 ; BUF holds 89 with the $00

; ---------------------------------------------------------------------------
; BASIC stub: 10 SYS 2061

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        .word @next
        .word 10
        .byte $9E
        .byte "2061"
        .byte 0
@next:  .word 0

        .segment "CODE"

start:  tsx                     ; X returns to BASIC from here
        stx sp_save
        lda FA                  ; the drive umon64 came from
        cmp #8
        bcs :+
        lda #8
:       sta drive
        sta sh_drive
        lda #$FF
        sta ended
        lda l_sig               ; back from a program? (before the
        cmp #.strat(SHELL_SIG, 0) ; launcher is copied again)
        bne @first
        lda l_sig+1
        cmp #.strat(SHELL_SIG, 1)
        bne @first
        lda l_dev
        sta drive
        lda l_shdev
        sta sh_drive
        lda l_err
        sta ended
@first: ldx #0                  ; the launcher to the tape buffer
:       lda __LAUNCH_LOAD__,x
        sta __LAUNCH_RUN__,x
        inx
        cpx #<__LAUNCH_SIZE__
        bne :-
        lda sh_drive
        sta l_shdev
        lda ended
        cmp #$FF
        bne @back
        lda #<txt_hello
        ldy #>txt_hello
        jsr puts
        jmp loop
@back:  jsr report

; ---------------------------------------------------------------------------
; The loop: a prompt, a line, a command

loop:   ldx drive               ; "8> "
        lda #0
        jsr LINPRT
        lda #'>'
        jsr CHROUT
        lda #' '
        jsr CHROUT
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
        cmp #'$'
        bne :+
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
:       cmp #'X'
        bne :+
        lda line+1,y
        beq cmd_exit
        cmp #' '
        beq cmd_exit
:       jmp cmd_run

cmd_exit:
        ldx sp_save
        txs
        rts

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

; ---------------------------------------------------------------------------
; Running a program: the command line into BUF as "NAME ARGS", the name's
; length to the launcher and COUNT, then the launcher's l_run

cmd_run:
        ldx #0                  ; X: in BUF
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
@plain: lda line,y              ; NAME: up to a space
        beq @named
        cmp #' '
        beq @named
        sta BUF,x
        inx
        iny
        bne @plain
@named: cpx #17
        bcc :+
        lda #<txt_long
        ldy #>txt_long
        jmp puts
:       stx l_len
        stx COUNT               ; the arguments start here
:       lda line,y              ; the rest of the line as it is
        sta BUF,x
        beq :+
        inx
        iny
        bne :-
:       lda drive
        sta l_dev
        lda #$FF
        sta l_err
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jmp l_run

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
        asl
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
        rts
@bad:   lda #<txt_unit
        ldy #>txt_unit
        jmp puts

; cmd_drive: "@ CMD": send the command (if any), show the status
cmd_drive:
        jsr skip_sp
        sty num                 ; where the command starts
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
:       jsr CHRIN               ; the status line
        pha
        jsr READST
        bne @st
        pla
        jsr CHROUT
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
there:  lda #0
        sta STATUS
        lda drive
        jsr LISTEN
        lda #$6F                ; channel 15
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a                   ; bit 7: no device
        rts

; cmd_dir: "$": the directory, as LIST shows it
cmd_dir:
        jsr there
        bcs @nodrv
        lda #1
        ldx #<txt_dollar
        ldy #>txt_dollar
        jsr SETNAM
        lda #2
        ldx drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @fail
        ldx #2
        jsr CHKIN
        bcs @fail
        jsr CHRIN               ; the load address
        jsr CHRIN
@line:  jsr CHRIN               ; the link: done when the file is
        jsr CHRIN
        jsr READST
        bne @done
        jsr CHRIN               ; the line number: the blocks
        sta num
        jsr CHRIN
        ldx num
        jsr LINPRT
        lda #' '
        jsr CHROUT
:       jsr CHRIN               ; the text
        beq :+
        jsr CHROUT
        jmp :-
:       lda #KEY_RETURN
        jsr CHROUT
        jsr STOP
        beq @done
        jsr READST
        beq @line
@done:  jsr CLRCHN
        lda #2
        jmp CLOSE
@fail:  jsr CLRCHN
        lda #2
        jsr CLOSE
@nodrv: lda #<txt_nodrv
        ldy #>txt_nodrv
        jmp puts

; ---------------------------------------------------------------------------

; puts: print the text at A/Y (ending in $00)
puts:   sta @p+1
        sty @p+2
        ldx #0
@p:     lda $FFFF,x
        beq :+
        jsr CHROUT
        inx
        bne @p
:       rts

        .segment "RODATA"

txt_hello:
        .byte "UMON64 V", UMON_VERSION, KEY_RETURN
        .byte "NAME ARGS, $, @CMD, #DRIVE, X", KEY_RETURN, 0
txt_ready:  .byte "-- END", KEY_RETURN, 0
txt_err:    .byte "-- ERROR ", 0
txt_noload: .byte "-- NOT LOADED: ", 0
txt_e4:     .byte "FILE NOT FOUND", KEY_RETURN, 0
txt_e5:     .byte "DEVICE NOT PRESENT", KEY_RETURN, 0
txt_long:   .byte "?NAME TOO LONG", KEY_RETURN, 0
txt_unit:   .byte "?DRIVE 8-30", KEY_RETURN, 0
txt_nodrv:  .byte "?NO DRIVE", KEY_RETURN, 0
txt_dollar: .byte "$"

        .include "launcher.inc"

        .segment "BSS"
sp_save:  .res 1
drive:    .res 1
sh_drive: .res 1
ended:    .res 1
num:      .res 2
line:     .res LINE_MAX+1
