# A MIDI player (an idea)

**A first sketch (2026-12-11), for discussion.** More sound apps beside Sonido64; the first, a player for MIDI files that plays them on the SID, and on several SIDs on an Ultimate 64. Built as an app of the system ([APPS.md](APPS.md)), so it also tests what [NEEDS.md](NEEDS.md) says an app needs.

## What it does

- Opens a standard MIDI file (`.MID`) with the file chooser and plays it: the notes on the SID's voices, each MIDI channel with its own sound.
- Shows what is playing: which keys are down (a keyboard drawn as KEYS draws one, or a roll of notes going by), the voices in use, the time, the tempo.
- PLAY, STOP, a position to start from; a channel turned off and on (to hear one hand alone); the tempo changed.

## Examples on the disk

Pieces by J. S. Bach. The Prelude is written from the score by `tools/bach_midi.py` (the notes typed there, not taken from other MIDI files), type 0, 96 ticks a quarter note, two channels (the right hand on 1, the left on 2):

| File | Piece | Bars | Notes at once | Size |
| --- | --- | --- | --- | --- |
| `PRELUDE.MID` | the Prelude in C major, BWV 846 (the Well-Tempered Clavier, book 1) | 35 | up to 5 (the held bass and tenor, the broken chord) | 4.3 KB |

The prelude needs more than three voices to sound as written: on one SID the held notes are cut short; on two SIDs (6 voices) it plays whole. A good first test of voice allocation.

`INVENT4.MID`: the two-part invention 4 in D minor (BWV 775), from the Mutopia Project (Bach-Gesellschaft edition, public domain; `data/midi/README.md`). A type 1 file, 3 tracks, 384 ticks a quarter: two voices, so it plays whole on one SID, and tests reading type 1. `CONTRA13R.MID` and `CONTRA13I.MID`: The Art of Fugue, Contrapunctus 13 a 3, rectus and inversus, the mirror fugue (BWV 1080; Mutopia, public domain): three voices, 4 tracks, so each fills one SID. On the .d81 only (43 blocks each).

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
- **Speed.** The turbo CPU (up to 48 MHz) merges a type 1 file at once and leaves time for a busy screen. The letters (`H`, [SYS.md](SYS.md#the-letters)) say whether a program runs right in turbo.
- **Memory.** An REU of up to 16 MB holds any file whole, and many; xdos64's named blocks keep the last one played.
- **No MIDI port.** The Ultimate does not emulate a MIDI cartridge (Sequential, Passport, Datel) as far as its documentation and users' reports go, and its USB port is not a MIDI interface. Playing from a keyboard would need a real MIDI cartridge on a real C64: later, if ever.

## Its parts, and what they share

| Part | From | New |
| --- | --- | --- |
| the screen, the buttons, the chooser, quitting | the app conventions ([APPS.md](APPS.md)), `chooser.inc` with `.MID` shown first ([NEEDS.md](NEEDS.md), 7) | – |
| the instruments | Sonido64's rows and driver (`src/sound.s`): a note is an effect with its pitch given | a call that plays a row at a given pitch on a given voice of a given SID |
| the SIDs | – | finding them; the driver with more than three voices (the driver's voice numbers: "positive numbers stay free for more voices, e.g. 8 SIDs") |
| the MIDI file | – | the reader (type 0, type 1 merged), the tempo, the voice allocation |
| the keyboard on screen | KEYS (`cmds/keys.s`) | 5 octaves, lit by the notes |

## Questions

- Its name: MIDIPLAY, or a name in Sonido64's family (Sonido's player)?
- Instruments: one Sonido64 table for all 128 General MIDI programs (128 rows of 12 bytes, 1.5 KB), or a few sounds and a map?
- Sonido64 itself: should it play a MIDI file's notes with the effect being edited, to hear an instrument in a tune?
- First build: one SID and type 0 files only, then more SIDs and type 1?

Sources on the U64: the Ultimate documentation's [MultiSID setup](https://1541u-documentation.readthedocs.io/en/latest/config/multi_sid.html) and [Ultimate-64 guide](https://1541u-documentation.readthedocs.io/en/latest/ultimate64-manual.html).
