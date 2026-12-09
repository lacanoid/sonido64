; ===========================================================================
; launcher.inc - Minibench's resident part, in the tape buffer
; ($0334: 8 unused bytes, then the tape buffer at $033C)
;
; Minibench copies it there at start, fills in the program's name and
; drive and jumps to l_run (the data comes first: no jump at its start).
; It hooks BASIC's error/READY vector ($0300),
; loads the program to the start of BASIC and RUNs it. When the program
; ends (BASIC says READY, or an error, or RUN/STOP + RESTORE), the hook
; takes itself out, keeps the error number and loads Minibench again from
; the drive it came from. Holding RUN/STOP then stays in BASIC instead.
; Before loading, it waits until no key is held (at most about a second)
; and empties the keyboard buffer: the keys that ended the program (as
; C= + Q) are not typed into BASIC or the next program.
; ===========================================================================

IERROR  = $0300                 ; BASIC: print an error / READY (X)
STKEY   = $91                   ; $7F while RUN/STOP is held
TXTTAB  = $2B
VARTAB  = $2D
LINKPRG = $A533                 ; BASIC ROM: link the lines
RUNC    = $A659                 ; reset for RUN (CLR)
STXTPT  = $A68E                 ; the text pointer to the start
NEWSTT  = $A7AE                 ; run the next statement

        .segment "LAUNCH"

l_sig:  .byte "MB"              ; there: Minibench has run before
l_dev:  .byte 8                 ; the program's drive
l_mbdev: .byte 8                ; Minibench's drive
l_last: .byte 0                 ; the file last run (its place in the list)
l_top:  .byte 0                 ; the list's first row then
l_err:  .byte $FF               ; how it ended: $80 READY, $FE not loaded,
                                ; else a BASIC error number
l_len:  .byte 0
l_name: .res 16
l_old:  .word 0                 ; $0300 as it was
l_mb:   .byte MB_FILE
L_MB_LEN = .strlen(MB_FILE)
        .assert .strlen(MB_FILE) > 3, error, "MB_FILE: a name after the slashes and colon"
        .assert >l_mb = >(l_mb+L_MB_LEN), error, "MB_FILE crosses a page"

l_run:  jsr l_keys               ; RETURN (or fire) let go
        lda IERROR              ; hook READY
        sta l_old
        lda IERROR+1
        sta l_old+1
        lda #<l_hook
        sta IERROR
        lda #>l_hook
        sta IERROR+1
        lda l_len
        ldx #<l_name
        ldy #>l_name
        jsr SETNAM
        lda l_dev
        jsr l_load
        bcc l_start
        ldx #$FE                ; not loaded: back to Minibench
        jmp l_hook
l_start:
        stx VARTAB              ; the program's end
        sty VARTAB+1
        jsr LINKPRG
        jsr RUNC
        jsr STXTPT
        jmp NEWSTT

; l_mbload: A/X = the name's length and low byte: load it from
; Minibench's drive
l_mbload:
        ldy #>l_mb
        jsr SETNAM
        lda l_mbdev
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
        lda #L_MB_LEN           ; MB_FILE ("//:MB64": from the root)
        ldx #<l_mb
        jsr l_mbload
        bcc l_start
        lda #L_MB_LEN-3         ; not there (or "//:" not understood):
        ldx #<(l_mb+3)          ; "MB64" in the current directory
        jsr l_mbload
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
