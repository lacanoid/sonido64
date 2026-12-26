; ===========================================================================
; ultspeed.s - ULTSPEED: is the Ultimate's own file access worth building
; into the file API (docs/FILEAPI.md, Next)? The same 16 KB, on its
; software IEC drive through the KERNAL and through the command interface's
; DOS target: written, read, read at the U64's turbo, loaded straight into
; the REU. Each time in milliseconds (CIA 2's timers), bytes a second, and
; whether every byte was right. The report is sent as ULTSPEED-REL-nnn.TXT
; (usave.inc). On the DEV disks (make u64) only. Its own files,
; ULTSPEED.TMP on the drive and in /SD/RUN64/RESULTS, are deleted again.
; The DOS target (the Ultimate's manual, "Ultimate DOS Target"):
;   $04 READ_DATA  length (2): packets of up to 512 bytes, no status text
;                  unless it fails; a short one or the length ends it
;   $05 WRITE_DATA 0 0, the bytes (up to 512)
;   $21 LOAD_REU   address (4), length (4): the open file, from its place
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "caps.inc"
        .include "release.inc"          ; RUN64_RELEASE
US_HAVEREL = 1

.define UP_VERSION "0.01"

TBUF     = $2000                 ; the test's bytes
KEPT    = $6000                 ; what the REU had where the test loads
PAGES   = $40
ROUNDS  = 4                     ; READ TURBO: so many times

CIA2_TA  = $DD04                ; CIA 2's timers: A the cycles, B its
CIA2_TB  = $DD06                ;  underflows
CIA2_ICR = $DD0D
CIA2_CRA = $DD0E
CIA2_CRB = $DD0F

        .segment "ZEROPAGE"
uci_ptr: .res 2                 ; (uci.inc)
tp:      .res 2
bp:      .res 2

        .segment "LOADADDR"
        .word $0801
        .segment "EXEHDR"
        prog_info "+PNCEIKT #T"

        .segment "CODE"
        jmp start

.macro say text                 ; the text, on the screen and in the report
        jsr outs
        .byte text, 0
.endmacro

        .include "usave.inc"
        .include "turbo.inc"
det_p = tp
        .include "detect.inc"

start:  lda #<rep
        sta rp
        lda #>rep
        sta rp+1
        lda #0
        jsr SETMSG
        lda #147
        jsr CHROUT
        say "ULTSPEED "
        say UP_VERSION
        say ": ULTIMATE FILE ACCESS"
        jsr crlf
        jsr uci_detect
        lda uci_kind
        bne :+
        say "NO COMMAND INTERFACE: AN ULTIMATE"
        jsr crlf
        say "WITH IT ENABLED IN ITS MENU IS NEEDED"
        jmp crlf
:       lda CIA2_CRA            ; CIA 2's timers: kept, no NMIs
        sta old_cra
        lda CIA2_CRB
        sta old_crb
        lda #$7F
        sta CIA2_ICR
        lda #0
        sta has_t
        jsr tb_find             ; the turbo: to be had? 1 MHz for now
        sta old_t
        bcc :+
        inc has_t
        lda #0
        sta TB_REG
:       jsr det_reu
        lda #0
        bcs :+
        lda #1
:       sta has_r
        say "TURBO "
        lda has_t
        jsr yesno
        say ", REU "
        lda has_r
        jsr yesno
        say ", DRIVE "
        lda UCI_IEC_ID
        sta dv
        jsr there
        lda #0
        rol a
        eor #1
        sta has_d
        bne :+
        say "OFF"
        jmp @hd
:       lda dv
        jsr dec8
@hd:    jsr crlf
        jsr crlf
        say "16 KB           MS       B/S"
        jsr crlf

; the software IEC drive, through the KERNAL
        lda has_d
        bne :+
        jmp @ult
:       jsr scratch
        jsr pattern
        jsr t_start
        lda #dn_len
        ldx #<dname
        ldy #>dname
        jsr setf
        lda #<TBUF
        sta tp
        lda #>TBUF
        sta tp+1
        lda #tp
        ldx #<(TBUF+PAGES*256)
        ldy #>(TBUF+PAGES*256)
        jsr SAVE
        jsr t_stopc
        say "DRIVE SAVE  "
        jsr result_w
        jsr clear
        jsr t_start
        lda #dn_len
        ldx #<dname
        ldy #>dname
        jsr setf
        lda #0
        ldx #<TBUF
        ldy #>TBUF
        jsr LOAD
        jsr t_stopc
        say "DRIVE LOAD  "
        jsr result
        jsr clear
        jsr t_start
        jsr bytes
        jsr t_stopc
        say "DRIVE CHRIN "
        jsr result
        jsr where
        jsr scratch

; the DOS target
@ult:   jsr folder
        bcc :+
        say "NO /SD/RUN64/RESULTS: "
        jsr ustat
        jmp done
:       jsr pattern
        jsr t_start
        jsr u_write
        jsr t_stopc
        say "ULT WRITE   "
        jsr result_w
        jsr t_start
        lda #$01
        jsr u_open
        php
        jsr u_close
        plp
        jsr t_stopc
        say "ULT OPEN    "
        lda #0
        jsr res_n
        jsr clear
        jsr t_start
        jsr u_read
        jsr t_stopc
        say "ULT READ    "
        jsr result
        lda has_t
        beq @reu
        lda #0                  ; at the turbo, ROUNDS times: each checked
        sta badn
        sta tsum
        sta tsum+1
        sta tsum+2
        sta tsum+3
        lda #ROUNDS
        sta rnd
@tl:    jsr clear
        lda #15
        sta TB_REG
        jsr t_start
        jsr u_read
        jsr t_stopc
        lda #0
        sta TB_REG
        jsr check
        bcc :+
        inc badn
:       clc
        ldx #0
        ldy #4
:       lda tsum,x
        adc cyc,x
        sta tsum,x
        inx
        dey
        bne :-
        dec rnd
        bne @tl
        ldx #3
:       lda tsum,x
        sta cyc,x
        dex
        bpl :-
        say "TURBO READ4 "
        lda #ROUNDS
        jsr res_n
        lda badn
        jsr okbad
@reu:   lda has_r
        beq @del
        jsr reu_keep
        jsr clear
        jsr t_start
        jsr u_reu
        jsr t_stopc
        jsr reu_back
        say "ULT TO REU  "
        jsr result
@del:   ldy #2                  ; its file away
        jsr u_name
        lda #$09
        jsr us_cmd
done:   lda old_t               ; the speed, the timers as they were
        ldx has_t
        beq :+
        sta TB_REG
:       lda old_cra
        and #$EE
        sta CIA2_CRA
        lda old_crb
        and #$EE
        sta CIA2_CRB
        lda #<sname             ; the report, sent
        ldx #>sname
        ldy #sn_len
        jsr us_send
        php
        jsr crlf
        plp
        bcs @ns
        say "SENT: "
        ldx #0
:       lda us_fn,x
        jsr out
        inx
        cpx us_fnl
        bcc :-
        jmp crlf
@ns:    say "NOT SENT: "
; ustat: the Ultimate's status text, a new line
ustat:  ldx #0
:       cpx uci_sn
        beq crlf
        lda uci_st,x
        jsr out
        inx
        bne :-
crlf:   lda #13
        jmp out

; ---------------------------------------------------------------------------
; The drive

there:  lda dv                  ; carry clear: drive dv answers
        cmp #8
        bcc @no
        cmp #31
        bcs @r
        lda #0
        sta STATUS
        lda dv
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a
@r:     rts
@no:    sec
        rts

; setf: the file name A, X/Y; file 1, the drive, secondary 0
setf:   jsr SETNAM
        lda #1
        ldx dv
        ldy #0
        jmp SETLFS

; scratch: our own file off the drive, its answer read
scratch:
        lda #sc_len
        ldx #<scname
        ldy #>scname
        jsr SETNAM
        lda #15
        ldx dv
        tay
        jsr SETLFS
        jsr OPEN
        bcs :++
        ldx #15
        jsr CHKIN
        bcs :++
:       jsr CHRIN
        jsr READST
        beq :-
:       jsr CLRCHN
        lda #15
        jmp CLOSE

; bytes: the file read a byte at a time, as programs do; the two of its
; address first. Carry set: an error
bytes:  lda #dr_len
        ldx #<drname
        ldy #>drname
        jsr SETNAM
        lda #2
        ldx dv
        tay
        jsr SETLFS
        jsr OPEN
        bcs @e
        ldx #2
        jsr CHKIN
        bcs @e
        jsr CHRIN
        jsr CHRIN
        jsr bstart
        ldy #0
@b:     sty by
        jsr CHRIN
        ldy by
        sta (bp),y
        jsr READST
        bne @end                ; (the last byte, or an error: checked)
        iny
        bne @b
        inc bp+1
        lda bp+1
        cmp #>TBUF+PAGES
        bcc @b
@end:   clc
@e:     php
        jsr CLRCHN
        lda #2
        jsr CLOSE
        plp
        rts

; where: the drive's file in the Ultimate's file system, as GET_FATNAME
; (the software IEC target, firmware 3.15 on) gives it
where:  jsr uci_wait_idle
        lda #<fatc
        ldx #>fatc
        ldy #ft_len
        jsr uci_cmd
        bcs @r
        say "PATH "
        ldx #0
        lda uci_n
        bne @p
        jmp ustat
@p:     lda uci_buf,x
        jsr out
        inx
        cpx uci_n
        bcc @p
        jmp crlf
@r:     rts

; ---------------------------------------------------------------------------
; The DOS target (usave.inc's us_cmd, target 2)

; folder: /SD/RUN64/RESULTS made when missing, and gone into
folder: ldx #0
        lda #$16                ; CREATE_DIR /SD/RUN64, then with RESULTS
        jsr fcmd
        ldx #1
        lda #$16
        jsr fcmd
        ldx #1
        lda #$11                ; CHANGE_DIR
; fcmd: command A with us_dir, all of it (X 1) or without its last part
fcmd:   pha
        ldy #0
:       lda us_dir,y
        beq :+
        sta us_cbuf+2,y
        iny
        bne :-
:       cpx #0
        bne :++
:       dey                     ; (back to the last "/")
        lda us_dir,y
        cmp #'/'
        bne :-
:       lda #0
        sta us_cbuf+2,y
        iny
        iny
        iny
        pla
        jmp us_cmd

; u_name: our file's name into us_cbuf from Y, $00; Y the length
u_name: ldx #$FF
:       inx
        lda uname,x
        sta us_cbuf,y
        iny
        cmp #0
        bne :-
        rts

; u_open: our file, attributes A ($01 read, $0E write, made anew)
u_open: sta us_cbuf+2
        ldy #3
        jsr u_name
        lda #$02
        jmp us_cmd

u_close:
        ldy #2
        lda #$03
        jmp us_cmd

; u_write: the 16 KB written, 512 bytes a command. Carry set: refused
u_write:
        lda #$0E
        jsr u_open
        bcs @r
        jsr bstart
@c:     jsr uci_wait_idle
        bcs @e
        lda #US_TARGET
        sta UCI_CMD
        lda #$05
        sta UCI_CMD
        lda #0
        sta UCI_CMD
        sta UCI_CMD
        ldx #2
        tay
:       lda (bp),y
        sta UCI_CMD
        iny
        bne :-
        inc bp+1
        dex
        bne :-
        lda #UCI_PUSH
        sta UCI_CTRL
        jsr uci_answer
        bcs @e
        lda uci_sn              ; (quiet, or "00,OK")
        beq :+
        lda uci_st
        cmp #'0'
        bne @e
        lda uci_st+1
        cmp #'0'
        bne @e
:       lda bp+1
        cmp #>TBUF+PAGES
        bcc @c
        jmp u_close
@e:     jsr u_close
        sec
@r:     rts

; u_read: opened, the 16 KB read, closed. Carry set: refused, no answer
u_read: lda #$01
        jsr u_open
        bcs @r
        jsr bstart
        jsr uci_wait_idle
        bcs @r
        ldx #0
:       lda rdc,x
        sta UCI_CMD
        inx
        cpx #4
        bcc :-
        lda #UCI_PUSH
        sta UCI_CTRL
@pk:    jsr uci_wait            ; a packet
        bcs @lost
        ldy bp                  ; (bp's low byte in Y, 0 in its place)
        lda #0
        sta bp
@b:     lda UCI_STATUS
        bpl @pe
        lda UCI_DATA
        sta (bp),y
        iny
        bne @b
        inc bp+1
        lda bp+1                ; (never past the buffer)
        cmp #>TBUF+PAGES
        bcc @b
        lda #>TBUF+PAGES-1
        sta bp+1
        bne @b
@pe:    sty bp
        lda UCI_STATUS
        and #UCI_STATE
        tax
:       bit UCI_STATUS          ; (a status text: an error; the check
        bvc :+                  ;  finds it)
        lda UCI_STAT
        jmp :-
:       lda #UCI_ACCEPT
        sta UCI_CTRL
        cpx #UCI_STATE          ; more to come?
        beq @pk
        jmp u_close
@lost:  lda #UCI_ABORT
        sta UCI_CTRL
        jsr uci_wait_idle
        jsr u_close
        sec
@r:     rts

; u_reu: the file straight into the REU's bank 0, then to TBUF by DMA
u_reu:  lda #$01
        jsr u_open
        bcs @r
        ldx #7
:       lda reuc,x
        sta us_cbuf+2,x
        dex
        bpl :-
        ldy #10
        lda #$21
        jsr us_cmd
        php
        jsr u_close
        plp
        bcs @r
        lda #>TBUF
        ldx #$91
        jsr reu_dma
        clc
@r:     rts

reu_keep:                       ; the REU's own 16 KB there: kept, put back
        lda #>KEPT
        ldx #$91
        bne reu_dma
reu_back:
        ldx #$90
        lda #>KEPT
; reu_dma: 16 KB between page A and the REU's start, X the command
reu_dma:
        sta REU_C64+1
        lda #0
        sta REU_C64
        sta REU_ADDR
        sta REU_ADDR+1
        sta REU_BANK
        sta REU_LEN
        sta REU_ACR
        lda #PAGES
        sta REU_LEN+1
        php
        sei
        stx REU_CMD
        plp
        rts

; ---------------------------------------------------------------------------
; The bytes: each its address's low byte EOR its page

bstart: lda #<TBUF
        sta bp
        lda #>TBUF
        sta bp+1
        rts

pattern:
        jsr bstart
        ldy #0
:       tya
        eor bp+1
        sta (bp),y
        iny
        bne :-
        jsr bnext
        bcc :-
        rts

clear:  jsr bstart
        ldy #0
:       tya                     ; (each wrong)
        eor bp+1
        eor #$FF
        sta (bp),y
        iny
        bne :-
        jsr bnext
        bcc :-
        rts

; check: carry set when a byte is wrong
check:  jsr bstart
        ldy #0
:       tya
        eor bp+1
        cmp (bp),y
        bne @bad
        iny
        bne :-
        jsr bnext
        bcc :-
        clc
        rts
@bad:   sec
        rts

bnext:  inc bp+1
        lda bp+1
        cmp #>TBUF+PAGES
        rts

; ---------------------------------------------------------------------------
; The clock

t_start:
        lda #0
        sta CIA2_CRA
        sta CIA2_CRB
        lda #$FF
        sta CIA2_TA
        sta CIA2_TA+1
        sta CIA2_TB
        sta CIA2_TB+1
        lda #$51                ; B counts A's underflows
        sta CIA2_CRB
        lda old_cra
        and #$80
        ora #$11
        sta CIA2_CRA
        rts

; t_stopc: cyc the cycles since t_start; the carry kept as fail
t_stopc:
        lda #0
        sta CIA2_CRA            ; (the carry is not touched)
        ldx #3
:       lda CIA2_TA,x
        eor #$FF
        sta cyc,x
        dex
        bpl :-
        lda #0
        sta CIA2_CRB
        rol a
        sta fail
        rts

; ---------------------------------------------------------------------------
; A result: its time, bytes a second, OK or BAD

result: jsr check
        lda #0
        rol a
        ora fail
        sta fail
result_w:
        lda #1
        jsr res_n
        lda fail
okbad:  bne :+
        say "OK"
        jmp crlf
:       say "BAD"
        jmp crlf

; res_n: cyc as milliseconds, and A x 16 KB a second (A 0: the time and
; OK or BAD alone)
res_n:  sta rn
        ldx #1                  ; tenths of a ms: cycles x 2 / 197 (PAL),
        lda PALNTS              ;  x 4 / 409 (NTSC)
        and #1
        eor #1
        tay                     ; Y 0 PAL, 1 NTSC
        bne :+
        ldx #0
:
@sh:    asl cyc
        rol cyc+1
        rol cyc+2
        rol cyc+3
        dex
        bpl @sh
        ldx #3
:       lda cyc,x
        sta num,x
        dex
        bpl :-
        lda #0
        sta den+2
        sta den+3
        lda dv_lo,y
        sta den
        lda dv_hi,y
        sta den+1
        jsr div32
        ldx #3
:       lda num,x
        sta tms,x
        dex
        bpl :-
        lda #7                  ; the ms, then a tenth
        ldx #1
        jsr dec32
        lda rn
        bne :+
        say "             "
        lda fail
        jmp okbad
:       ldx #3
:       lda tms,x
        sta den,x
        dex
        bpl :-
        lda #0
        sta num
        sta num+1
        sta num+2
        sta num+3
        ldy rn                  ; the bytes x 10000
@add:   ldx #0
        clc
        php
:       plp
        lda bytes_k,x
        adc num,x
        sta num,x
        php
        inx
        cpx #4
        bcc :-
        plp
        dey
        bne @add
        lda den
        ora den+1
        ora den+2
        ora den+3
        bne :+
        inc den
:       jsr div32
        lda #9
        ldx #0
        jsr dec32
        lda #' '
        jsr out
        jmp out

; div32: num = num / den, rem the rest
div32:  lda #0
        sta rem
        sta rem+1
        sta rem+2
        sta rem+3
        ldy #32
@l:     asl num
        rol num+1
        rol num+2
        rol num+3
        rol rem
        rol rem+1
        rol rem+2
        rol rem+3
        sec
        lda rem
        sbc den
        pha
        lda rem+1
        sbc den+1
        pha
        lda rem+2
        sbc den+2
        tax
        lda rem+3
        sbc den+3
        bcc @no
        sta rem+3
        stx rem+2
        pla
        sta rem+1
        pla
        sta rem
        inc num
        bcs @n
@no:    pla
        pla
@n:     dey
        bne @l
        rts

; dec32: num right-aligned in A columns, X digits after a point
dec32:  sta wid
        stx pts
        lda #10
        sta den
        lda #0
        sta den+1
        sta den+2
        sta den+3
        ldx #0
@d:     stx dn
        jsr div32
        ldx dn
        lda rem
        ora #'0'
        sta dg,x
        inx
        cpx pts                 ; (a point after so many)
        bne :+
        lda #'.'
        sta dg,x
        inx
        stx dn
        jmp @d                  ; (a digit before it, always)
:       lda num
        ora num+1
        ora num+2
        ora num+3
        bne @d
        stx dn
        lda wid
        sec
        sbc dn
        bcc @p
        beq @p
        tax
:       lda #' '
        jsr out
        dex
        bne :-
@p:     ldx dn
:       dex
        lda dg,x
        jsr out
        txa
        bne :-
        rts

; ---------------------------------------------------------------------------
; Output: the screen and the report. X and Y kept

out:    sta oc
        stx ox
        sty oy
        jsr CHROUT
        lda rp
        sta tp
        lda rp+1
        sta tp+1
        cmp #>(rep_end-1)
        bcs :+
        ldy #0
        lda oc
        sta (tp),y
        inc rp
        bne :+
        inc rp+1
:       ldx ox
        ldy oy
        lda oc
        rts

outs:   pla
        sta sp_
        pla
        sta sp_+1
:       inc sp_
        bne :+
        inc sp_+1
:       lda sp_
        sta tp
        lda sp_+1
        sta tp+1
        ldy #0
        lda (tp),y
        beq :+
        jsr out
        jmp :--
:       lda sp_+1
        pha
        lda sp_
        pha
        rts

yesno:  bne :+
        say "NO"
        rts
:       say "YES"
        rts

dec8:   sta num
        lda #0
        sta num+1
        sta num+2
        sta num+3
        tax
        jmp dec32

; usave.inc's: the report's bytes
us_rewind:
        lda #<rep
        sta sp_
        lda #>rep
        sta sp_+1
        rts
us_byte:
        lda sp_
        cmp rp
        lda sp_+1
        sbc rp+1
        bcs @r
        lda sp_
        sta tp
        lda sp_+1
        sta tp+1
        inc sp_
        bne :+
        inc sp_+1
:       ldy #0
        lda (tp),y
        clc
@r:     rts

        .segment "RODATA"
dname:  .byte "ULTSPEED.TMP"
dn_len  = * - dname
drname: .byte "ULTSPEED.TMP,P,R"
dr_len  = * - drname
scname: .byte "S:ULTSPEED.TMP"
sc_len  = * - scname
sname:  .byte "ULTSPEED.TXT"
sn_len  = * - sname
uname:  .byte "ULTSPEED.TMP", 0
fatc:   .byte $05, $22, $02, "ULTSPEED.TMP" ; GET_FATNAME, channel 2
ft_len  = * - fatc
rdc:    .byte US_TARGET, $04, 0, PAGES
reuc:   .dword 0, PAGES*256
bytes_k: .dword PAGES*256*10000
dv_lo:  .byte 197, <409
dv_hi:  .byte 0, >409

        .segment "BSS"
old_cra: .res 1
old_crb: .res 1
old_t:   .res 1
has_t:   .res 1
has_r:   .res 1
has_d:   .res 1
dv:      .res 1
fail:    .res 1
badn:    .res 1
rnd:     .res 1
rn:      .res 1
by:      .res 1
cyc:     .res 4
tsum:    .res 4
tms:     .res 4
num:     .res 4
den:     .res 4
rem:     .res 4
wid:     .res 1
pts:     .res 1
dn:      .res 1
dg:      .res 13
oc:      .res 1
ox:      .res 1
oy:      .res 1
rp:      .res 2
sp_:     .res 2
rep:     .res 1024
rep_end:
