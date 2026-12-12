; ===========================================================================
; fbline.s - FBLINE, the feedback line's second half (docs/FEEDBACK.md):
; the record made and sent to the Ultimate, or saved on the drive. One copy
; on the disk for every program: a program built with FEEDBACK
; (common/feedback.inc) types the line itself, then loads this file at
; FB_MOD ($C480-$CBFF, the top of EDITOR: what was there is kept under the
; KERNAL meanwhile and put back) and calls it with A/X its parameters:
;   +0  the program's name and version (an address: PETSCII, 0 at the end)
;   +2  the drive it came from
;   +3  (0)
;   +4  the line's length, +5 the line (FB_MAX bytes)
;   +5+FB_MAX  the status line as it was (40 bytes of screen codes)
; It writes its answer on the status line ("SENT", "SAVED", "NOT SAVED:"
; and the drive's words) and returns; registers changed. Zero page: TAPE1
; ($B2-$B3, the tape's), kept and given back, for usave.inc and uci.inc.
;
; The record (PETSCII; tools/fbread.py reads it):
;   RUN64 FEEDBACK 1 CR        the kind and its version
;   NAME VERSION CR            the program's
;   DISKNAME Dn CR             the build: the name of the disk in the drive
;                              the program came from (VOLNAME), the drive
;   THE LINE TYPED CR
;   1000 bytes                 the screen, its status line as it was
; Sent: /SD/RUN64/RESULTS/FEEDBACK-BUILD-nnn.FBK (common/usave.inc, the
; command interface built in; BUILD the disk name's stamp, 2612120708;
; a disk without one: FEEDBACK-nnn.FBK); else, or when that fails, added
; at the end of the SEQ file FEEDBACK on the drive (made when not there).
; ===========================================================================

        .include "sys.inc"

FB_MOD   = $C480
FB_MAX   = 37                   ; (common/feedback.inc)
FB_IDN   = 24                   ; the program's name and version: at most
FB_PN    = 5 + FB_MAX + 40      ; the parameters' bytes
SCREEN   = $0400
FB_ROW   = SCREEN + 24*40
FB_LF    = 13                   ; the file (listing, FEEDBACK)
FB_LFC   = 12                   ; the drive's command channel
FB_SPACE = $A0                  ; a space, as fb_code gives it

        .segment "LOADADDR"
        .word FB_MOD
        .segment "CODE"
        .assert * = FB_MOD, error, "FBLINE: not at FB_MOD"

fb_main:
        sta @p+1                ; the parameters, copied
        stx @p+2
        ldx #FB_PN-1
@p:     lda $FFFF,x
        sta fb_par,x
        dex
        bpl @p
        lda TAPE1               ; (usave.inc's pointer: kept)
        pha
        lda TAPE1+1
        pha
        jsr fb_send
        pla
        sta TAPE1+1
        pla
        sta TAPE1
        rts

fb_send:
        lda #0
        sta fb_tn
        ldx #fb_t_head-fb_txt   ; "RUN64 FEEDBACK 1", the program
        jsr fb_tadd
        lda fb_par              ; its name and version
        sta @id+1
        lda fb_par+1
        sta @id+2
        ldx #0
@id:    lda $FFFF,x
        beq :+
        jsr fb_tput
        inx
        cpx #FB_IDN
        bcc @id
:       lda #13
        jsr fb_tput
        lda #FB_LFC             ; the drive's command channel
        ldx fb_drv
        ldy #15
        jsr SETLFS
        lda #0
        jsr SETNAM
        jsr OPEN
        lda #5                  ; the build: the disk's name, from the
        ldx #<fb_t_dir          ;  header of a listing that matches no
        ldy #>fb_t_dir          ;  file ($:Q#Q: two lines, quick)
        jsr SETNAM
        ldy #0                  ; (as LOAD: the listing)
        jsr fb_fopsa
        bcs @nob
        ldx #FB_LF
        jsr CHKIN
        lda #6+24               ; the load address, link, line number,
        sta fb_i                ;  then up to the quote
:       jsr CHRIN
        cmp #'"'
        beq @nm0
        jsr READST
        bne @nob
        dec fb_i
        bne :-
        beq @nob
@nm0:   lda #16                 ; the name: at most 16
        sta fb_i
@nm:    jsr CHRIN
        cmp #'"'
        beq @nob
        pha
        jsr READST
        tax
        pla
        cpx #0
        bne @nob
        jsr fb_tput
        dec fb_i
        bne @nm
@nob:   lda #<fb_tb             ; the build, for the file's name
        ldx #>fb_tb             ;  (FEEDBACK-BUILD-nnn.FBK): the record
        ldy fb_tn               ;  so far ends with the disk's name, and
        jsr us_build            ;  a CR before it (us_build: the last word)
        jsr fb_fclose
        lda #' '
        jsr fb_tput
        lda #'D'
        jsr fb_tput
        lda fb_drv              ; the drive: 8-19
        cmp #10
        bcc :+
        pha
        lda #'1'
        jsr fb_tput
        pla
        sbc #10
:       ora #'0'
        jsr fb_tput
        lda #13
        jsr fb_tput
        ldx #0                  ; the line
:       cpx fb_len
        beq :+
        lda fb_line,x
        jsr fb_tput
        inx
        bne :-
:       lda #13
        jsr fb_tput
        lda #<fb_t_fbk          ; the Ultimate: /SD/RUN64/RESULTS/
        ldx #>fb_t_fbk          ;  FEEDBACK-BUILD-nnn.FBK
        ldy #12
        jsr us_send
        ldx #fb_t_sent-fb_txt   ; "SENT"
        bcc @msg
        lda #12                 ; else the drive: FEEDBACK,S,A (added at
        ldx #<fb_t_app          ;  the end)
        ldy #>fb_t_app
        jsr fb_fopen
        bcs @nodrv
        jsr fb_ok
        beq @wr
        jsr fb_fclose           ; (62: not there yet) made
        lda #12                 ; FEEDBACK,S,W
        ldx #<fb_t_new
        ldy #>fb_t_new
        jsr fb_fopen
        bcs @nodrv
        jsr fb_ok
        bne @err
@wr:    ldx #FB_LF
        jsr CHKOUT
        jsr us_rewind
:       jsr us_byte
        bcs :+
        jsr CHROUT
        jmp :-
:       jsr fb_fclose
        jsr fb_ok
        bne @err
        ldx #fb_t_saved-fb_txt  ; "SAVED"
@msg:   jsr fb_msg
        jmp @cl
@nodrv: lda #0
        sta fb_esn
@err:   ldx #fb_t_not-fb_txt    ; "NOT SAVED: " the drive's words
        jsr fb_msg
        ldx #0
:       cpx fb_esn
        beq @cl
        lda fb_es,x
        jsr fb_code
        sta FB_ROW,y
        inx
        iny
        cpy #40
        bcc :-
@cl:    jsr CLRCHN
        lda #FB_LF
        jsr CLOSE
        lda #FB_LFC
        jmp CLOSE

; fb_tadd: the text at fb_txt+X (to its 0) added to the record's text
fb_tadd:
        lda fb_txt,x
        beq @r
        jsr fb_tput
        inx
        bne fb_tadd
@r:     rts
fb_tput:
        ldy fb_tn
        sta fb_tb,y
        inc fb_tn
        rts

; fb_msg: the status line cleared, the text at fb_txt+X on it; Y after
fb_msg: ldy #39
        lda #FB_SPACE
:       sta FB_ROW,y
        dey
        bpl :-
        iny
:       lda fb_txt,x
        beq @r
        jsr fb_code
        sta FB_ROW,y
        inx
        iny
        bne :-
@r:     rts

; fb_code: PETSCII A -> the code on the screen ($80 + the screen code)
fb_code:
        and #$7F
        cmp #$60
        bcc :+
        sbc #$20
:       cmp #$40
        bcc :+
        sbc #$40
:       ora #$80
        rts

; fb_fopen: OPEN FB_LF,drive,2, the name A/X/Y as SETNAM's, then the
; drive's status read (fb_es); carry set: no drive
fb_fopen:
        jsr SETNAM
        ldy #2
fb_fopsa:                       ; (Y the secondary address)
        lda #FB_LF
        ldx fb_drv
        jsr SETLFS
        jsr OPEN
        bcs :+
        jsr fb_err
        clc
:       rts

; fb_fclose: the file closed, the drive's status read
fb_fclose:
        jsr CLRCHN
        lda #FB_LF
        jsr CLOSE
; fb_err: the drive's status into fb_es (fb_esn bytes)
fb_err: lda #0
        sta fb_esn
        sta fb_es
        ldx #FB_LFC
        jsr CHKIN
        bcs @x
@l:     jsr CHRIN
        cmp #13
        beq @x
        ldx fb_esn
        cpx #31
        bcs :+
        sta fb_es,x
        inc fb_esn
:       jsr READST
        beq @l
@x:     jmp CLRCHN

; fb_ok: Z set when the drive said "00"
fb_ok:  lda fb_es
        cmp #'0'
        bne :+
        lda fb_es+1
        cmp #'0'
:       rts

; us_rewind, us_byte: the record, a byte at a time (for usave.inc and the
; drive): the text, then the screen, its status line as it was
us_rewind:
        lda #0
        sta fb_ph
        sta fb_i
        rts
us_byte:
        lda fb_ph
        bne @scr
        ldx fb_i
        cpx fb_tn
        bcs @t
        inc fb_i
        lda fb_tb,x
        clc
        rts
@t:     inc fb_ph
        lda #<SCREEN
        sta @rd+1
        lda #>SCREEN
        sta @rd+2
@scr:   lda @rd+1
        ldx @rd+2
        cmp #<FB_ROW            ; the status line: as it was
        bne :+
        cpx #>FB_ROW
        bne :+
        lda #<fb_srow
        sta @rd+1
        lda #>fb_srow
        sta @rd+2
:       cmp #<(fb_srow+40)      ; the end
        bne @rd
        cpx #>(fb_srow+40)
        bne @rd
        sec
        rts
@rd:    lda SCREEN
        inc @rd+1
        bne :+
        inc @rd+2
:       clc
        rts

fb_txt:
fb_t_head:  .byte "RUN64 FEEDBACK 1", 13, 0
fb_t_sent:  .byte "SENT", 0
fb_t_saved: .byte "SAVED", 0
fb_t_not:   .byte "NOT SAVED: ", 0
fb_t_dir:   .byte "$:Q#Q"
fb_t_app:   .byte "FEEDBACK,S,A"
fb_t_new:   .byte "FEEDBACK,S,W"
fb_t_fbk:   .byte "FEEDBACK.FBK"

; the Ultimate: usave.inc over its own uci.inc (no xdos64 needed); the
; answers over the command being sent (it has gone by then)
uci_ptr = TAPE1
UCI_EXT = 1
        .include "usave.inc"
        .segment "BSS"
uci_kind: .res 1
uci_len:  .res 1
uci_n:    .res 1
uci_more: .res 1
uci_sn:   .res 1
uci_st:   .res UCI_ST
uci_buf = us_cbuf               ; (UCI_BUF bytes: the answers, unused)

fb_par:                         ; the parameters
          .res 2
fb_drv:   .res 1
          .res 1
fb_len:   .res 1
fb_line:  .res FB_MAX
fb_srow:  .res 40
          .assert * - fb_par = FB_PN, error, "fb_par"
fb_tb:    .res 17 + FB_IDN+1 + 16+5 + FB_MAX+1 ; the record's text (its
                                ;  four lines)
fb_tn:    .res 1
fb_i:     .res 1
fb_ph:    .res 1
fb_es     = us_fn               ; the drive's status (32 bytes; after
                                ;  us_send, or before it builds us_fn)
fb_esn:   .res 1
          .assert * <= $CC00, error, "FBLINE: past $CBFF (CORE)"
