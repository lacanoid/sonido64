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
;   INFO /C           the crash log (xdos64 0.21, API 10; docs/XDOS.md,
;                     The crash record): the program started last, how
;                     it ended, KEEP at its start, and the last 8 that did
;                     not come back; /C/F saves it as CRASHLOG.TXT, /C/E
;                     empties the log after
;   INFO /K           only what is kept: KEEP (the shell, the tiny
;                     preferences), the core's driver slots, the REU's
;                     kept blocks and the program cache (for a boot that
;                     went wrong: a shell left over from another disk)
; The switches go anywhere, in any order (/F /D NAME, NAME /F/D); a name
; with spaces in quotes. Its template (common/args.inc): IMAGE,/F,/D,/K,/C,/E.
;
; The machine (C64, C128, SX-64, Ultimate 64 or II, MEGA65, Turbo
; Chameleon: common/machine.inc; the KERNAL), the video (PAL or NTSC, by
; counting the raster lines), the SIDs (the model at $D400; $D420, $D500
; and $DE00 for a second one), an REU (its size, by writing a byte to some
; of its banks), an Ultimate's command interface (its answers, raw), and
; each drive 8-30 that answers: reset with UJ, then its status line, which
; names its DOS ("73,CBM DOS V2.6 1541,00,00").
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "caps.inc"
        .include "resmem.inc"
        .include "curdrv.inc"
        .include "driver.inc"
