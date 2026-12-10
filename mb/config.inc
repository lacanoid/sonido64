; ===========================================================================
; config.inc - Minibench's settings: change them here and rebuild
; ===========================================================================

; Leaving Minibench for BASIC: 1 gives it a close box (top left), a QUIT
; button and the keys Q and C= + Q; 0 (the default) has none of them, so
; Minibench is the machine's shell. (RUN/STOP + RESTORE still gives BASIC,
; and so does RUN/STOP held while a program ends.)
MB_QUIT = 0

; The font: 0 (the default) Sonido64's chars14_mac; 1 the ROM's own
; (upper case and graphics), with PETSCII characters for the icons, the
; title stripes, the close box and the scroll arrows: the build mb64m,
; 2 KB smaller in memory (no font at $3800). make sets it for mb64m.
.ifndef MB_ROMFONT
MB_ROMFONT = 0
.endif

; Two clicks on a file within this many frames (50 a second) run it.
DCLICK = 25

; The file Minibench is loaded again from when a program ends (on the
; drive it was started from). "//:" is the root directory on sd2iec and
; CMD drives, wherever the browsing left the current one; a 1541 ignores
; it. Keep MB64 in the root there.
.if MB_ROMFONT
.define SHELL_FILE "//:MB64M"
.else
.define SHELL_FILE "//:MB64"
.endif

; Minibench's mark in KEEP, so it knows a program it ran is coming back
; (common/launcher.inc).
SHELL_ID = 'M'
