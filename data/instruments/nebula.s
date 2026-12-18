; NEBULA.IN64: the instruments of NEBULA.MID (tools/electro_midi.py),
;
; D minor, 100 BPM, Jarre-like: a sequence whose sound opens from section
; to section (a narrow pulse, a wider one, a saw), a pad whose low-pass opens
; on each chord, a wind of filtered noise, a lead and its echo (the same
; sound, a lower sustain, detuned), big chords as 50 Hz arpeggios.
;
; Read by MIDIPLAY in place of GM.IN64 when the piece is opened (NAME.IN64
; beside NAME.MID); open it in KLANG to hear and change the sounds.
; An instrument, 16 bytes (docs/SOUND.md): AD, SR, waveform, wave table
; row, pulse width low, high, pulse sweep, vibrato, its delay, glide,
; transpose, detune, filter, cutoff, its sweep, restart.

instruments:
; SEQ SOFT: a 12% pulse, short, its width moving
.byte $05, $31, $40, $00, $00, $02, $20, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 0 SEQ SOFT
; SEQ MID: a 25% pulse
.byte $06, $41, $40, $00, $00, $04, $18, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 1 SEQ MID
; SEQ BRIGHT: a saw
.byte $06, $41, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 2 SEQ BRIGHT
; PAD: a saw swelling, the low-pass opening
.byte $B9, $AA, $20, $00, $00, $00, $00, $1C, $28, $00, $00, $00, $96, $18, $01, $82   ; 3 PAD
; WIND: noise, a band-pass rising
.byte $D0, $FB, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $AC, $10, $01, $82   ; 4 WIND
; WIND DOWN: noise, the band-pass falling
.byte $A0, $FB, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $AC, $F0, $FF, $82   ; 5 WIND DOWN
; LEAD: a 37% pulse, slow PWM, vibrato
.byte $2A, $B9, $40, $00, $00, $06, $06, $2C, $12, $00, $00, $00, $00, $00, $00, $82   ; 6 LEAD
; ECHO: the lead softer, detuned
.byte $2A, $79, $40, $00, $00, $06, $06, $2C, $12, $00, $00, $06, $00, $00, $00, $82   ; 7 ECHO
; CHORD MIN: a minor chord on one voice
.byte $3A, $99, $40, $01, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 8 CHORD MIN
; CHORD MAJ: a major chord
.byte $3A, $99, $40, $06, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 9 CHORD MAJ

; the wave table: a waveform (0: kept; bit 0 set: the note absolute) and a
; note (signed, from the note's), a row a frame; $FF n: on at row n ($FF 0: stop)
waves:
.byte $00, $00   ; 0 (none)
.byte $40, $00   ; 1 minor chord: the root,
.byte $00, $03   ; 2  the third,
.byte $00, $07   ; 3  the fifth,
.byte $00, $0C   ; 4  the octave,
.byte $FF, $01   ; 5  round again (50 a second)
.byte $40, $00   ; 6 major chord: the root,
.byte $00, $04   ; 7  the third,
.byte $00, $07   ; 8  the fifth,
.byte $00, $0C   ; 9  the octave,
.byte $FF, $06   ; 10  round again (50 a second)

; bank 0, the program map: GM program -> instrument (the programs the piece
; uses; the others: 6)
programs:
.byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6   ; 0-15
.byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6   ; 16-31
.byte 6, 6, 6, 6, 6, 6, 0, 1, 6, 6, 6, 6, 6, 6, 6, 6   ; 32-47 (38: SEQ SOFT, 39: SEQ MID)
.byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6   ; 48-63
.byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6   ; 64-79
.byte 6, 6, 7, 6, 6, 6, 6, 2, 6, 3, 8, 6, 9, 6, 6, 6   ; 80-95 (80: LEAD, 82: ECHO, 87: SEQ BRIGHT, 89: PAD, 90: CHORD MIN, 92: CHORD MAJ)
.byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6   ; 96-111
.byte 6, 6, 6, 6, 6, 6, 6, 6, 6, 5, 4, 6, 6, 6, 6, 6   ; 112-127 (121: WIND DOWN, 122: WIND)
