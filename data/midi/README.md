# MIDI examples

Files for trying a MIDI player ([docs/MIDI.md](../../docs/MIDI.md)). On the disk as USR files; the longer ones (`contra13r.mid`, `contra13i.mid`) on the .d81 only, the .d64 has no room for them.

| File | Piece | From | Licence |
| --- | --- | --- | --- |
| `invent4.mid` | J. S. Bach, Invention 4 in D minor, BWV 775 | the [Mutopia Project](https://www.mutopiaproject.org/) (piece 67), typeset by Allen Garvin from the Bach-Gesellschaft edition, 2008 | public domain |
| `contra13r.mid`, `contra13i.mid` | J. S. Bach, The Art of Fugue, BWV 1080: Contrapunctus 13 a 3, rectus and inversus (the three-voice mirror fugue: the second is the first turned upside down; Contrapunctus XVI in the Bach-Gesellschaft's numbering) | the [Mutopia Project](https://www.mutopiaproject.org/) (`BachJS/BWV1080/contrapunctusXVI`, `rectus.mid` and `inversus.mid` from its MIDI zip), typeset by Arnaud Gossart from Breitkopf & Härtel, 1885 | public domain |

`invent4.mid` (3 tracks: a control track and a track a voice) and `contra13r.mid`, `contra13i.mid` (4 tracks, three voices) are type 1 files, 384 ticks a quarter note: tests for reading type 1. `PRELUDE.MID` (BWV 846) is made by `tools/bach_midi.py` when the disk is built.
