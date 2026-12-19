; ===========================================================================
; u64probe.s - DRVPROBE, the drive probe as a program (common/drvprobe.inc:
; the checks, the report). On the DEV disks only (make u64; the user,
; 2026-12-19: "so we have less tools"), until DISK UTILITY's DEV build has
; it as its PROBE item (docs/DISKUTIL.md). Asks the drive (RETURN: the one
; dp::default offers) and WRITE TESTS? Y/N, nothing else; then the probe,
; on the screen as it goes (the ROM font), the report sent to the Ultimate
; or saved on the drive DRVPROBE came from; a key ends it.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "caps.inc"
        .include "release.inc"          ; RUN64_RELEASE
US_HAVEREL = 1

.define PR_VERSION "0.01"

        .segment "LOADADDR"
        .word $0801
        .segment "EXEHDR"
        prog_info "+PNCEIKT #T"

        .segment "CODE"
        jmp start
        .include "drvprobe.inc"

start:  lda FA                  ; its own drive (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta homedv
        lda #$80                ; (dp's text out: not logged yet)
        sta dp::logoff
        lda #147
        jsr CHROUT
        dpsay "DRVPROBE "
        dpsay PR_VERSION
        jsr dp::crlf
        jsr dp::default
        sta defdv
        stx defwhy
@ask:   dpsay "DRIVE (RETURN = "
        lda defdv
        jsr dp::prt8
        ldx defwhy
        beq :+
        lda dp::dw_lo-1,x
        ldy dp::dw_hi-1,x
        jsr dp::puts
:       dpsay "): "
        jsr getnum
        bcc :+
        lda defdv
:       sta drv
        cmp #8
        bcc @bad
        cmp #31
        bcs @bad
        jsr dp::present
        bcc @wr
@bad:   dpsay "NO DRIVE "
        lda drv
        jsr dp::prt8
        jsr dp::crlf
        jmp @ask
@wr:    dpsay "WRITE TESTS (MD:PROBE, PROBE.TMP)? Y/N "
:       jsr GETIN
        cmp #'N'
        beq :+
        cmp #'Y'
        bne :-
:       jsr dp::putc
        ldx #0
        cmp #'Y'
        bne :+
        ldx #$80
:       stx wr
        jsr dp::crlf
        jsr dp::crlf
        lda drv
        ldx wr
        ldy homedv
        jsr dp::run
        dpsay "PRESS A KEY"
:       jsr GETIN
        beq :-
        jmp dp::crlf

; getnum: up to 2 digits typed, RETURN; carry set: none (A the number)
getnum: lda #0
        sta gn_n
        sta gn_d
@k:     jsr GETIN
        beq @k
        cmp #13
        beq @r
        cmp #20                 ; DEL
        bne @dig
        lda gn_d
        beq @k
        dec gn_d
        lda gn_n                ; (the last digit off: n / 10)
        ldx #$FF
:       inx
        sec
        sbc #10
        bcs :-
        stx gn_n
        lda #20
        jsr CHROUT
        jmp @k
@dig:   cmp #'0'
        bcc @k
        cmp #'9'+1
        bcs @k
        ldx gn_d
        cpx #2
        bcs @k
        inc gn_d
        pha
        and #$0F
        sta gn_t
        pla
        jsr CHROUT
        lda gn_n                ; n * 10 + the digit
        asl a
        asl a
        adc gn_n
        asl a
        adc gn_t
        sta gn_n
        jmp @k
@r:     jsr dp::crlf
        lda #0
        cmp gn_d                ; (carry clear: digits)
        lda gn_n
        rts

        .segment "BSS"
homedv: .res 1
defdv:  .res 1
defwhy: .res 1
drv:    .res 1
wr:     .res 1
gn_n:   .res 1
gn_d:   .res 1
gn_t:   .res 1
