# How sounds are made: synthesis on the SID

How run64 makes sound, from the chip up: the SID as a synthesizer, the frame that everything above it runs on, the two sound layers (Sonido64's effects and the instrument engine of MIDIPLAY and KLANG), an instrument's 16 bytes as a synth patch with recipes, voices and polyphony, and pitch. Written for people who know synthesizers; the bytes and the code are named so the page can be checked against them. The formats themselves are in [SPEC.md](SPEC.md) (effects) and [SOUND.md](SOUND.md) (instruments, libraries); the players in [MIDI.md](MIDI.md) and [KLANG.md](KLANG.md).

The figures are computed, not drawn: `tools/synth_figures.py` runs the rules of the code (`common/instr.inc`, `src/sound.s`) and of the chip's envelope on GM.IN64's real instruments (`data/instruments/gm.s`) and writes them to `docs/img/synth/`.

## 1. The SID, for synth people

The SID (6581, later 8580) is a small analogue-digital subtractive synthesizer on a chip: **three voices**, each an oscillator and an envelope (a VCO and a VCA), **one filter** that any of the voices can be sent through (a VCF shared by the three), and a master volume. No LFOs, no modulation matrix, no filter envelope: those are made by the program, which writes the chip's registers again every frame (section 2).

```mermaid
flowchart LR
    subgraph V1 [voice 1]
        O1["oscillator"] --> E1["envelope (ADSR)"]
    end
    subgraph V2 [voice 2]
        O2["oscillator"] --> E2["envelope (ADSR)"]
    end
    subgraph V3 [voice 3]
        O3["oscillator"] --> E3["envelope (ADSR)"]
    end
    O3 -. sync, ring .-> O1
    O1 -. sync, ring .-> O2
    O2 -. sync, ring .-> O3
    E1 --> R{"routing (#36;D417)"}
    E2 --> R
    E3 --> R
    R -- filtered --> F["filter: low, band, high pass, cutoff, resonance"]
    R -- direct --> M[mix]
    F --> M
    M --> VOL["master volume"] --> OUT(("audio out"))
```

**A voice** has seven registers at $D400 + 7 × voice: the frequency (16 bits), the pulse width (12 bits), the control register (the waveform, sync, ring, test, gate) and the envelope (AD, SR).

**The oscillator** (a 24-bit phase accumulator) gives four waveforms, chosen by bits of the control register:

| Bit | Waveform | Sound |
| --- | --- | --- |
| $10 | triangle | soft, flute-like: odd harmonics, falling fast |
| $20 | sawtooth | bright, brassy: all harmonics |
| $40 | pulse | hollow (a square at 50%) to thin and nasal (narrow); its width is the pulse width register |
| $80 | noise | a pseudo-random sequence, its rate set by the frequency: hiss at high values, rumble at low |

![The four waveforms and four pulse widths](img/synth/waveforms.svg)

Several waveform bits at once give **combined waveforms**: roughly the AND of the two, quieter and metallic, different on each chip; noise combined with another waveform can stop the noise until the test bit is set. Few instruments use them.

- **Sync** ($02): the voice's oscillator restarts each time the one before it (voice 3 for voice 1) begins its cycle: the classic hard-sync sound, its pitch the master's, its tone moved by its own frequency.
- **Ring modulation** ($04): the voice's triangle is replaced by its product with the voice before it: bells, gongs, metallic intervals. Needs the triangle waveform.
- **Test** ($08): holds the oscillator at zero (and resets the noise). Used in the hard restart (section 2).
- **Gate** ($01): on, the envelope plays its attack, decay and sustain; off, its release. A note is the gate's on and off.

**The envelope** (ADSR) is the voice's amplifier. Attack, decay and release are 4-bit rates; sustain a 4-bit level (0-15, a step of 1/15). The times, from the datasheet at 1 MHz; the decay and release are the times from the top to zero, on a curve that falls fast and then slower, as an exponential would:

| Value | Attack | Decay, release | | Value | Attack | Decay, release |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | 2 ms | 6 ms | | 8 | 100 ms | 300 ms |
| 1 | 8 ms | 24 ms | | 9 | 250 ms | 750 ms |
| 2 | 16 ms | 48 ms | | 10 | 500 ms | 1.5 s |
| 3 | 24 ms | 72 ms | | 11 | 800 ms | 2.4 s |
| 4 | 38 ms | 114 ms | | 12 | 1 s | 3 s |
| 5 | 56 ms | 168 ms | | 13 | 3 s | 9 s |
| 6 | 68 ms | 204 ms | | 14 | 5 s | 15 s |
| 7 | 80 ms | 240 ms | | 15 | 8 s | 24 s |

AD $88 is a 100 ms attack and a 300 ms decay; SR $C9 sustains at 12/15 and releases in 750 ms. A frame is 20 ms, so an attack of 0-2 is "at once", a decay of 6 (204 ms) about ten frames.

![The envelope of a string and of a bass, from the chip's rules](img/synth/adsr.svg)

**The filter** is a 12 dB/octave state-variable filter: low pass, band pass and high pass, any of them at once (low + high: a notch). Its cutoff is 11 bits ($D415-$D416; about 30 Hz to 12 kHz by the datasheet, the real curve different on the 6581 and 8580, and from one 6581 to another), its resonance 4 bits ($D417, high nibble). The low bits of $D417 choose which voices go through it; the others go straight to the mix. **There is one filter for the three voices**: a patch with a filter sweep is one voice's luxury at a time (section 5). $D418 holds the filter's modes and the master volume (0-15).

![The filter's three modes around the cutoff, with resonance](img/synth/filter.svg)

The Ultimate 64's UltiSIDs model both chips, and their filter curves can be chosen in its menu; a real 6581 and 8580 sound noticeably different, the filter most.

## 2. The frame: the control rate

Everything above the chip happens **once a frame**: the raster interrupt, 50 times a second on PAL (every 19.95 ms), 60 on NTSC (16.72 ms). Each frame the sound code moves every voice one step: a new pitch, a new pulse width, a new cutoff, the gate on or off. In synth words: the SID is the audio-rate synthesizer, the program is a **control-rate** modulation engine at 50 Hz.

What it means musically:

- **Modulation is stepped.** A vibrato, a sweep, a glide moves in steps of a frame. At 50 Hz that is smooth enough for a vibrato of 4-6 Hz (8-12 steps a cycle), audibly stepped for fast or deep moves (a glide over 3 frames is three jumps). The figures here are drawn as steps for that reason.
- **Times are in frames.** A vibrato's speed, its delay, a glide, a hard restart and a wave table row are counted in frames, not in milliseconds: speed 13 is a 12-frame cycle, 4.2 Hz on PAL.
- **PAL and NTSC.** Sonido64's driver leaves out every sixth frame on NTSC, so effects last the same on both; so does the instrument engine (`voices_frame`, since MIDIPLAY 0.06 and KLANG 0.03): its vibrato, sweeps, wave tables, glides and hard restarts run 50 times a second on both. Pitches are right on both: each has its own note table (section 6). MIDIPLAY's tempo counts real time, so the music's speed is the same on both.
- **Fast things are the chip's.** An attack of 2 ms or a 1 kHz tone are the SID's own; a filter envelope, an LFO, an arpeggio are the program's, and run at frame rate.

**Why a hard restart.** The SID's envelope has a known fault, "the ADSR bug". Each rate is a period that a 15-bit counter counts to. When the rate changes to a faster one while the counter is already past the new period, the counter has to run all the way round (32768 cycles, up to 33 ms) before the envelope moves again. A new note on a voice whose release is still running often meets this: its attack starts late, and from the level the old note had, so the note sounds soft and a little late, and differently each time. The cure, used by every serious SID player, is the **hard restart**: a frame or two before the gate, set the envelope to its fastest release (ADSR $0F00, the gate off) and the test bit, so the counter is brought to the fast rates and the envelope empties; then the gate finds it at zero and the attack is full and on time. Sonido64's driver does the same thing differently: it zeros AD and SR after 12 idle frames ([SPEC.md](SPEC.md#2-the-sound-driver)).

![A new note on a sounding voice: no hard restart, one frame, two frames](img/synth/hard_restart.svg)

Computed from the chip's rules, the figure shows a case where **one frame of hard restart is not enough**: the wait of up to 33 ms is longer than a frame (20 ms), so the attack still starts from the old level. Two frames cover the wait, so GM.IN64's instruments all use two (restart $82, since 2026-12-11; one frame before), at the cost of a frame of latency. Not yet compared by ear on the machine: $81 in KLANG's RESTART field is the one-frame version to compare.

## 3. Two layers: effects and instruments

run64 has two ways of making sounds on the same chip, for two jobs.

```mermaid
flowchart TB
    subgraph FX [sound effects: src/sound.s]
        T["a table of 12-byte rows (.SN64)"] --> P["sfx_play: a row on a voice"]
        P --> D["snd_frame: a slide a frame, the length, the loop, the chain"]
    end
    subgraph INS [instruments: common/instr.inc]
        L["a library (.IN64)"] --> N["a note on: an instrument on a voice"]
        N --> EN["voices_frame: wave table, pulse, glide, vibrato, filter"]
    end
    D --> SID[("SID registers")]
    EN --> SID
```

### Effects: Sonido64's rows

An **effect** is one row of 12 bytes ([SPEC.md](SPEC.md#1-the-effect-format-12-bytes-per-row)): a voice, a waveform, a start pitch, a **slide** added to the pitch every frame, a length in frames, the envelope, a pulse width, a **loop** (every n frames the pitch jumps back to the start, optionally with the envelope restarted) and a chained next effect. It has its own pitch and length: it is a sound, not a note. Games play effects (`sfx_play`), and the system plays its interface sounds the same way: TICK, SELECT, OPEN, CLOSE, ERROR and the others of [GUI.md](GUI.md#abstract-sounds), the rows of `UI.SN64`.

The slide is the whole art. A noise with a fast fall is an explosion; a pulse sliding down and looped every 4 frames is a zap or a siren; a short triangle sliding up is the interface's OPEN, sliding down its CLOSE. A chain makes two-note sounds (OK, BACK, DONE).

![Three effects: DIE, ESPAWN and OPEN, pitch by frame](img/synth/sfx_sweeps.svg)

DIE's pitch passes below zero and wraps to the top of the range: the driver adds the slide in 16 bits, and the jump is part of its sound.

### Instruments: notes played by the engine

An **instrument** has no pitch or length of its own: a note gives them. It is 16 bytes ([SOUND.md](SOUND.md#an-instrument-the-second-proposal-16-bytes)), kept with others in an instrument library (`.IN64`: `GM.IN64` is the General MIDI set). MIDIPLAY plays MIDI files with them, KLANG plays them from the keyboard and edits them, both through the same engine, `common/instr.inc`, so an instrument sounds the same in both.

```mermaid
flowchart LR
    F["MIDI file"] --> TR["tracks: events in time"]
    TR --> CH["16 channels"]
    CH -- "bank select, program change" --> B["bank: program to instrument"]
    CH -- "channel 10: the key" --> K["kit: key to instrument and note"]
    B --> I["instrument: 16 bytes"]
    K --> I
    CH -- "note on, note off" --> A["voice allocation"]
    I --> A
    A --> V["voices: 3 on one SID, 6 on two"]
    V --> E["voices_frame, once a frame"]
    E --> S[("SID registers")]
```

A note on finds its instrument (the channel's program through the library's bank, or on channel 10 the kit's instrument for the key, at the kit's note), takes a voice (section 5) and sets it up (`voice_take`); an instrument with **layers** takes a voice more for each (`note_play`, section 5); an instrument with a **chain** goes on as other instruments on the same voice (section 5). From then on, `voices_frame` moves the voice once a frame:

```mermaid
flowchart TB
    S["a frame, each voice that sounds"] --> P{"hard restart frames left?"}
    P -- "yes, counting" --> W["wait: gate off, ADSR #36;0F00"]
    P -- "the last" --> G["the note's first frame: AD, SR"]
    P -- "none" --> R["a frame of the note"]
    G --> ES["the instrument's step"]
    R --> CH{"a chain's next sound due?"}
    CH -- "no" --> ES
    CH -- "yes: the envelope goes on" --> SW["the voice set up as the next instrument, AD and SR written"] --> ES
    CH -- "yes: a new attack" --> GO["the gate off this frame; next frame as a first frame"]
    ES --> WT["wave table row"] --> PW["pulse sweep"] --> GL["glide"] --> VB["vibrato"] --> OUT["frequency and pulse width written"]
    OUT --> GA["gate: on while held or a drum, else off"]
    GA --> FS["then, once for the chip: the cutoff sweep"]
```

## 4. An instrument as a synth patch

The 16 bytes, in synth terms; the names are KLANG's fields ([KLANG.md](KLANG.md#the-screen)):

| Byte | KLANG | Synth term | What it does |
| --- | --- | --- | --- |
| 0, 1 | AD, SR | amp envelope | the chip's ADSR (the table in section 1) |
| 2 | WAVE | oscillator | the waveform bits, sync $02, ring $04 (the gate bit ignored) |
| 3 | W.TABLE | macro, arpeggiator, drum designer | the first row in the library's wave table (0: none) |
| 4, 5 | PULSE | pulse width | 12 bits, $800 a square |
| 6 | P.SWEEP | PWM | signed, added each frame; bounces between $100 and $F00 |
| 7 | VIBRATO | pitch LFO, a triangle | depth (high nibble), speed (low nibble) |
| 8 | V.DELAY | LFO delay | frames before the vibrato starts |
| 9 | GLIDE | portamento | frames to slide to a legato note (0: none) |
| 10 | TRANSP. | octave, coarse tune | signed semitones |
| 11 | DETUNE | fine tune | signed, in steps of the frequency value |
| 12 | FILTER | filter on, mode, resonance | bit 7 on; low $10, band $20, high $40; resonance 0-15 |
| 13 | CUTOFF | filter cutoff | the top 8 of the 11 bits |
| 14 | C.SWEEP | filter envelope (decay only) | signed, added each frame, held at 0 and 255 |
| 15 | RESTART | attack "punch" | hard restart frames (0-15), $80 the test bit, $40 legato (no restart) |

**The pulse sweep is the PWM.** A step a frame, bounced between $100 and $F00: a slow triangle LFO on the pulse width, the sound of every SID pad and lead. Its speed is the step: +24 ($18) is a 6-second cycle, +12 twelve seconds. The sweep starts at the instrument's pulse width with each note.

![The pulse sweep of 80 SQUARE LEAD and 93 METALLIC PAD](img/synth/pulse_sweep.svg)

**The vibrato is a triangle LFO with a delay.** Speed s gives a quarter cycle of q = 16 − s frames: up for q frames, down for 2q, up for q (a cycle of 4q frames: speed 13 is 12 frames, 4.2 Hz on PAL; speed 8, 32 frames). Depth d moves the frequency by about d × frequency / 256 each way, so it is the same musical interval on every note: about 6.6 cents a step, 15 nearly a semitone. GM.IN64 uses depth 2-3, speed 13, after 15-30 frames: the delayed vibrato of a string or a singer. The depth is computed from the frequency's high byte, so on the lowest notes it is coarser, and on notes 0-10 (C-1 to A#-1) there is none.

![Vibrato: the delay, then the triangle](img/synth/vibrato.svg)

**The wave table is a macro.** C64 trackers grew a way to make a sound change shape over its first frames: a list of steps, one a frame, each giving a waveform and a note (relative to the played note, or absolute), with jumps to loop. Here it is the library's wave table, rows of 2 bytes shared by its instruments:

- a row `W N`: W the waveform (0: keep the last; bit 0 set: N is an absolute note), N the note offset in semitones (signed);
- `$FF n`: go on at row n (a loop); `$FF 0`: stop, keeping the last row's sound.

With it one byte of the instrument becomes an **arpeggiator** (a loop of +0, +4, +7: a chord on one voice), a **drum designer** (a frame of noise for the attack, then a pitched tone falling), or a **pitch envelope** (a few frames from above down to the note). The rows run from the note's first frame, one a frame, so they are fast: the classic C64 "chord" is a 16.7 Hz arpeggio on PAL.

![The wave table: the kick, snare and tom of GM.IN64, and a chord](img/synth/wavetable.svg)

**Glide is portamento, legato only.** An instrument with a glide (or the legato bit) plays a channel's notes on one voice: a new note while the last is held takes that voice, and the pitch slides there in GLIDE frames. The steps are equal in the frequency value, which is a little faster in pitch at the start; the last frame lands exactly. With the legato bit ($40) the envelope goes on as it is (a smooth, tied note); without it the note restarts but still slides. GM.IN64 has no glides yet; GLIDE 06 on a lead is the obvious place to start.

![Glide against a plain note](img/synth/glide.svg)

**The cutoff sweep is the filter envelope**, a decay only: the cutoff starts at CUTOFF and moves by C.SWEEP each frame, held at 0 and 255. A negative sweep from a bright start is the plucked "wow" of a synth bass. Each new note on a filtered instrument takes the filter again and starts the sweep from the top, so a bass line pumps note by note.

![The cutoff sweep of the synth basses, and on a bar of GROOVE.MID](img/synth/filter_sweep.svg)

**Transpose and detune.** TRANSP. moves the note in semitones (+24: a glockenspiel two octaves up; −12: a taiko an octave down). DETUNE adds to the frequency value, not to the pitch, so the same detune is wider in cents in the bass (12 steps: 15 cents on E2, 5 on C4, 1 on C6); it puts an instrument slightly out of tune against the others (HONKY-TONK PIANO, STRING ENS 2), not a chorus within one voice. The chorus is a **layer** (section 5): the same sound again on a second voice, detuned by a few steps. Because a step is a fixed 0.059 Hz, a detune of 20 beats about 1.2 times a second against the note at any pitch: the slow, even beating of two analogue oscillators.

**Hard restart is the attack's punch.** Section 2: 1-2 frames with the test bit for a hard, exact attack (drums, basses, plucks); 0 for the softest re-attack; the legato bit for tied notes.

### Recipes

From GM.IN64 (`data/instruments/gm.s`), the bytes in order 0-15. What to listen for, and what to change in KLANG.

**A plucked synth bass: 38 SYNTH BASS 1.**
`$03, $96, $20, $00, $00, $00, $00, $00, $00, $00, $00, $00, $9A, $50, $FE, $82`
A sawtooth, attack at once, decay 72 ms to sustain 9, release 204 ms; through the low pass (resonance 10) from cutoff $50, closing by 2 a frame. Listen for the bright start that darkens over the first 40 frames, and the resonant "wow" on every note. C.SWEEP $FC: a shorter pluck; $FF: a slow one. CUTOFF $70: brighter. FILTER $9F: more resonance, more squelch. WAVE $40 (pulse): hollower; 39 SYNTH BASS 2 is that, from $40 by −3.

**A pad: 89 WARM PAD.**
`$B9, $DB, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82`
A sawtooth, attack 800 ms, decay 750 ms to sustain 13, release 2.4 s; a vibrato of depth 2 after 30 frames. Listen for the slow swell and the long tail after the key is let go. AD $D9: a 3-second swell. SR $DD: a longer tail (but a long release keeps the voice busy: section 5). WAVE $10 (triangle): 94 HALO PAD, softer.

**A lead with vibrato: 81 SAW LEAD.**
`$00, $E4, $20, $00, $00, $00, $00, $2D, $1E, $00, $00, $00, $00, $00, $00, $82`
A sawtooth, an organ envelope (attack and decay at once, sustain 14, release 114 ms), vibrato $2D after 30 frames. Listen for the straight start of a long note and the vibrato coming in after 0.6 s. VIBRATO $3D or $4C: deeper, or deeper and slower. V.DELAY 00: vibrato at once. GLIDE 06: portamento between legato notes.

**PWM: 80 SQUARE LEAD, and a PWM string, 54 SYNTH VOICE.**
`$00, $E4, $40, $00, $00, $08, $18, $2D, $1E, $00, $00, $00, $00, $00, $00, $82`
`$66, $C8, $40, $00, $00, $06, $08, $3D, $14, $00, $00, $00, $00, $00, $00, $82`
Pulse waves whose width sweeps: the square lead from $800 by 24 a frame, the synth voice from $600 by 8 (an 18-second cycle) with a 68 ms attack and vibrato $3D: a string ensemble in all but name. Listen for the slow movement inside the held note, a chorus without a second voice. P.SWEEP $04: slower and subtler; $30: a fast, wobbly PWM. PULSE $200 at the start: thin at first, filling out.

**A kick drum: 128 KICK.**
`$06, $00, $10, $0B, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82`, wave table rows 11-15: `$80 +36`, `$10 +12`, `$00 +6`, `$00 +0`, `$FF 0`.
A frame of noise three octaves up (the click of the beater), then a triangle that falls an octave in three frames (+12, +6, 0), then decays in 168 ms; the kit plays it at G1 (key 36). Listen for the thump of the falling pitch. The kit's note (in `drums:`) tunes it; AD $08: a longer boom. Without the click, the triangle alone: rows 4-7, which the 808 kick (142) uses with a longer decay. KLANG does not edit the wave table yet: rows are written in `data/instruments/gm.s`.

**A snare: 129 SNARE.**
`$06, $00, $80, $01, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82`, rows 1-3: `$80 +0`, `$40 −12`, `$FF 0`.
A frame of noise at the kit's note (A#4), then a square an octave down for the body, the whole decaying in 168 ms. Listen for the crack, then the tone. The kit note moves the body; AD $08: a longer, roomier snare.

**A hi-hat: 132 CLOSED HAT.**
`$02, $00, $80, $00, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82`
Noise, at once, decaying in 48 ms, played at a high note (110: the noise is bright). 133 OPEN HAT is the same with AD $08 (300 ms), 134 CRASH $0A (1.5 s). The kit's note is the noise's colour: lower is darker.

**An arpeggio chord** (not in GM.IN64; an example to add to a library):
`$00, $F6, $40, $10, $00, $08, $00, $00, $00, $00, $00, $00, $00, $00, $00, $82`, with rows 16-19 added to the wave table: `$40 +0`, `$00 +4`, `$00 +7`, `$FF 16`.
A square whose note cycles root, major third, fifth, a frame each, for as long as the key is held: a major chord on one voice. `$00 +3` instead of `+4`: minor. Each row twice: a slower arpeggio (8.3 Hz). The cost: the chord is a buzz rather than three notes, the C64's own sound.

## 5. Voices and polyphony

One SID has **three voices**: three notes at once, drums included. With a second SID there are six voices and two filters, one a chip: MIDIPLAY 0.06 finds a second SID at $D420, $D500 or $DE00 and then allocates over all six voices the same way (voices 1-3 on the first chip, 4-6 on the second). What follows is said for one SID, and holds per chip for the filter.

**Voice allocation** (MIDIPLAY and KLANG, `oldest` and `note_off` in `common/instr.inc`). A note on takes, in order:

1. the voice already playing this channel's same key (a repeated note);
2. else the voice not held that was let go longest ago: a voice never used first, then the one whose release has faded most;
3. else the oldest held note's voice: it is **stolen**, its note cut.

An instrument with a glide or the legato bit first looks for the voice its channel holds, and plays there. A note off lets go of its voice (the gate off, the release sounds) and stamps it, so the voices let go longest ago are reused first.

**Layers: one note, several voices** (MIDIPLAY 0.08, KLANG 0.04). A big synth makes a "fat" sound by stacking oscillators; here an instrument may name up to two **layers**, other instruments of the library played with it, each on a voice of its own with all its own bytes (envelope, waveform, wave table, PWM, vibrato, filter), at the note + the layer's transpose, detuned by its steps, starting its delay frames late ([SOUND.md](SOUND.md#layers-as-built-2026-12-11)). Recipes from GM.IN64's bank 8: a sound with a detuned copy of itself (FAT SAW LEAD: a chorus); a saw an octave under a pulse (FAT SQR LEAD: weight); an octave and a twelfth over an organ (FAT ORGAN: drawbars 8', 4', 2 2/3'); a layer an octave up 10-15 frames late (FAT STRINGS, FAT PAD: a shimmer that blooms after the attack). The cost is voices, and the allocation keeps it fair:

1. the note's own voice as above (steps 1-3), but before a held note is stolen, a **held layer** is taken (dropped): layers go first;
2. then each layer takes only a voice **not held** (free, or let go); without one it is **dropped**: a layer never cuts a held note.

So on one SID a three-voice sound is one note at a time and a second note thins the first to make room; on two SIDs two fat notes, or a fat pad under a fat lead and a bass (`FAT.MID`). A note off lets go of all of the note's voices; legato notes take their layers along (the same glide). MIDIPLAY counts dropped layers apart from cut notes.

**Chains: one voice, several sounds** (MIDIPLAY 0.09, KLANG 0.07). Roland's D-50 (1987) made its sounds by "linear arithmetic": a short sampled attack, the part of a sound the ear recognizes it by (a hammer, a breath, a pick, the scrape of a bow), joined to a synthesized body that sustains. The SID has no samples, but the same idea works with two SID sounds on one voice: an instrument may name a **chain** of one or two more instruments it goes on as, after some frames or when its wave table stops ([SOUND.md](SOUND.md#chains-as-built-2026-12-12)). At the switch the voice takes the next instrument's waveform or wave table, pulse, vibrato and filter, and its envelope in one of two ways: **the envelope goes on** (its AD and SR written with the gate on: the level stays where the attack left it and the next sound's decay and sustain take over, so no click, and nothing to hear but the timbre changing), or **a new attack** (the gate off for one frame, then on: the next sound's attack rises from the level the first one left, as a pad swells out of a pluck). The pitch can glide to the next sound's note (a brass scoop) or stay. A chain costs no voice; layers and chains combine (each layer's voice runs its own chain).

![Two chains: the piano's three sounds with the envelope going on, and the new age pad's pluck and swell](img/synth/chains.svg)

Recipes from GM.IN64's bank 8 (`CHAIN.MID` plays them on one SID):

- **an attack transient, then the body**: CHN FLUTE's wave table puts two frames of noise three and two octaves up before the triangle (the chiff of air on the lip), and when the table stops the voice goes on as FLUTE, with its vibrato from there;
- **a timbre that darkens as it fades**: CHN PIANO starts with a frame of noise (the hammer) on a 25 % pulse, goes on as a 50 % pulse after 6 frames and as a triangle after 20 more, each with a slower decay: a real piano's double decay, its upper partials dying first (what a filter envelope would do on a big synth);
- **a scoop into a sustain**: CHN BRASS is a thin, sweeping pulse a semitone low (the blat), and after 8 frames goes on as TRUMPET, gliding up in 6 frames, its level falling to the trumpet's sustain;
- **a strike into a ring**: CHN BELLS, a bright pulse an octave up for 4 frames, then a triangle with a fast vibrato decaying over seconds; with itself as a layer, detuned, the two voices beat (a shimmer);
- **a pluck into a pad**: CHN NEW AGE plucks a narrow pulse and after 12 frames takes WARM PAD with **a new attack**: the saw swells out of the pluck's decay.

The traps: the SID's envelope only moves down to a sustain level, so with the envelope going on, a next sound whose sustain is above the level reached decays at its decay rate to nothing (give it a slow decay to hold the level, or use a new attack); and a new attack, like any gate without a hard restart, may start up to 33 ms late (the ADSR bug, section 2).

**Drums take voices too.** A note on channel 10 is let go at once (its note off is not waited for): the gate stays on and the drum ends with its own decay, but for the allocation the voice is free at once, the first to be taken. A kick under a held chord takes one of the chord's voices only if no voice is free or let go.

![GROOVE.MID's bars 5 and 6: lead, bass and drums sharing three voices](img/synth/voices.svg)

The figure follows MIDIPLAY's rules through two bars of `GROOVE.MID`: the parts do not keep a voice each; every note takes whichever voice was let go longest ago, and the short gaps between notes leave one free in time.

**The filter belongs to the chip.** An instrument with FILTER on takes the filter at each of its notes (mode, resonance, cutoff, sweep) and routes its voice through it; the last such note wins, and a note without the filter takes its own voice out. Two filtered instruments at once share one setting and one sweep: the second note's sweep starts again for both. Musically: one filtered part per SID, usually the bass. With two SIDs each chip's filter is its own: a filtered note takes the filter of the chip its voice is on.

**Arranging for three voices.** The pieces made by `tools/showcase_midi.py` (TOUR, GROOVE, NOCTURNE) keep to three notes at once:

- **one melody, one bass, one drum part**, and the drum part **one sound at a time**: kick, hat, snare, hat, never kick and hat together;
- or, without drums, **melody, a broken chord, bass** (NOCTURNE): the harmony as an arpeggio on one voice instead of a held chord on three;
- notes a little shorter than their step (the `gap` in the script), so a voice is let go before the next note asks for one, and the release, not the note, is cut;
- short releases for fast parts: a long release keeps a voice "sounding" and makes it the last to be reused, not the first;
- chords as wave-table arpeggios (section 4) when a held chord is needed under a melody.

The Prelude in C (`PRELUDE.MID`) needs five voices: on one SID its held notes are cut, a good test of the stealing ([MIDI.md](MIDI.md#examples-on-the-disk)).

## 6. Pitch

The SID's frequency register gives the oscillator's frequency:

    Hz = value × clock / 16 777 216

with the clock 985 248 Hz on PAL and 1 022 727 Hz on NTSC. A step of the value is 0.059 Hz on PAL; the top, $FFFF, is 3849 Hz (PAL) or 3995 Hz (NTSC). So the same value is about 4 % sharper on NTSC; each player corrects it its own way.

**The note table** (`common/notes_tab.inc`, made by `tools/notes_tab.py`) has the value of each of the 128 MIDI notes for PAL and for NTSC, equal temperament, A4 (note 69) = 440 Hz; the engine picks the table at the start (`ntsc`). Some values:

| Note | MIDI | PAL | NTSC | Hz |
| --- | --- | --- | --- | --- |
| A0 | 21 | $01D4 | $01C3 | 27.5 |
| C2 | 36 | $045A | $0431 | 65.4 |
| C4 | 60 | $1167 | $10C4 | 261.6 |
| A4 | 69 | $1D45 | $1C32 | 440.0 |
| C6 | 84 | $459C | $430F | 1046.5 |
| A#7 | 106 | $F810 | $EEF9 | 3729.3 |

The notes above A#7 on PAL (B7 on NTSC) are out of the chip's range and all get $FFFF. At the bottom the values are small (C-1 to A#-1, notes 0-10, are below 256), so rounding them puts those notes a few cents off.

Sonido64's driver works in frequency values directly (the start pitch, the slide) and scales them by about 0.961 on NTSC (`sid_pitch`), so an effect has the same pitch on both.

**From the note to the register**, for an instrument: the note + TRANSP. (clamped to 0-127), then the wave table's note when it has one, looked up in the table, + DETUNE (in values), then the glide's place and the vibrato's offset. The vibrato's depth is a share of the note's value (section 4), so it is the same interval at any pitch; the detune and the glide's steps are in values, so they are wider in pitch in the bass.
