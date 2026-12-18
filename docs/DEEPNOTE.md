# DEEPNOTE: the deep note on every SID

**DEEPNOTE** (`cmds/deepnote.s`, DEEPNOTE.R64 in DEMOS on the .d81; 0.01, 2026-12-18; 0.04 with feedback; 0.06 the arpeggio, D major, the shake) plays the [deep note](https://en.wikipedia.org/wiki/Deep_Note): many voices starting at random pitches in a narrow band, wandering, then gliding apart into a wide chord over several octaves, swelling, holding, fading. The user: "make a demo using all u64 SIDs that plays https://en.wikipedia.org/wiki/Deep_Note . use GUI and mouse, make some graphics which goes along." Our own synthesis of the technique, about 34 seconds with the arpeggio (1 SID), 29 without (2 SIDs and more; 44 or 52 with SLOW). Keys and buttons: [CLI.md](CLI.md#commands).

## The sound

- **Voices**: every voice of every SID found (3 a SID; 1 SID 3 voices, 2 6, 4 12, 8 24), all sawtooth. Voice *v* is voice *v / n* of SID *v mod n*, so each SID (left or right, as the machine wires them) gets low and high tones.
- **Pitch**: semitones from C1 in 8.8 fixed point, a tick (1/50 s, PAL and NTSC alike). The SID's frequency from a table of the top octave (C6-B6) in 1/64 semitones, shifted right an octave at a time (`tools/deepnote_tab.py`: PAL and NTSC tables, the machine's copied at the start).
- **Start** (0-4 s): random pitches between G3 and G4 (196-392 Hz), each with a random-walk speed, kept in the band.
- **Glide** (4-16 s): towards the voice's tone by (tone - pitch) / 2^k a tick, k from 9 down to 2 (the cluster first drifts, then sweeps apart); the wandering dies away; from 17 s each voice is exactly its tone.
- **The chord**: D major, only slightly (the user: "the chord deepnote settles into should definitely be a d major, with static f# at the top, so that it is only slightly major. d and a tones should cover the entire range and d should be specifically low"): D1 D3 D5 D2 D4 D6 A2 A3 A4 A5 in the order the voices take them, and always one F#6, static, the highest note (the last voice, up to 11; from 12 voices voice 10); copies detuned a few cents up and down, never the F#; the top D a little sharp. Earlier: "main notes on the chord are d and a. there is only one f sharp which is the highest note in the final chord".

  | SIDs | voices | the chord |
  |---|---|---|
  | 1 | 3 | D1 (held, the root), D3 (arpeggio), F#6 |
  | 2 | 6 | D1 D3 D5 A2 A4 F#6 (0.07, the user: "voices: f#, a, a, d, d, d"; no arpeggio) |
  | 3 | 9 | D1-D6, A2 A3, F#6 (no arpeggio) |
  | 4 and more | 12-24 | D1-D6, A2-A5, F#6, the copies (no arpeggio) |

- **The arpeggio** (0.06, 1 SID; 2 SIDs too in 0.06, not since 0.07, the user: "i guess no arpeggio for 2 sids (thus shorter), certainly a note": without it the time jumps from 22.5 s to 27.5 s, the chord held 6 s as before the arpeggio was put in; the user: "arpeggios should be faster and not slide", "arpeggios should cover better range and give fuller sound", "slowly (relatively) increase arp rate up to max and then decrease to static notes again"): from 17 s, when the chord has landed, the arpeggiating voices jump (no glide) along one wave of D's and A's, D3 up to D6 and down to D2 (16 steps: D3 A3 D4 A4 D5 A5 D6 A5 D5 A4 D4 A3 D3 A2 D2 A2), each at its own place on it (D3 0, D5 4, D4 10, D2 14: where its note is, so the first step moves nothing), so between them the chord's whole range sounds. The rate: 2 steps a second rising to 12.5 (17-19.5 s), held (to 21 s; "stay there only slightly longer"), falling back to 2 (to 23.4 s; "initial and final speed can be somewhat lower"); then each voice is on its own note again and holds, the plain chord, about 5 s before the fade at 28 s ("make the finale after the arp slightly longer, so that arp is \"inserted\""). D1 and the F# never move (the user: "do not arpegiate f#, only d and a"); with 3 SIDs and more, no arpeggio (the A's are there).
- **Swell and fade**: each SID's low-pass filter swept open (the cutoff up faster and faster), the volume a step every 1.6 s from 6 to 15, the voices' attack 0.5 s; at 28 s the gates off (release 9 s; the chord held 5 s after the arpeggio, the user: "make the finale after the arp slightly longer, so that arp is \"inserted\"") and the filter closing again.

