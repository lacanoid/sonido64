; ===========================================================================
; info - what the machine is: a report (docs/SHELL.md, Commands)
;
;   INFO              the report
;   INFO NAME.D64     the report, then mounts NAME.D64 as Minibench does
;                     on an Ultimate, telling each step's answer (a test)
;   INFO /F [NAME]    the same, and everything printed is also saved as
;                     INFO.TXT (SEQ) on the drive INFO was loaded from
;   INFO /D           each drive is reset (UJ) before its status line is
;                     read, so it names the DOS; without /D no drive is
;                     reset (a file left open on one, as an output
;                     redirection would, stays open), and the status line
;                     is the drive's last answer
; The options go before the name, in any order (/F /D NAME).
;
; The machine (C64 or C128, the KERNAL), the video (PAL or NTSC, by
; counting the raster lines), the SIDs (the model at $D400; $D420, $D500
; and $DE00 for a second one), an REU (its size, by writing a byte to some
; of its banks), an Ultimate's command interface (its answers, raw), and
; each drive 8-30 that answers: reset with UJ, then its status line, which
; names its DOS ("73,CBM DOS V2.6 1541,00,00").
; ===========================================================================

        .include "sys.inc"
        .include "caps.inc"

.define INFO_VERSION "0.08"

        .segment "ZEROPAGE"
ptr:    .res 2                  ; (uci.inc)
tp:     .res 2
cp:     .res 2                  ; /F: where the next character goes
sid_at_z = tp                   ; (sid_mirror: sid_at, for (zp),y)
det_p    = tp                   ; (detect.inc)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        .word @next
        .word 10
        .byte $9E
        .byte "2061"
        .byte 0
@next:  .word 0

        .segment "CODE"

VIC_CTRL1  = $D011
VIC_RASTER = $D012

; the saved copy (/F): everything printed, from CAP_BUF up
CAP_BUF = $3000
CAP_END = $A000

