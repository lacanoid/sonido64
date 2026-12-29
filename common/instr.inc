; ===========================================================================
; instr.inc - the instrument engine (docs/SOUND.md): notes played on the
; SIDs' voices (three, six with a second SID) with the 16-byte
; instruments of a library, a frame at a time: the hard restart, the wave
; table, the pulse sweep, the glide, the vibrato, the filter (one a SID)
; and its sweep; 50 frames a second on PAL and NTSC. Shared by MIDIPLAY and
; KLANG; taken out of MIDIPLAY 0.03 as it was; a second SID since
; MIDIPLAY 0.06.
;
; Included in the program's CODE where it is to be; the program then goes
; on with what voices_reset does more (MIDIPLAY: the channels' programs and
; banks; KLANG: rts), as voices_reset ends at the include's end. In the
; program's BSS: `instr_vars` (the voices' variables).
;
; The program gives:
;   zt, wp, rp    zero page, 2 bytes each: zt the instrument being played,
;                 wp the wave table's row; wt_row keeps rp around its use of
;                 wp (MIDIPLAY: wp = rp, a track's place; KLANG: rp = wp)
;   sidp          zero page, 2 bytes: the registers of the voice (or the
;                 chip) being written, (sidp),y
;   ntsc          1 on an NTSC machine (the note table)
;   chan, d1      the channel and the key of a note on or off (KLANG: 0
;                 and the note)
;   DRUM_CH       the channel whose notes are drums, let go at once (MIDI's
;                 10: 9; KLANG none: $FF)
;   lib_w, p_waves  the library's wave table: its rows, the first
;   lib_n, p_ins  the library's instruments: how many, the first
;   nt_pal_lo ... the note table (notes_tab.inc)
; and sets lib_l, p_lay, lib_c, p_chn (instr_vars: the layers and the
; chains, none: 0) when it reads a library (lib_layers).
;
; A note on: the program finds the instrument and the note (vins, vnote,
; d1, chan), then note_play: the voices (below) taken and set up. A note
; off: note_off (chan, d1: all its voices), or voice_off (X). Once a frame
; (from the IRQ): voices_frame. All let go: gates_off; all free and
; silent: voices_reset.
;
; Layers (since MIDIPLAY 0.08, KLANG 0.04; docs/SOUND.md): an instrument
; may have up to two more instruments played with it, each on a voice of
; its own (v_lay: 1 + the voice of the note it belongs to; 0 a note's own
; voice), at the note + the layer's transpose (semitones), detuned (v_det,
; frequency steps), started after a delay (v_dly, frames). The note's own
; voice: the voice of this channel and key, else the one let go longest
; ago, else a held layer's (dropped: ldrop), else the oldest held note's
; (cut: ncut). A layer's voice: only one let go or free (none: dropped,
; ldrop): a layer never cuts a held note. With INSTR_PCUT (MIDIPLAY 0.28)
; a cut is the program's (cut_add, X the voice; note_off calls cut_drop):
; counted only if its note off does not follow in the same frame. Legato: the held layers go on
; with their note (its glide, its restart).
;
; Chains (since MIDIPLAY 0.09, KLANG 0.07; docs/SOUND.md): an instrument
; may go on, on the same voice, as another (and that as a third): after
; n frames from the gate (0: when its wave table stops), the voice takes
; the next instrument's waveform, wave table, pulse, vibrato, filter and
; envelope (written with the gate kept on: the level goes on; or, bit 7
; of the step's "how", a new attack: the gate off a frame, then on), its
; note (the note + its transpose and detune, reached in 0-15 frames: a
; glide from where the pitch is; bit 6: the pitch kept as it is). The
; steps are copied to the voice at the note on (v_ci ... v_cf2), counted
; in voices_frame (ch_tick: a few cycles a voice), switched by ch_go.
; A layer's instrument may be chained; a chain's instruments' own layers
; and chains are not played.
;
; Voices: up to 6, on one SID or two (INSTR_NV = 6 reserved). Before the
; first voices_reset the program calls voices_setup with the second SID's
; address (none: Y = 0): voices 0-2 on the SID at $D400, 3-5 on the
; second; nvoices 3 or 6, vlast the last (2 or 5), nchips 1 or 2. Each
; voice's registers at vb_lo/vb_hi (vsid: sidp = them), its chip in
; v_chip_t; each chip its own filter (f_* by chip; its registers at
; chip_lo/chip_hi + F_*). INSTR_CHIPS over 2 (MIDIPLAY 0.36: 8): the
; program fills chip_lo, chip_hi, X their number to voices_setup: voices
; 0-2 on the first, 3-5 on the second and on. sids_clear: every chip's registers 0, A the
; volume.
;
; Slots (INSTR_SLOTS, MIDIPLAY 0.27; docs/MIDI.md, Timing): the gates are
; not written by the frame's code but at a slot of the frame (1-8: 1/8 of
; a frame each) by the program's timer IRQ, from what is ready: a note on
; or off says its slot in `eslot` (1-8, the part of the last frame its
; tick came in); voice_take keeps it (v_qs), voice_off marks the gate off
; for the next frame (v_qo); voices_frame then hands the gate on (v_qon:
; AD, SR, the waveform and the gate) and off (v_qoff) to the timer IRQ,
; which writes them at their slot. So a note sounds a constant two frames
; after its time, to 1/8 of a frame, whatever the frame's work. Every
; frame, on NTSC too (its sixth frame skips the engine, not the gates).
;
; INSTR_SLIDE = n: a note slides in n frames from the note sl_src ($FF:
; none), the program's byte; an instrument's own glide goes before it
; Live playing (INSTR_LIVE, ORGEL; docs/ORGEL.md): a note's gate is written
; at once, inside note_play, when its voice is ready (free: live_on), not
; at the next frame; voices_slice, called 200 times a second with 0-3 in
; turn, does voices_frame's work a quarter of the voices at a time; a
; voice let go rests before it is free. INSTR_CHIPS SIDs (up to 8): the
; program fills chip_lo, chip_hi (and f_vol, each chip's volume) and calls
; voices_setup with X their number: voice v on SID v mod X. vsetm: the
; chips (a bit each) a note may take. v_sus: held by the pedal (taken
; before a layer or a held note). The program gives note_more (after a
; note and its layers: UNISON's voices) and snd_vol (after a voice's
; sound is set: v_sr scaled by a volume); X the voice, kept.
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
F_CLO      = $15                ; (the same from a chip's first register)
F_CHI      = $16
F_RES      = $17
F_VOL      = $18
.ifndef INSTR_CHIPS
INSTR_CHIPS = 2                 ; the SIDs at most (ORGEL: 8)
.endif
INSTR_NV   = 3*INSTR_CHIPS      ; voices at most

; ---- the variables: `instr_vars` in the program's BSS

.macro instr_vars
v_state:   .res INSTR_NV               ; 0 free, 1 held, 2 released
v_ch:      .res INSTR_NV
v_key:     .res INSTR_NV
v_ins:     .res INSTR_NV
v_ad:      .res INSTR_NV               ; the instrument's, for the gate
v_sr:      .res INSTR_NV
v_wave:    .res INSTR_NV
v_pend:    .res INSTR_NV               ; the gate at the next frame (voices_frame)
v_age:     .res 2*INSTR_NV               ; stamps: low bytes, then high bytes
age:       .res 2
sh_ctrl:   .res INSTR_NV               ; the SID's registers as written
sh_flo:    .res INSTR_NV
sh_fhi:    .res INSTR_NV
vins:      .res 1
; the instrument engine, a voice each
v_ipl:     .res INSTR_NV               ; its instrument
v_iph:     .res INSTR_NV
v_note:    .res INSTR_NV               ; its note, transposed
v_wn:      .res INSTR_NV               ;  as the wave table has it now
v_drum:    .res INSTR_NV               ; 1: a drum (the gate kept on)
v_fbl:     .res INSTR_NV               ; the frequency: the note's (the target)
v_fbh:     .res INSTR_NV
v_fcl:     .res INSTR_NV               ;  where it is (gliding to the target)
v_fch:     .res INSTR_NV
v_gsl:     .res INSTR_NV               ;  the glide's step, frames left
v_gsh:     .res INSTR_NV
v_gn:      .res INSTR_NV
v_vq:      .res INSTR_NV               ; vibrato: a quarter cycle (0: none),
v_vc:      .res INSTR_NV               ;  the frame in the cycle, the delay,
v_vd:      .res INSTR_NV               ;  the step, the offset now
v_vsl:     .res INSTR_NV
v_vsh:     .res INSTR_NV
v_vol:     .res INSTR_NV
v_voh:     .res INSTR_NV
v_pwl:     .res INSTR_NV               ; the pulse width, its sweep
v_pwh:     .res INSTR_NV
v_ps:      .res INSTR_NV
v_wt:      .res INSTR_NV               ; the wave table's next row (0: none)
f_route:   .res INSTR_CHIPS               ; the filter, a chip each: the voices
f_mode:    .res INSTR_CHIPS               ;  through it, mode, resonance, cutoff,
f_res:     .res INSTR_CHIPS               ;  sweep
f_cut:     .res INSTR_CHIPS
f_sw:      .res INSTR_CHIPS
vb_lo:     .res INSTR_NV        ; each voice's registers
vb_hi:     .res INSTR_NV
chip_lo:   .res INSTR_CHIPS               ; each chip's first register
chip_hi:   .res INSTR_CHIPS
nvoices:   .res 1               ; 3 or 6
vlast:     .res 1               ;  the last: 2 or 5
nchips:    .res 1               ; 1 or 2
vchip:     .res 1               ; (filt_note)
vxf:       .res 1               ; (filt_write)
nt_skip:   .res 1               ; (voices_frame: NTSC's frames)
vleg:      .res 1               ; (note_on: legato, the glide, restart)
vgl:       .res 1
vfound:    .res 1
vrs:       .res 1
vtmp:      .res 1
dvl:       .res 1               ; (div16)
dvh:       .res 1
dvd:       .res 1
vnote:     .res 1
vx:        .res 1
vf:        .res 2
vst:       .res 1
vbest:     .res 3
; the layers (note_play)
v_lay:     .res INSTR_NV        ; 0 a note's own voice, else 1 + its voice
v_det:     .res INSTR_NV        ; the layer's detune (signed steps)
v_dly:     .res INSTR_NV        ; frames before it starts
v_ltr:     .res INSTR_NV        ; the layer's transpose (legato: again)
vlay:      .res 1               ; (voice_take: the next voice's)
vdet:      .res 1
vdly:      .res 1
vltr:      .res 1
vmain:     .res 1               ; (note_play: the note's own voice, its
vnote0:    .res 1               ;  note, the layer, its entry's copy)
vli:       .res 1
vlb:       .res 8
ncut:      .res 2               ; notes cut short: out of voices
ldrop:     .res 2               ; layers dropped: out of voices
lib_l:     .res 1               ; the library's layer entries
p_lay:     .res 2               ;  the first
; the chains (voice_take, voices_frame)
v_ci:      .res INSTR_NV        ; the next sound: 1 + its instrument (0:
v_cn:      .res INSTR_NV        ;  none), after n frames (0: at the wave
v_cf:      .res INSTR_NV        ;  table's end), how (bits 7, 6, 0-3)
v_ci2:     .res INSTR_NV        ; the one after it, the same
v_cn2:     .res INSTR_NV
v_cf2:     .res INSTR_NV
v_cs:      .res INSTR_NV        ; the steps taken (0: the note's sound)
v_hd:      .res INSTR_NV        ; the instrument the note began with
v_bn:      .res INSTR_NV        ; its note, before the transpose
vcf:       .res 1               ; (ch_go: the step's how)
lss:       .res 1               ; (lib_sec: an entry's size)
lib_c:     .res 1               ; the library's chain entries
p_chn:     .res 2               ;  the first
.ifdef INSTR_SLOTS
v_qs:      .res INSTR_NV        ; the note on's slot (1-8)
v_hrn:     .res INSTR_NV        ;  its frames before the gate (v_pend's)
v_qo:      .res INSTR_NV        ; the gate off's slot, in v_qn frames (as
v_qn:      .res INSTR_NV        ;  many as the gate on waited)
v_qon:     .res INSTR_NV        ; this frame's: the gate on's slot (0 none)
v_qoff:    .res INSTR_NV        ;  the gate off's
vskip:     .res 1               ; (voices_frame: NTSC's frame without the engine)
v_qany:    .res 1               ; not 0: gates wait for their slots
.if INSTR_CHIPS > 2
v_rage:    .res INSTR_NV        ; frames since the gate went off
.endif
.endif
.ifdef INSTR_LIVE
v_chip_t:  .res INSTR_NV        ; a voice's chip, its bit in the chip's
vmask:     .res INSTR_NV        ;  filter, its chip's bit in vsetm (made
v_cbit:    .res INSTR_NV        ;  by voices_setup: the chips in turn)
v_rel:     .res INSTR_NV        ; let go: frames its release takes; state
v_rage:    .res INSTR_NV        ;  3: until it is ready; since let go
v_sus:     .res INSTR_NV        ; 1: held by the pedal, not by its key
.ifdef INSTR_PEAK
        .pushseg
        PEAK_BSS
peak_v:
v_pkn:     .res INSTR_NV        ; ticks its gate is on (0: as held, $FF: never;
v_pk:      .res INSTR_NV        ;  the program's snd_vol), those left,
v_cut:     .res INSTR_NV        ;  1: off
pk_any:    .res 1               ; not 0: a v_pk is
pk_add:    .res 1               ; 1: before peak_tick in its tick
PEAK_N = * - peak_v
        .popseg
.endif
f_vol:     .res INSTR_CHIPS     ; each chip's volume
vsetm:     .res 1               ; the chips the next note may take
vold:      .res 1               ; (voice_take: the voice's state before)
vkeep:     .res 1               ; (voices_ready)
.endif
.endmacro

; ---- the code

; note_play: the note vnote (d1 the key, chan the channel) with the
; instrument vins, and its layers: the voices taken (as above) and set up
; for the next frame
note_play:
        jsr ins_zt
        lda #0
        sta vleg
        sta vlay                ; (the note's own voice: no layer, no
        sta vdet                ;  detune, no delay)
        sta vdly
        sta vltr
        ldy #I_GLIDE            ; legato (an instrument that glides or
        lda (zt),y              ;  is not restarted): its channel's held
        sta vgl                 ;  voice, played on
        ldy #I_RS
        lda (zt),y
        sta vrs
        lda vgl
        bne :+
        lda vrs
        and #$40
        beq @pick
:       ldx vlast
:       lda v_state,x
        cmp #1
        bne :+
        lda v_lay,x
        bne :+
        lda v_ch,x
        cmp chan
        bne :+
        inc vleg
        jsr voice_take
        jsr lay_follow          ; (its layers with it)
        jmp drums_go
:       dex
        bpl :--
@pick:
.ifdef INSTR_LIVE
        ldx vlast               ; the same note held (by the pedal): let go,
:       lda v_state,x           ;  a free voice sounds at once
        cmp #1
        bne @n
        lda v_ch,x
        cmp chan
        bne @n
        lda v_key,x
        cmp d1
        bne @n
        jsr voice_off
@n:     dex
        bpl :-
        lda #0                  ; free, or let go longest ago
        jsr oldest
        bpl @take
        lda #3                  ; else held by the pedal
        jsr oldest
        bpl @take
.else
        ldx vlast               ; the voice: the same channel and key
:       lda v_state,x
        beq @n
        lda v_lay,x
        bne @n
        lda v_ch,x
        cmp chan
        bne @n
        lda v_key,x
        cmp d1
        beq @same
@n:     dex
        bpl :-
        lda #0                  ; else not held: the one let go longest ago
        jsr oldest
        bpl @take
.endif
        lda #2                  ; else a held layer: dropped
        jsr oldest
        bmi :+
        jsr drop
        jmp @take
.ifdef INSTR_PCUT
:       lda #1                  ; else held: the oldest, cut short (out
        jsr oldest              ;  of voices: counted at the frame's end
        jsr cut_add             ;  unless its note off comes: the program's)
.else
:       inc ncut                ; else held: the oldest, cut short (out
        bne :+                  ;  of voices: counted)
        inc ncut+1
:       lda #1
        jsr oldest
.endif
        jmp @take
.ifndef INSTR_LIVE
@same:  jsr lay_off             ; (the same note again: its layers let go)
.endif
@take:  jsr voice_take
        lda vx                  ; the layers
        sta vmain
        lda vnote
        sta vnote0
        jsr lay_find
        bcs @r
        ldx #0
@l:     stx vli
        lda vlb,x               ; the layer's instrument ($FF: none)
        cmp lib_n
        bcs @nx
        sta vins
        lda vlb+1,x
        sta vdet
        lda vlb+2,x
        sta vltr
        clc
        adc vnote0
        jsr clamp_note
        sta vnote
        lda vlb+3,x
        sta vdly
        ldx vmain
        inx
        stx vlay
        lda #0
        sta vgl
        sta vleg
        jsr ins_zt
        ldy #I_RS
        lda (zt),y
        sta vrs
        lda #0                  ; a voice not held, or none: dropped
        jsr oldest
        bpl :+
        jsr drop
        jmp @nx
:       jsr voice_take
@nx:    lda vli
        clc
        adc #4
        tax
        cpx #8
        bcc @l
@r:
.ifdef INSTR_LIVE
        jsr note_more           ; (the program's: ORGEL's UNISON)
.endif
; drums_go: a drum's voices (the note's, its layers') let go at once:
; its note off is not waited for, the gate stays on, the sound ends with
; its decay (after the layers were given voices: not these)
drums_go:
        lda chan
        cmp #DRUM_CH
        bne @r
        ldx vlast
:       lda v_state,x
        cmp #1
        bne :+
        lda v_ch,x
        cmp #DRUM_CH
        bne :+
        lda #2
        sta v_state,x
:       dex
        bpl :--
@r:     rts

; drop: a layer dropped (out of voices), counted
drop:   inc ldrop
        bne :+
        inc ldrop+1
:       rts

; lay_follow: legato: the layers held of the note on voice vx go on to its
; new note (vnote; vgl, vrs the note's), each its own instrument
lay_follow:
        lda vx
        sta vmain
        lda vnote
        sta vnote0
        ldx vlast
@v:     stx vli
        lda v_state,x
        cmp #1
        bne @n
        ldy v_lay,x
        dey
        cpy vmain
        bne @n
        lda v_lay,x
        sta vlay
        lda v_hd,x              ; (its instrument: the one it began with;
        sta vins                ;  voice_take: the sound its chain has)
        jsr ins_zt
        ldx vli
        lda v_det,x
        sta vdet
        lda v_ltr,x
        sta vltr
        clc
        adc vnote0
        jsr clamp_note
        sta vnote
        lda #1
        sta vleg
        jsr voice_take
@n:     ldx vli
        dex
        bpl @v
        rts

.ifndef INSTR_LIVE
; lay_off: the layers held of the note on voice X let go (X kept)
lay_off:
        stx vmain
        inc vmain
        ldx vlast
:       lda v_state,x
        cmp #1
        bne @n
        lda v_lay,x
        cmp vmain
        bne @n
        jsr voice_off
@n:     dex
        bpl :-
        ldx vmain
        dex
        rts
.endif

; lay_find: the layers of instrument vins: carry clear, its entry's 8
; bytes in vlb (zt used); carry set: none
lay_find:
        ldx lib_l
        beq @none
        lda p_lay
        sta zt
        lda p_lay+1
        sta zt+1
@e:     ldy #0
        lda (zt),y
        cmp vins
        beq @found
        lda zt
        clc
        adc #9
        sta zt
        bcc :+
        inc zt+1
:       dex
        bne @e
@none:  sec
        rts
@found: ldy #8
:       lda (zt),y
        sta vlb-1,y
        dey
        bne :-
        clc
        rts

; ins_zt: zt = the instrument vins (p_ins + 16 x it)
ins_zt: lda vins
        ldx #0
        stx zt+1
        asl a
        rol zt+1
        asl a
        rol zt+1
        asl a
        rol zt+1
        asl a
        rol zt+1
        clc
        adc p_ins
        sta zt
        lda zt+1
        adc p_ins+1
        sta zt+1
        rts

.ifndef NM_INDEXED              ; (HARMONIX has no library)
; lib_layers: a library's layers and chains, after its names (ip their
; end, lp the data's end, A the version): version 2 none; 3: the layers
; (a count, then 9 bytes an entry: the instrument; two layers: instrument
; ($FF none), detune, transpose, delay); 4: then the chains (a count, then
; 7 bytes an entry: the instrument; two steps: instrument ($FF none),
; frames, how). lib_l, p_lay, lib_c, p_chn set, ip past them; carry set:
; they do not fit
lib_layers:
        ldy #0
        sty lib_l
        sty lib_c
        cmp #3
        bcc @ok
        pha
        lda #9
        jsr lib_sec
        sta lib_l
        stx p_lay
        sty p_lay+1
        pla
        bcs @r
        cmp #4
        bcc @ok
        lda #7
        jsr lib_sec
        bcs @r
        sta lib_c
        stx p_chn
        sty p_chn+1
@ok:    clc
@r:     rts

; lib_sec: a section at ip: a count, then entries of A bytes: carry
; clear, A the count, X/Y the first entry, ip past them; carry set: it is
; not there, or runs past lp (A 0)
lib_sec:
        sta lss
        lda ip                  ; the count there?
        cmp lp
        lda ip+1
        sbc lp+1
        lda #0
        bcs @r
        tay
        lda (ip),y
        pha                     ; (the count)
        tax
        inc ip
        bne :+
        inc ip+1
:       lda ip+1                ; (the first entry)
        pha
        lda ip
        pha
        inx
@e:     dex
        beq @end
        lda ip
        clc
        adc lss
        sta ip
        bcc @e
        inc ip+1
        bne @e
@end:   pla
        tax
        pla
        tay
        lda lp                  ; carry set: ip <= lp
        cmp ip
        lda lp+1
        sbc ip+1
        pla
        bcc :+
        clc
        rts
:       lda #0
        sec
@r:     rts
.endif

; voice_take: the note (d1 the key, vnote the note, vins the instrument,
; zt it, vgl its glide, vrs its restart byte, vleg 1: legato, played on
; the voice held; vlay, vdet, vdly, vltr: a layer's) on voice X: the
; voice set up for the next frame. Legato without a restart: with the
; instrument the voice began with, the sound its chain has reached goes
; on, at the new note (the chain's frames left too); with another, no
; chain
voice_take:
        stx vx
.ifdef INSTR_SLOTS
        lda #0                  ; what was ready for the voice: gone
        sta v_qon,x
        sta v_qoff,x
        sta v_qo,x
.if INSTR_CHIPS > 2
        sta v_rage,x
.endif
        lda eslot
        sta v_qs,x
.endif
        lda vleg
        beq @lay
        lda vrs
        and #$40
        beq @lay
        lda v_hd,x
        cmp vins
        beq :+
        lda #0
        sta v_ci,x
        sta v_cs,x
        beq @lay
:       lda v_cs,x
        beq @lay
        lda v_ins,x
        sta vins
        lda v_ipl,x
        sta zt
        lda v_iph,x
        sta zt+1
@lay:
.ifdef INSTR_LIVE
        lda v_state,x
        sta vold
        lda #0
        sta v_sus,x
.endif
        lda vlay
        sta v_lay,x
        lda vdet
        sta v_det,x
        lda vdly
        sta v_dly,x
        lda vltr
        sta v_ltr,x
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
        lda vnote               ; the note transposed: 0-127; its
        sta v_bn,x              ;  frequency, detuned: the glide's target
        jsr note_set
        lda vgl                 ; a glide from where the voice is, when
        beq @nogl               ;  it held a note of this channel
        lda vfound
        beq @nogl
        lda v_fcl,x
        ora v_fch,x
        beq @nogl
        jsr glide_init
        jmp @vib
.ifndef INSTR_SLIDE
@nogl:
.else
@nogl:  lda sl_src              ; (ORGEL's SLIDE: from the note before)
        cmp #$FF
        beq @nosl
        clc
        adc vltr
        jsr clamp_note
        sta v_bn,x
        jsr note_set
        lda vf
        sta v_fcl,x
        lda vf+1
        sta v_fch,x
        lda vnote
        sta v_bn,x
        jsr note_set
        lda vgl
        pha
        lda #INSTR_SLIDE
        sta vgl
        jsr glide_init
        pla
        sta vgl
        jmp @vib
@nosl:
.endif
        lda vf
        sta v_fcl,x
        lda vf+1
        sta v_fch,x
@vib:   jsr vib_init
        lda vleg                ; legato without restart: done
        beq :+
        rts
:       jsr snd_set             ; what the gate needs
        lda #0
        sta v_drum,x
        lda chan                ; a drum: let go at once (drums_go)
        cmp #DRUM_CH
        bne :+
        inc v_drum,x
:       jsr filt_note
.ifdef INSTR_LIVE
        jsr live_on             ; a voice ready: its gate now (the chain,
        php                     ;  found after it, comes in later frames)
        jsr ch_arm
        plp
        bcs @lr
        lda vrs                 ; else the hard restart, two frames if the
        and #$0F                ;  instrument has none
        bne :+
        lda #2
:       sta v_pend,x
.else
        jsr ch_arm              ; its chain (zt used)
        lda vrs                 ; the hard restart: the release at its
        and #$0F                ;  fastest, (the test bit), no gate, for
        bne :+                  ;  n frames; none: the gate next frame
        lda #1
        sta v_pend,x
.ifdef INSTR_SLOTS
        sta v_hrn,x             ; (its gate off as late: v_qn)
.endif
        rts
:       sta v_pend,x
.ifdef INSTR_SLOTS
        sta v_hrn,x
.endif
.endif
        jsr vsid
        lda #$0F
        ldy #SID_AD
        sta (sidp),y
        lda #$00
        ldy #SID_SR
        sta (sidp),y
        bit vrs
        bpl :+
        lda #$08
:       ldy #SID_CTRL
        sta (sidp),y
        sta sh_ctrl,x
@lr:    rts

; note_set: voice X's note: v_bn + the instrument's (zt) transpose, its
; frequency (detuned) the target: v_note, v_wn, v_fb; no glide (v_gn)
note_set:
        ldy #I_TRANS
        lda (zt),y
        clc
        adc v_bn,x
        jsr clamp_note
        sta v_note,x
        sta v_wn,x
        jsr note_freq
        lda vf
        sta v_fbl,x
        lda vf+1
        sta v_fbh,x
        lda #0
        sta v_gn,x
        rts

; snd_set: voice X's sound from the instrument (zt): the envelope (v_ad,
; v_sr: written at the gate), the waveform, the wave table, the pulse
snd_set:
        ldy #I_AD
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
.ifdef INSTR_LIVE
        jmp snd_vol             ; (the program's: the voice's volume)
.else
        rts
.endif

; ch_arm: voice X's chain, from the library's entry of vins (zt used):
; its steps copied (an instrument not in the library: none)
ch_arm: lda vins
        sta v_hd,x
        lda #0
        sta v_cs,x
        sta v_ci,x
        ldy lib_c
        beq @r
        lda p_chn
        sta zt
        lda p_chn+1
        sta zt+1
@e:     tya
        pha
        ldy #0
        lda (zt),y
        cmp vins
        beq @found
        lda zt
        clc
        adc #7
        sta zt
        bcc :+
        inc zt+1
:       pla
        tay
        dey
        bne @e
@r:     rts
@found: pla
        ldy #6
        lda (zt),y
        sta v_cf2,x
        dey
        lda (zt),y
        sta v_cn2,x
        dey
        lda (zt),y
        jsr ch_inst
        sta v_ci2,x
        dey
        lda (zt),y
        sta v_cf,x
        dey
        lda (zt),y
        sta v_cn,x
        dey
        lda (zt),y
        jsr ch_inst
        sta v_ci,x
        rts
ch_inst: cmp lib_n               ; A: 1 + the instrument, 0: none
        bcs :+
        adc #1
        rts
:       lda #0
        rts

; vsid: sidp = voice X's registers (A, X, Y kept)
vsid:   pha
        lda vb_lo,x
        sta sidp
        lda vb_hi,x
        sta sidp+1
        pla
        rts

; clamp_note: A + carry from a signed add -> 0-127 (A: note + signed
; offset, both as bytes; vf+1 scratch)
clamp_note:
.ifdef NOTE_FOLD                ; (HARMONIX: above it an octave lower)
        cmp #192
        bcs :+
@f:     cmp #NOTE_FOLD+1
        bcc @r
        sbc #12
        bcs @f
:       lda #0
@r:     rts
.else
        cmp #128
        bcc @r
        cmp #192                ; 128-191: above 127; 192-255: below 0
        bcs :+
        lda #127
        rts
:       lda #0
@r:     rts
.endif

; note_freq: vf = note A's frequency, detuned by the instrument (zt) and
; voice X's layer (v_det)
note_freq:
        tay
.ifdef NT_PAL_ONLY                      ; (the table made NTSC's at the start)
        lda nt_pal_lo,y
        sta vf
        lda nt_pal_hi,y
        sta vf+1
.else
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
.endif
:       ldy #I_DETUNE           ; the instrument's detune, then the
        lda (zt),y              ;  layer's (X the voice)
        jsr add_det
        lda v_det,x
add_det:                        ; vf += A (signed)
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
; the filter on takes its chip's filter (mode, resonance, cutoff, sweep)
; and the voice is routed through it; one without, the voice not
filt_note:
        lda v_chip_t,x
        sta vchip
        ldy #I_FILT
        lda (zt),y
        bmi :+
        lda vmask,x
        eor #$FF
        ldy vchip
        and f_route,y
        sta f_route,y
        jmp filt_write
:       ldy vchip
        pha
        and #$70
        sta f_mode,y
        pla
        asl a
        asl a
        asl a
        asl a
        sta f_res,y
        lda f_route,y
        ora vmask,x
        sta f_route,y
        ldy #I_CUT
        lda (zt),y
        ldy vchip
        sta f_cut,y
        ldy #I_CSW
        lda (zt),y
        ldy vchip
        sta f_sw,y
; filt_write: chip Y's filter registers as they are (sidp: the chip's; X
; kept)
filt_write:
        stx vxf
        tya
        tax
        jsr csid
        ldy #F_RES
        lda f_res,x
        ora f_route,x
        sta (sidp),y
        ldy #F_VOL
        lda f_mode,x
.ifdef INSTR_LIVE
        ora f_vol,x
.else
instr_vol = * + 1               ; (the volume, 0-15: MIDIPLAY's VOL sets it)
        ora #$0F
.endif
        sta (sidp),y
        ldy #F_CHI
        lda f_cut,x
        sta (sidp),y
        ldy #F_CLO
        lda #0
        sta (sidp),y
        ldx vxf
        rts

; csid: sidp = chip X's registers (A, X, Y kept)
csid:   pha
        lda chip_lo,x
        sta sidp
        lda chip_hi,x
        sta sidp+1
        pla
        rts

.ifndef INSTR_LIVE
vmask:    .repeat INSTR_CHIPS           ; a voice's bit in its chip's filter
          .byte 1, 2, 4
          .endrep
v_chip_t: .repeat INSTR_CHIPS, i        ; its chip
          .byte i, i, i
          .endrep
v_reg_t:  .repeat INSTR_CHIPS           ; its registers in the chip
          .byte 0, 7, 14
          .endrep

.if INSTR_CHIPS > 2
; voices_setup: the voices on the X SIDs at chip_lo, chip_hi (filled by the
; program; MIDIPLAY): voices 0-2 on the first, 3-5 on the second ...
voices_setup:
        stx nchips
        txa
        asl a
        adc nchips              ; (carry clear)
        sta nvoices
        tax
        dex
        stx vlast
@v:     ldy v_chip_t,x
        lda chip_lo,y
        clc
        adc v_reg_t,x
        sta vb_lo,x
        lda chip_hi,y
        adc #0
        sta vb_hi,x
        dex
        bpl @v
        rts
.else

; voices_setup: the voices on the SID at $D400 and the second at A (low)
; Y (high); Y = 0: none (3 voices)
voices_setup:
        sta chip_lo+1
        sty chip_hi+1
        lda #<SID
        sta chip_lo
        lda #>SID
        sta chip_hi
        ldx #2
        lda #1
        cpy #0
        beq :+
        ldx #5
        lda #2
:       stx vlast
        inx
        stx nvoices
        sta nchips
        ldx #INSTR_NV-1
@v:     ldy v_chip_t,x
        lda chip_lo,y
        clc
        adc v_reg_t,x
        sta vb_lo,x
        lda chip_hi,y
        adc #0
        sta vb_hi,x
        dex
        bpl @v
        rts
.endif
.else
; voices_setup (INSTR_LIVE): the voices on the X SIDs at chip_lo, chip_hi
; (filled by the program): voice v is on SID v mod X, its voice v / X, so
; notes taken in turn go from SID to SID (left and right)
voices_setup:
        stx nchips
        lda #0
        sta vtmp                ; the voice in the chip: its registers,
        lda #1
        sta vf                  ;  its bit
        ldy #0                  ; Y the voice
@r:     ldx #0                  ; X the chip
        lda #1
        sta vf+1                ;  its bit
@c:     txa
        sta v_chip_t,y
        lda vf
        sta vmask,y
        lda vf+1
        sta v_cbit,y
        asl vf+1
        lda chip_lo,x
        clc
        adc vtmp
        sta vb_lo,y
        lda chip_hi,x
        adc #0
        sta vb_hi,y
        iny
        inx
        cpx nchips
        bne @c
        lda vtmp
        clc
        adc #7
        sta vtmp
        asl vf
        lda vf
        cmp #8
        bne @r
        sty nvoices
        dey
        sty vlast
        rts
.endif

; sids_clear: every chip's registers 0, the volume A
sids_clear:
        sta vtmp
        ldx nchips
        dex
@c:     jsr csid
        ldy #F_VOL
        lda vtmp
        sta (sidp),y
        lda #0
        dey
:       sta (sidp),y
        dey
        bpl :-
        dex
        bpl @c
        rts

; oldest: X = the voice with the smallest stamp of those held (A = 1: a
; note's own voice; A = 2: a layer's) or not held (A = 0: free or let go;
; a free one's stamp is 0); N set: none
oldest: sta vst
.ifdef INSTR_LIVE
        cmp #0                  ; a free one, at once: the first of the
        bne :+++                ;  chips asked for
        ldx #0
:       lda v_state,x
        bne :+
        lda v_cbit,x
        and vsetm
        beq :+
        txa                     ; (N clear)
        rts
:       inx
        cpx nvoices
        bcc :--
:
.endif
        lda #$FF
        sta vbest
        sta vbest+1
        sta vbest+2
        ldx vlast
@v:
.ifdef INSTR_LIVE
        lda v_cbit,x
        and vsetm
        beq @n
.endif
        ldy #0                  ; Y: 1 held, 2 a held layer
        lda v_state,x
        cmp #1
        bne :+
        iny
.ifdef INSTR_LIVE
        lda v_sus,x             ;  (3 held by the pedal)
        beq @o
        ldy #3
        bne :+
@o:
.endif
        lda v_lay,x
        beq :+
        iny
:       cpy vst
        bne @n
        lda vbest               ; as old as the best so far, or older? (the
        cmp v_age,x             ;  same: the lower voice, so free ones from
        lda vbest+1             ;  voice 1 up, the first SID's first: a
        sbc v_age+INSTR_NV,x    ;  second SID may not be heard)
        bcc @n
        lda v_age,x
        sta vbest
        lda v_age+INSTR_NV,x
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
        sta v_age+INSTR_NV,x
        rts

; note_off: chan, d1 the key: its voices let go (the note's, its layers')
note_off:
.ifdef INSTR_PCUT
        jsr cut_drop            ; (a note cut this frame: not counted)
.endif
        ldx vlast
:       lda v_state,x
        cmp #1
        bne @n
        lda v_ch,x
        cmp chan
        bne @n
        lda v_key,x
        cmp d1
        bne @n
        jsr voice_off
@n:     dex
        bpl :-
        rts

; voice_off: voice X let go: the gate off (still waiting for its gate:
; on for a frame, then off: voices_frame); a layer not started yet: free,
; never heard. X kept
voice_off:
        lda v_dly,x
        beq :+
        lda #0
        sta v_dly,x
        sta v_pend,x
.ifdef INSTR_LIVE
        jmp voice_rest
.else
        sta v_state,x
        rts
.endif
:       lda #2
        sta v_state,x
        jsr stamp
.ifdef INSTR_LIVE
        lda #0
        sta v_sus,x
        sta v_rage,x
        lda v_sr,x              ; how long its release may be heard
        and #$0F
        tay
        lda rel_t,y
        sta v_rel,x
.endif
.ifdef INSTR_SLOTS
        lda v_drum,x            ; the gate off at its slot, as many
        beq :+                  ;  frames on as its gate on came (a
        rts                     ;  drum: none)
:       lda v_hrn,x
        bne :+
        lda #1                  ; (none known: one)
:       sta v_qn,x
        lda eslot
        sta v_qo,x
        rts
.endif
        lda v_pend,x
        bne :+
        lda v_drum,x
        bne :+
        lda v_wave,x
        sta sh_ctrl,x
        jsr vsid
        ldy #SID_CTRL
        sta (sidp),y
:       rts

.ifndef INSTR_LIVE
; voices_frame: at the start of each frame, each voice that sounds: the
; hard restart's frames counted, then the gate on (the first frame of
; the note); from the second, its chain's step when due (ch_tick); the
; instrument's frame (eng_step); the gate as the note is (held, or a
; drum), else off; then the filter's sweep; (each chip's). 50 times a
; second: on NTSC every sixth frame does nothing
voices_frame:
.ifdef INSTR_SLOTS
        lda #0
        sta vskip
.endif
        lda ntsc                ; NTSC: every sixth frame skipped, so the
        beq :+                  ;  engine runs 50 times a second (as
        inc nt_skip             ;  KLING's driver)
        lda nt_skip
        cmp #6
        bcc :+
        lda #0
        sta nt_skip
.ifdef INSTR_SLOTS
        inc vskip               ; (the gates still: every frame)
.else
        rts
.endif
:       ldx vlast
@v:     lda v_state,x
.ifdef INSTR_SLOTS
        bne :+
        jmp @n
:
.else
        beq @n
.endif
        lda v_dly,x             ; a layer's delay: counted
        beq :+
.ifdef INSTR_SLOTS
        ldy vskip
        bne @nj
.endif
        dec v_dly,x
@nj:    jmp @n
:       lda v_ipl,x             ; zt = its instrument
        sta zt
        lda v_iph,x
        sta zt+1
        jsr vsid
        lda v_pend,x
        beq @run
        dec v_pend,x
        bne @n                  ; (still restarting)
        jsr eng_step            ; the first frame: its sound, then the
.ifdef INSTR_SLOTS
        lda v_qs,x              ;  envelope and the gate: at its slot
        sta v_qon,x             ;  (the timer IRQ)
        sta v_qany
.else
        lda v_ad,x              ;  envelope and the gate
        ldy #SID_AD
        sta (sidp),y
        lda v_wave,x
        ora #1
        ldy #SID_CTRL
        sta (sidp),y
        sta sh_ctrl,x
        lda v_sr,x              ; (after the gate: see live_gate)
        ldy #SID_SR
        sta (sidp),y
.endif
        jmp @n
@run:
.ifdef INSTR_SLOTS
        lda vskip               ; (NTSC: no engine this frame)
        bne @qo
.endif
        lda v_ci,x              ; a chain: its next sound due?
        beq :+
        jsr ch_tick
        bcs @n                  ; (a new attack: the gate off this frame)
:       jsr eng_step
        lda v_wave,x
        ldy v_state,x
        cpy #1
        beq :+
        ldy v_drum,x
.ifdef INSTR_SLOTS
        bne :+
        ldy v_qo,x              ; (let go: held until its slot)
.endif
        beq :++
:       ora #1
:
@ctrl:  ldy #SID_CTRL
        sta (sidp),y
        sta sh_ctrl,x
.if INSTR_CHIPS > 2
        lsr a                   ; (the gate off: v_fade)
        bcs @qo
        jsr v_fade
.endif
.ifdef INSTR_SLOTS
@qo:    lda v_qo,x              ; the gate off: at its slot this frame
        beq @n
        dec v_qn,x              ;  (its frames counted)
        bne @n
        sta v_qoff,x
        sta v_qany
        lda #0
        sta v_qo,x
.endif
@n:     dex
.ifdef INSTR_SLOTS
        bmi :+
        jmp @v
:       lda vskip
        beq :+
        rts
:
.else
        bmi :+                  ; (missing from 0.27's slots until 2026-12-25:
        jmp @v                  ;  KLANG played its last voice alone)
:
.endif
        ldx nchips              ; each chip's cutoff sweep (0-255, held
        dex                     ;  at the ends)
@f:     lda f_sw,x
        beq @fn
        lda f_route,x
        beq @fn
        lda f_sw,x
        bmi @down
        clc
        adc f_cut,x
        bcc @set
        lda #$FF
        bne @set
@down:  clc
        adc f_cut,x
        bcs @set
        lda #0
@set:   sta f_cut,x
        jsr csid
        ldy #F_CHI
        sta (sidp),y
@fn:    dex
        bpl @f
        rts
.if INSTR_CHIPS > 2
; v_fade: (0.36, as ORGEL: many voices) voice X's gate is off: no chain
; to come and its release silent: free, no more work a frame
v_fade: lda v_ci,x
        bne @r
        inc v_rage,x
        lda v_sr,x
        and #$0F
        tay
        lda rel_t,y
        beq @r                  ; (the slowest three: not counted)
        cmp v_rage,x
        bcs @r
        lda #0
        sta v_state,x
@r:     rts
; the release, by SR's low nibble: frames until it is silent (6 ms to 3 s)
rel_t:  .byte 2, 3, 4, 5, 7, 10, 12, 14, 17, 39, 77, 122, 152, 0, 0, 0
.endif

.else
; live_on: (INSTR_LIVE, voice_take's) voice X was ready (state 0: its
; envelope at 0, its rates at their fastest for two frames): its
; instrument's first frame, the envelope and the gate now, carry set; its
; rest just counted (state 3): the gate when it is (carry set too); else,
; or with a delay: carry clear
live_on:
        lda v_dly,x
        bne @no
        lda vold
        beq @go
        cmp #3
        bne @no
        lda v_rel,x
        sta v_pend,x
        sec
        rts
@no:    clc
        rts
@go:    sta v_pend,x
        lda v_ipl,x             ; (ch_arm used zt)
        sta zt
        lda v_iph,x
        sta zt+1
        jsr vsid
        lda vrs                 ; (the test bit: the wave from its start)
        bpl live_gate
        lda #$08
        ldy #SID_CTRL
        sta (sidp),y
; live_gate: voice X's first frame (zt, sidp its instrument, registers):
; its sound, then the envelope and the gate; carry set
live_gate:
        jsr eng_step
        lda v_ad,x
        ldy #SID_AD
        sta (sidp),y
.ifdef INSTR_PEAK
        ldy #0
        lda v_pkn,x             ; a lower peak: the gate off again after
        bpl :+                  ;  v_pkn ticks (peak_tick); $FF: not on
        iny
        lda #0
:       beq :+                  ; (peak_tick still to come in this tick: one
        clc                     ;  more. Never on and off in one tick: the
        adc pk_add              ;  envelope would go from 0 round to full)
:       sta v_pk,x
        ora pk_any
        sta pk_any
        tya
        sta v_cut,x
        eor #1
        ora v_wave,x
.else
        lda v_wave,x
        ora #1
.endif
        ldy #SID_CTRL
        sta (sidp),y
        sta sh_ctrl,x
        lda v_sr,x              ; (the release after the gate: before it, a slow
        ldy #SID_SR             ;  one lets the rate counter run past a fast
        sta (sidp),y            ;  attack's count, and the note is 33 ms late)
        sec
        rts

; voices_slice: (INSTR_LIVE, in voices_frame's place) the frame's work of
; a quarter of the voices, A = 0-3 in turn, 200 times a second: PAL and
; NTSC alike 50 frames a second. A voice let go is counted until its
; release is silent, then rests two frames (state 3: AD, SR 0, so the
; envelope's rate counter is past its slow count), then is free (0): its
; next note's gate needs no hard restart
voices_slice:
        sta vkeep
        tax
@v:     cpx nvoices
        bcc :+
        jmp @filt
:       lda v_state,x
        beq @n
        cmp #3
        beq @rest
        lda v_dly,x             ; a layer's delay: counted
        beq :+
        dec v_dly,x
        jmp @n
:       lda v_ipl,x             ; zt = its instrument
        sta zt
        lda v_iph,x
        sta zt+1
        jsr vsid
        lda v_pend,x
        beq @run
        dec v_pend,x
        bne @n                  ; (still restarting)
        jsr live_gate           ; (let go meanwhile: the gate off next)
        jmp @n
@run:   lda v_ci,x              ; a chain: its next sound due?
        beq :+
        jsr ch_tick
        bcs @n                  ; (a new attack: the gate off this frame)
:       jsr eng_step
        lda v_wave,x
        ldy v_state,x
        dey
        bne :+
.ifdef INSTR_PEAK
        ldy v_cut,x             ; (its gate off already: peak_tick)
        bne :+
.endif
        ora #1
:       ldy #SID_CTRL
        sta (sidp),y
        sta sh_ctrl,x
        lda v_state,x
        cmp #2
        bne @n
        inc v_rage,x
        lda v_sr,x              ; its release: silent? (the slowest three
        and #$0F                ;  counted in eighths)
        cmp #13
        bcc :+
        lda v_rage,x
        and #7
        bne @n
:       dec v_rel,x
        bne @n
        jsr voice_rest
@n:     inx
        inx
        inx
        inx
        jmp @v
@rest:  dec v_rel,x
        bne @n
        lda #0                  ; ready
        sta v_state,x
        sta v_age,x
        sta v_age+INSTR_NV,x
        beq @n
@filt:  ldx vkeep               ; the cutoff sweeps (0-255, held at the
@f:     cpx nchips              ;  ends) of a quarter of the chips
        bcs @r
        lda f_sw,x
        beq @fn
        lda f_route,x
        beq @fn
        lda f_sw,x
        bmi @down
        clc
        adc f_cut,x
        bcc @set
        lda #$FF
        bne @set
@down:  clc
        adc f_cut,x
        bcs @set
        lda #0
@set:   sta f_cut,x
        jsr csid
        ldy #F_CHI
        sta (sidp),y
@fn:    inx
        inx
        inx
        inx
        bne @f
@r:     rts

; voice_rest: voice X silent now and resting: free in two frames
voice_rest:
        jsr vsid
        lda #0
        sta v_ci,x
        ldy #SID_AD
        sta (sidp),y
        iny
        sta (sidp),y
        ldy #SID_CTRL
        sta (sidp),y
        sta sh_ctrl,x
        lda #3
        sta v_state,x
        sta v_rel,x             ; (three: two whole frames at least)
        rts

; voices_ready: a voice of the chips A kept ready for the next note: none
; free or resting, the one let go longest ago, LIVE_TAIL frames at least,
; is put to rest (its tail cut)
LIVE_TAIL = 10
voices_ready:
        sta vsetm
        ldx vlast
@v:     lda v_cbit,x
        and vsetm
        beq :+
        lda v_state,x
        beq @r
        cmp #3
        beq @r
:       dex
        bpl @v
        lda #0
        jsr oldest
        bmi @r
        lda v_rage,x
        cmp #LIVE_TAIL
        bcs voice_rest
@r:     rts

; the release, by SR's low nibble: frames until it is silent (6 ms to
; 3 s), then in eighths (9, 15, 24 s)
rel_t:  .byte 2, 3, 4, 5, 7, 10, 12, 14, 17, 39, 77, 122, 152, 57, 94, 150
.endif

; ch_tick: voice X's chain (v_ci not 0): its frames counted (n: the
; next sound at frame n + 1 from the gate), or the wave table watched
; (0: the frame after it stops); when due, ch_go. Carry set: a new
; attack, the gate off this frame
ch_tick:
        lda v_cn,x
        beq @wt
        dec v_cn,x
        beq ch_go
        clc
        rts
@wt:    lda v_wt,x
        beq ch_go
        clc
        rts

; ch_go: voice X goes on as its chain's next sound (zt: it; sidp the
; voice's registers): its waveform, wave table, pulse, vibrato and
; filter; its note (the step's how, vcf: bit 6 the pitch kept; else
; the note with its transpose and detune, reached in 0-15 frames, bits
; 0-3: a glide from where it is); its envelope: AD and SR written, the
; gate kept (the level goes on), or (bit 7, held) a new attack: the gate
; off now (carry set), on at the next frame with them (v_pend)
ch_go:  ldy v_ci,x
        dey
        sty vins
        lda v_cf,x
        sta vcf
        lda v_ci2,x             ; the step after it, next
        sta v_ci,x
        lda v_cn2,x
        sta v_cn,x
        lda v_cf2,x
        sta v_cf,x
        lda #0
        sta v_ci2,x
        inc v_cs,x
        stx vx
        jsr ins_zt
        ldx vx
        lda vins
        sta v_ins,x
        lda zt
        sta v_ipl,x
        lda zt+1
        sta v_iph,x
        jsr snd_set
        bit vcf
        bvs @vib                ; (the pitch kept)
        jsr note_set            ; (v_fc: where it is, a glide's start)
        lda vcf
        and #$0F
        beq @jump
        sta vgl
        jsr glide_init
        jmp @vib
@jump:  lda v_fbl,x
        sta v_fcl,x
        lda v_fbh,x
        sta v_fch,x
@vib:   jsr vib_init
        jsr filt_note
        jsr vsid                ; (filt_note: sidp the chip's)
        bit vcf
        bpl @env
        lda v_state,x           ; a new attack, while held (or a drum)
        cmp #1
        beq :+
        lda v_drum,x
        beq @env
:       lda #1
        sta v_pend,x
        lda v_wave,x
        ldy #SID_CTRL
        sta (sidp),y
        sta sh_ctrl,x
        sec
        rts
@env:   lda v_ad,x              ; the envelope goes on: its rates and
        ldy #SID_AD             ;  sustain from now
        sta (sidp),y
        lda v_sr,x
        ldy #SID_SR
        sta (sidp),y
        clc
        rts

; eng_step: voice X's instrument (zt), a frame: the wave table's row,
; the pulse sweep, the glide, the vibrato; its frequency and pulse width
; written (sidp: its registers)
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
@out:   ldy #SID_FLO
        lda v_fcl,x             ; the frequency: where it is, and the
        clc                     ;  vibrato
        adc v_vol,x
        sta (sidp),y
        sta sh_flo,x
        lda v_fch,x
        adc v_voh,x
        iny                     ; (SID_FHI)
        sta (sidp),y
        sta sh_fhi,x
        lda v_pwl,x
        iny                     ; (SID_PLO)
        sta (sidp),y
        lda v_pwh,x
        iny                     ; (SID_PHI)
        sta (sidp),y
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
        ldx vlast
@v:     lda #0
        sta v_pend,x
        sta v_dly,x
.ifdef INSTR_SLOTS
        sta v_qon,x
        sta v_qoff,x
        sta v_qo,x
.endif
.ifdef INSTR_LIVE
        lda v_state,x           ; (held: let go; the others go on)
        cmp #1
        bne @n
        jsr voice_off
        jmp @n
.endif
        lda v_state,x
        beq @n
        lda #2
        sta v_state,x
        lda #0
        sta v_drum,x
        lda v_wave,x
        sta sh_ctrl,x
        jsr vsid
        ldy #SID_CTRL
        sta (sidp),y
@n:     dex
        bpl @v
        rts

; voices_reset: all free, silent; the channels' programs 0
voices_reset:
        lda #0
        sta age
        sta age+1
        sta ncut
        sta ncut+1
        sta ldrop
        sta ldrop+1
        ldx vlast
:       sta v_state,x
        sta v_pend,x
        sta v_age,x
        sta v_age+INSTR_NV,x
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
        sta v_lay,x
        sta v_dly,x
        sta v_ci,x
        sta v_cs,x
.ifdef INSTR_SLOTS
        sta v_qon,x
        sta v_qoff,x
        sta v_qo,x
.endif
        jsr vsid
        ldy #SID_CTRL
        sta (sidp),y
.ifdef INSTR_LIVE
        jsr voice_rest          ; (free in two frames)
        lda #0
.endif
        dex
        bpl :-
        ldy nchips              ; each filter: no voice, open
        dey
:       lda #0
        sta f_route,y
        sta f_sw,y
        sta f_res,y
        sta f_mode,y
        lda #$FF
        sta f_cut,y
        sty vchip
        jsr filt_write
        ldy vchip
        dey
        bpl :-
        ; (the program goes on: MIDIPLAY its channels, KLANG rts)
