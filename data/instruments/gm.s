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
; (12 characters on the disk).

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
; 128-135: the drums (the kits)
.byte $06, $00, $10, $0B, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 128 KICK
.byte $06, $00, $80, $01, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 129 SNARE
.byte $03, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 130 RIM, CLAP
.byte $07, $00, $10, $08, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 131 TOM
.byte $02, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 132 CLOSED HAT
.byte $08, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 133 OPEN HAT
.byte $0A, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 134 CRASH
.byte $09, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 135 RIDE
; 136-141: bank 8 (variations; 136 and 137 fat since 2026-12-12, below:
; layers); 142-147: kit 25 (TR-808)
.byte $09, $48, $40, $00, $00, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 136 FAT PIANO
.byte $0A, $5A, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 137 FAT E-PIANO 2
.byte $00, $F3, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 138 ORGAN SAW
.byte $06, $06, $40, $00, $00, $06, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 139 UKULELE
.byte $02, $A4, $40, $00, $00, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 140 SYNTH BASS 3
.byte $A8, $B8, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $00, $00, $00, $00, $82   ; 141 SLOW STRINGS
.byte $0A, $00, $10, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 142 808 KICK
.byte $07, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 143 808 SNARE
.byte $01, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 144 808 HAT
.byte $05, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 145 808 OPEN HAT
.byte $04, $00, $80, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 146 808 CLAP
.byte $06, $00, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 147 808 COWBELL
; 148-155: bank 8, "fat" sounds: each a copy of a bank 0 sound, with
; layers (below: layers), so a note takes 2 or 3 voices
.byte $00, $E4, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 148 FAT SAW LEAD
.byte $00, $E4, $40, $00, $00, $08, $18, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 149 FAT SQUARE LEAD
.byte $99, $C9, $20, $00, $00, $00, $00, $2D, $19, $00, $00, $06, $00, $00, $00, $82   ; 150 FAT STRINGS
.byte $35, $A6, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 151 FAT BRASS
.byte $00, $F2, $40, $00, $00, $06, $00, $2D, $0A, $00, $00, $00, $00, $00, $00, $82   ; 152 FAT ORGAN
.byte $88, $D9, $10, $00, $00, $00, $00, $3D, $14, $00, $00, $00, $00, $00, $00, $82   ; 153 FAT CHOIR
.byte $B9, $DB, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 154 FAT PAD
.byte $55, $B9, $20, $00, $00, $00, $00, $00, $00, $00, $00, $04, $00, $00, $00, $82   ; 155 FAT POLYSYNTH
; 156-163: bank 8, chained sounds (below: chains): a note starts as one
; (an attack: noisy, bright, short) and goes on, on the same voice, as
; another (the body), as Roland's D-50 joins a sampled attack to a
; synthesized sustain; 160, 162 and 163 are only reached by a chain
.byte $07, $68, $40, $00, $00, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 156 CHAIN NEW AGE
.byte $23, $C6, $10, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 157 CHAIN FLUTE
.byte $14, $E6, $40, $00, $00, $01, $20, $00, $00, $00, $FF, $00, $00, $00, $00, $82   ; 158 CHAIN BRASS
.byte $06, $06, $40, $00, $00, $02, $00, $00, $00, $00, $0C, $00, $00, $00, $00, $82   ; 159 CHAIN BELLS
.byte $0B, $0B, $10, $00, $00, $00, $00, $1F, $00, $00, $0C, $00, $00, $00, $00, $82   ; 160 CHAIN SHIMMER
.byte $09, $04, $40, $14, $00, $04, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 161 CHAIN PIANO
.byte $0B, $04, $40, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 162 CHAIN PIANO BODY
.byte $0C, $05, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 163 CHAIN PIANO TAIL
; 164-165: bank 8, more fat sounds (2026-12-12; with 136 and 137: below,
; layers)
.byte $04, $96, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 164 FAT SUB BASS
.byte $00, $E4, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82   ; 165 FAT SAW FIFTH
; 166-184 (2026-12-13, for the MIDI disk's Bach and folk pieces): six
; instruments, each plain (one voice; bank 0's for its program: 6, 19, 40,
; 21, 74, 110), FAT (a layer: 2 voices; bank 8's) and most CHAIN (an attack
; going on as the plain one: 1 voice), numbered in a row so the list of
; sounds (I) shows them together. GM.IN64 has to fit MIDIPLAY's library
; room, 6656 bytes since then (5632 before)
.byte $09, $06, $40, $00, $00, $02, $04, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 166 HARPSICHORD 2
.byte $09, $06, $40, $00, $80, $02, $04, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 167 HARPSICHORD FAT
.byte $05, $06, $20, $17, $00, $02, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 168 HARPSICH. CHAIN
.byte $0A, $06, $40, $00, $00, $04, $03, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 169 HARPSICH. TAIL
.byte $11, $D6, $40, $00, $00, $06, $01, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 170 PIPE ORGAN
.byte $11, $D6, $40, $00, $00, $06, $01, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 171 ORGAN FAT
.byte $01, $D6, $40, $1A, $00, $03, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 172 ORGAN CHAIN
.byte $11, $D6, $10, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 173 ORGAN FLUTE
.byte $34, $B7, $20, $00, $00, $00, $00, $2D, $10, $00, $00, $00, $00, $00, $00, $82   ; 174 BOWED
.byte $34, $B7, $20, $00, $00, $00, $00, $2D, $10, $00, $00, $00, $00, $00, $00, $82   ; 175 BOWED FAT
.byte $22, $B7, $40, $00, $00, $01, $40, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 176 BOWED CHAIN
.byte $23, $A5, $40, $00, $00, $05, $0C, $1D, $12, $00, $00, $00, $00, $00, $00, $82   ; 177 FIDDLE
.byte $23, $A5, $40, $00, $00, $05, $0C, $1D, $12, $00, $00, $00, $00, $00, $00, $82   ; 178 FIDDLE FAT
.byte $02, $A5, $20, $1E, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 179 FIDDLE CHAIN
.byte $22, $C4, $40, $00, $80, $03, $06, $1E, $00, $00, $00, $00, $00, $00, $00, $82   ; 180 ACCORDION 2
.byte $22, $C4, $40, $00, $00, $03, $06, $1E, $00, $00, $00, $00, $00, $00, $00, $82   ; 181 ACCORDION FAT
.byte $21, $B4, $10, $00, $00, $00, $00, $1C, $18, $00, $00, $00, $00, $00, $00, $82   ; 182 RECORDER
.byte $21, $B4, $10, $00, $00, $00, $00, $1C, $18, $00, $00, $00, $00, $00, $00, $82   ; 183 RECORDER FAT
.byte $11, $B4, $10, $21, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82   ; 184 RECORDER CHAIN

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
.byte 0, 1, 2, 3, 4, 5, 166, 7, 8, 9, 10, 11, 12, 13, 14, 15   ; 0-15 (6: HARPSI)
.byte 16, 17, 18, 170, 20, 180, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31   ; 16-31 (19: PIPE ORGAN, 21: ACCORD)
.byte 32, 33, 34, 35, 36, 37, 38, 39, 174, 41, 42, 43, 44, 45, 46, 47   ; 32-47 (40: BOWED)
.byte 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63   ; 48-63
.byte 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 182, 75, 76, 77, 78, 79   ; 64-79 (74: RECORDER)
.byte 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95   ; 80-95
.byte 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 177, 111   ; 96-111 (110: FIDDLE)
.byte 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126, 127   ; 112-127

; bank 8 (MSB 8, LSB 0), variations: the programs not here as in bank 0
bank_8_0:
.byte 0, 136     ; acoustic grand: fat (2 voices: a second piano detuned)
.byte 4, 137     ; electric piano 1: fat (2 voices: two pulse widths)
.byte 39, 164    ; synth bass 2: fat (2 voices: a triangle an octave down)
.byte 86, 165    ; fifths lead: fat (3 voices: a saw detuned, a square a fifth up)
.byte 16, 138    ; drawbar organ: sawtooth
.byte 24, 139    ; nylon guitar: ukulele
.byte 38, 140    ; synth bass 1: synth bass 3
.byte 48, 141    ; string ensemble 1: slow strings
.byte 18, 152    ; rock organ: fat (3 voices: an octave and a twelfth up)
.byte 49, 150    ; string ensemble 2: fat (3 voices)
.byte 52, 153    ; choir aahs: fat (2 voices)
.byte 62, 151    ; synth brass 1: fat (2 voices)
.byte 80, 149    ; square lead: fat (2 voices: a saw an octave down)
.byte 81, 148    ; saw lead: fat (2 voices: a second saw detuned)
.byte 89, 154    ; warm pad: fat (3 voices)
.byte 90, 155    ; polysynth: fat (2 voices)
.byte 1, 161     ; bright acoustic piano: chained (hammer, string, a soft tail)
.byte 14, 159    ; tubular bells: chained (a strike, then a shimmer; a layer)
.byte 61, 158    ; brass section: chained (a blat gliding up into a trumpet)
.byte 73, 157    ; flute: chained (a breathy chiff, then the flute)
.byte 88, 156    ; new age pad: chained (a pluck, then a pad swelling)
.byte 6, 167     ; harpsichord: fat (2 voices: 8' and 4')
.byte 19, 171    ; church organ: fat (2 voices: principal 8', flute 4')
.byte 21, 181    ; accordion: fat (2 voices: musette, two reeds detuned)
.byte 40, 175    ; violin: fat (2 voices: a second desk, detuned, late)
.byte 74, 183    ; recorder: fat (2 voices: an octave up)
.byte 110, 178   ; fiddle: fat (2 voices: twin fiddles)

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
.byte 35, 142, 24   ; bass drum
.byte 36, 142, 26   ; bass drum
.byte 38, 143, 72   ; snare
.byte 40, 143, 76   ; snare
.byte 39, 146, 80   ; clap
.byte 42, 144, 115  ; closed hat
.byte 44, 144, 112  ; pedal hat
.byte 46, 145, 112  ; open hat
.byte 56, 147, 77   ; cowbell

; layers (docs/SOUND.md, Layers): an instrument and one or two layers,
; each: its instrument, detune (signed frequency steps: 20 beat about
; 1.2 times a second against the note, at any pitch), transpose (signed
; semitones), delay (frames). The bank 8 "fat" sounds; a layer's own
; layers are not played
layers:
.byte 148, 81, 20, 0, 0                         ; FAT SAW LEAD: a saw 20 steps up
.byte 149, 81, 10, -12, 0                       ; FAT SQR LEAD: a saw an octave down
.byte 150, 48, -16, 0, 0, 50, 8, 12, 10         ; FAT STRINGS: ens. 1 detuned, synth strings an octave up, 10 frames late
.byte 151, 63, -18, 0, 0                        ; FAT BRASS: synth brass 2 detuned
.byte 152, 18, 0, 12, 0, 16, 6, 19, 0           ; FAT ORGAN: an octave up, a twelfth up (drawbars 4' and 2 2/3')
.byte 153, 53, 12, 0, 4                         ; FAT CHOIR: voice oohs detuned, 4 frames late
.byte 154, 89, 16, 0, 0, 94, -8, 12, 15         ; FAT PAD: detuned, halo pad an octave up, 15 frames late
.byte 155, 90, -14, 0, 0                        ; FAT POLYSYN: detuned
.byte 136, 0, 12, 0, 0                          ; FAT PIANO: the piano detuned (a chorus, as honky-tonk)
.byte 137, 5, -10, 0, 0                         ; FAT EP 2PW: EP 2's narrow pulse (12%) under the square (50%), detuned
.byte 164, 32, 0, -12, 0                        ; FAT SUB BASS: a saw, the triangle bass an octave under it
.byte 165, 81, 14, 0, 0, 80, -6, 7, 0           ; FAT SAW 5TH: a saw detuned, the square lead a fifth up
.byte 159, 159, 16, 0, 0                        ; CHN BELLS: itself detuned (each voice its chain)
.byte 167, 166, 5, 12, 0                         ; HARPSI FAT: HARPSI an octave up (the 4' coupled), a wider pulse under it
.byte 171, 173, 3, 12, 0                        ; ORGAN FAT: the principal, ORGAN FLUTE an octave up (8' + 4')
.byte 175, 174, -14, 0, 3                       ; BOWED FAT: a second player, detuned, 3 frames late
.byte 178, 177, 14, 0, 0                        ; FIDDLE FAT: twin fiddles, detuned
.byte 181, 180, 18, 0, 0                        ; ACCORD FAT: musette, the second reed tuned sharp (two pulse widths)
.byte 183, 182, 3, 12, 0                        ; RECORDER FAT: a descant an octave up

; chains (docs/SOUND.md, Chains): an instrument, then one or two steps:
; the next instrument, after how many frames (from the gate, then from
; the step before; 0: when the wave table stops), how (bit 7, $80: a new
; attack, the gate off a frame; else the envelope goes on, the next one's
; rates and sustain from there; bit 6, $40: the pitch kept; bits 0-3:
; frames to glide to the next one's note)
chains:
.byte 156, 89, 12, $80                          ; CHN NEW AGE: a pluck, then WARM PAD swelling from it (a new attack)
.byte 157, 73, 0, $00                           ; CHN FLUTE: the chiff (its wave table), then FLUTE
.byte 158, 56, 8, $06                           ; CHN BRASS: a blat a semitone low, then TRUMPET, gliding up in 6 frames
.byte 159, 160, 4, $00                          ; CHN BELLS: a strike, then a shimmer ringing on
.byte 161, 162, 6, $00, 163, 20, $00            ; CHN PIANO: hammer and string, a rounder body, a soft tail
.byte 168, 169, 4, $00                          ; HARPSI CHAIN: the quill and a buzzy saw, then a softer pulse decaying
.byte 172, 170, 0, $00                          ; ORGAN CHAIN: the pipe's chiff (its wave table), then PIPE ORGAN
.byte 176, 174, 6, $00                          ; BOWED CHAIN: a rasping narrow pulse (the bow biting), then BOWED, its vibrato from there
.byte 179, 177, 3, $00                          ; FIDDLE CHAIN: a scratch and a saw, then FIDDLE
.byte 184, 182, 0, $00                          ; RECORDER CHN: the chiff (its wave table), then RECORDER
