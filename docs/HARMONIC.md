# HARMONIC: a synthesizer of harmonics

`HARMONIC ["NAME"]` (`cmds/harmonic.s`, `cmds/harmonic.inc`): an additive synthesizer played like an organ. Each SID voice is one harmonic with its own envelope; sliders set how much of each, and how they come and go. Nearer to the RMI Harmonic Synthesizer (1974: sets of 16 harmonic sliders, envelopes that may be percussive, an LFO, a bend at the attack, an arpeggiator) than to a Hammond.

It is [ORGEL](ORGEL.md)'s source with `HARMONIC = 1`: the keyboards, arpeggiator, sequencer, drums, setups, staff and chord names are ORGEL's and work the same. In place of its library: 32 registrations. Without the define ORGEL is built as before.

## The bars

CTRL opens BARS and goes back; RETURN there turns to SHAPE and back.

| Key | |
| --- | --- |
| CRSR left, right | another slider |
| CRSR up, down | in, out (0 to 8), heard at once in the notes held |
| `+` `-` (SHIFT: a bank) | another registration |
| HOME | the other manual |

The mouse: click or drag a slider, or its wheel; a click on RETURN.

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

VIBRATO, FILTER and what follows change the notes held; the envelope's sliders the next notes. F7 is ROTOR: vibrato on the flues.

## Voices

A note takes a voice for each bar that is out, the loudest first, on its manual's SIDs. When none is free, a new note takes the harmonics that matter least in the notes held, so a chord shares them evenly; notes do not get them back until struck again. One SID: three harmonics, or a chord of three notes with one each; eight SIDs: 24. The same bars sound thinner with fewer SIDs.

## Setups and files

`.HAR64`: ORGEL's setups, song and patterns (848 bytes, `HAR2`), then the 32 registrations' bars (8 bytes each, two levels a byte), then their shapes (the same): 1360 bytes. The registrations' names are fixed; YOUR OWN 1 to 3 are free.

Eight examples in MUSIC (`tools/harmonic_sets.py`), each with a song and three registrations of its own; C= + O opens, C= + P plays, C= + 1 to 8 as in ORGEL's examples:

| File | |
| --- | --- |
| ORBIT | rows of 16, 12 and 10 steps in C minor |
| MACHINE | octaves in A minor through a filter |
| CRYSTAL | glass in fifths and sevenths |
| NEON | eighths and gaps in E minor |
| SIGNAL | blips and rests, five against four |
| TIDES | slow notes under blooming chords |
| PULSAR | one note and what the filter makes of it |
| COMET | seven eights in G |

## Inside

`h_fix` makes both manuals' lists of bars, loudest first, and `h_make` their 32 instruments (16 bytes each, `instr.inc`'s), so the engine plays them as it plays a library's. `h_note` and `note_more` take the voices (`v_rank`: a voice's place in its note), `h_filt` moves each SID's filter 50 times a second. Variables, registrations and the file buffer lie under BASIC's ROM (`BSS3`, `cmds/harmonic.cfg`).
