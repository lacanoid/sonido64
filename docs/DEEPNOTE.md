# DEEPNOTE: the deep note on every SID

**DEEPNOTE** 0.15 (`cmds/deepnote.s`, DEEPNOTE.R64 in DEMOS on the .d81 and the .d64; first built 2026-12-18) plays the [deep note](https://en.wikipedia.org/wiki/Deep_Note) on every SID found: many voices starting at random pitches in a narrow band, wandering, then gliding apart into a wide chord over several octaves, swelling, holding, fading, while a picture draws it. Our own synthesis of the technique, 28 seconds (42 with SLOW). Keys and buttons: [CLI.md](CLI.md#commands), and below.

## The sound

- **Voices**: every voice of every SID found (3 a SID; 1 SID 3 voices, 2 6, 4 12, 8 24), all sawtooth unless [another wave](#buttons-011) is chosen. Voice *v* is voice *v / n* of SID *v mod n*, so each SID (left or right, as the machine wires them) gets low and high tones.
- **Pitch**: semitones from C1 in 8.8 fixed point, a tick (1/50 s, PAL and NTSC alike). The SID's frequency from a table of the top octave (C6-B6) in 1/64 semitones, shifted right an octave at a time (`tools/deepnote_tab.py`: PAL and NTSC tables, the machine's copied at the start).
- **Start** (0-4 s): random pitches between G3 and G4 (196-392 Hz), each with a random-walk speed, kept in the band.
- **Glide** (bars 3-4, 8-16 s): towards the voice's tone by (tone - pitch) / 2^k a tick, k from 9 down to 2 (the cluster first drifts, then sweeps apart); the wandering dies away; from 16.4 s each voice is exactly its tone.
- **The chord**: D major, only slightly (the user: "the chord deepnote settles into should definitely be a d major, with static f# at the top, so that it is only slightly major. d and a tones should cover the entire range and d should be specifically low"): D1 D3 D5 D2 D4 D6 A2 A3 A4 A5 in the order the voices take them, and always one F#6, static, the highest note (the last voice, up to 11; from 12 voices voice 10); copies detuned a few cents up and down, never the F#; the top D a little sharp.

  | SIDs | voices | the chord |
  |---|---|---|
  | 1 | 3 | D1, D3, F#6 |
  | 2 | 6 | D1 D3 D5 A2 A4 F#6 |
  | 3 | 9 | D1-D6, A2 A3, F#6 |
  | 4 and more | 12-24 | D1-D6, A2-A5, F#6, the copies |

- **No arpeggio** (since 0.12).
- **The score** (0.12, the user: "the piece is exactly 8 bars long, at 60 BPM, which makes it last approx 32 seconds ... wandering: 2 bars / observe crescendos in the score. mf in 3rd bar, fff in 6th bar"): bars 1-2 the wandering, 3-4 the glide, 5-6 the chord, 7 the fade; 28.0 s on PAL and NTSC. (0.13, the user: "it is too long. shorten the deep note section (bars 6-8) by one bar"; 8 bars before.)
- **Swell and fade**: out of nothing: the voices start one after another (75 ticks), attack 8 s, the filter nearly closed; the volume 3 at the start, 8 (*mf*) in bar 3, 15 (*fff*) as bar 6 begins, the filter open then. Each SID takes its step in its turn (a SID has one volume for its three voices). In bar 7 the voices let go one after another (release 3 s), the filter closing. Measured in VICE (loudness a second, 1 SID): 23, 155, 417 ... 1387 (bar 3) ... 2868 (bar 5) ... 3700 (bar 6), then to nothing.

## Buttons (0.11)

- **PLAY, one toggle** ([GUI.md](GUI.md), Toggle buttons): stopped, `▶ PLAY`; a click, P or SPACE plays a **new** random start (the cluster different each time: what AGAIN did, the button's most-used meaning). Playing, lit, `■ STOP`: a click, P, SPACE or S lets the voices go. The same start again (the old PLAY) is the right button on it, SHIFT+P or R (*replay*); A, a new start, kept as a key. When the piece ends by itself the button goes out, `▶ PLAY` again. A fixed 6 cells in both states. The glyphs are DEEPNOTE's own, in its copy of chars14_mac at the spare $E0 (▶) and $E1 (■), loaded with the font ($3F00-$3F0F): no other program's font changes.
- **The SIDs' row, a toggle each** (in place of a SIDS button): a click on an address, or keys 1-8, lights it (it plays) or puts it out; any set, the voices spread over the lit ones (3 each); the last lit one stays (`KEEP ONE SID` in the status line). Playing, the piece starts again at once (the same start) with the new set, so the change is heard; stopped, the next PLAY takes it.
- **The time** (0.12), `SS:FF` at the bar's right end: seconds and frames (50 or 60 a second) while it plays; it stays when the piece ends (28:00).
- **The waveform** (0.15): triangle, sawtooth, pulse, noise as a row of pictures, the one that plays lit, as the drive selector; a click, or W for the next. Heard at once in the voices that sound. Sawtooth at the start.
- **SLOW**'s S is now part of the button (a click on it, lit with it), as SIDS' was; the bar `  ▶ PLAY   SLOW`, then the four waves (0.15).

## Finding the SIDs

$D400 is the first. Then every $20 of $D420-$D7E0 and $DE00-$DEE0 is tried (not $DF00-$DFFF, where the REU and the Ultimate's command interface are; not $D600 on a C128, its VDC), at most 8 found, by `common/sidfind.inc`, every program's search since 0.12 ([SYS.md](SYS.md#finding-the-sids)):

- **not a mirror** (`sid_mirror_of`, with `SID_ANY`): each found SID's voice 3 runs with noise; the place's voice 3 gets the test bit; if the found one's OSC3 ($1B) then stands still for 8 raster lines, the place is that SID again;
- **a SID** (`sid_model`): OSC3 read 12 cycles after it is let go at $FFFF, $0B a 6581, $0A an 8580.

**All at 1 MHz** (0.06): the U64's turbo ($D031) off for the search, as SYSINFO (no `H`) runs, two raster lines for the speed to take, then put back; the screen blanked (no bad line delays a read). (0.04-0.05 ran their own tests at the turbo's speed and found only one SID on the U64, where SYSINFO found two.) An Ultimate 64 maps its sockets and UltiSIDs wherever its menu says; they are found there; its configuration (through the command interface) is not read. In VICE the reads are only emulated with sound on (`-sounddev dummy` makes every place read as no SID).

## The picture

A hires bitmap (VIC bank 1) in rows 3-20 (18 rows, 8 lines kept for the shake) between the GUI's text rows, split by a [display list](RASTER.md) in the plain row 2, as [BOXES](CLI.md#commands). Time goes right (320 pixels in the piece); each voice's pitch is drawn up (2 pixels a semitone), a line from its height a tick before, so the swarm draws itself and turns into the chord's straight lines. Each cell column takes its colour as it is reached: blue, purple, red, orange, yellow, white at the climax; the chord's columns shimmer (a row a tick, white and yellow), then fade to brown and grey. At the climax "DEEP NOTE" in three expanded sprites (letters from chars14_mac), glowing, fading with the sound.

**The shake**, while the final part plays, like an earthquake: a new place every frame, from the raster IRQ (a 16-bit xorshift for the random). y: the picture 0-7 lines down in the 152 lines between the plain rows 2 and 21, 4 at rest; above it g lines, below it 8 - g, without bad lines (FLD, YSCROLL changed a line at a time) and black (the VIC's idle byte, $3FFF, $FF). 25 rows of 8 lines leave no line spare, so the 8 lines cost a text row: the picture is 18 rows, and the SIDs' row and the status line are SCREEN's rows 22 and 23, shown as the screen's 23 and 24; the title bar and the bottom rows stay. x: $D016's fine scroll 0-7, stored in the horizontal blank at the ends of lines 75 and 226 (`sh_hb`), 40 columns throughout (the border not shrunk). The scroll's gap at the left shows the last colour the VIC read: after row 2 its paper, white (so line 75 is always an FLD line, g 1-7, and the scroll changes at its end), else black; the picture's right pixels go under the border. The store's timing: it must come before the next line's bad line (76 at g 1; 227), else that line starts with the old scroll, and the pointer's sprite DMA takes cycles on lines 71-75; so the line's start is found by a tight wait, the sprite's 5 cycles taken off on its lines, the store at cycles 59-65 whatever the pointer does (PAL and NTSC). The title's sprites move with it. How hard (0.12): 16 levels in quarter pixels, from 14.7 s up to full as bar 6 comes (20 s), then out to nothing by the end; each frame the direction turned (3 times in 4), near the full level now and then a jolt to 4.

**The close box** quits, in a FEEDBACK build too (0.07-0.08 fixed it there, and the buttons with it).

**Feedback** (development builds, [FEEDBACK.md](FEEDBACK.md)): the `@` in the title bar's corner, C= + B or C= + @: stopped, the screen text meanwhile (the display list's stores to $DD00, the VIC's bank, would also set the serial bus's lines and break FBLINE's LOAD: a list without them then; 0.08: its 25 rows unshifted, so the SIDs' row and the status line a row higher meanwhile).

**Memory** ([ROOM.md](ROOM.md)): the program $0801-$37FF (to $324C in 0.11, 1459 bytes left), the font loaded at $3800-$3EFF, our six glyphs $3F00-$3F2F (▶, ■, the four waves) (the file is padded to it), the variables in bank 1 after the voices' (`VARS`), from $54E8; the rest of bank 1 in `cmds/deepnote.s`.

24 voices take a little over a frame at the glide's fastest: the main loop counts the frames gone (up to 2) and catches up, so the piece keeps its time (VICE: 50 ticks a second, PAL and NTSC).
