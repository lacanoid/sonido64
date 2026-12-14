; ALARMS.SN64: alarm sounds, for ALARM CLOCK's alarm (and its timer) and as
; examples. 12 bytes a row (docs/SPEC.md). First sketches, made without
; listening: to shape in Sonido64.
;
; Every row is on voice 0, so a chain waits for the end of the row before
; it (the same in Sonido64's driver and in the small one ALARM CLOCK uses;
; a chain to "any voice" would start at once in Sonido64). A row that no
; other row chains to is a sound of its own: ALARM CLOCK offers those.
; The tricks: a re-gated loop (byte 10, bit 7) with a short decay and
; sustain 0 makes a row of beeps or strikes; a row with attack 15 (8 s)
; and sustain 0 after a sound that has died away is a rest (its level
; stays under 1 %).

fx_tab:
; BEEPBEEP: a digital watch: four short beeps at 3.3 kHz, a square wave,
; re-gated every 6 frames, each dying in 72 ms
.byte 0, $40, $00, $E0, $00, $00,  24, $03, $00, $08, $86, $FF   ; 0 BEEPBEEP
; BELL: a twin-bell alarm clock: a narrow pulse at 2.4 kHz struck every
; 3 frames (17 a second), then the other bell a little lower
.byte 0, $40, $A4, $9F, $C0, $FF,  50, $04, $00, $03, $83, $02   ; 1 BELL
.byte 0, $40, $FD, $98, $C0, $FF,  50, $04, $03, $03, $83, $FF   ; 2 BELL 2
; CHIME: C, E, G rising (C6 E6 G6), triangle, each ringing out
.byte 0, $10, $9C, $45, $00, $00,  16, $09, $00, $00, $00, $04   ; 3 CHIME
.byte 0, $10, $B4, $57, $00, $00,  16, $09, $00, $00, $00, $05   ; 4 CHIME 2
.byte 0, $10, $4D, $68, $00, $00,  60, $0A, $0A, $00, $00, $FF   ; 5 CHIME 3
; CUCKOO: a falling major third, E5 then C5, soft triangle; the first
; note dies away before the second
.byte 0, $10, $DA, $2B, $00, $00,  12, $15, $00, $00, $00, $07   ; 6 CUCKOO
.byte 0, $10, $CE, $22, $00, $00,  22, $18, $06, $00, $00, $FF   ; 7 CUCKOO 2
; ROOSTER: cock-a-doodle-doo, a sawtooth: two short notes, a rising
; one, and a long high one with a rough warble (the pitch swept back
; every 4 frames)
.byte 0, $20, $42, $21, $60, $00,   6, $10, $A2, $00, $00, $09   ; 8 ROOSTER
.byte 0, $20, $EF, $1D, $00, $00,   5, $10, $A2, $00, $00, $0A   ; 9 ROOSTER2
.byte 0, $20, $E9, $27, $80, $00,  10, $10, $A2, $00, $00, $0B   ; 10 ROOSTER3
.byte 0, $20, $37, $35, $A0, $FF,  45, $10, $A9, $00, $04, $FF   ; 11 ROOSTER4
; KLAXON: a-oo-ga: a low, nasal narrow pulse rising from 147 Hz, then
; falling a little
.byte 0, $40, $C7, $09, $18, $00,  30, $20, $F0, $03, $00, $0D   ; 12 KLAXON
.byte 0, $40, $97, $0C, $F8, $FF,  15, $00, $F3, $03, $00, $FF   ; 13 KLAXON 2
; SIREN: a square wave sweeping up from 600 Hz to 1070 Hz in a second,
; and down again
.byte 0, $40, $00, $28, $A0, $00,  50, $00, $F0, $08, $00, $0F   ; 14 SIREN
.byte 0, $40, $40, $47, $60, $FF,  50, $00, $F2, $08, $00, $FF   ; 15 SIREN 2
; GENTLE: to wake gently: G5 then C6, triangle, half a second's attack,
; a long release
.byte 0, $10, $26, $34, $00, $00,  50, $A0, $8A, $00, $00, $11   ; 16 GENTLE
.byte 0, $10, $9C, $45, $00, $00,  75, $A9, $6B, $00, $00, $FF   ; 17 GENTLE 2
; BUZZER: a very narrow pulse at 105 Hz, re-gated every 2 frames with
; a short decay to sustain 8: a rattling buzz
.byte 0, $40, $00, $07, $00, $00,  30, $01, $80, $01, $82, $FF   ; 18 BUZZER
; MORSE: SOS at 800 Hz: dits re-gated every 4 frames, a rest, dahs every
; 12, a rest, dits
.byte 0, $40, $37, $35, $00, $00,  12, $02, $00, $08, $84, $14   ; 19 MORSE
.byte 0, $40, $37, $35, $00, $00,   6, $F0, $00, $08, $00, $15   ; 20 MORSE 2
.byte 0, $40, $37, $35, $00, $00,  36, $05, $00, $08, $8C, $16   ; 21 MORSE 3
.byte 0, $40, $37, $35, $00, $00,   6, $F0, $00, $08, $00, $17   ; 22 MORSE 4
.byte 0, $40, $37, $35, $00, $00,  12, $02, $00, $08, $84, $FF   ; 23 MORSE 5
; (0.29, the user: "alarm clock: add more fun alarm sounds")
; BOING: a spring: a triangle flicked up from 120 Hz to 390 Hz, then
; wobbling there (the pitch stepped down and back every 3 frames) as it
; dies away
.byte 0, $10, $00, $08, $00, $03,   6, $00, $F0, $00, $00, $19   ; 24 BOING
.byte 0, $10, $00, $1A, $00, $FF,  40, $0A, $00, $00, $03, $FF   ; 25 BOING 2
; FANFARE: a chiptune call: G4 C5 E5 G5, then C6 held, a square wave
.byte 0, $40, $13, $1A, $00, $00,   7, $00, $A6, $08, $00, $1B   ; 26 FANFARE
.byte 0, $40, $CE, $22, $00, $00,   7, $00, $A6, $08, $00, $1C   ; 27 FANFARE2
.byte 0, $40, $DA, $2B, $00, $00,   7, $00, $A6, $08, $00, $1D   ; 28 FANFARE3
.byte 0, $40, $26, $34, $00, $00,  14, $00, $A6, $08, $00, $1E   ; 29 FANFARE4
.byte 0, $40, $9C, $45, $00, $00,  45, $00, $A9, $08, $00, $FF   ; 30 FANFARE5
; ROBOT: beep-boop beep-boop: A5, A4, A5, E4, a narrow pulse trilling
; (the pitch up a step and back every 2 frames): a robot's voice
.byte 0, $40, $89, $3A, $00, $02,   6, $00, $F2, $02, $02, $20   ; 31 ROBOT
.byte 0, $40, $45, $1D, $00, $02,   6, $00, $F2, $02, $02, $21   ; 32 ROBOT 2
.byte 0, $40, $89, $3A, $00, $02,   6, $00, $F2, $02, $02, $22   ; 33 ROBOT 3
.byte 0, $40, $ED, $15, $00, $02,  14, $00, $F2, $02, $02, $FF   ; 34 ROBOT 4
; WAKE UP: a bugle-like arpeggio up two octaves, C5 E5 G5 C6 E6, and G6
; held, a sawtooth
.byte 0, $20, $CE, $22, $00, $00,   5, $00, $A4, $00, $00, $24   ; 35 WAKE UP
.byte 0, $20, $DA, $2B, $00, $00,   5, $00, $A4, $00, $00, $25   ; 36 WAKE UP2
.byte 0, $20, $26, $34, $00, $00,   5, $00, $A4, $00, $00, $26   ; 37 WAKE UP3
.byte 0, $20, $9C, $45, $00, $00,   5, $00, $A4, $00, $00, $27   ; 38 WAKE UP4
.byte 0, $20, $B4, $57, $00, $00,   5, $00, $A4, $00, $00, $28   ; 39 WAKE UP5
.byte 0, $20, $4D, $68, $00, $00,  30, $00, $A8, $00, $00, $FF   ; 40 WAKE UP6
; DUCK: quack quack: a very narrow pulse at 300 Hz falling, re-gated
; every 14 frames, each quack dying to a low sustain
.byte 0, $40, $EC, $13, $D0, $FF,  28, $06, $40, $01, $8E, $FF   ; 41 DUCK
; UFO: a flying saucer: a triangle chirping up from 480 Hz again and
; again (back every 6 frames), for two seconds
.byte 0, $10, $00, $20, $00, $04, 100, $00, $F0, $00, $06, $FF   ; 42 UFO
; TWEET: a bird: high triangle chirps rising from 1.4 kHz, struck every
; 5 frames
.byte 0, $10, $00, $60, $00, $08,  30, $02, $00, $00, $85, $FF   ; 43 TWEET
; TICKTOCK: a clock: a high noise click, half a second, a lower one
.byte 0, $80, $00, $A0, $00, $00,  25, $02, $00, $00, $00, $2D   ; 44 TICKTOCK
.byte 0, $80, $00, $20, $00, $00,  25, $03, $00, $00, $00, $FF   ; 45 TICKTOCK2
