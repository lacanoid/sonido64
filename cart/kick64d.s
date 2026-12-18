; ===========================================================================
; kick64d - KICK64's second bank (Magic Desk bank 1), development builds
; only (make DEV=1; docs/XDOS.md, The crash dump): the crash dump taken
; before the KERNAL's reset work, while everything is still there.
;
; KICK64's cold (bank 0, cart/kick64.s) does SEI, LDX #$FF, TXS, CLD and at
; KD_IN switches to this bank: the next instruction is this bank's, at
; KD_IN+5 (JMP kd_main). Back at KD_IN+8: bank 0 again, whose code goes on
; at KD_IN+13. Nothing written before the 64 KB are in the REU but the
; stack's $01FE-$01FF (the KERNAL's reset wrote them already: JSR $FD02,
; the cartridge test) and the 48 bytes at STACK (KEEP's first 32 too),
; first put in the crash record's page (its bytes $D0-$FF: xdos64 uses
; 79) and back after.
;
; Taken when xdos64 was here (its "XU", rxc_ok), the REU answers, the crash
; record says a program is running, a bank is free (cd_bank) and its
; header is not this record's already (one dump a crash: taken or saved):
; 1. $D000-$DDFF (VIC, SID, colour RAM, CIAs; the reset line has reset the
;    CIAs and the SID) to bank B+1, pages 1-14;
; 2. the 64 KB to bank B in four DMAs, started from a routine at STACK with
;    the ROMs and this cartridge out ($34: RAM everywhere; each DMA armed
;    to start at a write to $FF00);
; 3. STACK's 48 bytes put back, also in the dump; the header (CDH_) to
;    B+1's page 0. KICK64 then boots RUN64, which saves it.
; ===========================================================================

        .include "sys.inc"
ULT_XDOS = 0                    ; (ultapi.inc: only the core's names)
        .include "ultapi.inc"

MD_BANK  = $DE00                ; Magic Desk: the bank
VIC      = $D000                ; the I/O: the VIC first
ROM1     = $8000                ; this bank (cart/kick64d.cfg)
HDR      = BUF                  ; the header made here (the dump taken)
KD_SCR   = 48                   ; STACK's bytes put aside (KEEP's first
KD_AT2   = $100 - KD_SCR        ;  32 too), at the record's page's end

        .segment "CODE"
KD_AT    = $802F                ; (crashdump.inc's KD_IN, asserted)
        .res KD_AT + 5 - ROM1, $FF   ; (the segment starts at ROM1)
        jmp kd_main             ; (KD_IN+5: from bank 0)
kd_back: lda #0                 ; (KD_IN+8: back to bank 0, at KD_IN+13)
        sta MD_BANK
        .include "crashdump.inc"
        .assert KD_AT = KD_IN, error, "kick64d: KD_IN"
        .assert kd_back = KD_IN + 8, error, "kick64d: kd_back"

kd_main:
        jsr cd_ok               ; xdos64 and an REU
        bcs kd_no
        ldx #T_SAVE             ; STACK's bytes to the record's page
        jsr cd_dma
        jmp kd_go
kd_put: ldx #T_BACK             ; not taken: STACK's bytes back
        jsr cd_dma
kd_no:  jmp kd_back
kd_go:
        ldx #T_REC              ; the record's first 9 there
        jsr cd_dma
        lda STACK
        cmp #'C'
        bne kd_put
        lda STACK+1
        cmp #'R'
        bne kd_put
        lda STACK+CR_STATE
        cmp #CRS_RUN
        bne kd_put
        jsr cd_bank             ; Y: B
        bcs kd_put
        lda #'D'                ; "DM", 0 and the record's id: the header's?
        sta STACK
        lda #'M'
        sta STACK+1
        lda #0
        sta STACK+2
        lda REU                 ; (the status read: cleared)
        ldx #T_VER
        jsr cd_dma
        lda REU
        and #REU_FAULT
        beq kd_put              ; the same: this crash's, taken already
        ldx #T_IO               ; 1. the I/O
        jsr cd_dma
        ldx #kd_rn-1            ; 2. the routine to STACK
:       lda kd_ram,x
        sta STACK,x
        dex
        bpl :-
        ldx #T_ALL              ; (armed: starts at the write to $FF00)
        jsr cd_dma
        lda #$37                ; the CPU port: after a reset all inputs,
        sta R6510               ;  its outputs first (else 0: no cartridge,
        lda #$2F                ;  as IOINIT does)
        sta D6510
        jsr STACK
        ldx #T_BACK             ; 3. STACK's bytes back
        jsr cd_dma
        ldx #T_P1               ;  and into the dump
        jsr cd_dma
        ldx #T_HREC             ; the header: the record's first 9,
        jsr cd_dma
        ldx #kd_hn-1            ;  "DM", 0, then ours
:       lda kd_h,x
        sta HDR+CDH_STATE,x
        dex
        bpl :-
        lda #'D'
        sta HDR
        lda #'M'
        sta HDR+1
        lda #0
        sta HDR+2
        ldx #T_HDR
        jsr cd_dma
        jmp kd_back

; the routine at STACK: the ROMs and the cartridge out, the DMA, back in
; in four DMAs of 16 KB (VICE, with a cartridge, took seconds to a minute
; for one of 32 KB or more: a DMA longer than a frame); each armed again
; with the I/O in, its address registers going on from the last
kd_ram: ldx #4
@l:     lda #0
        sta REU_LEN
        lda #$40
        sta REU_LEN+1
        lda #$80                ; (stash, at the write to $FF00)
        sta REU_CMD
        lda #$34
        sta R6510
        lda REU_FF00
        sta REU_FF00            ; (the same byte: the DMA starts after it)
        lda #$37
        sta R6510
        dex
        bne @l
        rts
kd_rn = * - kd_ram
        .assert kd_rn <= KD_SCR, error, "kick64d: kd_ram past STACK's KD_SCR"

; the header's own bytes (from CDH_STATE): taken, by KICK64, the I/O,
; the bytes it wrote: $01FE-$01FF
kd_h:   .byte CDS_TAKEN, CDW_KICK, CDF_IO
        .word STACK+$FE, STACK+$FF
kd_hn = * - kd_h
        .assert CDH_STATE + kd_hn = CDH_N, error, "kick64d: the header"

; the transfers (cd_dma): C64, REU byte, page, bank, length, command
.macro tr c64, rb, rp, bank, len, cmd
        .word c64
        .byte rb, rp, bank
        .word len
        .byte cmd
.endmacro
cd_t:
T_SAVE = * - cd_t
        tr STACK, KD_AT2, 0, CD_REC, KD_SCR, $90
T_REC  = * - cd_t
        tr STACK, 0, 0, CD_REC, 9, $91
T_VER  = * - cd_t
        tr STACK, 0, 0, 1, 9, $93
T_IO   = * - cd_t
        tr VIC, 0, 1, 1, CD_IOPG*256, $90
T_ALL  = * - cd_t
        tr 0, 0, 0, 0, $4000, 0     ; (the command: kd_ram's)
T_BACK = * - cd_t
        tr STACK, KD_AT2, 0, CD_REC, KD_SCR, $91
T_P1   = * - cd_t
        tr STACK, 0, 1, 0, KD_SCR, $90
T_HREC = * - cd_t
        tr HDR, 0, 0, CD_REC, 9, $91
T_HDR  = * - cd_t
        tr HDR, 0, 0, 1, CDH_N, $90
