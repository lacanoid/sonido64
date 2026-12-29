; ===========================================================================
; turbo.inc - the Ultimate 64's turbo (docs/SYS.md, Turbo; Minibench's
; TURBO, docs/MINIBENCH.md): its register $D031, 0 the C64's 1 MHz, 15
; full speed (48 MHz, an Elite-II 64). Its menu's *Turbo Control* decides (the firmware's
; u64_config.cc, the docs' Turbo mode settings): Off and Manual, the
; registers do nothing ($D031 and $D030 read $FF); U64 Turbo Registers,
; $D031 sets the speed; TurboEnable Bit, $D031 too, but only while $D030's
; bit 0 is 1 (0 there: 1 MHz). The speed is measured (turbo_now: the loops
; one raster line takes), so old firmware, where $D031 does not read back,
; works the same.
;
;   tb_find    an Ultimate's command interface there ($DF1D says so), and
;              the speed can be switched (15 written, or 0 when fast now:
;              measured): carry set, A the speed found (0 or 15; put back),
;              X = 0. With $D031 there but slow, $D030's bit 0 set first
;              (the TurboEnable bit's mode; only where $D031 reads back: a
;              C128's $D030 is its 2 MHz bit). Else carry clear, A the
;              speed now (0 or 15), X = 1 when xdos64 says this is a U64
;              (CAP_TYPE): its turbo registers are off in its menu
;              (TB_MSG says so); X = 0 otherwise (a plain C64, VICE, a
;              cartridge, a U64 with its command interface off)
;   turbo_now  A = 15 when the CPU runs faster than 1 MHz now, else 0
;   TB_REG     the register: sta TB_REG with 0 or 15
; Y is kept. About 110 bytes.
; ===========================================================================

TB_REG    = $D031               ; the U64's speed: 0 1 MHz ... 15 full
TB_EN     = $D030               ; the TurboEnable bit (bit 0)
TB_RASTER = $D012
TB_UCI_ID = $DF1D               ; the command interface's identity (ucidefs.inc)
TB_XSIG   = $CDFE               ; xdos64's stub's "XU" (ultapi.inc's XSIG)
TB_KNOWN  = $CFE0               ; CAP_KNOWN, CK_TYPE (caps.inc)
TB_TYPE   = $CFFA               ; CAP_TYPE, CT_U64

; TB_MSG: what the status line says when the turbo is not to be had
.define TB_MSG "ENABLE TURBO REGISTERS IN THE U64 MENU"

tb_find:
        lda TB_UCI_ID
        cmp #$C9                ; (UCI_IDENT)
        bne @none
        jsr turbo_now
        bne @fast
        lda #15                 ; slow: fast with 15?
        jsr tb_try
        bne @sw
        lda TB_REG              ; not: its register there (it reads back)?
        cmp #$FF
        beq @off
        lda #1                  ; then the TurboEnable bit's mode: on
        sta TB_EN
        jsr turbo_now
        beq @off
@sw:    lda #0                  ; it switches: slow again, as found
        sta TB_REG
        tax
        sec
        rts
@fast:  lda #0                  ; fast now: slow with 0?
        jsr tb_try
        bne @off15              ; (no: Manual, the menu's speed)
        lda #15                 ; it switches: fast again, as found
        sta TB_REG
        ldx #0
        sec
        rts
@off15: lda #15
        .byte $2C
@off:   lda #0                  ; (slow as found: not left at 15, NETSPEED 0.01)
        sta TB_REG
        pha
        ldx #0                  ; a U64, xdos64 says?
        lda TB_XSIG
        cmp #'X'
        bne @r
        lda TB_XSIG+1
        cmp #'U'
        bne @r
        lda TB_KNOWN
        and #$10                ; (CK_TYPE)
        beq @r
        lda TB_TYPE
        and #$02                ; (CT_U64)
        beq @r
        inx
@r:     pla
        clc
        rts
@none:  lda #0
        tax
        clc
        rts

; tb_try: A to the register, then the speed now (Z clear: fast)
tb_try: sta TB_REG
turbo_now:
        php
        sei
        ldx #4                  ; the start of a line, the fourth: a new
@l:     lda TB_RASTER           ;  speed takes a line or two to come
:       cmp TB_RASTER
        beq :-
        dex
        bne @l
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
