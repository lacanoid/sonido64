# ORGEL

The C64 as an instrument: its keys play every SID found.

`ORGEL NAME` opens the setups NAME.ORG64; `ORGEL` alone its own ten.

- `F1` (F2 back) the layout: PIANO, one long keyboard (`Z` S X D C, then `Q` 2 W 3 E); ORGAN, two keyboards: the Z row the lower, the Q row the upper; BASSES, JANKO, HARMONY (below)
- SHIFT LOCK the sustain pedal: down, the notes go on; or click SUSTAIN
- `F5` COUPLE: the lower plays the upper's sound too (PIANO: two sounds on every key)
- `F7` UNISON: each note on every SID, a little apart
- C= + `L` SLIDE: each note slides from the one before it
- C= + `A` ARP: the keys held played one after another; C= + `H` HOLD: they go on when let go, until a new chord
- HOLD without ARP: a key puts its note on, the same key again takes it off; HOLD off or RUN/STOP ends them all; no voice left: no new note
- The dots on top, one a voice: green a held note, cyan its doubles (they give way), grey fading out, empty free
- `SPACE` the sequencer on and off, SHIFT + `SPACE` the drums, C= + `SPACE` both
- RUN/STOP silence, also the arpeggio and the sequencer
- `F3` the page: PLAY, ARP (its order, octaves, rate, gate, tempo), SEQ (the sequencer) or SOUND (the list; RETURN goes there and back)
- CTRL the list of sounds, from any page; again: back to that page
- `F1` or the left arrow key, from any other page: back to PLAY
- CRSR up and down choose a value, left and right, `+` and `-` change it (with C= in big steps); or the mouse wheel over it
- SPLIT (PIANO): the keys left of it play another sound
- C= + `1` to `0` a setup; C= + `K`, then a number keeps this one there
- C= + `O` opens setups (.ORG64) or sounds (KLANG's .IN64), C= + `S` saves the setups
- C= + `Q` or the close box: quit

## The other layouts

The screen shows the C64's keys, each with its note.

- BASSES: an accordion's buttons. The Z row basses, the A row their major chords, the Q row minor, the numbers sevenths; the next key is a fifth up. With the right SHIFT: the numbers diminished chords, the basses their third. Try `B` G G, `V` F F. FROM moves the keys
- JANKO: along a row whole tones, the row above a semitone more: a chord has one shape in every key
- HARMONY: `Z` S X is C major, `S` X D is E minor: three keys side by side are a chord

## The sequencer

Eight patterns of up to 64 steps, on the page SEQ.

- C= + `P` PLAY, from the first step; again: stop
- C= + `R` REC: each key played is put at the step, which moves on; `SPACE` a rest, `=` a tie (the note goes on), DEL one back. While it plays: put where you play it
- CRSR go through the steps; `+` and `-` a semitone, with SHIFT an octave; HOME the first step, SHIFT + HOME empties the pattern
- KEYS TRANSP: while it plays, a key of its manual moves the whole pattern to that note
- SONG: up to 64 patterns, set with `+` and `-`; LOOP SONG plays it

## The drums

C= + `D` starts and stops them, C= + `F` plays a fill. On the page DRUMS (`F3`) click a rhythm, or move with the CRSR keys: rock, disco, swing, waltz, tango, bossa nova, balkan and more. FILL plays one by itself every 4 or 8 bars. START KEY waits for your first key.

## To play with

In MUSIC: ACID, BERLIN, BOOGIE, FUNK, SEVEN, FAIR, ARCADE, RAIN, and songs in the styles of ARABIC, BALKAN, BREAKBEAT, GIGUE, REGGAE and WALTZ. C= + `O` opens one, C= + `P` plays it. Then play along: the lower keys move the sequence, the upper are yours. C= + `1` to `0` change what is what: `3` adds an arpeggio, `4` gives you all the keys, `5` slides, `7` has a chord on three keys side by side.

The mouse does it all too and plays the keys, its wheel changes the value under it; a joystick in port 2 works as the CRSR keys.

The chord held is named: Cm7, C/E. The staff at the right shows the notes that sound, middle C between its two halves; a small 8 above or below: a note there is really an octave (or more) further out.

Some chords of four keys cannot be told apart by the C64's keyboard: ORGEL leaves out a phantom note that would sound wrong.

[All the help](HELP.MD)
