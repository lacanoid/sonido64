; ===========================================================================
; reulist.inc - what xdos64 keeps in the REU, read only: the blocks of its
; EBR (docs/XDOS.md, The EBR): the REU's code (none: it is not a block),
; CACHE, FX, the shells (MB64, CLI), DRIVER0-DRIVER3 (the drivers kept,
; Device drivers) ..., for a list on the screen (KICK64's). Works without
; the core (the REU's last bank from det_reu, detect.inc).
;
;   RL_EBR = a page         ; before the include: where the EBR is read
;   lda last bank           ; (det_rlast)
;   jsr rl_read             ; carry clear: an EBR (version 3) read to
;                           ;  RL_EBR; carry set: none (nothing recorded)
;   ldx #0 ... 6            ; a block's entry
;   jsr rl_block            ; carry clear: block X is there: A its name's
;                           ;  length, rl_name (2 bytes) its name (in
;                           ;  RL_EBR), rl_pages its pages, rl_kind a
;                           ;  driver's DV_KIND (driver.inc) for DRIVERn,
;                           ;  else $FF; carry set: an empty entry
;
; Needs the REU's registers (detect.inc's names), driver.inc. No zero page.
; ===========================================================================

RL_B_TAB = 80                   ; the EBR's blocks: 7 of 24 bytes: a name
RL_E_LEN = 16                   ;  (16), its length, where it goes (start,
RL_E_PG  = 21                   ;  end), its first page in the REU (page,
RL_E_N   = 23                   ;  bank), how many pages

; rl_read: A = the REU's last bank: its last page (the EBR) to RL_EBR
rl_read:
        sta REU_BANK
        sta rl_bank
        lda #<RL_EBR
        sta REU_C64
        lda #>RL_EBR
        sta REU_C64+1
        lda #$FF
        ldx #0
        ldy #1
        jsr rl_dma
        ldx #4                  ; "XEBR", 3
:       lda RL_EBR,x
        cmp rl_sig,x
        bne :+
        dex
        bpl :-
        clc
        rts
:       sec
        rts

; rl_block: entry X (0-6) of the EBR's blocks
rl_block:
        lda rl_off,x
        tax
        lda RL_EBR+RL_E_LEN,x
        beq @no
        stx rl_e
        txa
        clc
        adc #<RL_EBR
        sta rl_name
        lda #>RL_EBR
        adc #0
        sta rl_name+1
        lda RL_EBR+RL_E_N,x
        sta rl_pages
        lda #$FF
        sta rl_kind
        lda RL_EBR+RL_E_LEN,x   ; "DRIVERn": its page's first byte
        cmp #7
        bne @r
        ldy #0
:       lda RL_EBR,x
        cmp rl_drv,y
        bne @r
        inx
        iny
        cpy #6
        bne :-
        ldx rl_e
        lda #<rl_kind
        sta REU_C64
        lda #>rl_kind
        sta REU_C64+1
        lda RL_EBR+RL_E_PG+1,x
        sta REU_BANK
        lda RL_EBR+RL_E_PG,x
        ldx #1
        ldy #0
        jsr rl_dma
        lda rl_bank             ; (the EBR's bank again, for the next)
        sta REU_BANK
@r:     ldx rl_e
        lda RL_EBR+RL_E_LEN,x
        clc
        rts
@no:    sec
        rts

; rl_dma: REU page A (bank: REU_BANK set), X/Y the length (low, high), to
; REU_C64
rl_dma: sta REU_ADDR+1
        stx REU_LEN
        sty REU_LEN+1
        lda #0
        sta REU_ADDR
        sta REU_ACR
        lda #$91                ; REU -> C64, now
        sta REU_CMD
        rts

rl_sig:   .byte "XEBR", 3
rl_drv:   .byte "DRIVER"
rl_off:   .byte RL_B_TAB, RL_B_TAB+24, RL_B_TAB+48, RL_B_TAB+72
          .byte RL_B_TAB+96, RL_B_TAB+120, RL_B_TAB+144
rl_bank:  .byte 0
rl_e:     .byte 0
rl_name:  .word 0
rl_pages: .byte 0
rl_kind:  .byte 0