start:  tsx
        stx sp_save
        lda FA                  ; the drive INFO came from (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta home
        jsr args
        lda cap
        beq :+
        jsr cap_on
:       lda #$0D
        jsr CHROUT
        lda #<t_title
        ldy #>t_title
        jsr puts
        jsr machine
        jsr jiffy
        jsr video
        jsr vdc
        jsr sids
        jsr reu
        jsr ultimate
        jsr xdos
        jsr drives
        jsr mount_test
        lda cap
        beq :+
        jsr cap_save
:       ldx sp_save
        txs
        rts

; ---------------------------------------------------------------------------
; The arguments: /F, then a name (a_at: where it starts, 0 none)

args:   lda #0
        sta cap
        sta dreset
        sta a_at
        lda BUF                 ; a token: run from BASIC, no arguments
        bmi @r
        ldy COUNT
@opt:   jsr @sp                 ; the options, in any order
        lda BUF,y
        cmp #'/'
        bne @name
        lda BUF+1,y
        cmp #'F'
        bne :+
        inc cap
:       cmp #'D'
        bne :+
        inc dreset
:       iny
        iny
        bne @opt
@name:  lda BUF,y
        beq @r
        sty a_at
@r:     rts
@sp:    lda BUF,y
        cmp #' '
        bne :+
        iny
        bne @sp
:       rts

; ---------------------------------------------------------------------------
; /F: a copy of everything printed, then saved as a file

; cap_on: CHROUT's vector to cap_out
cap_on: lda #<CAP_BUF
        sta cp
        lda #>CAP_BUF
        sta cp+1
        lda IBSOUT
        sta cap_old
        lda IBSOUT+1
        sta cap_old+1
        php
        sei
        lda #<cap_out
        sta IBSOUT
        lda #>cap_out
        sta IBSOUT+1
        plp
        rts

; cap_out: CHROUT, with a copy of the character kept (only what goes to
; the screen: DFLTO 3)
cap_out:
        pha
        lda DFLTO
        cmp #3
        bne @out
        sty cap_y
        ldy #0
        pla
        pha
        sta (cp),y
        inc cp
        bne :+
        inc cp+1
        lda cp+1                ; full: the last page again
        cmp #>CAP_END
        bcc :+
        dec cp+1
:       ldy cap_y
@out:   pla
        jmp (cap_old)

; cap_save: CHROUT back; INFO.TXT replaced: scratched, then written from
; the copy; the drive's answer printed
cap_save:
        php
        sei
        lda cap_old
        sta IBSOUT
        lda cap_old+1
        sta IBSOUT+1
        plp
        lda #<t_saving
        ldy #>t_saving
        jsr puts
        lda home
        sta dv
        lda #NSCR               ; S0:INFO.TXT
        ldx #<t_scr
        ldy #>t_scr
        jsr SETNAM
        lda #15
        ldx home
        tay
        jsr SETLFS
        jsr OPEN
        lda #15
        jsr CLOSE
        lda #NWR                ; INFO.TXT,S,W
        ldx #<t_wr
        ldy #>t_wr
        jsr SETNAM
        lda #2
        ldx home
        tay
        jsr SETLFS
        jsr OPEN
        bcs @fail
        ldx #2
        jsr CHKOUT
        bcs @fail
        lda #<CAP_BUF
        sta tp
        lda #>CAP_BUF
        sta tp+1
        ldy #0
@w:     lda tp
        cmp cp
        lda tp+1
        sbc cp+1
        bcs @end
        lda (tp),y
        jsr CHROUT
        inc tp
        bne @w
        inc tp+1
        bne @w
@end:   jsr CLRCHN
@fail:  jsr CLRCHN
        lda #2
        jsr CLOSE
        jmp status              ; the drive's answer

; ---------------------------------------------------------------------------
; The machine and the video

machine:
        lda #<t_machine
        ldy #>t_machine
        jsr puts
        lda C128_CLK
        cmp #$FF
        beq :+
        lda #<t_c128
        ldy #>t_c128
        bne :++
:       lda #<t_c64
        ldy #>t_c64
:       jsr puts
        lda #<t_kernal          ; the KERNAL: its byte at $FF80
        ldy #>t_kernal
        jsr puts
        lda KERNAL_REV
        jsr hex8
        ldx #NKREV-1
:       lda krev_b,x
        cmp KERNAL_REV
        beq :+
        dex
        bpl :-
        bmi @unk
:       lda #' '
        jsr CHROUT
        lda krev_lo,x
        ldy krev_hi,x
        jsr puts
@unk:   jmp newline

; jiffy: JiffyDOS in the KERNAL: "JIFFY" somewhere in $E000-$FFFF
jiffy:  lda #<t_jiffy
        ldy #>t_jiffy
        jsr puts
        jsr det_jiffy           ; (detect.inc: tp = where)
        bcs @no
        lda tp                  ; found: where (puts uses tp)
        sta num
        lda tp+1
        sta num+1
        lda #<t_found
        ldy #>t_found
        jsr puts
        lda num+1
        ldx num
        jsr hex16
        jmp newline
@no:
        lda #<t_no
        ldy #>t_no
        jsr puts
        jmp newline

; video: the raster lines (the highest line seen, over a few frames)
video:
        lda #<t_video
        ldy #>t_video
        jsr puts
        lda #0
        sta lmax
        ldx #0
        ldy #48                 ; (48 * 256 reads: about 5 frames)
@l:     bit VIC_CTRL1
        bpl @n                  ; line 256 and up only
        lda VIC_RASTER
        cmp lmax
        bcc @n
        sta lmax
@n:     dex
        bne @l
        dey
        bne @l
        lda lmax                ; lines = 256 + the highest + 1
        clc
        adc #1
        tax
        lda #1
        adc #0
        sta lmax+1
        stx lmax
        ldx #<t_ntsc            ; 312: PAL; 263, 262: NTSC
        ldy #>t_ntsc
        lda lmax
        cmp #<312
        bne :+
        ldx #<t_pal
        ldy #>t_pal
:       txa
        jsr puts
        lda lmax+1
        ldx lmax
        jsr LINPRT
        lda #<t_lines
        ldy #>t_lines
        jsr puts
        lda PALNTS
        jsr hex8
        jmp newline

; vdc: a C128's 80-column chip (8563/8568), there in C64 mode too: its
; register 18 (the update address, high) keeps $55 and $AA written to it
; through $D600/$D601. Its status ($D600) bits 0-2 are its version.
VDC_ADR  = $D600
VDC_DATA = $D601
vdc:    lda #<t_vdc
        ldy #>t_vdc
        jsr puts
        lda #$55
        jsr vdc_try
        bne @none
        lda #$AA
        jsr vdc_try
        bne @none
        lda #<t_vdcyes
        ldy #>t_vdcyes
        jsr puts
        lda VDC_ADR
        and #$07
        jsr hex8
        jmp newline
@none:  lda #<t_none
        ldy #>t_none
        jsr puts
        jmp newline

; vdc_try: Z set when register 18 gives back A
vdc_try:
        sta sm_v
        ldx #18
        jsr vdc_reg
        bcs @no
        lda sm_v
        sta VDC_DATA
        ldx #18
        jsr vdc_reg
        bcs @no
        lda VDC_DATA
        cmp sm_v
        rts
@no:    lda #1                  ; (Z clear)
        rts

; vdc_reg: select register X, then wait for ready (bit 7); carry set if
; it never comes (no VDC)
vdc_reg:
        stx VDC_ADR
        ldy #0
:       bit VDC_ADR
        bmi :+
        dey
        bne :-
        sec
        rts
:       clc
        rts

; ---------------------------------------------------------------------------
; The SIDs

; sids: the model at $D400, then a second SID at $D420, $D500, $DE00: one
; that is not a mirror of $D400 (a stock C64 has the SID at every $20 up
; to $D7FF)
sids:   ldx #0
@one:   stx si
        lda sid_hi,x
        sta sid_at+1
        lda sid_lo,x
        sta sid_at
        lda #<t_sid
        ldy #>t_sid
        jsr puts
        lda sid_at+1
        ldx sid_at
        jsr hex16
        lda #' '
        jsr CHROUT
        lda si
        beq @test               ; ($D400: there)
        jsr sid_mirror
        bcc @test
        lda #<t_mirror
        ldy #>t_mirror
        jsr puts
        jmp @next
@test:  jsr sid_model
        pha
        cmp #$0B
        bne :+
        lda #<t_6581
        ldy #>t_6581
        bne @say
:       cmp #$0A
        bne :+
        lda #<t_8580
        ldy #>t_8580
        bne @say
:       lda #<t_none
        ldy #>t_none
@say:   jsr puts
        lda #<t_osc
        ldy #>t_osc
        jsr puts
        pla
        jsr hex8
        lda #')'
        jsr CHROUT
@next:  jsr newline
        ldx si
        inx
        cpx #4
        bne @one
        rts

sid_lo: .byte <$D400, <$D420, <$D500, <$DE00
sid_hi: .byte >$D400, >$D420, >$D500, >$DE00

; sid_model: A = voice 3's output 12 cycles after it is let go at
; frequency $FFFF with the sawtooth: $0B a 6581, $0A an 8580 (as Sonido64's
; detect_sid). The addresses are patched in, so the timing is the same.
sid_model:
        lda sid_at
        clc
        adc #$12
        sta sm_c1+1
        sta sm_c2+1
        sta sm_c3+1
        lda sid_at
        clc
        adc #$0E
        sta sm_f1+1
        adc #1
        sta sm_f2+1
        lda sid_at
        clc
        adc #$1B
        sta sm_o+1
        lda sid_at+1
        sta sm_c1+2
        sta sm_c2+2
        sta sm_c3+2
        sta sm_f1+2
        sta sm_f2+2
        sta sm_o+2
        php
        sei
        lda #$FF
sm_c1:  sta $FFFF               ; test bit (and the rest) on
sm_f1:  sta $FFFF
sm_f2:  sta $FFFF
        lda #$20                ; sawtooth, test off
sm_c2:  sta $FFFF
        nop
        nop
        nop
        nop
sm_o:   lda $FFFF
        tax
        lda #0
sm_c3:  sta $FFFF
        plp
        txa
        rts

; sid_mirror: carry set when sid_at is $D400 again (a mirror): $D400's
; voice 3 runs with noise; the test bit is set at sid_at; if $D41B then
; stays still, the test bit stopped $D400 itself
sid_mirror:
        lda sid_at
        sta sid_at_z
        lda sid_at+1
        sta sid_at_z+1
        lda #$FF
        sta $D40E
        sta $D40F
        lda #$80                ; noise, running
        sta $D412
        ldy #$12
        lda #$08                ; the test bit there
        sta (sid_at_z),y
        ldx #8
        lda $D41B
        sta sm_v
:       lda $D41B               ; still?
        cmp sm_v
        bne @runs
        dex
        bne :-
        sec                     ; still: a mirror
        bcs @r
@runs:  clc
@r:     lda #0
        sta $D412
        ldy #$12
        sta (sid_at_z),y
        rts

; ---------------------------------------------------------------------------
; The REU

; reu: there when its address registers keep what is written; its size by
; writing each bank's number to it, from 255 down to 0 (a smaller REU
; repeats its banks), then reading them up from 0 while each has its own
reu:    lda #<t_reu
        ldy #>t_reu
        jsr puts
        jsr det_reu             ; (detect.inc: A = the last bank)
        bcc :+
        lda #<t_none
        ldy #>t_none
        jsr puts
        jmp newline
