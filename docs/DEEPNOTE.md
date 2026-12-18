# DEEPNOTE: the deep note on every SID

**DEEPNOTE** (`cmds/deepnote.s`, DEEPNOTE.R64 in DEMOS on the .d81; 0.01, 2026-12-18; 0.04 with feedback) plays the [deep note](https://en.wikipedia.org/wiki/Deep_Note): many voices starting at random pitches in a narrow band, wandering, then gliding apart into a wide chord over several octaves, swelling, holding, fading. The user: "make a demo using all u64 SIDs that plays https://en.wikipedia.org/wiki/Deep_Note . use GUI and mouse, make some graphics which goes along." Our own synthesis of the technique, about 29 seconds (44 with SLOW). Keys and buttons: [CLI.md](CLI.md#commands).

## The sound

- **Voices**: every voice of every SID found (3 a SID; 1 SID 3 voices, 2 6, 4 12, 8 24), all sawtooth. Voice *v* is voice *v / n* of SID *v mod n*, so each SID (left or right, as the machine wires them) gets low and high tones.
- **Pitch**: semitones from C1 in 8.8 fixed point, a tick (1/50 s, PAL and NTSC alike). The SID's frequency from a table of the top octave (C6-B6) in 1/64 semitones, shifted right an octave at a time (`tools/deepnote_tab.py`: PAL and NTSC tables, the machine's copied at the start).
- **Start** (0-4 s): random pitches between G3 and G4 (196-392 Hz), each with a random-walk speed, kept in the band.
- **Glide** (4-16 s): towards the voice's tone by (tone - pitch) / 2^k a tick, k from 9 down to 2 (the cluster first drifts, then sweeps apart); the wandering dies away; from 17 s each voice is exactly its tone.
- **The chord**: D1 D3 D5 D2 D4 D6 A2 A3 A4 A5, in the order the voices take them (3 voices: three D's two octaves apart; 6: all six D's; 12 and more: the fifths too, and one F#6, the highest note, above the top D; copies detuned a few cents up and down, never the F#; the top D a little sharp). The user: "main notes on the chord are d and a. there is only one f sharp which is the highest note in the final chord".
- **Swell and fade**: each SID's low-pass filter swept open (the cutoff up faster and faster), the volume a step every 1.6 s from 6 to 15, the voices' attack 0.5 s; at 23 s the gates off (release 9 s) and the filter closing again.

## Finding the SIDs

$D400 is the first. Then every $20 of $D420-$D7E0 and $DE00-$DEE0 is tried (not $DF00-$DFFF, where the REU and the Ultimate's command interface are; not $D600 on a C128, its VDC), the screen blanked so no bad line delays a read, at most 8 found:

- **not a mirror**: a found SID's voice 3 runs (sawtooth, frequency $4000); the place's voice 3 gets the test bit; if the found one's OSC3 ($1B) then stands still for 4 raster lines, the place is that SID again;
- **a SID**: the place's own OSC3 stands still under its test bit, then, let go at $4000, rises by 8-24 a raster line (about 16) for 7 lines. Open bus does neither. **Or** it answers SYSINFO's test (`common/sidfind.inc` `sid_model`: OSC3 read 12 cycles after it is let go at $FFFF, $0B a 6581, $0A an 8580): since 0.04, the user: "deepnote only shows one sid (sysinfo shows 2)". On their U64 the second SID passed SYSINFO's test and not the raster one; why is not known (in VICE both pass, every model, PAL and NTSC); with both, DEEPNOTE finds what SYSINFO finds, and more places.

A raster line is the same time whatever the CPU's speed, so the raster test works with the U64's turbo on (the 12-cycle one does not). An Ultimate 64 maps its sockets and UltiSIDs wherever its menu says; they are found there. The Ultimate's own configuration (through the command interface) is not read. In VICE the reads are only emulated with sound on (`-sounddev dummy` makes every place read as no SID).

## The picture

A hires bitmap (VIC bank 1) in rows 3-21 between the GUI's text rows, split by a [display list](RASTER.md) in the plain rows 2 and 22, as [BOXES](CLI.md#commands). Time goes right (320 pixels in 29 s); each voice's pitch is drawn up (2 pixels a semitone), a line from its height a tick before, so the swarm draws itself and turns into the chord's straight lines. Each cell column takes its colour as it is reached: blue, purple, red, orange, yellow, white at the climax; the chord's columns shimmer (a row a tick, white and yellow), then fade to brown and grey. At the climax "DEEP NOTE" in three expanded sprites (letters from chars14_mac), glowing, fading with the sound.

**Feedback** (development builds, [FEEDBACK.md](FEEDBACK.md)): the `@` in the title bar's corner, C= + B or C= + @: stopped, the screen text meanwhile (the display list's stores to $DD00, the VIC's bank, would also set the serial bus's lines and break FBLINE's LOAD: a list without them then).

24 voices take a little over a frame at the glide's fastest: the main loop counts the frames gone (up to 2) and catches up, so the piece keeps its time (VICE: 50 ticks a second, PAL and NTSC).
