; ===========================================================================
; instr.inc - the instrument engine (docs/SOUND.md): notes played on the
; SID's three voices with the 16-byte instruments of a library, a frame at
; a time: the hard restart, the wave table, the pulse sweep, the glide, the
; vibrato, the filter and its sweep. Shared by MIDIPLAY and INSTED; taken
; out of MIDIPLAY 0.03 as it was (its program file byte for byte the same).
;
; Included in the program's CODE where it is to be; the program then goes
; on with what voices_reset does more (MIDIPLAY: the channels' programs and
; banks; INSTED: rts), as voices_reset ends at the include's end. In the
; program's BSS: `instr_vars` (the voices' variables).
;
; The program gives:
;   zt, wp, rp    zero page, 2 bytes each: zt the instrument being played,
;                 wp the wave table's row; wt_row keeps rp around its use of
;                 wp (MIDIPLAY: wp = rp, a track's place; INSTED: rp = wp)
;   ntsc          1 on an NTSC machine (the note table)
;   chan, d1      the channel and the key of a note on or off (INSTED: 0
;                 and the note)
;   DRUM_CH       the channel whose notes are drums, let go at once (MIDI's
;                 10: 9; INSTED none: $FF)
;   lib_w, p_waves  the library's wave table: its rows, the first
;   voff          .byte 0, 7, 14 (the voices' registers)
;   nt_pal_lo ... the note table (notes_tab.inc)
;
; A note on: the program finds the instrument (zt, vins, vnote, d1, chan,
; vgl = its I_GLIDE, vrs = its I_RS) and the voice X (legato: the voice
; held on the channel, vleg 1; else as `oldest` finds it, vleg 0), then
; jmp voice_take. A note off: note_off (chan, d1), or voice_off (X). Once
; a frame (from the IRQ): voices_frame. All let go: gates_off; all free
; and silent: voices_reset.
; ===========================================================================

; ---- the constants

SID        = $D400              ; voice n's registers at SID + 7 n:
SID_FLO    = 0                  ;  frequency
SID_FHI    = 1
SID_PLO    = 2                  ;  pulse width
SID_PHI    = 3
SID_CTRL   = 4                  ;  waveform, test, gate
SID_AD     = 5
SID_SR     = 6
SID_VOL    = $D418              ; the filter's mode and the volume
; an instrument (docs/SOUND.md: 16 bytes)
I_AD = 0
I_SR = 1
I_WAVE = 2
I_WT = 3                        ;  the wave table's first row (0: none)
I_PWL = 4
I_PWH = 5
I_PSW = 6                       ;  the pulse sweep (signed, a frame)
I_VIB = 7                       ;  vibrato: depth, speed (nibbles)
I_VDEL = 8                      ;  its delay (frames)
I_GLIDE = 9                     ;  frames to glide (legato)
I_TRANS = 10
I_DETUNE = 11
I_FILT = 12                     ;  the filter: on, mode, resonance
I_CUT = 13                      ;  its cutoff: start, sweep a frame
I_CSW = 14
I_RS = 15                       ;  restart: HR frames, test bit, legato
SID_CLO    = $D415              ; the filter's cutoff (3 + 8 bits)
SID_CHI    = $D416
SID_RES    = $D417              ; resonance, the voices filtered

; ---- the variables: `instr_vars` in the program's BSS

.macro instr_vars
v_state:   .res 3               ; 0 free, 1 held, 2 released
v_ch:      .res 3
v_key:     .res 3
v_ins:     .res 3
v_ad:      .res 3               ; the instrument's, for the gate
v_sr:      .res 3
v_wave:    .res 3
v_pend:    .res 3               ; the gate at the next frame (voices_frame)
v_age:     .res 6               ; stamps: low bytes, then high bytes
age:       .res 2
sh_ctrl:   .res 3               ; the SID's registers as written
sh_flo:    .res 3
sh_fhi:    .res 3
vins:      .res 1
; the instrument engine, a voice each
v_ipl:     .res 3               ; its instrument
v_iph:     .res 3
v_note:    .res 3               ; its note, transposed
v_wn:      .res 3               ;  as the wave table has it now
v_drum:    .res 3               ; 1: a drum (the gate kept on)
v_fbl:     .res 3               ; the frequency: the note's (the target)
v_fbh:     .res 3
v_fcl:     .res 3               ;  where it is (gliding to the target)
v_fch:     .res 3
v_gsl:     .res 3               ;  the glide's step, frames left
v_gsh:     .res 3
v_gn:      .res 3
v_vq:      .res 3               ; vibrato: a quarter cycle (0: none),
v_vc:      .res 3               ;  the frame in the cycle, the delay,
v_vd:      .res 3               ;  the step, the offset now
v_vsl:     .res 3
v_vsh:     .res 3
v_vol:     .res 3
v_voh:     .res 3
v_pwl:     .res 3               ; the pulse width, its sweep
v_pwh:     .res 3
v_ps:      .res 3
v_wt:      .res 3               ; the wave table's next row (0: none)
f_route:   .res 1               ; the filter: the voices through it,
f_mode:    .res 1               ;  mode, resonance, cutoff, sweep
f_res:     .res 1
f_cut:     .res 1
f_sw:      .res 1
vleg:      .res 1               ; (note_on: legato, the glide, restart)
vgl:       .res 1
vfound:    .res 1
vrs:       .res 1
vtmp:      .res 1
dvl:       .res 1               ; (div16)
dvh:       .res 1
dvd:       .res 1
vnote:     .res 1
vo:        .res 1
vx:        .res 1
vf:        .res 2
vst:       .res 1
vbest:     .res 3
.endmacro

; ---- the code

; voice_take: the note (d1 the key, vnote the note, vins the instrument,
; zt it, vgl its glide, vrs its restart byte, vleg 1: legato, played on
; the voice held) on voice X: the voice set up for the next frame
voice_take:
        stx vx
        lda vleg                ; (a glide: only after legato)
        sta vfound
        lda vleg                ; legato: no restart (bit 6), the
        beq :+                  ;  envelope as it is
        lda vrs
        and #$40
        beq :+
        lda #1
        sta vleg
        bne @state
:       lda #0                  ; (restarted)
        sta vleg
@state: lda #1
        sta v_state,x
        lda chan
        sta v_ch,x
        lda d1
        sta v_key,x
        jsr stamp
        lda vins
        sta v_ins,x
        lda zt
        sta v_ipl,x
        lda zt+1
        sta v_iph,x
        ldy #I_TRANS            ; the note transposed: 0-127
        lda (zt),y
        clc
        adc vnote
        jsr clamp_note
        sta v_note,x
        sta v_wn,x
        jsr note_freq           ; its frequency, detuned: the glide's
        lda vf                  ;  target
        sta v_fbl,x
        lda vf+1
        sta v_fbh,x
        lda #0
        sta v_gn,x
        lda vgl                 ; a glide from where the voice is, when
        beq @nogl               ;  it held a note of this channel
        lda vfound
        beq @nogl
        lda v_fcl,x
        ora v_fch,x
        beq @nogl
        jsr glide_init
        jmp @vib
@nogl:  lda vf
        sta v_fcl,x
        lda vf+1
        sta v_fch,x
@vib:   jsr vib_init
        lda vleg                ; legato without restart: done
        beq :+
        rts
:       ldy #I_AD               ; what the gate needs
        lda (zt),y
        sta v_ad,x
        ldy #I_SR
        lda (zt),y
        sta v_sr,x
        ldy #I_WAVE
        lda (zt),y
        and #$FE
        sta v_wave,x
        ldy #I_WT
        lda (zt),y
        sta v_wt,x
        ldy #I_PWL
        lda (zt),y
        sta v_pwl,x
        ldy #I_PWH
        lda (zt),y
        and #$0F
        sta v_pwh,x
        ldy #I_PSW
        lda (zt),y
        sta v_ps,x
        lda #0
        sta v_drum,x
        lda chan                ; a drum: let go at once (its note off is
        cmp #DRUM_CH            ;  not waited for: the gate stays on, the
        bne :+                  ;  sound ends with its decay)
        lda #2
        sta v_state,x
        inc v_drum,x
:       jsr filt_note
        lda vrs                 ; the hard restart: the release at its
        and #$0F                ;  fastest, (the test bit), no gate, for
        bne :+                  ;  n frames; none: the gate next frame
        lda #1
        sta v_pend,x
        rts
:       sta v_pend,x
        ldy voff,x
        lda #$0F
        sta SID+SID_AD,y
        lda #$00
        sta SID+SID_SR,y
        bit vrs
        bpl :+
        lda #$08
:       sta SID+SID_CTRL,y
        sta sh_ctrl,x
        rts

; clamp_note: A + carry from a signed add -> 0-127 (A: note + signed
; offset, both as bytes; vf+1 scratch)
clamp_note:
        cmp #128
        bcc @r
        cmp #192                ; 128-191: above 127; 192-255: below 0
        bcs :+
        lda #127
        rts
:       lda #0
@r:     rts

; note_freq: vf = note A's frequency, detuned by the instrument (zt)
note_freq:
        tay
        lda ntsc
        bne :+
        lda nt_pal_lo,y
        sta vf
        lda nt_pal_hi,y
        sta vf+1
        jmp :++
:       lda nt_ntsc_lo,y
        sta vf
        lda nt_ntsc_hi,y
        sta vf+1
:       ldy #I_DETUNE
        lda (zt),y
        beq @r
        ldy #0
        ora #0
        bpl :+
        dey
:       clc
        adc vf
        sta vf
        tya
        adc vf+1
        sta vf+1
@r:     rts

; glide_init: voice X slides from v_fc to v_fb in vgl frames
glide_init:
        lda vgl
        sta v_gn,x
        lda v_fbl,x             ; the distance, and its sign
        sec
        sbc v_fcl,x
        sta dvl
        lda v_fbh,x
        sbc v_fch,x
        sta dvh
        php
        bcs :+
        jsr dv_neg
:       lda vgl
        jsr div16
        plp
        bcs :+
        jsr dv_neg
:       lda dvl
        sta v_gsl,x
        lda dvh
        sta v_gsh,x
        rts

; vib_init: voice X's vibrato from the instrument (zt): the step a frame,
; depth x frequency / 256 / (16 - speed); its delay
vib_init:
        lda #0
        sta v_vq,x
        sta v_vc,x
        sta v_vol,x
        sta v_voh,x
        ldy #I_VIB
        lda (zt),y
        lsr a
        lsr a
        lsr a
        lsr a
        beq @r                  ; (depth 0: none)
        sta vtmp
        lda #0                  ; amp = fb_hi x depth
        sta dvl
        sta dvh
        ldy vtmp
:       lda dvl
        clc
        adc v_fbh,x
        sta dvl
        bcc :+
        inc dvh
:       dey
        bne :--
        ldy #I_VIB
        lda (zt),y
        and #$0F
        eor #$0F                ; 16 - speed: a quarter of its cycle
        clc
        adc #1
        sta v_vq,x
        jsr div16
        lda dvl
        sta v_vsl,x
        lda dvh
        sta v_vsh,x
        ldy #I_VDEL
        lda (zt),y
        sta v_vd,x
@r:     rts

; div16: dvl/dvh = dvl/dvh / A (A not 0); Y kept
div16:  sta dvd
        tya
        pha
        lda #0
        ldy #16
:       asl dvl
        rol dvh
        rol a
        cmp dvd
        bcc :+
        sbc dvd
        inc dvl
:       dey
        bne :--
        pla
        tay
        rts

; dv_neg: dvl/dvh = -dvl/dvh
dv_neg: lda #0
        sec
        sbc dvl
        sta dvl
        lda #0
        sbc dvh
        sta dvh
        rts

; filt_note: the filter for voice X's new note (zt): an instrument with
; the filter on takes it (mode, resonance, cutoff, sweep) and the voice is
; routed through it; one without, the voice not
filt_note:
        ldy #I_FILT
        lda (zt),y
        bmi :+
        lda vmask,x
        eor #$FF
        and f_route
        sta f_route
        jmp filt_write
:       pha
        and #$70
        sta f_mode
        pla
        asl a
        asl a
        asl a
        asl a
        sta f_res
        lda f_route
        ora vmask,x
        sta f_route
        ldy #I_CUT
        lda (zt),y
        sta f_cut
        ldy #I_CSW
        lda (zt),y
        sta f_sw
; filt_write: the filter's registers as they are
filt_write:
        lda f_res
        ora f_route
        sta SID_RES
        lda f_mode
        ora #$0F
        sta SID_VOL
        lda f_cut
        sta SID_CHI
        lda #0
        sta SID_CLO
        rts

vmask:  .byte 1, 2, 4

; oldest: X = the voice with the smallest stamp of those held (A = 1)
; or not held (A = 0: free or let go; a free one's stamp is 0); N set:
; none
oldest: sta vst
        lda #$FF
        sta vbest
        sta vbest+1
        sta vbest+2
        ldx #2
@v:     ldy #0                  ; Y: 1 held
        lda v_state,x
        cmp #1
        bne :+
        iny
:       cpy vst
        bne @n
        lda v_age,x             ; older than the best so far?
        cmp vbest
        lda v_age+3,x
        sbc vbest+1
        bcs @n
        lda v_age,x
        sta vbest
        lda v_age+3,x
        sta vbest+1
        stx vbest+2
@n:     dex
        bpl @v
        ldx vbest+2
        rts

; stamp: voice X's stamp the newest
stamp:  inc age
        bne :+
        inc age+1
:       lda age
        sta v_age,x
        lda age+1
        sta v_age+3,x
        rts

; note_off: chan, d1 the key: that voice let go
note_off:
        ldx #2
:       lda v_state,x
        cmp #1
        bne @n
        lda v_ch,x
        cmp chan
        bne @n
        lda v_key,x
        cmp d1
        beq voice_off
@n:     dex
        bpl :-
        rts

; voice_off: voice X let go: the gate off (still waiting for its gate:
; on for a frame, then off: voices_frame)
voice_off:
        lda #2
        sta v_state,x
        jsr stamp
        lda v_pend,x
        bne :+
        lda v_drum,x
        bne :+
        lda v_wave,x
        sta sh_ctrl,x
        ldy voff,x
        sta SID+SID_CTRL,y
:       rts

; voices_frame: at the start of each frame, each voice that sounds: the
; hard restart's frames counted, then the gate on (the first frame of
; the note); the instrument's frame (eng_step); the gate as the note is
; (held, or a drum), else off; then the filter's sweep
voices_frame:
        ldx #2
@v:     lda v_state,x
        beq @n
        lda v_ipl,x             ; zt = its instrument
        sta zt
        lda v_iph,x
        sta zt+1
        ldy voff,x
        sty vo
        lda v_pend,x
        beq @run
        dec v_pend,x
        bne @n                  ; (still restarting)
        jsr eng_step            ; the first frame: its sound, then the
        ldy vo                  ;  envelope and the gate
        lda v_ad,x
        sta SID+SID_AD,y
        lda v_sr,x
        sta SID+SID_SR,y
        lda v_wave,x
        ora #1
        bne @ctrl
@run:   jsr eng_step
        ldy vo
        lda v_wave,x
        ldy v_state,x
        cpy #1
        beq :+
        ldy v_drum,x
        beq :++
:       ora #1
:       ldy vo
@ctrl:  sta SID+SID_CTRL,y
        sta sh_ctrl,x
@n:     dex
        bpl @v
        lda f_sw                ; the cutoff's sweep (0-255, held at
        beq @r                  ;  the ends)
        lda f_route
        beq @r
        lda f_sw
        bmi @down
        clc
        adc f_cut
        bcc :+
        lda #$FF
:       sta f_cut
        sta SID_CHI
@r:     rts
@down:  clc
        adc f_cut
        bcs :+
        lda #0
:       sta f_cut
        sta SID_CHI
        rts

; eng_step: voice X's instrument (zt), a frame: the wave table's row,
; the pulse sweep, the glide, the vibrato; its frequency and pulse width
; written (vo: its registers)
eng_step:
        lda v_wt,x
        beq @pulse
        jsr wt_row
@pulse: lda v_ps,x              ; the pulse sweep: bounced between $100
        beq @glide              ;  and $F00
        bmi @pdn
        clc
        adc v_pwl,x
        sta v_pwl,x
        bcc :+
        inc v_pwh,x
:       lda v_pwh,x
        cmp #$0F
        bcc @glide
        lda #$0F
        bne @flip
@pdn:   clc
        adc v_pwl,x
        sta v_pwl,x
        bcs :+
        dec v_pwh,x
:       lda v_pwh,x
        beq :+
        bpl @glide
:       lda #$01
@flip:  sta v_pwh,x
        lda #0
        sta v_pwl,x
        sec
        sbc v_ps,x
        sta v_ps,x
@glide: lda v_gn,x              ; the glide: a step, the target exact
        beq @vib                ;  at the end
        dec v_gn,x
        beq @land
        lda v_fcl,x
        clc
        adc v_gsl,x
        sta v_fcl,x
        lda v_fch,x
        adc v_gsh,x
        sta v_fch,x
        jmp @vib
@land:  lda v_fbl,x
        sta v_fcl,x
        lda v_fbh,x
        sta v_fch,x
@vib:   lda v_vq,x              ; the vibrato: a triangle, up a quarter,
        beq @out                ;  down a half, up a quarter
        lda v_vd,x
        beq :+
        dec v_vd,x
        jmp @out
:       lda v_vc,x
        cmp v_vq,x
        bcc @up                 ; (the first quarter)
        lda v_vq,x              ; (the last: vc >= 3q)
        asl a
        adc v_vq,x
        sta vtmp
        lda v_vc,x
        cmp vtmp
        bcs @up
        lda v_vol,x             ; down
        sec
        sbc v_vsl,x
        sta v_vol,x
        lda v_voh,x
        sbc v_vsh,x
        sta v_voh,x
        jmp @cnt
@up:    lda v_vol,x
        clc
        adc v_vsl,x
        sta v_vol,x
        lda v_voh,x
        adc v_vsh,x
        sta v_voh,x
@cnt:   inc v_vc,x
        lda v_vq,x              ; the cycle's end: at 0 again
        asl a
        asl a
        cmp v_vc,x
        bne @out
        lda #0
        sta v_vc,x
        sta v_vol,x
        sta v_voh,x
@out:   ldy vo
        lda v_fcl,x             ; the frequency: where it is, and the
        clc                     ;  vibrato
        adc v_vol,x
        sta SID+SID_FLO,y
        sta sh_flo,x
        lda v_fch,x
        adc v_voh,x
        sta SID+SID_FHI,y
        sta sh_fhi,x
        lda v_pwl,x
        sta SID+SID_PLO,y
        lda v_pwh,x
        sta SID+SID_PHI,y
        rts

; wt_row: voice X's wave table row, then the next: a waveform (0: kept;
; bit 0, the gate's: the note absolute) and a note (signed, from the
; note's); $FF n: on at row n ($FF 0: stopped)
wt_row: lda rp                  ; (rp lent: kept)
        pha
        lda rp+1
        pha
        jsr wt_go
        pla
        sta rp+1
        pla
        sta rp
        rts
wt_go:  lda #2                  ; (two jumps at most a frame)
        sta vtmp
@row:   lda v_wt,x
        cmp lib_w
        bcs @stop
        asl a                   ; wp = p_waves + 2 row
        sta wp
        lda #0
        rol a
        sta wp+1
        lda wp
        clc
        adc p_waves
        sta wp
        lda wp+1
        adc p_waves+1
        sta wp+1
        ldy #0
        lda (wp),y
        cmp #$FF
        bne @wave
        iny
        lda (wp),y
        beq @stop
        sta v_wt,x
        dec vtmp
        bne @row
@stop:  lda #0
        sta v_wt,x
        rts
@wave:  inc v_wt,x
        and #$FE                ; the waveform, if any
        beq :+
        sta v_wave,x
:       lda (wp),y              ; the note: absolute, or from the note's
        and #1
        beq :+
        iny
        lda (wp),y
        jmp @note
:       iny
        lda (wp),y
        clc
        adc v_note,x
        jsr clamp_note
@note:  and #$7F
        cmp v_wn,x              ; (a new one only: a glide goes on)
        beq @r
        sta v_wn,x
        stx vx
        jsr note_freq
        ldx vx
        lda vf
        sta v_fbl,x
        sta v_fcl,x
        lda vf+1
        sta v_fbh,x
        sta v_fch,x
        lda #0
        sta v_gn,x
@r:     rts

; gates_off: every voice let go (STOP, the end); interrupts off or from
; the IRQ
gates_off:
        ldx #2
@v:     lda #0
        sta v_pend,x
        lda v_state,x
        beq @n
        lda #2
        sta v_state,x
        lda #0
        sta v_drum,x
        lda v_wave,x
        sta sh_ctrl,x
        ldy voff,x
        sta SID+SID_CTRL,y
@n:     dex
        bpl @v
        rts

; voices_reset: all free, silent; the channels' programs 0
voices_reset:
        lda #0
        sta age
        sta age+1
        ldx #2
:       sta v_state,x
        sta v_pend,x
        sta v_age,x
        sta v_age+3,x
        sta v_wave,x
        sta sh_ctrl,x
        sta sh_flo,x
        sta sh_fhi,x
        sta v_drum,x
        sta v_fcl,x
        sta v_fch,x
        sta v_gn,x
        sta v_vq,x
        sta v_wt,x
        sta v_ps,x
        ldy voff,x
        sta SID+SID_CTRL,y
        dex
        bpl :-
        sta f_route             ; the filter: no voice, open
        sta f_sw
        sta f_res
        sta f_mode
        lda #$FF
        sta f_cut
        jsr filt_write
        ; (the program goes on: MIDIPLAY its channels, INSTED rts)
