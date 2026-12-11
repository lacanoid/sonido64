# INSTED, the instrument editor (a first sketch)

**INSTED 0.01** (2026-12-11; the name is for now): browse the instruments of an instrument library ([SOUND.md](SOUND.md#instrument-libraries), `.IN64`), play them from the C64's keyboard, and change their bytes a little; **0.03** (2026-12-11): the list at the left, the main keys a two-octave piano, a voice test (F2); **0.04** (2026-12-11): the layers page (F6), the piano plays the layers, SAVE writes `.IN64` version 3. It plays through the instrument engine MIDIPLAY uses (`common/instr.inc`), so an instrument sounds here as it will in MIDIPLAY. Source: `cmds/insted.s` (its own linker config, `cmds/insted.cfg`), on both disks.

What each field does to the sound, in synth terms, with recipes (which field to change for what): [SYNTHESIS.md](SYNTHESIS.md#4-an-instrument-as-a-synth-patch).

```
INSTED ["]NAME["]       the library NAME
INSTED "NAME",U /D10    the same, on drive 10 (INSTED 0.02)
INSTED                  GM.IN64, from the drive INSTED was loaded from
```

`/Dn` gives the library's drive, as MIDIPLAY takes it ([SHELL.md](SHELL.md), Arguments): Minibench gives it when a `.IN64` on another drive than its own is opened (RETURN on it: `INSTED.APP` claims `.IN64`), so a library on drive 10 opens though INSTED was loaded from 8. Without it, the drive INSTED came from.

Without the library (or with a file that is not one) the drive's answer is shown and a small set built in is used (MIDIPLAY's: one sound for each General MIDI family, and the drums).

## The screen

```
* INSTED  V0.04 ========================      the title bar, the close box
 OPEN  SAVE  TEST  QUIT F1 OCTAVE 3 F7        the button bar (F3 F5 F2 F8)
 GM.IN64         *  000 ACOUSTIC GRA          the library (* changed); the instrument
 000 ACOUSTIC GRA ^ AD      09                the list (left), its scroll bar
 001 BRIGHT ACOUS   SR      48                (column 18), the fields (right)
 002 ELECTRIC GRA # WAVE    40  PUL
 003 HONKY-TONK P # W.TABLE 00  OFF
 ...                PULSE   400 25%
                    P.SWEEP 00  0
                    VIBRATO 00  OFF
                    V.DELAY 00  0
                    GLIDE   00  OFF
                    TRANSP. 00  0
                    DETUNE  00  0
                    FILTER  00  OFF
                    CUTOFF  00
                    C.SWEEP 00  0
 014 TUBULAR BELL V RESTART 81  HR1 T
 -  +  <  >     1 ---  2 ---  3 ---           the instrument, the value; the voices
 (the piano keyboard, C2-E7, three rows)      lit by the notes, clicked to play
 +- SOUND CRSR FIELD (C=: BIG) F6 LAYERS
 PLAY Z../ Q..P   SIDS 2 $D400 $D420          the piano's keys; the SIDs found
 LIBRARY LOADED                               the status line
```

The fields are the 16 bytes of the instrument ([SOUND.md](SOUND.md#an-instrument-the-second-proposal-16-bytes)), in hex, decoded where it is short: the waveform as TRI, SAW, PUL, NOI (or the letters T S P N of several) and SYN, RNG, S+R, TST; the pulse width (12 bits) as a share; signed values (the sweeps, transpose, detune) in decimal; vibrato as D (depth) and S (speed); the filter as its modes (L B H) and R the resonance; restart as HR and its frames, T the test bit, L legato.

## The layers page (F6)

F6 shows, in place of the 16 bytes, the chosen instrument's **layers** ([SOUND.md](SOUND.md#layers-as-built-2026-12-11)): up to two more instruments played with it, each on a voice of its own; F6 again goes back (each page keeps its chosen field). The fields:

```
* INSTED  V0.04 ========================
 OPEN  SAVE  TEST  QUIT F1 OCTAVE 3 F7
 GM.IN64            150 FAT STRINGS
 ...                LAYER 1 30  48             the layer's sound (OFF: none),
                      STRING ENS 1             its name
                    DETUNE  F0  -16            frequency steps, signed
                    TRANSP. 00  0              semitones, signed
                    DELAY   00  0              frames before it starts

                    LAYER 2 32  50
                      SYNTH STR 1
                    DETUNE  08  +8
                    TRANSP. 0C  +12
                    DELAY   0A  10

                    PLAYED WITH IT, EACH
                    ON A VOICE: F6 BACK
 -  +  <  >     1 ---  2 ---  3 ---            (+ after a voice's number: a layer)
 (the piano keyboard)
 +- SOUND CRSR FIELD (C=: BIG) F6 FIELDS
```

CRSR up / down choose a field, CRSR right / left change it as on the first page: a layer's sound by 1 (C= 16) from OFF through 0 to the last instrument and round to OFF; detune by 1 (C= 16), transpose by 1 (C= an octave), delay by 1 (C= 16). The first change to an instrument without layers gives it an entry in the library (at its end); setting both sounds OFF leaves it, harmless. The piano plays the layers at once (a change is heard at the next note), on INSTED's three voices: a note of a sound with two layers takes all three, so one note at a time (a second note drops the layers it has no voice for; the note's own voice as before). The voices row shows a `+` after the number of a voice playing a layer. SAVE writes version 3 (a version 2 library opened gets an empty layers section).

## Keys and the mouse

| Key | Does |
| --- | --- |
| Z S X D C V G B H N J M , L . ; / | the piano, C to the E above (two octaves less a bit, as trackers have it) |
| Q 2 W 3 E R 5 T 6 Y 7 U I 9 O 0 P | an octave higher, C to the E above. A key sounds as long as it is held, up to three notes at once; with SHIFT held it still plays (just the note), with C= held it does not |
| F1 / F7 | the octave down / up (Z plays C-0 to C-7; 3 at the start: C-3) |
| `+` `-` (SHIFT: a page), HOME | the instrument: the next, the one before, the first |
| CRSR down / up | the field |
| CRSR right / left (with C= held: a bigger step) | change the field: a step of 1, with C= 16 (the high nibble); the waveform by $10 (C=: 2, the sync, ring and test bits), the pulse width by $10 (C= $100), transpose by 1 (C= an octave), restart by 1 (C= $40: legato, the test bit). (SHIFT cannot be the bigger step: SHIFT + CRSR right is CRSR left; with C= held the KERNAL gives CRSR left for both, so INSTED reads SHIFT from the keyboard matrix: C= + SHIFT + CRSR is the bigger step left) |
| F6 | the layers page, and back (0.04) |
| F2 (F4), TEST | the voice test (below) |
| F3, C= + O, OPEN | another library, with the file chooser |
| F5, C= + S, SAVE | the library written back where it came from (the built-in set as `NEW.IN64`) |
| RUN/STOP, F8, C= + Q, the close box, QUIT | quit; with changes not saved it asks first (Y / N) |

None of the keys but the piano's is in the piano's rows: O no longer opens (0.02 had O for OPEN, RUN/STOP for all notes off).

**The voice test** (F2, F4 or TEST; 0.03): can each SID voice be heard, is the system set up right? A square wave plays on each voice in turn, half a second each and each higher (C-4, E-4, G-4, then C-5, E-5, G-5 on the second SID), the status line saying which: `SID 1 $D400 VOICE 2`. Then on each SID a low saw through its filter, the cutoff rising (`SID 1 $D400 FILTER`). Then what was found: `1 SID $D400: NO SECOND SID FOUND` or `2 SIDS: $D400 $D420`. A key or a click stops it (`TEST STOPPED`); every SID is silent after. The second SID is looked for at the start as MIDIPLAY does (`common/sidfind.inc`: $D420, $D500, $DE00) and shown on the SIDS line; INSTED itself still plays on three voices.

The mouse (a 1351 in port 1): the buttons, an instrument in the list, a field, the scroll bar (arrows, track, thumb, as everywhere), and the piano keyboard: a key sounds while the button is held (the black keys in the right half of the top two rows). A change is in the library in memory at once and is heard at the next note.

**How the piano is read.** GETIN gives no releases, so INSTED reads the keyboard matrix itself once a frame (as KEYS does), port 1's lines masked so the mouse's buttons are not keys; with C= held the piano is silent (C= + Q, + O, + S, + CRSR). A note takes a free voice, else the one let go longest ago, else a layer's, else the oldest held; its layers only voices free or let go; an instrument that glides or is legato plays on the voice held, as on a MIDI channel, its layers with it (`note_play`, shared with MIDIPLAY).

**Memory** (0.04): the program to $3FBF, the pointer's sprite at $3FC0 (in the VIC's first 16 KB), the tables (texts, the note table, the built-in sounds) $4000-$47FF, the variables $4800-$58FF, the library $5900-$9FFF (18 KB; 20 KB before).

## Next

- SAVE under another name (a name typed on the status line); NEW, copying an instrument, its name edited.
- Hex typed into a field; a field dragged with the mouse (GUI.md, Fields).
- The wave table edited (rows), the banks and kits shown.
- The scope; playing on six voices with a second SID (the engine can, as MIDIPLAY): fat sounds as chords (the voices row has room for three).
- A name for the app, and an extension of its own in the chooser's mask.
