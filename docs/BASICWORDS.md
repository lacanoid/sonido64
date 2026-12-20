# BASIC's screen, key and sound words in our languages

The user (2026-12-20): "functions from basic in other languages: not strictly from cbm basic, but a way to read a character from a screen. sinclair basic has several interesting such functions and commands. maybe prepare a list of these common functions and commans and how you do this in different languages that we support."

Sinclair BASIC (the ZX Spectrum's) has words for the screen, the keys and sound that CBM BASIC V2 leaves to PEEK and POKE. Below, each one: what it does, how a C64 does it in BASIC V2, and our four languages. Ours are the common extras of [LANGUAGES.md](LANGUAGES.md#our-own-extras) and FORTH's words ([FORTH.md](FORTH.md#our-words)). Rows are text columns 0-39 and rows 0-24; "—" means not there yet.

## The screen

| Sinclair | What | C64 BASIC V2 | FORTRAN | COBOL | APL | FORTH |
| --- | --- | --- | --- | --- | --- | --- |
| `SCREEN$(r,c)` | the character at a place | `PEEK(1024+40*R+C)` (a screen code) | `SCREEN(X, Y)` | `CALL "SCREEN" USING X Y CH` | `⎕SCREEN X Y` (code and colour) | `x y SCREEN@ ( -- char colour )` |
| `ATTR(r,c)` | its colours | `PEEK(55296+40*R+C) AND 15` | `SCOLOR(X, Y)` | `CALL "SCOLOR" USING X Y C` | `⎕SCREEN X Y` | `SCREEN@` |
| `PRINT AT r,c;` | print from a place | `POKE 214,R: POKE 211,C: SYS 58732` (a KERNAL call), or `PLOT` through SYS | `CALL LOCATE(R, C)` then `PRINT` | `CALL "LOCATE" USING R C`; `DISPLAY ... AT` (forms) | `⎕LOCATE R C` | `col row AT-XY` |
| — | one character with its colour, no cursor | `POKE` the screen and colour RAM | `CALL PLOT(X, Y, CH, C)` | `CALL "PLOT" USING X Y CH C` | `⎕PLOT X Y CH C` | `x y char colour PLOT` |
| — | a text, straight into the screen | `POKE`s in a loop | `CALL TEXT(X, Y, 'HI', C)` | `CALL "TEXT" USING X Y T C` | — | `x y addr len colour TEXT` |
| `TAB n`, `,` | to a column | `TAB(N)`, `SPC(N)` | `CALL LOCATE` | `CALL "LOCATE"` | `⎕LOCATE` | `AT-XY`, `SPACES` |
| — | where the cursor is | `POS(0)`; the row `PEEK(214)` | `POS()`, `ROW()` | `CALL "POS"`, `"ROW"` | `⎕POS` | — |
| `CLS` | clear the screen | `PRINT CHR$(147)` | `CALL CLS` | `CALL "CLS"` | `⎕CLS` | `CLS`, `PAGE` |
| `BORDER n` | the border's colour | `POKE 53280,N` | `CALL COLOR(B, S)` | `CALL "COLOR" USING B S` | `⎕COLOR B S` | `border paper COLOR` |
| `PAPER n` | the background | `POKE 53281,N` | `CALL COLOR(B, S)` | the same | the same | the same |
| `INK n` | the text's colour | `POKE 646,N` | `CALL INK(C)` | `CALL "INK" USING C` | `⎕INK C` | `c INK` |
| — | the colours read back | `PEEK(53280)`, `PEEK(53281)`, `PEEK(646)` | `BORDER()`, `PAPER()` | `CALL "BORDER"`, `"PAPER"` | `⎕COLORS` | — |
| `INVERSE 1` | reversed text | `PRINT CHR$(18)` | `CALL REVERS(1)` | `CALL "REVERS" USING 1` | `⎕RVS 1` | `1 REVERS` |
| `FLASH 1`, `BRIGHT 1` | blinking, bright | — (no hardware for it) | — | — | — | — |
| `OVER 1` | print over, exclusive or | — | — | — | — | — |
| `POINT(x,y)` | a pixel set? | — (BASIC 7: `RDOT`) | — | — | — | — |
| `PLOT x,y`, `DRAW`, `CIRCLE` | draw pixels, lines, circles | — (BASIC 7: `DRAW`, `CIRCLE`) | — | — | — | — |
| `USR "A"`, UDGs | your own characters | `POKE`s into a copied character set | — | — | — | — |

Our `PLOT` puts a character, not a pixel: the languages have no high-resolution screen yet.

## Keys, sound, time

| Sinclair | What | C64 BASIC V2 | FORTRAN | COBOL | APL | FORTH |
| --- | --- | --- | --- | --- | --- | --- |
| `INKEY$` | the key pressed now, or none | `GET K$` | `KEY()` (0 for none) | `CALL "KEY" USING K` | `⎕KEY` | `GETKEY?` (0 for none), `KEY?` |
| `PAUSE 0` | wait for a key | `WAIT 198,1` | `GETKEY()` | `CALL "GETKEY" USING K` | `⎕GETKEY` | `KEY` |
| `PAUSE n` | wait n frames | a FOR loop, or `TI` | `CALL WAIT(T)` (1/60 s) | `CALL "WAIT" USING T` | `⎕WAIT T` | `MS` |
| `IN 31` (Kempston) | a joystick | `PEEK(56320)` | `JOY(P)` | `CALL "JOY" USING P J` | `⎕JOY P` | `port JOY` |
| — | the mouse | — | `MOUSE(N)` | — | — | `n MOUSE` |
| `BEEP t,p` | a note | `POKE`s to the SID | `CALL SOUND(HZ, T)` | `CALL "SOUND" USING HZ T` | `⎕SOUND HZ T` | `hz jiffies SOUND` |
| — | a note that does not wait | `POKE`s | `CALL NOTE(HZ)`, `CALL QUIET` | — | — | `NOTE`, `QUIET` |
| — | a sound effect | — | — | — | — | `n SFX` (KLING's, with xdos64) |
| `RND`, `RANDOMIZE` | a random number | `RND(1)` | `RND(N)` (1..N) | `CALL "RANDOM" USING N R` | `?N` | `n RANDOM` (0..n-1) |
| `PEEK(65672)...` (FRAMES) | the frame counter | `TI`, `TI$` | `ITIME()`, `ICLOCK(N)` | `CALL "TIMER"`, `ACCEPT T FROM TIME` | `⎕TI`, `⎕TS` | `TICKS`, `TIME&DATE` |

## Memory and the machine

| Sinclair | What | C64 BASIC V2 | FORTRAN | COBOL | APL | FORTH |
| --- | --- | --- | --- | --- | --- | --- |
| `PEEK`, `POKE` | memory | `PEEK`, `POKE` | `PEEK(A)`, `CALL POKE(A, V)` | `CALL "PEEK"`, `"POKE"` | `⎕PEEK`, `⎕POKE` | `C@`, `C!` |
| `USR n` | run machine code | `SYS N` | `CALL SYS(AD, A, X, Y)`, `IREG(N)` | `CALL "SYS" USING AD A X Y` | `⎕SYS AD A X Y` | `SYS` |
| `IN`, `OUT` | the I/O ports | `PEEK`, `POKE` (the C64's I/O is memory) | `PEEK`, `POKE` | the same | the same | `C@`, `C!` |
| — | free memory | `FRE(0)` | `FRE()` | `CALL "FRE"` | `⎕WA` | `FREE` |

## Missing, worth adding (could)

- **FORTH's cursor and colours read back** (`POS`, `ROW`, the colours): FORTRAN, COBOL and APL have them.
- **APL's `TEXT`, COBOL's and APL's mouse and `NOTE`**: in FORTRAN and FORTH only.
- **Pixels** (`POINT`, `PLOT`, `DRAW`, `CIRCLE`): a high-resolution screen for the languages: 8 KB for the bitmap, so with the REU or on the C128 first.
- **Your own characters** (Sinclair's UDGs): a copy of the character set in RAM and a word to define one, as our programs do with chars14_mac ([GLYPHS.md](GLYPHS.md#our-own-glyphs)).
- **OVER** (print by exclusive or): cheap with our `PLOT`; FLASH and BRIGHT have no C64 hardware (a raster trick could blink).
