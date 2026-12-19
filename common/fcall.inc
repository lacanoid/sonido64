; ===========================================================================
; fcall.inc - the file API's switch for a ca65 program (docs/FILEAPI.md):
; f_call to xdos64's files library when it is there, else to FC_NONE,
; the program's (fs_call: common/fstub.inc's stub; or its own small
; f_read on the KERNAL), or to nothing (carry set, A = FE_IO: the program
; keeps its own KERNAL code then).
;
;   fc_find   once, at the start: f_call pointed; carry clear and fc_lib
;             bit 7 set when the library answered
;   f_call    Y = FN_OPEN ... FN_CLOSE, A/X = the FCB: as fs_call
;
; The probe is the languages' (languages/rt.asm, fprobe): "XU" at XSIG
; and an f_close of file 0 answered; with FC_DIR (a program that reads
; directories, common/fdir.inc) an f_dir of file 0 instead: the KERNAL's
; "not open" (A = 3) from xdos64 0.28 on, A = 0 (no such function) from
; an older one or XDOS64S, which then take FC_NONE. Its FCB is the KERNAL's own FNLEN ..
; FNADR, so the library's copy back changes LA only (0). Needs
; ultapi.inc (XSIG, XSTUB, XFN, uf_f_open) and fstub.inc's names.
; ===========================================================================

.ifndef FC_NONE
FC_NONE = fc_no
FC_NO   = 1
.endif

f_call: jmp FC_NONE

fc_find:
        ldx #5                  ; the probe's FCB: as the KERNAL has it
:       lda FS_FNLEN,x
        sta fc_z,x
        dex
        bpl :-
        inx
        stx fc_z+FC_LFN         ; (file 0)
        stx fc_lib
        lda #<FC_NONE
        ldx #>FC_NONE
        jsr fc_set
        lda XSIG
        cmp #'X'
        bne @no
        lda XSIG+1
        cmp #'U'
        bne @no
        lda #<fc_z
        ldx #>fc_z
.ifdef FC_DIR
        ldy #FN_DIR
        jsr fc_x
        bcc :+
        cmp #1                  ; (A = 0: not there)
        bcc @no
:
.else
        ldy #FN_CLOSE
        jsr fc_x
        bcs @no
.endif
        lda #<fc_x
        ldx #>fc_x
        jsr fc_set
        sec
        ror fc_lib
        clc
        rts
@no:    sec
        rts
fc_set: sta f_call+1
        stx f_call+2
.ifdef FC_NO
        rts
fc_no:  lda #FE_IO
        sec
.endif
        rts
; fc_x: the library's function (uf_f_open + Y) through the stub
fc_x:   pha
        tya
        clc
        adc #uf_f_open
        sta XFN
        pla
        jmp XSTUB
fc_z:   .byte 0, 0, 0, 0, 0, 0
fc_lib: .byte 0                 ; bit 7: the library is there
