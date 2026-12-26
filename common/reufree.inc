; ===========================================================================
; reufree.inc - the REU's free space, from xdos64's EBR (docs/XDOS.md,
; The EBR; Who uses the REU). For SYSINFO (0.02), later Bench's toolbar.
;
;   RF_EBR = the EBR's copy   ; before the include: a buffer holding the
;                             ;  REU's last page (its first 80 bytes do)
;   lda last bank             ; (det_reu's answer, detect.inc)
;   jsr reu_free
;
; Out (pages of 256 bytes; KB = pages / 4):
;   rf_free   the free pages (16 bits): every page of the REU, less the
;             EBR's (the last), less each partition's, plus what is left
;             of XDOS's after its next free page (EBR offset 5), less the
;             known fixed areas no EBR records (below)
;   rf_flags  RF_REC: an EBR (version 3) was there, so the number is
;             recorded; without it rf_free is the whole REU but the EBR's
;             page, and nothing is known ("FREE ?"). RF_MC: MIDIPLAY's
;             cache was counted as used
;   rf_xp     XDOS's entry in the EBR (16, 32, 48, 64), 0: none
;   rf_xused  the pages used in XDOS's partition (its first to its next
;             free page: the REU's code, then the blocks kept)
;
; The known fixed areas (written by a program outside the partitions):
;   MIDIPLAY's cache: bank 0, pages 0 to RF_MC_PAGES-1 (two slots of 86
;   pages; a song longer than MIDIPLAY's memory: all of it, while it is
;   kept), used when the REU has 128 KB or more, no partition is named
;   MIDIPLAY and none starts in bank 0 (cmds/midiplay.s, rc_look)
; What uses the REU only for a moment and puts it back (ISHOWSPEED's
; test, the REU's detection, UILAB's slides) is not counted.
; ===========================================================================

RF_REC      = $80
RF_MC       = $40
RF_MC_PAGES = 172               ; MIDIPLAY's cache: 2 x RC_SLOT (86)

rf_r:   rts
reu_free:
        sta rf_free+1           ; every page but the last: bank, $FF
        lda #$FF
        sta rf_free
        lda #0
        sta rf_flags
        sta rf_xp
        sta rf_xused
        sta rf_xused+1
        ldx #3                  ; "XEBR", version 3
:       lda RF_EBR,x
        cmp rf_sig,x
        bne rf_r
        dex
        bpl :-
        lda RF_EBR+4
        cmp #3
        bne rf_r
        lda #RF_REC
        sta rf_flags
        lda rf_free+1           ; MIDIPLAY's cache: 128 KB or more
        sta rf_mc
        ldx #16
@p:     lda RF_EBR,x
        beq @n                  ; (none)
        lda rf_free             ; its pages: last - first + 1
        clc                     ;  (carry clear: the + 1)
        sbc RF_EBR+14,x
        sta rf_free
        lda rf_free+1
        sbc RF_EBR+15,x
        sta rf_free+1
        lda rf_free
        clc
        adc RF_EBR+12,x
        sta rf_free
        lda rf_free+1
        adc RF_EBR+13,x
        sta rf_free+1
        lda RF_EBR+13,x         ; one starting in bank 0: no cache
        bne :+
        sta rf_mc
:       ldy #rf_nmidi-rf_nm
        jsr rf_is
        bne :+
        lda #0                  ; MIDIPLAY's own: recorded
        sta rf_mc
:       ldy #0                  ; "XDOS"
        jsr rf_is
        bne @n
        stx rf_xp
@n:     txa
        clc
        adc #16
        tax
        cmp #80
        bcc @p
        ldx rf_xp               ; XDOS's: its last - next free + 1 back
        beq @mc
        lda RF_EBR+5            ; used: next free - first
        sec
        sbc RF_EBR+12,x
        sta rf_xused
        lda RF_EBR+6
        sbc RF_EBR+13,x
        sta rf_xused+1
        sec
        lda RF_EBR+14,x
        sbc RF_EBR+5
        tay
        lda RF_EBR+15,x
        sbc RF_EBR+6
        bcc @mc                 ; (next free past its last: none left)
        pha
        tya
        sec                     ; (+ 1)
        adc rf_free
        sta rf_free
        pla
        adc rf_free+1
        sta rf_free+1
@mc:    lda rf_mc
        beq @r
        lda rf_free
        sec
        sbc #RF_MC_PAGES
        sta rf_free
        bcs :+
        dec rf_free+1
:       lda #RF_REC|RF_MC
        sta rf_flags
@r:     rts

; rf_is: Z set when the entry at X is named rf_nm+Y (its 0 too); keeps X
rf_is:  stx rf_t
:       lda RF_EBR,x
        cmp rf_nm,y
        bne :+
        inx
        iny
        cmp #0
        bne :-
:       php
        ldx rf_t
        plp
        rts

rf_sig:   .byte $58, $45, $42, $52              ; "XEBR"
rf_nm:    .byte $58, $44, $4F, $53, 0           ; "XDOS"
rf_nmidi: .byte $4D, $49, $44, $49, $50, $4C, $41, $59, 0   ; "MIDIPLAY"
rf_free:  .res 2
rf_xused: .res 2
rf_flags: .res 1
rf_xp:    .res 1
rf_mc:    .res 1
rf_t:     .res 1