## Finding the SIDs

$D400 is the first. Then every $20 of $D420-$D7E0 and $DE00-$DEE0 is tried (not $DF00-$DFFF, where the REU and the Ultimate's command interface are; not $D600 on a C128, its VDC), at most 8 found, with `common/sidfind.inc`'s tests, SYSINFO's and MIDIPLAY's (0.06):

- **not a mirror** (`sid_mirror_of`, with `SID_ANY`): each found SID's voice 3 runs with noise; the place's voice 3 gets the test bit; if the found one's OSC3 ($1B) then stands still for 8 raster lines, the place is that SID again;
- **a SID** (`sid_model`): OSC3 read 12 cycles after it is let go at $FFFF, $0B a 6581, $0A an 8580.

**All at 1 MHz** (0.06): the U64's turbo ($D031) off for the search, as SYSINFO (no `H`) runs, two raster lines for the speed to take, then put back; the screen blanked (no bad line delays a read). The user (0.05): "deepnote 0.05 still finds only one SID" (SYSINFO 2). 0.04-0.05 found a SID by its own test (OSC3 rising by about 16 a raster line) or `sid_model`, both run at the turbo's speed: the cause on the U64 is not known for sure (in VICE both pass), but SYSINFO's tests at 1 MHz are what find its second SID, so DEEPNOTE now does exactly that. An Ultimate 64 maps its sockets and UltiSIDs wherever its menu says; they are found there; its configuration (through the command interface) is not read. In VICE the reads are only emulated with sound on (`-sounddev dummy` makes every place read as no SID).

## The picture

A hires bitmap (VIC bank 1) in rows 3-21 between the GUI's text rows, split by a [display list](RASTER.md) in the plain rows 2 and 22, as [BOXES](CLI.md#commands). Time goes right (320 pixels in the piece: 34 s, or 29); each voice's pitch is drawn up (2 pixels a semitone), a line from its height a tick before, so the swarm draws itself and turns into the chord's straight lines. The arpeggio's voices are drawn as dots, not lines (the user: "don't bother with lines on the graphs, just do the dots"). Each cell column takes its colour as it is reached: blue, purple, red, orange, yellow, white at the climax; the chord's columns shimmer (a row a tick, white and yellow), then fade to brown and grey. **The shake** (the user: "shake the screen a bit while the final part plays"; 0.07: "not enough. more pronounced faster, like earthquake"): a new random place every tick, x by the bitmap's fine scroll ($D016 in the plain row 2, 38 columns meanwhile, back in row 22) 0-1, 0-3, then 0-7 pixels at the peak (19-21.5 s) and down again; y by YSCROLL ($D011, the same rows) 0-1 lines down, 0-2 at the peak. Only down: an earlier bad line in mid-row would repeat a row (the status line lost), a later one puts idle lines in (FLD); the two rows below the picture follow it, the title bar stays. Still from the fade's end. At the climax "DEEP NOTE" in three expanded sprites (letters from chars14_mac), glowing, fading with the sound.

**The close box** (0.07): in a FEEDBACK build a click on it went past it (a branch to the wrong label after the `@`'s test; the user: "CLOSE BOX DOESNT CLOSE THE APP"); now it quits.

**Feedback** (development builds, [FEEDBACK.md](FEEDBACK.md)): the `@` in the title bar's corner, C= + B or C= + @: stopped, the screen text meanwhile (the display list's stores to $DD00, the VIC's bank, would also set the serial bus's lines and break FBLINE's LOAD: a list without them then).

**Memory** (0.07, [ROOM.md](ROOM.md)): the program $0801-$37FF (about 2 KB left), the font loaded at $3800-$3EFF (copied there before: the file is padded to it, 8 blocks more), the variables in bank 1 after the voices' (`VARS`), from $54E8; the rest of bank 1 in `cmds/deepnote.s`.

24 voices take a little over a frame at the glide's fastest: the main loop counts the frames gone (up to 2) and catches up, so the piece keeps its time (VICE: 50 ticks a second, PAL and NTSC).
