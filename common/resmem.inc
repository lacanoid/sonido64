; ===========================================================================
; resmem.inc - what is resident now (docs/SYS.md, Memory taken): RES_MEM
; in the nucleus, a bit for each named area (docs/MEMORY.md) that a
; resident part holds. xdos64 sets it at its start (CK_MEM in CAP_KNOWN:
; it is there); a part that comes or goes sets or clears its own bits.
; The # letters of a program are the same areas: xdos64 compares the two
; when a shell starts one.
; ===========================================================================

RES_MEM   = $CFD9               ; (before XD_BLD)

RM_EDITOR = $01                 ; E  $C000-$CBFF: its part steps aside for a
                                ;    program with E, with what it has under I
RM_KEEP   = $02                 ; K  $0110-$013E
RM_CORE   = $04                 ; C  $CC00-$CEFF, and $DD00-$DFFF under the
                                ;    I/O (the clipboard, CLI's batch)
RM_NUC    = $08                 ; N  $CF00-$CFFF
RM_LAUNCH = $10                 ; L  $0334-$03FB
RM_IO     = $20                 ; I  $D000-$DCFF, the RAM under the I/O
RM_BASIC  = $40                 ; B  $A000-$BFFF, under BASIC's ROM
RM_KERNAL = $80                 ; H  $E000-$FFFF, under the KERNAL's

; res_there: Z set when the nucleus is there and keeps RES_MEM (A lost)
.macro res_there
        lda NUC_XD
        eor #'X'
        bne *+16                ; (no labels: a caller's @ ones go on)
        lda NUC_XD+1
        eor #'D'
        bne *+9
        lda CAP_KNOWN
        and #CK_MEM
        eor #CK_MEM
.endmacro
NUC_XD    = MEM_NUCLEUS         ; "XD"
