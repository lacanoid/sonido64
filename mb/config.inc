; ===========================================================================
; config.inc - Minibench's settings: change them here and rebuild
; ===========================================================================

; Leaving Minibench for BASIC: 1 gives it a close box (top left) and the
; keys Q and C= + Q; 0 (the default) has none of them, so
; Minibench is the machine's shell. (RUN/STOP + RESTORE still gives BASIC,
; and so does RUN/STOP held while a program ends.)
MB_QUIT = 0

; The small Bench (mb64: make sets MB_SMALL): without the extras marked
; !MB_SMALL below (BOOT, the place kept), each also an option
; of its own (-D MB_BOOT=1 ...). Drive U, the triangles and TURBO stay in it
; for now (the user, 2026-12-13: "leave turbo, triangles and drive U for
; now"); they can be left out too (-D MB_TURBO=0 ...).
; docs/MINIBENCH.md, Build options.
.ifndef MB_SMALL
MB_SMALL = 0
.endif

; The font: 0 (the default) Sonido64's chars14_mac; 1 the ROM's own
; (upper case and graphics), with PETSCII characters for the icons, the
; title stripes, the close box and the scroll arrows: the build mb64,
; 2 KB smaller in memory (no font at $3800). make sets it for mb64.
.ifndef MB_ROMFONT
MB_ROMFONT = 0
.endif

; Drive U (the U button and key, mb/ufs.inc): an Ultimate's own file
; system through the command interface's DOS target; folders, and disk
; images mounted on drive 8. It mounts with any firmware that has the
; command interface; the software IEC drive's mount (GET_FATNAME) needs
; firmware 3.15. 0 (the default since 0.76; the user: "consider getting rid of the U drive if we don't need it anymore"): without (1.3 KB smaller); 1: with it, for firmware before 3.15.
.ifndef MB_DRIVE_U
MB_DRIVE_U = 0
.endif
UDRV = 1                        ; drive U's number in `drive`

; The Ultimate library (common/ult.inc: drive U, mounting): 1 built in
; (ubench, about 0.7 KB more); 0 (the default) xdos64's, under the KERNAL,
; used when xdos64 is loaded (otherwise no U, no mounting). make sets it
; for ubench.
.ifndef MB_ULT_BUILTIN
MB_ULT_BUILTIN = 0
.endif
ULT_XDOS = !MB_ULT_BUILTIN

.ifndef MB_TRIANGLES            ; the fake folders' disclosure triangles
MB_TRIANGLES = 1        ;  (SPACE, + and -)
.endif
.ifndef MB_TURBO                ; TURBO on a U64 (T, the button)
MB_TURBO = 1
.endif
.ifndef MB_BOOT                 ; B, SHIFT + RETURN, `!B`: booted
MB_BOOT = !MB_SMALL             ;  (mb/boot.inc)
.endif
.ifndef MB_SCAN                 ; Bench's own scan, the apps table made
MB_SCAN = 0                     ;  from .R64 files: F7, SCAN, and as a
.endif                          ;  directory is read (off: -APPS still read)
.ifndef MB_PREFSCAN             ; without MB_SCAN: F7 and SCAN run PREFS
MB_PREFSCAN = !MB_SCAN          ;  /SCAN (its APPS page) from Bench's
.endif                          ;  drive when -APPS names PREFS.R64,
.ifndef MB_UPDATEDB             ;  else the command UPDATEDB
MB_UPDATEDB = !MB_SCAN          ;  (cmds/updatedb.s; the .d64 has no
.endif                          ;  PREFS); both 0: no SCAN at all
MB_SCANBTN = MB_SCAN | MB_PREFSCAN | MB_UPDATEDB
.ifndef MB_EDIT                 ; E (and RETURN on SEQ, USR): txed64
MB_EDIT = 1                     ;  (17 bytes: kept in mb64)
.endif
; The effects (xdos64's part FX, docs/XDOS.md, Effects): the grow from
; the file's row when a program is run, the TV switched on when Bench
; comes back; off with PREFS's EFFECTS (KD_NOFX). About 90 bytes.
.ifndef MB_FX
MB_FX = 1
.endif
.ifndef MB_FAKEPT               ; a test build: drive 9 (VICE's host-folder
MB_FAKEPT = 0                   ;  drive) as a partitioned one (mb/fakept.inc)
.endif
.ifndef MB_PERSIST              ; the place kept in the REU and MB64.CFG
MB_PERSIST = !MB_SMALL          ;  (mb/persist.inc; KEEP's few bytes stay)
.endif
MB_LETTERS = MB_TURBO | MB_BOOT | MB_SCAN ; the letters (+H, !B) kept

; MB64.CFG (mb/persist.inc: the place, kept for after a power-off): 0
; (the default) the place's block as it is, a PRG (about 0.1 KB of code);
; 1 as WORD VALUE lines (DRIVE 8, PATH /GAMES, FILE NAME, ...), readable
; and editable (about 1.1 KB more, 4 blocks in the file).
.ifndef MB_CFG_TEXT
MB_CFG_TEXT = 0
.endif

; Two clicks on a file within this many frames (50 a second) run it.
DCLICK = 25

; The file Minibench is loaded again from when a program ends (on the
; drive it was started from), at most 12 characters: the launcher puts
; "//:" before it (the root directory on sd2iec and CMD drives, wherever
; the browsing left the current one; a 1541 ignores it), then tries the
; name alone. Keep BENCH in the root there.
.if MB_ROMFONT
.define SHELL_FILE "MB64"
.elseif MB_ULT_BUILTIN
.define SHELL_FILE "UBENCH"
.else
.define SHELL_FILE "BENCH"
.endif

; Minibench's mark in KEEP, so it knows a program it ran is coming back
; (common/launcher.inc).
SHELL_ID = 'M'
