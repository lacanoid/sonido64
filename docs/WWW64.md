# WWW64: a web browser (a design)

**Designed; only the speed test is built ([NETSPEED](#netspeed)); the [decisions](#decisions-to-take) are the user's to take.** **WWW64** (`WWW64.R64`): web pages read on a C64 with an Ultimate 64. A C64 is too small for today's web, so a **proxy** on a Linux machine at home fetches each page and turns it into **screens** the C64 can show; the C64 asks for them over the Ultimate's network. "Should" is required, "could" a suggestion. Speeds are marked **measured** (with the source) or **estimate** (to be measured).

The user's outline, point by point: the proxy (1: [the split](#who-does-what), [the proxy](#the-proxy)); a page as screens, with format parameters (2: [the protocol](#the-protocol)); screens fetched one by one, a few kept, preloaded (3: [memory](#memory), [preloading](#preloading)); big jumps (4: [preloading](#preloading)); a light encoding (5: [the encoding](#the-encoding-of-a-screen)); compression (6: [compression](#compression)); a bitmap display (7: [drawing](#drawing)); forms (8: [links and forms](#links-and-forms)).

## Who does what

**Recommended: the proxy does everything about the web, the C64 everything about reading.** The proxy: names, TLS, HTTP, cookies, HTML, layout into rows, characters, colours, pictures. The C64: the screens it keeps, drawing, scrolling, keys and mouse, the fields being typed, bookmarks.

- *The C64 parses a reduced HTML*: more code, slower, a jump needs all the text before it.
- *The proxy sends finished bitmaps*: 7524 bytes a screen instead of 700; links, themes and scrolling suffer. For pictures only.
- *Teletext's way*: [Teletext64U](https://github.com/fputmango/Teletext64U) (GPL-3.0; read for facts, no code taken) has the same shape: a C64 program, a proxy in Go (PetsciiProxy) that does HTTPS and converts, a hires bitmap for free ink and paper in each cell.

## What the network gives

The Ultimate's command interface, target 3 ([its documentation](https://1541u-documentation.readthedocs.io/en/latest/uci/network_target.html)), which **NETUTIL uses already** ([NETUTIL.md](NETUTIL.md#the-commands-used)): TCP and UDP to a named host. WWW64 builds on `cmds/netutil_net.inc`, `common/uci.inc` and the fake Ultimate.

| Fact | |
| --- | --- |
| A read never waits: `02,NO DATA` when nothing came | the firmware's source; NETUTIL |
| A read is at most 1472 bytes | [network_target.h](https://github.com/GideonZ/1541ultimate/blob/master/software/io/network/network_target.h) |
| The answer queue and the command queue hold 896 bytes each | [the interface's documentation](https://1541u-documentation.readthedocs.io/en/latest/uci/core_uci_architecture.html). So ask for at most 894 (2 bytes are the count): one part, no `uci_next` |
| A connect waits as long as the firmware's TCP tries; a C64 reset closes the sockets; no TLS is documented | the firmware's source. So our own time-out and ABORT, as `net_cmd` has; a way to come back; HTTPS at the proxy |
| **Files** through the same registers: 36,950 bytes a second at 1 MHz | **measured** (ULTSPEED on the user's U64, [FILEAPI.md](FILEAPI.md#next)): about 27 cycles a byte |
| The same at the turbo: 719,385, but **wrong bytes** | **measured**; the cause is not known. So read at 1 MHz, and check every screen by a sum |
| **The network's** speed and the time of a round trip | **not known**; no published figure found. NETSPEED (step 0) measures them |

*Other ways in*: the firmware's own [HTTP target](https://1541u-documentation.readthedocs.io/en/latest/uci/http_target.html) (3.15 and later; one request at a time, no open connection); its [SwiftLink modem](https://1541u-documentation.readthedocs.io/en/latest/howto/modem.html), which [C64 OS uses](https://c64os.com/c64os/networkingguide/c64ultimate) (38,400 baud set, about 3.8 KB a second if that is its real speed; NMIs).

## The protocol

**One TCP connection, binary frames, the C64 asks and the proxy answers.** A frame both ways: length (2 bytes, low first), type, sequence number, contents. The number comes back in the answer, so a late one is told apart. *HTTP* instead would add headers to parse; *UDP* would need our own repeats.

| The C64 sends | Contents | The proxy answers |
| --- | --- | --- |
| `H` hello | version, columns, rows a screen, options (colours, pictures, the character set's version), the session's token | `h`: version, token, its name |
| `G` go | a URL, or words to search for | `w` working (a text for the status line), then `p` **and screen 0** at once |
| `L` link | page, link number | the same |
| `S` screen | page, screen number | `s` |
| `U` where to | page, link number | `u`: the link's address |
| `/` find | page, text, from which row | `f`: the row, or none |
| `F` form | page, form, the fields' values | as `G` |
| `R` reload | page | as `G` |

- **`p`, the page**: its number, title, address, rows and screens in all, links, fields, flags (cut short, needs JavaScript).
- **Errors** `e`: a code and a text ready to show (`NO SUCH HOST`, `404 NOT FOUND`, `TOO BIG`, `REFUSED: HOME NETWORK`, `PAGE GONE`). After `PAGE GONE` the C64 asks for the address again by itself.
- **Versions**: the hello's major number must match, else `PROXY TOO OLD` or `WWW64 TOO OLD`; the lower minor number is used. Unknown frame types are passed over by their length.
- **A light session** (recommended): the token names a jar of cookies and the last 20 pages laid out; every request names its page, so asking twice does no harm. After a reset or a lost line: the token again, and on from the same screen. *Stateless*: the C64 would carry cookies and long addresses. *All state at the proxy* (where the reader is): breaks on every reset.
- **The format**: 38 columns and 22 rows by default (the scroll bar and a margin, as READ). Asked for, not fixed: 40; later 80 (4-pixel letters on the bitmap, or a C128's VDC; the U64 is no C128).
- **The port**: 6465 by default, settable (6464 is NETSPEED's).

## The encoding of a screen

**Recommended: our own bytes**, one a character, codes below $20 for the rest; colours by **meaning**, so the C64's light or dark theme applies ([GUI.md](GUI.md#colours)). *PETSCII, ADM-31, VT-200*: they move a cursor, know no links or fields, and have too few characters or colours. *Teletext*: a control code takes a cell of its own, 7 colours.

| Byte | Then | Means |
| --- | --- | --- |
| $00, $01 | | the screen's end; the row's end (the rest is blank) |
| $02 | n | n spaces |
| $03 | n, c | c, n times (rules, bars) |
| $04 | colours | ink and paper, 4 bits each (when the page's own colours are asked for) |
| $05 | n | to column n, forward or back: columns, tables, right-aligned text, something over what is there |
| $06 | c | one character of the second language half ([below](#characters)) |
| $08-$0F | | the style by meaning: text, heading, strong, code, quote, faint, error, reversed |
| $10 | | the next link starts |
| $11 | | the link or field ends |
| $14 | | the link of the row before goes on (a link over two rows) |
| $15 | bits | how letters look from here: 1 bold, 2 italic, 4 underlined, 8 struck out, 16 reversed; any of them together, 0 none |
| $12 | kind, width | the next field starts, its value follows |
| $13 | columns, rows | a picture's box, its number the next one |
| $20-$FF | | a character ([below](#characters)) |

- **Every row stands alone**: style and link ($14) are said again at its start, so any row can be drawn when it scrolls in.
- **Two layers** (the user: "cursor positioning of some sort, too, bold, italic, underline"): the style says what a text is and gives its colours, $15 how the letters look; a row starts with none. So an italic link in a quote is quote + $15 2 + link. Strong and heading are bold by themselves: the common case stays one byte.
- **Drawn from one font**: bold is the letter over itself a pixel to the right; italic its upper rows shifted a pixel right, its lower ones left; underline and strike-out a line in the cell. No font more, some 30-60 cycles a cell (an estimate). Links are underlined as well as coloured.
- **Positions up and down** are not needed in a page: each row is its own. For a **change to a screen already shown** (a field checked, a counter, a part of a page that came later) a frame `c`: page, row, column, then bytes as in a row. Step 4.
- **Links and fields are counted**, not numbered: the screen's head has its first link's and first field's number. A link costs 2 bytes. Its address stays at the proxy.
- **The head**, 11 bytes: page (2), screen (2), rows (1), flags (1: packed, for later), first link (2), first field (1), a 16-bit sum (2).
- **At most 1024 bytes a screen**, head included. The proxy keeps to it: styles dropped first, then fewer rows (the head says how many).
- The C64 checks every count against the row's width and passes over codes it does not know: a bad byte must never write outside the screen.

**An example**, six rows (`Tide tables`, a double rule, an empty row, a line with a bold time, two links, a field with a button):

```
09 "Tide tables" 01                                        13 bytes
03 0B "=" 01                                                4
01                                                          1
"High water today at " 0A "14:20" 08 ". See" 01            33
10 "tomorrow" 11 " or " 10 "the whole week" 11 "." 01      32
"Port: " 12 01 10 "Koper" 11 " " 10 " Show " 11 00         25
```

**108 bytes**, 123 with both heads, for 228 cells (456 as characters and colours, 2052 as bitmap and colours). **Full screens of running text** with a link every third row (our own text, encoded by a small script): **691 bytes** at 38 × 22, **857** at 40 × 25.

## Compression

**Recommended: none at first; one flag bit kept for it.** The encoding is the compression.

| A 38 × 22 screen of text | Bytes | Over the registers at 36,950 a second | At a tenth of that |
| --- | ---: | ---: | ---: |
| as bitmap and colours | 7524 | 204 ms | 2.0 s |
| encoded | 691 | **19 ms** | 187 ms |
| encoded, then deflate (a strong packer) | 411 | 11 ms + unpacking | 111 ms + unpacking |

- **Unpacking**: LZSA1 gives about 26.8 KB a second at 1 MHz, ZX02 16-18 ([cc65's table](https://cc65.github.io/doc/decompression.html), other data than ours): 26 ms or more for this screen. That is **longer than sending it unpacked** (19 ms). LZSA1 begins to win only when the network gives less than about 11 KB a second, and then by some 50 ms.
- The long wait is the web site and the proxy (an estimate: 0.5-3 s), not these milliseconds.
- **Where it could help**: pictures, pages saved on disk (a 1541 loads 400 bytes a second), more screens in memory without an REU. LZSA1 is then the first choice: the fastest in that table, 202 bytes. NETSPEED's figures decide.

## Characters

The letters come from run64's language fonts ([FONT.md](FONT.md#fonts-for-more-languages)): a **base**, $20-$7F, and **language halves**, $80-$FF, 1 KB each. Central and Western in step 1, Cyrillic and Greek in step 5.

- **The proxy picks** the half that suits a page's own letters best and names it in the page's answer (`p`). A letter from another half: $06 and its code, from a **second half** kept beside the first; where that is not enough, without its accent.
- **On the C64**: the base and two halves, 2.8 KB; a half not on the disk is sent by the proxy (a frame `k`, 1 KB).
- **Glyphs from the proxy** (the user, 2026-12-28: it has many fonts, and sends the glyphs a page needs). The hello says which halves the C64 has. For each other character of a screen the proxy sends its 8 bytes once and gives it a number, 0-127, in a **glyph cache** on the C64 (1 KB; 2 KB for 256), the longest unused one given away; the text then names the number (a code of its own, as $06). The proxy keeps the same list, so nothing is asked back; `c` clears both. A new letter costs 10 bytes or so, once: a Greek page about 500, then nothing. The halves on the disk stay for what is read often and for the other programs; **Cyrillic and Greek need no font on the C64 for WWW64** then.
- **Which fonts**: 8 × 8 for the alphabets. GNU Unifont has nearly every character, but 8 × 16, and 16 × 16 for Chinese, Japanese and Korean: two rows of cells a line, 11 lines a screen. So 8 × 8 fonts first, drawn to match ours (Unscii is one to look at), and Unifont for what they lack, as a choice in the options: "tall text", 2 or 4 glyphs a character, for pages in those languages. Joined and right-to-left writing (Arabic, Hebrew) is the proxy's to lay out. The licences to check before any font goes in: the fonts stay on the proxy, only glyphs travel.
- **Without glyphs** (a proxy that has no fonts), it turns the rest into what is there: other accents dropped (ṽ → v), ligatures split, emoji as a short word (`:smile:`), others as a box, with `CHARACTERS NOT SHOWN: 312` on the status line.
- **Typing** accents: č š ž and others have no keys here; for forms, a pop-up of letters (step 4).

## Drawing

**Recommended: a hires bitmap, drawn by cells**, as the outline says: ink and paper free in each cell, more than 256 characters, pictures and text together, a 4-pixel font later. *Text mode*: four times faster to scroll and 8 KB smaller, but one ink for the screen and 256 characters; a fallback if 1 MHz scrolling disappoints.

| Work | Cycles (estimates) | At 1 MHz, PAL |
| --- | ---: | --- |
| one cell: 8 bytes from a font stored in 8 slices, its colours | about 150 | |
| a screen, 836 cells | 125,000 | 7 frames, 0.14 s |
| scroll a row: 6.7 KB and the colours moved by an unrolled copy, one row drawn | 81,000 | 4-5 frames: about 11 rows a second |
| the same by the REU's DMA (out and back) | 16,000, and the row | about a frame |
| at the turbo, by the CPU ([SPEED.md](SPEED.md#the-reu)) | | under a frame, all of them |

SCREEN's bitmap takes about 0.1 s a scrolled line, which fits ([CONSOLE.md](CONSOLE.md#the-bitmap)). Scrolling is by whole rows; a page (SPACE) redraws and is cheaper than 3 rows scrolled. The wheel's 3 rows are moved in one step.

**Pictures** (step 5): the proxy scales and dithers to hires, two colours a cell, at most the screen's 304 × 176 (7524 bytes, about 0.2 s over the registers). At first a box with the picture's own description (`alt`); RETURN on it shows it.

## Memory

| Where | What (guesses) |
| --- | --- |
| $0801-$5BFF | code 12-14 KB, the font's base and two halves 2.8 KB, the page's head, history, the fields' values, one frame being received |
| $5C00-$5FFF | the bitmap's colours, the sprite's pointer and (just below) picture: VIC bank 1 |
| $6000-$7F3F | the bitmap |
| $8000-$BFFF | **16 screens** of 1 KB, BASIC's ROM out: about 350 rows, 8 screens each way |
| $C000-$CBFF | left free |
| $CC00-$CFFF, $E000 up | xdos64's, not touched |

VIC bank 1 leaves xdos64's library alone and has no ROM font in the way. **With an REU**: 64 screens or more (one comes in about 1100 cycles), earlier pages too, so ← is instant; kept in a partition or block given by xdos64 ([XDOS.md](XDOS.md#the-reu)). The REU is an extra, never needed.

## Preloading

- **The order**: the screen shown, the next, the one after, the one before; more ahead with an REU. When a slot is needed, the screen farthest from the reader goes.
- **One request at a time**: a jump then waits for at most one screen.
- **A jump** (the scroll bar dragged, 1-9 for tenths of the page, END, a found word): only the row's number is shown while dragging; let go, that screen is asked for first, the old wishes are dropped. The proxy has the page laid out whole, so far is as quick as near.
- **In the frame loop**: `net_poll` once a frame looks at the interface. Busy: nothing to do. Data there: at most 256 bytes taken (about 7000 cycles, a third of a frame; at 1 MHz even in the turbo). So a screen comes in in 3-4 frames while the pointer and scrolling go on. In a wait (the first screen) it takes all it can.
- The interface takes one command at a time: nothing else (xdos64's Ultimate library, the clock) may use it while an answer is due.
- A screen not here yet: its rows are blank with a mark in the first, `LOADING` on the status line; scrolling never stops.

## Links and forms

- **Links**: lit one after another, opened by RETURN or a click. The address on the status line is asked for when a link stays lit half a second.
- **History**: 16 pages at the C64 (page number, row, the title's start); ← goes back to the same row.
- **Bookmarks**: a text file on the C64's disk, `BOOKMARKS.TXT`, a title and an address a line; shown as a page of links, changed in txed64. *At the proxy*: shared by several C64s, but lost to the user when it goes.
- **Forms**: text, password, check box, radio, select, button; hidden fields stay at the proxy. Text by `lineed.inc`, a select by `popup.inc`; values are kept here and sent once with the button. Long texts, files, and scripts that check fields: no.
- **Cookies and logins** live at the proxy, a jar a session. A password typed here crosses the home network unencrypted ([below](#security-and-privacy)).

**Keys**, as READ and [GUI.md](GUI.md#keys-used-everywhere):

| Key | Does |
| --- | --- |
| CRSR down / up; SPACE, F7 / B, F1 | a row; a page |
| HOME, CLR; 1-9; C= + F1 F3 F5 F7 | top, end; tenths; top, page up, page down, end |
| CRSR right / left, RETURN | the next / previous link or field on the page, opened or typed in |
| ← ; RUN/STOP | back; stop a page being fetched, leave a field, else quit |
| C= + O | an address or words to search for, on the status line |
| C= + F, N | find in the page, the next |
| R, A, M | reload, add a bookmark, the bookmarks |
| C= + S, C= + Q | save the page, quit |

**Mouse**: links, fields, the scroll bar, the wheel; the right button's menu (OPEN, ADDRESS..., BOOKMARK, SAVE...). **Joystick**: port 2 as the cursor keys, fire RETURN. **The screen**: title bar, navigation bar (`←` and the page before; the title), rows 2-23, status line, as every app.

## Without a network or a proxy

WWW64 starts anyway and says what is missing, as NETUTIL does: `NEEDS AN ULTIMATE WITH NETWORK`; `NO LINK: CABLE OR WIFI?`; `NO PROXY AT 192.168.1.10:6465`, with SETTINGS (the proxy's address, kept in `WWW64.CFG`) and TRY AGAIN. **Saved pages** (the screens as received, one file) and a help page with links are read from the disk without either. A line lost while reading: what is here can still be read; the next request connects again.

## The proxy

**Recommended: Python 3 on Linux**, one program, started by hand or by systemd, set by one text file. *Go* (as PetsciiProxy): a single file to install, but the project's tools are Python.

Its parts: **server** (connections, frames, sessions); **guard** (which addresses may be fetched, [below](#security-and-privacy)); **fetch** (HTTP and HTTPS, redirects, cookies, limits, a cache); **clean** (HTML to a plain tree of headings, paragraphs, lists, tables, links, fields; scripts and styles dropped); **layout** (the tree into rows of the width asked for, then screens); **encode** (the bytes above, characters turned into ours); **view** (the same screens in a PC's terminal, for tests).

- **Two views of a page**, the user switches (V): the **article** alone (a readable-page extraction; a library, its licence to check) or **all of it**. Article first when one is found; a page with forms or mostly links: all.
- **Tables**: as columns when they fit in 38, else a row as a small list.
- **JavaScript pages**: not at first; `THIS PAGE NEEDS JAVASCRIPT` and what text there is. A headless browser as an optional part later (step 6): much heavier, slower, more to keep safe.

## Security and privacy

In plain words:

- **The user is told** (the user's decision): the splash and ABOUT say `THE LINE TO THE PROXY IS NOT ENCRYPTED. USE IT AT HOME ONLY.`; a password field says it again, on the status line, when it is entered.
- **The line between the C64 and the proxy is not encrypted.** Anyone on the home network can read what is typed and shown. So: at home only, never across the internet. From the proxy on, HTTPS is checked as any browser does; a bad certificate is an error.
- **The proxy listens on the home network's address only and answers only the machines listed in its settings.** Else it is an open proxy: strangers would browse in the user's name.
- **It fetches only `http:` and `https:`**, ports 80 and 443 unless the settings say more. Never `file:`.
- **It refuses addresses inside the home**: this machine, private, link-local and multicast ones, IPv4 and IPv6. The name is looked up once, **all** its addresses are checked, and the connection goes to the one checked; again at every redirect. Else a web page could make the proxy read the router or a NAS.
- **Limits** (settable): 5 MB a page, also after unpacking; 10 s; 5 redirects; 2000 screens; 4 sessions.
- **Web pages are untrusted**: only the encoder makes bytes below $20, and the C64 checks what it gets.
- **Privacy**: no log of addresses or fields by default; cookies in the proxy user's own files; FORGET empties them. Passwords are not kept. The proxy runs as a user of its own, without other rights.

## Testing without the U64

VICE has no command interface ([NETUTIL.md](NETUTIL.md#testing-without-an-ultimate)). So the C64's part speaks to a small transport, and there are three:

- **the Ultimate**, the real one;
- **a fake**, `netutil_fake.inc`'s way: canned pages, "no data" and lost lines in between; for the program alone;
- **the monitor**: `vicetest.py` takes the request from memory and puts the real proxy's answer there; for the whole chain on one computer.

*Could*: VICE's SwiftLink over TCP (guides for bulletin boards describe it; VICE's manual was not confirmed), or a WiC64, which VICE has since 3.8 by its change list. **The proxy** by itself: HTML files of our own with the screens expected, the guard with every kind of refused address, broken HTML, and `view`. **Only the U64** tells the speed, reads at the turbo, and lines lost.

## What run64 gets from it

The user: the browser is a good way to improve the systems, as it needs so much. Each piece below should be made as a shared include with its own page or section, and tried by a second program soon, else it is only WWW64's ([NEEDS.md](NEEDS.md)).

| Piece | Now | Who else | [NEEDS.md](NEEDS.md) | Step |
| --- | --- | --- | --- | --- |
| **Network calls**, `common/net.inc`: `net_open`, `net_send`, `net_poll`, `net_close`, a time-out, the transports | in NETUTIL alone, up to 250 bytes a read | NETUTIL, NETSPEED; SEND and the feedback line straight to the computer; the clock from the network; a terminal | new: a row to add. Later, if three programs use it, the core's | 1 |
| **The proxy as a service**: `any address → bytes`, HTTPS included | – | PIP and Bench (a file from the web to disk), MIDIPLAY (a MIDI file), KLING and KLANG (sounds shared), INSTALLER (a new release), READ | new | 3 |
| **Text on a bitmap**, `common/bmtext.inc`: a cell, a row, scrolling by CPU or REU | SCREEN's own (ROM font); BOXES, UILAB fill | READ, txed64 (80 columns), LESSONS (notation), ALJABR64 (plots, formulas), the languages' pixels ([BASICWORDS.md](BASICWORDS.md)) | 2: one font or two, through one macro | 1 |
| **Fonts with accents**, and their table for `tools/asc2pet.py` | none | READ, txed64, CARDS (lessons in Slovene), CHECKLIST | 2 | 1 (Central, Western); 5 (Cyrillic, Greek) |
| **Forms and fields**: a focus going round fields, text, check boxes, selects from a table | `lineed.inc`, `popup.inc`; XBASE's GET, PREFS, NETUTIL each their own | PREFS, NETUTIL, DISK UTILITY, XBASE, CARDS | 6 and 10: line input, widgets | 4 |
| **Text with links, scrolled** (list, scroll bar, find, back) | READ | READ on the same encoding, HELP | 10: the scroll bar | 2 |
| **An REU cache of equal slots** (find, take, the farthest out) | the program cache, MIDIPLAY's own | READ (texts over 26 KB), MIDIPLAY, the MIDI editor, CHECKLIST | the REU's named blocks and lent pages | 3 |
| **Decompression**, LZSA1 (a routine of our own, or one whose licence fits) | none | programs and fonts on the .d64, CARDS' pictures, the REU's cache | new | 5, if NETSPEED or the disks call for it |
| **One frame with background work** (`net_poll` beside pointer and keys) | each program its own | every app; MIDIPLAY's loading | 3 and 5: one frame, one input stream | 2 |

## In order

| Step | What | Size (guesses) |
| --- | --- | --- |
| **0** | **NETSPEED** (`cmds/netspeed.s`, `tools/netspeed.py`; [built](#netspeed)): the connect, a byte there and back, 1 KB asked for, 16 KB each way, answers of 256-880 bytes, the turbo, on the user's U64. Its figures go into the tables above, before the encoding is fixed | |
| **1** | **One page, read**: `net.inc`, `bmtext.inc`, the base font, Central and Western; hello, go, screens; SPACE, rows, 16 screens, no preloading; the proxy: server, guard, fetch, clean, layout, encode, view; the fake and the monitor transport | C64 6-7 KB; Python 1000 lines |
| **2** | **A browser**: links, ← and history, the scroll bar, jumps, preloading, the mouse, find, reconnecting, SETTINGS, the messages above | 4 KB; 300 lines |
| **3** | bookmarks, saved pages, the article view, the REU's cache; the proxy's plain file service, first used by PIP | 2 KB; 400 lines |
| **4** | forms, cookies, search from the status line, logins as decided | 2 KB; 300 lines |
| **5** | pictures, Cyrillic and Greek, the page's own colours; compression if it earns its place | 2 KB; 300 lines |
| **6** | perhaps: JavaScript pages by a headless browser, 80 columns (the bitmap; WWW128 on the VDC) | |

## NETSPEED

Step 0, built (`cmds/netspeed.s` 0.01, `tools/netspeed.py`; port 6464). On the computer `make netspeed`: it shows its address. On the U64 `NETSPEED` (TOOLS on the CLI disk of `make u64`), the address typed. Or `make netspeed-run`: started from the computer, the report fetched (the C64 is reset; `make config` must allow tests). It measures the connect; a byte there and back (the mean of 20); 1 KB asked for, a screen (the mean of 8); 16 KB read in answers of 256, 512 and 880 bytes; 16 KB sent, 512 a command; then again at the turbo. Every byte of the 16 KB is checked (`OK`, `BAD`). The report is sent as `/SD/RUN64/RESULTS/NETSPEED-REL-nnn.TXT`. `make nettest`: its test, a stand-in for the Ultimate over a real socket.

## Decisions to take

Small ones taken here unless the user objects: the name WWW64, 38 columns beside a scroll bar, port 6465, NETUTIL moved to `net.inc` in step 1 (a second user keeps it honest).

| Question | Recommended |
| --- | --- |
| The proxy: Python or Go; on which machine | **Python**; any Linux machine at home that is always on (the user to say which) |
| Raw TCP with our frames, or HTTP | **raw TCP** |
| Stateless, or a session | **a light session**: cookies and laid-out pages at the proxy, the place at the C64 |
| The display: bitmap or text mode | **bitmap**; seen at 1 MHz in step 1 before going on |
| Colours: run64's by meaning, or the page's | **by meaning**; the page's own an option in step 5 |
| Compression | **none at first**, a flag kept; decided by NETSPEED |
| A page opens as the article or as all of it | **the article** when one is found, V switches |
| Passwords from the C64, over the unencrypted home network | **asked each time** (`SENT UNENCRYPTED AT HOME: GO ON?`); or logins made only on the proxy's machine |
| Pages inside the home (the router, a NAS) | **refused**; single addresses allowed in the proxy's settings |
| Bookmarks: the C64's disk or the proxy | **the C64's disk**, as text |
| Which languages first ([FONT.md](FONT.md#fonts-for-more-languages)) | **Central and Western** in step 1, Cyrillic and Greek in step 5 |
| Which search engine | the user to say; one line in the proxy's settings |
| JavaScript pages | **not at first**; step 6 if missed |

## Not confirmed

- The network target's speed and round trip (NETSPEED); why reads at the turbo go wrong, and whether network reads do too.
- That a part of a network answer is the queue's 896 bytes (the queue is documented, the network's constant was not seen).
- VICE's SwiftLink over TCP and its WiC64, for our use; the modem's real speed.
- How Teletext64U draws a cell and what its proxy sends: its README says only what is given above.
- The licences and the quality of Python's readable-page libraries.
- The cycles and sizes marked as estimates and guesses.
