; SIGNALBOX.IN64: the instruments of SIGNALBOX.MID (tools/electro_midi.py),
;
; A minor, 124 BPM, Kraftwerk-like: a square bass, a clean square lead
; (no vibrato), a vocoder-like hum (a narrow pulse, slow PWM, through a
; resonant band-pass opening a little on each note), plings, drums.
;
; Read by MIDIPLAY in place of GM.IN64 when the piece is opened (NAME.IN64
; beside NAME.MID); open it in KLANG to hear and change the sounds.
; An instrument, 16 bytes (docs/SOUND.md): AD, SR, waveform, wave table
; row, pulse width low, high, pulse sweep, vibrato, its delay, glide,
; transpose, detune, filter, cutoff, its sweep, restart.

instruments:
; BASS: a square, short
.byte $06, $51, $40, $00, $00, $06, $08, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 0 BASS
; LEAD: a clean square
.byte $02, $C6, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 1 LEAD
; LEAD 2: a 25% pulse
.byte $02, $C6, $40, $00, $00, $04, $04, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 2 LEAD 2
; VOCODER: a hum
.byte $5A, $D8, $40, $00, $00, $03, $14, $1D, $08, $00, $00, $00, $AB, $38, $01, $82   ; 3 VOCODER
; PLING: a triangle, a short pling
.byte $04, $00, $10, $01, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 4 PLING
.byte $07, $00, $10, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 5 KICK
.byte $06, $00, $80, $0C, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 6 SNARE
.byte $02, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 7 HAT
.byte $07, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 8 OPEN HAT
; TOM: an electronic tom, falling
.byte $08, $00, $10, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 9 TOM
.byte $0A, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 10 CRASH

; the wave table: a waveform (0: kept; bit 0 set: the note absolute) and a
; note (signed, from the note's), a row a frame; $FF n: on at row n ($FF 0: stop)
waves:
.byte $00, $00   ; 0 (none)
.byte $10, $0C   ; 1 pling: a frame an octave up,
.byte $10, $00   ; 2  then the note
.byte $FF, $00   ; 3  stop
.byte $80, $24   ; 4 kick: a frame of noise three octaves up,
.byte $10, $0C   ; 5  a triangle an octave up,
.byte $00, $07   ; 6  falling
.byte $00, $03   ; 7
.byte $00, $00   ; 8
.byte $00, $FD   ; 9
.byte $00, $FA   ; 10
.byte $FF, $00   ; 11  stop
.byte $80, $00   ; 12 snare: noise,
.byte $40, $F4   ; 13  a pulse an octave down,
.byte $80, $00   ; 14  noise again
.byte $FF, $00   ; 15  stop
.byte $10, $07   ; 16 tom: a triangle a fifth up, falling
.byte $00, $05   ; 17
.byte $00, $03   ; 18
.byte $00, $01   ; 19
.byte $00, $00   ; 20
.byte $00, $FE   ; 21
.byte $00, $FC   ; 22
.byte $FF, $00   ; 23  stop

; bank 0, the program map: GM program -> instrument (the programs the piece
; uses; the others: 1)
programs:
.byte 1, 1, 1, 1, 1, 1, 1, 1, 4, 1, 1, 1, 1, 1, 1, 1   ; 0-15 (8: PLING)
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 16-31
.byte 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 32-47 (38: BASS)
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 48-63
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 64-79
.byte 1, 2, 1, 1, 1, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 80-95 (80: LEAD, 81: LEAD 2, 85: VOCODER)
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 96-111
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 112-127

; kit 0, channel 10: key, instrument, the note it sounds at
drums:
.byte 36, 5, 31   ; kick
.byte 38, 6, 60   ; snare
.byte 42, 7, 110   ; closed hat
.byte 46, 8, 108   ; open hat
.byte 45, 9, 43   ; low tom
.byte 48, 9, 48   ; mid tom
.byte 50, 9, 53   ; high tom
.byte 49, 10, 96   ; crash
