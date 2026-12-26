; GM: a General MIDI set for MIDIPLAY (docs/SOUND.md, Instrument libraries):
; an instrument for each of GM's 128 programs (bank 0), the drums of
; channel 10 (kit 0, the standard kit), and as examples of banks a few
; variations in bank 8 (as Roland's GS numbers them: among them the
; layered "fat" sounds and the chained ones) and a TR-808 kit (program 25
; on channel 10, as GS). tools/instruments.py makes
; build/gm.in64 from it (GM.IN64 on the disk).
;
; An instrument, 16 bytes: AD, SR, waveform (the SID's control bits
; without the gate: $10 triangle, $20 sawtooth, $40 pulse, $80 noise),
; wave table row (0: none), pulse width low, high (12 bits), pulse sweep,
; vibrato (depth, speed), its delay, glide, transpose (signed semitones),
; detune (signed frequency steps), filter, cutoff, its sweep, restart
; ($82: two frames of hard restart, the test bit: the SID's envelope needs up to 33 ms to let go, more than one frame). MIDIPLAY plays them all
; since 0.03 (docs/SOUND.md): vibrato on the strings, winds, voices and
; leads (depth 2-3, speed 13: a 12-frame cycle), pulse sweeps on some leads
; and pads, a filter sweep on the synth basses, the kick a click of noise then falling, the toms falling. The comment: the number and the name
; (1-16 letters).

instruments:
.byte $09, $48, $40, $00, $00, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 0 GRAND PIANO
.byte $08, $58, $40, $00, $00, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 1 BRIGHT PIANO
.byte $09, $68, $40, $00, $00, $06, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 2 ELECTRIC GRAND
.byte $09, $48, $40, $00, $00, $04, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $82   ; 3 HONKY-TONK
.byte $0A, $5A, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 4 ELECTRIC PIANO 1
.byte $08, $48, $40, $00, $00, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 5 ELECTRIC PIANO 2
.byte $07, $07, $40, $00, $80, $01, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 6 HARPSICHORD
.byte $06, $36, $40, $00, $00, $01, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 7 CLAVINET
.byte $09, $09, $10, $00, $00, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 8 CELESTA
.byte $08, $08, $10, $00, $00, $00, $00, $00, $00, $00, $18, $00, $00, $00, $00, $82   ; 9 GLOCKENSPIEL
.byte $08, $08, $10, $00, $00, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 10 MUSIC BOX
.byte $0A, $4A, $10, $00, $00, $00, $00, $2D, $14, $00, $00, $00, $00, $00, $00, $82   ; 11 VIBRAPHONE
.byte $06, $06, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 12 MARIMBA
.byte $05, $05, $10, $00, $00, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 13 XYLOPHONE
.byte $0B, $0B, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 14 TUBULAR BELLS
.byte $07, $27, $40, $00, $00, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 15 DULCIMER
.byte $00, $F3, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 16 DRAWBAR ORGAN
.byte $03, $A3, $40, $00, $00, $07, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 17 PERCUSSIVE ORGAN
.byte $00, $F2, $40, $00, $00, $06, $00, $2D, $0A, $00, $00, $00, $00, $00, $00, $82   ; 18 ROCK ORGAN
.byte $33, $F6, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 19 CHURCH ORGAN
.byte $22, $E4, $40, $00, $00, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 20 REED ORGAN
.byte $33, $D4, $40, $00, $80, $02, $00, $2D, $0F, $00, $00, $00, $00, $00, $00, $82   ; 21 ACCORDION
.byte $22, $C4, $40, $00, $00, $02, $00, $3D, $0F, $00, $00, $00, $00, $00, $00, $82   ; 22 HARMONICA
.byte $22, $D4, $40, $00, $00, $03, $00, $2D, $0F, $00, $00, $00, $00, $00, $00, $82   ; 23 BANDONEON
.byte $08, $28, $40, $00, $00, $06, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 24 NYLON GUITAR
.byte $08, $28, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 25 STEEL GUITAR
.byte $09, $39, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 26 JAZZ GUITAR
.byte $09, $49, $40, $00, $00, $05, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 27 CLEAN GUITAR
.byte $04, $04, $40, $00, $00, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 28 MUTED GUITAR
.byte $03, $B6, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $00, $00, $00, $00, $82   ; 29 OVERDRIVE GUITAR
.byte $02, $C6, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $04, $00, $00, $00, $82   ; 30 DISTORTED GUITAR
.byte $06, $06, $10, $00, $00, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 31 HARMONICS GUITAR
.byte $06, $56, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 32 ACOUSTIC BASS
.byte $06, $86, $40, $00, $00, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 33 FINGERED BASS
.byte $05, $76, $40, $00, $00, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 34 PICKED BASS
.byte $14, $A6, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 35 FRETLESS BASS
.byte $04, $56, $40, $00, $00, $01, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 36 SLAP BASS 1
.byte $04, $56, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 37 SLAP BASS 2
.byte $03, $96, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $9A, $50, $FE, $82   ; 38 SYNTH BASS 1
.byte $03, $A6, $40, $00, $00, $03, $00, $00, $00, $00, $00, $00, $9A, $40, $FD, $82   ; 39 SYNTH BASS 2
.byte $55, $B8, $20, $00, $00, $00, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 40 VIOLIN
.byte $66, $B8, $20, $00, $00, $00, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 41 VIOLA
.byte $66, $A8, $20, $00, $00, $00, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 42 CELLO
.byte $66, $A8, $20, $00, $00, $00, $00, $2D, $14, $00, $00, $00, $00, $00, $00, $82   ; 43 CONTRABASS
.byte $66, $A8, $20, $00, $00, $00, $00, $5D, $00, $00, $00, $00, $00, $00, $00, $82   ; 44 TREMOLO STRINGS
.byte $05, $05, $40, $00, $00, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 45 PIZZICATO
.byte $09, $29, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 46 ORCHESTRAL HARP
.byte $07, $07, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 47 TIMPANI
.byte $88, $C9, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $00, $00, $00, $00, $82   ; 48 STRING SECTION 1
.byte $99, $C9, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $06, $00, $00, $00, $82   ; 49 STRING SECTION 2
.byte $77, $CA, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 50 SYNTH STRINGS 1
.byte $88, $CA, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 51 SYNTH STRINGS 2
.byte $88, $D9, $10, $00, $00, $00, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 52 CHOIR AAHS
.byte $77, $C8, $10, $00, $00, $00, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 53 VOICE OOHS
.byte $66, $C8, $40, $00, $00, $06, $08, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 54 SYNTH VOICE
.byte $00, $08, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 55 ORCHESTRA HIT
.byte $45, $A6, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $00, $00, $00, $00, $82   ; 56 TRUMPET
.byte $55, $A6, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $00, $00, $00, $00, $82   ; 57 TROMBONE
.byte $55, $96, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 58 TUBA
.byte $44, $96, $40, $00, $00, $02, $00, $2D, $19, $00, $00, $00, $00, $00, $00, $82   ; 59 MUTED TRUMPET
.byte $66, $B7, $40, $00, $00, $06, $00, $2D, $19, $00, $00, $00, $00, $00, $00, $82   ; 60 FRENCH HORN
.byte $55, $B7, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 61 BRASS SECTION
.byte $35, $A6, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 62 SYNTH BRASS 1
.byte $45, $A6, $40, $00, $00, $05, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 63 SYNTH BRASS 2
.byte $44, $C6, $40, $00, $00, $03, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 64 SOPRANO SAX
.byte $44, $C6, $40, $00, $80, $03, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 65 ALTO SAX
.byte $44, $C6, $40, $00, $00, $04, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 66 TENOR SAX
.byte $44, $C6, $40, $00, $00, $05, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 67 BARITONE SAX
.byte $33, $C5, $40, $00, $80, $01, $00, $2D, $14, $00, $00, $00, $00, $00, $00, $82   ; 68 OBOE
.byte $33, $C5, $40, $00, $20, $02, $00, $2D, $14, $00, $00, $00, $00, $00, $00, $82   ; 69 ENGLISH HORN
.byte $33, $C5, $40, $00, $80, $02, $00, $2D, $14, $00, $00, $00, $00, $00, $00, $82   ; 70 BASSOON
.byte $33, $C5, $40, $00, $00, $08, $00, $2D, $14, $00, $00, $00, $00, $00, $00, $82   ; 71 CLARINET
.byte $33, $C5, $10, $00, $00, $00, $00, $3D, $0F, $00, $0C, $00, $00, $00, $00, $82   ; 72 PICCOLO
.byte $44, $C6, $10, $00, $00, $00, $00, $3D, $0F, $00, $00, $00, $00, $00, $00, $82   ; 73 FLUTE
.byte $33, $C5, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 74 RECORDER
.byte $55, $B6, $10, $00, $00, $00, $00, $2D, $14, $00, $00, $00, $00, $00, $00, $82   ; 75 PAN FLUTE
.byte $66, $B6, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 76 BLOWN BOTTLE
.byte $55, $A6, $10, $00, $00, $00, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 77 SHAKUHACHI
.byte $22, $D4, $10, $00, $00, $00, $00, $3D, $0A, $00, $0C, $00, $00, $00, $00, $82   ; 78 WHISTLE
.byte $33, $C5, $10, $00, $00, $00, $00, $2D, $14, $00, $00, $00, $00, $00, $00, $82   ; 79 OCARINA
.byte $00, $E4, $40, $00, $00, $08, $18, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 80 SQUARE LEAD
.byte $00, $E4, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 81 SAWTOOTH LEAD
.byte $11, $D5, $40, $00, $00, $06, $10, $3D, $0F, $00, $00, $00, $00, $00, $00, $82   ; 82 CALLIOPE
.byte $03, $D5, $40, $00, $00, $04, $10, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 83 CHIFF LEAD
.byte $02, $C5, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $00, $00, $00, $00, $82   ; 84 CHARANG LEAD
.byte $33, $D6, $10, $00, $00, $00, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 85 VOICE LEAD
.byte $01, $D5, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 86 FIFTHS LEAD
.byte $01, $D5, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 87 BASS + LEAD
.byte $A9, $CA, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 88 NEW AGE PAD
.byte $B9, $DB, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 89 WARM PAD
.byte $55, $B9, $20, $00, $00, $00, $00, $00, $00, $00, $00, $04, $00, $00, $00, $82   ; 90 POLYSYNTH PAD
.byte $AA, $DB, $10, $00, $00, $00, $00, $3D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 91 CHOIR PAD
.byte $BA, $CB, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 92 BOWED PAD
.byte $99, $CA, $40, $00, $00, $02, $0C, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 93 METALLIC PAD
.byte $BB, $DB, $10, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 94 HALO PAD
.byte $AB, $CB, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 95 SWEEP PAD
.byte $0B, $5B, $10, $00, $00, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 96 FX RAIN
.byte $99, $BA, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 97 FX SOUNDTRACK
.byte $09, $49, $10, $00, $00, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 98 FX CRYSTAL
.byte $5A, $9A, $40, $00, $00, $06, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 99 FX ATMOSPHERE
.byte $5A, $AA, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 100 FX BRIGHTNESS
.byte $AA, $AA, $40, $00, $00, $01, $00, $5D, $00, $00, $00, $00, $00, $00, $00, $82   ; 101 FX GOBLINS
.byte $5A, $7A, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 102 FX ECHOES
.byte $8A, $8A, $40, $00, $00, $03, $00, $6D, $00, $00, $00, $00, $00, $00, $00, $82   ; 103 FX SCI-FI
.byte $09, $29, $40, $00, $00, $01, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 104 SITAR
.byte $06, $06, $40, $00, $00, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 105 BANJO
.byte $06, $06, $40, $00, $80, $01, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 106 SHAMISEN
.byte $08, $28, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 107 KOTO
.byte $07, $07, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 108 KALIMBA
.byte $22, $F4, $40, $00, $00, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 109 BAGPIPE
.byte $44, $B6, $20, $00, $00, $00, $00, $3D, $0F, $00, $00, $00, $00, $00, $00, $82   ; 110 FIDDLE
.byte $33, $C5, $40, $00, $00, $02, $00, $3D, $0F, $00, $00, $00, $00, $00, $00, $82   ; 111 SHANAI
.byte $08, $08, $10, $00, $00, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 112 TINKLE BELL
.byte $05, $05, $40, $00, $00, $04, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 113 AGOGO
.byte $08, $28, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 114 STEEL DRUMS
.byte $02, $02, $40, $00, $00, $08, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 115 WOODBLOCK
.byte $07, $07, $10, $00, $00, $00, $00, $00, $00, $00, $F4, $00, $00, $00, $00, $82   ; 116 TAIKO DRUM
.byte $06, $06, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 117 MELODIC TOM
.byte $05, $05, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 118 SYNTH DRUM
.byte $A0, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 119 REVERSE CYMBAL
; 120-127: GM's sound effects
.byte $02, $00, $80, $00, $00, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 120 GUITAR FRETS
.byte $46, $85, $80, $00, $00, $00, $00, $00, $00, $00, $18, $00, $00, $00, $00, $82   ; 121 BREATH NOISE
.byte $AB, $8C, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 122 SEASHORE
.byte $04, $64, $10, $00, $00, $00, $00, $5D, $00, $00, $18, $00, $00, $00, $00, $82   ; 123 BIRD TWEET
.byte $00, $F2, $40, $00, $00, $08, $00, $2D, $00, $00, $18, $00, $00, $00, $00, $82   ; 124 TELEPHONE RING
.byte $00, $F4, $80, $00, $00, $00, $00, $4D, $00, $00, $E8, $00, $00, $00, $00, $82   ; 125 HELICOPTER
.byte $6A, $AA, $80, $00, $00, $00, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 126 APPLAUSE
.byte $00, $09, $80, $00, $00, $00, $00, $00, $00, $00, $F4, $00, $00, $00, $00, $82   ; 127 GUNSHOT
; 128-143 (bank I): the drums (the kits); from 136 the TR-808's (kit 25);
; 142-143 bank 8's bells, chained (143 only reached by the chain)
.byte $06, $00, $10, $0B, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 128 KICK
.byte $06, $00, $80, $01, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 129 SNARE
.byte $03, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 130 RIM, CLAP
.byte $07, $00, $10, $08, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 131 TOM
.byte $02, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 132 CLOSED HAT
.byte $08, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 133 OPEN HAT
.byte $0A, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 134 CRASH
.byte $09, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 135 RIDE
.byte $0A, $00, $10, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 136 808 KICK
.byte $07, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 137 808 SNARE
.byte $01, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 138 808 HAT
.byte $05, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 139 808 OPEN HAT
.byte $04, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 140 808 CLAP
.byte $06, $00, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 141 808 COWBELL
.byte $06, $06, $40, $00, $00, $02, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 142 CHAIN BELLS
.byte $0B, $0B, $10, $00, $00, $00, $00, $1F, $00, $00, $0C, $00, $00, $00, $00, $82   ; 143 CHAIN SHIMMER
; 144-159 (bank J), bank 8: the "fat" sounds, each a copy of a bank 0 sound
; with layers (below), so a note takes 2 or 3 voices; from 156 variations
.byte $09, $48, $40, $00, $00, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 144 FAT PIANO
.byte $0A, $5A, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 145 FAT E-PIANO 2
.byte $00, $E4, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 146 FAT SAW LEAD
.byte $00, $E4, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 147 FAT SAW FIFTH
.byte $00, $E4, $40, $00, $00, $08, $18, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 148 FAT SQUARE LEAD
.byte $04, $96, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 149 FAT SUB BASS
.byte $99, $C9, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $06, $00, $00, $00, $82   ; 150 FAT STRINGS
.byte $35, $A6, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 151 FAT BRASS
.byte $00, $F2, $40, $00, $00, $06, $00, $2D, $0A, $00, $00, $00, $00, $00, $00, $82   ; 152 FAT ORGAN
.byte $88, $D9, $10, $00, $00, $00, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 153 FAT CHOIR
.byte $B9, $DB, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 154 FAT PAD
.byte $55, $B9, $20, $00, $00, $00, $00, $00, $00, $00, $00, $04, $00, $00, $00, $82   ; 155 FAT POLYSYNTH
.byte $00, $F3, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 156 ORGAN SAW
.byte $06, $06, $40, $00, $00, $06, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 157 UKULELE
.byte $02, $A4, $40, $00, $00, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 158 SYNTH BASS 3
.byte $A8, $B8, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $00, $00, $00, $00, $82   ; 159 SLOW STRINGS
; 160-175 (bank K), bank 8: keyboards and recorders. Each instrument plain
; (one voice; bank 0's for its program: 6, 19, 21, 74), FAT (a layer: 2
; voices) and most CHAIN: a note starts as one sound (an attack: noisy,
; bright, short) and goes on, on the same voice, as another (the body), as
; Roland's D-50 joins a sampled attack to a synthesized sustain; TAIL, BODY
; and ORGAN FLUTE are only reached by a chain or a layer
.byte $11, $D6, $40, $00, $00, $06, $01, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 160 PIPE ORGAN
.byte $11, $D6, $40, $00, $00, $06, $01, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 161 ORGAN FAT
.byte $01, $D6, $40, $1A, $00, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 162 ORGAN CHAIN
.byte $11, $D6, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 163 ORGAN FLUTE
.byte $09, $06, $40, $00, $00, $02, $04, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 164 HARPSICHORD 2
.byte $09, $06, $40, $00, $80, $02, $04, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 165 HARPSICHORD FAT
.byte $05, $06, $20, $17, $00, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 166 HARPSICH. CHAIN
.byte $0A, $06, $40, $00, $00, $04, $03, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 167 HARPSICH. TAIL
.byte $22, $C4, $40, $00, $80, $03, $06, $1E, $00, $00, $00, $00, $00, $00, $00, $82   ; 168 ACCORDION 2
.byte $22, $C4, $40, $00, $00, $03, $06, $1E, $00, $00, $00, $00, $00, $00, $00, $82   ; 169 ACCORDION FAT
.byte $09, $04, $40, $14, $00, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 170 CHAIN PIANO
.byte $0B, $04, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 171 CHAIN PIANO BODY
.byte $0C, $05, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 172 CHAIN PIANO TAIL
.byte $21, $B4, $10, $00, $00, $00, $00, $1C, $18, $00, $00, $00, $00, $00, $00, $82   ; 173 RECORDER
.byte $21, $B4, $10, $00, $00, $00, $00, $1C, $18, $00, $00, $00, $00, $00, $00, $82   ; 174 RECORDER FAT
.byte $11, $B4, $10, $21, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 175 RECORDER CHAIN
; 176-184 (bank L), bank 8: strings (bank 0's 40, 110) and winds, the same way.
; ORGEL's setups keep these numbers: a new sound goes at the end (0.85's
; order; cmds/orgel.s, snd_new, has the one before)
.byte $34, $B7, $20, $00, $00, $00, $00, $2D, $10, $00, $00, $00, $00, $00, $00, $82   ; 176 BOWED
.byte $34, $B7, $20, $00, $00, $00, $00, $2D, $10, $00, $00, $00, $00, $00, $00, $82   ; 177 BOWED FAT
.byte $22, $B7, $40, $00, $00, $01, $40, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 178 BOWED CHAIN
.byte $23, $A5, $40, $00, $00, $05, $0C, $1D, $12, $00, $00, $00, $00, $00, $00, $82   ; 179 FIDDLE
.byte $23, $A5, $40, $00, $00, $05, $0C, $1D, $12, $00, $00, $00, $00, $00, $00, $82   ; 180 FIDDLE FAT
.byte $02, $A5, $20, $1E, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 181 FIDDLE CHAIN
.byte $23, $C6, $10, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 182 CHAIN FLUTE
.byte $14, $E6, $40, $00, $00, $01, $20, $00, $00, $00, $FF, $00, $00, $00, $00, $82   ; 183 CHAIN BRASS
.byte $07, $68, $40, $00, $00, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 184 CHAIN NEW AGE

; the wave table (rows of 2 bytes: a waveform or 0, with bit 0 set the note
; absolute, else an offset from the note (signed); $FF n
; jumps to row n, $FF 0 stops): row 0 unused; the snare: a frame of noise,
; then a pulse an octave down; the kick and the toms fall in pitch.
waves:
.byte $00, $00   ; 0 (none)
.byte $80, $00   ; 1 snare: noise
.byte $40, $F4   ; 2  then pulse, an octave down
.byte $FF, $00   ; 3  stop
.byte $10, $0C   ; 4 kick: a triangle falling an octave
.byte $00, $06   ; 5
.byte $00, $00   ; 6
.byte $FF, $00   ; 7  stop
.byte $10, $05   ; 8 tom: a fourth down to the note
.byte $00, $00   ; 9
.byte $FF, $00   ; 10 stop
.byte $80, $24   ; 11 kick: a frame of noise, three octaves up
.byte $10, $0C   ; 12  then a triangle falling an octave
.byte $00, $06   ; 13
.byte $00, $00   ; 14
.byte $FF, $00   ; 15 stop
.byte $80, $24   ; 16 a flute's chiff: noise three octaves up,
.byte $80, $18   ; 17  two octaves up,
.byte $10, $00   ; 18  then the triangle at the note
.byte $FF, $00   ; 19  stop (CHN FLUTE goes on as FLUTE)
.byte $80, $30   ; 20 a piano's hammer: a frame of noise four octaves up
.byte $40, $00   ; 21  then the pulse at the note
.byte $FF, $00   ; 22  stop
.byte $80, $30   ; 23 a harpsichord's quill: a frame of noise four octaves up
.byte $20, $00   ; 24  then the saw at the note
.byte $FF, $00   ; 25  stop (HARPSI CHAIN goes on as HARPSI TAIL)
.byte $80, $18   ; 26 an organ pipe's chiff: noise two octaves up,
.byte $40, $0C   ; 27  the pulse an octave up (the pipe overblowing),
.byte $40, $00   ; 28  then at the note
.byte $FF, $00   ; 29  stop (ORGAN CHAIN goes on as PIPE ORGAN)
.byte $80, $0C   ; 30 a bow's scratch: noise an octave up
.byte $20, $00   ; 31  then the saw at the note
.byte $FF, $00   ; 32  stop (FIDDLE CHAIN goes on as FIDDLE)
.byte $80, $24   ; 33 a recorder's chiff: noise three octaves up,
.byte $40, $0C   ; 34  the square an octave up,
.byte $10, $00   ; 35  then the triangle at the note
.byte $FF, $00   ; 36  stop (RECORDER CHN goes on as RECORDER)

; bank 0, the program map: GM program -> instrument
programs:
.byte 0, 1, 2, 3, 4, 5, 164, 7, 8, 9, 10, 11, 12, 13, 14, 15   ; 0-15 (6: HARPSI)
.byte 16, 17, 18, 160, 20, 168, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31   ; 16-31 (19: PIPE ORGAN, 21: ACCORD)
.byte 32, 33, 34, 35, 36, 37, 38, 39, 176, 41, 42, 43, 44, 45, 46, 47   ; 32-47 (40: BOWED)
.byte 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63   ; 48-63
.byte 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 173, 75, 76, 77, 78, 79   ; 64-79 (74: RECORDER)
.byte 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95   ; 80-95
.byte 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 179, 111   ; 96-111 (110: FIDDLE)
.byte 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126, 127   ; 112-127

; bank 8 (MSB 8, LSB 0), variations: the programs not here as in bank 0
bank_8_0:
.byte 0, 144     ; acoustic grand: fat (2 voices: a second piano detuned)
.byte 4, 145     ; electric piano 1: fat (2 voices: two pulse widths)
.byte 39, 149    ; synth bass 2: fat (2 voices: a triangle an octave down)
.byte 86, 147    ; fifths lead: fat (3 voices: a saw detuned, a square a fifth up)
.byte 16, 156    ; drawbar organ: sawtooth
.byte 24, 157    ; nylon guitar: ukulele
.byte 38, 158    ; synth bass 1: synth bass 3
.byte 48, 159    ; string ensemble 1: slow strings
.byte 18, 152    ; rock organ: fat (3 voices: an octave and a twelfth up)
.byte 49, 150    ; string ensemble 2: fat (3 voices)
.byte 52, 153    ; choir aahs: fat (2 voices)
.byte 62, 151    ; synth brass 1: fat (2 voices)
.byte 80, 148    ; square lead: fat (2 voices: a saw an octave down)
.byte 81, 146    ; saw lead: fat (2 voices: a second saw detuned)
.byte 89, 154    ; warm pad: fat (3 voices)
.byte 90, 155    ; polysynth: fat (2 voices)
.byte 1, 170     ; bright acoustic piano: chained (hammer, string, a soft tail)
.byte 14, 142    ; tubular bells: chained (a strike, then a shimmer; a layer)
.byte 61, 183    ; brass section: chained (a blat gliding up into a trumpet)
.byte 73, 182    ; flute: chained (a breathy chiff, then the flute)
.byte 88, 184    ; new age pad: chained (a pluck, then a pad swelling)
.byte 6, 165     ; harpsichord: fat (2 voices: 8' and 4')
.byte 19, 161    ; church organ: fat (2 voices: principal 8', flute 4')
.byte 21, 169    ; accordion: fat (2 voices: musette, two reeds detuned)
.byte 40, 177    ; violin: fat (2 voices: a second desk, detuned, late)
.byte 74, 174    ; recorder: fat (2 voices: an octave up)
.byte 110, 180   ; fiddle: fat (2 voices: twin fiddles)

; kit 0, the drum map, channel 10: key, instrument, the note it sounds at (keys
; not here, e.g. the whistles 71 and 72: silent)
drums:
.byte 35, 128, 28   ; acoustic bass drum
.byte 36, 128, 31   ; bass drum 1
.byte 37, 130, 84   ; side stick
.byte 38, 129, 70   ; acoustic snare
.byte 39, 130, 72   ; hand clap
.byte 40, 129, 74   ; electric snare
.byte 41, 131, 40   ; low floor tom
.byte 42, 132, 110   ; closed hi-hat
.byte 43, 131, 43   ; high floor tom
.byte 44, 132, 106   ; pedal hi-hat
.byte 45, 131, 47   ; low tom
.byte 46, 133, 110   ; open hi-hat
.byte 47, 131, 50   ; low-mid tom
.byte 48, 131, 53   ; hi-mid tom
.byte 49, 134, 96   ; crash cymbal 1
.byte 50, 131, 57   ; high tom
.byte 51, 135, 112   ; ride cymbal 1
.byte 52, 134, 92   ; chinese cymbal
.byte 53, 135, 116   ; ride bell
.byte 54, 132, 115   ; tambourine
.byte 55, 134, 100   ; splash cymbal
.byte 56, 130, 79   ; cowbell
.byte 57, 134, 94   ; crash cymbal 2
.byte 58, 133, 98   ; vibraslap
.byte 59, 135, 110   ; ride cymbal 2
.byte 60, 131, 64   ; hi bongo
.byte 61, 131, 60   ; low bongo
.byte 62, 131, 58   ; mute hi conga
.byte 63, 131, 57   ; open hi conga
.byte 64, 131, 52   ; low conga
.byte 65, 131, 62   ; high timbale
.byte 66, 131, 57   ; low timbale
.byte 67, 130, 88   ; high agogo
.byte 68, 130, 84   ; low agogo
.byte 69, 132, 112   ; cabasa
.byte 70, 132, 118   ; maracas
.byte 73, 132, 100   ; short guiro
.byte 74, 133, 100   ; long guiro
.byte 75, 130, 90   ; claves
.byte 76, 130, 86   ; hi wood block
.byte 77, 130, 82   ; low wood block
.byte 78, 131, 66   ; mute cuica
.byte 79, 131, 62   ; open cuica
.byte 80, 132, 120   ; mute triangle
.byte 81, 133, 120   ; open triangle

; kit 25, TR-808 (program 25 on channel 10): the keys not here as in kit 0
kit_25:
.byte 35, 136, 24   ; bass drum
.byte 36, 136, 26   ; bass drum
.byte 38, 137, 72   ; snare
.byte 40, 137, 76   ; snare
.byte 39, 140, 80   ; clap
.byte 42, 138, 115  ; closed hat
.byte 44, 138, 112  ; pedal hat
.byte 46, 139, 112  ; open hat
.byte 56, 141, 77   ; cowbell

; layers (docs/SOUND.md, Layers): an instrument and one or two layers,
; each: its instrument, detune (signed frequency steps: 20 beat about
; 1.2 times a second against the note, at any pitch), transpose (signed
; semitones), delay (frames). The bank 8 "fat" sounds; a layer's own
; layers are not played
layers:
.byte 142, 142, 16, 0, 0                        ; CHN BELLS: itself detuned (each voice its chain)
.byte 144, 0, 12, 0, 0                          ; FAT PIANO: the piano detuned (a chorus, as honky-tonk)
.byte 145, 5, -10, 0, 0                         ; FAT EP 2PW: EP 2's narrow pulse (12%) under the square (50%), detuned
.byte 146, 81, 20, 0, 0                         ; FAT SAW LEAD: a saw 20 steps up
.byte 147, 81, 14, 0, 0, 80, -6, 7, 0           ; FAT SAW 5TH: a saw detuned, the square lead a fifth up
.byte 148, 81, 10, -12, 0                       ; FAT SQR LEAD: a saw an octave down
.byte 149, 32, 0, -12, 0                        ; FAT SUB BASS: a saw, the triangle bass an octave under it
.byte 150, 48, -16, 0, 0, 50, 8, 12, 10         ; FAT STRINGS: ens. 1 detuned, synth strings an octave up, 10 frames late
.byte 151, 63, -18, 0, 0                        ; FAT BRASS: synth brass 2 detuned
.byte 152, 18, 0, 12, 0, 16, 6, 19, 0           ; FAT ORGAN: an octave up, a twelfth up (drawbars 4' and 2 2/3')
.byte 153, 53, 12, 0, 4                         ; FAT CHOIR: voice oohs detuned, 4 frames late
.byte 154, 89, 16, 0, 0, 94, -8, 12, 15         ; FAT PAD: detuned, halo pad an octave up, 15 frames late
.byte 155, 90, -14, 0, 0                        ; FAT POLYSYN: detuned
.byte 161, 163, 3, 12, 0                        ; ORGAN FAT: the principal, ORGAN FLUTE an octave up (8' + 4')
.byte 165, 164, 5, 12, 0                         ; HARPSI FAT: HARPSI an octave up (the 4' coupled), a wider pulse under it
.byte 169, 168, 18, 0, 0                        ; ACCORD FAT: musette, the second reed tuned sharp (two pulse widths)
.byte 174, 173, 3, 12, 0                        ; RECORDER FAT: a descant an octave up
.byte 177, 176, -14, 0, 3                       ; BOWED FAT: a second player, detuned, 3 frames late
.byte 180, 179, 14, 0, 0                        ; FIDDLE FAT: twin fiddles, detuned

; chains (docs/SOUND.md, Chains): an instrument, then one or two steps:
; the next instrument, after how many frames (from the gate, then from
; the step before; 0: when the wave table stops), how (bit 7, $80: a new
; attack, the gate off a frame; else the envelope goes on, the next one's
; rates and sustain from there; bit 6, $40: the pitch kept; bits 0-3:
; frames to glide to the next one's note)
chains:
.byte 142, 143, 4, $00                          ; CHN BELLS: a strike, then a shimmer ringing on
.byte 162, 160, 0, $00                          ; ORGAN CHAIN: the pipe's chiff (its wave table), then PIPE ORGAN
.byte 166, 167, 4, $00                          ; HARPSI CHAIN: the quill and a buzzy saw, then a softer pulse decaying
.byte 170, 171, 6, $00, 172, 20, $00            ; CHN PIANO: hammer and string, a rounder body, a soft tail
.byte 175, 173, 0, $00                          ; RECORDER CHN: the chiff (its wave table), then RECORDER
.byte 178, 176, 6, $00                          ; BOWED CHAIN: a rasping narrow pulse (the bow biting), then BOWED, its vibrato from there
.byte 181, 179, 3, $00                          ; FIDDLE CHAIN: a scratch and a saw, then FIDDLE
.byte 182, 73, 0, $00                           ; CHN FLUTE: the chiff (its wave table), then FLUTE
.byte 183, 56, 8, $06                           ; CHN BRASS: a blat a semitone low, then TRUMPET, gliding up in 6 frames
.byte 184, 89, 12, $80                          ; CHN NEW AGE: a pluck, then WARM PAD swelling from it (a new attack)
