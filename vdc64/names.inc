; names.inc - what the editor calls by other names than common/sys.inc
; (docs/ROM.md), and the VIC's registers
SCREEN  = KSCREEN               ; the KERNAL's jump (its RAM is patched)
IBASIN  = $0324                 ; CHRIN's vector
T1      = $9E                   ; the tape's: two bytes free otherwise
INDX    = $C8                   ; the end of the line read by INPUT
LSXP    = $C9                   ; the cursor's row where INPUT began,
LSTP    = $CA                   ;  its column
BLNCT   = $CD                   ; the cursor's blink: the count
CRSW    = $D0                   ; input from the screen or the keys
DATA    = $D7                   ; the character being printed

VICSCN  = $0400                 ; the screen
SCROLY  = $D011
RASTER  = $D012
VICIRQ  = $D019
IRQMASK = $D01A
EXTCOL  = $D020                 ; border
BGCOL0  = $D021                 ; background
