; ===========================================================================
; feedback.inc - feedback (a bug, a wish) from inside a program, with the
; screen as it was, to the developers (docs/FEEDBACK.md). For development
; builds: `make FEEDBACK=1` (the default for now) defines FEEDBACK;
; without it a program includes nothing of this.
;
; C= + B or C= + @, or a click on the @ in the title bar's top right
; corner, loads
; FBLINE (cmds/fbline.s, one copy on the disk for all programs) from the
; drive the program came from (the folder ACCS, else the current one), at FB_MOD-$CBFF (EDITOR): what is there is
; kept in the RAM under the I/O meanwhile (FB_KEEP.., swapped with
; interrupts off, twice about 70 ms) and put back. A program with this
; file carries `#E` in its letters (it writes EDITOR): SCREEN parks for it
; (docs/CONSOLE.md), so no IRQ chained to SCREEN runs into FBLINE. FBLINE does the rest: the five
; lowest rows become a field to type in (up to about 200 characters;
; RETURN sends, RUN/STOP cancels), it makes the record (the program, the
; build, the text, the screen as it was) and sends it to the Ultimate, or
; adds it to the file FEEDBACK on the drive, says so on the status line
; (SENT, SAVED, NOT SAVED: and the drive's words), and puts the rows back.
; NO FBLINE on the status line when it is not there. The program's IRQ
; goes on all the while (its music plays on), but for the two swaps.
;
; The program calls:
;   fb_key    right after its GETIN, in its main loop: A the key (0 none);
;             C= + B or C= + @, or the left button just pressed with the pointer on
;             the corner (when ports.inc is included before this file),
;             opens the line; then A = 0. Flags as A. X, Y changed.
;   fb_icon   after it draws its title bar: the @ in its corner
;   fb_text   (with FB_TEXT defined) A/X a text (PETSCII $20-$5F, 0 at the
;             end, up to 198): sent at once with the screen, as if typed
;             and RETURN pressed (UILAB's like buttons); carry set when
;             it was sent or saved
; and defines before the include:
;   FB_ID     (.define) its name and version: "MIDIPLAY V", MIDIPLAY_VERSION
;   SCREEN    the screen; COL_EDIT, COL_SEL (the cursor), COL_KEY (theme.inc)
;   FB_COL    the corner's column (default 39)
;   FB_AT_VAR (optional) a byte holding the corner's glyph, for a program
;             whose font changes as it runs (UILAB's skins); else CH_FEEDBACK
; and includes glyphs.inc before it: the corner is CH_FEEDBACK (docs/GLYPHS.md;
; chars14_mac's @ $C0, the ROM font's reversed @ $80)
; The program's IRQ must not use FB_MOD-$CBFF (what is there is moved
; away meanwhile, and FBLINE's code is there: DISKUTIL's frame counter
; was, and changed it; the program asserts it). Uses app_drv
; (app.inc, with FEEDBACK): the drive it came from.
; ===========================================================================

.ifndef FB_COL
FB_COL = 39
.endif
.ifndef CH_FEEDBACK
        .error "feedback.inc: include glyphs.inc first (CH_FEEDBACK)"
.endif
FB_AT    = CH_FEEDBACK          ; the corner's @ (glyphs.inc)
FB_KEY   = $BF                  ; C= + B (GETIN)
FB_KEY2  = $A4                  ; C= + @ (the user: "C= @ IS A GOOD SHORTCUT")
FB_MOD   = $C100                ; FBLINE, to $CBFF (cmds/fbline.s)
FB_KEEP  = $D000                ; what was there, meanwhile (FB_KEEP +
                                ;  FB_MOD's low byte, to $DAFF): the RAM
                                ;  under the I/O. Not under the KERNAL any
                                ;  more: xdos64's library ($E000-$EBD2 in
                                ;  0.21) reached past $E800, and FBLINE's
                                ;  load left its code there for good
FB_RAM   = $34                  ; (R6510: all RAM, for the swap)
FB_ROW   = SCREEN + 24*40       ; the status line
FB_LF    = 13

; X = the drive, from the parameters: not app_drv, which in a program with
; its variables at FB_MOD is under the I/O by now (DISKUTIL hung in LOAD)
.macro fb_ldx
.ifdef FB_TEXT
        lda fb_par+2            ; (bit 7: the text at once)
        and #$7F
        tax
.else
        ldx fb_par+2
.endif
.endmacro

fb_icon:
.ifdef FB_AT_VAR
        lda FB_AT_VAR
.else
        lda #FB_AT
.endif
        sta SCREEN+FB_COL
        lda #COL_KEY
        sta $D800+FB_COL
        rts

fb_key: cmp #FB_KEY
        beq @go
        cmp #FB_KEY2
        beq @go
.ifdef mouse_cell
        pha                     ; the left button just pressed, on the
        lda in_p1               ;  corner
        and #MB_LEFT
        cmp fb_mb
        sta fb_mb
        beq @no
        tax
        beq @no
        lda mouse_on
        beq @no
        jsr mouse_cell
        lda mc_row
        bne @no
        lda mc_col
        cmp #FB_COL
        bne @no
        pla
        bcs @go                 ; (always: the cmp)
@no:    pla
.endif
        cmp #0
        rts
@go:    jsr fb_open
        lda #0
        rts

; fb_open: FBLINE loaded and called (it does the typing, the sending and
; the screen); not there: NO FBLINE on the status line for 2 seconds
.ifdef FB_TEXT
fb_text:
        sta fb_par+5
        stx fb_par+6
        lda app_drv             ; bit 7: FBLINE sends the text at once
        ora #$80
        bne fb_op2
.endif
fb_open:
        lda app_drv
fb_op2: sta fb_par+2
.ifdef PORTS_KEYS
        lda #0                  ; no mouse events typed (the shell's loop
        sta mk_on               ;  turns them on again)
.endif
        jsr fb_swap             ; EDITOR kept
        lda #fb_t_mod_n         ; LOAD"/ACCS/:FBLINE",drive,1: installed in
        ldx #<fb_t_mod          ;  a folder (a plain disk skips to the ":")
        ldy #>fb_t_mod
@load:  jsr SETNAM
        fb_ldx                  ; (its drive)
        lda #FB_LF
        ldy #1
        jsr SETLFS
        lda #0
        jsr LOAD
        bcc @there
        lda #6                  ; not there: the name alone, once
        cmp FNLEN
        beq @nomod
        ldx #<fb_t_name
        ldy #>fb_t_name
        bne @load               ; (always)
@there: lda #<fb_par
        ldx #>fb_par
        jsr FB_MOD              ; typed, the record made, sent or saved
        jmp @put
@nomod: lda #0                  ; not there: the drive's status read (its
        jsr SETNAM              ;  light off), "NO FBLINE"
        fb_ldx
        lda #FB_LF
        ldy #15
        jsr SETLFS
        jsr OPEN
        ldx #FB_LF
        jsr CHKIN
        bcs @cl
