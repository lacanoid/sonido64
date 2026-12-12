; machine.inc - what the machine is: CAP_TYPE's CT_... bits (common/caps.inc;
; docs/SYS.md, The machine type), and whether it is a C128. Shared by INFO,
; which prints their names, and xdos64's start, which keeps them. Needs
; detect.inc (C128_CLK, KERNAL_REV) and ucidefs.inc (MK_...).
;
; The tests, each harmless where it does not apply, in this order:
; - the CPU: $1A is a NOP on the 6510 and 8502, INC A on the 65C02,
;   65CE02, 45GS02 and 65816 (as cc65's detect_c65 and detect_c128). Only
;   on those is the VIC-III knocked ($A5, $96 to $D02F, the KEY register;
;   on a C128 that register drives the extra keyboard lines, and it is
;   never written there): $D040 is then a register of its own, not the
;   mirror of $D000 it is on a VIC-II. CT_C65: a MEGA65 (or a C65) in C64
;   mode, and no more tests but the speed. The KEY register is locked
;   again with 0.
; - CT_U64: the command interface said so (X, uci_detect's kind); another
;   Ultimate's answer: CT_ULTC, a cartridge.
; - CM_C128: the VIC-IIe's clock register $D030 is not $FF, and not a U64
;   (a U64 with Turbo Control "TurboEnable Bit" has a $D030 too).
; - CT_TC64: $2A written to $D0FE reads back as something else than $FF
;   (the Chameleon's programming manual; the old value is put back).
;   $D0FE is otherwise a VIC-II mirror of $D03E, an unused register.
; - CT_SX64: the KERNAL's revision byte is $43.
; - CT_FAST: the CPU runs faster than a C64's now (det_speed).
; Not told: VICE (no identification in VICE 3.8), THEC64, a U64 whose
; command interface is off (a C64, or a C128 with the TurboEnable bit).

MT_KEY   = $D02F                ; VIC-III/IV: the KEY register
MT_S0X   = $D000                ; VIC-II: sprite 0's X
MT_V3    = $D040                ; VIC-III: a register; VIC-II: $D000 again
MT_TCCFG = $D0FE                ; Turbo Chameleon 64: the configuration
MT_CTRL1 = $D011                ; VIC-II: bit 7 the raster line's bit 8

; det_type: X = the Ultimate's kind (MK_...; MK_C64 when none); A = the
; CT_... bits, Y = CM_C128 or 0
det_type:
        lda #0
        sta det_t
        tay
        .byte $1A               ; NOP (6510), INC A (65C02 and later)
        beq @nmos
        lda #$A5                ; the VIC-III's knock
        sta MT_KEY
        lda #$96
        sta MT_KEY
        inc MT_S0X
        lda MT_V3
        cmp MT_S0X              ; (Z set: a mirror, a VIC-II)
        php
        dec MT_S0X
        lda #0                  ; locked again
        sta MT_KEY
        plp
        beq @nmos               ; (another CPU, a VIC-II: a SuperCPU ...)
        lda #CT_C65
        bne @speed
@nmos:  lda #CT_U64
        cpx #MK_U64
        beq @ult
        lda C128_CLK
        cmp #$FF
        beq :+
        ldy #CM_C128
:       lda #CT_ULTC
        cpx #MK_C64
        beq @tc
@ult:   jsr @or
@tc:    ldx MT_TCCFG            ; the Chameleon's knock, the old value back
        lda #$2A
        sta MT_TCCFG
        lda MT_TCCFG
        stx MT_TCCFG
        cmp #$FF
        beq :+
        lda #CT_TC64
        jsr @or
:       lda KERNAL_REV
        cmp #$43
        bne @sp
        lda #CT_SX64
@speed: jsr @or
@sp:    jsr det_speed
        bcc :+
        lda #CT_FAST
        jsr @or
:       lda det_t
        rts
@or:    ora det_t
        sta det_t
        rts

; det_speed: carry set when the CPU runs clearly faster than 1 MHz: the
; loops of 102 cycles (at 1 MHz) done in one frame, from line 0 to line 0
; again (by the raster's bit 8: lines 256 and up, too many to be missed
; by a loop longer than a line): about 190 on a PAL C64, 165 on NTSC
; (less with the badlines), so 256 or more is fast (1.3 times a PAL C64,
; 1.5 times an NTSC one). Mostly the CPU's own work: the VIC is read once
; a loop (an Ultimate 64 in turbo reads its chips at 1 MHz). The speed
; now: a U64's can be switched later.
det_speed:
        tya                     ; (keeps Y)
        pha
        php
        sei
        lda #0
        sta det_c
        sta det_c+1
:       bit MT_CTRL1            ; lines 256 and up ...
        bpl :-
:       bit MT_CTRL1            ; ... line 0: the frame starts
        bmi :-
        ldy #0                  ; (Y bit 7: lines 256 and up passed)
@l:     ldx #17                 ; (84 cycles)
:       dex
        bne :-
        inc det_c
        bne :+
        inc det_c+1
:       tya                     ; bit 7: line 256 and up, flipped once
        eor MT_CTRL1            ; they began
        bpl @l
        tya
        eor #$80
        tay
        bmi @l                  ; (then until line 0)
        plp
        pla
        tay
        lda det_c+1             ; 256 or more
        cmp #1
        rts

det_t:  .res 1
det_c:  .res 2
