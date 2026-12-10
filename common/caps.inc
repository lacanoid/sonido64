; caps.inc - the capability bytes in the nucleus's page (docs/SYS.md,
; Capabilities). xdos64 fills them at its start (the machine's quick
; tests, common/detect.inc); a clear bit in CAP_KNOWN means "not tested
; yet", not "no".

XD_VER    = $CFDD               ; xdos64's version: two BCD bytes, the
                                ; major and the minor (0.04: $00 $04)
CAP_REU   = $CFDF               ; the REU's last bank of 64 KB: its size is
                                ; (CAP_REU + 1) * 64 KB (with CM_REU)
CAP_KNOWN = $CFE0               ; which groups below are tested
CAP_MACH  = $CFE1               ; the machine
CAP_ULT   = $CFE2               ; the Ultimate's firmware
CAP_DRV   = $CFE3 - 8           ; CAP_DRV+8 ... +30: one byte a drive

; CAP_KNOWN
CK_MACH   = $80
CK_ULT    = $40
CK_DRV    = $20

; CAP_MACH (P N C R S V F U)
CM_PAL    = $80                 ; PAL (50 Hz)
CM_NTSC   = $40                 ; NTSC (60 Hz)
CM_C128   = $20                 ; a C128 in C64 mode
CM_REU    = $10                 ; a REU (its size: CAP_REU)
CM_SID2   = $08                 ; a second SID (not tested yet)
CM_VDC    = $04                 ; the VDC (not tested yet)
CM_JIFFY  = $02                 ; JiffyDOS in the KERNAL
CM_ULT    = $01                 ; an Ultimate's command interface