:       sta rlast
        clc                     ; KB = (banks) * 64
        adc #1
        sta num
        lda #0
        rol a
        sta num+1
        ldy #6
:       asl num
        rol num+1
        dey
        bne :-
        lda num+1
        ldx num
        jsr LINPRT
        lda #<t_kb
        ldy #>t_kb
        jsr puts
        lda REU
        jsr hex8
        lda #')'
        jsr CHROUT
        jsr newline
; the EBR (xdos64): the REU's last page; its partitions, as typed
        ldx #0
        stx REU_C64
        stx REU_ADDR
        stx REU_LEN
        stx REU_ACR
        lda #>ebr
        sta REU_C64+1
        lda #<ebr
        sta REU_C64
        lda #$FF
        sta REU_ADDR+1
        lda rlast
        sta REU_BANK
        lda #1
        sta REU_LEN+1
        lda #$91                ; REU -> C64
        sta REU_CMD
        ldx #4
:       lda ebr,x
        cmp t_ebr,x
        bne @r
        dex
        bpl :-
        ldx #16
@p:     lda ebr,x
        beq @n
        stx ci
        lda #<t_ind
        ldy #>t_ind
        jsr puts
        ldx ci
        ldy #12
:       lda ebr,x
        beq :+
        jsr CHROUT
        inx
        dey
        bne :-
