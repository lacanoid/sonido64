; ===========================================================================
; screen.inc - SCREEN, the console driver, for the programs that use it
; (docs/CONSOLE.md; cmds/screen.s)
;
; SCREEN lives in DRIVER0-2 ($C800-$CAFF): a driver's header (driver.inc:
; DC_POINTER, kind 1 the 1351), "SC" and its version, then the mouse at
; fixed places, read by the program at any time (the IRQ keeps them):
;
;   SC_X, SC_Y    the pointer's hot spot, 0-319 and 0-199, 16 bits each
;   SC_BTN        the buttons held: MB_LEFT $10, MB_RIGHT $01 (0 until a
;                 mouse is seen: a joystick in port 1 is never a mouse)
;   SC_CLICK      what happened since the program last cleared it: bit 0
;                 a left click, bit 1 a double click, bit 2 a right click
;   SC_WHEEL      the wheel's notches since cleared (signed, + down)
;   SC_COL, SC_ROW the text cell under the pointer
;   SC_SEEN       1 once the mouse has moved
;   SC_MODE       0 text, 1 the bitmap (SCREEN BITMAP)
;   SC_TICK       counts the IRQs (60 a second)
;   SC_SHOW       1 the pointer shown (when the mouse is seen), 0 hidden
;   SC_HOT        the hot spot's x in the picture (SF_SHAPE's Y)
;   SC_FRAME      a routine JSR'd from SCREEN's IRQ (2 bytes; an RTS)
;   SC_OUT        the bitmap part's CHROUT (0: not loaded)
;   SC_PAPER      the paper for the bitmap's text (COLOR is the ink)
;   SC_GEN        counts the pictures set (SF_SHAPE)
;
; The functions, by the header (DV_FN: an offset in the page), sc_call:
;   SF_HOOK   SCREEN's vectors in again (IRQ, NMI, KEYLOG, CHROUT)
;   SF_SHAPE  A/X = the picture: 63 bytes of a sprite, then its colour;
;             Y = the hot spot's x (SCREEN keeps a copy at $02C0)
; Taken out by SCREEN OFF (the installer), not by a function.
;
; sc_find (in sc_code): carry clear when SCREEN is there (its "SC" and, with the core,
; its DRV_MAP bit), else carry set: the program does without it (its own
; ports.inc). The bitmap's codes: CHR$(2) on, CHR$(130) off, CHR$(1) and a
; colour's code: the paper (as the ink's codes).
; ===========================================================================

SC_PAGE  = DRIVER0
SC_SIG   = SC_PAGE + 4          ; "SC", then the version (BCD, 0.01 $01)
SC_X     = SC_PAGE + 7
SC_Y     = SC_PAGE + 9
SC_BTN   = SC_PAGE + 11
SC_CLICK = SC_PAGE + 12
SC_WHEEL = SC_PAGE + 13
SC_COL   = SC_PAGE + 14
SC_ROW   = SC_PAGE + 15
SC_SEEN  = SC_PAGE + 16
SC_MODE  = SC_PAGE + 17
SC_TICK  = SC_PAGE + 18
SC_SHOW  = SC_PAGE + 19
SC_HOT   = SC_PAGE + 20
SC_FRAME = SC_PAGE + 21
SC_OUT   = SC_PAGE + 29
SC_PAPER = SC_PAGE + 31
SC_GEN   = SC_PAGE + 32

SF_HOOK  = 0
SF_SHAPE = 1

SCK_1351 = 1                    ; DV_KIND's kind: the 1351
SC_BMP_ON  = 2                  ; the bitmap's CHR$ codes
SC_BMP_OFF = 130
SC_PAPER_C = 1                  ;  (then a colour's code)

; sc_code: the two routines, where the program puts them (in its code,
; after its start); sc_call needs sc_vec, 2 bytes of the program's
.macro sc_code
; sc_find: carry clear when SCREEN is installed
sc_find:
        lda SC_SIG
        cmp #'S'
        bne @no
        lda SC_SIG+1
        cmp #'C'
        bne @no
        lda MEM_NUCLEUS         ; with the core: its slot's bit too
        cmp #'X'
        bne @yes
        lda MEM_NUCLEUS+1
        cmp #'D'
        bne @yes
        lda DRIVER4+3           ; (DRV_MAP)
        lsr a
        bcc @no
@yes:   clc
        rts
@no:    sec
        rts

; sc_call: X = a function (SF_), A its argument: through the header
sc_call:
        pha
        lda SC_PAGE+2,x
        sta sc_vec
        lda #>SC_PAGE
        sta sc_vec+1
        pla
        jmp (sc_vec)
.endmacro
