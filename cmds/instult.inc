; ===========================================================================
; instult.inc - INSTALLER's fast writing on an Ultimate (docs/INSTALL.md,
; Fast writing): the destination is its software IEC drive, so a file's
; bytes go to its storage by the command interface's DOS target, not over
; the serial bus. The drive makes the file (its name in the Ultimate's file
; system is the firmware's business), GET_FATNAME says where it is, the DOS
; target writes it: OPEN_FILE, WRITE_DATA (512 bytes a command), CLOSE_FILE.
; The first file is read back over the bus and its sum compared. Anything
; wrong: u_on 0, and that file and the rest go over the bus, as before.
;
;   u_find   u_on 1 when the destination is the Ultimate's
;   u_begin  the file l_name, made and closed, open here: carry clear
;   u_write  wn bytes at bp; u_end: closed. Carry set: not all right
; ===========================================================================

U_DOS  = 2                      ; the DOS target (1 is the user's programs')
U_PMAX = 100                    ; a path at most
U_CMAX = U_PMAX+4

uci_ptr = cp
UCI_SMALL = 1                   ; (an Ultimate; which one is not asked)
UCI_LONG  = 5                   ; seconds: an SD card takes its time
        .pushseg
        .segment "HICODE"
        .include "uci.inc"     ; (its variables: the exchange area's, ultapi.inc)
        .popseg

        .pushseg
        .segment "HICODE"
u_find: ldx #0
        stx u_on
        stx u_act
        stx u_ok
        jsr uci_detect
        lda uci_kind
        beq @r
        lda flat                ; (a disk image, or no folders: the bus)
        bne @r
        lda UCI_IEC_ID
        cmp dst
        bne @r
        inc u_on
@r:     rts

u_begin:
        lda #$05                ; GET_FATNAME, channel 2, the name
        sta u_cb
        lda #$22
        sta u_cb+1
        lda #2
        sta u_cb+2
        ldx #0
:       lda l_name,x
        sta u_cb+3,x
        inx
        cpx l_nlen
        bne :-
        lda #','                ; its type: without it the answer is a
        sta u_cb+3,x            ;  pattern, NAME.???
        lda l_type
        sta u_cb+4,x
        txa
        clc
        adc #5
        tay
        jsr u_send
        bcs u_no
        lda uci_st              ; (a 0, not a text, when all is right)
        beq :+
        cmp #'0'
        bne u_no
:       ldy uci_n
        beq u_no
        cpy #U_PMAX
        bcs u_no
        lda uci_buf             ; an absolute path
        cmp #'/'
        bne u_no
        lda #0                  ; OPEN_FILE, written over, the path, $00
        sta u_cb+3,y
        sty u_len
        ldx #0                  ; (in no folder with a "." in its name: a
:       lda uci_buf-1,y         ;  disk image's)
        sta u_cb+2,y
        cmp #'/'
        bne :+
        inx                     ; (past the last "/")
:       cmp #'.'
        bne :+
        cpx #0
        bne u_no
:       dey
        bne :---
        lda #U_DOS
        sta u_cb
        lda #$02
        sta u_cb+1
        lda #$0A                ; (write, create always; else as the manual
@op:    sta u_cb+2              ;  has it, create new too)
        lda u_len
        clc
        adc #4
        tay
        jsr u_send
        bcs u_no
        jsr u_00
        bcc :+
        lda u_cb+2
        cmp #$0E
        beq u_no
        lda #$0E
        bne @op
:       inc u_act
        rts
u_no:   sec
        rts

u_write:
        lda bp                  ; (cp is uci_ptr's)
        sta u_p
        lda bp+1
        sta u_p+1
        lda wn
        sta u_n
        lda wn+1
        sta u_n+1
@c:     lda u_n
        ora u_n+1
        clc
        beq @r
        jsr uci_wait_idle
        bcs @r
        lda #U_DOS
        sta UCI_CMD
        lda #$05                ; WRITE_DATA, two bytes, up to 512
        sta UCI_CMD
        lda #0
        sta UCI_CMD
        sta UCI_CMD
        lda bp
        pha
        lda bp+1
        pha
        lda u_p
        sta bp
        lda u_p+1
        sta bp+1
        ldx #2
@pg:    ldy #0
        lda u_n+1
        beq @part
:       lda (bp),y
        sta UCI_CMD
        iny
        bne :-
        inc bp+1
        dec u_n+1
        dex
        bne @pg
        beq @go
@part:  cpy u_n                 ; (less than a page: the last)
        beq :+
        lda (bp),y
        sta UCI_CMD
        iny
        bne @part
:       lda #0
        sta u_n
@go:    lda bp
        sta u_p
        lda bp+1
        sta u_p+1
        pla
        sta bp+1
        pla
        sta bp
        lda #UCI_PUSH
        sta UCI_CTRL
        jsr uci_answer
        bcs @r
        jsr u_00
        bcc @c
@r:     rts

u_end:  lda #0
        sta u_act
        lda #U_DOS
        sta u_cb
        lda #$03                ; CLOSE_FILE
        sta u_cb+1
        ldy #2
        jsr u_send
        bcs @r
        jmp u_00
@r:     rts

; u_send: the command in u_cb, Y long
u_send: sty u_len2
        jsr uci_wait_idle
        bcs :+
        ldy u_len2
        lda #<u_cb
        ldx #>u_cb
        jmp uci_cmd
:       rts

; u_00: carry clear when the status is "00", or none
u_00:   lda uci_sn
        beq @ok
        lda uci_st
        cmp #'0'
        bne @no
        lda uci_st+1
        cmp #'0'
        bne @no
@ok:    clc
        rts
@no:    sec
        rts

; o_rw, o_close: the file written, there or over the bus (A/X the length)
o_rw:   ldy u_act
        bne :+
        ldy #FN_WRITE
        jmp f_rw
:       jmp u_write
o_close:
        lda u_act
        bne :+
        jmp f_close
:       jmp u_end

; u_off: no more of it; A = 3, carry set: the file again, over the bus
u_off:  lda u_act
        beq :+
        jsr u_end
:       lda #0
        sta u_on
        lda #3
        sec
        rts

; u_check: the first file written there, read back over the bus: the same
; sum? Carry set: A as one's (3: no)
u_check:
        lda u_on
        beq @ok
        lda u_ok
        ora parts               ; (a short one)
        bne @ok
        jsr sum
        lda sm
        sta u_sm
        lda sm+1
        sta u_sm+1
        lda dst
        jsr f_in
        bcc :+
        cmp #2                  ; (stopped)
        bne u_off
        sec
        rts
:       jsr sum
        lda sm
        cmp u_sm
        bne u_off
        lda sm+1
        cmp u_sm+1
        bne u_off
        inc u_ok
@ok:    clc
        rts

        .segment "HIBSS"
u_cb:     .res U_CMAX
u_len:    .res 1
u_len2:   .res 1
u_p:      .res 2
u_n:      .res 2
u_on:     .res 1                ; 1: files go there
u_act:    .res 1                ; 1: the file written is open there
u_ok:     .res 1                ; 1: the first one was read back right
u_sm:     .res 2
        .popseg