:       jsr CHRIN
        cmp #13
        beq @cl
        jsr READST
        beq :-
@cl:    jsr CLRCHN
        lda #FB_LF
        jsr CLOSE
        ldx #39                 ; the status line kept at FB_MOD (free
:       lda FB_ROW,x            ;  meanwhile), the message
        sta FB_MOD,x
        lda #FB_SPACE
        cpx #fb_t_nomod_n
        bcs :+
        lda fb_t_nomod,x
:       sta FB_ROW,x
        dex
        bpl :--
        lda #120                ; 2 s, or until a key
        sta FB_MOD+80
:       lda TIME+2
:       cmp TIME+2
        beq :-
        jsr GETIN
        bne :+
        dec FB_MOD+80
        bne :--
:       ldx #39                 ; the status line back
:       lda FB_MOD,x
        sta FB_ROW,x
        dex
        bpl :-
.ifdef FB_TEXT
        clc                     ; (not sent)
.endif
@put:   jsr fb_swap             ; EDITOR back (the flags kept)
        lda #0
        sta NDX
        rts

; fb_swap: FB_MOD-$CBFF and FB_KEEP.. swapped (interrupts off, the
; RAM under the I/O in)
fb_swap:
        php
        sei
        lda R6510
        pha
        lda #FB_RAM
        sta R6510
        lda #>FB_MOD
        sta @a+2
        sta @b+2
        lda #>FB_KEEP
        sta @c+2
        sta @d+2
        ldx #<FB_MOD
@a:     lda FB_MOD & $FF00,x
@c:     ldy FB_KEEP,x
@d:     sta FB_KEEP,x
        tya
@b:     sta FB_MOD & $FF00,x
        inx
        bne @a
        inc @a+2
        inc @b+2
        inc @c+2
        inc @d+2
        lda @a+2
        cmp #$CC
        bne @a
        pla
        sta R6510
        plp
        rts

FB_SPACE = $A0                  ; a space on the screen ($80 + its code)
fb_t_nomod: .repeat .strlen("NO FBLINE"), i     ; (as screen codes, $80 +)
              .byte (.strat("NO FBLINE", i) & $3F) | $80
            .endrepeat
fb_t_nomod_n = * - fb_t_nomod
fb_t_mod:   .byte "/ACCS/:"
fb_t_name:  .byte "FBLINE"
fb_t_mod_n = * - fb_t_mod
fb_t_id:    .byte FB_ID, 0
fb_par:     .word fb_t_id       ; FBLINE's parameters: the program, the
            .byte 0             ;  drive (fb_open sets it), the field's
            .byte COL_EDIT, COL_SEL ; colours
.ifdef FB_TEXT
            .word 0             ; fb_text's text (FBLINE's +5)
.endif

        .pushseg
        .segment "BSS"
fb_mb:   .res 1                 ; the left button, as last seen
        .popseg
