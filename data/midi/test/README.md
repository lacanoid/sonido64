# The MIDI test disk's files

MIDI files found on the web (none written for run64), for trying MIDIPLAY on `build/midi.d81` (`make midi`, [docs/MIDI.md](../../../docs/MIDI.md#the-test-disk)). The user, 2026-12-12: "make a disk of midi files to test with midiplayer. try to find them, not write your own. prefer catchy lively folk tunes, j.s.bach, modern techno and electric music and such." The first 16 were on `build/midi.d64` (half a 1541); on 2026-12-13 13 larger ones were added (the files left out before, and more), and the user: "perhaps you can make just 1 midi disk on .d81 and put everything there", "also add bench and view to the disk and start in bench". So one 1581 disk: BOOT64 starts Bench; RETURN on a file plays it in MIDIPLAY; `README.TXT` (this disk's, `readme.txt` here) and `CREDITS.TXT` open in READ.

Only files whose licence allows passing them on: public domain, CC0, CC BY and CC BY-SA. The files are as downloaded, unchanged; only their names are shortened for the C64. CC BY and CC BY-SA need the author named: this table, and `credits.txt` (CREDITS.TXT on the disk, a SEQ text). The CC BY-SA files stay under their licence (unchanged, so there is no adaptation to license).

Blocks: blocks of 254 bytes (the same on a 1541 and a 1581). Notes: notes on. "At once": the most notes held at once, the drums not counted (more than 3 needs a second SID to play everything; MIDIPLAY then drops the oldest notes on one SID).

## J. S. Bach (folder BACH)

| File | Piece | From | Licence | Blocks | Notes | Length | At once |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `menuet.mid` | Menuet in G major, BWV Anh. 114 (the Notebook for Anna Magdalena Bach, 1725; now thought to be by Christian Petzold) | [Mutopia 75](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=75), typeset by Allen Garvin from the Bach-Gesellschaft edition | public domain | 8 | 204 | 0:41 | 4 |
| `invent1.mid` | Invention 1 in C major, BWV 772 | [Mutopia 40](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=40), Jeff Covey, Bach-Gesellschaft | CC BY-SA 3.0 | 16 | 458 | 1:06 | 5 |
| `invent8.mid` | Invention 8 in F major, BWV 779 | [Mutopia 61](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=61), Allen Garvin, Bach-Gesellschaft | public domain | 21 | 598 | 1:06 | 4 |
| `sinfonia1.mid` | Sinfonia 1 in C major, BWV 787 (three-part invention) | [Mutopia 142](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=142), Olivier Vermersch | public domain | 19 | 557 | 1:11 | 3 |
| `prelude2.mid` | The Well-Tempered Clavier I, Prelude 2 in C minor, BWV 847 | [Mutopia 550](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=550), Davide Castellone, from Breitkopf & Härtel, 1866 | public domain | 36 | 1090 | 1:19 | 5 |
| `fugue2.mid` | The Well-Tempered Clavier I, Fugue 2 in C minor, BWV 847 (three voices) | [Mutopia 1941](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1941), Urs Metzger, from Edition Peters | CC BY-SA 4.0 | 26 | 751 | 1:37 | 6 |
| `prelude6.mid` | The Well-Tempered Clavier I, Prelude 6 in D minor, BWV 851 | [Mutopia 538](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=538), Davide Castellone, from Breitkopf & Härtel, 1866 | public domain | 27 | 784 | 1:34 | 9 |
| `fugue1.mid` | The Well-Tempered Clavier I, Fugue 1 in C major, BWV 846 (four voices) | [Mutopia 4](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=4), Andreas Scherer | public domain | 25 | 728 | 1:38 | 5 |
| `gavotte.mid` | French Suite 5 in G major, BWV 816: Gavotte | [Mutopia 99](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=99), Joel Mayes (`french-suite-5-gavotte.mid` of its MIDI zip) | public domain | 12 | 326 | 1:36 | 4 |
| `bourree.mid` | English Suite 2 in A minor, BWV 807: Bourrée I | [Mutopia 82](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=82), Allen Garvin, Bach-Gesellschaft | public domain | 26 | 714 | 1:14 | 3 |
| `chorale.mid` | Chorale "Ich dank dir, lieber Herre", BWV 347 (four voices) | [Mutopia 379](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=379), Laurent Ducos, from Kirnberger and C. P. E. Bach's edition | public domain | 9 | 225 | 0:43 | 4 |
| `goldberg.mid` | Goldberg Variations, BWV 988: the Aria | [Mutopia 979](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=979), JD Erickson, Bach-Gesellschaft | CC BY-SA 3.0 | 15 | 418 | 1:36 | 6 |
| `cellosuite1.mid` | Cello Suite 1 in G major, BWV 1007: Prelude | [Mutopia 517](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=517), Andreas Scherer, from Schirmer, 1916 (`bwv1007-1.mid` of its MIDI zip) | public domain | 16 | 474 | 1:49 | 3 |
| `cellobourree.mid` | Cello Suite 3 in C major, BWV 1009: Bourrée I and II | [Mutopia 890](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=890), Stelios Samelis, Bach-Gesellschaft (`cellosuite3-4.mid` of its MIDI zip) | public domain | 14 | 349 | 1:23 | 3 |
| `air.mid` | Orchestral Suite 3 in D major, BWV 1068: Air (two violins, viola, continuo) | [Mutopia 242](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=242), Jeff Covey, Bach-Gesellschaft (`bach-air-score.mid` of its MIDI zip) | CC BY-SA 3.0 | 19 | 516 | 2:32 | 4 |
| `gigue.mid` | Partita 3 in E major for solo violin, BWV 1006: Gigue | [Mutopia 1475](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1475), Hajo Dezelski, from the Bach-Gesellschaft, 1879 | CC BY-SA 3.0 | 12 | 333 | 1:36 | 1 |
| `toccata.mid` | Toccata and Fugue in D minor, BWV 565 (organ) | [Mutopia 1780](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1780), Anonymous, from the Bach-Gesellschaft, 1867 | public domain | 120 | 3651 | 9:32 | 9 |
| `brandenburg2.mid` | Brandenburg Concerto 2 in F major, BWV 1047: the third movement, Allegro assai (trumpet, recorder, oboe, violin, strings) | [Mutopia 1680](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1680), Andy Vaught, from the Bach-Gesellschaft, 1871 (`score-2.mid` of its MIDI zip) | public domain | 119 | 3479 | 4:37 | 9 |
| `concerto1043.mid` | Concerto for two violins in D minor, BWV 1043: the third movement, Allegro | [Mutopia 3](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=3), David Chan, from the Bach-Gesellschaft, 1874 (`score-2.mid` of its MIDI zip) | public domain | 169 | 4999 | 4:11 | 9 |
| `preludio.mid` | Partita 3 in E major for solo violin, BWV 1006: Preludio | [Mutopia 1469](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1469), Hajo Dezelski, from the Bach-Gesellschaft, 1879 | CC BY-SA 3.0 | 53 | 1635 | 6:53 | 4 |

## Folk tunes (folder FOLK)

| File | Tune | From | Licence | Blocks | Notes | Length | At once |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `soldiersjoy.mid` | Soldier's Joy, a reel (traditional; fiddle and guitar) | [Mutopia 510](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=510), transcribed by ear by Taj Morton | public domain | 13 | 335 | 0:36 | 5 |
| `redapplerag.mid` | Red Apple Rag, a fiddle tune (traditional) | [Mutopia 529](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=529), transcribed by ear by Taj Morton | public domain | 10 | 241 | 1:04 | 1 |
| `hornpipe.mid` | College Hornpipe (the Sailor's Hornpipe, printed 1797; traditional) | [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:College_Hornpipe.mid), by Kildwyke | CC BY-SA 3.0 | 21 | 282 | 0:43 | 3 |
| `halling.mid` | Halling, a Norwegian folk dance, arranged for violin and piano by Johan Halvorsen (No. 1, 1895) | [Mutopia 1889](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=1889), Helge Hafting, from Carl Warmuths Musikforlag | CC BY-SA 3.0 | 22 | 632 | 1:11 | 6 |
| `swedance.mid` | Swedish folk dance: Traditioner af Swenska Folk-Dansar, part 1, No. 1 (1814) | [Mutopia 815](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=815), Erik Sjölund | CC BY 2.5 | 17 | 426 | 0:43 | 6 |
| `romanian.mid` | Béla Bartók, Romanian Folk Dances, No. 2: Peasant Costume (Brâul), 1918 | [Mutopia 2162](https://www.mutopiaproject.org/cgibin/piece-info.cgi?id=2162), John Mamoun, from Universal Edition, 1918 | public domain | 5 | 106 | 0:12 | 4 |
| `mountain.mid` | She'll Be Coming 'Round the Mountain (American folk song: banjo, harmonica, bass, piano) | [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:She%27ll_Be_Coming_%27Round_the_Mountain.mid), by Simon Horn | CC0 | 21 | 478 | 0:33 | 5 |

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
| `empacotatron.mid` | Empacotatron, "a high energy electronic bleep-bloopy beat" (techno; its main melody, one channel) | [OpenGameArt](https://opengameart.org/content/empacotatron), by fupi | CC0 | 26 | 902 | 1:19 | 3 |
| `rpgtitle.mid` | Title Screen (chiptune: square leads, drums), from 15 Melodic RPG Chiptunes | [OpenGameArt](https://opengameart.org/content/15-melodic-rpg-chiptunes), by aureolusomicron (`rpgchip01_title_screen.mid`) | CC0 | 36 | 1176 | 0:53 | 5 |
| `quantum2.mid` | Quantum 2 (EDM: saw lead, synth bass, drums) | [OpenGameArt](https://opengameart.org/content/quantum-2), by northivanastan | CC0 | 56 | 2056 | 2:23 | 5 |
| `funinfinite.mid` | Fun Is Infinite at AGM, "an upbeat dialogue between two synthesizer instruments" (drums) | [OpenGameArt](https://opengameart.org/content/fun-is-infinite-at-agm), by northivanastan | CC0 | 67 | 2489 | 2:03 | 7 |
| `elytra.mid` | Elytra (electronic, "somewhat inspired by Aphex Twin", strings added over time) | [OpenGameArt](https://opengameart.org/content/elytra), by northivanastan (continuum.mid) | CC0 | 70 | 2638 | 4:02 | 9 |
| `spacetune.mid` | Spacetune, old school style (synth, drums; played in live) | [OpenGameArt](https://opengameart.org/node/40721), by Tozan (`spacetune1.mid`) | CC0 | 73 | 2003 | 4:31 | 7 |
| `airport.mid` | Airport Attack ("groovy": organ, piano, electric guitar, drums; retro, electronic) | [OpenGameArt](https://opengameart.org/node/124018), by Ivan Stanton (northivanastan) (`airport_attack_0.mid`) | CC0 | 81 | 2973 | 1:30 | 13 |

All are type 1 files. Together 1816 blocks (the first 16: 346; 10 Bach pieces, 182, added later on 2026-12-13: "add more bach pieces to midi disk"). Length: at the file's own tempo (some Mutopia files are slower than a concert: PRELUDIO's quarter is 60).

## How large: what MIDIPLAY holds

MIDIPLAY converts a file as it reads it into compact events (2 bytes a note on or off, [docs/MIDI.md](../../../docs/MIDI.md#memory-since-005)) and keeps only those, 21504 bytes at most; a file that needs more is refused ("TOO LONG"). The events each large file needs, by the converter's rules (counted on the PC; the files the docs measured agree to the byte):

| File | Bytes | Events | Of MBUF |
| --- | --- | --- | --- |
| `american.mid` | 49439 | 19298 | 90% |
| `concerto1043.mid` | 42866 | 20686 | 96% |
| `troldhaugen.mid` | 34809 | 15911 | 74% |
| `toccata.mid` | 30267 | 14940 | 69% |
| `brandenburg2.mid` | 30171 | 14225 | 66% |
| `airport.mid` | 20467 | 12439 | 58% |
| `troldtog.mid` | 19385 | 8884 | 41% |

None needs a REU: the REU (with xdos64, not on this disk) only keeps a converted file so it comes back at once; a file always plays from MIDIPLAY's own buffer.

## Looked at, left out

- Mutopia, for the first disk (half a 1541's): the Brandenburg 2's Andante (36 blocks), the double concerto's other movements (Vivace 119, Largo 80), the Partita 3's Gavotte (28), the Presto of BWV 1001 (27), Inventions 1 and 13; Halvorsen's Bruralaat (20) and other Swedish dances: more of the same kind. (The Toccata, the Brandenburg 2's Allegro, the Preludio and the Mountain King came in 2026-12-13.)
- Too long for MIDIPLAY (more than 21 KB of events): Brandenburg 1's first movement (`score.mid`, 64,731 bytes, about 31 KB of events), Brandenburg 2 whole in one file (77,560), Brandenburg 5's last movement (54,566, about 25 KB).
- OpenGameArt: Maximum Overdrive (synthwave, CC BY 3.0: all its tracks on MIDI channel 1, drums too), Deliberate Concealment (downtempo), Neon Flames (50 blocks, smaller than the large ones), The Journey Continues.
- OpenGameArt: Gods of Trance (its beat copied from Kraftwerk's Numbers, its author says: left out), Neon Flames (50), Punch Your Way Through (45), the Melodic RPG pack's other tracks.
- Wikimedia Commons: Hava Nagila (marked public domain, but the file came from another MIDI site: its sequencer unknown), Tarantelle (Fred Werner, 1909, 36 blocks), Koseder (128 blocks, 29 notes at once).
- For more Bach (2026-12-13): the Badinerie (BWV 1067) is not on Mutopia nor, as a licensed MIDI file, on Wikimedia Commons; Invention 13, WTC II Prelude and Fugue 2, the French Suite 5's Gigue, Wachet auf (BWV 645) and "Brich an" (BWV 248) were looked at and left for another time (all fit: 4-21% of MBUF).
- No Klezmer or Balkan tunes with a clear licence were found (the MIDI files on the web for them are on sites with no stated terms); Bartók's Romanian dance stands in. thesession.org offers ABC, not licensed MIDI files.
