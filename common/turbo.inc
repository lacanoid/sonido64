; ===========================================================================
; turbo.inc - the Ultimate 64's turbo (docs/SYS.md, Turbo; Minibench's
; TURBO, docs/MINIBENCH.md): its register $D031, 0 the C64's 1 MHz, 15
; full speed (48 MHz), on when *Turbo Control: U64 Turbo Registers* is
; set in its menu. The register does not read back: the speed is measured
; (turbo_now, as Minibench's: the loops one raster line takes).
;
;   tb_find    an Ultimate's command interface there ($DF1D says so), and
;              the speed can be switched (15 written: measured fast): carry
;              set, A the speed found (0 or 15; put back); else carry
;              clear, A = 0 and nothing written (a plain C64, VICE, a U64
;              with its turbo registers off or its command interface off)
;   turbo_now  A = 15 when the CPU runs faster than 1 MHz now, else 0
;   TB_REG     the register: sta TB_REG with 0 or 15
; X is changed. About 60 bytes. (Minibench has its own copy, mb/mb64.s.)
; ===========================================================================

TB_REG    = $D031               ; the U64's speed: 0 1 MHz ... 15 48 MHz
TB_RASTER = $D012
TB_UCI_ID = $DF1D               ; the command interface's identity (ucidefs.inc)

tb_find:
        lda TB_UCI_ID
        cmp #$C9                ; (UCI_IDENT)
        bne @no
        jsr turbo_now
        cmp #15                 ; fast now: it can be switched
        beq @r
        lda #15                 ; else tried: fast with 15?
        sta TB_REG
        jsr turbo_now
        ldx #0
        stx TB_REG
        cmp #15                 ; (carry: fast)
        txa
        rts
@no:    lda #0
        clc
@r:     rts

turbo_now:
        php
        sei
        lda TB_RASTER           ; the start of a line
:       cmp TB_RASTER
        beq :-
        lda TB_RASTER
        ldx #0
:       inx
        beq @fast
        cmp TB_RASTER
        beq :-
        cpx #16                 ; (1 MHz: about 5 loops, 11 cycles each)
        bcs @fast
        plp
        lda #0
        rts
@fast:  plp
        lda #15
        rts
