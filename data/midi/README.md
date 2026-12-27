# MIDI examples

Files for trying a MIDI player ([docs/MIDI.md](../../docs/MIDI.md)). On the disk as USR files; the longer ones (`kunst13r.mid`, `kunst13i.mid`) on the .d81 only, the .d64 has no room for them.

| File | Piece | From | Licence |
| --- | --- | --- | --- |
| `invent13.mid` | J. S. Bach, Invention 13 in A minor, BWV 784 (2026-12-18, the user: "a traditional commodore 64 song") | the [Mutopia Project](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=59) (piece 59), typeset by Allen Garvin from the Bach-Gesellschaft edition, 2008 | public domain |
| `invent4.mid` | J. S. Bach, Invention 4 in D minor, BWV 775 | the [Mutopia Project](https://www.mutopiaproject.org/) (piece 67), typeset by Allen Garvin from the Bach-Gesellschaft edition, 2008 | public domain |
| `kunst13r.mid`, `kunst13i.mid` | J. S. Bach, The Art of Fugue, BWV 1080: Contrapunctus 13 a 3, rectus and inversus (the three-voice mirror fugue: the second is the first turned upside down; Contrapunctus XVI in the Bach-Gesellschaft's numbering) | the [Mutopia Project](https://www.mutopiaproject.org/) (`BachJS/BWV1080/contrapunctusXVI`, `rectus.mid` and `inversus.mid` from its MIDI zip), typeset by Arnaud Gossart from Breitkopf & Härtel, 1885 | public domain |

`invent4.mid` (3 tracks: a control track and a track a voice) and `kunst13r.mid`, `kunst13i.mid` (4 tracks, three voices) are type 1 files, 384 ticks a quarter note: tests for reading type 1. `PRELUDE.MID` (BWV 846) is made by `tools/bach_midi.py` when the disk is built.

## Our own: electronic (on no disk now)

On `midi.d81` in a folder HOMEMADE until 2026-12-25 (the Makefile's `MID_TEST_ELECTRO`; `make build/NAME.mid` makes one): pieces composed for run64 by `tools/electro_midi.py` (the motifs written there or drawn from a scale with a fixed seed; no existing track or known melody recreated), made when the disk is built. Ours, under the project's own terms. Type 1, 96 ticks a quarter, a track a channel, each track named (`FF 03`), the drums on channel 10; never more than three notes at once (the drums one at a time), so one SID plays them whole.

| File | Style | Length | Tempo | Tracks |
| --- | --- | --- | --- | --- |
| `techno.mid` | techno, A minor: four-on-the-floor kick, offbeat bass, square stabs; a break without the kick | 1:30 | 128 | STAB, BASS, KICK HATS |
| `electro.mid` | electro, E minor: the TR-808 kit (program 25), a broken beat, a syncopated bass, a saw hook; cowbells in the break | 1:21 | 112 | ROBOT LEAD, BASS, 808 BEAT |
| `acid.mid` | acid, A minor: a 303-style 16th line (slides as tied notes, accents as velocity 127) on synth bass 1 (its filter sweeps), a sweep pad | 1:20 | 132 | PAD, ACID 303, KICK HATS |
| `synthpop.mid` | synth-pop, C major: polysynth arpeggios in the verses, a square lead in the choruses, bass, drums | 1:22 | 118 | ARP LEAD, BASS, DRUMS |
| `trance.mid` | trance, A minor: a 16th arpeggio, offbeat bass, a breakdown with a pad, a snare roll into the drop | 1:30 | 138 | ARP, BASS, KICK |
| `italo.mid` | italo disco, D minor: an octave bass in eighths, kick and clap, a square lead | 1:13 | 120 | LEAD, OCTAVE BASS, KICK CLAP |
| `ambient.mid` | ambient, F major: warm and halo pads, crystal bells, no drums | 1:47 | 76 | PAD LOW, PAD HIGH, CRYSTAL |

## PRELUDE15MIX

`tools/prelude15_midi.py` makes `prelude15mix.mid` (BACH on `midi.d81`; the user: "make a version of bach's prelude 15 which we already have but change instruments a lot while playing it") from `test/prelude15.mid` (public domain): every note as it is, 80 program changes put in, 4 sounds near a piano. The sound follows the length of the notes (the user: "try changing the instruments when the note length changes ... switch the instruments back and forth a bit, so that they repeat and alternate a bit"): runs of 16ths take the grand piano or the harpsichord, the notes three times as long the electric piano or the electric grand, in whichever hand they are. The two of a pair take turns, a bar each, half a bar each from bar 13; the hands never have the same one. It ends on the grand piano.

## Our own: ELECTRO (in the spirit of Jarre and Kraftwerk)

First in the folder ELECTRO on `midi.d81` (the Makefile's `MID_NEW`; 2026-12-14, the user: "improve electro section of the midi disk. add some tracks in the spirit of jean michel jarre and kraftwerk"): composed for run64 by `tools/electro_midi.py`, the notes written there as text, a token a 16th; no melody, quote or title of theirs. Each has its own instruments, `data/instruments/NAME.s` (NAME.IN64 beside it, read by MIDIPLAY in place of GM.IN64; KLANG opens it), with GM's nearest programs so GM.IN64 plays them too. One SID: never more than three notes at once, drums included (the generator refuses more); the third voice is taken in turn by a pad, an echo, the drums or a second line.

| File | Style | Length | Tempo | Tracks (sounds) |
| --- | --- | --- | --- | --- |
| `nebula.mid` | Jarre-like, D minor, no drums: a wind rises, a pulsing sequence opens (12 %, 25 % pulse, a saw), a pad's filter opens on each chord, a lyrical lead, its echo a dotted eighth later, big chords | 1:55 | 100 | SEQUENCER, PAD AND WIND, LEAD, ECHO |
| `signalbox.mid` | Kraftwerk-like, A minor: a square bass ostinato, plings, a clean square lead's motif and its variation, a vocoder hum (pulse PWM, resonant band-pass), drums with falling toms | 1:25 | 124 | BASS, LEAD, VOCODER, PLING, DRUMS |
| `aurora.mid` | Jarre-like, E minor, a rhythm box: bells over an opening pad, a galloping plucked sequence, a chained lead (a breath, then a pulse with vibrato), a breakdown with echo and big chords, zaps | 1:52 | 116 | SEQUENCER, PAD CHORDS, LEAD, ECHO, RHYTHM BOX |
| `telemetry.mid` | Kraftwerk-like, G minor: an electro bass, data bleeps (an octave trill in the wave table), a gliding square lead, a speaking voice (a chain: a hiss, then a vowel through the filter), claps and zaps | 1:39 | 108 | BASS, BLEEPS, LEAD, VOICE, DRUMS |
| `assembly.mid` | Kraftwerk-like, cheerful and cold, C major: an octave bass, clanks (noise and pulse in turn), a staccato toy melody, big arpeggio chords, a hum through the filter | 1:13 | 128 | BASS, MELODY, CHORDS, HUM, MACHINES |
