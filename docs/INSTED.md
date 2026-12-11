# INSTED, the instrument editor (a first sketch)

**INSTED 0.01** (2026-12-11; the name is for now): browse the instruments of an instrument library ([SOUND.md](SOUND.md#instrument-libraries), `.IN64`), play them from the C64's keyboard, and change their bytes a little. It plays through the instrument engine MIDIPLAY uses (`common/instr.inc`), so an instrument sounds here as it will in MIDIPLAY. Source: `cmds/insted.s` (its own linker config, `cmds/insted.cfg`), on both disks.

```
INSTED ["]NAME["]       the library NAME
INSTED                  GM.IN64, from the drive INSTED was loaded from
```

Without the library (or with a file that is not one) the drive's answer is shown and a small set built in is used (MIDIPLAY's: one sound for each General MIDI family, and the drums).

## The screen

```
* INSTED  V0.01 ========================      the title bar, the close box
 OPEN  SAVE  QUIT  F1 OCTAVE 3 F7             the button bar
 000 ACOUSTIC GRA     GM.IN64         *       the instrument; the library (* changed)
 AD      09           000 ACOUSTIC GRA ^      the fields (left), the list (right),
 SR      48           001 BRIGHT ACOUS        the scroll bar (column 39)
 WAVE    40  PUL      002 ELECTRIC GRA #
 W.TABLE 00  OFF      ...
 PULSE   400 25%
 P.SWEEP 00  0
 VIBRATO 00  OFF
 V.DELAY 00  0
 GLIDE   00  OFF
 TRANSP. 00  0
 DETUNE  00  0
 FILTER  00  OFF
 CUTOFF  00
 C.SWEEP 00  0
 RESTART 81  HR1 T    014 TUBULAR BELL V
 -  +           1 ---  2 ---  3 C-3           - and +; the three voices
 (the piano keyboard, C2-E7, three rows)      lit by the notes, clicked to play
 CRSR SOUND, FIELD  + - CHANGE (SHIFT)
 PLAY: Z S X D C V... Q 2 W 3 E R 5...
 LIBRARY LOADED                               the status line
```

The fields are the 16 bytes of the instrument ([SOUND.md](SOUND.md#an-instrument-the-second-proposal-16-bytes)), in hex, decoded where it is short: the waveform as TRI, SAW, PUL, NOI (or the letters T S P N of several) and SYN, RNG, S+R, TST; the pulse width (12 bits) as a share; signed values (the sweeps, transpose, detune) in decimal; vibrato as D (depth) and S (speed); the filter as its modes (L B H) and R the resonance; restart as HR and its frames, T the test bit, L legato.

## Keys and the mouse

| Key | Does |
| --- | --- |
| CRSR up / down, F3 / F5, HOME | the instrument: one, a page, the first |
| CRSR left / right | the field |
| `+` `-` (SHIFT: a bigger step) | change the field: a step of 1, SHIFT 16 (the high nibble); the waveform by $10 (SHIFT: 2, the sync, ring and test bits), the pulse width by $10 (SHIFT $100), transpose by 1 (SHIFT an octave), restart by 1 (SHIFT $40: legato, the test bit) |
| Z S X D C V G B H N J M | the piano, C to B; Q 2 W 3 E R 5 T 6 Y 7 U I the octave above, to C. Held as long as the key is held: up to three notes at once |
| F1 / F7 | the octave down / up (Z plays C-0 to C-7; 3 at the start: C-3) |
| O, C= + O | OPEN: another library, with the file chooser |
| C= + S | SAVE: the library written back where it came from (the built-in set as `NEW.IN64`) |
| RUN/STOP | all notes off |
| C= + Q, the close box, QUIT | quit; with changes not saved it asks first (Y / N) |

The mouse (a 1351 in port 1): the buttons, an instrument in the list, a field, the scroll bar (arrows, track, thumb, as everywhere), and the piano keyboard: a key sounds while the button is held (the black keys in the right half of the top two rows). A change is in the library in memory at once and is heard at the next note.

**How the piano is read.** GETIN gives no releases, so INSTED reads the keyboard matrix itself once a frame (as KEYS does), port 1's lines masked so the mouse's buttons are not keys; with C= held the piano is silent (C= + Q, + O, + S). A note takes a free voice, else the one let go longest ago, else the oldest held; an instrument that glides or is legato plays on the voice held, as on a MIDI channel.

## Next

- SAVE under another name (a name typed on the status line); NEW, copying an instrument, its name edited.
- Hex typed into a field; a field dragged with the mouse (GUI.md, Fields).
- The wave table edited (rows), the banks and kits shown.
- The scope; more SIDs on the U64.
- A name for the app, and an extension of its own in the chooser's mask.