ULT_XDOS = 0                    ; (ultapi.inc: only the core's names)
        .include "ultapi.inc"

.define INFO_VERSION "0.23"
.define ARGS_TEMPLATE "IMAGE,/F,/D,/K,/C,/E" ; (CLI's INFO ?, HELP)

        .segment "ZEROPAGE"
ptr:    .res 2                  ; (uci.inc)
tp:     .res 2
cp:     .res 2                  ; /F: where the next character goes
sid_at_z = tp                   ; (sidfind.inc: the place tried,
sid_of_z = cp                   ;  a SID found)
det_p    = tp                   ; (detect.inc)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIOAXTKH #T", ARGS_TEMPLATE

        .segment "CODE"

; the saved copy (/F): everything printed, from CAP_BUF up
CAP_BUF = $3000
CAP_END = $A000

start:  tsx
        stx sp_save
        cur_drive               ; CLI's current drive, else its own
        sta home
        jsr args
        jsr core_up             ; (xdos64's API: 0 none)
        sta api
        lda cap
        beq :+
        jsr cap_on
:       lda #$0D
        jsr CHROUT
        jsr putsi
        .byte "INFO V", INFO_VERSION, 13, 0
        lda crashf              ; /C: the crash log
        beq :+
        jsr crash
        jmp @end
:       lda keepf               ; /K: only what is kept
        beq :+
        jsr keep_rep
        jsr core_up
        sta api
        jsr drv_rep
        jsr det_reu
        bcs @end
        sta rlast
        jsr kept
        jmp @end
:       jsr machine
        jsr jiffy
        jsr video
        jsr vdc
        jsr sids
        jsr reu
        jsr ultimate
        jsr xdos
        jsr clip_rep
        jsr drives
        jsr mount_test
@end:   lda cap
        beq :+
        jsr cap_save
:       ldx sp_save
        txs
        rts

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
        ldx #0                  ; INFO.TXT, or (/C) CRASHLOG.TXT
        lda crashf
        beq :+
        ldx #t_crf-t_inf
:       stx ai
        jsr putsi
        .byte "SAVING ", 0
        jsr cap_name
        jsr putsi
        .byte ": ", 0
        lda home
        sta dv
        ldx ai                  ; S0:NAME
        lda t_inf,x
        sta tp
        lda t_inf+1,x
        sta tp+1
        lda t_inf+2,x
        sta ci
        ldy #0
        lda #'S'
        sta m_name
        lda #'0'
        sta m_name+1
        lda #':'
        sta m_name+2
:       lda (tp),y
        sta m_name+3,y
        iny
        cpy ci
        bne :-
        tya
        clc
        adc #3
        sta m_len
        ldx #<m_name
        ldy #>m_name
        jsr SETNAM
        lda #15
        ldx home
        tay
        jsr SETLFS
        jsr OPEN
        lda #15
        jsr CLOSE
        ldx m_len               ; NAME,S,W
        ldy #0
:       lda t_sw,y
        sta m_name,x
        inx
        iny
        cpy #4
        bne :-
        txa
        sec
        sbc #3
        ldx #<(m_name+3)
        ldy #>(m_name+3)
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
        jsr putsi
        .byte "MACHINE  ", 0
        jsr uci_detect          ; (an Ultimate 64 says so)
        ldx uci_kind
        jsr det_type            ; (machine.inc: A the CT_ bits, Y CM_C128)
        sta num
        tya
        ora num
        sta num
        ldx #0
        stx ci                  ; (names so far)
        and #(CT_MACHS | CM_C128)
        bne :+                  ; (none: "C64" first)
        jsr putsi
        .byte "C64", 0
        inc ci
:       ldx #NMT-1              ; the names of the bits set, ", " between
@bit:   lda mt_bit,x
        and num
        beq @nb
        stx ai
        lda ci
        beq :+
        lda #<t_comma
        ldy #>t_comma
        jsr puts
:       inc ci
        ldx ai
        lda mt_lo,x
        ldy mt_hi,x
        jsr puts
        ldx ai
@nb:    dex
        bpl @bit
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
jiffy:  jsr putsi
        .byte "JIFFYDOS ", 0
        jsr det_jiffy           ; (detect.inc: tp = where)
        bcs @no
        lda tp                  ; found: where (puts uses tp)
        sta num
        lda tp+1
        sta num+1
        jsr putsi
        .byte "YES, AT ", 0
        lda num+1
        ldx num
        jsr hex16
        jmp newline
@no:
        jsr putsi
        .byte "NO", 0
        jmp newline

; video: the raster lines (video.inc), PAL or NTSC, the KERNAL's flag
video:
        jsr putsi
        .byte "VIDEO    ", 0
        jsr vid_lines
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
        jsr putsi
        .byte " LINES, KERNAL ", 0
        lda PALNTS
        jsr hex8
        jmp newline

; vdc: a C128's 80-column chip (8563/8568), there in C64 mode too
; (video.inc: vdc_find), and its version
vdc:    jsr putsi
        .byte "VDC      ", 0
        jsr vdc_find
        bcs @none
        pha
        jsr putsi
        .byte "8563/8568, VERSION ", 0
        pla
        jsr hex8
        jmp newline
@none:  lda #<t_none
        ldy #>t_none
        jsr puts
        jmp newline

        .include "video.inc"    ; (vid_lines, vdc_find)

; ---------------------------------------------------------------------------
; The SIDs

; sids: each SID found (sidfind.inc: up to 8, no mirrors), its model
sids:   jsr det_type            ; (machine.inc: Y CM_C128)
        tya
        jsr sid_find
        ldx #0
@one:   stx si
        jsr putsi
        .byte "SID      ", 0
        ldy si
        lda sid_hi,y
        ldx sid_lo,y
        jsr hex16
        lda #' '
        jsr CHROUT
        ldx si
        lda #<t_6581
        ldy #>t_6581
        pha
        lda sid_os,x
        cmp #$0B
        beq @say
        cmp #$0A
        bne :+
        pla
        lda #<t_8580
        ldy #>t_8580
        bne @p
:       pla
        lda #<t_none
        ldy #>t_none
@p:     pha
@say:   pla
        jsr puts
        jsr putsi
        .byte " (", 0
        ldx si
        lda sid_os,x
        jsr hex8
        lda #')'
        jsr CHROUT
        jsr newline
        ldx si
        inx
        cpx nsid
        bcc @one
        rts

        .include "sidfind.inc"  ; (sid_find)

; ---------------------------------------------------------------------------
; The REU

; reu: there when its address registers keep what is written; its size by
; writing each bank's number to it, from 255 down to 0 (a smaller REU
; repeats its banks), then reading them up from 0 while each has its own
reu:    jsr putsi
        .byte "REU      ", 0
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
        jsr putsi
        .byte " KB (", 0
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
        lda ebr+4               ; "XEBR", version 2 or later (3 since
        cmp #2                  ;  xdos64 0.07)
        bcc @r
        ldx #3
:       lda ebr,x
        cmp t_ebr,x
        bne @r
        dex
        bpl :-
        ldx #16
@p:     lda ebr,x
        beq @n
        stx ci
        jsr putsi
        .byte "         ", 0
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
@r:     jmp kept                ; the blocks kept, the program cache

        .include "detect.inc"
        .include "machine.inc"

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
@none:  jsr putsi
        .byte "NOT LOADED", 0
        jmp newline
:       lda XN_VER              ; launcher 1: xdos64 0.03 or older, which
        cmp #2                  ; did not keep its version
        bcs :+
        jsr putsi
        .byte "0.03 OR OLDER", 0
        jmp @lnch
:       lda XD_VER+1            ; 4 characters ("0.12"); before 0.12 two
        cmp #'.'                ; BCD bytes elsewhere: not shown
        bne @lnch
        jsr putsi               ; the build's name: XDOS64, then its
        .byte "XDOS64", 0       ;  letter (0.28: XD_BLD, docs/XDOS.md,
        lda XD_BLD              ;  Builds; A-Z only: older ones did not
        cmp #'A'                ;  write it)
        bcc :+
        cmp #'Z'+1
        bcs :+
        jsr CHROUT
:       lda #' '
        jsr CHROUT
        ldx #0
:       lda XD_VER,x
        jsr CHROUT
        inx
        cpx #4
        bne :-
@lnch:  jsr putsi
        .byte ", LAUNCHER ", 0
        lda XN_VER
        ora #'0'
        jsr CHROUT
        jsr newline
        jsr putsi               ; LIBRARY  API 12, RXLIB IN THE REU
        .byte "LIBRARY  ", 0
        jsr core_up
        sta api
        bcs @gone
        jsr putsi
        .byte "API ", 0
        lda api
        jsr pdec
        lda api                 ; RXLIB, the REU's part (API 5 on)
        cmp #5
        bcc @nl
        jsr putsi
        .byte ", ", 0
        jsr rx_up
        beq :+
        jsr putsi
        .byte "NO ", 0
:       jsr putsi
        .byte "RXLIB IN THE REU", 0
@nl:    jsr newline
        jsr res_rep
        jmp drv_rep
@gone:  lda #<t_none
        ldy #>t_none
        jsr puts
        jmp newline

; res_rep: what is resident (RES_MEM, docs/SYS.md, Memory taken):
;   IN USE   EDITOR KEEP CORE NUCLEUS UNDER-KERNAL
res_rep:
        lda CAP_KNOWN
        and #CK_MEM
        beq @r                  ; (before xdos64 0.32)
        jsr putsi
        .byte "IN USE  ", 0
        lda RES_MEM
        sta res_m
        ldx #0
@l:     lsr res_m
        php
        bcc :+
        lda #' '
        jsr CHROUT
:       plp
        php
@c:     lda res_t,x             ; the word: printed, or passed over
        beq @e
        inx
        plp
        php
        bcc @c
        jsr CHROUT              ; (X kept)
        jmp @c
@e:     inx
        plp
        cpx #res_e-res_t
        bne @l
        jmp newline
@r:     rts
res_m:  .byte 0
res_t:  .byte "EDITOR", 0, "KEEP", 0, "CORE", 0, "NUCLEUS", 0 ; (bits 0-7)
        .byte "LAUNCH", 0, "UNDER-I/O", 0, "UNDER-BASIC", 0, "UNDER-KERNAL", 0
res_e:

; rx_up: Z set when RXLIB (the library's REU part) is in the REU
rx_up:  lda rxc_ok
        cmp #1
        rts

; ---------------------------------------------------------------------------
; the clipboard (docs/CLIPBOARD.md; clip.inc, the get alone): its flavours
; and lengths, CUT, the store that answers (REU: xdos64's cb_ask, API 12
; with RXLIB; else the RAM clip), then its text's first line, 20 at most:
;   CLIP     T 6, E 12 (REU)
;            "HELLO"
CB_SHOW = 20
CLIP_PUT = 0                    ; (only the get: the small copy)
        .include "clip.inc"

clip_rep:
        jsr putsi
        .byte "CLIP     ", 0
        lda #CB_SHOW            ; the text: valid and there
        ldx #'T'
        jsr cl_get
        bcc @ok
        lda cb_hdr+CH_N         ; else the first flavour's (none: empty)
        beq @emp
        cmp #4
        bcs @emp
        lda #0
        ldx cb_hdr+CH_TAB
        jsr cl_get
        bcc @ok
@emp:   lda #<t_empty
        ldy #>t_empty
        jsr puts
        jmp newline
@ok:    ldx #0                  ; T 6, E 12
        ldy #CH_TAB
@f:     stx ci
        sty ai
        cpx #0
        beq :+
        lda #<t_comma
        ldy #>t_comma
        jsr puts
        ldy ai
:       lda cb_hdr,y
        jsr CHROUT
        lda #' '
        jsr CHROUT
        ldy ai
        ldx cb_hdr+1,y
        lda cb_hdr+2,y
        jsr LINPRT
        ldy ai
        iny
        iny
        iny
        ldx ci
        inx
        cpx cb_hdr+CH_N
        bne @f
        lda cb_hdr+CH_FLAG
        and #CHF_CUT
        beq :+
        jsr putsi
        .byte " CUT", 0
:       jsr putsi
        .byte " (", 0
        lda api                 ; the store: xdos64's cb_ask answers with
        cmp #12                 ;  an REU (API 12, RXLIB up)
        bcc @ram
        jsr rx_up
        bne @ram
        lda #<t_reu
        ldy #>t_reu
        bne :+
@ram:   lda #<t_ram
        ldy #>t_ram
:       jsr puts
        lda #')'
        jsr CHROUT
        jsr newline
        lda cb_type             ; the text, when it was T
        cmp #'T'
        bne @r
        lda cb_len
        beq @r
        jsr putsi
        .byte "         ", $22, 0
        ldx #0
:       lda cb_txt,x
        cmp #$0D                ; its first line
        beq :+
        cmp #$C0                ; a shifted letter: as the letter (upper
        bcc @c                  ;  case, as the report's)
        and #$7F
@c:     cmp #$20                ; control characters: a dot
        bcc @dot
        cmp #$80
        bcc @p
        cmp #$A0
        bcs @p
@dot:   lda #'.'
@p:     jsr CHROUT
        inx
        cpx cb_len
        bne :-
:       lda #$22
        jsr CHROUT
        jmp newline
@r:     rts

; cl_get: the flavour X, A bytes at most, from its start, to cb_txt
cl_get: sta cb_max
        lda #0
        sta cb_max+1
        sta cb_off
        sta cb_off+1
        txa
        ldx #<cb_txt
        ldy #>cb_txt
        jmp clip_get



; core_up: carry clear when xdos64's nucleus ("XD") and library ("XU" at
; XU_SIG and at XU_LIB, under the KERNAL) are there: A = the library's
; API; else carry set, A = 0
core_up:
        lda XN_SIG
        cmp #'X'
        bne @no
        lda XN_SIG+1
        cmp #'D'
        bne @no
        lda XU_SIG
        cmp #'X'
        bne @no
        lda XU_SIG+1
        cmp #'U'
        bne @no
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
        bne @no
        cpy #'U'
        bne @no
        lda num
        clc
        rts
@no:    lda #0
        sec
        rts

; drv_rep: the driver slots (driver.inc), with xdos64 0.17 (API 7) and
; later: DRIVERS  BUILT-IN, n LOADED; then a line for each loaded one:
; DRIVER0  DISK 1541, BUSY (DV_KIND's class and kind, DRV_BUSY's bit)
drv_rep:
        lda api
        cmp #7
        bcs :+
        rts
:
        jsr putsi
        .byte "DRIVERS  BUILT-IN", 0
        lda DRV_MAP             ; how many of DRIVER0-3
        ldx #0
        stx ci
        ldy #DRV_N
:       lsr a
        bcc :+
        inc ci
:       dey
        bne :--
        lda DRV_BUSY
        and #DRV_BUILTIN
        beq :+
        lda #<t_busy
        ldy #>t_busy
        jsr puts
:       lda #<t_comma
        ldy #>t_comma
        jsr puts
        ldx ci
        lda #0
        jsr LINPRT
        jsr putsi
        .byte " LOADED", 0
        jsr newline
        ldx #0
@s:     stx si
        lda DRV_MAP
        and bits,x
        beq @n
        jsr putsi
        .byte "DRIVER", 0
        lda si
        ora #'0'
        jsr CHROUT
        jsr putsi
        .byte "  ", 0
        lda si                  ; its header's DV_KIND
        clc
        adc #>DRIVER0
        sta tp+1
        lda #0
        sta tp
        tay
        lda (tp),y
        jsr kind_say
        ldx si
        lda DRV_BUSY
        and bits,x
        beq :+
        lda #<t_busy
        ldy #>t_busy
        jsr puts
:       jsr newline
@n:     ldx si
        inx
        cpx #DRV_N
        bne @s
@r:     rts

; kind_say: A = a DV_KIND: its class's name, and a disk driver's kind
; (KK_; 0, any drive: none)
kind_say:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        and #7
        cmp #5
        bcc :+
        lda #5                  ; (?)
:       clc
        adc #S_CLASS
        tax
        jsr say
        pla
        cmp #$10                ; a disk driver: its kind
        bcs @r
        and #$0F
        beq @r
        pha
        lda #' '
        jsr CHROUT
        pla
        jmp kk_say
@r:     rts

; kk_say: A = a drive's kind (KK_, 0-7; 8 and up: a slot, DRV0-DRV7)
kk_say: cmp #KK_SLOT
        bcc :+
        pha
        jsr putsi
        .byte "DRV", 0
        pla
        and #7
        ora #'0'
        jmp CHROUT
:       clc
        adc #S_KK
        tax
        ; (fall through)

; say: string X of the names' tables
say:    lda s_lo,x
        ldy s_hi,x
        jmp puts

; ---------------------------------------------------------------------------
; KEEP (/K): what the shells and the tiny preferences keep through a
; reset (keep.inc, sys.inc, prefs.inc; docs/PREFERENCES.md, The map)

keep_rep:
        lda #<t_shell           ; SHELL    8:CLI (the one to come back to)
        ldy #>t_shell
        jsr puts
        lda k_sig
        cmp #'S'
        bne @nosh
        lda k_sig+1
        cmp #'H'
        beq :+
@nosh:  jsr putsi
        .byte "NONE (NO SH IN KEEP)", 0
        jsr newline
        jmp @prefs
:       lda k_shdev
        ldx #k_shlen-KEEP
        jsr kname
        jsr newline
        lda k_uplen             ; UP TO    8:UBENCH (the one that started
        beq :+                  ;  it, when one did)
        jsr putsi
        .byte "UP TO    ", 0
        lda k_updev
        ldx #k_uplen-KEEP
        jsr kname
        jsr newline
:       lda #<t_runby           ; RUN BY   BENCH (k_id: the last program's
        ldy #>t_runby           ;  shell)
        jsr puts
        lda k_id
        ldx #S_NONE             ; (0: none)
        cmp #0
        beq @say
        ldx #2
:       cmp ids,x
        beq :+
        dex
        bpl :-
        jsr putc_any            ; (another: its letter)
        jmp @nl
:       txa
        clc
        adc #S_SHELLS
        tax
@say:   jsr say
@nl:    jsr newline
@prefs: lda KEEP_MARK           ; the tiny preferences: "P"
        cmp #'P'
        beq :+
        jsr putsi
        .byte "PREFS    NONE (NO P IN KEEP)", 0
        jsr newline
        jmp @tried
:       lda #<t_start           ; AT START CLI (K2_SHELL)
        ldy #>t_start
        jsr puts
        lda KEEP_PREFS2
        and #K2_SHELL
        bit KEEP_DRIVE          ; (KD_SHELL4)
        bpl :+
        clc
        adc #S_CARDS            ; (and the disk's own)
:       tax
        jsr sayln
        lda #<t_ddrive          ; DRIVE    8 (DEFAULT)
        ldy #>t_ddrive
        jsr puts
        lda KEEP_DRIVE
        and #$0F
        clc
        adc #8
        jsr pdrv
        jsr putsi
        .byte " (DEFAULT)", 13, 0
        lda #<t_drives          ; DRIVES   8:1541 9:? 10:? 11:?
        ldy #>t_drives
        jsr puts
        lda #8
        sta dv
@d:     lda dv
        cmp #8
        beq :+
        lda #' '
        jsr CHROUT
:       ldx dv
        lda #0
        jsr LINPRT
        lda #':'
        jsr CHROUT
        lda dv                  ; its nybble: 8 $0138's low, 9 its high
        and #3
        lsr a
        tax
        lda KEEP_DRIVES,x
        bcc :+
        lsr a
        lsr a
        lsr a
        lsr a
:       and #$0F
        jsr kk_say
        inc dv
        lda dv
        cmp #12
        bne @d
        jsr newline
        lda #<t_turbo           ; TURBO    AUTO, XDOS64 AT START ON
        ldy #>t_turbo
        jsr puts
        lda KEEP_PREFS
        and #KP_TURBO
        clc
        adc #S_TURBO
        tax
        jsr say
        jsr putsi
        .byte ", XDOS64 AT START ", 0
        lda KEEP_PREFS
        and #KP_NOCORE
        jsr offonln
        lda #<t_fx              ; EFFECTS  ON, KICK64 STAY ON
        ldy #>t_fx
        jsr puts
        lda KEEP_DRIVE
        and #KD_NOFX
        jsr offon
        jsr putsi
        .byte ", KICK64 STAY ", 0
        lda KEEP_DRIVE
        and #KD_NOSTAY
        jsr offonln
        lda #<t_kick            ; KICK64   THERE, STAYING (KD_KICK)
        ldy #>t_kick
        jsr puts
        lda KEEP_DRIVE
        and #KD_KICK
        ldx #S_KNOT
        cmp #0
        beq :+
        inx
:       jsr sayln
        lda #<t_cols            ; COLOURS  BORDER 14, BACK 6, TEXT 14
        ldy #>t_cols
        jsr puts
        lda KEEP_COLS
        jsr dec_hi
        jsr putsi
        .byte ", BACK ", 0
        lda KEEP_COLS
        and #$0F
        jsr pdec
        jsr putsi
        .byte ", TEXT ", 0
        lda KEEP_COLS+1
        jsr dec_hi
        jsr newline
        lda #<t_mouse           ; MOUSE    NORMAL, POINTER 1, PORT 1
        ldy #>t_mouse
        jsr puts
        lda KEEP_PREFS2
        lsr a
        lsr a
        and #3
        clc
        adc #S_MSPD
        tax
        jsr say
        jsr putsi
        .byte ", POINTER ", 0
        lda KEEP_COLS+1
        and #$0F
        jsr pdec
        jsr putsi
        .byte ", PORT ", 0
        lda KEEP_PREFS
        asl a                   ; (KP_PORT2: bit 7)
        lda #0
        adc #1
        jsr pdecln
        lda #<t_dclk            ; DBLCLICK NORMAL, REPEAT CURSORS
        ldy #>t_dclk
        jsr puts
        lda KEEP_PREFS2
        lsr a
        lsr a
        lsr a
        lsr a
        and #3
        clc
        adc #S_DCLK
        tax
        jsr say
        jsr putsi
        .byte ", REPEAT ", 0
        lda KEEP_PREFS2
        rol a
        rol a
        rol a
        and #3
        clc
        adc #S_REP
        tax
        jsr sayln
        lda KEEP_PREFS          ; ALSO     BUSY, QUIET, DARK, 80 COL (the
        and #(KP_ACT | KP_QUIET | KP_DARK | KP_80COL)  ; bits set; none:
        beq @tried              ;  no line)
        sta num
        jsr putsi
        .byte "ALSO     ", 0
        lda #0
        sta ci
        ldx #3
@a:     lda num
        and also_b,x
        beq @an
        stx ai
        lda ci
        beq :+
        lda #<t_comma
        ldy #>t_comma
        jsr puts
:       inc ci
        lda ai
        clc
        adc #S_ALSO
        tax
        jsr say
        ldx ai
@an:    dex
        bpl @a
        jsr newline
@tried: lda #<t_xdos            ; XDOS64   TRIED THIS SESSION (KT_XTRIED)
        ldy #>t_xdos
        jsr puts
        lda KEEP_TINY
        and #KT_XTRIED
        ldx #S_XNOT
        cmp #0
        beq :+
        inx
:       ; (fall through)
sayln:  jsr say
        jmp newline

; kname: A = a drive, X = a name's length in KEEP (its name after it):
; " 8:NAME" (pdrv), ":*" when the length is 0
kname:  stx ai
        jsr pdrv
        lda #':'
        jsr CHROUT
        ldx ai
        lda KEEP,x
        bne :+
        lda #'*'
        jmp CHROUT
:       cmp #K_NAME+1
        bcc :+
        lda #K_NAME
:       sta ci
:       inx
        lda KEEP,x
        jsr putc_any
        dec ci
        bne :-
        rts

; offon: A = an "off" bit: 0 ON, else OFF; offonln: and a new line
offonln:
        jsr offon
        jmp newline
offon:  ldx #S_ON
        cmp #0
        beq :+
        inx
:       jmp say

; dec_hi: A's high nybble, in decimal; pdec: A; pdecln: and a new line
dec_hi: lsr a
        lsr a
        lsr a
        lsr a
pdec:   tax
        lda #0
        jmp LINPRT
pdecln: jsr pdec
        jmp newline

; pdrv: drive A right-aligned in two, " 8" to "30", so drives one under
; another line up (the user, 2026-12-20: "align device numbers 8,9,10,11
; on the right side so that they look nicer")
pdrv:   cmp #10
        bcs pdec
        pha
        lda #' '
        jsr CHROUT
        pla
        jmp pdec

; the program cache's list (xdos64.s: XL_, XE_); where it is: ultapi.inc's
; rxc_pg, rxc_ok, RX_CODE
XL_N     = 0                    ; the block's pages (0: no cache)
XE_NLEN  = 16                   ; an entry's name's length (0: none)

; kept: the REU's kept blocks (reulist.inc: rl_read, rl_block; rlast the
; REU's last bank), a line each, and the program cache when xdos64 (API 5
; and later) is up
kept:   lda rlast
        jsr rl_read
        bcc :+
        lda #<t_kept
        ldy #>t_kept
        jsr puts
        jsr putsi
        .byte "NOTHING (NO EBR)", 0
        jmp newline
:       ldx #0
@b:     stx si
        jsr rl_block
        bcs @n
        sta ci                  ; KEPT     CLI, 42 PAGES
        lda #<t_kept
        ldy #>t_kept
        jsr puts
        lda rl_name
        sta tp
        lda rl_name+1
        sta tp+1
        ldy #0
:       lda (tp),y
        jsr putc_any
        iny
        cpy ci
        bne :-
        lda #<t_comma
        ldy #>t_comma
        jsr puts
        lda rl_pages
        jsr pdec
        lda #<t_pages
        ldy #>t_pages
        jsr puts
        lda rl_kind             ; a driver: its class and kind
        cmp #$FF
        beq :+
        lda #<t_comma
        ldy #>t_comma
        jsr puts
        lda rl_kind
        jsr kind_say
:       jsr newline
@n:     ldx si
        inx
        cpx #7
        bne @b
        lda api                 ; the program cache: its list, RXLIB's
        cmp #5                  ;  last page in the REU
        bcc @r0
        lda rxc_ok
        cmp #1
        beq :+
@r0:    rts
:       jsr putsi
        .byte "CACHE    ", 0
        lda #<xlist
        sta REU_C64
        lda #>xlist
        sta REU_C64+1
        lda rxc_pg+1
        sta REU_BANK
        lda rxc_pg
        clc
        adc #RX_CODE-1
        ldx #0
        ldy #1
        jsr rl_dma
        lda xlist+XL_N          ; its pages: 0, no cache
        bne :+
        lda #<t_none
        ldy #>t_none
        jsr puts
        jmp newline
:       ldx #32                 ; the entries kept: a name's length
        ldy #0
:       lda xlist+XE_NLEN,x
        beq :+
        iny
:       txa
        clc
        adc #32
        tax
        bne :--
        tya
        pha
        jsr pdec
        jsr putsi
        .byte " PROGRAM", 0
        pla
        cmp #1
        beq :+
        lda #'S'
        jsr CHROUT
:       jsr putsi
        .byte " KEPT (", 0
        lda xlist+XL_N
        jsr pdec
        lda #<t_pages
        ldy #>t_pages
        jsr puts
        lda #')'
        jsr CHROUT
        jmp newline
@r:     rts

RL_EBR = ebr
        .include "reulist.inc"


; ---------------------------------------------------------------------------
; An Ultimate: the command interface's answers

ultimate:
        jsr putsi
        .byte "ULTIMATE ", 0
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
        lda uci_kind            ; a U64: its turbo registers (turbo.inc,
        cmp #MK_U64             ;  0.15)
        bne @fw
        lda #<t_turbo
        ldy #>t_turbo
        jsr puts
        jsr tb_find
        ldx #<t_tboff
        ldy #>t_tboff
        bcc :+
        ldx #<t_tbslow
        ldy #>t_tbslow
        cmp #0
        beq :+
        ldx #<t_tbfast
        ldy #>t_tbfast
:       txa
        jsr puts
        jsr newline
@fw:    jsr firmware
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
        lda #0
        cpx #1                  ; (HWINFO, the first: hex)
        bcs :+
        lda #1
:       sta ahex
        ldy uc_len,x
        lda ptr
        ldx ptr+1
        jsr uci_cmd
        jsr answer
        ldx ci
        inx
        cpx #NUC_CMDS
        bne @c
        lda #0
        sta ahex
        rts

; firmware: no command gives the firmware's version, so it is told by
; what it has: the software IEC target's GET_FATNAME, from 3.15 on (an
; older one answers $01 alone, as to any command it does not know; 3.15
; never answers it so)
firmware:
        jsr putsi
        .byte "FIRMWARE ", 0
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

; answer: the last command's answer: its data (as text, codes below $20 in
; hex; HWINFO's all in hex: ahex), its status when that is not OK or there
; is no data (0.22: shorter lines), or "NO ANSWER" (carry set)
answer: bcc :+
        lda #<t_noans
        ldy #>t_noans
        jsr puts
        jmp newline
:       lda uci_n
        beq @st
        lda uci_sn              ; "00,OK": the data alone
        beq @data
        lda uci_st
        cmp #'0'
        bne @st
        cmp uci_st+1
        beq @data
@st:    ldx #0
:       cpx uci_sn
        beq :+
        lda uci_st,x
        jsr putc_any
        inx
        bne :-
:       lda uci_n
        beq @r
        jsr newline
        jsr putsi
        .byte "          ", 0
@data:  ldx #0
@more:  cpx uci_n
        beq @r
        lda uci_buf,x
        ldy ahex
        beq @c
        cpx #14                 ; (a second line, under the first)
        bne :+
        pha
        stx ch
        jsr newline
        jsr putsi
        .byte "          ", 0
        ldx ch
        pla
:       jsr hex2
        jmp @nx
@c:     jsr putc_any
@nx:    inx
        bne @more
@r:     jmp newline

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
        jsr putsi
        .byte "         NEEDS FIRMWARE 3.15 OR LATER", 0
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
        jsr putsi
        .byte "DRIVES", 13, 0
@d:     jsr there
        bcs @next
        lda dv
        jsr pdrv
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

; status: drive dv's status line, printed ("NO ANSWER" if none); a
; ",00,00" at its end says nothing: not shown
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
        lda #0
        sta ci
:       jsr CHRIN
        sta ch
        jsr READST
        bne :+
        lda ch
        cmp #$0D
        beq :+
        ldx ci
        cpx #80                 ; (longer: no more of it)
        bcs :-
        sta uci_buf,x
        inc ci
        bne :-
:       jsr CLRCHN
        lda #15
        jsr CLOSE
        lda ci                  ; its end
        sec
        sbc #6
        bcc @out
        sta ai
        tax
        ldy #0
:       lda uci_buf,x
        cmp t_00,y
        bne @out
        inx
        iny
        cpy #6
        bne :-
        lda ai
        sta ci
@out:   ldx #0
:       cpx ci
        beq :+
        lda uci_buf,x
        jsr CHROUT
        inx
        bne :-
:       jmp newline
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

; putsi: the string after the JSR (its 0 ends it), then on after it
putsi:  pla
        sta tp
        pla
        sta tp+1
        ldy #1
:       lda (tp),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       tya                     ; (the 0's address: RTS goes on after it)
        clc
        adc tp
        tax
        lda #0
        adc tp+1
        pha
        txa
        pha
        rts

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

; cap_name: the saved file's name (ai: t_inf's or t_crf's offset)
cap_name:
        ldx ai
        lda t_inf,x
        sta tp
        lda t_inf+1,x
        sta tp+1
        lda t_inf+2,x
        sta ci
        ldy #0
:       lda (tp),y
        jsr CHROUT
        iny
        cpy ci
        bne :-
        rts

; ---------------------------------------------------------------------------
; /C: the crash log (xdos64's crash record, two pages in the REU: cr_ask)

crash:  jsr putsi
        .byte "CRASH LOG", 13, 0
        jsr core_up
        bcs @none
        cmp #10                 ; API 10: xdos64 0.21
        bcc @none
        lda #CRA_REC
        ldx #<crec
        ldy #>crec
        jsr cr_call
        bcc :+
@none:  jsr putsi
        .byte "NONE (XDOS64 0.21 AND AN REU)", 13, 0
        rts
:       jsr putsi               ; LAST     HELLO, 8, #12, 0:01:02
        .byte "LAST     ", 0
        ldx #0
        jsr c_one
        jsr putsi               ;          BACK $80 / RUNNING / LOST
        .byte "         ", 0
        lda crec+CR_STATE
        cmp #CRS_BACK
        bne @nb
        jsr putsi
        .byte "BACK, ", 0
        lda crec+CR_HOW
        jsr hex8
        jmp @kp
@nb:    ldx #<t_run
        ldy #>t_run
        cmp #CRS_RUN
        beq :+
        ldx #<t_lost
        ldy #>t_lost
        cmp #CRS_LOST
        beq :+
        ldx #<t_none
        ldy #>t_none
:       txa
        jsr puts
@kp:    jsr newline
        ldx #0                  ; KEEP at its start ($0110, 47 bytes)
@k:     txa
        and #15
        bne :+
        lda #'K'                ; K10 0123... (36 columns)
        jsr CHROUT
        txa
        clc
        adc #<KEEP
        jsr hex2
        lda #' '
        jsr CHROUT
:       lda crec+CR_KEEP,x
        jsr hex2
        inx
        txa
        and #15
        bne :+
        jsr newline
:       cpx #47
        bne @k
        jsr newline
        lda #CRA_LOG            ; the log: the newest first
        ldx #<clog
        ldy #>clog
        jsr cr_call
        jsr putsi
        .byte "DID NOT RETURN: ", 0
        lda crec+CR_LOGN
        jsr pdec
        jsr newline
        lda crec+CR_LOGN
        beq @e
        sta si
        ldx crec+CR_NEXT
@l:     dex
        txa
        and #7
        sta ci
        asl a
        asl a
        asl a
        asl a
        asl a
        tax
        ldy #0
:       lda clog,x
        sta crec,y
        inx
        iny
        cpy #32
        bne :-
        lda #' '
        jsr CHROUT
        ldx #0
        jsr c_one
        ldx ci
        dec si
        bne @l
@e:     lda erasef
        beq @r
        lda #CRA_CLEAR
        jsr cr_call
        jsr putsi
        .byte "LOG EMPTIED", 13, 0
@r:     rts

; c_one: crec's name, drive, start number, time: NAME, 8, #12, 1:02:03
c_one:  ldx #0
:       cpx crec+CR_NLEN
        beq :+
        lda crec+CR_NAME,x
        jsr CHROUT
        inx
        bne :-
:       lda #<t_comma
        ldy #>t_comma
        jsr puts
        lda crec+CR_DRIVE
        jsr pdec
        jsr putsi
        .byte ", #", 0
        lda crec+CR_COUNT+1
        ldx crec+CR_COUNT
        jsr LINPRT
        lda #<t_comma
        ldy #>t_comma
        jsr puts
        ldx #2                  ; the jiffy clock as H:MM:SS
:       lda crec+CR_TIME,x
        sta cdiv,x
        dex
        bpl :-
        jsr c_div               ; (the jiffies)
        jsr c_div
        pha                     ; the seconds
        jsr c_div
        pha                     ; the minutes
        lda cdiv+2
        jsr pdec                ; the hours (under 24)
        pla
        jsr c_two
        pla
        jsr c_two
        jmp newline
c_two:  pha
        lda #':'
        jsr CHROUT
        pla
        cmp #10
        bcs :+
        pha
        lda #'0'
        jsr CHROUT
        pla
:       jmp pdec

; c_div: cdiv (3 bytes, high first) / 60, the remainder in A
c_div:  lda #0
        ldy #24
@b:     asl cdiv+2
        rol cdiv+1
        rol cdiv
        rol a
        cmp #60
        bcc :+
        sbc #60
        inc cdiv+2
:       dey
        bne @b
        rts

; cr_call: xdos64's cr_ask (A, X/Y) through the stub
cr_call:
        pha
        lda #uf_cr_ask
        sta XFN
        pla
        jmp XSTUB

        .include "args.inc"
        .include "prefs.inc"    ; (the KP_ KD_ K2_ names)

; ---------------------------------------------------------------------------
; The arguments: IMAGE,/F,/D (a_at: where the name starts, 0 none)

args:   jsr args_mask           ; /F /D anywhere (common/args.inc)
        arg_test 'F'
        sta cap
        arg_test 'D'
        sta dreset
        arg_test 'K'
        sta keepf
        arg_test 'C'
        sta crashf
        arg_test 'E'
        sta erasef
        lda #0
        sta a_at
        bit BUF                 ; a token: run from BASIC, no arguments
        bmi @r
        ldy COUNT
        jsr args_word           ; IMAGE: the first other word (quoted:
        beq @r                  ;  without its quotes), a $00 after it
        stx a_at                ;  for mount_test
        ldy ag_we
        lda #0
        sta BUF,y
@r:     rts

        .include "uci.inc"
        .include "turbo.inc"

        .segment "RODATA"
; CAP_TYPE's bits and CM_C128, printed from the last to the first
mt_bit:    .byte CT_FAST, CT_TC64, CT_ULTC, CT_SX64, CM_C128, CT_U64, CT_C65
NMT = * - mt_bit
mt_lo:     .byte <t_fast, <t_tc64, <t_ult2, <t_sx64, <t_c128, <t_u64, <t_m65
mt_hi:     .byte >t_fast, >t_tc64, >t_ult2, >t_sx64, >t_c128, >t_u64, >t_m65
t_comma:   .byte ", ", 0
t_run:     .byte "RUNNING (OR NOT BACK YET)", 0
t_lost:    .byte "DID NOT RETURN", 0
t_c128:    .byte "C128 IN C64 MODE", 0
t_sx64:    .byte "SX-64", 0
t_u64:     .byte "ULTIMATE 64", 0
t_ult2:    .byte "ULTIMATE II", 0
t_m65:     .byte "MEGA65 OR C65", 0
t_tc64:    .byte "TURBO CHAMELEON", 0
t_fast:    .byte "FAST", 0
t_kernal:  .byte 13, "KERNAL   ", 0
krev_b:    .byte $AA, $00, $03, $43, $64
NKREV = 5
krev_lo:   .byte <t_r1, <t_r2, <t_r3, <t_sx, <t_4064
krev_hi:   .byte >t_r1, >t_r2, >t_r3, >t_sx, >t_4064
t_r1:      .byte "REV 1", 0
t_r2:      .byte "REV 2", 0
t_r3:      .byte "REV 3", 0
t_sx:      .byte "SX-64", 0
t_4064:    .byte "4064", 0
t_jname:   .byte "JIFFY"
t_pal:     .byte "PAL, ", 0
t_ntsc:    .byte "NTSC, ", 0
t_6581:    .byte "6581", 0
t_8580:    .byte "8580", 0
t_none:    .byte "NONE", 0
t_empty:   .byte "EMPTY", 0
t_reu:     .byte "REU", 0
t_ram:     .byte "RAM", 0
t_ebr:     .byte "XEBR"
t_xdos:    .byte "XDOS64   ", 0
t_nouci:   .byte "NO COMMAND INTERFACE", 0
t_fwnew:   .byte "3.15 OR LATER (GET_FATNAME)", 0
t_fwold:   .byte "BEFORE 3.15 (NO GET_FATNAME)", 0
t_fwunk:   .byte "UNKNOWN (IEC DRIVE OFF?)", 0
t_kinds:   .byte "C64U64U2 ULT"
t_iecid:   .byte ", IEC DRIVE ", 0
t_u1:      .byte " HWINFO   ", 0
t_u2:      .byte " DOS ID   ", 0
t_u3:      .byte " DOS PATH ", 0
t_u4:      .byte " IEC ID   ", 0
t_00:      .byte ",00,00"
t_noans:   .byte "NO ANSWER", 0
t_m1:      .byte "MOUNT 1 FATNAME ", 0
t_m2:      .byte "MOUNT 2 CD      ", 0
t_m3:      .byte "MOUNT 3 MOUNT   ", 0
; INFO /K and the drivers, the kept blocks
t_busy:    .byte " (BUSY)", 0
t_shell:   .byte "SHELL    ", 0
t_runby:   .byte "RUN BY   ", 0
t_start:   .byte "AT START ", 0
t_ddrive:  .byte "DRIVE    ", 0
t_drives:  .byte "DRIVES   ", 0
t_turbo:   .byte "TURBO    ", 0
t_tboff:   .byte "ENABLE TURBO REGS IN U64 MENU", 0
t_tbslow:  .byte "ON, 1 MHZ NOW", 0
t_tbfast:  .byte "ON, FAST NOW", 0
t_fx:      .byte "EFFECTS  ", 0
t_kick:    .byte "KICK64   ", 0
t_cols:    .byte "COLOURS  BORDER ", 0
t_mouse:   .byte "MOUSE    ", 0
t_dclk:    .byte "DBLCLICK ", 0
t_kept:    .byte "KEPT     ", 0
t_pages:   .byte " PAGES", 0
ids:       .byte "MUA"              ; k_id: Bench, imon, CLI (SHELL_ID)
bits:      .byte $01, $02, $04, $08
also_b:    .byte KP_80COL, KP_DARK, KP_QUIET, KP_ACT
; the names (say: X)
S_SHELLS = 0
S_TURBO  = 4
S_MSPD   = 8
S_DCLK   = 12
S_REP    = 16
S_ON     = 20
S_KNOT   = 22
S_XNOT   = 24
S_CLASS  = 26
S_KK     = 32
S_ALSO   = 40
S_CARDS  = 44
        .assert S_SHELLS = 0, error, "INFO: the shells' names"
S_NONE   = 39                   ; (n_none)
s_lo:   .byte <n_bench, <n_imon, <n_cli, <n_other
        .byte <t_off, <n_auto, <n_on, <n_q
        .byte <n_normal, <n_fast, <n_faster, <n_slow
        .byte <n_normal, <n_long, <n_longer, <n_short
        .byte <n_cursors, <n_all, <t_none, <n_q
        .byte <n_on, <t_off
        .byte <n_knot, <n_kthere
        .byte <n_xnot, <n_xtried
        .byte <n_disk, <n_screen, <n_pointer, <n_sound, <t_reuc, <n_q
        .byte <n_q, <n_1541, <n_1571, <n_1581, <n_sd2i, <n_cmd, <n_uiec, <n_none
        .byte <n_80col, <n_dark, <n_quiet, <n_busy, <n_cards, <n_chk
s_hi:   .byte >n_bench, >n_imon, >n_cli, >n_other
        .byte >t_off, >n_auto, >n_on, >n_q
        .byte >n_normal, >n_fast, >n_faster, >n_slow
        .byte >n_normal, >n_long, >n_longer, >n_short
        .byte >n_cursors, >n_all, >t_none, >n_q
        .byte >n_on, >t_off
        .byte >n_knot, >n_kthere
        .byte >n_xnot, >n_xtried
        .byte >n_disk, >n_screen, >n_pointer, >n_sound, >t_reuc, >n_q
        .byte >n_q, >n_1541, >n_1571, >n_1581, >n_sd2i, >n_cmd, >n_uiec, >n_none
        .byte >n_80col, >n_dark, >n_quiet, >n_busy, >n_cards, >n_chk
        .assert s_hi - s_lo = S_ALSO + 6, error, "INFO: the names' tables"
n_bench:   .byte "BENCH", 0
n_imon:    .byte "IMON", 0
n_cli:     .byte "CLI", 0
n_other:   .byte "DESK", 0
n_cards:   .byte "CARDS", 0
n_chk:     .byte "THE DISK'S OWN", 0
t_off:     .byte "OFF", 0
n_auto:    .byte "AUTO", 0
n_on:      .byte "ON", 0
n_q:       .byte "?", 0
n_normal:  .byte "NORMAL", 0
n_fast:    .byte "FAST", 0
n_faster:  .byte "FASTER", 0
n_slow:    .byte "SLOW", 0
n_long:    .byte "LONG", 0
n_longer:  .byte "LONGER", 0
n_short:   .byte "SHORT", 0
n_cursors: .byte "CURSORS", 0
n_all:     .byte "ALL", 0
n_knot:    .byte "NOT THERE", 0
n_kthere:  .byte "THERE, STAYING", 0
n_xnot:    .byte "NOT TRIED AT A START", 0
n_xtried:  .byte "TRIED AT A START", 0
n_disk:    .byte "DISK", 0
n_screen:  .byte "SCREEN", 0
n_pointer: .byte "POINTER", 0
n_sound:   .byte "SOUND", 0
t_reuc:    .byte "REU", 0
n_1541:    .byte "1541", 0
n_1571:    .byte "1571", 0
n_1581:    .byte "1581", 0
n_sd2i:    .byte "SD2I", 0
n_cmd:     .byte "CMD", 0
n_uiec:    .byte "UIEC", 0
n_none:    .byte "NONE", 0
n_80col:   .byte "80 COL", 0
n_dark:    .byte "DARK", 0
n_quiet:   .byte "QUIET", 0
n_busy:    .byte "BUSY", 0
t_inf:     .byte <t_inn, >t_inn, 8      ; (cap_save: the name, its length)
t_crf:     .byte <t_crn, >t_crn, 12
t_inn:     .byte "INFO.TXT"
t_crn:     .byte "CRASHLOG.TXT"
t_sw:      .byte ",S,W"

        .segment "BSS"
sp_save: .res 1
home:    .res 1
cap:     .res 1
dreset:  .res 1                 ; /D: reset each drive (UJ)
keepf:   .res 1                 ; /K: only what is kept
crashf:  .res 1                 ; /C: the crash log
erasef:  .res 1                 ; /E: (with /C) the log emptied
crec:    .res 79                ; (crash: the record, CR_N)
clog = xlist                    ; (crash: the log's page)
cdiv:    .res 3
api:     .res 1                 ; the library's API (0: no xdos64)
cb_txt:  .res CB_SHOW           ; (clip_rep: the text's start)
xlist:   .res 256           ; the program cache's list (RX_LIST's copy)
a_at:    .res 1
cap_old: .res 2
cap_y:   .res 1
lmax:    .res 2
si:      .res 1
nsid:    .res 1
sf_v:    .res SF_VARS       ; (sidfind.inc)
num:     .res 2
rlast:   .res 1
ebr:     .res 256           ; the REU's last page (the EBR)
ahex:   .res 1                  ; (answer) 1: the data in hex
ci:      .res 1
ai:      .res 1
dv:      .res 1
wt:      .res 1
ch:      .res 1
m_len:   .res 1
m_name:  .res UCI_BUF
ucmd:    .res 96
