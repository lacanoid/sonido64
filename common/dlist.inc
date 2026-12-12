; ===========================================================================
; dlist.inc - display lists: one raster IRQ that runs a list of entries
; down the frame (docs/DLIST.md). From the first run64's demos/raster.s
; (github.com/lacanoid/run64): the same idea, a list read by the IRQ, each
; entry's first word saying what it is; here with 9-bit lines, a real END,
; several pokes at once, a jump, a list swapped between frames, the
; KERNAL's IRQ once a frame where the list says, and everything put back.
;
; An entry starts with a word (low byte first); its high byte says what:
;
;   $0000-$01FF  WAIT  for that line (0-311 PAL, 0-262 NTSC). The
;                      entries after it run from the start of that line
;                      on (below: timing). A line the machine has not
;                      (NTSC: past 262, or 261) ends the frame there, as
;                      END: put the KERNAL before such lines.
;   $02xx        an op, xx:  0 END     the frame's end: the list from its
;                                      start again at line 0, the one given
;                                      by dl_set from now on (if any)
;                            1 KERNAL  the KERNAL's IRQ (keys, clock) when
;                                      this IRQ ends (once a frame!)
;                            2 JUMP    word: go on in that list
;                            3 POKES   word addr, byte n, n bytes: stored
;                                      at addr, addr+1 ... addr+n-1
;   $0300-$CFFF  CALL  that routine (JSR; A X Y its own); then the list
;                      goes on
;   $D000-$FFFF  POKE  a byte follows: stored there (the I/O chips)
;
; Macros: DL_WAIT line, DL_POKE addr, value (a constant addr: $D000 up a
; POKE, lower a POKES), DL_POKES addr, v0 [, v1 ... v7], DL_CALL routine,
; DL_KERNAL, DL_JUMP list, DL_END. A list ends with DL_END (or a JUMP to
; one that does); its WAITs go down the frame in order; Y indexes it, so
; it is at most 256 bytes (go on with DL_JUMP); one DL_KERNAL a frame.
;
;   jsr dl_start   X/Y the list (low, high): the last line found (a frame
;                  at most), the IRQ ours (CINV kept), CIA 1's timer IRQ
;                  off, the raster IRQ on; the list from the next line 0
;   jsr dl_set     X/Y another list: shown from the next frame (at END),
;                  so a program builds the next in a second buffer and
;                  swaps them without tearing. dl_frame counts the ENDs.
;   jsr dl_stop    the IRQ as found: CINV, the VIC's IRQ mask, CIA 1's
;                  timer IRQ on. Registers the list poked are the
;                  program's to put back (sys_quit does $D011 $D018 $D020
;                  $D021).
;
; Timing (no stable raster): a WAIT for line n more than DL_NEAR (5)
; lines ahead sets the IRQ DL_LEAD (3) lines early and ends this one; a
; nearer one is waited for at once. Then up to two POKEs after it are
; read, line n waited for on the raster and they are stored at about
; cycles 6-12 and 10-16 of it: the horizontal blank and the left border's
; first pixels (the 40 columns start at 17), so a background colour
; changes cleanly at the line's start and a border colour may flicker a
; few pixels at the left edge. Later entries take about 45 cycles each (a
; third POKE near the line's end, a fourth in the next line), a POKES
; about 50 and 20 a byte. From one WAIT's stores to the next's: about 3
; lines (PAL, two POKEs each), so WAITs 4 lines apart are on time, nearer
; ones late. A bad line (in the text, the first line of each row: 51 + 8r
; with YSCROLL 3) holds the CPU from cycle 12 for 40 cycles: a WAIT on one
; or just below may come late; WAIT for 50 + 8r (the line above a row)
; for clean colour bars. A stable raster (to the cycle) is not done yet.
; DL_LEAD can be set before the include.
;
; The program gives DL_ZP (2 bytes of zero page: the list's address).
; Hardware by its own names (DL_...); CINV from sys.inc. The variables in
; BSS (17 bytes). The KERNAL's IRQ runs once a frame: TIME counts frames
; (50 a second on PAL), the keys are scanned then.
; ===========================================================================

DL_CTRL1  = $D011               ; the VIC-II: control 1 (bit 7: raster bit 8)
DL_RASTER = $D012
DL_IRR    = $D019               ; its interrupts: what came
DL_IMR    = $D01A               ;  what is on
DL_ICR1   = $DC0D               ; CIA 1's interrupt control
.ifndef DL_LEAD
DL_LEAD   = 3                   ; the IRQ this many lines before a WAIT's
.endif
DL_NEAR   = DL_LEAD + 2         ; a WAIT this near: waited for in the IRQ

DLOP_END    = 0                 ; the ops: $02xx, xx
DLOP_KERNAL = 1
DLOP_JUMP   = 2
DLOP_POKES  = 3

.macro DL_WAIT line
        .assert (line) >= 0 && (line) < 312, error, "DL_WAIT: a line 0-311"
        .word line
.endmacro
.macro DL_POKE addr, value
  .if (addr) >= $D000
        .word addr
        .byte value
  .else
        DL_POKES addr, value
  .endif
.endmacro
.macro DL_POKES addr, v0, v1, v2, v3, v4, v5, v6, v7
        .byte DLOP_POKES, 2
        .word addr
        .byte .paramcount - 1
        .byte v0
  .ifnblank v1
        .byte v1
  .endif
  .ifnblank v2
        .byte v2
  .endif
  .ifnblank v3
        .byte v3
  .endif
  .ifnblank v4
        .byte v4
  .endif
  .ifnblank v5
        .byte v5
  .endif
  .ifnblank v6
        .byte v6
  .endif
  .ifnblank v7
        .byte v7
  .endif
.endmacro
.macro DL_CALL routine
        .assert (routine) >= $0300 && (routine) < $D000, error, "DL_CALL: a routine at $0300-$CFFF"
        .word routine
.endmacro
.macro DL_KERNAL
        .byte DLOP_KERNAL, 2
.endmacro
.macro DL_JUMP list
        .byte DLOP_JUMP, 2
        .word list
.endmacro
.macro DL_END
        .byte DLOP_END, 2
.endmacro

; dl_start: X/Y the list
dl_start:
        stx dl_sl
        sty dl_sh
:       bit DL_CTRL1            ; the last line: the highest seen while
        bpl :-                  ;  bit 8 is set (311 PAL, 261 or 262
@max:   lda DL_RASTER           ;  NTSC; one less if read at the wrap)
        bit DL_CTRL1
        bpl :+
        sta dl_max
        bmi @max
:       sei
        lda #0
        sta dl_kf
        sta dl_nf
        sta dl_tn               ; (line 0: the list's start, no wait)
        sta dl_th
        jsr dl_home
        lda CINV
        sta dl_cinv
        lda CINV+1
        sta dl_cinv+1
        lda #<dl_irq
        sta CINV
        lda #>dl_irq
        sta CINV+1
        lda #$7F                ; CIA 1's timer IRQ off
        sta DL_ICR1
        lda DL_ICR1
        lda DL_IMR
        sta dl_imr
        jsr dl_top
        lda #1
        sta DL_IRR
        ora DL_IMR
        sta DL_IMR
        cli
        rts

; dl_stop: the IRQ as dl_start found it
dl_stop:
        sei
        lda dl_imr
        sta DL_IMR
        lda #1
        sta DL_IRR
        lda dl_cinv
        sta CINV
        lda dl_cinv+1
        sta CINV+1
        lda #$81                ; CIA 1's timer IRQ on (as the KERNAL has it)
        sta DL_ICR1
        cli
        rts

; dl_set: X/Y the list from the next frame on
dl_set: php
        sei
        stx dl_nl
        sty dl_nh
        lda #1
        sta dl_nf
        plp
        rts

; dl_home: the list from its start
dl_home:
        lda dl_sl
        sta DL_ZP
        lda dl_sh
        sta DL_ZP+1
        ldy #0
        sty dl_y
        rts

; dl_top: the IRQ at line 0 (bit 8 first)
dl_top: lda DL_CTRL1
        and #$7F
        sta DL_CTRL1
        lda #0
        sta DL_RASTER
        rts

; dl_irq: (CINV: A X Y on the stack)
dl_oth: jmp (dl_cinv)           ; not the raster's: on to the IRQ found
dl_irq: lda DL_IRR
        sta DL_IRR
        lsr a
        bcc dl_oth
        ldy dl_y
; dl_go: Y the entry after a WAIT: up to two POKEs read, line dl_tn waited
; for, then stored at once
dl_go:  lda (DL_ZP),y           ; the first: its address
        sta dl_f1+1
        iny
        lda (DL_ZP),y
        cmp #$D0
        bcc @none
        sta dl_f1+2
        iny
        lda (DL_ZP),y
        tax                     ; its value
        iny
        lda (DL_ZP),y           ; the second
        sta dl_f2+1
        iny
        lda (DL_ZP),y
        cmp #$D0
        bcc @one
        sta dl_f2+2
        iny
        lda (DL_ZP),y
        iny
        sty dl_y
        tay                     ; its value
        bcs @spin               ; (always)
@one:   dey                     ; (the second's start)
        sty dl_y
        lda #<dl_v2             ; (the second: nowhere)
        sta dl_f2+1
        lda #>dl_v2
        sta dl_f2+2
        bcc @spin
@none:  dey
        sty dl_y
        lda #<dl_v2             ; neither
        sta dl_f1+1
        sta dl_f2+1
        lda #>dl_v2
        sta dl_f1+2
        sta dl_f2+2
@spin:  lda DL_RASTER           ; at line dl_tn or past it: at once
        sec                     ;  (the low bytes' difference: the IRQ
        sbc dl_tn               ;  came a few lines before)
        bpl dl_f1
        lda dl_tn
:       cmp DL_RASTER
        bne :-
dl_f1:  stx dl_v2
dl_f2:  sty dl_v2
        ldy dl_y
; dl_run: the entries from Y
dl_run: lda (DL_ZP),y
        tax
        iny
        lda (DL_ZP),y
        iny
        cmp #2
        bcc dl_wait
        cmp #$D0
        bcs :+
        jmp dl_nopk
:       sta dl_pk+2             ; POKE
        stx dl_pk+1
        lda (DL_ZP),y
        iny
dl_pk:  sta $FFFF
        jmp dl_run
; dl_wait: A the line's bit 8, X its low byte. Near (DL_NEAR lines or
; less, or past): waited for here; else the IRQ DL_LEAD lines before it
dl_wait:
        sty dl_y
        ldy dl_th               ; the WAIT before's bit 8
        sty dl_t
        ldy #0
        lsr a
        bcc :+
        ldy #$80
        cpx dl_max              ; past the last line (NTSC): the frame's
        beq :+                  ;  end, as END
        bcc :+
        lda dl_t
        sta dl_th
        jmp dl_end
:       stx dl_tn
        sty dl_th               ; bit 8: $00 or $80
:       ldx DL_RASTER           ; the line now
        lda DL_CTRL1
        cpx DL_RASTER
        bne :-
        eor dl_th
        bmi @hi
        txa                     ; the same bit 8: now - n
        sec
        sbc dl_tn
        bcs @near               ; (past)
@d:     cmp #<-DL_NEAR
        bcs @near
@far:   lda dl_tn               ; far: the IRQ, the low byte, then bit 8
        sbc #DL_LEAD-1          ;  (C clear)
        sta DL_RASTER
        lda dl_th
        sbc #0
        and #$80
        sta dl_t
        lda DL_CTRL1
        and #$7F
        ora dl_t
        sta DL_CTRL1
        jmp dl_exit
@hi:    lda dl_th               ; now past 255, n not: past
        beq @near
        lda dl_t                ; n past 255, now not: after the frame's
        bpl :+                  ;  end if the WAIT before was past 255
        stx dl_tn               ;  too (NTSC: lines clamped): at once
        bmi @near
:       txa                     ; else 256 + n - now
        sec
        sbc dl_tn
        bcc @far                ; (more than 256)
        bcs @d
@near:  lda #1                  ; here (its IRQ's flag cleared)
        sta DL_IRR
        ldy dl_y
        jmp dl_go
dl_nopk:
        cmp #2
        bne dl_call
        txa                     ; an op
        beq dl_end
        dex
        beq dl_kern
        dex
        beq dl_jump
        lda (DL_ZP),y           ; POKES: the address, n, the bytes
        sta dl_ps+1
        iny
        lda (DL_ZP),y
        sta dl_ps+2
        iny
        lda (DL_ZP),y
        sta dl_n
        iny
        ldx #0
:       lda (DL_ZP),y
        iny
dl_ps:  sta $FFFF,x
        inx
        cpx dl_n
        bne :-
        jmp dl_run
dl_kern:
        lda #1
        sta dl_kf
        jmp dl_run
dl_jump:
        lda (DL_ZP),y
        tax
        iny
        lda (DL_ZP),y
        stx DL_ZP
        sta DL_ZP+1
        ldy #0
        jmp dl_run
dl_call:
        stx dl_cl+1
        sta dl_cl+2
        sty dl_y
dl_cl:  jsr $FFFF
        ldy dl_y
        jmp dl_run
dl_end: inc dl_frame
        lda dl_nf               ; a new list: from now on
        beq :+
        lda dl_nl
        sta dl_sl
        lda dl_nh
        sta dl_sh
        lda #0
        sta dl_nf
:       jsr dl_home
        lda dl_th               ; the frame's end passed (NTSC, the lines
        bpl :+                  ;  clamped to the last): the list again
        bit DL_CTRL1            ;  from here
        bmi :+
        lda #0
        sta dl_th
        jmp dl_run
:       lda #0
        sta dl_th
        sta dl_tn
        jsr dl_top
; dl_exit: the IRQ's end, through the KERNAL's when the list asked
dl_exit:
        lda dl_kf
        bne :+
        pla
        tay
        pla
        tax
        pla
        rti
:       lda #0
        sta dl_kf
        cli                     ; (the next raster IRQs come on time)
        jmp (dl_cinv)

        .segment "BSS"
dl_sl:    .res 1                ; the list (dl_start, dl_set)
dl_sh:    .res 1
dl_nl:    .res 1                ; the next (dl_set), if dl_nf
dl_nh:    .res 1
dl_nf:    .res 1
dl_y:     .res 1                ; where in it
dl_tn:    .res 1                ; the WAIT's line (low byte)
dl_th:    .res 1                ;  its bit 8 ($00, $80)
dl_t:     .res 1
dl_max:   .res 1                ; the last line (low byte; bit 8 set)
dl_kf:    .res 1                ; 1: the KERNAL's IRQ at the IRQ's end
dl_n:     .res 1                ; (POKES)
dl_v2:    .res 1                ; (the second POKE's value; the stores'
                                ;  nowhere)
dl_frame: .res 1                ; ENDs (frames) counted
dl_cinv:  .res 2                ; the IRQ as found
dl_imr:   .res 1
        .segment "CODE"
