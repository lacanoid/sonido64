; ===========================================================================
; curdrv.inc - the drive a command works on (docs/SHELL.md, The current
; drive): CLI's current one (its prompt's) when CLI ran the program, since
; CLI may have found it on another (C:, *:NAME); else the drive the
; program came from (8 if lower). cur_drive: A = it; X lost. From BASIC
; (BUF a token) KEEP may be an old shell's: not looked at.
; ===========================================================================

        .include "keep.inc"

.macro cur_drive
        .local @ok, @lo
        lda FA
        bit BUF
        bmi @lo
        ldx k_sig
        cpx #'S'
        bne @lo
        ldx k_id
        cpx #'A'
        bne @lo
        lda k_state
@lo:    cmp #8
        bcs @ok
        lda #8
@ok:
.endmacro
