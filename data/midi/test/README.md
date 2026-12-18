# The MIDI test disk's files

MIDI files found on the web (none written for run64), for trying MIDIPLAY on `build/midi.d81` (`make midi`, [docs/MIDI.md](../../../docs/MIDI.md#the-test-disk)). The user, 2026-12-12: "make a disk of midi files to test with midiplayer. try to find them, not write your own. prefer catchy lively folk tunes, j.s.bach, modern techno and electric music and such." The first 16 were on `build/midi.d64` (half a 1541); on 2026-12-13 13 larger ones were added (the files left out before, and more), and the user: "perhaps you can make just 1 midi disk on .d81 and put everything there", "also add bench and view to the disk and start in bench". So one 1581 disk: BOOT64 starts Bench; RETURN on a file plays it in MIDIPLAY; `README.TXT` (this disk's, `readme.txt` here) and `CREDITS.TXT` open in READ.

Only files whose licence allows passing them on: public domain, CC0, CC BY and CC BY-SA. The files are as downloaded, unchanged; only their names are shortened for the C64. CC BY and CC BY-SA need the author named: this table, and `credits.txt` (CREDITS.TXT on the disk, a SEQ text). The CC BY-SA files stay under their licence (unchanged, so there is no adaptation to license).

Blocks: blocks of 254 bytes (the same on a 1541 and a 1581). Notes: notes on. "At once": the most notes held at once, the drums not counted (more than 3 needs a second SID to play everything; MIDIPLAY then drops the oldest notes on one SID).

## J. S. Bach (folder BACH)

Chosen again on 2026-12-13 (the user: "for bach pieces, try a selection of slightly less notorious pieces. a good mix of speedy and lively and more slow and sonically rich pieces. improve folk music selection as well"): less played pieces, fast ones and slow ones rich in voices (organ, the Musical Offering, the Art of Fugue). Pace: fast or slow. After these, in the folder: `invent4.mid`, `kunst13r.mid` and `kunst13i.mid` (data/midi, [its README](../README.md)).

| File | Piece | From | Licence | Pace | Blocks | Notes | Length | At once |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `cantata16.mid` | Cantata "Wir Christen", BWV 16: the tenor aria "Geliebter Jesu" (oboe da caccia, tenor, continuo) | [Mutopia 1695](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1695), Ben Stewart, Bach-Gesellschaft (`score.mid` of its MIDI zip) | CC BY 3.0 | slow | 62 | 1571 | 4:48 | 3 |
| `chorale.mid` | Chorale "Ich dank dir, lieber Herre", BWV 347 (four voices) | [Mutopia 379](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=379), Laurent Ducos, from Kirnberger and C. P. E. Bach's edition | public domain | slow | 9 | 225 | 0:43 | 4 |
| `trio528.mid` | Organ Trio Sonata 4 in E minor, BWV 528: Andante (three voices) | [Mutopia 780](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=780), Felix Braun, from the Neue Bach-Ausgabe (`SonataIV-1.mid` of its MIDI zip) | public domain | slow | 47 | 1356 | 4:36 | 4 |
| `trio529.mid` | Organ Trio Sonata 5 in C major, BWV 529: the last movement, Allegro (three voices) | [Mutopia 703](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=703), Urs Metzger, from Edition Peters (`bwv529-a4-2.mid` of its MIDI zip) | public domain | fast | 70 | 2058 | 3:58 | 4 |
| `omensch.mid` | Orgelbüchlein: "O Mensch, bewein dein Sünde groß", BWV 622 (organ, four voices) | [Mutopia 1000](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1000), Pierre Pouillon | public domain | slow | 31 | 877 | 4:48 | 5 |
| `ichruf.mid` | Orgelbüchlein: "Ich ruf zu dir, Herr Jesu Christ", BWV 639 (organ trio; recorders and pan flutes) | [Mutopia 756](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=756), Gérard Gréco, Bach-Gesellschaft | CC BY-SA 3.0 | slow | 34 | 967 | 1:59 | 5 |
| `schmucke.mid` | "Schmücke dich, o liebe Seele", BWV 654 (Leipzig chorale prelude; oboe, flutes) | [Mutopia 753](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=753), Urs Metzger, from Edition Peters | public domain | slow | 70 | 1958 | 6:54 | 6 |
| `bourree.mid` | English Suite 2 in A minor, BWV 807: Bourrée I | [Mutopia 82](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=82), Allen Garvin, Bach-Gesellschaft | public domain | fast | 26 | 714 | 1:14 | 3 |
| `partgigue.mid` | Keyboard Partita 1 in B-flat major, BWV 825: Gigue (hands crossing) | [Mutopia 474](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=474), Carl Bolstad, Bach-Gesellschaft (`16title-hub.mid` of its MIDI zip) | public domain | fast | 13 | 324 | 1:47 | 3 |
| `fugue4.mid` | The Well-Tempered Clavier I, Fugue 4 in C-sharp minor, BWV 849 (five voices) | [Mutopia 596](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=596), Davide Castellone, from Breitkopf & Härtel, 1866 | public domain | slow | 47 | 1290 | 4:06 | 5 |
| `prelude6.mid` | The Well-Tempered Clavier I, Prelude 6 in D minor, BWV 851 | [Mutopia 538](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=538), Davide Castellone, from Breitkopf & Härtel, 1866 | public domain | fast | 27 | 784 | 1:34 | 9 |
| `fugue11.mid` | The Well-Tempered Clavier I, Fugue 11 in F major, BWV 856 (three voices, a jig) | [Mutopia 964](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=964), Stelios Samelis, Bach-Gesellschaft | public domain | fast | 23 | 668 | 1:10 | 3 |
| `prelude15.mid` | The Well-Tempered Clavier I, Prelude 15 in G major, BWV 860 | [Mutopia 604](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=604), Stelios Samelis, from Augener (Czerny) | public domain | fast | 22 | 608 | 1:09 | 4 |
| `presto.mid` | Italian Concerto, BWV 971: the third movement, Presto | [Mutopia 1826](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1826), Boris Dušek and Jay Anderson, from Breitkopf & Härtel, 1853 (`piano-2.mid` of its MIDI zip) | CC BY-SA 3.0 | fast | 97 | 2723 | 3:30 | 5 |
| `sarabande.mid` | Lute Suite in C minor, BWV 997: Sarabande (nylon guitar) | [Mutopia 52](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=52), David Megginson | public domain | slow | 17 | 483 | 2:15 | 4 |
| `gigue.mid` | Partita 3 in E major for solo violin, BWV 1006: Gigue | [Mutopia 1475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1475), Hajo Dezelski, from the Bach-Gesellschaft, 1879 | CC BY-SA 3.0 | fast | 12 | 333 | 1:36 | 1 |
| `concerto1042.mid` | Violin Concerto in E major, BWV 1042: the third movement, Allegro assai (solo violin, strings, continuo) | [Mutopia 29](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=29), David Chan, Bach-Gesellschaft, 1874 (`score-2.mid` of its MIDI zip) | public domain | fast | 84 | 2414 | 2:10 | 6 |
| `ricercar6.mid` | The Musical Offering, BWV 1079: Ricercar a 6 (six voices) | [Mutopia 702](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=702), Arnaud Gossart, from Breitkopf & Härtel, 1885 | public domain | slow | 98 | 2693 | 6:52 | 6 |
| `contra9.mid` | The Art of Fugue, BWV 1080: Contrapunctus 9, alla duodecima (four voices) | [Mutopia 740](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=740), Arnaud Gossart, from Breitkopf & Härtel, 1885 | public domain | fast | 62 | 1691 | 4:43 | 4 |

## Folk tunes (folder FOLK)

| File | Piece | From | Licence | Pace | Blocks | Notes | Length | At once |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `soldiersjoy.mid` | Soldier's Joy, a reel (traditional; fiddle and guitar) | [Mutopia 510](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=510), transcribed by ear by Taj Morton | public domain | fast | 13 | 335 | 0:36 | 5 |
| `redapplerag.mid` | Red Apple Rag, a fiddle tune (traditional) | [Mutopia 529](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=529), transcribed by ear by Taj Morton | public domain | fast | 10 | 241 | 1:04 | 1 |
| `hornpipe.mid` | College Hornpipe (the Sailor's Hornpipe, printed 1797; traditional) | [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:College_Hornpipe.mid), by Kildwyke | CC BY-SA 3.0 | fast | 21 | 282 | 0:43 | 3 |
| `johnnycock.mid` | "Johnny Cock thy Beaver", a Scotch tune to a ground, with divisions (Playford's The Division Violin, 1685, No. 23; solo violin) | [Mutopia 93](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=93), Allen Garvin, from the facsimile (`division-violin-23.mid` of its MIDI zip) | public domain | fast | 20 | 539 | 1:21 | 1 |
| `oldsimon.mid` | "Old Simon the King", an English tune with divisions (The Division Violin, 1685, No. 4; solo violin) | [Mutopia 1632](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1632), Allen Garvin, from the facsimile (`division-violin-04.mid` of its MIDI zip) | public domain | fast | 21 | 560 | 3:36 | 1 |
| `lastrose.mid` | "The Last Rose of Summer", an Irish air (Thomas Moore's words; voice and piano) | [Mutopia 434](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=434), Stan Sanderson | public domain | slow | 20 | 379 | 1:10 | 6 |
| `halling.mid` | Halling, a Norwegian folk dance, arranged for violin and piano by Johan Halvorsen (No. 1, 1895) | [Mutopia 1889](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1889), Helge Hafting, from Carl Warmuths Musikforlag | CC BY-SA 3.0 | fast | 22 | 632 | 1:11 | 6 |
| `bruralaat.mid` | Bruralaat (a Norwegian bridal march), arranged for violin and piano by Johan Halvorsen (No. 2, 1895) | [Mutopia 1890](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1890), Helge Hafting, from Carl Warmuths Musikforlag | CC BY-SA 3.0 | slow | 20 | 566 | 0:59 | 9 |
| `swedance.mid` | Swedish folk dance: Traditioner af Swenska Folk-Dansar, part 1, No. 1 (1814) | [Mutopia 815](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=815), Erik Sjölund | CC BY 2.5 | fast | 17 | 426 | 0:43 | 6 |
| `krakowiak.mid` | Krakowiak, a Polish dance (Polish Air No. 40, set for guitar by Felix Horetzky) | [Mutopia 1130](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1130), Stan Sanderson, Boije collection 268 | public domain | fast | 8 | 194 | 0:39 | 3 |
| `monferrina.mid` | Monferrina No. 1, a north Italian folk dance in 6/8 (Twelve Monferrine, set for guitar by F. Knjze) | [Mutopia 1064](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1064), Stan Sanderson, Boije collection 279 | public domain | fast | 11 | 300 | 0:48 | 4 |
| `kappore.mid` | Kappore, a Japanese folk dance song (shakuhachi; from "A Collection of Japanese Popular Music", 1895) | [Mutopia 1968](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1968), Patrick Stanistreet | public domain | slow | 7 | 166 | 1:29 | 1 |

## Folk tunes and dances, set by Romantic composers (folder ROMANTIC)

| File | Piece | From | Licence | Blocks | Notes | Length | At once |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `mountainking.mid` | Edvard Grieg, In the Hall of the Mountain King (Peer Gynt, Op. 46 No. 4; piano) | [Mutopia 1888](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1888), Coyau, from The University Society, 1918 | public domain | 60 | 1453 | 2:25 | 6 |
| `anitra.mid` | Edvard Grieg, Anitra's Dance (Peer Gynt, Op. 46 No. 3, tempo di mazurka; strings and triangle) | [Mutopia 281](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=281), Deborah Lowrey, from Kunkel Brothers 1891, 1893 (`anitrasdance.mid` of its MIDI zip) | public domain | 66 | 1561 | 1:43 | 9 |
| `troldtog.mid` | Edvard Grieg, Troldtog (March of the Dwarfs), Lyric Pieces Op. 54 No. 3 (piano) | [Mutopia 2014](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2014), Anonymous, from C. F. Peters, about 1891 | public domain | 77 | 2184 | 3:13 | 6 |
| `troldhaugen.mid` | Edvard Grieg, Wedding Day at Troldhaugen, Lyric Pieces Op. 65 No. 6 (piano) | [Mutopia 781](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=781), David Whipple, from Schirmer, 1903 | public domain | 138 | 3828 | 6:05 | 11 |
| `american.mid` | Antonín Dvořák, String Quartet 12 in F major, Op. 96, "American": the finale, Vivace ma non troppo | [Mutopia 2211](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2211), Sébastien Manen, from N. Simrock, 1894 (`dvorak-o96-3.mid` of its MIDI zip) | public domain | 195 | 4537 | 5:01 | 10 |

## Electronic (folder ELECTRO)

| File | Track | From | Licence | Blocks | Notes | Length | At once |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `quantum3.mid` | Hello There Quantum 3, The MIDI Continuum part II (EDM: synth strings, harp arpeggio, drums) | [OpenGameArt](https://opengameart.org/content/the-midi-continuum-parts-i-iv), by northivanastan (Ivan Stanton) (`ivan_stanton_-_the_midi_continuum_-_continuum_ii_-_hello_there_quantum_3.mid`) | CC0 | 29 * | 785 * | 2:39 * | 3 * |
| `stranger.mid` | Stranger synth, retro ambient soundtrack ("VERY ROUGH", seven parts, all on channel 1 with no program) | [OpenGameArt](https://opengameart.org/content/stranger-synth-retro-ambient-soundtrack), by michaelb (`retro_soundtrack.mid`) | CC0 | 13 * | 337 * | 2:39 * | 3 * |
| `elegy4096.mid` | Elegy for the Summer of 4096 (synth strings and brass, an organ, a harp's arpeggio, drums) | [OpenGameArt](https://opengameart.org/content/elegy-for-the-summer-of-4096), by Aureolus_Omicron | CC BY 4.0 | 30 * | 809 * | 2:39 * | 3 * |
| `edenelectro.mid` | -Music- ("Made on onlinesequencer.net": guitar chords, saw and square bass in octaves, drums; 220 BPM) | [OpenGameArt](https://opengameart.org/node/159301), by EdenVe (`-eden-electro-.mid`) | CC BY 3.0 | 16 * | 454 * | 0:34 | 3 * |
| `empacotatron.mid` | Empacotatron, "a high energy electronic bleep-bloopy beat" (techno; its main melody, one channel) | [OpenGameArt](https://opengameart.org/content/empacotatron), by fupi | CC0 | 26 | 902 | 1:19 | 3 |
| `rpgtitle.mid` | Title Screen (chiptune: square leads, drums), from 15 Melodic RPG Chiptunes | [OpenGameArt](https://opengameart.org/content/15-melodic-rpg-chiptunes), by aureolusomicron (`rpgchip01_title_screen.mid`) | CC0 | 36 | 1176 | 0:53 | 5 |
| `quantum2.mid` | Quantum 2 (EDM: saw lead, synth bass, drums) | [OpenGameArt](https://opengameart.org/content/quantum-2), by northivanastan | CC0 | 56 | 2056 | 2:23 | 5 |
| `funinfinite.mid` | Fun Is Infinite at AGM, "an upbeat dialogue between two synthesizer instruments" (drums) | [OpenGameArt](https://opengameart.org/content/fun-is-infinite-at-agm), by northivanastan | CC0 | 67 | 2489 | 2:03 | 7 |
| `elytra.mid` | Elytra (electronic, "somewhat inspired by Aphex Twin", strings added over time) | [OpenGameArt](https://opengameart.org/content/elytra), by northivanastan (continuum.mid) | CC0 | 70 | 2638 | 4:02 | 9 |
| `spacetune.mid` | Spacetune, old school style (synth, drums; played in live) | [OpenGameArt](https://opengameart.org/node/40721), by Tozan (`spacetune1.mid`) | CC0 | 73 | 2003 | 4:31 | 7 |
| `airport.mid` | (not on the disk since 2026-12-14: 13 notes at once, organ, piano and guitar rather than electro) Airport Attack ("groovy": organ, piano, electric guitar, drums; retro, electronic) | [OpenGameArt](https://opengameart.org/node/124018), by Ivan Stanton (northivanastan) (`airport_attack_0.mid`) | CC0 | 81 | 2973 | 1:30 | 13 |

\* arranged for one SID (2026-12-18, the user: "also use tracks found on the internet"): the file here is as downloaded, the disk has `tools/thin_midi.py`'s arrangement (the numbers are its own): the parts kept, a chord's top or bottom note, at most three notes at once with the drums, the window of beats (its SPECS say which, file by file). EMPACOTATRON and SPACETUNE, which ask for a piano (no program change), have a library of their own beside them on the disk (`EMPACOTATRO.IN64`, `SPACETUNE.IN64`: GM's with program 0 a synth, `tools/piece_in64.py`). ELECTRO's order on the disk: our own first (data/midi/README.md), then QUANTUM2, QUANTUM3, EMPACOTATRON, STRANGER, ELEGY4096, FUNINFINITE, EDENELECTRO, RPGTITLE, ELYTRA, SPACETUNE (the fewest notes at once first).

All are type 1 files. Together 1986 blocks (BACH 851 and data/midi's 101, FOLK 190, ROMANTIC 536, ELECTRO 409). Length: at the file's own tempo (some Mutopia files are slower than a concert: TRIO528's quarter is 39).

## How large: what MIDIPLAY holds

MIDIPLAY converts a file as it reads it into compact events (2 bytes a note on or off, [docs/MIDI.md](../../../docs/MIDI.md#memory-since-005)) and keeps only those, 20480 bytes at most (21504 until 2026-12-13, when a KB went to the instrument library); a file that needs more is refused ("TOO LONG"). The events the large files need, by the converter's rules (counted on the PC; the files the docs measured agree to the byte):

| File | Bytes | Events | Of MBUF |
| --- | --- | --- | --- |
| `american.mid` | 49439 | 19298 | 94% |
| `troldhaugen.mid` | 34809 | 15911 | 78% |
| `ricercar6.mid` | 24876 | 12661 | 62% |
| `airport.mid` | 20467 | 12439 | 61% |
| `presto.mid` | 24474 | 11568 | 56% |
| `concerto1042.mid` | 21114 | 9921 | 48% |

None needs a REU: the REU (with xdos64, not on this disk) only keeps a converted file so it comes back at once; a file always plays from MIDIPLAY's own buffer.

## Looked at, left out

- Mutopia, for the first disk (half a 1541's): the Brandenburg 2's Andante (36 blocks), the double concerto's other movements (Vivace 119, Largo 80), the Partita 3's Gavotte (28), the Presto of BWV 1001 (27), Inventions 1 and 13; other Swedish dances: more of the same kind (Halvorsen's Bruralaat came in later). (The Toccata, the Brandenburg 2's Allegro, the Preludio and the Mountain King came in 2026-12-13.)
- Too long for MIDIPLAY (more than 20 KB of events): Brandenburg 1's first movement (`score.mid`, 64,731 bytes, about 31 KB of events), Brandenburg 2 whole in one file (77,560), Brandenburg 5's last movement (54,566, about 25 KB).
- OpenGameArt: Maximum Overdrive (synthwave, CC BY 3.0: all its tracks on MIDI channel 1, drums too), Deliberate Concealment (downtempo), Neon Flames (50 blocks, smaller than the large ones), The Journey Continues.
- OpenGameArt: Gods of Trance (its beat copied from Kraftwerk's Numbers, its author says: left out), Neon Flames (50), Punch Your Way Through (45), the Melodic RPG pack's other tracks.
- Wikimedia Commons: Hava Nagila (marked public domain, but the file came from another MIDI site: its sequencer unknown), Tarantelle (Fred Werner, 1909, 36 blocks), Koseder (128 blocks, 29 notes at once).
- For more Bach (2026-12-13): the Badinerie (BWV 1067) is not on Mutopia nor, as a licensed MIDI file, on Wikimedia Commons; Invention 13, WTC II Prelude and Fugue 2, the French Suite 5's Gigue, Wachet auf (BWV 645) and "Brich an" (BWV 248) were looked at and left for another time (all fit: 4-21% of MBUF).
- No Klezmer or Balkan tunes with a clear licence were found (the MIDI files on the web for them are on sites with no stated terms). thesession.org offers ABC, not licensed MIDI files.
- Dropped on 2026-12-13 (the user: "slightly less notorious pieces"), the most played: the Toccata and Fugue BWV 565, the Air BWV 1068, the Menuet BWV Anh. 114, the Goldberg Aria, the Brandenburg 2's Allegro, the double concerto's Allegro (BWV 1043: 101% of the smaller MBUF), Invention 1, WTC I Prelude and Fugue 1 and the C minor pair (BWV 847), the Cello Suite 1's Prelude; also for room and variety Invention 8, Sinfonia 1, the French Suite 5's Gavotte, the Cello Suite 3's Bourrée, the Partita 3's Preludio (the Gigue stays), and the generated `PRELUDE.MID` (BWV 846; still on the main disks). Folk: `romanian.mid` (12 seconds) and `mountain.mid` (a children's song).
- Folk, looked at for 2026-12-13: the Nottingham Music Database (ABC; no licence stated, so not used); Wikimedia Commons' "MIDI files of traditional music" (Kjerringa med staven, The Girl I Left Behind Me: one-line loops of a few hundred bytes); Halvorsen's Nöring, more Swedish dances, Horetzky's Scotch airs. Still no klezmer, Balkan or Hungarian tune with a clear licence.