:       lda #' '
        jsr CHROUT
        ldx ci
        lda ebr+13,x
        jsr hex2
        ldx ci
        lda ebr+12,x
        jsr hex2
        lda #0
        jsr hex2
        lda #' '
        jsr CHROUT
        ldx ci
        lda ebr+15,x
        jsr hex2
        ldx ci
        lda ebr+14,x
        jsr hex2
        lda #$FF
        jsr hex2
        jsr newline
        ldx ci
@n:     txa
        clc
        adc #16
        tax
        cpx #80
        bne @p
@r:     rts

        .include "detect.inc"

; ---------------------------------------------------------------------------
; xdos64: the nucleus ("XD" at $CF00), its version and launcher's; the
; library ("XU" at $CDFE, then "XU" and the API's version at $E000, under
; the KERNAL)

XN_SIG  = $CF00                 ; (launcher.inc: N_SIG, N_VER)
XN_VER  = $CF02
XU_SIG  = $CDFE                 ; (ultapi.inc: XSIG, ULT_LIB)
XU_LIB  = $E000

xdos:   lda #<t_xdos
        ldy #>t_xdos
        jsr puts
        lda XN_SIG
        cmp #'X'
        bne @none
        lda XN_SIG+1
        cmp #'D'
        beq :+
@none:  lda #<t_notld
        ldy #>t_notld
        jsr puts
        jmp newline
