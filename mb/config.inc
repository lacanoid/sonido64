; ===========================================================================
; config.inc - Minibench's settings: change them here and rebuild
; ===========================================================================

; Leaving Minibench for BASIC: 1 gives it a close box (top left), a QUIT
; button and the keys Q and C= + Q; 0 (the default) has none of them, so
; Minibench is the machine's shell. (RUN/STOP + RESTORE still gives BASIC,
; and so does RUN/STOP held while a program ends.)
MB_QUIT = 0

; Two clicks on a file within this many frames (50 a second) run it.
DCLICK = 25

; The file Minibench is loaded again from when a program ends (on the
; drive it was started from).
.define MB_FILE "MB64"
