; ===========================================================================
; config.inc - umon64's settings
; ===========================================================================

; The file umon64 is loaded again from when a program ends (on the drive
; it was started from): from the root on sd2iec and CMD drives, else
; UMON64 in the current directory.
.define SHELL_FILE "//:UMON64"

; umon64's mark in KEEP, so it knows a program it ran is coming back
; (common/launcher.inc).
SHELL_ID = 'U'
