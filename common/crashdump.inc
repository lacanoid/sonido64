; ===========================================================================
; crashdump.inc - the crash dump, development builds only (make DEV=1;
; docs/XDOS.md, The crash dump): what RUN64 (cmds/run64.s) and KICK64's
; second bank (cart/kick64d.s) share. Taken when xdos64's crash record
; (common/ultapi.inc CR_) says a program is still running: the 64 KB
; into an REU bank of no partition's, saved by RUN64 as DUMP-REL-NNN;
; also by xdos64's development build at RESTORE (CDW_NMI).
;
; The REU: the dump's bank B (cd_bank) holds the C64's 64 KB; bank B+1's
; page 0 the dump's header (CDH_), its pages 1-14 the I/O ($D000-$DDFF:
; VIC, SID, colour RAM, CIAs) when KICK64 took it.
;
; cd_bank  Y = B: the lowest bank with B+1 below XDOS's partition's
;          (rxc_pg+1) and B, B+1 in no partition (rx_tab in the exchange
;          area, as xdos64 left it); carry set: none (an REU of 128 KB, or
;          the partitions everywhere). A, X, Y only: no RAM written.
; cd_dma   one transfer: X an entry (8 bytes) of the includer's cd_t: the
;          C64's address (2), the REU's byte in the page, the page, the
;          bank (CD_REC: the crash record's page, rxc_pg + RX_CR; else
;          added to Y, B), the length (2), the command. Y kept.
;
; Needs sys.inc, ultapi.inc, detect.inc's REU names (or its own) and the
; includer's cd_t.
; ===========================================================================

KD_IN      = $802F              ; KICK64: where cold goes to bank 1 (its
                                ;  5th byte; asserted in cart/kick64.s)
.ifndef CD_NAMES                ; (KICK64's bank 0: that name only)

.ifndef REU_CMD
REU        = $DF00              ; (as detect.inc names them)
REU_CMD    = $DF01
REU_C64    = $DF02
REU_ADDR   = $DF04
REU_BANK   = $DF06
REU_LEN    = $DF07
REU_ACR    = $DF0A
.endif
REU_FF00   = $FF00              ; a write here starts a DMA armed without
                                ;  bit 4 (the ROMs may be out meanwhile)
REU_FAULT  = $20                ; the status after a verify: not the same
CD_REC     = $FF                ; (cd_t's bank: the crash record's page)

; the header: bank B+1, page 0 (16 bytes; the file's $80-$8F)
CDH_MARK   = 0                  ; "DM", 0, then the record's bytes 3-8 (how,
CDH_ID     = 3                  ;  the starts counted, the time): whose dump
CDH_STATE  = 9                  ; CDS_TAKEN, CDS_SAVED
CDH_HOW    = 10                 ; CDW_KICK, CDW_RUN
CDH_FLAGS  = 11                 ; CDF_IO: the I/O pages taken
CDH_LOST   = 12                 ; the taker's own bytes: the first, the last
CDH_N      = 16
CDS_TAKEN  = 'P'                ; to be saved
CDS_SAVED  = 'S'                ; saved: the REU's copy free again
CDW_KICK   = 'K'                ; by KICK64, before the KERNAL's reset work
CDW_RUN    = 'R'                ; by RUN64, after it and RUN64's load
CDW_NMI    = 'N'                ; by xdos64 at RESTORE (xdos/xdos64.s, DEV):
                                ;  CDH_LOST's first byte the CPU port, then
                                ;  Y X A, the BRK's P PCL PCH (7 bytes), then
                                ;  the NMI's P PCL PCH; the I/O to $DBFF only
CDF_IO     = 1
CD_IOPG    = 14                 ; the I/O's pages ($D000-$DDFF)

; cd_bank: the dump's bank in Y (carry clear), or carry set
cd_bank:
        ldy #0
@try:   tya                     ; B+1 below XDOS's bank
        clc
        adc #1
        cmp rxc_pg+1
        bcs @r
        ldx #48                 ; each partition: none in B or B+1
@p:     lda rx_tab,x
        beq @next               ; (no name: none)
        tya
        clc
        adc #1
        cmp rx_tab+13,x         ; its first bank > B+1: clear of it
        bcc @next
        tya
        cmp rx_tab+15,x         ; its last bank < B: clear of it
        beq @hit
        bcs @next
@hit:   iny
        bne @try
@next:  txa
        sec
        sbc #16
        tax
        bcs @p
        clc
@r:     rts

; cd_dma: the transfer cd_t+X (Y: B)
cd_dma: lda cd_t,x
        sta REU_C64
        lda cd_t+1,x
        sta REU_C64+1
        lda cd_t+2,x
        sta REU_ADDR
        lda cd_t+5,x
        sta REU_LEN
        lda cd_t+6,x
        sta REU_LEN+1
        lda #0
        sta REU_ACR
        lda cd_t+4,x
        cmp #CD_REC
        bne :+
        lda rxc_pg+1            ; the record's page
        sta REU_BANK
        lda rxc_pg
        clc
        adc #RX_CR
        bcc @p                  ; (always: in one bank)
:       tya                     ; B + the entry's
        clc
        adc cd_t+4,x
        sta REU_BANK
        lda cd_t+3,x
@p:     sta REU_ADDR+1
        lda cd_t+7,x
        sta REU_CMD
        rts

; cd_ok: carry clear when an xdos64 with its REU's code was here (the
; stub's "XU", rxc_ok 1) and an REU answers (its C64 address register)
cd_ok:  lda XSIG
        cmp #'X'
        bne @no
        lda XSIG+1
        cmp #'U'
        bne @no
        lda rxc_ok
        cmp #1
        bne @no
        lda #$5A
        sta REU_C64
        cmp REU_C64
        bne @no
        lda #$A5
        sta REU_C64
        cmp REU_C64
        bne @no
        clc
        rts
@no:    sec
        rts
.endif