:       lda XN_VER              ; launcher 1: xdos64 0.03 or older, which
        cmp #2                  ; did not keep its version
        bcs :+
        lda #<t_old
        ldy #>t_old
        jsr puts
        jmp @lnch
:       lda #'V'
        jsr CHROUT
        lda XD_VER
        and #$0F
        ora #'0'
        jsr CHROUT
        lda #'.'
        jsr CHROUT
        lda XD_VER+1            ; (BCD: two digits)
        lsr a
        lsr a
        lsr a
        lsr a
        ora #'0'
        jsr CHROUT
        lda XD_VER+1
        and #$0F
        ora #'0'
        jsr CHROUT
@lnch:  lda #<t_lnch
        ldy #>t_lnch
        jsr puts
        lda XN_VER
        ora #'0'
        jsr CHROUT
        lda XU_SIG              ; the library
        cmp #'X'
        bne @gone
        lda XU_SIG+1
        cmp #'U'
        bne @gone
        php                     ; its API: under the KERNAL
        sei
        lda R6510
        pha
        lda #$35
        sta R6510
        ldx XU_LIB
        ldy XU_LIB+1
        lda XU_LIB+2
        sta num
        pla
        sta R6510
        plp
        cpx #'X'
        bne @gone
        cpy #'U'
        bne @gone
        lda #<t_api
        ldy #>t_api
        jsr puts
        lda num
        ora #'0'
        jsr CHROUT
        jmp newline
@gone:  lda #<t_gone
        ldy #>t_gone
        jsr puts
        jmp newline

; ---------------------------------------------------------------------------
; An Ultimate: the command interface's answers

ultimate:
        lda #<t_ult
        ldy #>t_ult
        jsr puts
        jsr uci_detect
        lda UCI_ID
        cmp #UCI_IDENT
        beq :+
        lda #<t_nouci
        ldy #>t_nouci
        jsr puts
        jmp newline
:       lda uci_kind            ; what Minibench would show
        asl a
        adc uci_kind
        tax
        ldy #3
:       lda t_kinds,x
        jsr CHROUT
        inx
        dey
        bne :-
        lda #<t_iecid           ; the software IEC drive
        ldy #>t_iecid
        jsr puts
        ldx UCI_IEC_ID
        lda #0
        jsr LINPRT
        jsr newline
        jsr firmware
        ldx #0                  ; the commands, one by one
@c:     stx ci
        lda uc_name_lo,x
        ldy uc_name_hi,x
        jsr puts
        ldx ci
        lda uc_lo,x
        sta ptr
        lda uc_hi,x
        sta ptr+1
        ldy uc_len,x
        lda ptr
        ldx ptr+1
        jsr uci_cmd
        jsr answer
        ldx ci
        inx
        cpx #NUC_CMDS
        bne @c
        rts

; firmware: no command gives the firmware's version, so it is told by
; what it has: the software IEC target's GET_FATNAME, from 3.15 on (an
; older one answers $01 alone, as to any command it does not know; 3.15
; never answers it so)
firmware:
        lda #<t_fw
        ldy #>t_fw
        jsr puts
        lda #<uc_fat
        ldx #>uc_fat
        ldy #4
        jsr uci_cmd
        bcs @unk
        lda uci_sn
        cmp #1
        bne @new
        lda uci_st
        cmp #1
        beq @old
        cmp #5                  ; $05: the IEC drive is off: can't tell
        beq @unk
@new:   lda #<t_fwnew
        ldy #>t_fwnew
        bne @say
