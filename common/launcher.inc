; ===========================================================================
; launcher.inc - a shell's resident part, in the tape buffer
; ($0334: 8 unused bytes, then the tape buffer at $033C): shared by
; Minibench and umon64 (docs/SHELL.md)
;
; The shell defines SHELL_SIG (two characters, its own) and SHELL_FILE
; (the file it is loaded again from), copies the launcher at start, puts
; the command line in BUF (the program's name first, then a space and the
; arguments, a $00 at the end), sets l_len to the name's length and COUNT
; to where the arguments start, and jumps to l_run (the data comes first:
; no jump at its start).
; It hooks BASIC's error/READY vector ($0300),
; loads the program to the start of BASIC and RUNs it. When the program
; ends (BASIC says READY, or an error, or RUN/STOP + RESTORE), the hook
; takes itself out, keeps the error number and loads the shell again from
; the drive it came from. Holding RUN/STOP then stays in BASIC instead.
; Before loading, it waits until no key is held (at most about a second)
; and empties the keyboard buffer: the keys that ended the program (as
; C= + Q) are not typed into BASIC or the next program.
; ===========================================================================

.ifndef CIA1_PRA
CIA1_PRA = $DC00                ; keyboard columns
CIA1_PRB = $DC01                ; keyboard rows
.endif

        .segment "LAUNCH"

l_sig:  .byte SHELL_SIG         ; there: this shell has run before
l_dev:  .byte 8                 ; the program's drive
l_shdev: .byte 8                ; the shell's drive
l_state: .byte 0, 0             ; the shell's own (Minibench: the list)
l_err:  .byte $FF               ; how it ended: $80 READY, $F0 + the
                                ; KERNAL's error when not loaded, else a
                                ; BASIC error number
l_len:  .byte 0                 ; the name's length (at BUF)
l_old:  .word 0                 ; $0300 as it was
l_sh:   .byte SHELL_FILE
L_SH_LEN = .strlen(SHELL_FILE)
        .assert .strlen(SHELL_SIG) = 2, error, "SHELL_SIG: two characters"
        .assert .strlen(SHELL_FILE) > 3, error, "SHELL_FILE: a name after the slashes and colon"
        .assert >l_sh = >(l_sh+L_SH_LEN), error, "SHELL_FILE crosses a page"

l_run:  jsr l_keys               ; RETURN (or fire) let go
        lda IERROR              ; hook READY
        sta l_old
        lda IERROR+1
        sta l_old+1
        lda #<l_hook
        sta IERROR
        lda #>l_hook
        sta IERROR+1
        lda l_len               ; the name, at the command line's start
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda l_dev
        jsr l_load
        bcc l_start
        ora #$F0                ; not loaded: $F0 + the KERNAL's error
        tax                     ; (4 file not found, 5 no device),
        jmp l_hook              ; back to the shell
l_start:
        stx VARTAB              ; the program's end
        sty VARTAB+1
        jsr LNKPRG
        jsr RUNC
        jsr STXTPT
        jmp NEWSTT

; l_shload: A/X = the name's length and low byte: load it from
; the shell's drive
l_shload:
        ldy #>l_sh
        jsr SETNAM
        lda l_shdev
; l_load: A = drive, the name set: load it to the start of BASIC
; (X/Y its end; carry set on an error)
l_load: tax
        ldy #0                  ; secondary 0: to the address given
        tya                     ; (file number 0: LOAD does not use it)
        jsr SETLFS
        lda #0
        ldx TXTTAB
        ldy TXTTAB+1
        jmp LOAD

l_hook: stx l_err
        lda l_old               ; unhook
        sta IERROR
        lda l_old+1
        sta IERROR+1
        lda STKEY               ; RUN/STOP held: stay in BASIC
        cmp #$7F
        beq @basic
        jsr l_keys
        lda #L_SH_LEN           ; SHELL_FILE ("//:MB64": from the root)
        ldx #<l_sh
        jsr l_shload
        bcc l_start
        lda #L_SH_LEN-3         ; not there (or "//:" not understood):
        ldx #<(l_sh+3)          ; "MB64" in the current directory
        jsr l_shload
        bcc l_start
@basic: ldx #$80                ; READY.
        jmp (IERROR)

; l_keys: wait until no key is held (or about a second), then no keys
; waiting
l_keys: ldx #0
        ldy #0
@w:     lda #0                  ; all columns: any key pulls a row low
        sta CIA1_PRA
        lda CIA1_PRB
        cmp #$FF
        beq @up
        dex
        bne @w
        dey
        bne @w
@up:    lda #$7F
        sta CIA1_PRA
        lda #0
        sta NDX
        rts

        .assert * <= $03FC, error, "the launcher does not fit in the tape buffer"

        .segment "CODE"
