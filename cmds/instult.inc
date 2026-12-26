; ===========================================================================
; instult.inc - INSTALLER's fast writing on an Ultimate (docs/INSTALL.md,
; Fast writing): the destination is its software IEC drive, so a file's
; bytes go to its storage by the command interface's DOS target, not over
; the serial bus. The drive makes the file (its name in the Ultimate's file
; system is the firmware's business), GET_FATNAME says where it is, the DOS
; target writes it: OPEN_FILE, WRITE_DATA (512 bytes a command), CLOSE_FILE.
; The first file is read back over the bus and its sum compared; then every
; one by the DOS target (READ_DATA), against what is in memory: not the
; same, it is written again (U_BADS in all). All of it at 1 MHz (u_slow):
; at a U64's 48 single bytes may go wrong. Anything else: u_on 0, and that
; file and the rest go over the bus, as before.
;
;   u_find   u_on 1 when the destination is the Ultimate's
;   u_begin  the file l_name, made and closed, open here: carry clear
;   u_write  wn bytes at bp; u_end: closed. Carry set: not all right
;   u_last   closed, read back and compared: carry clear, or A = 3
;   u_row    under the time: direct, or over the bus and why; u_done: the
;            same on the last page
; u_why, the step it is at, so where it stopped: 1 no command interface
; (nothing said), 2 a disk image, 3 not the Ultimate's drive, 4 the file's
; path (GET_FATNAME), 5 its opening, 6 writing, 7 closing, 8 reading back,
; 9 not the same; then the Ultimate's answer's two digits
; ===========================================================================

U_DOS  = 2                      ; the DOS target (1 is the user's programs')
U_PMAX = 100                    ; a path at most
U_CMAX = U_PMAX+4

uci_ptr = cp
U_BADS = 5                      ; files not the same: this many, then the bus
U_TB   = $D031                  ; the U64's speed (common/turbo.inc)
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
        stx u_bad
        lda #'-'
        sta u_whst
        sta u_whst+1
        inx
        stx u_why
        jsr uci_detect
        lda uci_kind
        beq @r
        inc u_why
        lda flat                ; (a disk image, or no folders: the bus)
        bne @r
        inc u_why
        lda UCI_IEC_ID
        cmp dst
        bne @r
        inc u_on
@r:     rts

u_begin:
        jsr u_slow
        jsr u_beg1
; u_fast: the speed as it was (A, carry kept)
u_fast: php
        pha
        lda u_tb
        sta U_TB
        pla
        plp
        rts
u_slow: lda U_TB
        sta u_tb
        lda #0
        sta U_TB
        rts
u_beg1:
        ldx #4
        stx u_why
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
        ldx #5
        stx u_why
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
        jsr u_slow
        jsr u_wr1
        jmp u_fast
u_wr1:
        ldx #6
        stx u_why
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

u_end:  jsr u_slow
        jsr u_end1
        jmp u_fast
u_end1: lda #0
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

; u_last: the file closed, then read back: its sum that of what was
; written? Not: A = 3, carry set (the file again)
u_last:
        ldx #7
        stx u_why
        jsr u_end
        bcs @off
        lda parts               ; (a long one: sm has all of it)
        bne :+
        jsr sum
:       jsr u_slow
        jsr u_ver
        jsr u_fast
        bcc @r
        inc u_bad
        lda u_bad
        cmp #U_BADS
        bcs @off
        lda #3
        sec
@r:     rts
@off:   jmp u_off

; u_ver: the file at u_cb's path summed as sum does; carry set: not sm
u_ver:
        ldx #8
        stx u_why
        lda #$02                ; OPEN_FILE, to read
        sta u_cb+1
        lda #$01
        sta u_cb+2
        lda u_len
        clc
        adc #4
        tay
        jsr u_send
        bcs @x
        jsr u_00
        bcc :+
@x:     rts
:
        lda #0
        sta u_sm
        sta u_sm+1
@c:     jsr uci_wait_idle
        bcs @r
        ldx #3                  ; READ_DATA, 512
:       lda u_rd,x
        sta UCI_CMD
        dex
        bpl :-
        lda #UCI_PUSH
        sta UCI_CTRL
        lda #0
        sta u_n                 ; (nothing came yet)
@p:     jsr uci_wait
        bcs @r
@b:     lda UCI_STATUS
        bpl @e
        sta u_n
        asl u_sm
        rol u_sm+1
        lda UCI_DATA
        adc u_sm
        sta u_sm
        bcc @b
        inc u_sm+1
        bcs @b
@e:     bit UCI_STATUS          ; (a text: an error's)
        bvc :+
        lda UCI_STAT
        jmp @e
:       lda UCI_STATUS
        and #UCI_STATE
        tax
        lda #UCI_ACCEPT
        sta UCI_CTRL
        cpx #UCI_STATE          ; more parts
        beq @p
        lda u_n
        bne @c
        jsr u_end1
        ldx #9
        stx u_why
        lda u_sm
        cmp sm
        bne @no
        lda u_sm+1
        cmp sm+1
        bne @no
        clc
        rts
@no:    sec
@r:     rts
u_rd:   .byte 2, 0, $04, U_DOS  ; (from its end)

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
u_off:  ldx #1                  ; (its answer kept, to be told)
:       lda uci_st,x
        cmp #'0'
        bcc :+
        cmp #'9'+1
        bcs :+
        sta u_whst,x
:       dex
        bpl :--
        lda u_act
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
        ldx #9
        stx u_why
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

u_row:  lda u_on
        beq u_bus
        lda u_ok                ; (once one was read back right)
        beq @r
        say TM_ROW+2, 11, t_direct
@r:     rts
u_bus:  lda u_why
        cmp #2
        bcc u_r
        lda #TM_ROW+2
        ldx #10
        jsr at
        jmp u_tell
u_done: lda u_on
        beq @bus
        lda #<t_dir2
        ldx #>t_dir2
        jsr puts
        lda u_bad               ; (files written again)
        beq u_r
        lda #<t_bad
        ldx #>t_bad
        jsr puts
        lda u_bad
        jmp put_dec
@bus:   lda u_why
        cmp #2
        bcc u_r
        lda #<t_com
        ldx #>t_com
        jsr puts
        jmp u_tell
        .pushseg
        .segment "CODE"
u_tell: lda #<t_bus
        ldx #>t_bus
        jsr puts
        lda u_why
        ora #'0'
        jsr putc
        lda #' '
        jsr putc
        lda u_whst
        jsr putc
        lda u_whst+1
        jmp putc
        .segment "RODATA"
t_com:  .byte ", ", 0
t_bus:  .byte "OVER THE BUS: ", 0
        .popseg
u_r:    rts

        .segment "HIBSS"
u_why:    .res 1                ; the step (above)
u_whst:   .res 2
u_cb:     .res U_CMAX
u_len:    .res 1
u_len2:   .res 1
u_p:      .res 2
u_n:      .res 2
u_on:     .res 1                ; 1: files go there
u_act:    .res 1                ; 1: the file written is open there
u_ok:     .res 1                ; 1: the first one was read back right
u_sm:     .res 2
u_bad:    .res 1                ; files that were not the same
u_tb:     .res 1
        .popseg
