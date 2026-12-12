; caps.inc - the capability bytes in the nucleus's page (docs/SYS.md,
; Capabilities). xdos64 fills them at its start (the machine's quick
; tests, common/detect.inc); a clear bit in CAP_KNOWN means "not tested
; yet", not "no".

XD_VER    = $CFDB               ; xdos64's version: 4 characters, as it
                                ; shows it ("0.11")
CAP_REU   = $CFDF               ; the REU's last bank of 64 KB: its size is
                                ; (CAP_REU + 1) * 64 KB (with CM_REU)
CAP_KNOWN = $CFE0               ; which groups below are tested
CAP_MACH  = $CFE1               ; the machine
CAP_ULT   = $CFE2               ; the Ultimate's firmware
CAP_DRV   = $CFE3 - 8           ; CAP_DRV+8 ... +30: one byte a drive
CAP_TYPE  = $CFFA               ; the machine: CT_... bits, 0 a plain C64
                                ; (with CK_TYPE; common/machine.inc)

; CAP_KNOWN
CK_MACH   = $80
CK_ULT    = $40
CK_DRV    = $20
CK_TYPE   = $10

; CAP_TYPE: what the machine is, a bit each (several may be set: a C128
; with an Ultimate II); none: a plain C64. A C128 is CM_C128 in CAP_MACH,
; not here (its bit, $20, is kept clear, so INFO ORs the two)
CT_C65    = $01                 ; a MEGA65 or a C65, in C64 mode
CT_U64    = $02                 ; an Ultimate 64 (the machine)
CT_SX64   = $04                 ; an SX-64 (its KERNAL)
CT_ULTC   = $08                 ; an Ultimate cartridge (II, II+, II+L)
CT_TC64   = $10                 ; a Turbo Chameleon 64
CT_FAST   = $40                 ; the CPU faster than a C64's, when tested
                                ; (a U64's turbo, a SuperCPU, 2 MHz ...)
CT_MACHS  = CT_C65 | CT_U64 | CT_SX64   ; a machine, not a cartridge

; CAP_MACH (P N C R S V F U)
CM_PAL    = $80                 ; PAL (50 Hz)
CM_NTSC   = $40                 ; NTSC (60 Hz)
CM_C128   = $20                 ; a C128 in C64 mode
CM_REU    = $10                 ; a REU (its size: CAP_REU)
CM_SID2   = $08                 ; a second SID (not tested yet)
CM_VDC    = $04                 ; the VDC (not tested yet)
CM_JIFFY  = $02                 ; JiffyDOS in the KERNAL
CM_ULT    = $01                 ; an Ultimate's command interface
