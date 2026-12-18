; TELEMETRY.IN64: the instruments of TELEMETRY.MID (tools/electro_midi.py),
;
; G minor, 108 BPM, Kraftwerk-like: an electro bass, data bleeps (an
; octave trill in the wave table), a gliding square lead (legato: slurred
; notes slide), a speaking voice (a chain: a hiss, then a vowel, a pulse
; through a resonant band-pass closing), drums with zaps.
;
; Read by MIDIPLAY in place of GM.IN64 when the piece is opened (NAME.IN64
; beside NAME.MID); open it in KLANG to hear and change the sounds.
; An instrument, 16 bytes (docs/SOUND.md): AD, SR, waveform, wave table
; row, pulse width low, high, pulse sweep, vibrato, its delay, glide,
; transpose, detune, filter, cutoff, its sweep, restart.

instruments:
; BASS: a narrow pulse, its width moving
.byte $06, $61, $40, $00, $00, $03, $20, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 0 BASS
; BLEEP: an octave trill, short
.byte $04, $00, $40, $01, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 1 BLEEP
; LEAD: a square, gliding
.byte $03, $C6, $40, $00, $00, $07, $00, $1D, $20, $05, $00, $00, $00, $00, $00, $C2   ; 2 LEAD
; VOICE: the head: a hiss (chain: VOICE VOWEL)
.byte $00, $F0, $80, $00, $00, $00, $00, $00, $00, $00, $24, $00, $00, $00, $00, $82   ; 3 VOICE
; VOICE VOWEL: a vowel
.byte $3A, $D8, $40, $00, $00, $03, $18, $1D, $06, $00, $00, $00, $AB, $40, $FF, $82   ; 4 VOICE VOWEL
; KICK: a long electro kick
.byte $08, $00, $10, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 5 KICK
.byte $04, $00, $80, $0E, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 6 CLAP
.byte $02, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 7 HAT
.byte $06, $00, $40, $12, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 8 ZAP
.byte $06, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 9 OPEN HAT

; the wave table: a waveform (0: kept; bit 0 set: the note absolute) and a
; note (signed, from the note's), a row a frame; $FF n: on at row n ($FF 0: stop)
waves:
.byte $00, $00   ; 0 (none)
.byte $40, $00   ; 1 trill: the note,
.byte $00, $0C   ; 2  an octave up,
.byte $FF, $01   ; 3  round again (25 a second)
.byte $80, $24   ; 4 kick: a frame of noise,
.byte $10, $0C   ; 5  a triangle falling slowly
.byte $00, $09   ; 6
.byte $00, $06   ; 7
.byte $00, $04   ; 8
.byte $00, $02   ; 9
.byte $00, $00   ; 10
.byte $00, $FE   ; 11
.byte $00, $FC   ; 12
.byte $FF, $00   ; 13  stop
.byte $80, $00   ; 14 clap: noise, a pulse, noise
.byte $40, $00   ; 15
.byte $80, $00   ; 16
.byte $FF, $00   ; 17  stop
.byte $40, $18   ; 18 zap: a pulse falling three octaves in 9 frames
.byte $00, $13   ; 19
.byte $00, $0E   ; 20
.byte $00, $09   ; 21
.byte $00, $04   ; 22
.byte $00, $00   ; 23
.byte $00, $FB   ; 24
.byte $00, $F6   ; 25
.byte $FF, $00   ; 26  stop

; bank 0, the program map: GM program -> instrument (the programs the piece
; uses; the others: 2)
programs:
.byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2   ; 0-15
.byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2   ; 16-31
.byte 2, 2, 2, 2, 2, 2, 2, 0, 2, 2, 2, 2, 2, 2, 2, 2   ; 32-47 (39: BASS)
.byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2   ; 48-63
.byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2   ; 64-79
.byte 2, 2, 2, 2, 2, 3, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2   ; 80-95 (80: LEAD, 85: VOICE)
.byte 2, 2, 2, 2, 2, 2, 2, 1, 2, 2, 2, 2, 2, 2, 2, 2   ; 96-111 (103: BLEEP)
.byte 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2   ; 112-127

; kit 0, channel 10: key, instrument, the note it sounds at
drums:
.byte 36, 5, 29   ; kick
.byte 39, 6, 72   ; clap
.byte 42, 7, 112   ; closed hat
.byte 46, 9, 108   ; open hat
.byte 37, 8, 72   ; zap (side stick)

; chains: an instrument, the next, after how many frames, how ($00: the
; envelope goes on, at the next one's note)
chains:
.byte 3, 4, 3, $00   ; VOICE: after 3 frames VOICE VOWEL at the note, the envelope going on
