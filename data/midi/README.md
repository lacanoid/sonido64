# MIDI examples

Files for trying a MIDI player ([docs/MIDI.md](../../docs/MIDI.md)). On the disk as USR files; the longer ones (`kunst13r.mid`, `kunst13i.mid`) on the .d81 only, the .d64 has no room for them.

| File | Piece | From | Licence |
| --- | --- | --- | --- |
| `invent4.mid` | J. S. Bach, Invention 4 in D minor, BWV 775 | the [Mutopia Project](https://www.mutopiaproject.org/) (piece 67), typeset by Allen Garvin from the Bach-Gesellschaft edition, 2008 | public domain |
| `kunst13r.mid`, `kunst13i.mid` | J. S. Bach, The Art of Fugue, BWV 1080: Contrapunctus 13 a 3, rectus and inversus (the three-voice mirror fugue: the second is the first turned upside down; Contrapunctus XVI in the Bach-Gesellschaft's numbering) | the [Mutopia Project](https://www.mutopiaproject.org/) (`BachJS/BWV1080/contrapunctusXVI`, `rectus.mid` and `inversus.mid` from its MIDI zip), typeset by Arnaud Gossart from Breitkopf & Härtel, 1885 | public domain |

`invent4.mid` (3 tracks: a control track and a track a voice) and `kunst13r.mid`, `kunst13i.mid` (4 tracks, three voices) are type 1 files, 384 ticks a quarter note: tests for reading type 1. `PRELUDE.MID` (BWV 846) is made by `tools/bach_midi.py` when the disk is built.

## Our own: HOMEMADE (electronic)

On `midi.d81` in the folder HOMEMADE (the Makefile's `MID_TEST_ELECTRO`): pieces composed for run64 by `tools/electro_midi.py` (the motifs written there or drawn from a scale with a fixed seed; no existing track or known melody recreated), made when the disk is built. Ours, under the project's own terms. Type 1, 96 ticks a quarter, a track a channel, each track named (`FF 03`), the drums on channel 10; never more than three notes at once (the drums one at a time), so one SID plays them whole.

| File | Style | Length | Tempo | Tracks |
| --- | --- | --- | --- | --- |
| `techno.mid` | techno, A minor: four-on-the-floor kick, offbeat bass, square stabs; a break without the kick | 1:30 | 128 | STAB, BASS, KICK HATS |
| `electro.mid` | electro, E minor: the TR-808 kit (program 25), a broken beat, a syncopated bass, a saw hook; cowbells in the break | 1:21 | 112 | ROBOT LEAD, BASS, 808 BEAT |
| `acid.mid` | acid, A minor: a 303-style 16th line (slides as tied notes, accents as velocity 127) on synth bass 1 (its filter sweeps), a sweep pad | 1:20 | 132 | PAD, ACID 303, KICK HATS |
| `synthpop.mid` | synth-pop, C major: polysynth arpeggios in the verses, a square lead in the choruses, bass, drums | 1:22 | 118 | ARP LEAD, BASS, DRUMS |
| `trance.mid` | trance, A minor: a 16th arpeggio, offbeat bass, a breakdown with a pad, a snare roll into the drop | 1:30 | 138 | ARP, BASS, KICK |
| `italo.mid` | italo disco, D minor: an octave bass in eighths, kick and clap, a square lead | 1:13 | 120 | LEAD, OCTAVE BASS, KICK CLAP |
| `ambient.mid` | ambient, F major: warm and halo pads, crystal bells, no drums | 1:47 | 76 | PAD LOW, PAD HIGH, CRYSTAL |
