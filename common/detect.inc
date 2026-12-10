; detect.inc - the machine's quick tests: no printing, no drive commands.
; Shared by INFO (cmds/info.s), which reports them, and xdos64's start
; (xdos/xdos64.s), which keeps them as capabilities (common/caps.inc) and
; is dropped once the core is in place. The includer gives det_p: 2 bytes
; of zero page. Needs sys.inc (PALNTS) and caps.inc.

C128_CLK   = $D030              ; a C128's clock register: $FF on a C64
KERNAL_REV = $FF80              ; the KERNAL's revision byte
REU        = $DF00              ; REU: status, command, C64 address,
REU_CMD    = $DF01              ;  REU address and bank, length, the
REU_C64    = $DF02              ;  address control
REU_ADDR   = $DF04
REU_BANK   = $DF06
REU_LEN    = $DF07
REU_ACR    = $DF0A

; det_mach: A = the CAP_MACH bits these tests find: PAL or NTSC, C128,
; JiffyDOS, REU (det_rlast: its last bank). Not here: a second SID, the VDC
; (INFO tests them), an Ultimate (the library's detect).
det_mach:
        lda #CM_NTSC
        ldx PALNTS              ; (the KERNAL counted the raster lines)
        beq :+
        lda #CM_PAL
:       sta det_m
        lda C128_CLK
        cmp #$FF
        beq :+
        lda #CM_C128
        jsr @set
:       jsr det_jiffy
        bcs :+
        lda #CM_JIFFY
        jsr @set
:       lda #0
        sta det_rlast
        jsr det_reu
        bcs :+
        sta det_rlast
        lda #CM_REU
        jsr @set
:       lda det_m
        rts
@set:   ora det_m
        sta det_m
        rts

; det_jiffy: JiffyDOS in the KERNAL: "JIFFY" somewhere in $E000-$FFFF;
; carry clear and det_p where, or carry set
det_jiffy:
        lda #$00
        sta det_p
        lda #$E0
        sta det_p+1
@at:    ldy #0
:       lda (det_p),y
        cmp det_jname,y
        bne @next
        iny
        cpy #5
        bne :-
        clc
        rts
@next:  inc det_p
        bne @at
        inc det_p+1
        bne @at
        sec
        rts

; det_reu: a REU: there when its address registers keep what is written;
; its size by writing each bank's number to its first byte, from 255 down
; to 0 (a smaller REU repeats its banks), then reading them up from 0
; while each has its own. The bytes are read first and put back, so what
; the REU holds stays. Carry clear and A = the last bank (size = A+1 times
; 64 KB), or carry set: none.
det_reu:
        lda #$55
        sta REU_C64
        lda #$AA
        sta REU_C64+1
        lda REU_C64
        cmp #$55
        bne @none
        lda REU_C64+1
        cmp #$AA
        beq :+
@none:  sec
        rts
:       ldx #8                  ; keep the bytes
@sv:    lda #$91                ; REU -> C64
        jsr det_dma
        lda det_b
        sta det_save,x
        dex
        bpl @sv
        ldx #8                  ; the banks 255 127 ... 1 0
@w:     lda det_banks,x
        sta det_b
        lda #$90                ; C64 -> REU
        jsr det_dma
        dex
        bpl @w
        ldx #0
@rd:    lda #$FF
        sta det_b
        lda #$91
        jsr det_dma
        lda det_b
        cmp det_banks,x
        bne @end
        inx
        cpx #9
        bne @rd
@end:   stx det_n               ; how many were their own
        ldx #8                  ; the bytes back (the real banks last)
@rs:    lda det_save,x
        sta det_b
        lda #$90
        jsr det_dma
        dex
        bpl @rs
        ldx det_n
        dex
        bmi @none
        lda det_banks,x
        clc
        rts

; det_dma: A = the command: one byte, det_b <-> the REU's bank det_banks,x
; at 0 (keeps X)
det_dma:
        ldy #<det_b
        sty REU_C64
        ldy #>det_b
        sty REU_C64+1
        ldy #0
        sty REU_ADDR
        sty REU_ADDR+1
        sty REU_LEN+1
        sty REU_ACR
        ldy det_banks,x
        sty REU_BANK
        ldy #1
        sty REU_LEN
        sta REU_CMD             ; (runs now)
        rts

det_banks: .byte 0, 1, 3, 7, 15, 31, 63, 127, 255
det_jname: .byte $4A, $49, $46, $46, $59        ; "JIFFY" (PETSCII)
det_save:  .res 9
det_b:     .res 1
det_n:     .res 1
det_m:     .res 1
det_rlast: .res 1