@old:   lda #<t_fwold
        ldy #>t_fwold
        bne @say
@unk:   lda #<t_fwunk
        ldy #>t_fwunk
@say:   jsr puts
        jmp newline

uc_fat: .byte $05, $22, $02, "X"        ; software IEC: GET_FATNAME, "X"

; answer: the last command's answer: "ST:" its status, "DATA:" its data
; (as text, codes below $20 in hex), or "NO ANSWER" (carry set)
answer: bcc :+
        lda #<t_noans
        ldy #>t_noans
        jsr puts
        jmp newline
:       lda #<t_st
        ldy #>t_st
        jsr puts
        ldx #0
:       cpx uci_sn
        beq :+
        lda uci_st,x
        jsr putc_any
        inx
        bne :-
:       jsr newline
        lda uci_n
        beq @r
        lda #<t_data
        ldy #>t_data
        jsr puts
        ldx #0
:       cpx uci_n
        beq :+
        lda uci_buf,x
        jsr putc_any
        inx
        bne :-
:       jsr newline
@r:     rts

; putc_any: A as a character when it is one (ASCII; lower case shown as
; upper), else $xx
putc_any:
        cmp #$20
        bcc @hex
        cmp #$7F
        bcs @hex
        cmp #$61
        bcc :+
        cmp #$7B
        bcs :+
        and #$DF
:       jmp CHROUT
@hex:   jmp hex8                ; ($XX)

uc_hwinfo: .byte $04, $28, $00          ; control: GET_HWINFO
uc_dosid:  .byte $01, $01               ; DOS 1: IDENTIFY
uc_path:   .byte $01, $12               ; DOS 1: GET_PATH
uc_iecid:  .byte $05, $01               ; software IEC: IDENTIFY (?)
NUC_CMDS = 4
uc_lo:  .byte <uc_hwinfo, <uc_dosid, <uc_path, <uc_iecid
uc_hi:  .byte >uc_hwinfo, >uc_dosid, >uc_path, >uc_iecid
uc_len: .byte 3, 2, 2, 2
uc_name_lo: .byte <t_u1, <t_u2, <t_u3, <t_u4
uc_name_hi: .byte >t_u1, >t_u2, >t_u3, >t_u4

; mount_test: INFO NAME: Minibench's three steps on an Ultimate, each
; answer shown: 1 GET_FATNAME (software IEC, channel 2, the name), 2
; CHANGE_DIR (DOS 1) to its directory, 3 MOUNT_DISK (DOS 1) on drive 8
mount_test:
        ldy a_at                ; a name?
        beq @r
        sty ai
        lda UCI_ID
        cmp #UCI_IDENT
        beq :+
        lda #<t_nouci
        ldy #>t_nouci
        jsr puts
        jmp newline
@r:     rts
:       lda #<t_m1              ; 1: GET_FATNAME, channel 2, the name
        ldy #>t_m1
        jsr puts
        lda #$05
        sta ucmd
        lda #$22
        sta ucmd+1
        lda #2
        sta ucmd+2
        ldx #3
        ldy ai
:       lda BUF,y
        beq :+
        sta ucmd,x
        inx
        iny
        bne :-
:       txa
        tay
        jsr ucmd_send
        php
        jsr answer
        plp
        bcs @r
        lda uci_sn              ; $01 alone: a firmware before 3.15 (no
        cmp #1                  ; GET_FATNAME; any unknown command gets
        bne :+                  ; that answer)
        lda uci_st
        cmp #1
        bne :+
        lda #<t_oldfw
        ldy #>t_oldfw
        jsr puts
        jmp newline
:
        ldx uci_n               ; the path: up to its last "/", the
        beq @r                  ; directory; after it, the file
:       dex
        bmi @r
        lda uci_buf,x
        cmp #'/'
        bne :-
        stx ai                  ; ai: the "/"
        ldy #0
:       inx
        cpx uci_n
        beq :+
        lda uci_buf,x
        sta m_name,y
        iny
        bne :-
