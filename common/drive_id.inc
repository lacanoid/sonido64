; ===========================================================================
; drive_id.inc - a drive's kind and what it says it is (docs/DISKUTIL.md,
; How it is built): SYSINFO's way (cmds/sysinfo.s, drive_id), read only
; (UI, which resets a CBM drive, only when nothing else named it: an
; sd2iec, where it only sets the 73): the command channel's first answer
; when it is the power-on message (73); the two bytes at DOS_SIG ("54" a
; 1541, "57" a 1571) and CBM DOS's name where it keeps it (M-R); the
; Ultimate's software IEC drive (the command interface's IEC_ID register);
; the names in the text ("1581", "SD2IEC", "UIEC", "CMD FD", "CMD HD",
; "ULTIMATE", "VICE FS"); CMD's two bytes at CMD_SIG ("FD", "HD"). Nothing written,
; no drive code. (SYSINFO keeps its own: it does more, UI and the clock.)
;
;   di_there  drive A: carry set when it does not answer (talked to, the
;             KERNAL would wait for it for ever)
;   di_id     drive A: di_kind (DK_NONE ... DK_VICE), di_txt (di_len: what
;             it says it is, 24 at most, top bits off). Opens and closes
;             file DI_LF (default 15) on channel 15. A, X, Y changed
;
; Needs sys.inc (SETNAM SETLFS OPEN CLOSE CHKIN CHKOUT CHRIN CHROUT CLRCHN
; READST LISTEN SECOND UNLSN STATUS) and ucidefs.inc (UCI_ID, UCI_IEC_ID).
; About 420 bytes of code and texts, 60 of BSS.
; ===========================================================================

.ifndef DI_LF
DI_LF = 15
.endif
DI_MAX = 26

DK_NONE   = 0                   ; the kinds (di_kind)
DK_OTHER  = 1
DK_1541   = 2
DK_1571   = 3
DK_1581   = 4
DK_SD2IEC = 5
DK_CMDFD  = 6
DK_CMDHD  = 7
DK_ULT    = 8
DK_VICE   = 9                   ; VICE's file system drive (a folder)

DI_SIG    = $E5C5               ; a 1541's, 1571's DOS: "54", "57"
DI_NAME71 = $E5B7               ;  its name, "CBM DOS V2.6 1541"
DI_NAME81 = $A6DB               ; a 1581's, "CBM DOS V10 1581"
DI_CMDSIG = $FEA4               ; a CMD drive's: "FD" or "HD"

di_there:
        pha
        lda #0
        sta STATUS
        pla
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a
        rts

di_id:  sta di_drv
        lda #DK_NONE
        sta di_kind
        lda #0
        sta di_len
        sta di_sig
        lda di_drv
        jsr di_there
        bcc :+
        rts
:       lda #DK_OTHER
        sta di_kind
        lda #0
        jsr SETNAM
        lda #DI_LF
        ldx di_drv
        ldy #15
        jsr SETLFS
        jsr OPEN
        jsr di_st               ; the first answer: 73, its text
        jsr di_73
        ldx #di_m_sig-di_mrs    ; DOS_SIG
        jsr di_mr
        bcs :+
        lda di_mrb
        sta di_sig
        lda di_mrb+1
        sta di_sig+1
:       lda di_len
        bne @cls
        ldx #0                  ; CBM DOS's name, a 1541's or a 1581's
        jsr di_name
        bcs @cls
        ldx #di_m_81-di_mrs
        jsr di_name
@cls:   jsr di_cls
        bcs @end
        lda di_len              ; no name at all: UI, its 73 after half a
        bne @end                ;  second (an sd2iec whose 73 was read)
        ldx #DI_LF
        jsr CHKOUT
        bcs @end
        lda #'U'
        jsr CHROUT
        lda #'I'
        jsr CHROUT
        jsr CLRCHN
        ldx #30
