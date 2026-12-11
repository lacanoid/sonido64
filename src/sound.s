; ===========================================================================
; sound.s - SID sound effects modelled on the arcade Joust sound board
;
; The arcade sounds come from a 6808 program (joust.snd) that drives an
; 8-bit DAC. tools/sound/ runs that program in an emulator for every sound
; command and measures each 20 ms: loudness, pitch and how noisy it is.
; The table below copies those measurements onto SID settings: waveform,
; start pitch, pitch slide per frame, length, envelope, pulse width, and a
; loop period (re-sweep, optionally re-gated) for warbling or pumping
; sounds. An effect can chain to the next one (player death, spawn hum).
; Arcade lengths are 60 Hz frames, converted here to 50 Hz.
; All noise effects are pitched one octave below the arcade match (by request).
;
;   effect      arcade   heard as
;   FLAP        cmd 33   noise swelling for 0.13 s
;   SKID        cmd 38   buzzy ~770 Hz squeal, cut when the skid ends (cmd 39)
;   BUMP        cmd 6    short low noise thump
;   KILL        cmd 22   0.7 s noise crash falling in pitch (pterodactyl;
;                        the end of DIE)
;   POP         -        0.1 s low noise thump falling (enemy unseated, v81:
;                        the crash was too long)
;   EGG         cmd 3    chirp rising 280 -> 710 Hz (egg collected)
;   DIE         cmd 22 x5  crash restarted 4 times (player unseated)
;   SPAWN       cmd 18 + 20  rising chirps 150 -> 1700 Hz every 0.14 s (the
;                            tonal part of cmd 18), then a soft low hum
;                            until moving; the arcade noise left out
;   HATCH       cmd 2    pumping noise, 1.1 s (egg cracks)
;   ESPAWN      cmd 7    low warble 130-215 Hz, 1.5 s (enemy materialises)
;   CLANG       cmd 8    1055 -> 926 Hz sweeps every 0.2 s (dead heat)
;   STEP1/2     cmd 34/35  footstep clicks, alternating
;   KNIGHT      cmd 12   short noise (hatched knight stands up)
;   TROLL       cmd 9    pulsing ~170 Hz growl, 0.37 s (the hand takes hold)
;   SCREECH     cmd 36 + 37  pterodactyl: ~360 -> 230 Hz, then 300 -> 180 Hz
;   XLIFE       cmd 11   rising sweeps 200 -> 1100 Hz, 7 a second, fading
;                        over 1.25 s (extra life)
; ===========================================================================

