; ===========================================================================
; orgelstaff.inc - ORGEL's staff (common/staff.inc; docs/ORGEL.md, The
; staff): sprites 0-2 at the right of PLAY's and ARP's fields. Its notes are
; the pianos' lit ones (kb_lit): held, the pedal's, the arpeggiator's, the
; sequencer's.
; ===========================================================================

ST_COL   = 36
ST_ROW   = 4
ST_SN    = 0
ST_SPR   = $3A00                ; (STAFF)
st_buf   = ch_names             ; (the file list's, read anew each time)
        .assert CH_MAX*16 >= 256, error, "st_buf"
.define ST_CODE "MIDCODE"
.define ST_CODE2 "HICODE"
.define ST_RODATA "RODATA"
.define ST_BSS "BSS"
        .include "staff.inc"

        .segment "STAFF"
        .res 192, 0

        .segment "HICODE"
; held: once a frame: the pianos (held1), then the staff when it is not as
; it was
held:   jsr held1
        lda page
        cmp #PG_SEQ
        bcs @r
        lda VIC_SPREN
        and #ST_BITS
        bne :+
        jsr st_on
:       lda st_chg
        beq @r
        jmp staff
@r:     rts

; st_off: (g_last) the sprites off on a page without
st_off: lda page
        cmp #PG_SEQ
        bcc @r
        lda VIC_SPREN
        and #<~ST_BITS
        sta VIC_SPREN
@r:     rts

; st_has: (staff.inc) note st_n lit on a piano?
st_has: ldy #1
@k:     lda st_n
        sec
        sbc kb_base,y
        bcc @n
        cmp #KB_NOTES
        bcs @n
        cpy #0
        beq :+
        clc
        adc #KB_NOTES
:       tax
        lda kb_lit,x
        bne @r
@n:     dey
        bpl @k
        lda #0
@r:     rts