:       lda TIME+2
:       cmp TIME+2
        beq :-
        dex
        bne :--
        jsr di_st
        jsr di_73
        jsr di_cls
@end:   jsr CLRCHN
        lda #DI_LF
        jmp CLOSE

; di_cls: di_kind from what is known; carry set when it was found
di_cls: lda UCI_ID              ; the Ultimate's software IEC drive
        cmp #UCI_IDENT
        bne :+
        lda UCI_IEC_ID
        cmp di_drv
        bne :+
        lda #DK_ULT
        bne @set
:       lda di_sig              ; "54", "57"
        cmp #'5'
        bne @txt
        lda di_sig+1
        ldy #DK_1541
        cmp #'4'
        beq @sety
        ldy #DK_1571
        cmp #'7'
        beq @sety
@txt:   ldy #DI_NSTR-1          ; the names, from the last
:       jsr di_has
        bcs :+
        dey
        bpl :-
        bmi @cmd
:       lda di_skind,y
        bne @set
@cmd:   ldx #di_m_cmd-di_mrs    ; CMD_SIG
        jsr di_mr
        bcs @end
        lda di_mrb+1
        cmp #'D'
        bne @end
        lda di_mrb
        ldy #DK_CMDFD
        cmp #'F'
        beq @sety
        ldy #DK_CMDHD
        cmp #'H'
        bne @end
@sety:  tya
@set:   sta di_kind
        sec
        rts
@end:   clc
        rts

