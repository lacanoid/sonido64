; chase.s - CHASE as a classic SID tune: a small player of its own, the
; way SID music is made by hand (docs/MIDI.md, CHASE): a .sid to compare
; with MIDIPLAY playing CHASE.MID. Built by tools/chase_sid.py, which
; writes the data (build/chase_data.inc) and the PSID header.
;
; init at $1000, play at $1003, once a frame (PAL, 50 Hz).
;
; Each voice reads its own stream, a row at a time:
;   $00-$5F  a note (C-0 ... B-7), with the instrument and length set
;   $80-$9F  the length: (b & $1F) + 1 rows, until changed
;   $A0-$BF  the instrument: b & $1F
;   $C0      a rest (gate off) for the length
;   $C2 a b  the speed: a frames a row on even rows, b on odd ones
;            (5,4: a swing of 4.5)
;   $FF      the end: back to the stream's start
;
; Every frame, each voice steps through its instrument's wave table (a
; waveform and a note a frame: relative, or absolute with bit 7; $FF n
; jumps to entry n), its pulse width sweeps, the lead has vibrato, and
; voice 1's filter closes after each bass note. Two frames before a voice
; takes its next row its gate goes off and ADSR to 0 (the hard restart),
; so every note starts the same.

SID     = $D400

zp      = $FB                   ; 2 bytes: the stream pointer

        .include "chase_data.inc"

        .segment "CODE"
        jmp init
        jmp play

init:   ldx #$18
        lda #0
:       sta SID,x
        dex
        bpl :-
        ldx #2
:       lda stream_lo,x
        sta vptr_lo,x
        lda stream_hi,x
        sta vptr_hi,x
        lda #1
        sta vrows,x
        sta vdur,x
        lda #0                  ; (the BSS is not in the .sid)
        sta vins,x
        sta sh_ctrl,x
        sta vwi,x               ; wave table entry 0: silence
        sta vnote,x
        sta vvib,x
        sta vpws,x
        sta vpw_lo,x
        sta vpw_hi,x
        sta sh_ad,x
        sta sh_sr,x
        lda #$FE
        sta vgate,x
        dex
        bpl :-
        lda #5
        sta speed
        sta speed+1
        lda #1
        sta tick
        lda #0
        sta rowpar
        sta fcut
        lda #$F0
        sta frout
        rts

play:   dec tick
        bne @frame
        lda rowpar              ; a row: the next row's length
        eor #1
        sta rowpar
        tax
        lda speed,x
        sta tick
        ldx #2
@row:   dec vrows,x
        bne :+
        jsr fetch
:       dex
        bpl @row
@frame: ldx #2
:       jsr vframe
        dex
        bpl :-
        lda fcut                ; the filter closes
        sec
        sbc fdec
        bcc :+
        cmp #FMIN
        bcs :++
:       lda #FMIN
:       sta fcut
        sta SID+$16
        lda frout
        sta SID+$17
        lda #$1F                ; low pass, volume 15
        sta SID+$18
        ldx #2                  ; the shadows to the SID
@wr:    ldy voff,x
        lda sh_flo,x
        sta SID+0,y
        lda sh_fhi,x
        sta SID+1,y
        lda sh_plo,x
        sta SID+2,y
        lda sh_phi,x
        sta SID+3,y
        lda sh_ad,x
        sta SID+5,y
        lda sh_sr,x
        sta SID+6,y
        lda sh_ctrl,x
        sta SID+4,y
        dex
        bpl @wr
        rts

; the next row of voice x
fetch:  lda vptr_lo,x
        sta zp
        lda vptr_hi,x
        sta zp+1
        ldy #0
@next:  lda (zp),y
        iny
        cmp #$60
        bcc @note
        cmp #$A0
        bcs :+
        and #$1F                ; $80-$9F: the length
        adc #1                  ; (C clear)
        sta vdur,x
        bne @next
:       cmp #$C0
        bcs :+
        and #$1F                ; $A0-$BF: the instrument
        sta vins,x
        bpl @next
:       beq @rest               ; $C0
        cmp #$C2
        bne @end
        lda (zp),y              ; $C2 a b: the speed
        iny
        sta speed
        lda (zp),y
        iny
        sta speed+1
        bne @next
@end:   lda stream_lo,x         ; $FF: from the start again
        sta zp
        lda stream_hi,x
        sta zp+1
        ldy #0
        beq @next
