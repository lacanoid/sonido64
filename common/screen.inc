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
;   SC_COL, SC_ROW the text cell under the pointer (FULL, dragged: the
;                 screen's row; $FF above it)
;   SC_SEEN       1 once the mouse has moved
;   SC_MODE       0 text, 1 the bitmap (SCREEN BITMAP)
;   SC_TICK       counts the IRQs (60 a second; FULL: once a frame)
;   SC_SHOW       1 the pointer shown (when the mouse is seen), 0 hidden
;   SC_HOT        the hot spot's x in the picture (SF_SHAPE's Y)
;   SC_FRAME      a routine JSR'd from SCREEN's IRQ (2 bytes; an RTS)
;   SC_OUT        the bitmap part's CHROUT (0: not loaded)
;   SC_PAPER      the paper for the bitmap's text (COLOR is the ink)
;   SC_GEN        counts the pictures set (SF_SHAPE)
;   SC_PART       what is in EDITOR: 0 nothing, 1 the bitmap, 2 FULL
;   SC_PAUSE      FULL: 1 while the raster list waits (a program with its
;                 own IRQ: +G, or no letters)
;   SC_DRAG       FULL: the rows the screen is dragged down
;   SC_BMP        the bitmap's page (SCREEN BITMAP, as the C128's VM2):
;                 $E0 HIGH (VIC bank 3, under the KERNAL), $20 LOW (bank
;                 0, TXTTAB at $4001); read it with SC_PART 1
;   SC_MTX        its colours' page: $D8 HIGH (under I/O), $0C LOW
;
; The functions, by the header (DV_FN: an offset in the page), sc_call:
;   SF_HOOK   SCREEN's vectors in again (IRQ, NMI, KEYLOG, CHROUT)
;   SF_SHAPE  A/X = the picture: 63 bytes of a sprite, then its colour;
;             Y = the hot spot's x (SCREEN keeps a copy at $02C0)
;   SF_LIST   (FULL) A/Y = the program's raster list (common/raster.inc's
;             format), run from the screen's top each frame: its WAIT m
;             is m lines below line 48 + 8 x SC_DRAG; 0/0 none. Carry
;             set: no FULL. No RS_LATE; its RS_KERNAL is skipped
; Taken out by SCREEN OFF (the installer), not by a function.
;
; SCREEN MOUSE (the mouse alone, under the KERNAL) keeps a copy of these
; in DRIVER0, header and all (SC_PART 0, SF_LIST carry set), each IRQ
; while the copy is intact: a program that wrote DRIVER0 finds none.
;
; sc_find (in sc_code): carry clear when SCREEN is there (its "SC" and, with the core,
; its DRV_MAP bit), else carry set: the program does without it (its own
; ports.inc). The bitmap's codes: CHR$(2) on, CHR$(130) off, CHR$(1) and a
; colour's code: the paper (as the ink's codes).
; ===========================================================================

SC_PAGE  = DRIVER0
SC_SIG   = SC_PAGE + 5          ; "SC", then the version (BCD, 0.03 $03;
                                ;  SCREEN MOUSE's copy: + $80)
SC_X     = SC_SIG + 3
SC_Y     = SC_SIG + 5
SC_BTN   = SC_SIG + 7
SC_CLICK = SC_SIG + 8
SC_WHEEL = SC_SIG + 9
SC_COL   = SC_SIG + 10
SC_ROW   = SC_SIG + 11
SC_SEEN  = SC_SIG + 12
SC_MODE  = SC_SIG + 13
SC_TICK  = SC_SIG + 14
SC_SHOW  = SC_SIG + 15
SC_HOT   = SC_SIG + 16
SC_FRAME = SC_SIG + 17
SC_PAPER = SC_SIG + 19
SC_GEN   = SC_SIG + 20
SC_PART  = SC_SIG + 21          ; in EDITOR: 0 nothing, 1 the bitmap, 2 FULL
SC_PAUSE = SC_SIG + 22          ; FULL's raster list paused (a program of its own)
SC_DRAG  = SC_SIG + 23          ; FULL: the screen dragged down this many rows
SC_OUT   = SC_SIG + 32          ; the bitmap part's CHROUT (0: not loaded)
SC_BMP   = SC_SIG + 36          ; the bitmap's page: $E0 HIGH, $20 LOW
SC_MTX   = SC_SIG + 37          ; its colours' page: $D8 HIGH, $0C LOW

SF_HOOK  = 0
SF_SHAPE = 1
SF_LIST  = 2                    ; FULL: A/Y = a raster list (0: none)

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
