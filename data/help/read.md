# READ

A text reader for run64, sort of like **more** or **less**: a text from the disk, a page at a time.

## Keys

- SPACE or F7: the next page; F1 or B: the page before
- CRSR down and up: a row
- HOME: the top; CLR (SHIFT + HOME): the end
- `/` finds a word, `N` the next one
- CRSR right and left: the links; RETURN opens one, the back arrow comes back
- O or F3: another file; E: EDIT it in txed64
- Q or RUN/STOP: back to the shell

## Markdown

A file whose name ends in .MD may have headings (`#`, `##`), bullets (`-`, `*`), **bold** and `code`, and links to other files on the disk.

Try one: [the README](README.TXT), or [the manual](MANUAL.TXT).

Other texts
-----------

Any SEQ or USR file is read as it is, its long lines wrapped at the words.

[All the help](HELP.MD)
