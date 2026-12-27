; ===========================================================================
; dfile.inc - a document's file on a drive, and text on the screen: the
; routines KLANG and ORGEL each have a copy of, once, for the programs from
; DRUM on (docs/APPS.md, Files)
;
;   take_args   NAME [,U] [/Dn] typed after the program: fname, flen; adrive
;   read_file   the file nbuf (nlen) from lp up to the address lim (16 bits)
;   write_file  the bytes from lp up to lim as the USR file nbuf, the old one
;               scratched first
;               both: carry clear done; set: A 0 the drive's error (stbuf,
;               status_msg shows it), 1 too long
;   at, puts, putc, scr_rev   text reversed at row X, column Y
;
; The program gives cp, dp, ep, lp (zero page), drive, SCREEN, COLRAM,
; NAME_MAX, msg_e; an IRQ of its own must be off while a drive is used.
; ===========================================================================
LF_FILE  = 2
LF_CMD   = 15

; take_args: the command line (SHELL.md, Arguments): PROG ["]NAME["]
; [,U] [/Dn] -> fname, flen (0: none); /Dn the drive, adrive (0: none),
; as MIDIPLAY takes it
take_args:
        lda #0
        sta flen
        sta adrive
        lda BUF                 ; run from BASIC: none
        bmi @r
        ldy COUNT
:       lda BUF,y               ; spaces
        cmp #' '
        bne :+
        iny
        bne :-
:       ldx #0
        cmp #'"'
        bne @plain
        iny
:       lda BUF,y               ; "NAME"
        beq @got
        cmp #'"'
        beq @got
        jsr @add
        iny
        bne :-
@plain: lda BUF,y               ; NAME up to a space or a comma
        beq @got
        cmp #' '
        beq @got
        cmp #','
        beq @got
        jsr @add
        iny
        bne @plain
@got:   stx flen
@sl:    lda BUF,y               ; then /Dn: the drive
        beq @r
        iny
        cmp #'/'
        bne @sl
        lda BUF,y
        cmp #'D'
        bne @sl
        iny
        ldx #0                  ; X: the number
@dig:   lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs @dn
        sta ta_d
        txa                     ; X x 10 + the digit
        asl a
        sta ta_t
        asl a
        asl a
        clc
        adc ta_t
        adc ta_d
        tax
        iny
        bne @dig
@dn:    cpx #8                  ; 8-30
        bcc @r
        cpx #31
        bcs @r
        stx adrive
@r:     rts
@add:   cpx #NAME_MAX
        bcs :+
        sta fname,x
        inx
:       rts

; read_file: the file nbuf (nlen) read from lp up to lim; carry
; clear: read, lp past its end. Carry set: A = 0 the drive's error
; (stbuf), 1 too long
read_file:
        lda #0
        sta wmode
        jsr SETNAM              ; the command channel
        jsr cmd_open
        bcc :+
        lda #0
        rts
:       lda #0                  ; as named (PRG, SEQ), then as a USR file
        sta try_usr
@open:  jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @kerr
        jsr read_status         ; there? (62: not found)
        bcc @found
        cmp #64                 ; 64, FILE TYPE MISMATCH: USR
        bne @bad
        lda try_usr
        bne @bad
        inc try_usr
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jmp @open
@found: ldx #LF_FILE
        jsr CHKIN
        bcs @kerr
@rd:    lda lp                  ; full: too long
        cmp lim
        bne :+
        lda lp+1
        cmp lim+1
        beq @long
:       jsr CHRIN
        ldy #0
        sta (lp),y
        inc lp
        bne :+
        inc lp+1
:       jsr READST
        beq @rd
        and #$BF                ; anything but the end: an error
        bne @kerr
        jsr close_file
        lda #0
        rts                     ; (carry from close_file)
@long:  jsr close_file
        lda #1
        sec
        rts
@kerr:  jsr read_status
@bad:   jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        lda #0
        sec
        rts

; close_file: the file closed, the drive's answer read; carry set when
; it is an error
close_file:
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr read_status
        php
        jsr cmd_close
        plp
        rts

; set_name: SETNAM with "0:" (unless the name has a colon: a path), the
; name, and ",U" on the second try (",U,W" to write: wmode)
set_name:
        ldx #0
        ldy #0
        jsr name_at
        lda try_usr
        beq :+
        lda #','
        sta cmdbuf,x
        inx
        lda #'U'
        sta cmdbuf,x
        inx
        lda wmode
        beq :+
        lda #','
        sta cmdbuf,x
        inx
        lda #'W'
        sta cmdbuf,x
        inx
:       txa
        ldx #<cmdbuf
        ldy #>cmdbuf
        jmp SETNAM