; ---------------------------------------------------------------------------
; Sonido64: copied from reference/joust64/sound.s. Changes with no change
; in behaviour for the JOUST64 table: the line below brings in what the
; driver needs from outside (sound_env.inc); the built-in fx_tab at the end
; is left out (fx_tab is the editor's working table, main.s); and sfx_load
; computes id * 12 in 16 bits, so effects 86-255 work too.
;
; Two extensions (Sonido64 V0.12; JOUST64 does not have them yet):
; - Voice -1 ($FF; any negative value) is "any voice": the third voice if
;   it is free, else the second, else the first, else the third anyway.
;   (Positive numbers stay free for more voices, e.g. 8 SIDs.)
; - A chain to an effect on another voice (or on any voice) starts it at
;   once, beside this one; a chain on the same voice waits for the end, as
;   before. At most three effects start together (no endless loop).
;   (The JOUST64 table's chains all stay on one voice: no change there.)
; ---------------------------------------------------------------------------

; SND_SMALL (xdos64's, for the interface's sounds): smaller, as it needs
; no more: no NTSC pitch scaling (a note 4 % sharp there), one table (no
; ideas: tab_lo/tab_hi one byte each, no sl_tab, sv_tab), chains on the
; same voice only (none started at once on another), no sv_id. Sonido64
; keeps all of it, the JOUST64 driver as it was.

; Where it goes: Sonido64's segments, or (SND_CORE) all in one segment,
; with the environment given by the includer: xdos64's under the KERNAL
; (ULTLIB), or with SND_IN_CODE the program's CODE (BALLS).
.ifdef SND_CORE
.ifdef SND_IN_CODE
.define SND_SEG "CODE"
.else
.define SND_SEG "ULTLIB"
.endif
.define SND_CODE   SND_SEG
.define SND_CODE2  SND_SEG
.define SND_RODATA SND_SEG
.else
        .include "sound_env.inc"
.define SND_CODE   "CODE"
.define SND_CODE2  "CODE2"
.define SND_RODATA "RODATA"
.endif

        .segment SND_CODE

sfx_x       = $1E
sfx_y       = $1F

sound_init:
        lda #0
        ldx #$17
@l:     sta SID,x
        dex
        bpl @l
        ldx #2
@v:     sta sv_dur,x
        sta sv_start,x
        dex
        bpl @v
        lda #$0F
        sta SIGVOL
        rts

; A = effect id; keeps X and Y. sfx_idea: A = an idea (Sonido64: from
; the ideas table, its chain within the ideas)
sfx_play:
        stx sfx_x
.ifndef SND_SMALL
        ldx #0
        beq sp_go
sfx_idea:
        stx sfx_x
        ldx #1
sp_go:
.endif
        sty sfx_y
        php
        sei                         ; the IRQ chains effects with sfx_load too
.ifndef SND_SMALL
        stx sl_tab
.endif
        jsr sfx_load
        plp
        ldx sfx_x
        ldy sfx_y
        rts

; A = voice: let it fade out now (keeps X, Y)
sfx_stop:
        stx sfx_x
        tax
        php
        sei
        lda #1
        sta sv_dur,x
        lda #$FF
        sta sv_next,x
        plp
        ldx sfx_x
        rts

sound_update:
        jmp snd_frame

        .segment SND_CODE2

; A = effect id: set up its voice (uses X, Y). The table is over 256 bytes
; (v82: 23 effects of 12), so the row is copied out through a 16-bit address
; (effect 22 was read from the wrong place in v81)
sfx_load:
.ifndef SND_SMALL
        ldx #3                      ; at most three effects start together
        stx sl_left
.endif
sl_one: sta tmp_sid
        jsr fx_addr
        ldy #11
fx_rd:  lda fx_tab,y                ; (address set by fx_addr)
        sta fx_row,y
        dey
        bpl fx_rd
        ldy #0
        ldx fx_row                  ; voice
        bpl :+
        jsr any_voice               ; negative: any voice
:
.ifndef SND_SMALL
        lda sl_tab
        sta sv_tab,x
        lda tmp_sid
        sta sv_id,x
.endif
        lda fx_row+1,y
        sta sv_wave,x
        lda fx_row+2,y
        sta sv_flo,x
        sta sv_plo,x                ; the start pitch, for the loop
        lda fx_row+3,y
        sta sv_fhi,x
        sta sv_phi,x
        lda fx_row+4,y
        sta sv_slo,x
        lda fx_row+5,y
        sta sv_shi,x
        lda fx_row+6,y
        sta sv_dur,x
        lda fx_row+7,y
        sta sv_ad,x
        lda fx_row+8,y
        sta sv_sr,x
        lda fx_row+9,y
        sta sv_pw,x
        lda fx_row+10,y
        sta sv_loop,x
        and #$7F
        sta sv_lcnt,x
        lda fx_row+11,y
        sta sv_next,x
        lda #0
        sta sv_idle,x
        lda #1
        sta sv_start,x
.ifndef SND_SMALL
        lda sv_next,x               ; a chain to another voice: start it now
        cmp #$FF
        beq sl_done
        dec sl_left
        beq sl_done
        stx sl_x
        sta tmp_sid
        jsr fx_addr                 ; its voice
        ldy #0
fx_pk:  lda fx_tab                  ; (address set by fx_addr)
        bmi @now                    ; any voice: now
        cmp sl_x
        beq sl_done                      ; the same voice: at the end, as before
@now:   ldx sl_x
        lda #$FF                    ; (not again at the end)
        sta sv_next,x
        lda tmp_sid
        jmp sl_one
.endif
sl_done:     rts

; fx_addr: tmp_sid = effect id -> the address of its row in fx_rd and
; fx_pk (id * 12 in 16 bits; the JOUST64 version was right up to id 85)
fx_addr:
        lda #0
        sta fx_rd+2
        lda tmp_sid
        asl a                       ; id * 3
        rol fx_rd+2                 ; (carry clear after this)
        adc tmp_sid
        sta fx_rd+1
        lda fx_rd+2
        adc #0
        asl fx_rd+1                 ; * 4, 16 bits
        rol a
        asl fx_rd+1
        rol a
        sta fx_rd+2
.ifdef SND_SMALL
        lda fx_rd+1                 ; the one table
        clc
        adc tab_lo
        sta fx_rd+1
        lda fx_rd+2
        adc tab_hi
        sta fx_rd+2
        rts

tab_lo: .byte <fx_tab
tab_hi: .byte >fx_tab
.else
        ldy sl_tab                  ; Sonido64: effects or ideas
        lda fx_rd+1
        clc
        adc tab_lo,y
        sta fx_rd+1
        sta fx_pk+1
        lda fx_rd+2
        adc tab_hi,y
        sta fx_rd+2
        sta fx_pk+2
        rts

tab_lo: .byte <fx_tab, <idea_tab
tab_hi: .byte >fx_tab, >idea_tab
.endif

; any_voice: X = a free voice: the third, second or first; none: the third
any_voice:
        ldx #2
:       lda sv_dur,x
        beq @r
        dex
        bpl :-
        ldx #2
@r:     rts

; once per video frame (IRQ)
snd_frame:
        ldx #2
@lp:    ldy voice_off,x
        lda sv_start,x
        beq @run
        lda #0
        sta sv_start,x
        lda sv_wave,x
        sta SID+4,y                 ; gate off first so the envelope restarts
        lda sv_ad,x
        sta SID+5,y
        lda sv_sr,x
        sta SID+6,y
        jsr sid_pitch
        lda #0
        sta SID+2,y
        lda sv_pw,x
        sta SID+3,y
        lda sv_wave,x
        ora #1
        sta SID+4,y
        jmp @nxt
@run:   lda sv_dur,x
        bne @busy
; once the release has died away, zero the voice's ADSR. The envelope's
; rate counter then runs at the fastest rate, and the next gate-on starts
; at once (otherwise the SID ADSR delay can hold it back up to 33 ms).
        lda sv_idle,x
        beq @nx1
        dec sv_idle,x
        bne @nx1
        lda #0
        sta SID+5,y
        sta SID+6,y
@nx1:   jmp @nxt
@busy:
        dec sv_dur,x
        bne @slide
        lda sv_wave,x
        sta SID+4,y                 ; gate off -> release
        lda #12
        sta sv_idle,x
        lda sv_next,x               ; chained effect
        cmp #$FF
        beq @nx1
        stx tmp_sv
.ifndef SND_SMALL
        pha
        lda sv_tab,x                ; from the same table
        sta sl_tab
        pla
.endif
        jsr sfx_load
        ldx tmp_sv
        jmp @nxt
@slide: lda sv_flo,x
        clc
        adc sv_slo,x
        sta sv_flo,x
        lda sv_fhi,x
        adc sv_shi,x
        sta sv_fhi,x
        jsr sid_pitch
        lda sv_loop,x               ; loop: back to the start pitch
        beq @nxt
        dec sv_lcnt,x
        bne @nxt
        and #$7F
        sta sv_lcnt,x
        lda sv_plo,x                ; back to the start pitch
        sta sv_flo,x
        lda sv_phi,x
        sta sv_fhi,x
        jsr sid_pitch
        lda sv_loop,x
        bpl @nxt
        lda sv_wave,x               ; re-gate: the envelope starts again
        sta SID+4,y
        ora #1
        sta SID+4,y
@nxt:   dex
        bmi @end
        jmp @lp
@end:   rts

; voice X's pitch (sv_flo/sv_fhi, PAL values) into its SID registers at
; offset Y. An NTSC SID runs 3.8 % faster (1.023 against 0.985 MHz), so
; there the value is scaled by 1 - 1/32 - 1/128 (0.961) to sound the same.
sid_pitch:
.ifndef SND_SMALL
        lda ntsc
        bne @n
.endif
        lda sv_flo,x
        sta SID+0,y
        lda sv_fhi,x
        sta SID+1,y
        rts
.ifndef SND_SMALL
@n:     lda sv_fhi,x                ; f/32
        sta sp_hi
        lda sv_flo,x
        lsr sp_hi
        ror a
        lsr sp_hi
        ror a
        lsr sp_hi
        ror a
        lsr sp_hi
        ror a
        lsr sp_hi
        ror a
        sta sp_lo
        lda sp_hi                   ; + f/128 = f/32 + (f/32)/4
        sta sp_h2
        lda sp_lo
        lsr sp_h2
        ror a
        lsr sp_h2
        ror a
        clc
        adc sp_lo
        sta sp_lo
        lda sp_h2
        adc sp_hi
        sta sp_hi
        lda sv_flo,x                ; f - that
        sec
        sbc sp_lo
        sta SID+0,y
        lda sv_fhi,x
        sbc sp_hi
        sta SID+1,y
        rts
.endif

        .segment SND_RODATA

voice_off:
        .byte 0, 7, 14

        .segment SND_CODE2
fx_row:     .res 12         ; the effect being set up
sv_plo:     .res 3          ; each voice's start pitch (the loop goes back)
sv_phi:     .res 3

; (fx_tab: the table being edited, defined in main.s)
