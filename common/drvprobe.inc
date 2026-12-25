; ===========================================================================
; drvprobe.inc - PROBE, what a drive answers (the user, 2026-12-19: "Checks
; on your U64: you can make a program for me to test and report this, if
; necessary"; "perhaps you can add the drive probe stuff to disk utility,
; as a dev build option"): the questions VICE cannot answer
; (docs/INSTALL.md, To find out on the U64; docs/PARTITIONS.md, What only
; the real drives tell) asked of one drive, every command and its raw
; answer printed (CHROUT) and kept as the report. DRVPROBE (cmds/u64probe.s,
; DEV disks only) is a thin program around it; DISK UTILITY's DEV build
; takes it as its PROBE item (docs/DISKUTIL.md).
;   the drive     its first answer, its directory ($: the header, the first
;                 entries, the largest PRG up to MAXBLK blocks, the first DIR)
;   the Ultimate  the command interface's GET_HWINFO, the DOS's and the IEC
;                 target's IDENTIFY, GET_FATNAME (3.15 and later have it)
;   partitions    G-P (its bytes in hex), $=P read whole, CP n for each
;                 listed (G-P, its $, //:NAME and NAME of its first PRG),
;                 then CP back
;   paths         OPEN of //SD/RUN64/:UBENCH, /SD/RUN64/:UBENCH,
;                 //RUN64/:UBENCH ... and of the largest PRG as 0: and //:
;   folders       MD:PROBE (with the write tests), then CD:NAME, CD<-, CD:..
;                 into it (or the first DIR) and back, G-P and $ between
;   speed         SAVE PROBE.TMP (64 blocks) in PROBE, LOAD it, OPEN of
;                 /PROBE/:PROBE.TMP and its kin, S:PROBE.TMP, RD:PROBE; LOAD
;                 of the largest PRG; blocks a second (CIA 2's timers: the
;                 cycles; the KERNAL's LOAD and SAVE: JiffyDOS's if there)
;   last          UI (the DOS's name), CD//: skipped on the home drive
; Nothing written but PROBE, PROBE.TMP (scratched) and the report: sent to
; the Ultimate's /SD/RUN64/RESULTS as PROBE-REL-nnn (common/usave.inc; make
; u64watch fetches it), else a SEQ file PROBE-REL-nnn on the home drive.
; The bus at 1 MHz meanwhile (common/turbo.inc).
;
;   dp::default   A = the drive to offer: the Ultimate's IEC drive, else the
;                 first of 8-11 answering G-P, else dp_home's; X why (0, 1
;                 the Ultimate's, 2 G-P; dp::dw_lo-1,X dp::dw_hi-1,X a text)
;   dp::present   drive A there? carry clear (A kept)
;   dp::run       A = the drive, X = $80 with the write tests (else 0), Y =
;                 the home drive: everything above, then the report sent or
;                 saved; registers changed. Opens files 2, 3, 4, 14, 15
;   dp::putc, puts (A/Y), putsi, crlf, prt8: its text out; set
;                 dp::logoff to $80 before using them outside dp::run (dp::
;                 default does); the macros dpsay, dpcmdi, dpopeni
; Before including: sys.inc, caps.inc and release.inc (with US_HAVEREL =
; 1); DP_RPT, DP_RPT_END (the report, default $3000-$4FFF) and DP_BUF,
; DP_BUF_END (LOAD and SAVE, default $5000-$CBFF) may be set. Uses 8 bytes
; of ZEROPAGE; code and data about 6.6 KB, BSS about 680 bytes; includes detect.inc, turbo.inc,
; parts.inc, usave.inc (uci.inc) in its scope.
; ===========================================================================

.macro dpsay s                  ; a text printed (and logged)
        jsr dp::putsi
        .byte s, 0
.endmacro
.macro dpcmdi s                 ; a command sent, its answer printed
        jsr dp::cmdi_
        .byte s, 0
.endmacro
.macro dpopeni s                ; a name opened, the answer printed
        jsr dp::cb_start
        jsr dp::cb_addi
        .byte s, 0
        jsr dp::topen
.endmacro

.scope dp

.ifndef DP_RPT
RPT      = $3000                ; the report, as printed
RPT_END  = $5000
.else
RPT      = DP_RPT
RPT_END  = DP_RPT_END
.endif
.ifndef DP_BUF
BUFA     = $5000                ; LOAD and SAVE
BUFA_END = $CC00                ;  (below the exchange area)
.else
BUFA     = DP_BUF
BUFA_END = DP_BUF_END
.endif
MAXBLK   = (BUFA_END - BUFA) / 254
.ifndef DP_TMPBLK
DP_TMPBLK = 64
.endif
TMPLEN   = DP_TMPBLK * 254 - 2  ; PROBE.TMP: 64 blocks, its address too
        .assert MAXBLK < 256 && TMPLEN < BUFA_END - BUFA, error, "drvprobe.inc: DP_BUF"

LF_CMD  = 15                    ; the drive's command channel
LF_FILE = 2                     ; a file opened (secondary 0, as LOAD)
LF_DIR  = 3                     ; a directory
LF_REP  = 4                     ; the report on the drive
LF_RC   = 14                    ;  its drive's command channel

CIA2_TALO = $DD04               ; CIA 2's timer A: the cycles
CIA2_TAHI = $DD05
CIA2_TBLO = $DD06               ;  timer B: timer A's underflows
CIA2_TBHI = $DD07
CIA2_ICR  = $DD0D
CIA2_CRA  = $DD0E
CIA2_CRB  = $DD0F

DF_COL  = 1                     ; dirrd: the largest PRG, the first DIR, PRG
DF_P1   = 2                     ;  the first PRG only
DF_PART = 4                     ;  the numbers (the partitions)
NPART   = 16                    ; partitions gone through, at most

        .pushseg
        .segment "ZEROPAGE"
uci_ptr: .res 2                 ; (uci.inc, usave.inc)
zp:      .res 2                 ; general; SAVE's start
zq:      .res 2                 ; the report read back (us_byte)
logp:    .res 2                 ; the report: the next byte
        .popseg
det_p   = zp                    ; (detect.inc)
PT_ZP   = zp                    ; (parts.inc)
PT_ANS  = ans

        .pushseg
; default: the drive to offer (A), why (X)
default:
        lda #$80                ; (nothing logged yet)
        sta logoff
        lda FA                  ; (none found: the drive last used, 8 if
        cmp #8                  ;  lower)
        bcs :+
        lda #8
:       sta defdv
        jsr uci_detect
        lda #0
        sta defwhy
        lda uci_kind
        beq @scan
        lda UCI_IEC_ID
        cmp #8
        bcc @scan
        cmp #31
        bcs @scan
        jsr present
        bcs @scan
        sta defdv
        lda #1
        sta defwhy
        bne @r
@scan:  lda #8
        sta cdv
@sl:    lda cdv
        jsr present
        bcs @sn
        lda #0
        jsr SETNAM
        lda #LF_CMD
        ldx cdv
        ldy #15
        jsr SETLFS
        jsr OPEN
        lda #<pt_gp
        ldx #>pt_gp
        ldy #PT_GPN
        jsr send
        jsr get_ans
        lda #LF_CMD
        jsr CLOSE
        lda anslen
        jsr pt_gpok
        bcs @sn
        lda cdv
        sta defdv
        lda #2
        sta defwhy
        bne @r
@sn:    inc cdv
        lda cdv
        cmp #12
        bcc @sl
@r:     lda defdv
        ldx defwhy
        rts

; run: A the drive, X the write tests, Y the home drive
run:    sta drv
        stx wr
        sty homedv
        tsx
        stx sp_save
        lda MSGFLG
        sta old_msg
        lda #0
        jsr SETMSG
        sta logoff
        lda #<RPT
        sta logp
        lda #>RPT
        sta logp+1
        lda CIA2_CRA            ; CIA 2's timers: kept, their NMIs off
        sta old_cra
        lda CIA2_CRB
        sta old_crb
        lda #$03
        sta CIA2_ICR
        jsr tb_find             ; a U64's turbo: 1 MHz for the bus
        ror tb_sw
        sta tb_old
        bit tb_sw
        bpl :+
        lda #0
        sta TB_REG
:       ldx #0                  ; the clock's constants
        lda PALNTS
        beq :+
        ldx #5
:       ldy #0
:       lda clk_ntsc,x
        sta k_rate,y
        inx
        iny
        cpy #5
        bne :-
        lda #0
        sta k_tdiv+3
        dpsay "PROBE (RUN64 "
        dpsay RUN64_RELEASE
        dpsay ") DRIVE "
        lda drv
        jsr prt8
        dpsay ", WRITE TESTS "
        lda wr
        eor #$80
        cmp #$80                ; (yesno: carry clear YES)
        jsr yesno
        jsr crlf
        jsr machine
        lda #0                  ; the command channel, kept open
        jsr SETNAM
        lda #LF_CMD
        ldx drv
        ldy #15
        jsr SETLFS
        jsr OPEN
        jsr s_drive
        jsr s_ult
        jsr s_part
        jsr s_paths
        jsr s_folders
        jsr s_speed
        jsr s_last
        jsr CLRCHN
        lda #LF_CMD
        jsr CLOSE
        dpsay "== END =="
        jsr crlf
        lda #$80                ; the report: no more into it
        sta logoff
        jsr report
        ldx sp_save             ; (the stack as it came)
        txs
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        lda #LF_DIR
        jsr CLOSE
        lda #LF_CMD
        jsr CLOSE
        bit tb_sw               ; the turbo as it was
        bpl :+
        lda tb_old
        sta TB_REG
:       lda old_cra
        and #$EE                ; (stopped, no force load)
        sta CIA2_CRA
        lda old_crb
        and #$EE
        sta CIA2_CRB
        lda old_msg
        sta MSGFLG
        rts

; ---------------------------------------------------------------------------
; machine: what this is (PAL, JiffyDOS, the turbo, the Ultimate)

machine:
        lda PALNTS
        bne :+
        dpsay "NTSC"
        jmp :++
:       dpsay "PAL"
:       dpsay ", JIFFYDOS "
        jsr det_jiffy
        jsr yesno
        dpsay ", FROM DRIVE "
        lda homedv
        jsr prt8
        jsr crlf
        dpsay "TURBO: "
        bit tb_sw
        bpl :+
        lda tb_old
        beq :+
        dpsay "WAS ON, NOW 1 MHZ"
        jmp @u
:       jsr turbo_now
        beq :+
        dpsay "ON, CANNOT SWITCH: TIMES ARE OFF"
        jmp @u
:       dpsay "1 MHZ"
@u:     jsr crlf
        jsr uci_detect
        dpsay "ULTIMATE: "
        ldx uci_kind
        bne :+
        dpsay "NONE"
        jmp crlf
:       lda uk_lo-1,x
        ldy uk_hi-1,x
        jsr puts
        dpsay ", IEC DRIVE "
        lda UCI_IEC_ID
        jsr prt8
        jmp crlf

; yesno: carry clear YES, set NO
yesno:  bcs :+
        dpsay "YES"
        rts
:       dpsay "NO"
        rts

; present: drive A there? carry clear (A kept)
present:
        sta pr_dv
        lda #0
        sta STATUS
        lda pr_dv
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a                   ; (bit 7: no device)
        lda pr_dv
        rts

; ---------------------------------------------------------------------------
; The sections

s_drive:
        dpsay "== THE DRIVE "
        lda drv
        jsr prt8
        dpsay " =="
        jsr crlf
        dpsay "> (ITS ANSWER NOW)"
        jsr crlf
        jsr get_ans
        jsr pr_ans
        lda #0                  ; the current directory: the names found
        sta bigname
        sta dir1
        sta prg1
        sta bigblk
        jsr cb_start
        jsr cb_addi
        .byte "$", 0
        lda #DF_COL
        ldx #5
        jsr dirrd
        dpsay "  LARGEST PRG: "
        lda bigname
        beq @no
        lda #<bigname
        ldy #>bigname
        jsr puts
        dpsay ", "
        lda bigblk
        jsr prt8
        dpsay " BLOCKS"
        jmp @d
@no:    dpsay "NONE (UP TO "
        lda #MAXBLK
        jsr prt8
        dpsay ")"
@d:     jsr crlf
        dpsay "  FIRST DIR: "
        lda dir1
        bne :+
        dpsay "NONE"
        jmp crlf
:       lda #<dir1
        ldy #>dir1
        jsr puts
        jmp crlf

; s_ult: the command interface's answers
s_ult:  dpsay "== THE ULTIMATE =="
        jsr crlf
        lda uci_kind
        bne :+
        dpsay "  NO COMMAND INTERFACE"
        jmp crlf
:       dpsay "  IEC DRIVE NUMBER "
        lda UCI_IEC_ID
        jsr prt8
        jsr crlf
        ldx #0
@c:     stx uc_i
        lda ucn_lo,x
        ldy ucn_hi,x
        jsr puts
        ldx uc_i
        lda uc_len,x
        tay
        lda uc_lo,x
        pha
        lda uc_hi,x
        tax
        pla
        jsr uci_cmd
        jsr uc_ans
        ldx uc_i
        inx
        cpx #NUC
        bne @c
        rts

; uc_ans: the last command's answer: its status and its data
uc_ans: bcc :+
        dpsay "  NO ANSWER"
        jmp crlf
:       dpsay "  ST: "
        ldx #0
:       cpx uci_sn
        beq :+
        lda uci_st,x
        jsr putany
        inx
        bne :-
:       jsr crlf
        lda uci_n
        beq @r
        dpsay "  DATA: "
        ldx #0
:       cpx uci_n
        beq :+
        lda uci_buf,x
        jsr putany
        inx
        bne :-
:       jsr crlf
@r:     rts

; putany: an ASCII character as itself (lower case as upper), else $XX
putany: cmp #$20
        bcc @h
        cmp #$7F
        bcs @h
        cmp #$61
        bcc :+
        cmp #$7B
        bcs :+
        and #$DF
:       jmp putc
@h:     pha
        lda #'$'
        jsr putc
        pla
        jmp hex8

; s_part: G-P, $=P, CP n for each, back
s_part: dpsay "== PARTITIONS =="
        jsr crlf
        lda #0
        sta haveP
        sta npart
        jsr gp
        bcs :+
        sta origp
        dec haveP
:       jsr cb_start
        jsr cb_addi
        .byte "$=P", 0
        lda #DF_PART
        ldx #255
        jsr dirrd
        bit haveP
        bmi :+
        dpsay "  NO G-P: NO PARTITIONS"
        jmp crlf
:       lda #0
        sta pi
@p:     ldx pi
        cpx npart
        bcs @back
        lda plist,x
        jsr pt_cpstr
        jsr cb_set
        jsr dcmd
        jsr gp
        lda #0
        sta prg1
        jsr cb_start
        jsr cb_addi
        .byte "$", 0
        lda #DF_P1
        ldx #3
        jsr dirrd
        lda prg1
        beq :+
        jsr cb_start
        jsr cb_addi
        .byte "//:", 0
        jsr cb_prg1
        jsr topen
        jsr cb_start
        jsr cb_prg1
        jsr topen
:       inc pi
        bne @p
@back:  lda origp
        jsr pt_cpstr
        jsr cb_set
        jsr dcmd
        jmp gp

cb_prg1:
        lda #<prg1
        ldx #>prg1
        jmp cb_adds

; s_paths: a path in a file name
s_paths:
        dpsay "== PATHS IN A NAME =="
        jsr crlf
        dpopeni "//SD/RUN64/:UBENCH"
        dpopeni "/SD/RUN64/:UBENCH"
        dpopeni "//RUN64/:UBENCH"
        dpopeni "/RUN64/:UBENCH"
        dpopeni "//:UBENCH"
        dpopeni "UBENCH"
        lda bigname
        beq @r
        jsr cb_start
        jsr cb_addi
        .byte "0:", 0
        jsr cb_big
        jsr topen
        jsr cb_start
        jsr cb_addi
        .byte "//:", 0
        jsr cb_big
        jsr topen
@r:     rts

cb_big: lda #<bigname
        ldx #>bigname
        jmp cb_adds

; s_folders: MD:PROBE, then CD into it (or the first DIR) and back
s_folders:
        dpsay "== FOLDERS =="
        jsr crlf
        lda #0
        sta mdok
        bit wr
        bpl @nomd
        dpcmdi "MD:PROBE"
        bcs @nomd
        dec mdok
        lda #<t_probe
        ldx #>t_probe
        bne @cd
@nomd:  lda dir1
        bne :+
        dpsay "  NO FOLDER TO GO INTO"
        jmp crlf
:       lda #<dir1
        ldx #>dir1
@cd:    sta fp
        stx fp+1
        jsr cb_cdf              ; CD:NAME
        jsr dcmd
        bcs @r
        jsr gp
        jsr dirhdr
        dpcmdi "CD_"              ; CD<- (PETSCII $5F)
        php
        jsr dirhdr
        plp
        bcc @2
        dpcmdi "CD:.."            ; (not: up another way)
        bcs @stuck
@2:     jsr cb_cdf              ; CD:NAME, CD:..
        jsr dcmd
        bcs @r
        dpcmdi "CD:.."
        php
        jsr dirhdr
        plp
        bcc @r
        dpcmdi "CD_"
        bcc @r
@stuck: dpsay "  MAY STILL BE IN THAT FOLDER"
        jsr crlf
@r:     rts

cb_cdf: jsr cb_start
        jsr cb_addi
        .byte "CD:", 0
        lda fp
        ldx fp+1
        jmp cb_adds

; cd_up: CD<-, else CD:..; carry set: neither
cd_up:  dpcmdi "CD_"
        bcc :+
        dpcmdi "CD:.."
:       rts

; dirhdr: the directory's header and count
dirhdr: jsr cb_start
        jsr cb_addi
        .byte "$", 0
        lda #0
        tax
        jmp dirrd

; s_speed: SAVE and LOAD PROBE.TMP in PROBE, paths into PROBE, the
; largest PRG loaded
s_speed:
        dpsay "== SPEED =="
        jsr crlf
        bit wr
        bmi :+
        jmp @big
:       lda #0
        sta inP
        sta svok
        bit mdok
        bpl :+
        dpcmdi "CD:PROBE"
        bcs :+
        dec inP
        jmp @sv
:       dpsay "  (PROBE.TMP IN THE CURRENT DIRECTORY)"
        jsr crlf
@sv:    jsr cb_tmp
        jsr tsave
        bcs @up
        dec svok
        jsr cb_tmp
        jsr tload
@up:    bit inP
        bpl @scr
        jsr cd_up
        bcs @scr
        lda #0
        sta inP
        bit svok
        bpl @rd
        jsr p_tmp               ; the paths into PROBE, then in again
        bcs @rd
        dec inP
@scr:   bit svok
        bpl :+
        dpcmdi "S:PROBE.TMP"
:       bit inP
        bpl @rd
        jsr cd_up
        bcs @big
@rd:    bit mdok
        bpl @big
        dpcmdi "RD:PROBE"
        jsr dirhdr
@big:   lda bigname
        beq @r
        jsr cb_start
        jsr cb_big
        jsr tload
@r:     rts

; p_tmp: PROBE.TMP opened by paths from above, then CD:PROBE (carry)
p_tmp:  dpopeni "/PROBE/:PROBE.TMP"
        dpopeni "PROBE/:PROBE.TMP"
        dpopeni "/PROBE:PROBE.TMP"
        dpopeni "//PROBE/:PROBE.TMP"
        dpcmdi "CD:PROBE"
        rts

cb_tmp: jsr cb_start
        jsr cb_addi
        .byte "PROBE.TMP", 0
        rts

; s_last: UI and CD//, but not on the home drive
s_last: dpsay "== LAST =="
        jsr crlf
        lda drv
        cmp homedv
        bne :+
        dpsay "  UI, CD// SKIPPED: THE HOME DRIVE"
        jmp crlf
:       dpcmdi "UI"
        cmp #73
        beq :+
        dpsay "> (AGAIN)"
        jsr crlf
        jsr get_ans
        jsr pr_ans
:       jsr gp
        bcs :+
        cmp origp
        beq :+
        bit haveP
        bpl :+
        lda origp
        jsr pt_cpstr
        jsr cb_set
        jsr dcmd
:       jsr dirhdr
        dpcmdi "CD//"
        php
        jsr gp
        jsr dirhdr
        plp
        bcc :+
        rts
:       dpsay "  (THE DRIVE IS AT ITS ROOT NOW)"
        jmp crlf

; ---------------------------------------------------------------------------
; Commands and their answers

; cmdi_: the inline command sent (dcmd)
cmdi_:  pla
        sta zp
        pla
        sta zp+1
        jsr cb_start
        ldy #1
:       lda (zp),y
        beq :+
        jsr cb_addc
        iny
        bne :-
:       tya
        clc
        adc zp
        tax
        lda #0
        adc zp+1
        pha
        txa
        pha
        ; (falls into dcmd)

; dcmd: cbuf sent, its answer printed; A its number, carry set: 20 or more
dcmd:   jsr pr_cmd
        lda #<cbuf
        ldx #>cbuf
        ldy clen
        jsr send
        jsr get_ans
        jmp pr_ans

pr_cmd: dpsay "> "
        jsr pr_cbuf
        jmp crlf

pr_cbuf:
        ldx #0
:       cpx clen
        beq :+
        lda cbuf,x
        jsr putc
        inx
        bne :-
:       rts

; send: the command A/X (Y long) on the command channel
send:   sta sd_p+1
        stx sd_p+2
        sty sd_n
        ldx #LF_CMD
        jsr CHKOUT
        ldx #0
:       cpx sd_n
        beq :+
sd_p:   lda $FFFF,x
        jsr CHROUT
        inx
        bne :-
:       jmp CLRCHN

; get_ans: the drive's answer into ans (anslen), to its end (EOI)
get_ans:
        lda #0
        sta STATUS
        ldx #LF_CMD
        jsr CHKIN
        ldy #0
:       jsr CHRIN
        sta ans,y
        iny
        lda STATUS
        bne :+
        cpy #64
        bcc :-
:       sty anslen
        jmp CLRCHN

; pr_ans: the answer as text; A its number, carry set: an error (20+)
pr_ans: dpsay "  "
        ldx #0
:       cpx anslen
        beq :+
        lda ans,x
        cmp #13
        beq :+
        jsr putc
        inx
        bne :-
:       jsr crlf
        lda #99                 ; (no number: an error)
        ldx anslen
        cpx #2
        bcc @r
        lda ans
        jsr digit
        bcs @r
        sta acode               ; tens * 10 + ones
        asl a
        asl a
        adc acode
        asl a
        sta acode
        lda ans+1
        jsr digit
        bcs @r
        adc acode
@r:     sta acode
        cmp #20
        rts

digit:  sec
        sbc #'0'
        cmp #10
        rts

; gp: G-P, its bytes in hex; carry clear when they are G-P's (A its
; number)
gp:     dpsay "> G-P"
        jsr crlf
        lda #<pt_gp
        ldx #>pt_gp
        ldy #PT_GPN
        jsr send
        jsr get_ans
        ldx #0                  ; 12 a line
        stx gp_c
@l:     cpx anslen
        bcs @e
        lda gp_c
        bne :+
        dpsay " "
:       dpsay " "
        lda ans,x
        jsr hex8
        inc gp_c
        lda gp_c
        cmp #12
        bne :+
        jsr crlf
        lda #0
        sta gp_c
:       inx
        bne @l
@e:     lda gp_c
        beq :+
        jsr crlf
:
        lda anslen
        jsr pt_gpok
        bcs @no
        pha
        dpsay "  PARTITION "
        pla
        pha
        jsr prt8
        dpsay ", TYPE $"
        lda ans
        jsr hex8
        dpsay ", "
        ldx #3
:       lda ans,x
        cmp #$A0
        beq :+
        jsr putc
        inx
        cpx #3+NAMEW_PT
        bcc :-
:       jsr crlf
        pla
        clc
        rts
@no:    jsr pr_ans              ; (as text: an error's words)
        sec
        rts

; topen: the name cbuf opened (secondary 0, as LOAD does), the drive's
; answer; when it opened, the file's first two bytes (its address)
topen:  dpsay "> OPEN "
        lda #$22
        jsr putc
        jsr pr_cbuf
        lda #$22
        jsr putc
        jsr crlf
        lda clen
        ldx #<cbuf
        ldy #>cbuf
        jsr SETNAM
        lda #LF_FILE
        ldx drv
        ldy #0
        jsr SETLFS
        jsr OPEN
        jsr get_ans
        jsr pr_ans
        bcs @c
        lda #0
        sta STATUS
        ldx #LF_FILE
        jsr CHKIN
        jsr CHRIN
        sta to_a
        jsr CHRIN
        sta to_a+1
        lda STATUS
        sta to_st
        jsr CLRCHN
        dpsay "  ITS FIRST BYTES $"
        lda to_a+1
        jsr hex8
        lda to_a
        jsr hex8
        lda to_st
        beq :+
        dpsay ", ST $"
        lda to_st
        jsr hex8
:       jsr crlf
@c:     lda #LF_FILE
        jmp CLOSE

; ---------------------------------------------------------------------------
; dirrd: the directory cbuf read: A the DF_ flags, X the entries printed
; (255 all); the header, the blocks free and the count always

dirrd:  sta dflags
        stx dmax
        jsr pr_cmd
        lda clen
        ldx #<cbuf
        ldy #>cbuf
        jsr SETNAM
        lda #LF_DIR
        ldx drv
        ldy #0
        jsr SETLFS
        jsr OPEN
        lda #0
        sta STATUS
        sta nline
        sta nent
        sta nent+1
        ldx #LF_DIR
        jsr CHKIN
        jsr CHRIN               ; the address
        jsr CHRIN
@line:  lda STATUS
        bne @end
        jsr CHRIN               ; the link: 0 0 at the end
        sta dl_t
        jsr CHRIN
        ora dl_t
        beq @end
        lda STATUS
        bne @end
        jsr CHRIN
        sta lblk
        jsr CHRIN
        sta lblk+1
        ldy #0
@t:     jsr CHRIN
        beq @te
        cpy #60
        bcs :+
        sta lbuf,y
        iny
:       ldx STATUS
        beq @t
@te:    sty lblen
        jsr dline
        jmp @line
@end:   jsr CLRCHN
        lda #LF_DIR
        jsr CLOSE
        dpsay "  "
        lda nent
        ldx nent+1
        jsr prt16
        dpsay " ENTRIES"
        jsr crlf
        jsr get_ans
        jmp pr_ans

; dline: a line of the directory: printed, its name and type taken
dline:  lda nline
        bne @ent
        inc nline               ; the header
        jmp @pr
@ent:   ldy #0                  ; a quote: an entry
:       cpy lblen
        beq @pr                 ; (none: BLOCKS FREE)
        lda lbuf,y
        iny
        cmp #$22
        bne :-
        ldx #0                  ; the name
:       cpy lblen
        beq @nm
        lda lbuf,y
        iny
        cmp #$22
        beq @nm
        cpx #16
        bcs :-
        sta nbuf,x
        inx
        bne :-
@nm:    lda #0
        sta nbuf,x
:       cpy lblen               ; the type: past spaces and *
        beq @ty
        lda lbuf,y
        cmp #' '
        beq @sp
        cmp #$A0
        beq @sp
        cmp #'*'
        bne @ty
@sp:    iny
        bne :-
@ty:    ldx #0
:       lda lbuf,y
        cpy lblen
        bcc :+
        lda #' '
:       sta tbuf,x
        iny
        inx
        cpx #3
        bcc :--
        inc nent
        bne :+
        inc nent+1
:       jsr dcoll
        lda nent+1
        bne @r
        lda nent
        cmp dmax
        beq @pr
        bcs @r
@pr:    dpsay "  "
        lda lblk
        ldx lblk+1
        jsr prt16
        dpsay " "
        ldx #0
:       cpx lblen
        beq :+
        lda lbuf,x
        jsr putc
        inx
        bne :-
:       jmp crlf
@r:     rts

; dcoll: what the flags ask for, from nbuf, tbuf, lblk
dcoll:  lda dflags
        and #DF_PART
        beq @c
        ldx npart
        cpx #NPART
        bcs @c
        lda lblk+1
        bne @c
        lda lblk
        sta plist,x
        inc npart
@c:     lda dflags
        and #DF_COL|DF_P1
        beq @r
        ldx #2                  ; PRG?
:       lda tbuf,x
        cmp t_prg,x
        bne @dir
        dex
        bpl :-
        lda prg1
        bne :+
        ldx #prg1-names
        jsr nb_to
:       lda dflags
        and #DF_COL
        beq @r
        lda lblk+1
        bne @r
        lda lblk
        cmp #MAXBLK+1
        bcs @r
        cmp bigblk
        bcc @r
        beq @r
        sta bigblk
        ldx #bigname-names
        jmp nb_to
@dir:   lda dflags
        and #DF_COL
        beq @r
        ldx #2
:       lda tbuf,x
        cmp t_dir,x
        bne @r
        dex
        bpl :-
        lda dir1
        bne @r
        lda nbuf                ; (not . or ..)
        cmp #'.'
        beq @r
        ldx #dir1-names
        jmp nb_to
@r:     rts

; nb_to: nbuf copied to names+X
nb_to:  ldy #0
:       lda nbuf,y
        sta names,x
        beq :+
        inx
        iny
        bne :-
:       rts

; ---------------------------------------------------------------------------
; LOAD and SAVE timed

; tload: LOAD cbuf to BUFA
tload:  dpsay "> LOAD "
        lda #$22
        jsr putc
        jsr pr_cbuf
        lda #$22
        jsr putc
        dpsay " (TIMED)"
        jsr crlf
        jsr t_nam
        jsr t_start
        lda #0
        ldx #<BUFA
        ldy #>BUFA
        jsr LOAD
        php
        jsr t_stop
        stx ld_end
        sty ld_end+1
        sta ld_err
        plp
        bcc :+
        dpsay "  KERNAL ERROR "
        lda ld_err
        jsr prt8
        jsr crlf
:       jsr get_ans
        jsr pr_ans
        bcs @r
        lda ld_end              ; the bytes, its address too
        sec
        sbc #<(BUFA-2)
        sta m1
        lda ld_end+1
        sbc #>(BUFA-2)
        sta m1+1
        jmp rate
@r:     rts

; tsave: SAVE TMPLEN bytes from BUFA as cbuf
tsave:  dpsay "> SAVE "
        lda #$22
        jsr putc
        jsr pr_cbuf
        lda #$22
        jsr putc
        dpsay " (64 BLOCKS, TIMED)"
        jsr crlf
        jsr t_nam
        lda #<BUFA
        sta zp
        lda #>BUFA
        sta zp+1
        jsr t_start
        lda #zp
        ldx #<(BUFA+TMPLEN)
        ldy #>(BUFA+TMPLEN)
        jsr SAVE
        php
        jsr t_stop
        sta ld_err
        plp
        bcc :+
        dpsay "  KERNAL ERROR "
        lda ld_err
        jsr prt8
        jsr crlf
:       jsr get_ans
        jsr pr_ans
        bcs @r
        lda #<(TMPLEN+2)
        sta m1
        lda #>(TMPLEN+2)
        sta m1+1
        jsr rate
        clc
@r:     rts

t_nam:  lda clen
        ldx #<cbuf
        ldy #>cbuf
        jsr SETNAM
        lda #1
        ldx drv
        ldy #0
        jmp SETLFS

; rate: m1 bytes in cyc cycles: the bytes, blocks, cycles, seconds and
; blocks a second (tenths)
rate:   lda m1
        sta rt_b
        lda m1+1
        sta rt_b+1
        dpsay "  "
        lda m1
        ldx m1+1
        jsr prt16
        dpsay " BYTES, "
        lda m1                  ; blocks: (bytes + 253) / 254
        clc
        adc #253
        sta num
        lda m1+1
        adc #0
        sta num+1
        lda #0
        sta num+2
        sta num+3
        lda #254
        jsr div8
        jsr prt32
        dpsay " BLOCKS, "
        jsr cyc_num
        jsr prt32
        dpsay " CYCLES"
        jsr crlf
        dpsay "  "
        jsr cyc_num             ; seconds: cycles / (clock / 10)
        ldx #3
:       lda k_tdiv,x
        sta dv,x
        dex
        bpl :-
        jsr div32
        jsr prt10
        dpsay " S, "
        lda rt_b                ; blocks a second * 10: bytes * k / cycles
        sta m1
        lda rt_b+1
        sta m1+1
        lda k_rate
        sta m2
        lda k_rate+1
        sta m2+1
        jsr mul16
        ldx #3
:       lda cyc,x
        sta dv,x
        dex
        bpl :-
        jsr div32
        jsr prt10
        dpsay " BLOCKS/S"
        jmp crlf

cyc_num:
        ldx #3
:       lda cyc,x
        sta num,x
        dex
        bpl :-
        rts

; t_start: CIA 2's timers A and B as one 32-bit counter, from now
t_start:
        pha
        lda #0
        sta CIA2_CRA
        sta CIA2_CRB
        lda #$FF
        sta CIA2_TALO
        sta CIA2_TAHI
        sta CIA2_TBLO
        sta CIA2_TBHI
        lda #$51                ; B: loaded, counting A's underflows, on
        sta CIA2_CRB
        lda old_cra
        and #$80                ; (the TOD's 50/60 Hz as it was)
        ora #$11                ; A: loaded, counting cycles, on
        sta CIA2_CRA
        pla
        rts

; t_stop: the cycles since t_start in cyc (A, X, Y kept)
t_stop: pha
        lda old_cra
        and #$80
        sta CIA2_CRA
        lda CIA2_TALO
        eor #$FF
        sta cyc
        lda CIA2_TAHI
        eor #$FF
        sta cyc+1
        lda CIA2_TBLO
        eor #$FF
        sta cyc+2
        lda CIA2_TBHI
        eor #$FF
        sta cyc+3
        lda #0
        sta CIA2_CRB
        pla
        rts

; ---------------------------------------------------------------------------
; Numbers

; div32: num = num / dv, rem the remainder
div32:  lda #0
        sta rem
        sta rem+1
        sta rem+2
        sta rem+3
        ldx #32
@l:     asl num
        rol num+1
        rol num+2
        rol num+3
        rol rem
        rol rem+1
        rol rem+2
        rol rem+3
        lda rem
        sec
        sbc dv
        sta dt
        lda rem+1
        sbc dv+1
        sta dt+1
        lda rem+2
        sbc dv+2
        sta dt+2
        lda rem+3
        sbc dv+3
        bcc @n
        sta rem+3
        lda dt+2
        sta rem+2
        lda dt+1
        sta rem+1
        lda dt
        sta rem
        inc num
@n:     dex
        bne @l
        rts

; div8: num = num / A
div8:   sta dv
        lda #0
        sta dv+1
        sta dv+2
        sta dv+3
        jmp div32

; mul16: num = m1 * m2
mul16:  lda #0
        sta num
        sta num+1
        sta num+2
        sta num+3
        ldx #16
@l:     asl num
        rol num+1
        rol num+2
        rol num+3
        asl m1
        rol m1+1
        bcc @n
        clc
        lda num
        adc m2
        sta num
        lda num+1
        adc m2+1
        sta num+1
        bcc @n
        inc num+2
        bne @n
        inc num+3
@n:     dex
        bne @l
        rts

; prt32: num in decimal (num lost)
prt32:  lda #0
        sta nd
@l:     lda #10
        jsr div8
        lda rem
        pha
        inc nd
        lda num
        ora num+1
        ora num+2
        ora num+3
        bne @l
@p:     pla
        ora #'0'
        jsr putc
        dec nd
        bne @p
        rts

; prt10: num in tenths: "12.3"
prt10:  lda #10
        jsr div8
        lda rem
        pha
        jsr prt32
        lda #'.'
        jsr putc
        pla
        ora #'0'
        jmp putc

; prt16: A (low) X (high); prt8: A
prt8:   ldx #0
prt16:  sta num
        stx num+1
        lda #0
        sta num+2
        sta num+3
        jmp prt32

hex8:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @d
        pla
        and #$0F
@d:     cmp #10
        bcc :+
        adc #6
:       adc #'0'
        jmp putc

; ---------------------------------------------------------------------------
; Text out: the screen and the report

; putc: A printed and logged (registers kept); control codes dropped,
; a shifted space as a space
putc:   sta pc_a
        stx pc_x
        sty pc_y
        cmp #13
        beq @ok
        cmp #$A0
        bne :+
        lda #' '
:       cmp #$20
        bcc @r
        cmp #$80
        bcc @ok
        cmp #$A0
        bcc @r
@ok:    bit logoff              ; $80: not logged; $40: logged only
        bmi @scr
        ldx logp+1
        cpx #>RPT_END
        bcs @scr
        pha                     ; (a shifted letter as ASCII's lower case)
        cmp #$C1
        bcc :+
        cmp #$DB
        bcs :+
        eor #$A0
:       ldy #0
        sta (logp),y
        pla
        inc logp
        bne @scr
        inc logp+1
@scr:   bvs @r
        jsr CHROUT
@r:     lda pc_a
        ldx pc_x
        ldy pc_y
        rts

crlf:   lda #13
        jmp putc

; puts: the text A/Y (0 at its end)
puts:   sta ps_p+1
        sty ps_p+2
        ldx #0
ps_p:   lda $FFFF,x
        beq :+
        jsr putc
        inx
        bne ps_p
:       rts

; putsi: the text after the JSR
putsi:  stx ps_x                 ; (X kept)
        pla
        sta zp
        pla
        sta zp+1
        ldy #1
:       lda (zp),y
        beq :+
        jsr putc
        iny
        bne :-
:       tya
        clc
        adc zp
        sta zp
        bcc :+
        inc zp+1
:       lda zp+1
        pha
        lda zp
        pha
        ldx ps_x
        rts

; ---------------------------------------------------------------------------
; cbuf: a command or a name being built

cb_start:
        lda #0
        sta clen
        rts
cb_addc:
        ldx clen
        cpx #40
        bcs :+
        sta cbuf,x
        inc clen
:       rts
; cb_adds: the text A/X (0 at its end) added
cb_adds:
        sta ca_p+1
        stx ca_p+2
        ldy #0
ca_p:   lda $FFFF,y
        beq :+
        jsr cb_addc
        iny
        bne ca_p
:       rts
; cb_addi: the text after the JSR added
cb_addi:
        pla
        sta zp
        pla
        sta zp+1
        ldy #1
:       lda (zp),y
        beq :+
        jsr cb_addc
        iny
        bne :-
:       tya
        clc
        adc zp
        tax
        lda #0
        adc zp+1
        pha
        txa
        pha
        rts
; cb_set: cbuf = the text X/Y, A long (pt_cpstr's)
cb_set: stx cs_p+1
        sty cs_p+2
        sta cs_n
        jsr cb_start
        ldy #0
:       cpy cs_n
        beq :+
cs_p:   lda $FFFF,y
        jsr cb_addc
        iny
        bne :-
:       rts

; ---------------------------------------------------------------------------
; The report: sent to the Ultimate, else saved on DRVPROBE's own drive

report: lda #<t_rep
        ldx #>t_rep
        ldy #5
        jsr us_send
        bcs @drv
        dpsay "SENT: "
        ldx #0
:       lda us_fn,x
        jsr putc
        inx
        cpx us_fnl
        bcc :-
        jmp crlf
@drv:   sta rp_n
        dpsay "NOT SENT: "
        lda rp_n
        cmp #US_E_NOULT
        bne :+
        dpsay "NO ULTIMATE"
:       ldx #0
@st:    cpx uci_sn
        beq :+
        lda uci_st,x
        jsr putany
        inx
        bne @st
:       jsr crlf
        lda #0
        jsr SETNAM
        lda #LF_RC
        ldx homedv
        ldy #15
        jsr SETLFS
        jsr OPEN
        lda #0
        sta rp_n
@try:   inc rp_n                ; PROBE-REL-nnn, the first not there
        lda rp_n
        cmp #100
        bcc :+
        jmp @fail
:       jsr rp_name
        lda clen
        ldx #<cbuf
        ldy #>cbuf
        jsr SETNAM
        lda #LF_REP
        ldx homedv
        ldy #LF_REP
        jsr SETLFS
        jsr OPEN
        jsr rp_st
        cmp #63                 ; (there: the next)
        bne :+
        lda #LF_REP
        jsr CLOSE
        jmp @try
:       cmp #20
        bcs @fail
        ldx #LF_REP
        jsr CHKOUT
        jsr us_rewind
:       jsr us_byte
        bcs :+
        jsr CHROUT
        jmp :-
:       jsr CLRCHN
        lda #LF_REP
        jsr CLOSE
        jsr rp_st
        cmp #20
        bcs @fail
        dpsay "SAVED: "
        lda clen                ; (the name, without ",S,W")
        sec
        sbc #4
        sta clen
        jsr pr_cbuf
        dpsay " ON DRIVE "
        lda homedv
        jsr prt8
        jsr crlf
        jmp @c
@fail:  lda #LF_REP
        jsr CLOSE
        dpsay "NOT SAVED: "
        ldx #0
:       cpx anslen
        beq :+
        lda ans,x
        cmp #13
        beq :+
        jsr putc
        inx
        bne :-
:       jsr crlf
@c:     lda #LF_RC
        jmp CLOSE

; rp_st: the answer on LF_RC; A its number
rp_st:  lda #0
        sta STATUS
        ldx #LF_RC
        jsr CHKIN
        ldy #0
:       jsr CHRIN
        sta ans,y
        iny
        lda STATUS
        bne :+
        cpy #40
        bcc :-
:       sty anslen
        jsr CLRCHN
        lda #99
        ldx anslen
        cpx #2
        bcc @r
        lda ans
        jsr digit
        bcs @r
        sta acode
        asl a
        asl a
        adc acode
        asl a
        sta acode
        lda ans+1
        jsr digit
        bcs @r
        adc acode
@r:     rts

; rp_name: cbuf = "PROBE-REL-nnn,S,W"
rp_name:
        jsr cb_start
        jsr cb_addi
        .byte "PROBE-", RUN64_RELEASE, "-", 0
        lda rp_n
        ldx #'0'-1
:       inx
        sec
        sbc #100
        bcs :-
        adc #100
        pha
        txa
        jsr cb_addc
        pla
        ldx #'0'-1
:       inx
        sec
        sbc #10
        bcs :-
        adc #10+'0'
        pha
        txa
        jsr cb_addc
        pla
        jsr cb_addc
        jsr cb_addi
        .byte ",S,W", 0
        rts

; us_rewind, us_byte: the report's bytes (usave.inc)
us_rewind:
        lda #<RPT
        sta zq
        lda #>RPT
        sta zq+1
        rts
us_byte:
        lda zq
        cmp logp
        lda zq+1
        sbc logp+1
        bcs @r                  ; (the end: carry set)
        ldy #0
        lda (zq),y
        inc zq
        bne :+
        inc zq+1
:       clc
@r:     rts

; ---------------------------------------------------------------------------
; Shared parts

        .include "detect.inc"   ; det_jiffy
        .include "turbo.inc"    ; tb_find, turbo_now, TB_REG
        .include "parts.inc"    ; pt_gp, pt_gpok, pt_cpstr
        .include "usave.inc"    ; us_send (uci.inc with it)

; ---------------------------------------------------------------------------
; Data

.ifndef DP_ONESEG                ; (else all in the includer's segment, an
        .segment "RODATA"       ;  overlay loaded afresh each time)
.endif

t_rep:   .byte "PROBE"
t_probe: .byte "PROBE", 0
t_prg:   .byte "PRG"
t_dir:   .byte "DIR"
; the clock: NTSC, PAL: the blocks a second's factor (clock * 10 / 254),
; the tenths of a second (clock / 10)
clk_ntsc: .word 40265
          .byte <102273, >102273, ^102273
clk_pal:  .word 38789
          .byte <98525, >98525, ^98525

uk_lo:  .byte <t_u64, <t_u2, <t_ult
uk_hi:  .byte >t_u64, >t_u2, >t_ult
t_u64:  .byte "U64", 0
t_u2:   .byte "1541 ULTIMATE", 0
t_ult:  .byte "AN ULTIMATE", 0
dw_lo:  .byte <t_dw1, <t_dw2
dw_hi:  .byte >t_dw1, >t_dw2
t_dw1:  .byte ", THE ULTIMATE'S IEC DRIVE", 0
t_dw2:  .byte ", IT ANSWERS G-P", 0

uc_hw:  .byte $04, $28, $00             ; control: GET_HWINFO
uc_dos: .byte $01, $01                  ; DOS 1: IDENTIFY
uc_iec: .byte $05, $01                  ; software IEC: IDENTIFY
uc_fat: .byte $05, $22, $02, "X"        ; software IEC: GET_FATNAME (3.15+)
NUC = 4
uc_lo:  .byte <uc_hw, <uc_dos, <uc_iec, <uc_fat
uc_hi:  .byte >uc_hw, >uc_dos, >uc_iec, >uc_fat
uc_len: .byte 3, 2, 2, 4
ucn_lo: .byte <t_uc1, <t_uc2, <t_uc3, <t_uc4
ucn_hi: .byte >t_uc1, >t_uc2, >t_uc3, >t_uc4
t_uc1:  .byte "> GET_HWINFO", 13, 0
t_uc2:  .byte "> DOS IDENTIFY", 13, 0
t_uc3:  .byte "> IEC IDENTIFY", 13, 0
t_uc4:  .byte "> IEC GET_FATNAME X", 13, 0

.ifndef DP_ONESEG
        .segment "BSS"
.endif
homedv:  .res 1
sp_save: .res 1
drv:     .res 1
defdv:   .res 1
defwhy:  .res 1
cdv:     .res 1
pr_dv:   .res 1
wr:      .res 1
old_msg: .res 1
old_cra: .res 1
old_crb: .res 1
tb_sw:   .res 1
tb_old:  .res 1
logoff:  .res 1
uc_i:    .res 1
pc_a:    .res 1
pc_x:    .res 1
pc_y:    .res 1
sd_n:    .res 1
cs_n:    .res 1
clen:    .res 1
cbuf:    .res 41
anslen:  .res 1
ans:     .res 65
acode:   .res 1
to_a:    .res 2
to_st:   .res 1
haveP:   .res 1
origp:   .res 1
npart:   .res 1
pi:      .res 1
plist:   .res NPART
mdok:    .res 1
inP:     .res 1
svok:    .res 1
fp:      .res 2
dflags:  .res 1
dmax:    .res 1
nline:   .res 1
nent:    .res 2
dl_t:    .res 1
lblk:    .res 2
lblen:   .res 1
lbuf:    .res 61
nbuf:    .res 17
tbuf:    .res 3
names:
bigname: .res 17
dir1:    .res 17
prg1:    .res 17
bigblk:  .res 1
ld_end:  .res 2
ld_err:  .res 1
k_rate:  .res 2                 ; (clk_pal or clk_ntsc)
k_tdiv:  .res 4
m1:      .res 2
m2:      .res 2
rt_b:    .res 2
cyc:     .res 4
num:     .res 4
dv:      .res 4
rem:     .res 4
dt:      .res 3
nd:      .res 1
rp_n:    .res 1
gp_c:    .res 1
ps_x:    .res 1
BSS_END:
        .assert BSS_END <= RPT || * >= RPT_END, error, "drvprobe.inc: its BSS in the report"
        .popseg                 ; (the includer's segment again)
.endscope
