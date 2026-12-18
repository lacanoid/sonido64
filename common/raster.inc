; ===========================================================================
; raster.inc - display lists: one raster IRQ that runs a list of entries
; down the frame (docs/RASTER.md). From the first run64's demos/raster.s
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
;                                      by rs_set from now on (if any)
;                            1 KERNAL  the KERNAL's IRQ (keys, clock) when
;                                      this IRQ ends (once a frame!)
;                            2 JUMP    word: go on in that list
;                            3 POKES   word addr, byte n, n bytes: stored
;                                      at addr, addr+1 ... addr+n-1
;   $0300-$CFFF  CALL  that routine (JSR; A X Y its own); then the list
;                      goes on
;   $D000-$FFFF  POKE  a byte follows: stored there (the I/O chips)
;
; Macros: RS_WAIT line, RS_POKE addr, value (a constant addr: $D000 up a
; POKE, lower a POKES), RS_POKES addr, v0 [, v1 ... v7], RS_CALL routine,
; RS_KERNAL, RS_JUMP list, RS_END. A list ends with RS_END (or a JUMP to
; one that does); its WAITs go down the frame in order; Y indexes it, so
; it is at most 256 bytes (go on with RS_JUMP); one RS_KERNAL a frame.
;
;   jsr rs_start   X/Y the list (low, high): the last line found (a frame
;                  at most), the IRQ ours (CINV kept), CIA 1's timer IRQ
;                  off, the raster IRQ on; the list from the next line 0
;   jsr rs_set     X/Y another list: shown from the next frame (at END),
;                  so a program builds the next in a second buffer and
;                  swaps them without tearing. rs_frame counts the ENDs.
;   jsr rs_stop    the IRQ as found: CINV, the VIC's IRQ mask, CIA 1's
;                  timer IRQ on. Registers the list poked are the
;                  program's to put back (sys_quit does $D011 $D018 $D020
;                  $D021).
;
; Timing (no stable raster): a WAIT for line n more than RS_NEAR (5)
; lines ahead sets the IRQ RS_LEAD (3) lines early and ends this one; a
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
; RS_LEAD can be set before the include.
;
; Two lists (RS_TWO = 1 before the include; 195 bytes more, 10 of BSS):
; A, the screen above, and B, the screen below from line S (rs_split, 2
; bytes; rs_b B's address). A's entries run until a WAIT at S or past
; it, or its END: there A stops and B runs, its first entries at S (no
; WAIT first), its WAIT m at line S + m (B is written from its own top);
; B's END ends the frame. rs_split's high byte 2 or more: no B (as
; rs_start sets it: one list, as without RS_TWO). Set S and rs_b in a
; CALL of A (or with interrupts off). Two ops more:
;                            4 AT      word: a WAIT for that line of the
;                                      frame, not moved by S (in B: the
;                                      borders, the frame's lines)
;                            5 LATE    word: that routine at this IRQ's
;                                      end, with interrupts on (the next
;                                      WAITs come meanwhile), then the
;                                      KERNAL's if asked
; (RS_AT line, RS_LATE routine.) One KERNAL a frame: the first (A's); a
; later one (B's) is skipped.
;
; SOON (RS_SOON = 1 before the include; for many IRQ points a frame, the
; sprite multiplexer's, common/spritemux.inc):
;                            6 SOON    word: a WAIT for that line without
;                                      the lead: the IRQ at the line itself
;                                      and the entries after it run as it
;                                      comes (no spin, no exact start); a
;                                      line 2 or fewer ahead is spun for
; (RS_SOON line.)
;
; Lines by name (lines.inc: RS_TOP, RS_BOTTOM, RS_LAST(n), RS_VBLANK).
; RS_LASTS = 1 before the include (18 bytes, 21 with RS_TWO): a WAIT, AT or SOON for
; RS_LAST(n) (the word $200 - n: bit 8 set, the low byte past PAL's last
; line) is n lines before this machine's frame's end (rs_max + 1 + the
; low byte), found as the IRQ reads it; in B a line of the frame, as AT.
; RS_BUDGET = 1 (debug builds; 103 bytes, 5 of BSS): each IRQ's end line measured, the KERNAL's
; part too; rs_over counts the IRQs that started before line 262 and ended
; on or past it (or wrapped past the frame's end): too long for the old
; NTSC; rs_bmax the latest end line seen.
;
; The program gives RS_ZP (2 bytes of zero page: the list's address).
; Hardware by its own names (RS_...); CINV from sys.inc. The variables in
; BSS (17 bytes). The KERNAL's IRQ runs once a frame: TIME counts frames
; (50 a second on PAL), the keys are scanned then.
; ===========================================================================

        .include "lines.inc"

RS_CTRL1  = $D011               ; the VIC-II: control 1 (bit 7: raster bit 8)
RS_RASTER = $D012
RS_IRR    = $D019               ; its interrupts: what came
RS_IMR    = $D01A               ;  what is on
RS_ICR1   = $DC0D               ; CIA 1's interrupt control
.ifndef RS_LEAD
RS_LEAD   = 3                   ; the IRQ this many lines before a WAIT's
.endif
RS_NEAR   = RS_LEAD + 2         ; a WAIT this near: waited for in the IRQ

RSOP_END    = 0                 ; the ops: $02xx, xx
RSOP_KERNAL = 1
RSOP_JUMP   = 2
RSOP_POKES  = 3
RSOP_AT     = 4                 ; (RS_TWO)
RSOP_LATE   = 5
RSOP_SOON   = 6                 ; (RS_SOON)

.macro RS_WAIT line
        .assert ((line) >= 0 && (line) < 312) || (.defined(RS_LASTS) && (line) >= $138 && (line) < $200), error, "RS_WAIT: a line 0-311 (RS_LAST(n): RS_LASTS = 1)"
        .word line
.endmacro
.macro RS_POKE addr, value
  .if (addr) >= $D000
        .word addr
        .byte value
  .else
        RS_POKES addr, value
  .endif
.endmacro
.macro RS_POKES addr, v0, v1, v2, v3, v4, v5, v6, v7
        .byte RSOP_POKES, 2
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
.macro RS_CALL routine
        .assert (routine) >= $0300 && (routine) < $D000, error, "RS_CALL: a routine at $0300-$CFFF"
        .word routine
.endmacro
.macro RS_KERNAL
        .byte RSOP_KERNAL, 2
.endmacro
.macro RS_JUMP list
        .byte RSOP_JUMP, 2
        .word list
.endmacro
.macro RS_END
        .byte RSOP_END, 2
.endmacro
.macro RS_AT line
        .assert ((line) >= 0 && (line) < 312) || (.defined(RS_LASTS) && (line) >= $138 && (line) < $200), error, "RS_AT: a line 0-311 (RS_LAST(n): RS_LASTS = 1)"
        .byte RSOP_AT, 2
        .word line
.endmacro
.macro RS_LATE routine
        .byte RSOP_LATE, 2
        .word routine
.endmacro
.macro RS_SOON line
        .assert ((line) >= 0 && (line) < 312) || (.defined(RS_LASTS) && (line) >= $138 && (line) < $200), error, "RS_SOON: a line 0-311 (RS_LAST(n): RS_LASTS = 1)"
        .byte RSOP_SOON, 2
        .word line
.endmacro

; rs_start: X/Y the list
rs_start:
        stx rs_sl
        sty rs_sh
.ifdef RS_LASTS
        sei                     ; (no IRQ hiding the last lines: RS_LAST)
.endif
:       bit RS_CTRL1            ; the last line: the highest seen while
        bpl :-                  ;  bit 8 is set (311 PAL, 261 or 262
@max:   lda RS_RASTER           ;  NTSC; one less if read at the wrap)
        bit RS_CTRL1
        bpl :+
        sta rs_max
        bmi @max
:       sei
        lda #0
        sta rs_kf
        sta rs_nf
.ifdef RS_TWO
        sta rs_ph
        sta rs_kd
        sta rs_lf
        lda #$FF                ; no list B
        sta rs_split+1
        lda #0
.endif
        sta rs_tn               ; (line 0: the list's start, no wait)
        sta rs_th
.ifdef RS_BUDGET
        sta rs_over
        sta rs_bmax
        sta rs_bmax+1
.endif
.ifdef RS_SOON
        jsr rs_lead
.endif
        jsr rs_home
        lda CINV
        sta rs_cinv
        lda CINV+1
        sta rs_cinv+1
        lda #<rs_irq
        sta CINV
        lda #>rs_irq
        sta CINV+1
        lda #$7F                ; CIA 1's timer IRQ off
        sta RS_ICR1
        lda RS_ICR1
        lda RS_IMR
        sta rs_imr
        jsr rs_top
        lda #1
        sta RS_IRR
        ora RS_IMR
        sta RS_IMR
        cli
        rts

; rs_stop: the IRQ as rs_start found it
rs_stop:
        sei
        lda rs_imr
        sta RS_IMR
        lda #1
        sta RS_IRR
        lda rs_cinv
        sta CINV
        lda rs_cinv+1
        sta CINV+1
        lda #$81                ; CIA 1's timer IRQ on (as the KERNAL has it)
        sta RS_ICR1
        cli
        rts

; rs_set: X/Y the list from the next frame on
rs_set: php
        sei
        stx rs_nl
        sty rs_nh
        lda #1
        sta rs_nf
        plp
        rts

; rs_home: the list from its start
rs_home:
        lda rs_sl
        sta RS_ZP
        lda rs_sh
        sta RS_ZP+1
        ldy #0
        sty rs_y
        rts

; rs_top: the IRQ at line 0 (bit 8 first)
rs_top: lda RS_CTRL1
        and #$7F
        sta RS_CTRL1
        lda #0
        sta RS_RASTER
        rts

; rs_irq: (CINV: A X Y on the stack)
rs_oth: jmp (rs_cinv)           ; not the raster's: on to the IRQ found
rs_irq: lda RS_IRR
        sta RS_IRR
        lsr a
        bcc rs_oth
.ifdef RS_BUDGET
        jsr rs_bnow             ; the line it started on
        stx rs_b0
        sta rs_b0+1
.endif
        ldy rs_y
; rs_go: Y the entry after a WAIT: up to two POKEs read, line rs_tn waited
; for, then stored at once
rs_go:  lda (RS_ZP),y           ; the first: its address
        sta rs_f1+1
        iny
        lda (RS_ZP),y
        cmp #$D0
        bcc @none
        sta rs_f1+2
        iny
        lda (RS_ZP),y
        tax                     ; its value
        iny
        lda (RS_ZP),y           ; the second
        sta rs_f2+1
        iny
        lda (RS_ZP),y
        cmp #$D0
        bcc @one
        sta rs_f2+2
        iny
        lda (RS_ZP),y
        iny
        sty rs_y
        tay                     ; its value
        bcs @spin               ; (always)
@one:   dey                     ; (the second's start)
        sty rs_y
        lda #<rs_v2             ; (the second: nowhere)
        sta rs_f2+1
        lda #>rs_v2
        sta rs_f2+2
        bcc @spin
@none:  dey
        sty rs_y
        lda #<rs_v2             ; neither
        sta rs_f1+1
        sta rs_f2+1
        lda #>rs_v2
        sta rs_f1+2
        sta rs_f2+2
@spin:  lda RS_RASTER           ; at line rs_tn or past it: at once
        sec                     ;  (the low bytes' difference: the IRQ
        sbc rs_tn               ;  came a few lines before)
        bpl rs_f1
.ifdef RS_SOON
        lda rs_tn               ; at the line or past it: an exact wait
        sta @tn+1               ;  can miss a line the CPU gets no cycle
:       lda RS_RASTER           ;  of (a bad line with 7 sprites starting:
        sec                     ;  BALLS), and wait a frame each time
@tn:    sbc #0
        bmi :-
.else
        lda rs_tn
:       cmp RS_RASTER
        bne :-
.endif
rs_f1:  stx rs_v2
rs_f2:  sty rs_v2
        ldy rs_y
; rs_run: the entries from Y
rs_run: lda (RS_ZP),y
        tax
        iny
        lda (RS_ZP),y
        iny
        cmp #2
        bcc rs_wait
        cmp #$D0
        bcs :+
        jmp rs_nopk
:       sta rs_pk+2             ; POKE
        stx rs_pk+1
        lda (RS_ZP),y
        iny
rs_pk:  sta $FFFF
        jmp rs_run
; rs_wait: A the line's bit 8, X its low byte. Near (RS_NEAR lines or
; less, or past): waited for here; else the IRQ RS_LEAD lines before it
rs_wait:
        sty rs_y
.ifdef RS_LASTS
        cmp #1                  ; RS_LAST(n), $200 - n: bit 8 and the low
        bne @nl                 ;  byte $38 up (past PAL's 311): the
        cpx #$38                ;  frame's lines - n = rs_max + 1 + the
        bcc @nl                 ;  low byte, the carry its bit 8
        txa
        sec
        adc rs_max
        tax
        lda #0
        rol a
  .ifdef RS_TWO
        inc rs_ab               ; (a line of the frame, in B too)
  .endif
@nl:
.endif
.ifdef RS_TWO
        ldy rs_ph               ; B: its line + S (but AT's), past the
        beq @a                  ;  frame (511 at most): 511
        ldy rs_ab
        bne rs_wab
        pha
        txa
        clc
        adc rs_split
        tax
        pla
        adc rs_split+1
        cmp #2
        bcc rs_wab
        lda #1
        ldx #$FF
        bne rs_wab
@a:     cmp rs_split+1          ; A: a line at S or past it: B from S
        bcc rs_wab
        bne :+
        cpx rs_split
        bcc rs_wab
:       jsr rs_tob
rs_wab: ldy #0
        sty rs_ab
.endif
        ldy rs_th               ; the WAIT before's bit 8
        sty rs_t
        ldy #0
        lsr a
        bcc :+
        ldy #$80
        cpx rs_max              ; past the last line (NTSC): the frame's
        beq :+                  ;  end, as END
        bcc :+
        lda rs_t
        sta rs_th
        jmp rs_end
:       stx rs_tn
        sty rs_th               ; bit 8: $00 or $80
:       ldx RS_RASTER           ; the line now
        lda RS_CTRL1
        cpx RS_RASTER
        bne :-
        eor rs_th
        bmi @hi
        txa                     ; the same bit 8: now - n
        sec
        sbc rs_tn
        bcs @near               ; (past)
.ifdef RS_SOON
@d:     cmp rs_nr               ; (-RS_NEAR; SOON: -2)
        bcs @near
@far:   lda rs_tn               ; far: the IRQ, the low byte, then bit 8
        sec                     ;  (RS_LEAD before, or SOON: 0)
        sbc rs_ld
.else
@d:     cmp #<-RS_NEAR
        bcs @near
@far:   lda rs_tn               ; far: the IRQ, the low byte, then bit 8
        sbc #RS_LEAD-1          ;  (C clear)
.endif
        sta RS_RASTER
        lda rs_th
        sbc #0
        and #$80
        sta rs_t
        lda RS_CTRL1
        and #$7F
        ora rs_t
        sta RS_CTRL1
.ifdef RS_SOON
        jsr rs_lead
.endif
        jmp rs_exit
@hi:    lda rs_th               ; now past 255, n not: past
        beq @near
        lda rs_t                ; n past 255, now not: after the frame's
        bpl :+                  ;  end if the WAIT before was past 255
        stx rs_tn               ;  too (NTSC: lines clamped): at once
        bmi @near
:       txa                     ; else 256 + n - now
        sec
        sbc rs_tn
        bcc @far                ; (more than 256)
        bcs @d
@near:
.ifdef RS_SOON
        jsr rs_lead
.endif
        lda #1                  ; here (its IRQ's flag cleared)
        sta RS_IRR
        ldy rs_y
        jmp rs_go
.ifdef RS_SOON
; rs_soon: SOON, a WAIT without the lead (rs_lead: back to the WAIT's)
rs_soon:
        lda #0
        sta rs_ld
        lda #<-2
        sta rs_nr
        lda (RS_ZP),y
        tax
        iny
        lda (RS_ZP),y
        iny
        jmp rs_wait
rs_lead:
        lda #RS_LEAD
        sta rs_ld
        lda #<-RS_NEAR
        sta rs_nr
        rts
.endif
.ifdef RS_TWO
; rs_at: AT, a WAIT for a line of the frame (in B too)
rs_at:  inc rs_ab
        lda (RS_ZP),y
        tax
        iny
        lda (RS_ZP),y
        iny
        jmp rs_wait
; rs_late: LATE, the routine at this IRQ's end
rs_late:
        lda (RS_ZP),y
        sta rs_lv
        iny
        lda (RS_ZP),y
        sta rs_lv+1
        iny
        inc rs_lf
        jmp rs_run
; rs_tob: list B from S (A X: S's bit 8, low byte)
rs_tob: inc rs_ph
        lda rs_b
        sta RS_ZP
        lda rs_b+1
        sta RS_ZP+1
        lda #0
        sta rs_y
        ldx rs_split
        lda rs_split+1
        rts
.endif
rs_nopk:
        cmp #2
        bne rs_call
        txa                     ; an op
.ifdef RS_TWO
        beq rs_eop
.else
        beq rs_end
.endif
        dex
        beq rs_kern
        dex
        beq rs_jump
.ifdef RS_SOON
        cpx #4
        beq rs_soon
.endif
.ifdef RS_TWO
        cpx #2
        beq rs_at
        bcs rs_late
.endif
        lda (RS_ZP),y           ; POKES: the address, n, the bytes
        sta rs_ps+1
        iny
        lda (RS_ZP),y
        sta rs_ps+2
        iny
        lda (RS_ZP),y
        sta rs_n
        iny
        ldx #0
:       lda (RS_ZP),y
        iny
rs_ps:  sta $FFFF,x
        inx
        cpx rs_n
        bne :-
        jmp rs_run
rs_kern:
.ifdef RS_TWO
        lda rs_kd               ; once a frame: the first (A's) only
        bne @s
        inc rs_kd
.endif
        lda #1
        sta rs_kf
@s:     jmp rs_run
rs_jump:
        lda (RS_ZP),y
        tax
        iny
        lda (RS_ZP),y
        stx RS_ZP
        sta RS_ZP+1
        ldy #0
        jmp rs_run
rs_call:
        stx rs_cl+1
        sta rs_cl+2
        sty rs_y
rs_cl:  jsr $FFFF
        ldy rs_y
        jmp rs_run
.ifdef RS_TWO
; rs_eop: END: in A with a list B, B from S
rs_eop: lda rs_ph
        bne rs_end
        lda rs_split+1
        cmp #2
        bcs rs_end
        jsr rs_tob
        jmp rs_wab
.endif
rs_end: inc rs_frame
.ifdef RS_TWO
        lda #0
        sta rs_ph
        sta rs_kd
.endif
        lda rs_nf               ; a new list: from now on
        beq :+
        lda rs_nl
        sta rs_sl
        lda rs_nh
        sta rs_sh
        lda #0
        sta rs_nf
:       jsr rs_home
        lda rs_th               ; the frame's end passed (NTSC, the lines
        bpl :+                  ;  clamped to the last): the list again
        bit RS_CTRL1            ;  from here
        bmi :+
        lda #0
        sta rs_th
        jmp rs_run
:       lda #0
        sta rs_th
        sta rs_tn
        jsr rs_top
; rs_exit: the IRQ's end, through the KERNAL's when the list asked
rs_exit:
.ifdef RS_TWO
        lda rs_lf               ; LATE: interrupts on, then the KERNAL's
        beq :+                  ;  if asked
        lda #0
        sta rs_lf
        lda rs_kf
        pha
        lda #0
        sta rs_kf
        cli
        jsr @lv
        pla
        bne rs_kj
        jmp rs_rti
@lv:    jmp (rs_lv)
:
.endif
        lda rs_kf
        bne :+
rs_rti:
.ifdef RS_BUDGET
        jsr rs_bchk
.endif
        pla
        tay
        pla
        tax
        pla
        rti
:       lda #0
        sta rs_kf
        cli                     ; (the next raster IRQs come on time)
rs_kj:
.ifdef RS_BUDGET
        lda #>rs_kbk            ; the KERNAL's IRQ ends with an RTI: to
        pha                     ;  rs_kbk (a frame pushed, A X Y for its
        lda #<rs_kbk            ;  PLAs), so its time is measured too
        pha
        php
        pha
        pha
        pha
        jmp (rs_cinv)
rs_kbk: jmp rs_rti

; rs_bnow: X the line now, A its bit 8 (0, 1)
rs_bnow:
        ldx RS_RASTER
        lda RS_CTRL1
        cpx RS_RASTER
        bne rs_bnow
        asl a
        lda #0
        rol a
        rts
; rs_bchk: the IRQ's end: rs_bmax, rs_over
rs_bchk:
        jsr rs_bnow
        cmp rs_b0+1             ; before its start: wrapped past the end
        bne :+
        cpx rs_b0
:       bcc @over
        cmp rs_bmax+1
        bne :+
        cpx rs_bmax
:       bcc :+
        stx rs_bmax
        sta rs_bmax+1
:       cmp #1                  ; on or past 262, the old NTSC's frame end
        bne @ok
        cpx #<262
        bcc @ok
        lda rs_b0+1             ;  having started before it
        beq @over
        lda rs_b0
        cmp #<262
        bcs @ok
@over:  inc rs_over
@ok:    rts
.else
        jmp (rs_cinv)
.endif

        .segment "BSS"
rs_sl:    .res 1                ; the list (rs_start, rs_set)
rs_sh:    .res 1
rs_nl:    .res 1                ; the next (rs_set), if rs_nf
rs_nh:    .res 1
rs_nf:    .res 1
rs_y:     .res 1                ; where in it
rs_tn:    .res 1                ; the WAIT's line (low byte)
rs_th:    .res 1                ;  its bit 8 ($00, $80)
rs_t:     .res 1
rs_max:   .res 1                ; the last line (low byte; bit 8 set)
rs_kf:    .res 1                ; 1: the KERNAL's IRQ at the IRQ's end
rs_n:     .res 1                ; (POKES)
rs_v2:    .res 1                ; (the second POKE's value; the stores'
                                ;  nowhere)
rs_frame: .res 1                ; ENDs (frames) counted
rs_cinv:  .res 2                ; the IRQ as found
rs_imr:   .res 1
.ifdef RS_BUDGET
rs_b0:    .res 2                ; the IRQ's start line
rs_bmax:  .res 2                ; the latest end line seen
rs_over:  .res 1                ; IRQs too long for the old NTSC
.endif
.ifdef RS_SOON
rs_ld:    .res 1                ; the lead of this WAIT (RS_LEAD, SOON 0)
rs_nr:    .res 1                ;  and its near (-RS_NEAR, SOON -2)
.endif
.ifdef RS_TWO
rs_split: .res 2                ; S: list B from this line (high byte 2 or
                                ;  more: none, as rs_start sets it)
rs_b:     .res 2                ; list B
rs_ph:    .res 1                ; 0: in A, 1: in B
rs_ab:    .res 1                ; 1: an AT (B's line not moved)
rs_kd:    .res 1                ; 1: the frame's KERNAL asked for
rs_lf:    .res 1                ; 1: a LATE routine at the IRQ's end
rs_lv:    .res 2                ;  that one
.endif
        .segment "CODE"
