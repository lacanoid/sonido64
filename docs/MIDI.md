# MIDIPLAY, a MIDI player

**MIDIPLAY** 0.37 (`cmds/midiplay.s`; on the .d81, the .d64 and the MIDI disk) plays standard MIDI files on one to eight SIDs (3 to 24 voices), with the instruments of a KLANG library ([SOUND.md](SOUND.md#instrument-libraries)): layered and chained sounds, exact timing, a track list to mute, solo and change sounds, visualizers, a staff, and a cache of converted files in the REU. An app of the system ([APPS.md](APPS.md)); the first build was 0.01 (2026-12-11).

## What it does

- **Runs** from a shell: `MIDIPLAY "NAME"` or `MIDIPLAY NAME` plays the file (the arguments as [SHELL.md](SHELL.md#arguments) has them); `MIDIPLAY` alone opens the window. The files come from the drive it was loaded from; the drive's own message (`62,FILE NOT FOUND`) on the status line when one is missing.
- **Buttons** (row 1, clicked with the 1351 mouse in port 1, or their letters): **OPEN** (O, C= + O: the file chooser), **PLAY** (P: from where it stopped; after the end, from the start; while it plays the button is a lit **STOP**, one toggle, 0.35), **REWIND** (W, HOME: to the start, playing on if it plays; 0.35), **LIB** (L: another instrument library, chosen), **QUIT** (Q, C= + Q, the close box). SPACE and RETURN (fire on a joystick in port 2) play and stop; S and RUN/STOP stop, and stopped already, go back to the start. A click on the bar goes there ([Seeking](#seeking)), `:` and `;` a cell back and on. After OPEN the drive stays in the file's folder, where the chooser opens again; `NAME.IN64` is looked for there, GM.IN64 there and in run64's folder.
- **VOL and SPEED** (0.33): the volume, 0-15, and the speed, 0.50-2.00, beside the tempo and the SIDs: [below](#vol-and-speed-033).
- **Reads** standard MIDI files of type 0 and type 1 (up to 16 tracks) from the drive byte by byte, each track converted as it comes into a compact form in memory (below: Memory): the header checked, every `MTrk` chunk converted (other chunks skipped). Type 2 and SMPTE time are refused with a message ("TYPE 2 OR SMPTE: NOT PLAYED"). Running status (cancelled by sysex and meta events), notes off as note on with velocity 0, program changes, CC 120 and 123 (all notes off), the tempo (`FF 51`) and the end of a track (`FF 2F`); sysex and the other meta events skipped by their length. A track that runs past its chunk or the file ends there.
- **Timing, exact**: the ticks are counted from the frame's length in microseconds (19950.307 on PAL, 16715.116 on NTSC), each note's gate written at its eighth of a frame by CIA 1's timer: [Timing](#timing-027).
- **SIDs**: at the start MIDIPLAY looks for every SID ([SYS.md](SYS.md#finding-the-sids), `common/sidfind.inc`); all of them play (0.36; two at most before), up to 8: voices 1-3 on the SID at $D400, 4-6 on the second and so on, each SID with its own filter. The SIDS line says what was found (`1 $D400`, `2 $D400 $D420`, `4  12 VOICES`). On a U64 the others (UltiSIDs, a chip in a socket) may be at any address the search tries. A channel's pan (CC 10) does not choose the SID.
- **Voices**: a note on takes the voice already playing its channel and key, else the free voice let go longest ago, else a held layer's (the layer dropped), else the oldest held note's ([SOUND.md](SOUND.md)). An instrument with layers then gives each layer a voice of its own, only one free or let go: a layer never cuts a held note, and is dropped when there is none. A note off lets go of all its voices. A note off clears the gate only, so the release sounds. Hard restart of one frame: the note on writes the pitch, the pulse width, AD `$0F` SR `$00` and the test bit with the gate off; the next frame the instrument's AD, SR and waveform with the gate. Channel 10's notes off are not waited for (a drum ends with its decay).
- **Sounds**: from an instrument library ([SOUND.md](SOUND.md#instrument-libraries)): `GM.IN64`, the General MIDI set on the disk (`data/instruments/gm.s`, made by `tools/instruments.py`), is read at the start; LIB reads another. A program change chooses an instrument through the library's banks (bank select, controllers 0 and 32, taken at the next program change; a bank the library lacks plays as bank 0); channel 10 plays the instrument of its kit (chosen by the program on channel 10, else kit 0) at its note. Every byte of an instrument plays: the wave table, vibrato, the pulse sweep, glide and legato, the filter (one a SID, shared by its voices) and its sweep, the hard restart ([SOUND.md](SOUND.md#an-instrument-the-second-proposal-16-bytes)). Without a library ("NO GM.IN64: BUILT-IN SOUNDS") a small set built in plays: a sound for each General MIDI family (the program / 8) and noise drums.
- **A file's own sounds** (0.25): opening `NAME.MID`, MIDIPLAY reads `NAME.IN64` from beside it (the same drive) into LIB in place of the default library, after the file is converted; SOUNDS then shows `NAME.IN64`. NAME is the file's name without `.MID`, cut to 11 letters, as a name with `.IN64` has to be on the disk (16): `TOCCATAFUGUE.MID` looks for `TOCCATAFUGU.IN64`. Not there, it costs one OPEN and the drive's answer (62, read, nothing shown), and the default stays; it is read again only when a file's own was in LIB, so going from a piece with its own sounds to one without brings the default back. The same piece again (the same name in LIB) is not read again. A file that is not a library: the default. **The default** is `GM.IN64` from MIDIPLAY's own drive, and **LIB** chosen by hand makes its choice the default: a file's own still wins for its piece (its sounds were made for it), and the next file without one goes back to LIB's, not to GM. **The REU's cache** needs no key for it: the compact events keep the program changes, not instruments, and the library is looked up as they play, so a file from the REU plays with whatever LIB holds. Made in KLANG, or as variants of GM's by `tools/piece_in64.py`, as `ACID.IN64` (a squelchier 303: resonance at the top, the cutoff falling faster, a glide; a softer pad) and `AMBIENT.IN64` (slower, longer pads, one filtered, one a sweeping pulse; ringing bells) (`tools/electro_midi.py`'s pieces; not on the disk since 2026-12-25).
- **The screen** (ROM font, as LISSAJOUS): the file, its type, tracks and TPQ, the tempo in bpm, the time played, the library, a bar of how far (the ticks played of the longest track's), the SIDs found, the voices (three rows, six with a second SID: the note, `C-4` or `F#3`, the channel, HELD or OFF, the instrument's name, the one it has now in a chain, and `LAYER n` for a voice that plays a layer of the note on voice n; then `>1` or `>2` when the voice's chain has gone on to its first or second step), and a piano keyboard of 38 white keys (C2-E7) with the held notes lit, each voice in its colour (`COL_SEL`, `COL_ON`, `COL_VOICE3`; the second SID's `COL_POINTER`, `COL_BTN`, `COL_TRACE`; then the same six again). With **more than two SIDs** the voices are in columns of six, numbered 1-9 and A-O: the note, the channel and, up to four SIDs (two columns), nine letters of the instrument; a held one is lit. Drawn by the main loop; the IRQ only plays. This is the **VOICES** tab; the tab bar at the bottom (row 23, [GUI.md](GUI.md#the-tab-bar-row-23-a-programs-views)) has a second, **TRACKS**: the track list (below). V and T choose them, or a click. **R** in either: the raster's lines, the player's time in a frame (below). **G** (or GFX): a visualizer in place of the voices and the keyboard ([below](#visualizers-027)). In the VOICES tab, at the right of the information, **a staff with the notes that sound** ([below](#the-staff)).
- **Out of voices**: when a note has to take a voice from a note still held, cutting it short, MIDIPLAY counts it and shows `OUT OF VOICES: n` on the TIME line: the music wants more voices than there are (each SID gives three). A cut is counted at the frame's end, and not if the cut note's own note off comes in the same frame (a file may send a chord's next notes before the last chord's offs on the same tick). Layers are given up first: a layer that finds no free voice, or whose voice a new note takes, is counted apart, `n DROPPED` on the row under the bar; the note itself still sounds.
- **The track list** (the TRACKS tab): below, [The track list](#the-track-list-mute-solo-another-sound).

## Memory (since 0.05)

MIDIPLAY switches BASIC's ROM out for the whole run (R6510's LORAM bit; the KERNAL and the I/O stay in: MIDIPLAY, its file chooser and the instrument engine never call BASIC), so $A000-$BFFF is plain RAM; QUIT switches it back ($01 as it was). RUN/STOP + RESTORE needs nothing: the KERNAL's NMI calls IOINIT, which puts $01 back, before it goes to BASIC. So it writes the RAM under BASIC: its letters are `+PNCEIDAGKJH #TEBR` ([SYS.md](SYS.md#the-letters): B UNDERBASIC, E its variables at $C000, R the REU's cache).

| Where | What |
| --- | --- |
| $0801-$3FBF | the program (to $3EFF with MP_VIS) |
| $3F00-$3FBF | (MP_VIS) the staff's three sprites |
| $3FC0-$3FFF | the mouse's pointer (a sprite: in the VIC's first 16 KB, so loaded with the program) |
| $4000-$5C9F | the tables: the built-in sounds, the texts, the code that reads a library, most of the conversion's, the track list's, the list of sounds', the timing's and the pointer's IRQ code; in a FEEDBACK build the feedback line's ([FEEDBACK.md](FEEDBACK.md)) |
| $5CA0-$65FF | the variables (24 voices' since 0.36: 2.4 KB); without MP_VIS from $5D20 |
| $6600-$A5FF | the compact events of all tracks (MBUF, 16 KB; 19310 bytes before 0.36, whose events are smaller); a longer song's are in the REU ([below](#how-large-a-file-can-be)) |
| $A600-$A6FF | more variables (VARS2: the MIDI parser's, the line editor's, the keyboard's, the cuts'; cleared at the start) |
| $A700-$BFFF | the instrument library (LIB, 6400 bytes, the last 32 where each 16th name begins: `GM.IN64` is 5965, [SOUND.md](SOUND.md#for-the-midi-disk-2026-12-13)) |
| $C000-$CBB3 | the file chooser's variables (EDITOR, [SYS.md](SYS.md#the-letters): free while MIDIPLAY runs; 128 files listed at most); while no chooser runs, the loader's and the visualizers' (the overlay, below); then the default library's name and drive |
| $57-$5A, $FB-$FE | zero page beside the main loop's $22-$29: the engine's `sidp` (BASIC's, its ROM out), the track's place and the instrument |

**The compact form.** The file is not kept: as it is read, each track becomes a stream of items, each a wait and an event, keeping only what MIDIPLAY plays. Velocities (but velocity 0, a note off), other controllers, pitch bend, aftertouch, sysex and the other meta events are left out, and their waits added to the next item's.

| Bytes | Meaning |
| --- | --- |
| `D` ($00-$E3), `N` | wait D ticks, then the note byte N |
| `$E4`-`$E8`, `N` ... | (0.36) the track's last wait again, then 1-5 note bytes at once |
| `$E9`, `$EA`, `N` ... | (0.36) no wait, 2 or 3 note bytes at once |
| `D` ($F0-$FD), `L`, `N` | wait (D - $F0) × 256 + L ticks (up to 3583; 228 and more), then N |
| `$FE`, `L`, `H` | wait H × 256 + L ticks, nothing else (longer waits, and the wait before an escape) |
| `$FF`, `K`, ... | an escape, no wait: K $00-$0F the track's channel from now; $10 P a program change; $11 V, $12 V bank select (CC 0, CC 32); $13 all notes off (CC 120, 123); $14 L M H the tempo; $15 the track's end |
| the note byte N | $00-$7F a note on of that key, $80-$FF a note off of key N - $80, on the track's channel |

A note costs 2 bytes where the file has 3 or 4: `90 3C 64` after a delta of 96 becomes `60 3C`. A channel escape comes only when a track's channel changes: once in most type 1 tracks, often in a type 0 file with several channels. Each track ends with `$FF $15`, after the waits left, so a track's length (the bar of how far) is the same as before.

**What fits**: 16 KB of events (63 with a REU), about 5000 notes. The two forms of 0.36 save a fifth where notes come together or at even steps (AMERICAN 19,298 → 15,592, TROLDHAUGEN 15,911 → 11,672, RICERCAR6 12,658 → 10,619), little in a sequencer's uneven ones (AIRPORT grows, 12,409 → 13,491). Checked: every event of six files, MBUF against the file. Measured before 0.36 (the file → the compact form):

| File | Raw | Compact |
| --- | --- | --- |
| `INVENT4.MID` (type 1) | 3793 | 1804 (48%) |
| `KUNST13R.MID` (type 1) | 10853 | 5165 (48%) |
| `PRELUDE.MID` (type 0, 2 channels) | 4327 | 2748 (64%) |
| BWV 810, the prelude (type 1, a sequencer's file) | 26695 | 13286 (50%) |
| a test file of notes with running status (type 1) | 36909 | 23243 (63%) |

So files written with a status byte on every event fit up to about 45 KB, those with running status up to about 30 KB. A longer one: "OVER 16 KB, 63 WITH A REU" (MIDIPLAY stops reading there and plays nothing). How long reading takes: below.

**Next**: a channel's pan choosing the SID (CC 10, the U64's stereo), the sustain pedal (CC 64), notes that found no voice waiting in a reserve (as Cynthcart does), a position to start from, files longer than the buffer (the REU, or the RAM under the KERNAL).

## The track list: mute, solo, another sound

The **TRACKS** tab (T, CRSR right, or a click on it in the tab bar; V, CRSR left or VOICES goes back):

```
 CH TRACK      SOUND            VOICES
 01 ONE        GRAND PIANO      1
 02 TWO       *FRETLESS BASS     2 4   M
 10 TRACK 04   DRUMS              3    S
 SPACE MUTE X SOLO  I + - SOUND  F FILE
          VOICES       TRACKS
```

- **A row a MIDI channel** that has notes in the file (1-16, in order; channel 10 the drums), up to 16 rows: the channel, **the name of its track** (its first 10 letters, upper case, given to the channel of the track's first note; a type 0 file's one name is the song's, not shown): the track's Track Name (`FF 03`), else its Instrument Name (`FF 04`), else its first Text (`FF 01`), an empty one as none, whichever comes before the track's first note; a track with none shows **`TRACK n`**, its number as sequencers count (the file's first track, the tempo's, is 1). Kept in `ch_name` (160 bytes in the variables, not in MBUF) and `ch_used`. Then `*` when its sound is chosen here, the instrument it plays now (its name in the library, 16 letters; the drums' DRUMS), **the voices** playing it, and in the last column `M` (muted) or `S` (solo; MUTE, SOLO before 0.36). The row chosen is cyan, a muted one grey.
- **The voices**: a cell for each SID voice (columns 32-34, to 37 with a second SID; with more, the first six playing the channel, side by side, as 1-9 and A-O), the voice's number in it while the voice plays the row's channel, in the voice's colour (the keyboard's: voice 1 cyan, 2 green, 3 light blue, 4-6 red, grey, blue) while the note is held, in the row's colour while it is let go and fades. A layered sound shows all its voices, a drum hit the voice it took. Drawn every frame from the voices' state (`v_state`, `v_ch`).
- **Per channel, not per SMF track**: muting acts on what is played, and what is played is a channel (a type 0 file has one track and up to 16 channels; in a type 1 file a track is usually one channel, and its name shows on that channel's row). Tracks would be better only for files whose tracks share a channel (two parts on one channel, e.g. left and right hand): they could not be muted apart. Rare; and a channel row covers both.
- **Keys** (in this tab): CRSR up/down choose a row; **SPACE**, **RETURN** or **M** mutes it or not (fire on a joystick in port 2 too); a click on a row chooses it and does the same (a click on its sound opens the list of sounds, below); **I** the list of sounds; **X** plays it alone (**SOLO**: every other channel muted; X on it again: the mutes as before); **+** and **-** step its instrument through the library's (wrapping), at once, **F** gives it the file's own again. **1-9** and **0** mute channel 1-9 and 10, or not, in both tabs. P plays and stops, S and RUN/STOP stop (SPACE mutes here). O and L work as in VOICES and come back to TRACKS.
- **Mute**: a muted channel's notes are not started (the IRQ's `note_on` looks at `ch_mute`, one byte a channel); muted while it plays, its held notes are let go at once (as an all-notes-off on it: their release sounds). Nothing else changes: unmuted, the same notes as before.
- **Another instrument**: chosen here, it is the channel's from then on (`ch_ovr`, taken by `chan_resolve`): the file's later program changes on that channel are ignored while it is chosen, F gives the file's back. The notes sounding keep theirs; the next ones play the new one. Not for channel 10 (the drums play their kit's). LIB (another library) gives every channel the file's again.
- **The list of sounds** (a panel since 0.35; its close box, or a click on the track already chosen, closes it, as the left arrow key does): **I**, **CRSR right** or a click on a row's sound opens it at the right, over the names, the voices and M/S (a muted row stays grey): a bank of 16, numbered 01-16 as on a synth, the one the row plays lit; above them the banks' letters, `A` to `O` as far as the library goes (0.36; the user: "user can select bank and/or patch in the bank, which is quick and easy and familiar from synths"): `C05` is sound 05 of bank C, instrument 2 × 16 + 4. A to H are General MIDI's 128, two of its groups of eight a bank (C: basses, strings). The rows beside the panel show the number in place of the name (`KIT` the drums). In it CRSR up and down (+ -) choose, **F3** and **F5** or a click on a letter a bank, the same place in it (`C05` to `D05`); each one chosen is the channel's at once, so it is heard while the music plays. **RETURN**, **SPACE** (fire), **CRSR left** or a click on a name takes it, **RUN/STOP** or **<-** gives back the one it had, **F** the file's own. The keys are then the tracks' again and the panel stays, showing each row's sound (a click on a row only chooses it; F3, F5, the letters and the wheel over the panel work on that row's sound); **<-** or **T** closes it. Not for channel 10 (the drums play their kit's). The built-in sounds (no `GM.IN64`) are listed the same way.
- **Reset** at each file loaded: no mutes, no solo, the file's instruments, the first row chosen.
- **Kept in the REU** with the file (the cache, below): the channels with notes and the names are in the slot's head (176 bytes more: 244 of its 256), so a file from the REU has its list at once. The head's mark (`$BB` since 0.36) changes when the head's layout does, so a copy kept by an earlier MIDIPLAY is read from the disk once more.
- **Playing as before**: nothing muted and nothing chosen, the SID's registers are the same as before every frame (VICE, TOUR and CHASE, 400 frames each, byte-identical to the build before).

## The raster's lines (R, 0.19)

**R**, in either tab, turns on and off a view of the player's time in a frame: while on, the border is green (`COL_ON`) while the IRQ's part of the player runs, a band from line 251 (`IRQ_LINE`, the bottom border) down, as long as it takes; and the title bar shows `RASTER LINES n`, the most raster lines (63 cycles each on PAL, 65 on NTSC; 312 or 263 a frame) it took in the last 16 frames, counted from line 251 to its end (it may run on past the frame's last line into the next frame's top; counted on). What is timed: `voices_frame` (each voice's instrument engine: the wave table, vibrato, sweeps, the filter) and `play_frame` (the ticks and each track's events, the notes started); not the KERNAL's keyboard scan and clock, which follow. R again: the title bar and the border as before. With the preference "activity on the border" ([PREFERENCES.md](PREFERENCES.md)) R is on from the start; loading, the border's colour steps up each 256 bytes read.

Measured in VICE (x64sc 3.8, PAL, one SID, CHASE.MID): about 17 lines stopped (3 voices fading), 25-50 a frame playing, and peaks of 110-160 lines on the frames with several notes on at once (about one frame in three in its fast part): a note on (the voice chosen, the instrument looked up and set up) costs far more than a frame of the engine. Where to make it faster, when needed: those frames.

## Timing (0.27)

"check the timing on music driver. this is very important and should be tight" (the user, 2026-12-14). Up to 0.26 every gate waited for the frame: an error of up to a frame (20 ms PAL, 17 NTSC), and a slow drift from the frame's length rounded to whole microseconds.

**How it works now.** The raster IRQ (line 251) restarts CIA 1's timer A, which then gives four slots a frame (`NSLOT_SH` 2; eight in 0.27-0.28, below). `play_frame` counts the frame's ticks a slot at a time (`acc` += FRAME_US × TPQ each) and keeps the tick each slot reached (`sb`); each note on and off gets its slot (`ev_slot`). The engine (`voices_frame`, next frame) makes everything ready: the frequency, the pulse, the filter written, the attack/decay, sustain/release and the control byte with the gate kept per voice. The timer's IRQ (`tirq`) only copies those three bytes (AD, SR, then the gate) at the note's slot; a gate off waits as many frames as its gate on did (the hard restart), so notes keep their length. The visualizers and the screen run in the main loop: they read the voices' state and never hold the IRQ up. The frame's fraction of a microsecond (79/256 PAL, 30/256 NTSC) is added up, a microsecond more when it is full: no drift (0.08 ppm in a 10-minute model, the rest the clock's own). The latency is constant, about two frames (44 ms PAL, 37 NTSC). On NTSC the engine still skips every sixth frame (50 steps a second); the gates do not.

**Measured** in VICE (x64sc 3.10, the gate writes logged with the cycle counter, 20 s, against the MIDI times from the file), the error of each gate around the constant latency, before and with the slots (eight of them):

| | 0.26 gate on | 0.26 gate off | 0.27 gate on | 0.27 gate off |
| --- | --- | --- | --- | --- |
| TECHNO (steady beat), PAL | ±10 ms (sd 6.0) | | ±1.9 (sd 0.75) | ±0.4 |
| TECHNO, NTSC | ±20 (sd 9.0) | | ±1.1 (sd 0.60) | ±0.9 |
| CHASE (dense), PAL | ±10 (sd 5.8) | ±20 (sd 8.6) | ±2.0 (sd 0.73) | ±2.1 (sd 0.72) |
| CHASE, NTSC | ±20 (sd 8.8) | ±20 (sd 10.9) | ±2.1 (sd 0.63) | ±1.2 (sd 0.61) |

Drift: 0.26 PAL 0.9 ms a minute late, NTSC 3.2 ms a minute early; since 0.27 none measurable.

**Four slots a frame (0.29)**. The count is a build constant (`NSLOT_SH`: 2, 4 or 8 slots); measured as above (VICE 3.10, 20 s, the gate error around the latency; the IRQ's cycles a frame, mean/most, `voices_frame` + `play_frame`, and `tirq` about 100 cycles each slot):

| slots | CHASE gate on, PAL / NTSC | latency PAL | BOURREE PAL cycles | ELECTRO PAL cycles |
| --- | --- | --- | --- | --- |
| 8 (0.27) | ±2.0 (sd 0.73) / ±2.1 (sd 0.63) | 43.8 ms | 6838/14490 + 8 tirq | 3569/9878 + 8 tirq |
| **4** | ±2.7 (sd 1.44) / ±2.2 (sd 1.22) | 45.0 | 5878/12768 + 4 | 2655/5455 + 4 |
| 2 | -2.6 .. +7.6 (sd 2.91) / ±4.2 (sd 2.42) | 45.0 | 5321/12048 + 2 | 2359/8036 + 2 |

Four halve the timer's IRQs and take about 1500 cycles a frame less (`play_frame` adds up the ticks once a slot), the gates a little looser (6 of CHASE's 294 gate offs over 4 ms on PAL, none on NTSC), no drift: well under a frame. Two are too loose (183 of 513 gate ons over 4 ms). A slot with nothing due already costs only the loop over the voices (`tslots`).

**With the visualizers on**, and with the pointer moved in the raster IRQ (`mouse_frame`, [GUI.md](GUI.md#input-devices)): the same gate times, within the runs' own spread. The dense files' peaks are within the frame (R: up to 160 lines PAL, 213 NTSC).

## VOL and SPEED (0.33)

"we will also like to add two controls to midiplay, one for volume and one for playback speed (0.5 - 2.0)" (the user, 2026-12-19). In the VOICES tab, right of the tempo and of the SIDs:

```
 TEMPO  152 BPM     SPEED - 1.00 +
 SIDS   1 $D400       VOL -   15 +
```

The look of the options dialog's numbers ([GUI.md](GUI.md#shared-code-and-building-blocks)): `-` and `+` small buttons, a click on one or on the cell after it a step. Keys: **+** and **-** the volume (in VOICES; in TRACKS they still step the row's sound), **,** and **.** (or **<** and **>**) the speed, in both tabs. No wrapping: at 0 or 15, 0.50 or 2.00 a step further does nothing. Both are kept while MIDIPLAY runs, from piece to piece, in the code itself (`instr_vol`, `spd_i`: no variable bytes left); MIDIPLAY has no settings of its own on the disk, so the next start is 15 and 1.00 again.

- **VOL**: the SIDs' master volume, the low nibble of $D418 (each SID's), the filter's bits kept: the engine writes `f_mode` OR the volume (`filt_write` in `common/instr.inc`, whose `ORA #$0F` became the variable `instr_vol`: KLANG byte for byte the same), and a change goes to every SID at once (`vol_put`). Not by scaling the sustain or the velocities: that would change the sounds' shapes, cost on every note, and MIDIPLAY keeps no velocities. **A piece's own volume**: the conversion leaves CC 7 out with the other controllers (Memory, above), so nothing in a file changes the volume and VOL is not overwritten; a channel volume from CC 7, if ever, would scale the notes under VOL.
- **SPEED**: 0.50 0.60 0.70 0.80 0.90 1.00 1.10 1.25 1.50 1.75 2.00, in twentieths (m: 10 ... 40, all exact). The tempo is scaled, the pitch not. How: [Timing](#timing-027)'s sum a slot, `fstep` = FRAME_US x TPQ, becomes **fus** x TPQ, fus = FRAME_US x m / 20 the piece's microseconds a frame (FRAME_US / 5 is whole, 3990 PAL and 3343 NTSC: fus = that x m / 4); `spd_apply` (two mul16) at each load and each step, the ticks' remainder (`acc`) kept, so a new speed goes on from where it is, no jump. At 1.00 the same numbers as before, to the bit; elsewhere fus is rounded down (under 33 ppm) and the frame's fraction of a microsecond (Timing) is not scaled (15 ppm x the change). **TIME** is the piece's time (fus summed: at 2.00 it runs twice as fast), the bar is the ticks', **TEMPO** the piece's bpm.
- **Not taken**: counting m/20 of a tick at each tick (about 30 cycles every tick at every speed, 1.00 too); scaling fstep costs nothing at 1.00 and is exact.
- **Measured** (VICE x64sc 3.10, the cycles from the first `play_frame` to the song's end, `gates_off`; GROOVE.MID, 56.54 s by its own times; .d81 with xdos64 and a REU and without, the plain .d64, the same to a few hundred cycles; TIME 00:56 at the end at every speed):

| GROOVE.MID | 0.50 | 1.00 | 2.00 | ratios |
| --- | --- | --- | --- | --- |
| PAL, cycles (frames) | 111,394,101 (5668) | 55,688,963 (2834) | 27,836,983 (1417) | 2.0003, 2.0005 |
| NTSC | 115,650,953 (6766) | 57,818,093 (3383) | 28,911,759 (1692) | 2.0003, 1.9998 |

  AMERICAN.MID (PAL, .d81 with xdos64): 594,247,634, 297,129,437 and 148,631,220 cycles at 0.50, 1.00, 2.00 (2.0000, 1.9991); TIME 05:01 at each. Changed while playing (GROOVE, `.` five times, then `,` ten), the ticks a frame go 3.32, then 6.63, then 1.66, no jump between; at 1.00 the same frames and cycles as before VOL and SPEED (2834 frames, to 50 cycles: the start).
- **Memory**: about 300 bytes of code; to make room, with MP_VIS the start's own code (`st_init`, `take_args`, `nt_conv`, `detect_system`: 488 bytes, once) is in OVINIT, past the overlay's image in the file, run where it is loaded (over MBUF, empty until the first file is read). Left: CODE 227 bytes, the tables 26; the file 90 blocks (the plain build 78).

## Visualizers (0.27)

**G** (or the GFX button) shows the next visualizer: **BARS**, **ROLL**, **SPARKS**, then the window again. Since 0.35 they have the whole screen, black to the border, and nothing else is drawn meanwhile. P, S, W, SPACE, `,` and `.` work as in the window; any other key (V, T, O ...) or a click brings the window back first. Drawn by the main loop from the voices' state (a note on: a voice whose stamp changed), in colour RAM over reversed spaces, so nothing new in the IRQ.

- **BARS**: a bar for each of the 16 channels, up to the top at a note on, falling a row a frame.
- **ROLL**: a piano roll scrolling left every second frame, each held note at its pitch (a row each 2 semitones, from C2), in its channel's colour.
- **SPARKS**: each note on throws 2 sparks up from its pitch (left to right), in its channel's colour; they fall back and fade (`*` then `.`).

<img src="img/screens/midiplay_bars.png" alt="MIDIPLAY 0.35: BARS, NEBULA on PAL" width="320"> <img src="img/screens/midiplay_roll.png" alt="MIDIPLAY 0.35: ROLL, NEBULA on PAL" width="320"> <img src="img/screens/midiplay_sparks.png" alt="MIDIPLAY 0.35: SPARKS, NEBULA on PAL" width="320">

**Size**: about 0.7 KB of code and tables; `MP_VIS=0` leaves them and the staff out. Without them a song could be no longer: they run over the file chooser's variables, not in MBUF.

**MP_VIS** (0.30, a build option: the Makefile's `MP_VIS`, 1 by default): 0 builds MIDIPLAY with no visualizers and no staff (no GFX button, G does nothing, the bar of how far its 38 columns), 725 bytes of code less. The plain disk gets that one; the .d81s the full one.

**The overlay** (0.30): with MP_VIS the visualizers, the staff and the panel of sounds (with the chord and the seeking 2.3 KB) run at $C200-$CB28, over the chooser's variables, which are dead while they run. The file carries them past the tables (over the variables and MBUF, empty at the start: the file ends near $5BD7); the start puts them at $C200 (`ov_put`, run where it is loaded); while the chooser runs they wait under the I/O at $D000 (`ov_save`, `ov_back`: FBLINE's keep, not in use then), 16 bytes at a time with the interrupts off. Room left there: 120 bytes (to `dname`, $CBA1).

## The staff

In place of the oscilloscopes of 0.30 (the user: "these staff images are cool! you should put them into midiplay as well, instead of oscilloscopes which don't work quite right anyway"): ORGEL's grand staff ([ORGEL.md](ORGEL.md), `common/staff.inc`), treble and bass, in sprites 4-6 (the pointer 7) at the right of the information, rows 3-10, columns 35-37; the bar of how far ends at column 33. In the VOICES tab only. The notes are the voices held, on every SID, without the layers and the drums. The main loop's (`staff_tick` from `draw_all`): made again when a voice's note changes, nothing in the IRQ.

<img src="img/screens/midiplay_staff.png" alt="MIDIPLAY 0.36: the staff, CHORALE on PAL" width="320">

## The chord

CHORD, on the row above the voices (0.36; `hn_tick` every 4th frame, `common/chordname.inc`, ORGEL's names in capitals: `F#MIN/A`, `C#MIN7`): from the notes held and just struck, or, when they make no chord, all those of the last beat (an arpeggio). Notes that found no voice count too; drums and muted channels do not. A name shows once found twice running, and goes after two beats without one.

## Seeking

(0.37: the wheel over the bar goes on, up, or back, down, as `;` and `:`.) `k_seek` (0.36): to the middle of the bar's cell. From the start again with the clock already there: `play_frame`'s own track loop plays every event up to it at once, note on and off turned off meanwhile, so programs, banks and the tempo are right. The time is summed at each tempo event (`sk_add`). Notes held across the place are not heard. Checked in VICE against the files' own tempo maps (ICHRUF, 9 tempos; RICERCAR6): the second right. At 1 MHz to the end of RICERCAR6 (34 KB) about 2 s.

## Loading, and the cache (0.10)

MIDIPLAY reads a file byte by byte (CHRIN) and converts it as it comes, so a load is the bus's time plus the conversion's. Measured in VICE (x64sc 3.8, PAL, stock ROMs, 2026-12-12) with a stand-in of ORFF.MID's size and shape (35,909 bytes, type 1, 11 tracks: KUNST13R's tracks three times and one of KUNST13I's; 7866 events, a status byte on each; 17,369 bytes converted), from the load's start to the music playing:

| | 0.09 | 0.10 | |
| --- | --- | --- | --- |
| VICE's virtual drive (traps: no bus, nearly the conversion alone) | 13.5 s | 6.7 s | the conversion 2× as fast |
| a 1581, true drive emulation | 84.8 s | 73.1 s | now the bus's time alone (35.9 KB at 491 bytes a second, as ISHOWSPEED reads it) |
| a 1541, true drive emulation | 96.9 s | 91.7 s | the 1541's bus is slower: most of the conversion was hidden in its waits |
| the second time, the file kept in the REU (0.10, a 1581) | | **0.5 s** | the file opened (0.37 s), its first 22 bytes read, 17 KB from the REU (a few milliseconds); with xdos64, a REU of 512 KB |

**Where the time goes** (VICE's profiler over the conversion, the virtual drive): about **173 cycles a byte** (348 in 0.09): one byte in a delta is taken as it is (no shifts) and added with its carry; longer ones a byte moved up and a bit down; the chunk's count is a DEC of its low byte (the rest only when that is 0); the status read from `STATUS` instead of a call to READST (what READST does for a drive); a note written as its two bytes at once. What is left: CHRIN (40 in VICE), the byte's way to the parser (about 42), the parsing and the writing (about 90).

**Not taken**: ACPTR called instead of CHRIN (after CHKIN the drive is already talking; CHRIN's channel dispatch skipped) saves about 27 cycles a byte (6.7 s to 5.7 s on the virtual drive), but CHRIN goes through its vector and keeps working with whatever hooks it (a cartridge's fast loader); JiffyDOS speeds both. Reading a page ahead into a buffer and parsing from it would save about 25 cycles a byte, but needs a page that is free while loading (0.33: the file API's block, with xdos64).

**With JiffyDOS** the bus is several times as fast as stock, so the conversion's CPU time counts: at about 3 KB a second byte by byte ([SPEED.md](SPEED.md)), ORFF.MID (35.8 KB) takes about 12 s of bus and 5 s of conversion; with xdos64 the file API (below) lets the conversion run at the U64's turbo speed. A second time, from the REU: under a second.

**Through the file API** (0.33, release 0.81, [FILEAPI.md](FILEAPI.md)): with xdos64 the file comes 256 bytes a call from its files library (`fb_get`, `common/fbuf.inc`; the block at $C100, LOADOV past OVBSS), the bus at 1 MHz inside the call only, so on a U64 the conversion runs at the turbo's speed; without xdos64 CHRIN as before (no room for the stub: 91 bytes left in HICODE).

**While it loads** the status line counts the KB read (`LOADING 12 KB`, each KB), so a long load is seen to go on.

**The cache.** A file converted is kept in the REU, so playing it again (after another file, or after MIDIPLAY was quit and run again) takes the time to open it and read its first 22 bytes, then 17 KB from the REU in a few milliseconds. The REU is an extra: without one, or without xdos64, MIDIPLAY loads as before.

- **Where**: only with xdos64 (its capabilities say there is a REU, and its EBR has the REU's partitions, [XDOS.md](XDOS.md#the-reu)): a partition named `MIDIPLAY` if there is one (from a bank's start, with room for the two slots: 172 pages), else the REU's first bank, when no partition starts in it and the REU has 128 KB or more. With xdos64's default table (XDOS the top bank) that is bank 0. A REU of 64 KB, or one whose bank 0 a partition has (a RAM disk at `00`), keeps nothing unless a `MIDIPLAY` partition is made.
- **Two slots** of 86 pages each in the bank: a head (the key, a stamp, the tracks' starts, the song's length, the end of the events: 68 bytes in a page), then the events (up to 64 pages, MBUF). A song longer than MBUF has the first slot's head and the rest of the bank ([below](#how-large-a-file-can-be)); a shorter one kept after it goes over it. A new file goes in its own slot, else an empty one, else the one used longer ago (the stamp; playing a kept file stamps it anew).
- **The key**: the drive, the name, the header (format, tracks, division) and the first track's length, read before anything is converted; a slot with the same key is the same file. A file changed under the same name with the same header and first track would come back as it was: hold **SHIFT** (or SHIFT LOCK) as it starts loading to read it from the disk; the copy is then kept anew.
- **Not checked**: what is in the events' pages. A program that writes the REU's bank 0 without knowing the partitions (outside run64) can spoil a copy; its head is then usually spoiled too, and the file is read from the disk again.
- **Not built**: a copy on the disk (`NAME.M64` beside the file: the converted events, loaded whole with LOAD, far faster than converting with or without JiffyDOS), for a machine without a REU; only if the user turns it on, as MIDIPLAY does not write to the user's disks unasked.

## Examples on the disk

On the .d81 in MUSIC (after the separator `----music----`): TOUR, PRELUDE, CHAIN (CHASE on the MIDI disk since 0.85, GROOVE, NOCTURNE and FAT since 0.86); on the .d64 only TOUR, NOCTURNE and CHAIN; the rest on the MIDI disk (below).

**Showcase pieces**, composed for run64 to show `GM.IN64`'s instruments (`tools/showcase_midi.py`): type 1, 96 ticks a quarter, a track a channel; TOUR, GROOVE and NOCTURNE never have more than three notes at once (the drums one at a time), so one SID plays them whole; FAT is for two SIDs; CHAIN plays on one:

| File | What it shows | Length | Size |
| --- | --- | --- | --- |
| `TOUR.MID` | one four-bar theme (C, A minor, F, G) played in turn by ten instruments: piano, vibraphone, drawbar organ, nylon guitar, strings, trumpet, alto sax, flute, square lead, sawtooth lead; a fingered bass, the drums from the third turn | 1:28 | 5.4 KB |
| `GROOVE.MID` | A minor, 104 BPM: synth bass 1 (its filter sweeps), the standard kit with tom fills (falling in pitch), a sawtooth lead; then bank 8's synth bass 3, the TR-808 kit (program 25 on channel 10) and the square lead (its pulse sweeps) | 0:57 | 4.4 KB |
| `NOCTURNE.MID` | E minor, 3/4, slow: flute (vibrato) over harp and contrabass, then bank 8's slow strings, celesta and cello | 1:05 | 2.0 KB |
| `FAT.MID` | (on the MIDI disk) bank 8's layered sounds: the TOUR theme and an answer to it (F, G, E minor, A minor) in five sections, each a fat lead, a fat sound under it and a bass: the fat piano over the fat EP's stabs (two pulse widths) and the fat sub bass (a saw, a triangle an octave under); the fat saw 5th (three voices: a saw, a saw detuned, a square a fifth up) over the fat polysynth; the fat saw lead over the fat pad; the fat square lead over the fat strings; the fat brass over the fat organ; at the end the fat choir over the fat sub bass. Never more than 6 voices at once (checked in VICE, two SIDs: no voice cut, no layer dropped). **Needs two SIDs** (6 voices): on one, layers are dropped | 1:22 | 3.0 KB |
| `CHAIN.MID` | bank 8's chained sounds: D minor 7, G7, C major 7, A minor four times, each a sound that goes on as another: the piano (hammer, string, a darker tail) alone over a fingered bass; the flute (a breathy chiff) and the brass (a blat a semitone low, gliding up into the trumpet) over the new age pad (a pluck, then a pad swelling out of it); the bells (a strike, then a shimmer; two voices a note, a layer); the voice rows show `>1` `>2` as the sounds go on. **One SID** | 0:51 | 0.9 KB |
| `CHASE.MID` | a test piece in the style of C64 game music (`tools/chase_midi.py`, composed for run64): E minor, 152 BPM, a pumping octave bass, chords as 32nd-note arpeggios on one channel, a sawtooth lead, the drums; a slower breakdown (120), then faster (160) with all four parts: one SID runs **OUT OF VOICES** there, two play it whole. Three tempo changes, 2212 notes. On the MIDI disk | 1:16 | 17.5 KB |

**CHASE.SID, to compare** (`build/chase.sid`, `tools/chase_sid.py`, the player `data/sid/chase.s`): the same score arranged by hand as a classic SID tune, the way SID music is made: the chords as a one-voice arpeggio at 50 Hz (MIDIPLAY plays them as 32nd notes), drums from a frame of noise and falling triangle frames, the kick and snare taking turns with the bass in the last section (four parts on three voices, so one SID plays it whole), a filter closing on each bass note, sweeping pulse widths, vibrato on the lead, a hard restart before every note; a swing tempo (5 and 4 frames a row) at the end. 2.6 KB, PAL, 6581; it loops. The Ultimate's menu and SID players play it; listening to both shows what MIDIPLAY's instruments and engine still miss.

Pieces by J. S. Bach. The Prelude is written from the score by `tools/bach_midi.py` (the notes typed there, not taken from other MIDI files), type 0, 96 ticks a quarter note, two channels (the right hand on 1, the left on 2):

| File | Piece | Bars | Notes at once | Size |
| --- | --- | --- | --- | --- |
| `PRELUDE.MID` | the Prelude in C major, BWV 846 (the Well-Tempered Clavier, book 1) | 35 | up to 5 (the held bass and tenor, the broken chord) | 4.3 KB |

The prelude needs more than three voices to sound as written: on one SID the held notes are cut short; on two SIDs (6 voices) it plays whole. A good first test of voice allocation.

`INVENT4.MID`: the two-part invention 4 in D minor (BWV 775), from the Mutopia Project (Bach-Gesellschaft edition, public domain; `data/midi/README.md`). A type 1 file, 3 tracks, 384 ticks a quarter: two voices, so it plays whole on one SID. `KUNST13R.MID` and `KUNST13I.MID`: The Art of Fugue, Contrapunctus 13 a 3, rectus and inversus, the mirror fugue (BWV 1080; Mutopia, public domain): three voices, 4 tracks, so each fills one SID. These three are on the MIDI disk (BACH).

## The test disk

`build/midi.d81` (`make midi`; `disks/midi.disk`; the user, 2026-12-12: "make a disk of midi files to test with midiplayer. try to find them, not write your own. prefer catchy lively folk tunes, j.s.bach, modern techno and electric music and such"): MIDI files found on the web, all public domain, CC0, CC BY or CC BY-SA, as downloaded, and our own (ELECTRO's first five); the credits (title, author, source, licence) in [data/midi/test/README.md](../data/midi/test/README.md), the files there too. One 1581 disk, started as the main disks are:

| File | What |
| --- | --- |
| `RUN64` | first, so `LOAD"*",8,1` and `RUN` (or the C128 boot block, as on the main disks) start RUN64, which starts Bench |
| `README.TXT`, `CREDITS.TXT` | what the disk is, and the credits (PETSCII; CC BY and CC BY-SA ask for the authors' names): opened in READ |
| `MIDIPLAY.R64`, `KLANG.R64`, `DEEPNOTE.R64`, `PREFS.R64` | the player, the instrument editor, the deep note, the preferences |
| `-APPS` | Bench's apps table, made for this disk (`tools/apps.py`): RETURN on a `.MID` plays it, on a `.IN64` opens KLANG, on a text reads it |
| BACH | in BWV order; fast: `TRIO529` (organ trio sonata), `BOURREE` (English Suite 2), `PARTGIGUE` (Partita 1), `PRELUDE6`, `FUGUE11`, `PRELUDE15` (WTC I; `PRELUDE15MIX`: the same, its instruments changing all the time, `tools/prelude15_midi.py`), `PRESTO` (Italian Concerto), `GIGUE` (BWV 1006), `CONCERTO1042`, `CONTRA9` (Art of Fugue); slow: `CANTATA16` (an aria), `CHORALE` (BWV 347), `TRIO528`, `OMENSCH`, `ICHRUF`, `SCHMUCKE` (organ), `FUGUE4` (five voices), `SARABANDE` (BWV 997), `RICERCAR6` (Musical Offering, six voices); then `INVENT4`, `INVENT13` (BWV 784), `KUNST13R`, `KUNST13I` |
| FOLK | reels and rags (`SOLDIERSJOY`, `REDAPPLERAG`), `HORNPIPE`, divisions on a Scotch and an English tune (`JOHNNYCOCK`, `OLDSIMON`, Playford 1685), an Irish air (`LASTROSE`), Norwegian (`HALLING`, `BRURALAAT`, Halvorsen), `SWEDANCE`, a Polish `KRAKOWIAK`, an Italian `MONFERRINA`, a Japanese `KAPPORE` |
| ROMANTIC | folk tunes and dances set by Grieg and Dvořák: `MOUNTAINKING` (In the Hall of the Mountain King), `ANITRA` (Anitra's Dance, strings), `TROLDTOG` (March of the Dwarfs), `TROLDHAUGEN` (Wedding Day at Troldhaugen), `AMERICAN` (the "American" quartet's finale) |
| ELECTRO | **our own first**, each with its own `NAME.IN64` (below: [ELECTRO](#electro-our-own-in-the-spirit-of-jarre-and-kraftwerk)): `NEBULA`, `SIGNALBOX`, `AURORA`, `TELEMETRY`, `ASSEMBLY` (before them `GROOVE`, `NOCTURNE`, `FAT` and `CHASE`, above, with GM.IN64); then those found, the fewest notes at once first: `QUANTUM2` (EDM), `QUANTUM3`, `EMPACOTATRON` (techno, with `EMPACOTATRO.IN64`: a synth for the piano it asks for), `STRANGER`, `ELEGY4096`, `FUNINFINITE` (two synths), `EDENELECTRO`, `RPGTITLE` (chiptune), `ELYTRA` (strings), `SPACETUNE` (with `SPACETUNE.IN64`: a space synth for its piano); QUANTUM3, STRANGER, ELEGY4096 and EDENELECTRO arranged for one SID by `tools/thin_midi.py` (parts left out, at most three notes at once, the first 2:40). `AIRPORT` left out (organ, piano and guitar, 13 notes at once) |
| MULANG | written in [MULANG](MULANG.md): `FOURCHORDS`, `SEVENS`, `CANON`, `JACQUES`, `MINUET` |
| TOOLS | `READ` (the text reader) |
| SYSTEM | `UBENCH` (Bench), `XDOS64`, `XDOS64O`, `GM.IN64` (the instruments, read when MIDIPLAY starts), `UI.SN64`, `FBLINE` (the feedback line, with `FEEDBACK=1`, the default), as on the main disks |

194 blocks free (2026-12-26). The groups are fake folders (separators, `tools/dirsep.py`). Not in `make all` nor `make prebuilt` (`make midi`). xdos64 is on it, so with an REU the cache works ([above](#loading-and-the-cache-010)).


### ELECTRO: our own, in the spirit of Jarre and Kraftwerk

Composed for run64 (no melody, quote or title of theirs) by `tools/electro_midi.py`, written there as text (a token a 16th: `E5 - - . D5`, drums as letters `K . H . S`), so they can be changed; each with its own library, `data/instruments/NAME.s` (made into `NAME.IN64` by `tools/instruments.py`, read by MIDIPLAY in place of GM.IN64; KLANG opens it), the programs GM's nearest so GM.IN64 plays them too. **One SID**: never more than three notes at once, the drums included (they take a voice for their hit; `ESong.voices` refuses a piece with more), so the parts take turns on the third voice: a pad, the lead's echo, the drums or a second line. What the SID can do in one voice does the rest: a chord as a 50 Hz arpeggio of the wave table ("big chords"), a filter opening during a held note (the pads, the wind), a slow pulse sweep (the "vocoder"), a chain (a breath or a hiss, then the tone), a glide on slurred notes, a kick from a falling triangle. No sync or ring: their source is the voice before, which MIDIPLAY chooses as the notes come.

| File | Like | Length | What |
| --- | --- | --- | --- |
| `NEBULA` | Jarre | 1:55 | D minor, 100 BPM, no drums: a filtered wind, a sequence opening section by section, a pad's filter opening on each chord, a lyrical lead with its echo a dotted eighth later, big chords |
| `SIGNALBOX` | Kraftwerk | 1:25 | A minor, 124: a square bass ostinato, plings, a clean square lead's four-bar motif and its variation, a vocoder hum, steady drums, falling toms |
| `AURORA` | Jarre | 1:52 | E minor, 116, a rhythm box: bells over an opening pad, a galloping sequence, a chained lead, a breakdown with echo and arpeggio chords, a roll and zaps |
| `TELEMETRY` | Kraftwerk | 1:39 | G minor, 108: an electro bass, data bleeps (an octave trill), a gliding square lead, a speaking voice (a chain: a hiss, then a vowel through a closing filter), claps and zaps |
| `ASSEMBLY` | Kraftwerk | 1:13 | C major, 128, cheerful and cold: an octave bass, clanks, a staccato toy melody, big chords, a hum, a hammer |

### How large a file can be

MIDIPLAY keeps no file, only its compact events: **16 KB** of them in MBUF, or **63 KB with a REU** and xdos64 (0.36; the user: "can we support longer song in midiplay with reu?"). More is `OVER 16 KB, 63 WITH A REU`, nothing played. The limit is in the events, not the file's bytes: a Mutopia file (LilyPond's, a status byte on each event) of 49 KB has 15.2 KB of them (`AMERICAN`), one of 197 KB 61 KB; a sequencer's file with running status about half its size. At most 16 tracks; one with only text or a name is left out and does not count.

**In the REU** (`put_full`, `getb_r`): when MBUF is full while a file is converted, it goes to the cache's bank from page 1 on and is filled again (its last page kept: the item before may still change), four times at most. The song is then played from there: `getb`, the one place that reads events, fetches each byte with a DMA of its own (about 60 cycles in place of 20). It needs the bank whole: bank 0 with no partition in it, or a `MIDIPLAY` partition to its bank's end. The song stays there as the cache's, so it opens at once the next time. Checked in VICE: AMERICAN four times over (197,350 bytes), sought to the end: 18,148 notes, four times its 4,537, all tracks ended; opened again from the cache; five times over: TOO LONG.

Left out of the disk as too long before: Brandenburg 1's first movement (64,731 bytes, about 31 KB of events), Brandenburg 2 whole (77,560), Brandenburg 5's last movement (54,566, about 25 KB).

Checked in VICE (one SID): every file loads from Bench's folders and plays with no message but OUT OF VOICES, which the pieces with chords or more than three parts give on one SID (MENUET, SOLDIERSJOY, HALLING, SWEDANCE, RPGTITLE, AIR, CONCERTO1042, ANITRA, TROLDTOG, TROLDHAUGEN: up to 11 notes at once). On a real 1581 or 1541 the bus's time comes first (about 100 s for AMERICAN's 49 KB at 491 bytes a second, [above](#loading-and-the-cache-010)). The second SID answers in VICE only with a sound device running (a WAV file will do).

## On an Ultimate 64

What the U64 gives (its documentation, below):

- **More SIDs.** The two UltiSIDs can each be placed at an address of their own ($D400, $D420, $D500 ...), and with the address range split, the U64 has up to **8 SIDs: 24 voices and 8 filters**. With 6 voices the prelude plays as written; with 24, a whole piano part with the pedal down. MIDIPLAY plays on all of them (0.36). AMERICAN cuts some 110 notes in 40 s on one SID, 8 on two, none on three or more. The time a frame hardly grows: a voice whose release has died away is free and costs nothing (as in ORGEL), and a timer slot with no gate waiting looks at no voice. Peaks in VICE about 200-210 lines, as on two SIDs, NTSC with 8 SIDs too.
- **Stereo.** Each SID has its own place in the U64's audio mixer: the left hand on one, the right on another; or a channel's pan (`CC 10`) choosing the SID.
- **Speed.** The turbo CPU (up to 64 MHz) converts a file far faster and leaves time for a busy screen. MIDIPLAY has the `H` letter ([SYS.md](SYS.md#turbo-h-which-programs)): its timing is CIA 1's, and its SID search runs at any speed, so Bench's TURBO AUTO runs it fast.
- **Memory.** An REU of up to 16 MB could hold any file whole; today it keeps two converted files (the cache, above).
- **No MIDI port.** The Ultimate does not emulate a MIDI cartridge (Sequential, Passport, Datel) as far as its documentation and users' reports go, and its USB port is not a MIDI interface. Playing from a keyboard would need a real MIDI cartridge on a real C64: later, if ever.

## Its parts, and what they share

| Part | From |
| --- | --- |
| the screen, the buttons, the chooser, quitting | the app conventions ([APPS.md](APPS.md)), `chooser.inc` |
| the instruments, the voices | `common/instr.inc`, shared with KLANG ([SOUND.md](SOUND.md#the-sound-layer)) |
| the SIDs | `common/sidfind.inc` |
| the staff | `common/staff.inc` (ORGEL's) |
| the MIDI file, the compact form, the timing, the track list, the cache | MIDIPLAY's own |

Sources on the U64: the Ultimate documentation's [MultiSID setup](https://1541u-documentation.readthedocs.io/en/latest/config/multi_sid.html) and [Ultimate-64 guide](https://1541u-documentation.readthedocs.io/en/latest/ultimate64-manual.html).
