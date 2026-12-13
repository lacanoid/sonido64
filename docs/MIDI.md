# MIDIPLAY, a MIDI player

More sound apps beside Sonido64; the first, a player for MIDI files that plays them on the SID, and later on several SIDs on an Ultimate 64. Built as an app of the system ([APPS.md](APPS.md)), so it also tests what [NEEDS.md](NEEDS.md) says an app needs. **MIDIPLAY 0.01** (2026-12-11) was the first build: one SID, type 0 and type 1 files; **0.05** (2026-12-11) reads files up to about 48 KB (below: Memory); **0.06** (2026-12-11) plays on a second SID too, 6 voices; **0.08** (2026-12-11) plays layered instruments ("fat" sounds: a note on 2 or 3 voices, [SOUND.md](SOUND.md#layers-as-built-2026-12-11)); **0.09** (2026-12-12) plays chained instruments (a sound that goes on as another on the same voice, as Roland's D-50 joins an attack to a body: [SOUND.md](SOUND.md#chains-as-built-2026-12-12)) and reads `.IN64` version 4; **0.10** (2026-12-12) loads faster (the conversion twice as fast), shows the KB read while it loads, and keeps the files it converted in the REU, so the next time they come back at once (below: [Loading](#loading-and-the-cache-010)). Below, what it does now; then the plan it came from, kept for what is next.

## What it does

- **Runs** from a shell: `MIDIPLAY "NAME"` or `MIDIPLAY NAME` plays the file (the arguments as [SHELL.md](SHELL.md#arguments) has them); `MIDIPLAY` alone opens the window. The files come from the drive it was loaded from; the drive's own message (`62,FILE NOT FOUND`) on the status line when one is missing.
- **Buttons** (row 1, clicked with the 1351 mouse in port 1, or their letters): **OPEN** (O, C= + O: the file chooser), **PLAY** (P: from where it stopped; after the end, from the start), **STOP** (S: the notes let go; a second STOP goes back to the start), **LIB** (L: another instrument library, chosen), **QUIT** (Q, C= + Q, the close box). SPACE and RETURN (fire on a joystick in port 2) play and stop, RUN/STOP stops.
- **Reads** standard MIDI files of type 0 and type 1 (up to 16 tracks) from the drive byte by byte, each track converted as it comes into a compact form in memory (below: Memory): the header checked, every `MTrk` chunk converted (other chunks skipped). Type 2 and SMPTE time are refused with a message ("TYPE 2: NOT PLAYED", "SMPTE TIME: NOT YET"). Running status (cancelled by sysex and meta events), notes off as note on with velocity 0, program changes, CC 120 and 123 (all notes off), the tempo (`FF 51`) and the end of a track (`FF 2F`); sysex and the other meta events skipped by their length. A track that runs past its chunk or the file ends there.
- **Timing, exact**: a raster IRQ once a frame adds FRAME_US × TPQ (the frame's length in microseconds, 19950 on PAL and 16716 on NTSC, times the file's ticks a quarter note) to a 32-bit sum, and counts a tick each time it can take the tempo (microseconds a quarter note) off it; each track then plays the events whose tick has come. Nothing is rounded away, so the tempo is the same on PAL and NTSC (measured in VICE: 105.6 ticks a second for the Prelude on both). A tempo change counts from the next frame.
- **SIDs**: at the start MIDIPLAY looks for a second SID at $D420, $D500 and $DE00 (the first that is not a mirror of $D400 and answers as a 6581 or 8580: `common/sidfind.inc`, INFO's test); found, it plays on 6 voices, voices 1-3 on the SID at $D400 and 4-6 on the second, each SID with its own filter. The SIDS line says what was found (`1 $D400`, `2 $D400 $D420`). On a U64 the second SID (an UltiSID or a chip in a socket) has to be placed at one of these addresses in the Ultimate's menu; elsewhere it is not looked for. Since 0.06. A channel's pan (CC 10) does not choose the SID (yet).
- **Voices**: a note on takes the voice already playing its channel and key, else the free voice let go longest ago, else a held layer's (the layer dropped), else the oldest held note's ([SOUND.md](SOUND.md)). An instrument with layers (0.08) then gives each layer a voice of its own, only one free or let go: a layer never cuts a held note, and is dropped when there is none. A note off lets go of all its voices. A note off clears the gate only, so the release sounds. Hard restart of one frame: the note on writes the pitch, the pulse width, AD `$0F` SR `$00` and the test bit with the gate off; the next frame the instrument's AD, SR and waveform with the gate. Channel 10's notes off are not waited for (a drum ends with its decay).
- **Sounds**: from an instrument library ([SOUND.md](SOUND.md#instrument-libraries)): `GM.IN64`, the General MIDI set on the disk (`data/instruments/gm.s`, made by `tools/instruments.py`), is read at the start; LIB reads another. A program change chooses an instrument through the library's banks (bank select, controllers 0 and 32, taken at the next program change; a bank the library lacks plays as bank 0); channel 10 plays the instrument of its kit (chosen by the program on channel 10, else kit 0) at its note. Since 0.02. Since 0.03 every byte of an instrument plays: the wave table, vibrato, the pulse sweep, glide and legato, the filter (one a SID, shared by its voices) and its sweep, the hard restart ([SOUND.md](SOUND.md#an-instrument-the-second-proposal-16-bytes)). Without a library ("NO GM.IN64: BUILT-IN SOUNDS") a small set built in plays: a sound for each General MIDI family (the program / 8) and noise drums.
- **The screen** (ROM font, as LISSAJOUS): the file, its type, tracks and TPQ, the tempo in bpm, the time played, the library, a bar of how far (the ticks played of the longest track's), the SIDs found, the voices (three rows, six with a second SID: the note, `C-4` or `F#3`, the channel, HELD or OFF, the instrument's name, the one it has now in a chain, and `LAYER n` for a voice that plays a layer of the note on voice n; then `>1` or `>2` when the voice's chain has gone on to its first or second step, since 0.09), and a piano keyboard of 38 white keys (C2-E7) with the held notes lit, each voice in its colour (`COL_SEL`, `COL_ON`, `COL_KEY`; the second SID's `COL_POINTER`, `COL_BTN`, `COL_TRACE`). Drawn by the main loop; the IRQ only plays. This is the **VOICES** tab; the tab bar at the bottom (row 23, [GUI.md](GUI.md#the-tab-bar-row-23-a-programs-views)) has a second, **TRACKS**: the track list (below). V and T choose them, or a click. **R** in either: the raster's lines, the player's time in a frame (below, 0.19).
- **The track list** (the TRACKS tab): below, [The track list](#the-track-list-mute-solo-another-sound).

## Memory (since 0.05)

MIDIPLAY switches BASIC's ROM out for the whole run (R6510's LORAM bit; the KERNAL and the I/O stay in: MIDIPLAY, its file chooser and the instrument engine never call BASIC), so $A000-$BFFF is plain RAM; QUIT switches it back ($01 as it was). RUN/STOP + RESTORE needs nothing: the KERNAL's NMI calls IOINIT, which puts $01 back, before it goes to BASIC. So it writes the RAM under BASIC: its letters are `+PNCEIDAGKJ #TEBR` ([SYS.md](SYS.md#the-letters), B = UNDERBASIC; since 0.10 E, its variables at $C000, and R, the REU's cache).

| Where | What |
| --- | --- |
| $0801-$3FBF | the program |
| $3FC0-$3FFF | the mouse's pointer (a sprite: in the VIC's first 16 KB, so loaded with the program, since 0.08) |
| $4000-$50CF | the tables (to $4FCF before 0.21's tiny preferences, to $4EFF before 0.19's list of sounds, to $4DFF before 0.18, the line editor): the built-in sounds, the texts of the included parts (0.08); the code that reads a library (0.09: the chains' code did not fit below the sprite), most of the conversion's (0.10) the track list's and the list of sounds'; in a FEEDBACK build the feedback line's ([FEEDBACK.md](FEEDBACK.md)): to $4FCC in 0.19 (with FEEDBACK), 3 bytes left |
| $50D0-$55FF | the variables (from $4FD0 before 0.21, from $4F00 before 0.19, full now: 1321 bytes with FEEDBACK, to $54F8; from $4E00 before 0.18; at $4C00 before the feedback line, and since the track list: before, they were at $C000 and the file chooser's at $4800-$54FF) |
| $5600-$A5FF | the compact events of all tracks (MBUF, 20480 bytes since 2026-12-13; 21504 in 0.21, 21760 in 0.09-0.20, 22144 in 0.08, 23616 in 0.06-0.07, 24448 in 0.05) |
| $A600-$BFFF | the instrument library (LIB, 6656 bytes since 2026-12-13, 5632 before: `GM.IN64` is 6280, [SOUND.md](SOUND.md#for-the-midi-disk-2026-12-13)) |
| $C000-$CB99 | the file chooser's variables (EDITOR, [SYS.md](SYS.md#the-letters): free while MIDIPLAY runs; 2970 bytes: 128 files listed at most, 144 before; since the track list) |
| $57-$58, $FB-$FE | zero page beside the main loop's $22-$29: the engine's `sidp` (BASIC's, its ROM out), the track's place and the instrument |

**The compact form.** The file is not kept: as it is read, each track becomes a stream of items, each a wait and an event, keeping only what MIDIPLAY plays. Velocities (but velocity 0, a note off), other controllers, pitch bend, aftertouch, sysex and the other meta events are left out, and their waits added to the next item's.

| Bytes | Meaning |
| --- | --- |
| `D` ($00-$EF), `N` | wait D ticks, then the note byte N |
| `D` ($F0-$FD), `L`, `N` | wait (D - $F0) × 256 + L ticks (up to 3583), then N |
| `$FE`, `L`, `H` | wait H × 256 + L ticks, nothing else (longer waits, and the wait before an escape) |
| `$FF`, `K`, ... | an escape, no wait: K $00-$0F the track's channel from now; $10 P a program change; $11 V, $12 V bank select (CC 0, CC 32); $13 all notes off (CC 120, 123); $14 L M H the tempo; $15 the track's end |
| the note byte N | $00-$7F a note on of that key, $80-$FF a note off of key N - $80, on the track's channel |

A note costs 2 bytes where the file has 3 or 4: `90 3C 64` after a delta of 96 becomes `60 3C`. A channel escape comes only when a track's channel changes: once in most type 1 tracks, often in a type 0 file with several channels. Each track ends with `$FF $15`, after the waits left, so a track's length (the bar of how far) is the same as before.

**What fits**: 20480 bytes of events (since 2026-12-13, a KB given to the library for its new sounds; 21504 in 0.21, 21760 in 0.09, 22144 in 0.08, 23616 before), about 5100 notes (on and off: 4 bytes a note in type 1 files, 4.5 to 5.5 in type 0 files with several channels). Measured (the file → the compact form):

| File | Raw | Compact |
| --- | --- | --- |
| `INVENT4.MID` (type 1) | 3793 | 1804 (48%) |
| `KUNST13R.MID` (type 1) | 10853 | 5165 (48%) |
| `PRELUDE.MID` (type 0, 2 channels) | 4327 | 2748 (64%) |
| BWV 810, the prelude (type 1, a sequencer's file) | 26695 | 13286 (50%) |
| a test file of notes with running status (type 1) | 36909 | 23243 (63%) |

So files written with a status byte on every event fit up to about 42 KB, those with running status up to about 33 KB. A longer one: "TOO LONG: 20 KB, ABOUT 5100 NOTES" (MIDIPLAY stops reading there and plays nothing). How long reading takes: below.

**Next**: **a file's own instruments** (the user, 2026-12-13: "we can have an optional instrument file which can accompany the midi file and gets loaded automatically, if it exists."): opening `NAME.MID`, MIDIPLAY looks for `NAME.IN64` beside it (one OPEN on the same drive; a missing file costs that and nothing else) and reads it in place of `GM.IN64`, as LIB does: the piece's own sounds, its variants (thin, fat, chained) and their program map, made in KLANG; without it `GM.IN64` as now, read again only if another library was loaded. The screen's library name says which. Then:  more SIDs on the U64 (up to 8: 24 voices), a channel's pan choosing the SID (CC 10, the U64's stereo), the sustain pedal (CC 64), a position to start from, files longer than the buffer (the REU, or the RAM under the KERNAL). Done since the first sketch: the instruments' wave tables, vibrato, sweeps and filter (0.03), the instrument editor (KLANG), files up to about 47 KB (0.05), a second SID (0.06), layered instruments (0.08), chained instruments (0.09), channels muted and soloed, another instrument for a channel (the track list).

## The track list: mute, solo, another sound

"Tracklist in MIDIPLAY with the possibility to mute channels!", "and possibly a way to change instrument on a track" (the user, 2026-12-12). The **TRACKS** tab (T, or a click on it in the tab bar; V or VOICES goes back):

```
 CH TRACK      SOUND        VOICES
 01 ONE        ACOUSTIC GRA 1
 02 TWO       *FRETLESS BAS  2 4  MUTE
 10            DRUMS          3    SOLO
 SPACE MUTE X SOLO  I + - SOUND  F FILE
          VOICES       TRACKS
```

- **A row a MIDI channel** that has notes in the file (1-16, in order; channel 10 the drums), up to 16 rows: the channel, **the name of its track** (meta event `FF 03`, its first 10 letters, upper case: the first name of a track of a type 1 file, given to the first channel that track plays on; a type 0 file's one name is the song's, not shown), `*` when its sound is chosen here, the instrument it plays now (its name in the library; the drums' DRUMS), **the voices** playing it, and `MUTE` or `SOLO`. The row chosen is cyan, a muted one grey.
- **The voices** (0.19; "IN TRACK VIEW SHOW WHICH VOICES", "SHOW PLAYING VOICES WITH CHARS, COMPACT", the user): a cell for each SID voice (columns 28-30, to 33 with a second SID), the voice's number in it while the voice plays the row's channel, in the voice's colour (the keyboard's: voice 1 cyan, 2 green, 3 light blue, 4-6 red, grey, blue) while the note is held, in the row's colour while it is let go and fades. A layered sound shows all its voices, a drum hit the voice it took. Drawn every frame from the voices' state (`v_state`, `v_ch`). Before 0.19 a mark at the left lit for 6 frames after a note on (`ch_act`): the voices say more, and the mark's place went to the column.
- **Per channel, not per SMF track**: muting acts on what is played, and what is played is a channel (a type 0 file has one track and up to 16 channels; in a type 1 file a track is usually one channel, and its name shows on that channel's row). Tracks would be better only for files whose tracks share a channel (two parts on one channel, e.g. left and right hand): they could not be muted apart. Rare; and a channel row covers both.
- **Keys** (in this tab): CRSR up/down choose a row; **SPACE**, **RETURN** or **M** mutes it or not (fire on a joystick in port 2 too); a click on a row chooses it and does the same (a click on its sound opens the list of sounds, below); **I** the list of sounds; **X** plays it alone (**SOLO**: every other channel muted; X on it again: the mutes as before); **+** and **-** step its instrument through the library's (wrapping), at once, **F** gives it the file's own again. **1-9** and **0** mute channel 1-9 and 10, or not, in both tabs. P plays, S stops, RUN/STOP stops (SPACE mutes here). O and L work as in VOICES and come back to TRACKS.
- **Mute**: a muted channel's notes are not started (the IRQ's `note_on` looks at `ch_mute`, one byte a channel); muted while it plays, its held notes are let go at once (as an all-notes-off on it: their release sounds). Nothing else changes: unmuted, the same notes as before.
- **Another instrument**: chosen here, it is the channel's from then on (`ch_ovr`, taken by `chan_resolve`): the file's later program changes on that channel are ignored while it is chosen, F gives the file's back. The notes sounding keep theirs; the next ones play the new one. Not for channel 10 (the drums play their kit's). LIB (another library) gives every channel the file's again.
- **The list of sounds** (0.19; "LET ME PICK VOICES FROM A LIST", "CAN BE WHOLE SCREEN", the user): **I**, or a click on a row's sound, shows the library's instruments over the whole screen between the button bar and the tab bar (TRACKS stays lit): a head `CH 02   RETURN TAKE   STOP BACK`, then 3 columns of 19 names, 57 a page, the one the channel plays now cyan. CRSR down and up (or + and -) choose the next and the one before (down the column, then on to the next), CRSR right and left a column further (19), a page turning by itself; each one chosen is the channel's at once (as + and -), so it is heard while the music plays. **RETURN** or **SPACE** (fire) takes it, a click on a name takes that one; **RUN/STOP** or **<-** gives back the one it had (the file's, or one chosen before); **F** the file's own; any other key closes the list and then does what it does (P, S, V, O, ...). Not for channel 10 (the drums play their kit's). The library's built-in sounds (no `GM.IN64`) are listed the same way.
- **Reset** at each file loaded: no mutes, no solo, the file's instruments, the first row chosen.
- **Kept in the REU** with the file (the cache, below): the channels with notes and the names are in the slot's head (176 bytes more: 244 of its 256), so a file from the REU has its list at once. The head's mark is `$B2` (was `$B1`), so a copy kept by an earlier MIDIPLAY is read from the disk once more.
- **Playing as before**: nothing muted and nothing chosen, the SID's registers are the same as before every frame (VICE, TOUR and CHASE, 400 frames each, byte-identical to the build before).
- **Memory**: 0.19's voices column, list of sounds and raster's lines (below) about 680 bytes of code past the tables, 11 of variables (16 fewer: `ch_act` gone); the variables moved to $4FD0 to make room. Before: about 1100 bytes of code and texts (164 in the program, 942 past the tables), 276 of variables. The events buffer is unchanged (21760 bytes). To make room the file chooser's variables moved to $C000 (EDITOR) and the others to $4C00 (Memory, above); in EDITOR the chooser keeps **128 files** (144 before), as it fits there no more.

## The raster's lines (R, 0.19)

"SHOW RASTER TIME" (the user). **R**, in either tab, turns on and off a view of the player's time in a frame: while on, the border is green (`COL_ON`) while the IRQ's part of the player runs, a band from line 251 (`IRQ_LINE`, the bottom border) down, as long as it takes; and the title bar shows `RASTER LINES n`, the most raster lines (63 cycles each on PAL, 65 on NTSC; 312 or 263 a frame) it took in the last 16 frames, counted from line 251 to its end (it may run on past the frame's last line into the next frame's top; counted on). What is timed: `voices_frame` (each voice's instrument engine: the wave table, vibrato, sweeps, the filter) and `play_frame` (the ticks and each track's events, the notes started); not the KERNAL's keyboard scan and clock, which follow. R again: the title bar and the border as before.

Measured in VICE (x64sc 3.8, PAL, one SID, CHASE.MID): about 17 lines stopped (3 voices fading), 25-50 a frame playing, and peaks of 110-160 lines on the frames with several notes on at once (about one frame in three in its fast part): a note on (the voice chosen, the instrument looked up and set up) costs far more than a frame of the engine. Where to make it faster, when needed: those frames.

## Loading, and the cache (0.10)

"ORFF.MID plays, but takes a lot of time to load" (the user, 2026-12-12: a 35,827-byte file, on the U64 with JiffyDOS). MIDIPLAY reads a file byte by byte (CHRIN) and converts it as it comes, so a load is the bus's time plus the conversion's. Measured in VICE (x64sc 3.8, PAL, stock ROMs, 2026-12-12) with a stand-in of the same size and shape (35,909 bytes, type 1, 11 tracks: KUNST13R's tracks three times and one of KUNST13I's; 7866 events, a status byte on each; 17,369 bytes converted), from the load's start to the music playing:

| | 0.09 | 0.10 | |
| --- | --- | --- | --- |
| VICE's virtual drive (traps: no bus, nearly the conversion alone) | 13.5 s | 6.7 s | the conversion 2× as fast |
| a 1581, true drive emulation | 84.8 s | 73.1 s | now the bus's time alone (35.9 KB at 491 bytes a second, as ISHOWSPEED reads it) |
| a 1541, true drive emulation | 96.9 s | 91.7 s | the 1541's bus is slower: most of the conversion was hidden in its waits |
| the second time, the file kept in the REU (0.10, a 1581) | | **0.5 s** | the file opened (0.37 s), its first 22 bytes read, 17 KB from the REU (a few milliseconds); with xdos64, a REU of 512 KB |

**Where the time went** (VICE's profiler over the conversion, the virtual drive; cycles a byte of the file): 0.09 spent about **348 cycles a byte**: 66 in the KERNAL (CHRIN 40, READST 26, with VICE's traps answering the bus), **86 in reading the delta times** (a 32-bit number shifted left a bit at a time, 7 times for each byte of it, even for the one-byte deltas that most are), 52 in counting a chunk's bytes (a 32-bit count, decremented and tested for 0 in a loop, every byte), 38 in the byte's own routine, 44 adding the delta to two 32-bit sums (a loop each), 44 in parsing the event. 0.10 spends about **173 cycles a byte**: one byte in a delta is taken as it is (no shifts) and added with its carry; longer ones a byte moved up and a bit down; the chunk's count is a DEC of its low byte (the rest only when that is 0); the status read from `STATUS` instead of a call to READST (what READST does for a drive); a note written as its two bytes at once. What is left: CHRIN (40 in VICE), the byte's way to the parser (about 42), the parsing and the writing (about 90).

**Not taken**: ACPTR called instead of CHRIN (after CHKIN the drive is already talking; CHRIN's channel dispatch skipped) saves about 27 cycles a byte (6.7 s to 5.7 s on the virtual drive), but CHRIN goes through its vector and keeps working with whatever hooks it (a cartridge's fast loader); JiffyDOS speeds both. Reading a page ahead into a buffer and parsing from it would save about 25 cycles a byte, but needs a page that is free while loading.

**On the user's machine** (to measure: TO TEST): with JiffyDOS the bus is several times as fast as stock, so the conversion's CPU time counts: 0.09's 308 cycles a byte (the KERNAL's own part aside) alone limited it to about 3 KB a second, whatever the drive. If JiffyDOS reads about 3 KB a second byte by byte (believed, [SPEED.md](SPEED.md); to measure with ISHOWSPEED), ORFF.MID took about 12 s of bus and 11 s of conversion (about 23 s), and takes about 12 s + 5 s (about 17 s) with 0.10. A second time, from the REU: under a second.

**While it loads** the status line counts the KB read (`LOADING 12 KB`, each KB), so a long load is seen to go on.

**The cache.** A file converted is kept in the REU, so playing it again (after another file, or after MIDIPLAY was quit and run again) takes the time to open it and read its first 22 bytes, then 17 KB from the REU in a few milliseconds. The REU is an extra: without one, or without xdos64, MIDIPLAY loads as before.

- **Where**: only with xdos64 (its capabilities say there is a REU, and its EBR has the REU's partitions, [XDOS.md](XDOS.md#the-reu)): a partition named `MIDIPLAY` if there is one (from a bank's start, with room for the two slots: 172 pages), else the REU's first bank, when no partition starts in it and the REU has 128 KB or more. With xdos64's default table (XDOS the top bank) that is bank 0. A REU of 64 KB, or one whose bank 0 a partition has (a RAM disk at `00`), keeps nothing unless a `MIDIPLAY` partition is made.
- **Two slots** of 86 pages each in the bank: a head (the key, a stamp, the tracks' starts, the song's length, the end of the events: 68 bytes in a page), then the events (up to 85 pages, MBUF). A new file goes in its own slot, else an empty one, else the one used longer ago (the stamp; playing a kept file stamps it anew).
- **The key**: the drive, the name, the header (format, tracks, division) and the first track's length, read before anything is converted; a slot with the same key is the same file. A file changed under the same name with the same header and first track would come back as it was: hold **SHIFT** (or SHIFT LOCK) as it starts loading to read it from the disk; the copy is then kept anew.
- **Not checked**: what is in the events' pages. A program that writes the REU's bank 0 without knowing the partitions (outside run64) can spoil a copy; its head is then usually spoiled too, and the file is read from the disk again.
- **Proposed, not built**: a copy on the disk (`NAME.M64` beside the file: the converted events, loaded whole with LOAD, far faster than converting with or without JiffyDOS), for a machine without a REU; only if the user turns it on, as MIDIPLAY does not write to the user's disks unasked.

## The plan (the first sketch, 2026-12-11)

- Opens a standard MIDI file (`.MID`) with the file chooser and plays it: the notes on the SID's voices, each MIDI channel with its own sound.
- Shows what is playing: which keys are down (a keyboard drawn as KEYCAPS draws one, or a roll of notes going by), the voices in use, the time, the tempo.
- PLAY, STOP, a position to start from; a channel turned off and on (to hear one hand alone); the tempo changed.

**Out of voices**: when a note has to take a voice from a note still held, cutting it short, MIDIPLAY counts it and shows `OUT OF VOICES: n` on the TIME line (since 0.07): the music wants more voices than there are. A second SID gives six. Layers (0.08) are given up first: a layer that finds no free voice, or whose voice a new note takes, is counted apart, `LAYERS n DROPPED (OUT OF VOICES)` on the row under the bar (shown once there is one); the note itself still sounds.

## Examples on the disk

On the .d81 after the separator `----music----`; on the .d64 only TOUR, NOCTURNE and PRELUDE (GROOVE and INVENT4 on the .d81 only, since 2026-12-12: the .d64 is full).

**Showcase pieces**, composed for run64 to show `GM.IN64`'s instruments (`tools/showcase_midi.py`): type 1, 96 ticks a quarter, a track a channel; TOUR, GROOVE and NOCTURNE never have more than three notes at once (the drums one at a time), so one SID plays them whole; FAT is for two SIDs; CHAIN plays on one:

| File | What it shows | Length | Size |
| --- | --- | --- | --- |
| `TOUR.MID` | one four-bar theme (C, A minor, F, G) played in turn by ten instruments: piano, vibraphone, drawbar organ, nylon guitar, strings, trumpet, alto sax, flute, square lead, sawtooth lead; a fingered bass, the drums from the third turn | 1:28 | 5.4 KB |
| `GROOVE.MID` | A minor, 104 BPM: synth bass 1 (its filter sweeps), the standard kit with tom fills (falling in pitch), a sawtooth lead; then bank 8's synth bass 3, the TR-808 kit (program 25 on channel 10) and the square lead (its pulse sweeps) | 0:57 | 4.4 KB |
| `NOCTURNE.MID` | E minor, 3/4, slow: flute (vibrato) over harp and contrabass, then bank 8's slow strings, celesta and cello | 1:05 | 2.0 KB |
| `FAT.MID` | (on the .d81 only) bank 8's layered sounds (0.08; reworked 2026-12-12 for more of them): the TOUR theme and an answer to it (F, G, E minor, A minor) in five sections, each a fat lead, a fat sound under it and a bass: the fat piano over the fat EP's stabs (two pulse widths) and the fat sub bass (a saw, a triangle an octave under); the fat saw 5th (three voices: a saw, a saw detuned, a square a fifth up) over the fat polysynth; the fat saw lead over the fat pad; the fat square lead over the fat strings; the fat brass over the fat organ; at the end the fat choir over the fat sub bass. Never more than 6 voices at once (checked in VICE, two SIDs: no voice cut, no layer dropped). **Needs two SIDs** (6 voices): on one, layers are dropped | 1:22 | 3.0 KB |
| `CHAIN.MID` | (on the .d81 only) bank 8's chained sounds (0.09): D minor 7, G7, C major 7, A minor four times, each a sound that goes on as another: the piano (hammer, string, a darker tail) alone over a fingered bass; the flute (a breathy chiff) and the brass (a blat a semitone low, gliding up into the trumpet) over the new age pad (a pluck, then a pad swelling out of it); the bells (a strike, then a shimmer; two voices a note, a layer); the voice rows show `>1` `>2` as the sounds go on. **One SID** | 0:51 | 0.9 KB |
| `CHASE.MID` | a test piece in the style of C64 game music (`tools/chase_midi.py`, composed for run64): E minor, 152 BPM, a pumping octave bass, chords as 32nd-note arpeggios on one channel, a sawtooth lead, the drums; a slower breakdown (120), then faster (160) with all four parts: one SID runs **OUT OF VOICES** there, two play it whole. Three tempo changes, 2212 notes. On the .d81 only (the .d64 is full) | 1:16 | 17.5 KB |

**CHASE.SID, to compare** (`build/chase.sid`, `tools/chase_sid.py`, the player `data/sid/chase.s`): the same score arranged by hand as a classic SID tune, the way SID music is made: the chords as a one-voice arpeggio at 50 Hz (MIDIPLAY plays them as 32nd notes), drums from a frame of noise and falling triangle frames, the kick and snare taking turns with the bass in the last section (four parts on three voices, so one SID plays it whole), a filter closing on each bass note, sweeping pulse widths, vibrato on the lead, a hard restart before every note; a swing tempo (5 and 4 frames a row) at the end. 2.6 KB, PAL, 6581; it loops. The Ultimate's menu and SID players play it; listening to both shows what MIDIPLAY's instruments and engine still miss.

Pieces by J. S. Bach. The Prelude is written from the score by `tools/bach_midi.py` (the notes typed there, not taken from other MIDI files), type 0, 96 ticks a quarter note, two channels (the right hand on 1, the left on 2):

| File | Piece | Bars | Notes at once | Size |
| --- | --- | --- | --- | --- |
| `PRELUDE.MID` | the Prelude in C major, BWV 846 (the Well-Tempered Clavier, book 1) | 35 | up to 5 (the held bass and tenor, the broken chord) | 4.3 KB |

The prelude needs more than three voices to sound as written: on one SID the held notes are cut short; on two SIDs (6 voices) it plays whole. A good first test of voice allocation.

`INVENT4.MID`: the two-part invention 4 in D minor (BWV 775), from the Mutopia Project (Bach-Gesellschaft edition, public domain; `data/midi/README.md`). A type 1 file, 3 tracks, 384 ticks a quarter: two voices, so it plays whole on one SID (MIDIPLAY 0.01 plays it). `KUNST13R.MID` and `KUNST13I.MID`: The Art of Fugue, Contrapunctus 13 a 3, rectus and inversus, the mirror fugue (BWV 1080; Mutopia, public domain): three voices, 4 tracks, so each fills one SID. On the .d81 only (43 blocks each).

## The test disk

`build/midi.d81` (`make midi`; 2026-12-12, the user: "make a disk of midi files to test with midiplayer. try to find them, not write your own. prefer catchy lively folk tunes, j.s.bach, modern techno and electric music and such"; 2026-12-13: "perhaps you can make just 1 midi disk on .d81 and put everything there", "also add bench and view to the disk and start in bench"): MIDI files found on the web, not written for run64, all public domain, CC0, CC BY or CC BY-SA, as downloaded; the credits (title, author, source, licence) in [data/midi/test/README.md](../data/midi/test/README.md), the files there too. Until 2026-12-13 it was `build/midi.d64`, the 16 small files alone with MIDIPLAY first; now one 1581 disk with the small files and the large ones, started as the main disks are:

| File | Blocks | What |
| --- | --- | --- |
| `RUN64` | 5 | first, so `LOAD"*",8,1` and `RUN` (or the C128 boot block, as on the main disks) start RUN64, which starts Bench |
| `README.TXT`, `CREDITS.TXT` | 5, 16 | what the disk is, and the credits (PETSCII; CC BY and CC BY-SA ask for the authors' names): opened in READ |
| `MIDIPLAY.R64`, `READ.R64` | 73, 55 | the player and the text reader (QUIT: back to Bench) |
| `-APPS` | 1 | Bench's apps table, made for this disk (`tools/apps.py`, MIDIPLAY and READ): RETURN on a `.MID` plays it, on a text reads it |
| BACH | 952 | chosen again 2026-12-13 ("for bach pieces, try a selection of slightly less notorious pieces. a good mix of speedy and lively and more slow and sonically rich pieces"), in BWV order; fast: `TRIO529` (organ trio sonata), `BOURREE` (English Suite 2), `PARTGIGUE` (Partita 1), `PRELUDE6`, `FUGUE11`, `PRELUDE15` (WTC I), `PRESTO` (Italian Concerto), `GIGUE` (BWV 1006), `CONCERTO1042`, `CONTRA9` (Art of Fugue); slow: `CANTATA16` (an aria), `CHORALE` (BWV 347), `TRIO528`, `OMENSCH`, `ICHRUF`, `SCHMUCKE` (organ), `FUGUE4` (five voices), `SARABANDE` (BWV 997), `RICERCAR6` (Musical Offering, six voices); then `INVENT4`, `KUNST13R`, `KUNST13I` |
| FOLK | 190 | reels and rags (`SOLDIERSJOY`, `REDAPPLERAG`), `HORNPIPE`, divisions on a Scotch and an English tune (`JOHNNYCOCK`, `OLDSIMON`, Playford 1685), an Irish air (`LASTROSE`), Norwegian (`HALLING`, `BRURALAAT`, Halvorsen), `SWEDANCE`, a Polish `KRAKOWIAK`, an Italian `MONFERRINA`, a Japanese `KAPPORE` |
| ROMANTIC | 536 | folk tunes and dances set by Grieg and Dvořák: `MOUNTAINKING` (In the Hall of the Mountain King), `ANITRA` (Anitra's Dance, strings), `TROLDTOG` (March of the Dwarfs), `TROLDHAUGEN` (Wedding Day at Troldhaugen), `AMERICAN` (the "American" quartet's finale) |
| ELECTRO | 409 | `EMPACOTATRON` (techno), `RPGTITLE` (chiptune), `QUANTUM2` (EDM); the large ones: `FUNINFINITE` (Fun Is Infinite at AGM, two synths), `ELYTRA` (electronic, strings), `SPACETUNE` (old-school space tune), `AIRPORT` (Airport Attack: organ, guitar, drums) |
| SYSTEM | 100 | `UBENCH` (Bench), `GM.IN64` (the instruments, read when MIDIPLAY starts), `FBLINE` (the feedback line, with `FEEDBACK=1`, the default), as on the main disks |

1986 blocks of music, 816 blocks free (2026-12-13; 1092 before the new selection). The groups are fake folders (separators, `tools/dirsep.py`). Not in `make` nor `make prebuilt` (it is quick to make: `make midi`). No xdos64 on it, so no REU cache ([above](#loading-and-the-cache-010)): every file is converted from the disk each time.

**How large a file can be.** MIDIPLAY keeps no file, only its compact events, in MBUF ($5600-$A5FF, 20480 bytes, [Memory](#memory-since-005)); a file whose events need more is "too long" (`TOO LONG: 20 KB, ABOUT 5100 NOTES`, nothing played). The limit is in the events, not the file's bytes: a Mutopia file (LilyPond's, a status byte on each event) of 49 KB fits (`AMERICAN`: 49,439 bytes, 19,298 of events by the build's estimate, 94% of MBUF; `CONCERTO1043`, 20,686, no longer would), a sequencer's file with running status from about 35 KB does not. The REU does not lift the limit: with xdos64 it keeps the converted events (up to 85 pages a slot), so a file comes back at once, but a file is played from MBUF either way; no file here needs a REU. Also at most 16 tracks. Left out as too long: Brandenburg 1's first movement (64,731 bytes, about 31 KB of events), Brandenburg 2 whole (77,560), Brandenburg 5's last movement (54,566, about 25 KB).

Checked in VICE (x64sc 3.8 PAL, one SID). 2026-12-12, `midi.d64`, the drive emulated exactly: `LOAD"*",8,1` and RUN started MIDIPLAY; a C128 (x128) booted it too; all 16 small files loaded from the chooser's folders and played. On one SID, in the first 15 seconds of each, OUT OF VOICES came for MENUET (2), the folk tunes with chords (SOLDIERSJOY, HALLING, SWEDANCE, ROMANIAN, MOUNTAIN's band) and RPGTITLE; the other Bach pieces, the hornpipe, RED APPLE RAG, EMPACOTATRON and QUANTUM2 had none. 2026-12-13, `midi.d81` on a 1581 with VICE's virtual drive (traps; fast, so no load times): RUN64 started Bench, which lists the six root files and the five folders; RETURN on `MOUNTAIN.MID` (FOLK) and on `AMERICAN.MID` (ROMANTIC, the largest) loaded MIDIPLAY and played it; RETURN on `README.TXT` opened READ. All 13 large files loaded (MIDIPLAY run with the name, as Bench runs it) and played without a message but OUT OF VOICES (in the first 10 seconds none for BRANDENBURG2, PRELUDIO, MOUNTAINKING, AMERICAN, ELYTRA; many for CONCERTO1043, ANITRA, TROLDTOG, TROLDHAUGEN: up to 11 notes at once). On the virtual drive the conversion took about 9-10 s for the largest (AMERICAN, 49 KB); on a real 1581 or 1541 the bus's time comes first (about 100 s for 49 KB at 491 bytes a second, [above](#loading-and-the-cache-010)): to measure on the user's machine (TO TEST). The C128 boot and the true drive not checked again. The 10 Bach pieces added later that day (all small, 4-14% of MBUF): `GOLDBERG` and `AIR` opened from Bench's BACH folder (true drive, warp) and played (AIR, four parts on one SID: OUT OF VOICES). The new selection (2026-12-13), opened from Bench's folders (true drive, warp): `CONCERTO1042` (fast, 5 channels: on one SID OUT OF VOICES), `OMENSCH` (slow, four organ voices, PIPE ORGAN), `GIGUE`, `PARTGIGUE` (two SIDs: HARPSI FAT on voices 4 and 1, the layer an octave up, detuned 5), `REDAPPLERAG` and `JOHNNYCOCK` (FOLK) played with no message but OUT OF VOICES; the voices' SID registers as the new sounds have them (BOWED CHAIN's head: a pulse sweeping $40 a frame, AD $22, then BOWED's saw, AD $34 SR $B7). The second SID answers in VICE only with a sound device running (a WAV file will do).

## On a plain C64: one SID

- **Voices** (from the comparison in [SOUND.md](SOUND.md#how-other-sid-players-do-it)): a new note takes the free voice that was let go longest ago (its release the most faded), else the oldest held note's; on a U64 first a voice on the SID that already plays this channel, so the filter and the stereo place follow the channel. A file player looks ahead and gives a stolen voice its hard restart 2 frames early. A note off is found by channel and key, velocity 0 counts as one, and only the gate goes off. While the sustain pedal (CC 64) is down, notes off wait. Notes that found no voice may wait in a reserve and come in when one is free (as Cynthcart does).
- **An instrument a channel**: a MIDI program (0-127, the General MIDI names) chooses an instrument made in the instrument editor ([SOUND.md](SOUND.md)): the waveform, the envelope, the pulse width, a vibrato, the filter. A note sets the pitch and how long it is held. Channel 10 (drums) plays effects from a drum table (`DRUMS.SN64` is on the disk), one per key.
- **Timing**: the raster IRQ (50 or 60 a second) is too coarse for fast notes at 96 ticks a quarter (at 120 bpm a sixteenth lasts 6 frames on PAL: enough; a 32nd, 3). A CIA timer at 200-300 Hz is finer; or the frame's tick count is a fixed-point sum so no time is lost, only the moment rounded.
- **Reading the file**: type 0 (one track) as it comes, event by event; type 1 (a track a part) merged when it is loaded, into one stream in memory. Running status, the tempo changes (`FF 51`), notes off as note on with velocity 0. Sysex and the other meta events skipped.
- **Memory**: a file in the TPA up to about 30 KB; longer files from the REU, or read from the disk while playing (a 1541 is fast enough for the data rate of most files, not for seeking).

## On an Ultimate 64

What the U64 gives (its documentation, below; to be tried on the user's machine, firmware before 3.15):

- **More SIDs.** The two UltiSIDs can each be placed at an address of their own ($D400, $D420, $D500 ...), and with the address range split, the U64 has up to **8 SIDs: 24 voices and 8 filters**. With 6 voices the prelude plays as written; with 24, a whole piano part with the pedal down. The player finds which addresses answer (it writes and reads back a SID register that can be read, or asks the Ultimate's configuration through its command interface, `common/uci.inc`).
- **Stereo.** Each SID has its own place in the U64's audio mixer: the left hand on one, the right on another; or a channel's pan (`CC 10`) choosing the SID.
- **Speed.** The turbo CPU (up to 48 MHz) merges a type 1 file at once and leaves time for a busy screen. The letters (`H`, [SYS.md](SYS.md#the-letters)) say whether a program runs right in turbo; MIDIPLAY has no `H` yet, as its search for a second SID counts loops ([SYS.md](SYS.md#turbo-h-which-programs)), so Minibench's TURBO AUTO runs it at 1 MHz (TURBO ON still runs it fast).
- **Memory.** An REU of up to 16 MB holds any file whole, and many; xdos64's named blocks keep the last one played.
- **No MIDI port.** The Ultimate does not emulate a MIDI cartridge (Sequential, Passport, Datel) as far as its documentation and users' reports go, and its USB port is not a MIDI interface. Playing from a keyboard would need a real MIDI cartridge on a real C64: later, if ever.

## Its parts, and what they share

| Part | From | New |
| --- | --- | --- |
| the screen, the buttons, the chooser, quitting | the app conventions ([APPS.md](APPS.md)), `chooser.inc` with `.MID` shown first ([NEEDS.md](NEEDS.md), 7) | – |
| the instruments | Sonido64's rows and driver (`src/sound.s`): a note is an effect with its pitch given | a call that plays a row at a given pitch on a given voice of a given SID |
| the SIDs | – | finding them; the driver with more than three voices (the driver's voice numbers: "positive numbers stay free for more voices, e.g. 8 SIDs") |
| the MIDI file | – | the reader (type 0, type 1 merged), the tempo, the voice allocation |
| the keyboard on screen | KEYCAPS (`cmds/keycaps.s`) | 5 octaves, lit by the notes |

## Questions

- Its name: MIDIPLAY, or a name in Sonido64's family (Sonido's player)?
- Instruments: one Sonido64 table for all 128 General MIDI programs (128 rows of 12 bytes, 1.5 KB), or a few sounds and a map?
- Sonido64 itself: should it play a MIDI file's notes with the effect being edited, to hear an instrument in a tune?
- First build: one SID and type 0 files only, then more SIDs and type 1?

Sources on the U64: the Ultimate documentation's [MultiSID setup](https://1541u-documentation.readthedocs.io/en/latest/config/multi_sid.html) and [Ultimate-64 guide](https://1541u-documentation.readthedocs.io/en/latest/ultimate64-manual.html).
