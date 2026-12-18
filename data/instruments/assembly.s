; ASSEMBLY.IN64: the instruments of ASSEMBLY.MID (tools/electro_midi.py),
;
; C major, 128 BPM, Kraftwerk-like, cheerful and cold: an octave bass,
; a staccato toy melody, big chords as 50 Hz arpeggios, a hum through a
; resonant band-pass, clanks (noise and a pulse in turn), a hammer tom.
;
; Read by MIDIPLAY in place of GM.IN64 when the piece is opened (NAME.IN64
; beside NAME.MID); open it in KLANG to hear and change the sounds.
; An instrument, 16 bytes (docs/SOUND.md): AD, SR, waveform, wave table
; row, pulse width low, high, pulse sweep, vibrato, its delay, glide,
; transpose, detune, filter, cutoff, its sweep, restart.

instruments:
; BASS: a pulse, short
.byte $05, $41, $40, $00, $00, $05, $10, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 0 BASS
; MELODY: a 25% pulse, a toy
.byte $08, $54, $40, $00, $00, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 1 MELODY
; MELODY 2: a saw
.byte $06, $63, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 2 MELODY 2
; CHORD MAJ: a major chord on one voice
.byte $05, $A4, $40, $01, $00, $06, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 3 CHORD MAJ
; CHORD MIN: a minor chord
.byte $05, $A4, $40, $06, $00, $06, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 4 CHORD MIN
; HUM: a hum
.byte $6A, $D9, $40, $00, $00, $02, $10, $1D, $10, $00, $00, $00, $A9, $30, $01, $82   ; 5 HUM
.byte $07, $00, $10, $0B, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 6 KICK
.byte $06, $00, $80, $13, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 7 SNARE
; CLANK: metal
.byte $06, $00, $80, $17, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 8 CLANK
; HAMMER: a tom, falling
.byte $08, $00, $10, $1C, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 9 HAMMER
.byte $0A, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 10 CRASH
.byte $02, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 11 HAT

; the wave table: a waveform (0: kept; bit 0 set: the note absolute) and a
; note (signed, from the note's), a row a frame; $FF n: on at row n ($FF 0: stop)
waves:
.byte $00, $00   ; 0 (none)
.byte $40, $00   ; 1 major chord: the root,
.byte $00, $04   ; 2  the third,
.byte $00, $07   ; 3  the fifth,
.byte $00, $0C   ; 4  the octave,
.byte $FF, $01   ; 5  round again (50 a second)
.byte $40, $00   ; 6 minor chord: the root,
.byte $00, $03   ; 7  the third,
.byte $00, $07   ; 8  the fifth,
.byte $00, $0C   ; 9  the octave,
.byte $FF, $06   ; 10  round again (50 a second)
.byte $80, $24   ; 11 kick: a frame of noise three octaves up,
.byte $10, $0C   ; 12  a triangle an octave up,
.byte $00, $07   ; 13  falling
.byte $00, $03   ; 14
.byte $00, $00   ; 15
.byte $00, $FD   ; 16
.byte $00, $FA   ; 17
.byte $FF, $00   ; 18  stop
.byte $80, $00   ; 19 snare: noise,
.byte $40, $F4   ; 20  a pulse an octave down,
.byte $80, $00   ; 21  noise again
.byte $FF, $00   ; 22  stop
.byte $80, $00   ; 23 clank: noise and a pulse in turn,
.byte $40, $07   ; 24
.byte $80, $00   ; 25
.byte $40, $0E   ; 26
.byte $FF, $17   ; 27  round again (metal ringing)
.byte $10, $07   ; 28 tom: a triangle a fifth up, falling
.byte $00, $05   ; 29
.byte $00, $03   ; 30
.byte $00, $01   ; 31
.byte $00, $00   ; 32
.byte $00, $FE   ; 33
.byte $00, $FC   ; 34
.byte $FF, $00   ; 35  stop

; bank 0, the program map: GM program -> instrument (the programs the piece
; uses; the others: 1)
programs:
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 0-15
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 16-31
.byte 1, 1, 1, 1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 32-47 (38: BASS)
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 48-63
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 64-79
.byte 1, 2, 1, 1, 1, 5, 1, 1, 1, 1, 3, 1, 4, 1, 1, 1   ; 80-95 (80: MELODY, 81: MELODY 2, 85: HUM, 90: CHORD MAJ, 92: CHORD MIN)
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 96-111
.byte 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1   ; 112-127

; kit 0, channel 10: key, instrument, the note it sounds at
drums:
.byte 36, 6, 31   ; kick
.byte 38, 7, 62   ; snare
.byte 56, 8, 64   ; clank (cowbell)
.byte 45, 9, 40   ; hammer (low tom)
.byte 49, 10, 96   ; crash
.byte 42, 11, 110   ; closed hat