; di_73: an answer of 73 (di_st's): its text into di_txt, di_len
di_73:  lda di_mrb
        cmp #'7'
        bne @r
        lda di_mrb+1
        cmp #'3'
        bne @r
        ldy #0                  ; "73,TEXT,00,00": TEXT
:       iny
        cpy di_n
        bcs @r
        lda di_mrb,y
        cmp #','
        bne :-
        ldx #9                  ; "COPYRIGHT " (a 1581's) left out
:       lda di_mrb+3,x          ; (Y is 2: "73,")
        cmp di_s10,x
        bne :+
        dex
        bpl :-
        tya
        clc
        adc #10
        tay
:       ldx #0
:       iny
        cpy di_n
        bcs :+
        lda di_mrb,y
        cmp #','
        beq :+
        sta di_txt,x
        inx
        cpx #DI_MAX
        bcc :-
:       stx di_len
@r:     rts

; di_st: the drive's answer (a line, 40 at most) into di_mrb (di_n)
di_st:  ldx #DI_LF
        jsr CHKIN
        ldy #0
        bcs @e
@r:     sty di_y
        jsr CHRIN
        ldy di_y
        cmp #$0D
        beq @e
        sta di_mrb,y
        iny
        cpy #40
        bcs @e
        jsr READST
        ldy di_y
        iny
        and #$C0
        beq @r
@e:     sty di_n
        jmp CLRCHN

; di_mr: the M-R at di_mrs + X sent, its bytes into di_mrb (di_n); carry
; set: no answer
di_mr:  lda di_mrs+5,x
        sta di_n
        stx di_x
        ldx #DI_LF
        jsr CHKOUT
        bcs @no
        ldx di_x
        ldy #6
:       lda di_mrs,x
        jsr CHROUT
        inx
        dey
        bne :-
        jsr CLRCHN
        ldx #DI_LF
        jsr CHKIN
        bcs @no
        ldy #0
:       sty di_y
        jsr CHRIN
        ldy di_y
        and #$7F
        sta di_mrb,y
        iny
        cpy di_n
        bcc :-
        jsr CLRCHN
        clc
        rts
@no:    jsr CLRCHN
        sec
        rts

; di_name: the M-R at di_mrs + X: carry set when it is a name ("CBM DOS",
; or "JIFFY" in it), di_txt (di_len) then holds it
di_name:
        stx di_mrx
        jsr di_mr
        bcs @no
        ldx #0
:       lda di_mrb,x
        sta di_txt,x
        inx
        cpx di_n
        bcc :-
        stx di_len
        ldy #DI_S_CBM
        jsr di_has
        bcs @r
        ldy #DI_S_JIFFY
        jsr di_has
        bcs @jd
        lda #0
        sta di_len
@no:    clc
@r:     rts
@jd:    ldx #DI_NJD-1           ; "1541 JIFFYDOS", "1581 JIFFYDOS" by the
:       lda di_jd,x             ;  place (its own text has no number)
        sta di_txt,x
        dex
        bpl :-
        lda #DI_NJD
        sta di_len
        lda di_mrx
        beq @r                  ; (carry set)
        lda #'8'
        sta di_txt+2
        rts

; di_has: carry set when di_txt has string Y (Y kept)
di_has: lda di_slo,y
        sta @s+1
        lda di_shi,y
        sta @s+2
        lda #0
        sta di_x
@at:    lda di_x
        clc
        adc di_slen,y
        bcs @no
        cmp di_len
        beq :+
        bcs @no
:       sty di_y
        ldx di_x
        ldy #0
@s:     lda $FFFF,y
        cmp di_txt,x
        bne @nx
        inx
        iny
        tya
        ldy di_y
        cmp di_slen,y
        bcc :+
        sec
        rts
:       tay
        bne @s
@nx:    ldy di_y
        inc di_x
        bne @at
@no:    clc
        rts

        .pushseg
        .segment "RODATA"
di_mrs:
di_m_41:  .byte "M-R", <DI_NAME71, >DI_NAME71, 17
di_m_81:  .byte "M-R", <DI_NAME81, >DI_NAME81, 16
di_m_sig: .byte "M-R", <DI_SIG, >DI_SIG, 2
di_m_cmd: .byte "M-R", <DI_CMDSIG, >DI_CMDSIG, 2
; the names looked for: the kinds' (checked from the last: the Ultimate's,
; CMD's, sd2iec's before the numbers), then CBM DOS's and JiffyDOS's
DI_NSTR    = 9
DI_S_CBM   = 9
DI_S_JIFFY = 10
di_slo:  .byte <di_s0, <di_s1, <di_s2, <di_s3, <di_s4, <di_s5, <di_s6, <di_s7, <di_s11, <di_s8, <di_s9
di_shi:  .byte >di_s0, >di_s1, >di_s2, >di_s3, >di_s4, >di_s5, >di_s6, >di_s7, >di_s11, >di_s8, >di_s9
di_slen: .byte 4, 4, 4, 6, 4, 6, 6, 8, 7, 7, 5
di_skind: .byte DK_1541, DK_1571, DK_1581, DK_SD2IEC, DK_SD2IEC, DK_CMDFD, DK_CMDHD, DK_ULT, DK_VICE
di_s0:   .byte "1541"
di_s1:   .byte "1571"
di_s2:   .byte "1581"
di_s3:   .byte "SD2IEC"
di_s4:   .byte "UIEC"
di_s5:   .byte "CMD FD"
di_s6:   .byte "CMD HD"
di_s7:   .byte "ULTIMATE"
di_s11:  .byte "VICE FS"
di_s8:   .byte "CBM DOS"
di_s9:   .byte "JIFFY"
di_s10:  .byte "COPYRIGHT "
di_jd:   .byte "1541 JIFFYDOS"
DI_NJD = * - di_jd
; the kinds' names, 6 at most (di_kname + DK * 6)
di_kname: .byte "-     ", "OTHER ", "1541  ", "1571  ", "1581  "
          .byte "SD2IEC", "CMD FD", "CMD HD", "ULT   ", "VICEFS"

        .segment "BSS"
di_drv:  .res 1
di_kind: .res 1
di_len:  .res 1
di_txt:  .res DI_MAX+16         ; (a name read whole: up to 17, M-R's 16-17)
di_sig:  .res 2
di_mrb:  .res 40
di_n:    .res 1
di_x:    .res 1
di_mrx:  .res 1
di_y:    .res 1
        .popseg
