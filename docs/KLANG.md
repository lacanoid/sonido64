# KLANG, the instrument editor (a first sketch; INSTED up to 0.03)

**KLANG** (called INSTED up to 0.03: "insted" read as "instead"; *Klang* is the German word for sound and tone colour, with its tradition in electronic music) **0.01** (2026-12-11): browse the instruments of an instrument library ([SOUND.md](SOUND.md#instrument-libraries), `.IN64`), play them from the C64's keyboard, and change their bytes a little; **0.03** (2026-12-11): the list at the left, the main keys a two-octave piano, a voice test (F2); **0.04** (2026-12-11): the layers page (F6), the piano plays the layers, SAVE writes `.IN64` version 3; **0.05** (2026-12-12): the gui64 look, as KLING and Minibench: the chars14_mac font ([FONT.md](FONT.md)) with its window pieces (the title bar's stripes and close box, the scroll bar's arrows and track, the list's edge), black ink and a paper colour per cell, light and dark ([GUI.md](GUI.md#light-and-dark)); the file chooser stays in the ROM font; **0.06** (2026-12-12): the file chooser in KLANG's own skin (chars14_mac, no font switch; [GUI.md](GUI.md#choosing-a-file), Skins); **0.07** (2026-12-12): the chains page (F6 from the layers page), the piano plays chains, SAVE writes `.IN64` version 4; **0.08** (2026-12-12): marks for the sounds with layers (a stack) and a chain (an arrow), in the list, the header and on the layers and chains pages; a tab bar (SOUND, LAYERS, CHAIN) for the pages, clicked or F6; the pages titled with their instrument, saying when it has none and how to add them. **0.13** (2026-12-12): chords on every SID found: two SIDs, six voices (below, [Chords on two SIDs](#chords-on-two-sids-013)); **0.22** (2026-12-14): the layers and the chain drawn as bands, a sound picked from the list ([below](#bands-and-picking-022)). It plays through the instrument engine MIDIPLAY uses (`common/instr.inc`), so an instrument sounds here as it will in MIDIPLAY. Source: `cmds/klang.s` (its own linker config, `cmds/klang.cfg`), on both disks.

What each field does to the sound, in synth terms, with recipes (which field to change for what): [SYNTHESIS.md](SYNTHESIS.md#4-an-instrument-as-a-synth-patch).

```
KLANG ["]NAME["]       the library NAME
KLANG "NAME",U /D10    the same, on drive 10 (KLANG 0.02)
KLANG                  GM.IN64, from the drive KLANG was loaded from
```

`/Dn` gives the library's drive, as MIDIPLAY takes it ([SHELL.md](SHELL.md), Arguments): Minibench gives it when a `.IN64` on another drive than its own is opened (RETURN on it: KLANG.R64 claims `.IN64`), so a library on drive 10 opens though KLANG was loaded from 8. Without it, the drive KLANG came from. While a file is read or written the sprites are off (0.28: the scopes' sprites made the KERNAL miss bits, [SPEED.md](SPEED.md#disks-the-serial-bus)).

Without the library (or with a file that is not one) the drive's answer is shown and a small set built in is used (MIDIPLAY's: one sound for each General MIDI family, and the drums).

## The screen

```
o KLANG  V0.33  GM.IN64* ===============      the title bar: the library (* changed)
 OPEN  SAVE  TEST  QUIT F1 OCTAVE 3 F7        the button bar (F3 F5 F2 F8)
 . ABCDEFGHIJKL .  A01 GRAND PIANO           the banks; the instrument
 01 GRAND PIANO     AD      09                the list (left): a bank of 16, 12 seen;
 02 BRIGHT PIANO    SR      48                the fields (right)
 03 ELECTRIC GRAND  WAVE    40  PUL
 04 HONKY-TONK      W.TABLE 00  OFF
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
                    RESTART 82  HR2 T
 -  +  <  >     1 ---  2 ---  3 ---           the instrument, the value; the voices
 (the piano keyboard, C2-E7, three rows)      lit by the notes, clicked to play
 +- SOUND  CRSR FIELD (C=: BIG)  F6 PAGE      the keys
  SOUND   @LAYERS   ~CHAIN  SIDS 2 $D420      the tab bar (the page); the SIDs found
 LIBRARY LOADED                               the status line
```

The screen in chars14_mac (0.05): `o` is the close box; the piano is [drawn in a mode of its own](#the-pianos-picture-031). Here `@` stands for the stack and `~` for the arrow (below).

<img src="img/screens/klang.png" alt="KLANG 0.18, light: the layers page of FAT PAD, the list's marks" width="640"> <img src="img/screens/klang_dark.png" alt="KLANG 0.18, dark (make THEME=dark): CHN BELLS, layered and chained, its 16 bytes" width="640">

**The banks** (0.33, as [MIDIPLAY's](MIDI.md)): the letters `A` to `O` above the list, `C05` sound 05 of bank C everywhere a sound is named. The list shows 12 of the bank's 16, following the chosen one. SHIFT + + and - or a click on a letter: another bank, the same place in it.

**The scopes** (0.20; the user: "add oscilloscopes from sonido to klang"): below the list (rows 15-17, the list 12 rows since), one per voice, its number in its colour: KLING's trace (`common/scopedraw.inc`), about two periods whatever the pitch, scaled by the envelope, in `COL_TRACE` (sprites 4-6); two SIDs: each sprite two half-high traces, voices 1-3 above, 4-6 below. Only voice 3 can be read from the SID, so they are worked out from the engine's state (waveform, pulse width, noise; an envelope from AD/SR and the gate, the SID's rates, within a frame or two of ENV3 in VICE): the sound is untouched (the SID's registers frame for frame as 0.19's, PAL and NTSC). A frame samples the next voice sounding (about 4000 cycles), the next draws it (4000-9500, noise the most): a note alone at 25 a second; the main loop still keeps up on NTSC (`-D SCOPE_TIME` builds measure it). Since 0.29 MIDIPLAY 0.31's faster way (`SC_FAST`, [MIDI.md](../common/scopes.inc)): a trace only when it changes, each voice's shape kept and scaled (366 bytes of code and tables, 171 of variables; `scope_on` puts `$FF` in `sc_ke`). In VICE, a note held 3 s: 19 traces drawn, 75 before (every second frame, the same picture again); the SID's registers written as 0.28's, the sound the same (its WAV's correlation 0.9997).

**Which sounds are layered or chained** (0.08; the user, on the real machine: "i can't see which instruments are layered"). Two marks, drawn into KLANG's font (codes $E2-$E3; `CH_LAYERS`, `CH_CHAIN` in `common/glyphs.inc`): **a stack** (two sheets, one over the other) **before the name** of a sound with layers, **an arrow after it** for a sound with a chain; both when it has both. They are in the list, in the header (the chosen instrument), on the layers and chains pages (each layer's and step's sound), in the voices row (a voice playing a layer, a chain gone on) and on the tabs, which so are their legend. A sound "has layers" when its entry has a sound in it: setting both OFF takes the mark away though the entry stays. The marks are a bit each per instrument (64 bytes), worked out when the library is read and after each change on the layers or chains page, so drawing the list is as fast as before.

```
 03@FAT SAW LEAD                             layered (FAT SAW LEAD: a saw 20 steps up)
 07 CHAIN FLUTE   ~                          chained (the chiff, then FLUTE)
 15@CHAIN BELLS   ~                          both
```

**The tab bar** (0.08, row 23, as [GUI.md](GUI.md#the-tab-bar-row-23-a-programs-views)): SOUND (the 16 bytes), LAYERS, CHAIN; the page shown lit (`COL_SEL`), the others grey. A click on a tab shows its page; F6 still goes to the next (its key, as the tabs have no letters of their own: S, L and C are the piano's). The help row above says `F6 PAGE`. The piano's keys (`PLAY Z../ Q..P`, 0.07 there) gave the row up: the piano on the screen shows them, and this page lists them.

The fields are the 16 bytes of the instrument ([SOUND.md](SOUND.md#an-instrument-the-second-proposal-16-bytes)), in hex, decoded where it is short: the waveform as TRI, SAW, PUL, NOI (or the letters T S P N of several) and SYN, RNG, S+R, TST; the pulse width (12 bits) as a share; signed values (the sweeps, transpose, detune) in decimal; vibrato as D (depth) and S (speed); the filter as its modes (L B H) and R the resonance; restart as HR and its frames, T the test bit, L legato.

## The layers page (F6)

F6 (or the LAYERS tab) shows, in place of the 16 bytes, the chosen instrument's **layers** ([SOUND.md](SOUND.md#layers-as-built-2026-12-11)): up to two more instruments played with it, each on a voice of its own; F6 again shows its chains (0.07; below), and F6 a third time the 16 bytes (each page keeps its chosen field). The fields:

```
o KLANG  V0.08 =========================
 OPEN  SAVE  TEST  QUIT F1 OCTAVE 3 F7
 . ABCDEFGHIJKL .   J07@FAT STRINGS
 ...                @ LAYERS OF J07            whose they are (0.08)
                   r@FAT STRINGS     SAW      the sound itself (0.22: a band each)
                   |LAYER 1 30  D01            the layer's sound (OFF: none),
                   |  STRING ENS 1   SAW       its name (and its marks), wave
                   |DETUNE  F0  -16            frequency steps, signed
                   |TRANSP. 00  0              semitones, signed
                   |DELAY   00  0              frames before it starts
                   rLAYER 2 32  50
                   |  SYNTH STR 1    SAW
                   |DETUNE  08  +8
                   |TRANSP. 0C  +12
                   |DELAY   0A  10
                                               (NO LAYERS: > TO ADD, or
                    PLAYED WITH IT, EACH        THEIR OWN @~ IGNORED)
                    ON ITS OWN VOICE
 -  +  <  >     1 ---  2 ---  3 ---            (@ after a voice's number: a layer)
 (the piano keyboard)
 +- SOUND  CRSR FIELD (C=: BIG)  F6 PAGE
  SOUND   @LAYERS   ~CHAIN  SIDS 1 $D400       (LAYERS lit)
```

The row above the explanation (0.08) says `NO LAYERS: > TO ADD` for an instrument without any (`>`: CRSR right, or the `>` button, on a LAYER field), and `THEIR OWN @~ IGNORED` when a layer's sound has layers or a chain of its own, shown by its marks: those are not played (a layer's own layers are not followed, by design; a chain is the first sound's, [SOUND.md](SOUND.md#chains-as-built-2026-12-12)).

CRSR up / down choose a field, CRSR right / left change it as on the first page: a layer's sound by 1 (C= 16) from OFF through 0 to the last instrument and round to OFF; detune by 1 (C= 16), transpose by 1 (C= an octave), delay by 1 (C= 16). The first change to an instrument without layers gives it an entry in the library (at its end); setting both sounds OFF leaves it, harmless. **GM.IN64's room in MIDIPLAY** (2026-12-13: 6280 bytes, MIDIPLAY reads 6656, [SOUND.md](SOUND.md#layers-as-built-2026-12-11), Room): 376 bytes left, about 13 new instruments or 40 layer entries; past that MIDIPLAY plays its built-in sounds. Its fat sounds (bank 8): 136 FAT PIANO, 137 FAT EP 2PW, 148-155 (FAT SAW LEAD to FAT POLYSYN), 164 FAT SUB BASS, 165 FAT SAW 5TH. The piano plays the layers at once (a change is heard at the next note), on KLANG's three voices: a note of a sound with two layers takes all three, so one note at a time (a second note drops the layers it has no voice for; the note's own voice as before). The voices row shows the stack after the number of a voice playing a layer (`+` before 0.08). SAVE writes version 4 (0.07; a library of version 2 or 3 opened gets the sections it lacks, empty).

## The chains page (F6 twice)

The chosen instrument's **chain** ([SOUND.md](SOUND.md#chains-as-built-2026-12-12), 0.07): up to two more instruments it goes on as, on the same voice, one after the other (an attack, a body, a tail); F6 again goes back to the 16 bytes. The fields:

```
o KLANG  V0.08 =========================
 OPEN  SAVE  TEST  QUIT F1 OCTAVE 3 F7
 . ABCDEFGHIJKL .   K11 CHAIN PIANO ~
 ...                ~ CHAIN OF K11             whose it is (0.08)
                   rK11-6>K12-20>K13           the parts (0.22): number, link
                   |PUL   PUL    TRI           (frames, > the arrow), wave

                   rCHAIN 1 AB  K12            the next sound (OFF: none),
                   |  CHAIN PIANO BO PUL       its name (and its marks)
                   |AFTER   06  6              frames (0: WT END, when the
                   |MORPH   00  ENV             wave table stops); how
                   rCHAIN 2 AC  K13            the one after it
                   |  CHAIN PIANO TA TRI
                   |AFTER   14  20             frames after the first step
                   |MORPH   00  ENV
                                               (NO CHAIN: > TO ADD, or
                    IT GOES ON AS THESE,        THEIR OWN @~ IGNORED)
                    ON THE SAME VOICE
 -  +  <  >     1 ---  2 ---  3 ---            (~ after a voice's number: a chain gone on)
 (the piano keyboard)
 +- SOUND  CRSR FIELD (C=: BIG)  F6 PAGE
  SOUND   @LAYERS   ~CHAIN  SIDS 1 $D400       (CHAIN lit)
```

MORPH is the step's how byte, decoded: `ENV` the envelope goes on (the next sound's rates and sustain from the level reached) or `ATK` a new attack (bit 7: the gate off a frame, then the next sound's attack from that level); then `P` (bit 6: the pitch kept) or `G` and the frames of a glide to the next sound's note (bits 0-3). CRSR right / left: a chain's sound as a layer's (OFF, 0 to the last); AFTER by 1 (C= 16); MORPH by 1, the glide's frames (C= $40: through `P`, `ATK`, both). The first change to an instrument without a chain gives it an entry at the library's end; a new layer entry (the layers page) moves the chains up to make room. The piano plays the chains at once (at the next note); the voices row shows `>` after the number of a voice whose chain has gone on.

## Bands and picking (0.22)

The user: "nice visual display of layered instruments as layers, one under another. nice display of chained instruments. possibility to change a layer (or chain part) voice/instrument/sound."

<img src="img/screens/klang_bands.png" alt="KLANG 0.22: FAT STRINGS's three bands while a note plays, voices 3, 2 and 1" width="640"> <img src="img/screens/klang_chain.png" alt="KLANG 0.22: CHN PIANO's parts, the second lit while it plays" width="640">

**Bands.** Each sound played at once is a band, one under another: on the layers page the sound itself (its number, name, waveform), then LAYER 1 and LAYER 2 with their fields; on the chain page CHAIN 1 and CHAIN 2. A band starts with a rule (`r` above: the font's letters with a line on top, codes $40-$7F) and is held by a bracket in column 19 (`|`: CH_CORNER_TR, CH_EDGE_R). While a band sounds, the top of its bracket shows the voice playing it (1-6) in that voice's colour, the scopes' numbers', and below it the voice's envelope as a meter (the scopes' model, `sc_lh`). A sound's waveform (TRI SAW PUL NOI, the letters of several) is after its name.

**The chain** is drawn left to right on rows 4-5: each part's number with its waveform below, between them a link: a line, the frames it waits (`WT`: until the wave table stops) and the arrow. While a note plays, the part it has reached is lit in its voice's colour (the others grey), as is its band.

**Picking a sound**: RETURN on a layer's or a step's sound (or a click on the chosen one, its name row too; on the chain page a click on a part chooses its step's sound) starts picking: the field turns yellow, the list lights the sound and follows it, the status line says `PICK: + - CRSR, A CLICK; RETURN, STOP`. `+` `-` and the four CRSR keys take the next or the one before (OFF at the ends), SHIFT + `+` `-` 16 on, a click in the list that sound; each change is heard at once (a short note of the instrument, the C above the octave's) and is in the library as any change, saved with SAVE. RETURN keeps it, RUN/STOP puts the old sound back (and the `*` as it was); any other key or a click elsewhere keeps it and does what it does. The piano plays meanwhile. CRSR right / left on a sound field steps it as before, now heard at once too. A layer's voice is not chosen: each note takes the voices free (above), and the band shows which.

## Chords on two SIDs (0.13)

The user (U64, two SIDs): "consider adding support for more sids to klang, too, so i can play fat chords!" The piano plays on **every voice of every SID found**: three on one SID, **six with a second** (at $D420, $D500 or $DE00, found at the start as MIDIPLAY finds it: `common/sidfind.inc`, the SIDS line says which). Each held key takes a voice, a layered sound's note two or three (its layers); a key let go lets its voices go. The voices are taken as in MIDIPLAY (`note_play`, `common/instr.inc`): a note's own voice is a free one or the one let go longest ago, else a held layer's (the layer dropped), else the oldest held note's (cut short); a layer only a free or let-go voice, never a held note's. Out of voices this happens **quietly** (no message: the voices row shows the new note in the voice it took). So with two SIDs: six plain notes; a sound with one layer, three fat notes; with two layers (FAT PIANO 136, FAT SAW LEAD 148 ...) two fat notes, a third and fourth key taking the layers' voices. One SID plays exactly as before (the SID's registers the same, note for note, in VICE).

The voices row with six voices: closer, from column 11, each the number in its colour and the note (`1C-3 2E-3 ...`); a layer's or a chained voice shows its mark in the number's place (no room for both). The second SID's voices have the first's colours, on the piano too.

**Which chords the keyboard can see.** The C64's keyboard is a matrix of 8 x 8 wires: three keys held so that two share a column and two share a row (an L) make the matrix see a fourth, phantom key. It is not a key missing but one added: a wrong note, or a key KLANG does not use. Worked out for the triads in root position: of the major and minor chords on the bottom row (Z ... /) only C# major (S V H: a phantom SHIFT, harmless) and F minor (V H ,: a phantom `:`, harmless) make one; on the top row (Q ... P) C# major (2 R 6: a phantom left arrow, harmless), **G# major (6 I 0) adds R (an F)** and **F minor (R 6 I) adds 0 (a D#)**. Chords of four or more keys make phantoms more often. Every other major and minor chord in root position sounds as played.

**More SIDs** (not done): the Ultimate 64 can put a third and fourth SID at other places ($D500, $DE00, $DF00 ...). The engine has room for six voices and two chips (MIDIPLAY's too); twelve need about 310 more bytes of KLANG's variables (it has about 110 left; the library would lose a page), its tables made longer in the shared engine, and the voices row has no room for twelve. Looking for them would also write to $DF00, the REU's registers (and the Ultimate's command interface at $DF1C). So KLANG looks for one more SID, as before: $D420, $D500, then $DE00 (I/O 1: on a machine with a cartridge there, as MIDIPLAY and INFO already do).

## Keys and the mouse

| Key | Does |
| --- | --- |
| Z S X D C V G B H N J M , L . ; / | the piano, C to the E above (two octaves less a bit, as trackers have it) |
| Q 2 W 3 E R 5 T 6 Y 7 U I 9 O 0 P | an octave higher, C to the E above. A key sounds as long as it is held, up to three notes at once (six with a second SID, 0.13); with SHIFT held it still plays (just the note), with C= held it does not |
| F1 / F7 | the octave down / up (Z plays C-0 to C-7; 3 at the start: C-3) |
| `+` `-` (SHIFT: a page), HOME | the instrument: the next, the one before, the first |
| CRSR down / up | the field |
| CRSR right / left (with C= held: a bigger step) | change the field: a step of 1, with C= 16 (the high nibble); the waveform by $10 (C=: 2, the sync, ring and test bits), the pulse width by $10 (C= $100), transpose by 1 (C= an octave), restart by 1 (C= $40: legato, the test bit). (SHIFT cannot be the bigger step: SHIFT + CRSR right is CRSR left; with C= held the KERNAL gives CRSR left for both, so KLANG reads SHIFT from the keyboard matrix: C= + SHIFT + CRSR is the bigger step left) |
| RETURN (0.22) | on a layer's or a chain step's sound: pick it from the list ([Bands and picking](#bands-and-picking-022)) |
| F6 (or a tab clicked, 0.08) | the layers page (0.04), the chains page (0.07), and back to the 16 bytes |
| F2 (F4), TEST | the voice test (below) |
| F3, C= + O, OPEN | another library, with the file chooser |
| F5, C= + S, SAVE | the library written back where it came from (the built-in set as `NEW.IN64`) |
| RUN/STOP, F8, C= + Q, the close box, QUIT | quit; with changes not saved it asks first (Y / N) |

None of the keys but the piano's is in the piano's rows: O no longer opens (0.02 had O for OPEN, RUN/STOP for all notes off).

**The voice test** (F2, F4 or TEST; 0.03): can each SID voice be heard, is the system set up right? A square wave plays on each voice in turn, half a second each and each higher (C-4, E-4, G-4, then C-5, E-5, G-5 on the second SID), the status line saying which: `SID 1 $D400 VOICE 2`. Then on each SID a low saw through its filter, the cutoff rising (`SID 1 $D400 FILTER`). Then what was found: `1 SID $D400: NO SECOND SID FOUND` or `2 SIDS: $D400 $D420`. A key or a click stops it (`TEST STOPPED`); every SID is silent after. The second SID is looked for at the start as MIDIPLAY does (`common/sidfind.inc`: $D420, $D500, $DE00) and shown on the SIDS line; KLANG plays on its voices too (0.13; three before).

The mouse (a 1351 in port 1): the buttons, the tabs (0.08), an instrument in the list, a bank's letter, a field, the wheel (over a field its value, a step a notch; else a sound a notch), and the piano keyboard: a key sounds while the button is held (the black keys in the right half of the top two rows). A change is in the library in memory at once and is heard at the next note.

**How the piano is read.** GETIN gives no releases, so KLANG reads the keyboard matrix itself once a frame (as KEYCAPS does), port 1's lines masked so the mouse's buttons are not keys; with C= held the piano is silent (C= + Q, + O, + S, + CRSR). A note takes a free voice, else the one let go longest ago, else a layer's, else the oldest held; its layers only voices free or let go; an instrument that glides or is legato plays on the voice held, as on a MIDI channel, its layers with it (`note_play`, shared with MIDIPLAY).

**Memory** (0.05; 0.29: the tables and code to $657F, the variables $6580-$77FF (the fast scopes'); 0.27, [ROOM.md](ROOM.md): the tables and code to $667F (2 KB more), the variables $6680-$77FF, the library $7800-$9FFF (10 KB, GM.IN64 5965 bytes), the TV off's 6 pages lent at LIB; 0.22: the bands and picking, `cmds/klang_bands.inc` in HICODE, about 1.2 KB: the tables and code to $5E7F, the variables $5E80-$6FFF, the library $7000- (12 KB, GM.IN64 is 6.1); KLANG.R64 87 blocks, 82 before; 0.21: the tables and code to $59BF (sys_init and the TV off), the variables $59C0-$6AFF, the library $6B00- (13.25 KB); 0.20: the program to $373F, the scopes' sprites $3740-$37FF, the tables and code to $58BF, the variables $58C0-$69FF, the library $6A00-$9FFF, 13.5 KB): the program to $37FF, the font at $3800 (chars14_mac's codes $00-$DF, then the piano's two half-ink keys at $E0-$E1 and the two marks at $E2-$E3, drawn in) and the pointer's sprite at $3FC0 (both in the VIC's first 16 KB), the tables (texts, the note table, the built-in sounds), the file chooser's code and some of KLANG's own (the marks worked out, the tab bar, the piano keyboard's lighting; the feedback line's in a FEEDBACK build, [FEEDBACK.md](FEEDBACK.md), with the line editor) $4000-$55FF, the variables $5600-$66FF (0.15: $4000-$5407 and $5408-$64FF before the line editor; $539F, $53A0 before the chooser's fake folders, whose separator code is after the font; $5360 before 0.13: the tables took $40 of their spare room for the six voices' code; $5160-$61FF before the feedback line, to $50FF and from $5100 before 0.08; cleared by the page at the start), the library $6700-$9FFF (14.25 KB since 0.15; 14.75 KB before, 15.5 KB before the feedback line, 18.25 KB in 0.04, 20 KB before).

## The piano's picture (0.31)

The user (2026-12-25): "the black keys don't look and light up quite right". Before, a black key was the right half of its white key's cell, and lighting it blackened the other half: a text cell has one paper colour. Now the piano's three rows are in the VIC's **extended background colour mode**, by two raster splits (`kb_split`, lines 203 and 227):

- the cell's **background** is the white key: white, or the colour of the voice that plays it ($D021-$D024);
- the cell's **ink** is the black key: black, or its voice's colour (darker than on a white key, to stand out of the white: cyan, green, blue);
- a black key is 6 pixels wide, over the line between its two white keys: 4 in its own cell, 2 in the next, which stay black as its shaded side when it is lit.

That mode has 64 characters, all used by the font, so the rows have a character set of their own: eight characters just after the program's head, in the block at $0800. While a file loads or is saved, and in the file chooser, the splits are off and the piano is plain text (`kb_plain`): the drive's routines hold interrupts off. To be shared with ORGEL, CARDS and MIDIPLAY.

## Next

- SAVE under another name (a name typed on the status line); NEW, copying an instrument, its name edited.
- Hex typed into a field; a field dragged with the mouse (GUI.md, Fields).
- The wave table edited (rows), the banks and kits shown.
- A third and fourth SID (12 voices; below).
- A name for the app, and an extension of its own in the chooser's mask.