@rest:  lda #$FE
        sta vgate,x
        bne @done
@note:  sta vnote,x
        sty tmp
        ldy vins,x
        lda i_ad,y
        sta sh_ad,x
        lda i_sr,y
        sta sh_sr,x
        lda i_wt,y
        sta vwi,x
        lda i_pw,y
        sta vpw_hi,x
        lda #0
        sta vpw_lo,x
        sta vlfo,x
        lda i_pws,y
        sta vpws,x
        lda i_vdel,y
        sta vvdel,x
        lda i_vib,y
        sta vvib,x
        lda #$FF
        sta vgate,x
        txa                     ; voice 1: its filter
        bne :++
        lda i_fc,y
        beq :+
        sta fcut
        lda i_fd,y
        sta fdec
        lda #$F1
        .byte $2C               ; (skips the lda)
:       lda #$F0
        sta frout
:       ldy tmp
@done:  tya                     ; past what was read
        clc
        adc zp
        sta vptr_lo,x
        lda zp+1
        adc #0
        sta vptr_hi,x
        lda vdur,x
        sta vrows,x
        rts

; a frame of voice x
vframe: lda tick                ; the hard restart, 2 frames before the
        cmp #2                  ;  next row
        bne :+
        lda vrows,x
        cmp #1
        bne :+
        lda #$FE
        sta vgate,x
        lda #0
        sta sh_ad,x
        sta sh_sr,x
:       ldy vwi,x               ; the wave table
@wt:    lda wt_wave,y
        cmp #$FF
        bne :+
        lda wt_note,y
        tay
        jmp @wt
:       and vgate,x
        sta sh_ctrl,x
        lda wt_note,y
        bmi :+
        clc
        adc vnote,x
        bpl :++
        lda #$5F
        bne :++
:       and #$7F
:       sta tmp
        iny
        tya
        sta vwi,x
        ldy tmp
        lda ftab_lo,y
        sta sh_flo,x
        lda ftab_hi,y
        sta sh_fhi,x
        lda vvib,x              ; vibrato, after its delay
        beq @pw
        lda vvdel,x
        beq :+
        dec vvdel,x
        jmp @pw
:       lda ftab_lo+1,y         ; a step: the semitone above / 8
        sec
        sbc ftab_lo,y
        sta tmp
        lda ftab_hi+1,y
        sbc ftab_hi,y
        lsr
        ror tmp
        lsr
        ror tmp
        lsr
        ror tmp
        sta tmp+1
        inc vlfo,x
        lda vlfo,x
        lsr
        and #7
        tay
        lda lfo,y               ; -2 ... 2 steps
        beq @pw
        bmi @down
        tay
:       lda sh_flo,x
        clc
        adc tmp
        sta sh_flo,x
        lda sh_fhi,x
        adc tmp+1
        sta sh_fhi,x
        dey
        bne :-
        beq @pw
@down:  eor #$FF
        tay
        iny
:       lda sh_flo,x
        sec
        sbc tmp
        sta sh_flo,x
        lda sh_fhi,x
        sbc tmp+1
        sta sh_fhi,x
        dey
        bne :-
@pw:    lda vpws,x              ; the pulse width sweeps (12 bits)
        bpl :+
        dec vpw_hi,x
:       clc
        adc vpw_lo,x
        sta vpw_lo,x
        sta sh_plo,x
        lda vpw_hi,x
        adc #0
        and #$0F
        sta vpw_hi,x
        sta sh_phi,x
        rts

voff:   .byte 0, 7, 14
lfo:    .byte 0, 1, 2, 1, 0, $FF, $FE, $FF

        .segment "BSS"
tmp:    .res 2
tick:   .res 1
rowpar: .res 1
speed:  .res 2
fcut:   .res 1
fdec:   .res 1
frout:  .res 1
vptr_lo: .res 3
vptr_hi: .res 3
vrows:  .res 3
vdur:   .res 3
vins:   .res 3
vnote:  .res 3
vgate:  .res 3
vwi:    .res 3
vpw_lo: .res 3
vpw_hi: .res 3
vpws:   .res 3
vvdel:  .res 3
vvib:   .res 3
vlfo:   .res 3
sh_flo: .res 3
sh_fhi: .res 3
sh_plo: .res 3
sh_phi: .res 3
sh_ad:  .res 3
sh_sr:  .res 3
sh_ctrl: .res 3