:       sty m_len
        lda #<t_m2              ; 2: CHANGE_DIR
        ldy #>t_m2
        jsr puts
        lda #$01
        sta ucmd
        lda #$11
        sta ucmd+1
        ldy #0
:       cpy ai
        beq :+
        lda uci_buf,y
        sta ucmd+2,y
        iny
        bne :-
:       cpy #0
        bne :+
        lda #'/'
        sta ucmd+2
        iny
:       iny
        iny
        jsr ucmd_send
        jsr answer
        lda #<t_m3              ; 3: MOUNT_DISK, drive 8
        ldy #>t_m3
        jsr puts
        lda #$01
        sta ucmd
        lda #$23
        sta ucmd+1
        lda #8
        sta ucmd+2
        ldx #0
        ldy #3
:       cpx m_len
        beq :+
        lda m_name,x
        sta ucmd,y
        inx
        iny
        bne :-
:       lda #0
        sta ucmd,y
        iny
        jsr ucmd_send
        jmp answer

ucmd_send:
        lda #<ucmd
        ldx #>ucmd
        jmp uci_cmd

; ---------------------------------------------------------------------------
; The drives

; drives: each of 8-30 that answers: with /D, UJ (a reset) and 2.5 seconds,
; then its status line
drives: lda #8
        sta dv
@d:     jsr there
        bcs @next
        lda #<t_drive
        ldy #>t_drive
        jsr puts
        ldx dv
        lda #0
        jsr LINPRT
        lda #':'
        jsr CHROUT
        lda #' '
        jsr CHROUT
        lda dreset              ; /D: reset first, so the status line
        beq @st                 ; names the DOS
        lda dv                  ; UJ, straight on the bus: no file to
        jsr LISTEN              ; close while the drive resets
        lda #$6F
        jsr SECOND
        lda #'U'
        jsr CIOUT
        lda #'J'
        jsr CIOUT
        jsr UNLSN
        lda TIME+2              ; wait about 2.5 seconds
        clc
        adc #150
        sta wt
:       lda TIME+2
        cmp wt
        bne :-
@st:    jsr status
@next:  inc dv
        lda dv
        cmp #31
        beq :+
        jmp @d
:       rts

; status: drive dv's status line, printed ("NO ANSWER" if none)
status: lda #0
        jsr SETNAM
        lda #15
        ldx dv
        tay
        jsr SETLFS
        jsr OPEN
        bcs @fail
        ldx #15
        jsr CHKIN
        bcs @fail
:       jsr CHRIN
        sta ch
        jsr READST
        bne :+
        lda ch
        cmp #$0D
        beq :+
        jsr CHROUT
        jmp :-
:       jsr CLRCHN
        lda #15
        jsr CLOSE
        jmp newline
@fail:  jsr CLRCHN
        lda #15
        jsr CLOSE
        lda #<t_noans
        ldy #>t_noans
        jsr puts
        jmp newline

; there: carry set when drive dv does not answer
there:  lda #0
        sta STATUS
        lda dv
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a
        rts

; ---------------------------------------------------------------------------
; Output

puts:   sta tp
        sty tp+1
        ldy #0
:       lda (tp),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       rts

newline:
        lda #$0D
        jmp CHROUT

; hex16: A (high) X (low) as $XXXX
hex16:  pha
        lda #'$'
        jsr CHROUT
        pla
        jsr hex2
        txa
        jmp hex2
; hex8: A as $XX
hex8:   pha
        lda #'$'
        jsr CHROUT
        pla
hex2:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr :+
        pla
        and #$0F
:       cmp #10
        bcc :+
        adc #6
:       adc #'0'
        jmp CHROUT

        .include "uci.inc"

        .segment "RODATA"
