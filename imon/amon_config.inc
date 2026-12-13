; ===========================================================================
; amon_config.inc - CLI's settings (imon built with CLI)
; ===========================================================================

; The file CLI is loaded again from when a program ends (as imon's).
.define SHELL_FILE "CLI"

; CLI's mark in KEEP (common/launcher.inc).
SHELL_ID = 'A'

; CLI's program file, a resource file (docs/RESOURCES.md#program-files-app),
; read from the drive CLI came from at each start; loaded at INFO_BUF,
; whatever its own load address. Its lines that start with a letter are
; the commands (the others: its title, where it is, its letters).
; Without it, the built-in set.
.define INFO_FILE "CLI.APP"
INFO_BUF = $2800

; "!" runs the previous command line again (docs/SHELL.md); the line is
; kept in CLI's file, so in the REU with CLI (rx_keep).
HIST = 1
