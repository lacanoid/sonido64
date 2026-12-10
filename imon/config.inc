; ===========================================================================
; config.inc - imon's settings
; ===========================================================================

; The file imon is loaded again from when a program ends (on the drive
; it was started from): from the root on sd2iec and CMD drives, else
; IMON in the current directory.
.define SHELL_FILE "//:IMON"

; imon's mark in KEEP, so it knows a program it ran is coming back
; (common/launcher.inc).
SHELL_ID = 'U'
