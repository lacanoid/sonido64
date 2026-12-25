; ===========================================================================
; run64dev.inc - RUN64's development build (make DEV=1): the crash dump
; (docs/XDOS.md, The crash dump; common/crashdump.inc). Only in DEV builds.
;
; dv_take  first thing: xdos64 was here, the crash record says running,
;          a bank is free: this record's dump taken by KICK64 already (its
;          header) is to be saved; saved already: nothing; else the 64 KB
;          now, by one DMA with the ROMs out (CDW_RUN; RUN64's own file
;          the bytes it lost, the reset's are known). dv_go 1: to save.
; dv_save  after the line: NAME DID NOT RETURN, and whether to save it is
;          asked (Y; N, RUN/STOP or 10 s: no, the header marked saved, so
;          this one is not asked again). Yes: the file, DUMP-REL-NNN: the header page (text,
;          then CDH_ at $80, the bank, the machine, the record at $A0),
;          the 64 KB, the I/O's 14 pages when taken; to the Ultimate
;          (usave.inc, its next number), else the drive (DUMP-* scratched
;          first, NNN the record's starts counted); said under the line;
;          then the header marked saved (the REU's copy free).
; ===========================================================================

ULT_XDOS = 0                    ; (ultapi.inc: only the core's names)
        .include "ultapi.inc"
        .include "crashdump.inc"
        .import __LAUNCH_LOAD__, __LAUNCH_SIZE__

DV_LF    = 2                    ; the file (15 the error channel)
DV_HTXT  = 0                    ; the file's header: the text lines,
DV_HBIN  = $80                  ;  the REU's header (CDH_),
DV_HBANK = $90                  ;  the bank, the machine (det_mach's
DV_HREC  = $A0                  ;  bits, det_rlast), the record (CR_N)

dv_take:
        jsr cd_ok               ; xdos64 and an REU
        bcs @r
        ldx #D_REC              ; the record
        jsr cd_dma
        lda dv_rec
        cmp #'C'
        bne @r
        lda dv_rec+1
        cmp #'R'
        bne @r
        lda dv_rec+CR_STATE
        cmp #CRS_RUN
        bne @r
        jsr cd_bank
        bcs @r
        sty dv_b
        ldx #D_HDR              ; its header: this record's?
        jsr cd_dma
        jsr dv_mkid             ; (dv_id: "DM", 0, the record's 3-8)
        ldx #CDH_STATE-1
:       lda dv_id,x
        cmp dv_h,x
        bne @take
        dex
        bpl :-
        lda dv_h+CDH_STATE      ; the same: taken by KICK64 (to save), or
        cmp #CDS_TAKEN          ;  saved already
        beq @go
@r:     rts
@take:  ldx #CDH_N-1            ; the header: this record's, ours
:       lda dv_id,x
        sta dv_h,x
        dex
        bpl :-
        ldy dv_b
        ldx #D_ALL              ; armed: starts at the write to $FF00
        jsr cd_dma
        php
        sei
        lda R6510
        pha
        and #$F8
        ora #$04                ; ($34: RAM everywhere)
        sta R6510
        lda REU_FF00
        sta REU_FF00
        pla
        sta R6510
        plp
        ldx #D_HPUT
        jsr cd_dma
@go:    inc dv_go
        rts

; dv_mkid: dv_id's first 9 bytes "DM", 0 and the record's 3-8 (the rest:
; RUN64's taking)
dv_mkid: ldx #CDH_STATE-1
:       lda dv_rec,x
        cpx #CDH_ID
        bcs :+
        lda dv_dm,x
:       sta dv_id,x
        dex
        bpl :--
        rts

; dv_save: the dump to a file, said under the line
dv_save:
        jsr prefs_colours       ; the line now (rb_go's then empty)
        ldx #0
:       lda t_hello,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       lda #0
        sta t_hello
        ldx #0                  ; "NAME DID NOT RETURN"
:       cpx dv_rec+CR_NLEN
        beq :+
        lda dv_rec+CR_NAME,x
        jsr CHROUT
        inx
        cpx #16
        bcc :-
:       ldx #dv_tdnr-dv_t       ; "SAVE A CORE DUMP? ..."
        jsr dv_px
        jsr dv_yn
        php
        ldx #dv_tyes-dv_t
        bcc :+
        ldx #dv_tno-dv_t
:       jsr dv_px
        plp
        bcc :+
        jmp @ok                 ; (no: as saved)
:       lda #<dv_tnm            ; the Ultimate: DUMP-REL-nnn
        ldx #>dv_tnm
        ldy #4
        jsr us_send
        bcs @drive
        ldx #dv_tsent-dv_t      ; "SENT DUMP-0.76-001"
        jsr dv_px
        ldx #0
:       lda us_fn,x
        jsr CHROUT
        inx
        cpx us_fnl
        bcc :-
        jmp @ok
@drive: ldx #0                  ; the name: DUMP-REL-NNN (the starts)
:       lda us_fn,x             ; (us_fn: "DUMP-0.76-nnn", nnn: ours)
        sta dv_nm+2,x
        inx
        cpx us_dp
        bcc :-
        lda dv_rec+CR_COUNT
        sta us_num
        jsr us_dig
        ldx us_dp
:       lda us_fn,x
        sta dv_nm+2,x
        inx
        cpx us_fnl
        bcc :-
        txa
        clc
        adc #2
        sta dv_nl
        lda #'S'                ; "S0:DUMP-*": the one before
        sta dv_nm
        lda #':'
        sta dv_nm+1
        ldx us_dp
        lda #'*'
        sta dv_nm+2,x
        inx
        inx
        inx
        txa
        ldx #<dv_nm
        ldy #>dv_nm
        jsr SETNAM
        lda #15
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        php
        ldx us_dp               ; (the name's digit back)
        lda us_fn,x
        sta dv_nm+2,x
        plp
        bcc :+
        jmp @nodrv
:       jsr dv_st
        ldx #dv_tsave-dv_t      ; "SAVING DUMP-0.76-005 ON DRIVE 8"
        jsr dv_px
        jsr dv_pnm
        ldx #dv_ton-dv_t
        jsr dv_px
        jsr rb_num
        lda #13
        jsr CHROUT
        ldx dv_nl               ; NAME,P,W
        ldy #0
:       lda dv_tpw,y
        sta dv_nm,x
        inx
        iny
        cpy #4
        bcc :-
        txa
        sec
        sbc #2
        ldx #<(dv_nm+2)
        ldy #>(dv_nm+2)
        jsr SETNAM
        lda #DV_LF
        ldx drive
        ldy #2
        jsr SETLFS
        jsr OPEN
        bcs @f1
        jsr dv_st
        bne @f1
        ldx #DV_LF
        jsr CHKOUT
        bcc :+
@f1:    jmp @fail
:
        jsr us_rewind
:       jsr us_byte
        bcs :+
        jsr CHROUT
        jmp :-
:       jsr CLRCHN
        lda #DV_LF
        jsr CLOSE
        jsr dv_st
        bne @f1
        ldx #dv_tsaved-dv_t     ; "SAVED"
        jsr dv_px
@ok:    lda #13
        jsr CHROUT
        lda #CDS_SAVED          ; the REU's copy free
        sta dv_h+CDH_STATE
        ldy dv_b
        ldx #D_MARK
        jsr cd_dma
        jmp @cl
@nodrv: jsr CLALL
        ldx #dv_tnot-dv_t
        jsr dv_px
        lda #13
        jsr CHROUT
        rts
@fail:  jsr CLRCHN
        lda #DV_LF
        jsr CLOSE
        ldx #dv_tnot-dv_t       ; "NOT SAVED: " the drive's words
        jsr dv_px
        ldx #0
:       lda BUF,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       lda #13
        jsr CHROUT
        ldx #15                 ; what was written of it scratched
        jsr CHKOUT
        lda #'S'
        jsr CHROUT
        lda #':'
        jsr CHROUT
        ldx #2
:       lda dv_nm,x
        jsr CHROUT
        inx
        cpx dv_nl
        bcc :-
        jsr CLRCHN
        jsr dv_st
@cl:    lda #15
        jmp CLOSE

; dv_yn: Y: carry clear; N, RUN/STOP or DV_WAIT without either: carry set
DV_WAIT = 600                   ; jiffies: 10 s
dv_yn:  lda #0                  ; (keys typed before the question: none)
        sta NDX
        lda #<DV_WAIT
        sta dv_t0
        lda #>DV_WAIT
        sta dv_t0+1
        lda TIME+2
        sta dv_t1
@k:     jsr GETIN
        cmp #'Y'
        beq @y
        cmp #'N'
        beq @n
        cmp #3
        beq @n
        lda TIME+2              ; the jiffies since, counted
        cmp dv_t1
        beq @k
        sta dv_t1
        lda dv_t0
        bne :+
        dec dv_t0+1
        bmi @n
:       dec dv_t0
        jmp @k
@n:     sec
        rts
@y:     clc
        rts

; dv_st: the error channel's answer to BUF (to its CR, a 0 after); Z set
; when it is "00"
dv_st:  ldx #15
        jsr CHKIN
        ldy #0
:       jsr CHRIN
        sta BUF,y
        iny
        cmp #13
        beq :+
        jsr READST
        bne :+
        cpy #40
        bcc :-
:       lda #0
        sta BUF,y
        jsr CLRCHN
        lda BUF
        ora BUF+1
        cmp #'0'
        rts

; dv_pnm: the name (dv_nm+2, dv_nl-2 letters)
dv_pnm: ldx #2
:       lda dv_nm,x
        jsr CHROUT
        inx
        cpx dv_nl
        bcc :-
        rts

; dv_px: the text at dv_t+X, to its 0
dv_px:  lda dv_t,x
        beq :+
        jsr CHROUT
        inx
        bne dv_px
:       rts

; us_rewind, us_byte: the file a byte at a time (usave.inc, the drive):
; the header page made in dv_buf, then the REU's pages, a DMA each
us_rewind:
        ldx #0                  ; the header page
        txa
:       sta dv_buf,x
        inx
        bne :-
:       lda dv_txt,x            ; the text: "RUN64 DUMP 1", RUN64's line
        beq :+
        sta dv_buf+DV_HTXT,x
        inx
        bne :-
:       lda mach                ; the machine's letters (CAP_MACH's)
        sta dv_m
        ldy #7
:       asl dv_m
        bcc :+
        lda dv_let,y
        sta dv_buf+DV_HTXT,x
        inx
:       dey
        bpl :--
        lda #13
        sta dv_buf+DV_HTXT,x
        ldx #CDH_N-1
:       lda dv_h,x
        sta dv_buf+DV_HBIN,x
        dex
        bpl :-
        lda dv_b
        sta dv_buf+DV_HBANK
        lda mach
        sta dv_buf+DV_HBANK+1
        lda det_rlast
        sta dv_buf+DV_HBANK+2
        ldx #CR_N-1
:       lda dv_rec,x
        sta dv_buf+DV_HREC,x
        dex
        bpl :-
        lda dv_b                ; then the REU's: B's 256 pages, B+1's I/O
        sta dv_bk
        lda #0
        sta dv_pg
        sta dv_i
        sta dv_hd               ; (0: the header in dv_buf)
        sta dv_left
        lda #1
        sta dv_left+1
        lda dv_h+CDH_FLAGS
        and #CDF_IO
        beq :+
        lda #CD_IOPG
        sta dv_left
:       rts
us_byte:
        ldx dv_i
        bne @get
        lda dv_hd               ; a page begins: the header's served
        bne :+
        inc dv_hd
        bne @get
:       lda dv_left
        ora dv_left+1
        bne :+
        sec                     ; the end
        rts
:       lda #<dv_buf            ; the next page from the REU
        sta REU_C64
        lda #>dv_buf
        sta REU_C64+1
        lda #0
        sta REU_ADDR
        sta REU_LEN
        sta REU_ACR
        lda dv_pg
        sta REU_ADDR+1
        lda dv_bk
        sta REU_BANK
        lda #1
        sta REU_LEN+1
        lda #$91
        sta REU_CMD
        inc dv_pg               ; (B+1's page 0 is the header: skipped)
        bne :+
        inc dv_bk
        inc dv_pg
:       lda dv_left
        bne :+
        dec dv_left+1
:       dec dv_left
        ldx #0
@get:   lda dv_buf,x
        inc dv_i
        clc
        rts

dv_t:
dv_tdnr:   .byte " DID NOT RETURN", 13
           .byte "SAVE A CORE DUMP? Y/N (NO IN 10 S) ", 0
dv_tyes:   .byte "YES", 13, 0
dv_tno:    .byte "NO", 0
dv_tsent:  .byte "SENT ", 0
dv_tsave:  .byte "SAVING ", 0
dv_ton:    .byte " ON DRIVE ", 0
dv_tsaved: .byte "SAVED", 0
dv_tnot:   .byte "NOT SAVED: ", 0
dv_tnm:    .byte "DUMP"
dv_tpw:    .byte ",P,W"
dv_dm:     .byte "DM", 0
dv_let:    .byte "UFVSRCNP"     ; (CAP_MACH's bits, from bit 0)
dv_txt:    .byte "RUN64 DUMP 1", 13, "RUN64 ", RUN64_RELEASE, " DEV, "
           .byte RUN64_DATE, 13, 0

; the transfers (cd_dma): C64, REU byte, page, bank, length, command
.macro tr c64, rb, rp, bank, len, cmd
        .word c64
        .byte rb, rp, bank
        .word len
        .byte cmd
.endmacro
cd_t:
D_REC  = * - cd_t
        tr dv_rec, 0, 0, CD_REC, CR_N, $91
D_HDR  = * - cd_t
        tr dv_h, 0, 0, 1, CDH_N, $91
D_ALL  = * - cd_t
        tr 0, 0, 0, 0, 0, $80
D_HPUT = * - cd_t
        tr dv_h, 0, 0, 1, CDH_N, $90
D_MARK = * - cd_t
        tr dv_h+CDH_STATE, CDH_STATE, 0, 1, 1, $90

; what dv_take uses is in the file (CODE), so nothing after it is written
; before the dump
dv_rec: .res CR_N               ; the crash record
dv_h:   .res CDH_N              ; the dump's header
dv_id:  .res CDH_STATE          ; this record's mark, then RUN64's taking:
        .byte CDS_TAKEN, CDW_RUN, 0
        .word $0801, __LAUNCH_LOAD__+__LAUNCH_SIZE__-1 ; its file: lost
dv_b:   .res 1                  ; the dump's bank
dv_go:  .res 1                  ; 1: to save

US_HAVEREL = 1                  ; (run64.s has release.inc)
        .include "usave.inc"

        .segment "BSS"
dv_buf: .res 256                ; a page of the file
dv_nm:  .res 2+24+4             ; "S0:" or the name, ",P,W"
dv_nl:  .res 1
dv_pg:  .res 1                  ; the REU's next page, bank
dv_bk:  .res 1
dv_t0:  .res 2                  ; dv_yn: the jiffies left, the last seen
dv_t1:  .res 1
dv_i:   .res 1                  ; the byte in the page
dv_hd:  .res 1                  ; 0: the header page is served first
dv_left: .res 2                 ; the REU's pages left
dv_m:   .res 1
        .segment "CODE"
