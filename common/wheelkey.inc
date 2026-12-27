; ===========================================================================
; wheelkey.inc - the wheel over a value in the button bar (docs/GUI.md,
; Mouse: the wheel): as its key, up a step more, down (the letter shifted) a
; step less. Included after ports.inc (PORTS_WHEEL); the program has bar_key
; (the key at each column of BAR_ROW), mouse_on, full, and wk_keys, the WK_N
; letters that are values.
; ===========================================================================

; wheel_key: once a frame, after mouse_get: carry set, A the key; else X
; and A lost, wheel says whether it turned (0: no)
wheel_key:
        jsr wheel_poll
        lda wheel
        beq @no
        lda mouse_on
        beq @off
        lda full
        bne @no
        jsr mouse_cell
        lda mc_row
        ldx mc_col
.ifdef BAR_ROW2                 ; (a second row of them: bar_key2)
        cmp #BAR_ROW2
        bne :+
        lda bar_key2,x
        jmp @k
:
.endif
        cmp #BAR_ROW
        bne @no
        lda bar_key,x
@k:     ldx #WK_N-1
:       cmp wk_keys,x
        beq @yes
        dex
        bpl :-
        lda #0                  ; (another button: nothing)
@off:   sta wheel
@no:    clc
        rts
@yes:   ldx wheel
        bmi :+
        ora #$80
:       sec
        rts
