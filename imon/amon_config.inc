; ===========================================================================
; amon_config.inc - amon's settings (imon built with AMON)
; ===========================================================================

; The file amon is loaded again from when a program ends (as imon's).
.define SHELL_FILE "//:AMON"

; amon's mark in KEEP (common/launcher.inc).
SHELL_ID = 'A'

; amon's program file, a resource file (docs/RESOURCES.md#program-files-app),
; read from the drive amon came from at each start; loaded at INFO_BUF,
; whatever its own load address. Its lines that start with a letter are
; the commands (the others: its title, where it is, its letters).
; Without it, the built-in set.
.define INFO_FILE "AMON.APP"
INFO_BUF = $2800

; "!" runs the previous command line again (docs/SHELL.md); the line is
; kept in amon's file, so in the REU with amon (rx_keep).
HIST = 1