t_title:   .byte "INFO V", INFO_VERSION, 13, 0
t_machine: .byte "MACHINE  ", 0
t_c64:     .byte "C64", 0
t_c128:    .byte "C128 (C64 MODE)", 0
t_kernal:  .byte ", KERNAL ", 0
krev_b:    .byte $AA, $00, $03, $43, $64
NKREV = 5
krev_lo:   .byte <t_r1, <t_r2, <t_r3, <t_sx, <t_4064
krev_hi:   .byte >t_r1, >t_r2, >t_r3, >t_sx, >t_4064
t_r1:      .byte "REV 1", 0
t_r2:      .byte "REV 2", 0
t_r3:      .byte "REV 3", 0
t_sx:      .byte "SX-64", 0
t_4064:    .byte "4064", 0
t_jiffy:   .byte "JIFFYDOS ", 0
t_jname:   .byte "JIFFY"
t_found:   .byte "YES, AT ", 0
t_no:      .byte "NO", 0
t_video:   .byte "VIDEO    ", 0
t_pal:     .byte "PAL, ", 0
t_ntsc:    .byte "NTSC, ", 0
t_lines:   .byte " LINES, KERNAL ", 0
t_vdc:     .byte "VDC      ", 0
t_vdcyes:  .byte "8563/8568, VERSION ", 0
t_sid:     .byte "SID      ", 0
t_6581:    .byte "6581", 0
t_8580:    .byte "8580", 0
t_none:    .byte "NONE", 0
t_osc:     .byte " (", 0
t_mirror:  .byte "THE SAME (A MIRROR)", 0
t_reu:     .byte "REU      ", 0
t_ind:     .byte "         ", 0
t_ebr:     .byte "XEBR", 2
t_kb:      .byte " KB (", 0
t_ult:     .byte "ULTIMATE ", 0
t_xdos:    .byte "XDOS64   ", 0
t_notld:   .byte "NOT LOADED", 0
t_old:     .byte "0.03 OR OLDER", 0
t_lnch:    .byte ", LAUNCHER ", 0
t_api:     .byte ", API ", 0
t_gone:    .byte ", NO LIBRARY", 0
t_nouci:   .byte "NO COMMAND INTERFACE", 0
t_fw:      .byte "FIRMWARE ", 0
t_fwnew:   .byte "3.15 OR LATER (GET_FATNAME)", 0
t_fwold:   .byte "BEFORE 3.15 (NO GET_FATNAME)", 0
t_fwunk:   .byte "UNKNOWN (IEC DRIVE OFF?)", 0
t_kinds:   .byte "C64U64U2 ULT"
t_iecid:   .byte ", IEC DRIVE ", 0
t_u1:      .byte " HWINFO   ", 0
t_u2:      .byte " DOS ID   ", 0
t_u3:      .byte " DOS PATH ", 0
t_u4:      .byte " IEC ID   ", 0
t_st:      .byte "ST:", 0
t_data:    .byte "          DATA:", 0
t_noans:   .byte "NO ANSWER", 0
t_m1:      .byte "MOUNT 1 FATNAME ", 0
t_m2:      .byte "MOUNT 2 CD      ", 0
t_m3:      .byte "MOUNT 3 MOUNT   ", 0
t_drive:   .byte "DRIVE ", 0
t_oldfw:   .byte "         NEEDS FIRMWARE 3.15 OR LATER", 0
t_saving:  .byte "SAVING INFO.TXT: ", 0
t_scr:     .byte "S0:INFO.TXT"
NSCR = * - t_scr
t_wr:      .byte "INFO.TXT,S,W"
NWR = * - t_wr

        .segment "BSS"
sp_save: .res 1
home:    .res 1
cap:     .res 1
dreset:  .res 1                 ; /D: reset each drive (UJ)
a_at:    .res 1
cap_old: .res 2
cap_y:   .res 1
lmax:    .res 2
si:      .res 1
sid_at:  .res 2
sm_v:    .res 1
num:     .res 2
rlast:   .res 1
ebr:     .res 256           ; the REU's last page (the EBR)
ci:      .res 1
ai:      .res 1
dv:      .res 1
wt:      .res 1
ch:      .res 1
m_len:   .res 1
m_name:  .res UCI_BUF
ucmd:    .res 96