; name_at: "0:" and the name (nbuf, nlen) into cmdbuf from X (with a
; colon in the name, a path: the name alone); A, X = the length
name_at:
        ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        iny
        cmp #':'
        bne :-
        ldy #0                  ; (a colon: as it is)
        beq @name
:       lda #'0'
        sta cmdbuf,x
        inx
        lda #':'
        sta cmdbuf,x
        inx
        ldy #0
@name:  cpy nlen
        beq :+
        lda nbuf,y
        sta cmdbuf,x
        inx
        iny
        bne @name
:       txa
        rts

; cmd_open: channel 15 opened (the name set before); carry set: no drive
cmd_open:
        lda #LF_CMD
        ldx drive
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs nodev
        jsr READST
        bmi nodev
        clc
        rts
cmd_close:
        jsr CLRCHN
        lda #LF_CMD
        jmp CLOSE

; read_status: the drive's status line into stbuf; A = its number,
; carry set when it is an error (20 or more; 99: no drive)
read_status:
        ldx #LF_CMD
        jsr CHKIN
        bcs nodev
        ldy #0
@rd:    sty st_y
        jsr CHRIN
        ldy st_y
        cmp #$0D
        beq @end
        cpy #38
        bcs :+
        sta stbuf,y
        iny
:       sty st_y
        jsr READST
        ldy st_y
        and #$80                ; no drive
        bne nodev
        jsr READST
        ldy st_y
        and #$40                ; the end of the line
        beq @rd
@end:   sty stlen
        jsr CLRCHN
        lda stbuf               ; "nn,..." -> nn
        and #$0F
        asl a
        sta st_y
        asl a
        asl a
        adc st_y
        sta st_y
        lda stbuf+1
        and #$0F
        adc st_y
        cmp #20
        rts
nodev:  jsr cmd_close
        ldx #txt_nodrive_len-1
:       lda txt_nodrive,x
        sta stbuf,x
        dex
        bpl :-
        lda #txt_nodrive_len
        sta stlen
        lda #99
        sec
        rts

; status_msg: the drive's status line on the status line
status_msg:
        ldy stlen
        lda #0
        sta stbuf,y
        lda #<stbuf
        ldy #>stbuf
        jmp msg_e

; at: dp = the screen at row X, column Y; ep its colour RAM
at:     tya
        clc
        adc row_lo,x
        sta dp
        sta ep
        lda row_hi,x
        adc #0
        sta dp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta ep+1
        rts

; puts: the text at A/Y ($00 at its end) at dp, reversed; dp moves on
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr putc
        inc cp
        bne :-
        inc cp+1
        bne :-
:       rts

; putc: A (ASCII, or a screen code from $A0) at dp, reversed; dp moves on
putc:   cmp #$A0
        bcs :+
        jsr scr_rev
:       sty pc_y
        ldy #0
        sta (dp),y
        ldy pc_y
        inc dp
        bne :+
        inc dp+1
:       rts

; scr_rev: ASCII (PETSCII) to a reversed screen code
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; write_file: (above)
write_file:
        lda #'S'                ; "S0:NAME": scratched (62: not there)
        sta cmdbuf
        ldx #1
        ldy #0
        jsr name_at
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr SETNAM
        jsr cmd_open
        bcs @err
        jsr read_status
        bcc @open
        cmp #62
        beq @open
        jsr cmd_close
@err:   lda #0
        sec
        rts
@open:  lda #1                  ; "0:NAME,U,W"
        sta try_usr
        sta wmode
        jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @kerr
        jsr read_status
        bcs @bad
        ldx #LF_FILE
        jsr CHKOUT
        bcs @kerr
@wr:    lda lp
        cmp lim
        lda lp+1
        sbc lim+1
        bcs @end
        ldy #0
        lda (lp),y
        jsr CHROUT
        inc lp
        bne @wr
        inc lp+1
        bne @wr
@end:   jmp close_file          ; (carry: the drive's answer)
@kerr:  jsr read_status
@bad:   jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        lda #0
        sec
        rts

        .pushseg
        .segment "RODATA"
row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
        .segment "BSS"
drive:     .res 1
adrive:    .res 1               ; the drive from /Dn (0: none)
ta_d:      .res 1               ; (take_args)
ta_t:      .res 1
fname:     .res NAME_MAX        ; the name typed after the program
flen:      .res 1
nbuf:      .res NAME_MAX        ; the file's name
nlen:      .res 1
lim:       .res 2
try_usr:   .res 1
wmode:     .res 1
cmdbuf:    .res NAME_MAX+8
stbuf:     .res 40
stlen:     .res 1
st_y:      .res 1
pc_y:      .res 1
        .popseg
