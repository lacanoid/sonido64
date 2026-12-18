; ucidefs.inc - the Ultimate command interface's registers and constants
; (common/uci.inc; for programs using xdos64's library, common/ultapi.inc)

.ifndef UCI_DEFS
UCI_DEFS = 1

UCI_IEC_ID = $DF1B                ; read: the software IEC drive's number
UCI_CTRL   = $DF1C
UCI_STATUS = $DF1C
UCI_CMD    = $DF1D
UCI_ID     = $DF1D
UCI_DATA   = $DF1E
UCI_STAT   = $DF1F
UCI_CTRL1  = $D011                ; (uci_wait: bit 7, the raster line's bit 8)
UCI_TURBO  = $D031                ; (uci_detect: the U64's turbo register)

UCI_IDENT      = $C9
UCI_PUSH       = $01
UCI_ACCEPT     = $02
UCI_ABORT      = $04
UCI_CLR_ERR    = $08
UCI_STATE      = $30
UCI_BUSY       = $10
UCI_DATA_AV    = $80
UCI_STAT_AV    = $40

.ifndef UCI_BUF
UCI_BUF = 128                   ; response bytes kept (the rest is read and
                                ; dropped); a program may set more, up to
.endif                          ; 255 (NETWORK: a socket's 250 bytes)

UCI_ST = 30                     ; status text kept

; machine kinds (uci_kind)
MK_C64  = 0                     ; no command interface
MK_U64  = 1                     ; Ultimate 64, 64 Elite, 64-II
MK_U2   = 2                     ; 1541 Ultimate II, II+, II+L
MK_ULT  = 3                     ; an Ultimate that did not say which

.endif
