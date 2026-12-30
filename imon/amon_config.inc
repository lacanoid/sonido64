; ===========================================================================
; amon_config.inc - CLI's settings (imon built with CLI)
; ===========================================================================

; The file CLI is loaded again from when a program ends (as imon's).
.ifdef C128
.define SHELL_FILE "CLI128"
.else
.define SHELL_FILE "CLI"
.endif

; CLI's mark in KEEP (common/launcher.inc).
SHELL_ID = 'A'

; CLI's program file, a resource file (docs/RESOURCES.md#program-files-app),
; read from the drive CLI came from at each start; loaded at INFO_BUF,
; whatever its own load address. Its lines that start with a letter are
; the commands (the others: its title, where it is, its letters).
; Without it, the built-in set.
.define INFO_FILE "CLI.APP"
.ifdef C128
INFO_BUF = $3A00                ; (CLI128: after its BSS, c128/cli.cfg)
.else
INFO_BUF = $2F00
.endif

; "!" runs the previous command line again (docs/SHELL.md); the line is
; kept in CLI's file, so in the REU with CLI (rx_keep).
HIST = 1

; Batch files (docs/COMMANDS.md, Batch files): CLI only, not CLI128. A
; NAME.BAT is loaded whole at BAT_BUF (after CLI.APP), the line run last
; kept outside CLI (bst: in CLI's copy in the REU, and at MEM_BATKEEP)
.ifndef C128
BATCH = 1
BAT_BUF = $4000                 ; (CLI.APP 4.5 KB: ALIAS, cmds/alias.s)
.endif
