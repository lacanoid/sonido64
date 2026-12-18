; AURORA.IN64: the instruments of AURORA.MID (tools/electro_midi.py),
;
; E minor, 116 BPM, Jarre-like with a rhythm box: a plucked sequence, a
; chained lead (a breath and a saw, going on as a pulse with vibrato), its
; echo, bells, a pulse pad through a low-pass that opens, big chords.
;
; Read by MIDIPLAY in place of GM.IN64 when the piece is opened (NAME.IN64
; beside NAME.MID); open it in KLANG to hear and change the sounds.
; An instrument, 16 bytes (docs/SOUND.md): AD, SR, waveform, wave table
; row, pulse width low, high, pulse sweep, vibrato, its delay, glide,
; transpose, detune, filter, cutoff, its sweep, restart.

instruments:
; SEQ PLUCK: a saw with a click of noise
.byte $06, $31, $20, $0B, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 0 SEQ PLUCK
; SEQ DARK: a 19% pulse
.byte $06, $31, $40, $00, $00, $03, $10, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 1 SEQ DARK
; PAD: a pulse, PWM, the low-pass opening
.byte $BA, $BA, $40, $00, $00, $04, $0C, $1B, $30, $00, $00, $00, $95, $20, $01, $82   ; 2 PAD
; LEAD: the head: a breath and a saw (chain: LEAD BODY)
.byte $09, $C9, $20, $0E, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 3 LEAD
; LEAD BODY: a 31% pulse, vibrato
.byte $0A, $B9, $40, $00, $00, $05, $08, $2D, $10, $00, $00, $00, $00, $00, $00, $82   ; 4 LEAD BODY
; ECHO: the body softer, detuned
.byte $0A, $89, $40, $00, $00, $05, $08, $2D, $10, $00, $00, $05, $00, $00, $00, $82   ; 5 ECHO
; BELL: a triangle ringing
.byte $0A, $0A, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 6 BELL
; CHORD MIN: a minor chord on one voice
.byte $28, $A9, $40, $01, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 7 CHORD MIN
; CHORD MAJ: a major chord
.byte $28, $A9, $40, $06, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 8 CHORD MAJ
; LEAD 2: a saw, brighter
.byte $09, $B9, $20, $00, $00, $00, $00, $2D, $10, $00, $00, $00, $00, $00, $00, $82   ; 9 LEAD 2
.byte $07, $00, $10, $12, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 10 KICK
; BOX SNARE: a rhythm box's, soft
.byte $05, $00, $80, $1A, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 11 BOX SNARE
.byte $02, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 12 HAT
.byte $06, $00, $40, $1E, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 13 ZAP
.byte $03, $00, $40, $00, $00, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 14 CLAVE
.byte $06, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 15 OPEN HAT
.byte $0A, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 16 CRASH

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
.byte $80, $18   ; 11 pluck: a frame of noise two octaves up,
.byte $20, $00   ; 12  the saw
.byte $FF, $00   ; 13  stop
.byte $80, $24   ; 14 breath: noise three octaves up,
.byte $80, $18   ; 15  two,
.byte $20, $00   ; 16  the saw
.byte $FF, $00   ; 17  stop
.byte $80, $24   ; 18 kick: a frame of noise three octaves up,
.byte $10, $0C   ; 19  a triangle an octave up,
.byte $00, $07   ; 20  falling
.byte $00, $03   ; 21
.byte $00, $00   ; 22
.byte $00, $FD   ; 23
.byte $00, $FA   ; 24
.byte $FF, $00   ; 25  stop
.byte $80, $00   ; 26 snare: noise,
.byte $40, $F4   ; 27  a pulse an octave down,
.byte $80, $00   ; 28  noise again
.byte $FF, $00   ; 29  stop
.byte $40, $18   ; 30 zap: a pulse falling three octaves in 9 frames
.byte $00, $13   ; 31
.byte $00, $0E   ; 32
.byte $00, $09   ; 33
.byte $00, $04   ; 34
.byte $00, $00   ; 35
.byte $00, $FB   ; 36
.byte $00, $F6   ; 37
.byte $FF, $00   ; 38  stop

; bank 0, the program map: GM program -> instrument (the programs the piece
; uses; the others: 3)
programs:
.byte 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3   ; 0-15
.byte 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3   ; 16-31
.byte 3, 3, 3, 3, 3, 3, 0, 1, 3, 3, 3, 3, 3, 3, 3, 3   ; 32-47 (38: SEQ PLUCK, 39: SEQ DARK)
.byte 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3   ; 48-63
.byte 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3   ; 64-79
.byte 9, 3, 5, 3, 3, 3, 3, 3, 3, 2, 7, 3, 8, 3, 3, 3   ; 80-95 (80: LEAD 2, 81: LEAD, 82: ECHO, 89: PAD, 90: CHORD MIN, 92: CHORD MAJ)
.byte 3, 3, 6, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3   ; 96-111 (98: BELL)
.byte 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3   ; 112-127

; kit 0, channel 10: key, instrument, the note it sounds at
drums:
.byte 36, 10, 31   ; kick
.byte 38, 11, 60   ; snare
.byte 39, 11, 64   ; clap: the snare higher
.byte 42, 12, 110   ; closed hat
.byte 46, 15, 108   ; open hat
.byte 37, 13, 72   ; zap (side stick)
.byte 56, 14, 84   ; clave (cowbell)
.byte 49, 16, 96   ; crash

; chains: an instrument, the next, after how many frames, how ($00: the
; envelope goes on, at the next one's note)
chains:
.byte 3, 4, 6, $00   ; LEAD: after 6 frames LEAD BODY, the envelope going on
