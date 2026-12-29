; ===========================================================================
; boot.inc - what the boot block's three sources share (boot/README.md)
; ===========================================================================

        .import __CARTHDR_LOAD__, __CARTHDR_RUN__, __CARTHDR_SIZE__
        .import __AUTOSTART64_LOAD__, __AUTOSTART64_RUN__, __AUTOSTART64_SIZE__
        .import __VICGO64_LOAD__, __VICGO64_SIZE__

; the C64 half waits in the screen's memory ($0400-$07FF), which lasts
; through the C64's reset: from row 18 the copier (VICGO64), then the
; cartridge header (VICCRTB; once swapped, what was at $8000), then the
; code for the tape buffer (VICAS64)
VICGO64  = $0400 + 40*18
VICCRTB  = VICGO64 + __VICGO64_SIZE__
VICAS64  = VICCRTB + __CARTHDR_SIZE__

C64DEST  = $0801                ; where a C64's BASIC program is
