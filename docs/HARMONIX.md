# HARMONIX: a synthesizer of harmonics

`HARMONIX ["NAME"]` (`cmds/harmonix.s`, `cmds/harmonix.inc`): an additive synthesizer played like an organ. Each SID voice is one harmonic with its own envelope; sliders set how much of each, and how they come and go. Nearer to the RMI Harmonic Synthesizer (1974: sets of 16 harmonic sliders, envelopes that may be percussive, an LFO, a bend at the attack, an arpeggiator) than to a Hammond.

It is [ORGEL](ORGEL.md)'s source with `HARMONIX = 1`: the keyboards, arpeggiator, sequencer (each pattern with its own meter), drums, setups, staff and chord names are ORGEL's and work the same. In place of its library: 128 instruments of its own. Without the define ORGEL is built as before.

## The instruments

CTRL opens the list from any page, and goes back: a bank of 16, its letters above, as [ORGEL's](ORGEL.md). `+` and `-` (the wheel, a click) another instrument, SHIFT + `+` `-` or a click on a letter another bank; on the other pages too, with the sound's field chosen. What an instrument is made of, yours to change: the page BARS.

| Bank | |
| --- | --- |
| A SYNTHS | GLASS HARMONICS, ADDITIVE LEAD, STARDUST PAD, RESONANT SWEEP, PERCUSSIVE, SOLINA SKY, ODD HARMONICS, ELECTRO BASS, DIGITAL CHOIR, CRYSTAL BELLS, MAGNETIC BRASS, BLOOM, FADING STARS, WOBBLE ORGAN, SPACE FLUTE, HOLLOW SQUARE |
| B SYNTHS, OWN | OCTAVE STACK, FIFTHS, SEQUENCE PLUCK, BASS PULSE, TUBULAR, METAL VOICE, COSMIC CHOIR, RING OF ICE, SAW ENSEMBLE, WARM POLY, SLOW FILTER, LASER LEAD, COMBO ORGAN, YOUR OWN 1, YOUR OWN 2, YOUR OWN 3 |
| C ORGANS | CHURCH ORGAN, FULL PLENUM, CHAPEL ORGAN, THEATRE ORGAN, FLUTE STOPS, JAZZ ORGAN, ROCK ORGAN, GOSPEL ORGAN, CLICK ORGAN, REED ORGAN, HARMONIUM, ACCORDION, MUSETTE, VOX HUMANA, TRUMPET STOP, CARILLON |
| D STRINGS | STRING SECTION, SLOW STRINGS, CHAMBER STRINGS, LOW STRINGS, HIGH STRINGS, TREMOLO STRINGS, SOLO VIOLIN, PIZZICATO, SYNTH STRINGS, OCTAVE STRINGS, WARM PAD, CHOIR AAH, CHOIR OOH, SOLO VOICE, ANGELS, FROZEN PAD |
| E BRASS, WINDS | BRASS SECTION, FAT BRASS, SOFT HORNS, TROMBONE, SOLO TRUMPET, MUTED TRUMPET, FANFARE, SYNTH BRASS, FLUTE, PICCOLO, PAN PIPE, RECORDER, CLARINET, OBOE SOLO, BASSOON, SAXOPHONE |
| F KEYS, BELLS | GRAND PIANO, HONKY-TONK, ELECTRIC PIANO, TINE PIANO, CLAVINET, HARPSICHORD, CELESTA, MUSIC BOX, VIBRAPHONE, MARIMBA, XYLOPHONE, GLOCKENSPIEL, CHURCH BELL, GAMELAN, KALIMBA, STEEL DRUM |
| G BASS, LEAD | DEEP BASS, FINGER BASS, SLAP BASS, ACID BASS, SAW BASS, RUBBER BASS, SUB OCTAVE, ORGAN BASS, SQUARE LEAD, SAW LEAD, SYNC LEAD, WHISTLE LEAD, FIFTH LEAD, SOFT LEAD, PORTA LEAD, CHIP LEAD |
| H EFFECTS | RISING DAWN, UFO, SONAR, DIVE, FALLING ICE, HELICOPTER, UNDERWATER, SIREN, ALIEN CHOIR, WIND CHIMES, THUNDER, RADIO, GHOST, MACHINE ROOM, SPARKLE, LAST LIGHT |

They are lines of digits in `tools/harmonix_regs.py`, packed into the program (1.9 KB). A new one takes the place of another: files name them by number.

## The bars

The tab **BARS** (F3, a click; RETURN on PLAY or on the list): the sound's drawbars. RETURN there is SHAPE, its envelope, pitch and filter, and BARS again. (The user: "bring back the drawbars ... a page to modify individual sound".)

| Key | |
| --- | --- |
| CRSR left, right | another slider |
| CRSR up, down | in, out (0 to 8), heard at once in the notes held |
| `+` `-` (SHIFT: a bank) | another instrument |
| HOME | the other manual |

The mouse: click or drag a slider, or its wheel; a click on RETURN; a click on the chosen sound's name opens the list (0.02), whose close box goes back.

| Flues (triangle) | | Solo stops | |
| --- | --- | --- | --- |
| 16' | BOURDON | 16' BOMBARDE | square |
| 5 1/3' | QUINT | 8' OBOE | narrow pulse |
| 8' | PRINCIPAL | 8' VIOLA | sawtooth, slow, vibrato |
| 4' | OCTAVE | 4' VIOLINA | the same |
| 2 2/3' | NAZARD | 8' TRUMPET | sawtooth |
| 2' | DOUBLETTE | 4' CHIMES | triangle, dies away |
| 1 3/5' | TIERCE | 8' PIANO | pulse, dies away |
| 1 1/3' | LARIGOT | | |
| 1' | SIFFLET | | |

A level is the SID's sustain, about 3 dB a step. The attack always reaches full level: a short click on each note, softer with ATTACK. Above A#7 a harmonic sounds an octave lower.

## The shape

| Slider | |
| --- | --- |
| ATTACK, DECAY, RELEASE | the envelope; DECAY: from the attack's peak to the bars' levels |
| PERCUSS | less is held; 8: the note dies away |
| BLOOM | the higher a harmonic, the later it comes |
| FADE | the higher, the sooner and further it falls |
| VIBRATO, BEND, DETUNE | BEND: up into the note, from 1 to 24 semitones below; DETUNE: the bars a little apart |
| FILTER | 0 off, 1 LOW, 2 BAND, 3 HIGH, 4 NOTCH, 5 to 7 mixed; one a SID |
| CUTOFF, RESONANCE | |
| CONTOUR, FALL | each note opens the filter so far; it closes so slowly |
| WOBBLE, SPEED | the filter up and down |

VIBRATO, FILTER and what follows change the notes held; the envelope's sliders the next notes. F7 is ROTOR: vibrato on the flues, on and off in the notes that sound too.

## Voices

A note takes a voice for each bar that is out, the loudest first, on its manual's SIDs. When none is free, a new note takes the harmonics that matter least in the notes held, so a chord shares them evenly; notes do not get them back until struck again. One SID: three harmonics, or a chord of three notes with one each; eight SIDs: 24. The same bars sound thinner with fewer SIDs.

## Setups and files

`.HAR64` (`HAR4`, USR): ORGEL's ten setups, song and patterns (960 bytes, [ORGEL.md](ORGEL.md)), then only the instruments you changed, at most 32: a number and 16 bytes each, 8 of bars and 8 of shape, two levels a byte. The others are as built in. Files from before (`HAR2`, `HAR3`) do not open. The names are fixed; YOUR OWN 1 to 3 (B14 to B16) are free.

Fourteen examples in MUSIC (`tools/harmonix_sets.py`), each with a song and three instruments of its own; C= + O opens, C= + P plays, C= + 1 to 0 as in ORGEL's examples:

| File | |
| --- | --- |
| ORBIT | rows of 16, 12 and 10 steps in C minor |
| MACHINE | octaves in A minor through a filter |
| CRYSTAL | glass in fifths and sevenths |
| NEON | eighths and gaps in E minor |
| SIGNAL | blips and rests, five against four |
| TIDES | slow notes under blooming chords |
| PULSAR | one note and what the filter makes of it |
| COMET | seven eighths in G |
| BALKAN | seven eighths, 2+2+3, a wedding in A minor |
| ARABIC | a caravan in E, between two half steps |
| GIGUE | twelve eighths to the bar, in D minor |
| BREAKBEAT | a rolling bass and stabs in D minor |
| WALTZ | in E flat, half asleep |
| REGGAE | a deep bass in D minor, an organ that bubbles |

## Inside

`h_fix` makes both manuals' lists of bars, loudest first, and `h_make` their 32 instruments (16 bytes each, `instr.inc`'s), so the engine plays them as it plays a library's. `h_note` and `note_more` take the voices (`v_rank`: a voice's place in its note), `h_filt` moves each SID's filter 50 times a second. Variables and instruments lie under BASIC's ROM (`BSS3`, `REGS`), the packed ones too (`HREGS`, unpacked again when a file is opened); the program loads from $0801 to $A5DF, its end under BASIC's ROM (`cmds/harmonix.cfg`: a few bytes left).
