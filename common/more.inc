; ===========================================================================
; more.inc - SPACE pauses text output, as run64's pip does (the user,
; 2026-12-12: "you can pause and continue with spacebar, which is super
; useful"); docs/SHELL.md, Pausing the output.
;
; more: call where a text loop called STOP (after a line, or a character).
; Returns Z set: stop (RUN/STOP), Z clear: go on. SPACE pauses until the
; next key: RUN/STOP then stops, any other key goes on. Other keys typed
; meanwhile are dropped. Needs STOP, GETIN (sys.inc).
;
; MORE_FILE defined: the text comes from a file through CHKIN and CHRIN
; (CLI's T). GETIN reads the current input, so it would take the file's
; characters for keys (TYPE lost letters so from 0.64 to 0.85): the
; keyboard is made the input for it, DFLTN as it was after.
; ===========================================================================

MORE_STOPKEY = $03              ; what GETIN gives for RUN/STOP

more:   jsr STOP
        beq @r                  ; RUN/STOP held: Z set
        jsr more_key
        cmp #' '
        bne @go
@w:     jsr more_key               ; paused: wait for a key
        beq @w
        cmp #MORE_STOPKEY
        beq @r                  ; RUN/STOP: Z set
@go:    lda #1                  ; Z clear: go on
@r:     rts

.ifdef MORE_FILE
more_key:
        lda DFLTN
        pha
        lda #0                  ; (the keyboard)
        sta DFLTN
        jsr GETIN
        tax
        pla
        sta DFLTN
        txa
        rts
.else
more_key = GETIN
.endif
