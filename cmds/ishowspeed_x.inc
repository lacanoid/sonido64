; ===========================================================================
; ishowspeed_x.inc - ISHOWSPEED's tests of 0.20 (docs/ISHOWSPEED.md):
;   I  run64's folder against the disk image in it: BALLS from each
;   U  the Ultimate's own file access, its command interface's DOS target
;      (was ULTSPEED; docs/FILEAPI.md, Next)
;   N  the Ultimate's network, with tools/netspeed.py on a computer (make
;      netspeed; NETSPEED's tests, docs/WWW64.md, NETSPEED)
; in HICODE. The computer is sent a letter and n (n x 256 bytes): "E" b
; the byte b comes back; "D" n: n pages come; "U" n: n pages follow, "K"
; comes back; "Q" 0: the end. A page's bytes: their number EOR $20 + page
; ===========================================================================

NS_PORT  = 6464
NT       = 3                    ; the network target
N_ECHO   = 16                   ; bytes there and back: the mean of 16
N_SCR    = 8                    ; 1 KB asked for: the mean of 8
nc       = us_cbuf              ; a network command (usave.inc's buffer)

        .include "turbo.inc"

; k_img, k_ult, k_net: one group's tests run, the cursor on its first
k_img:  ldx #T_LFOLD
        lda #T_OIMG+1
        bne k_grp
k_ult:  ldx #T_UWR
        lda #T_URE+1
        bne k_grp
k_net:  ldx #T_NCON
        lda #NTESTS
k_grp:  jsr k_mask
        jmp run
; k_mask: tests X to before A, those alone, in rmask; the cursor there
k_mask: stx xg0
        sta xg1
        ldx #NTESTS-1
:       lda #0
        cpx xg0
        bcc :+
        cpx xg1
        bcs :+
        lda #1
:       sta rmask,x
        dex
        bpl :--
        lda #NTESTS-1           ; (the last of them in sight, then the first)
        cmp xg1
        bcc :+
        lda xg1
:       tax
        jsr set_cur
        ldx xg0
        jmp set_cur

; x_off: is test X left unchecked at the start (carry set)? Save with
; replace and the network always; the folder and the image but on the
; Ultimate's own drive; its file access where there is none. X kept
x_off:  cpx #T_REPL
        beq @off
        bcc @on
        cpx #T_OIMG+1
        bcs :+
@ud:    lda dkind
        cmp #K_UDOS
        beq @on
@off:   sec
        rts
:       cpx #T_UWR
        bcc @on
        cpx #T_NCON
        bcs @off
        cpx #T_DLD
        bcs @ud
        lda is_ult
        beq @off
@on:    clc
        rts

; x_end: a run's end: the file gone, the computer told
x_end:  lda u_have
        beq :+
        lda #0
        sta u_have
        ldy #2
        jsr u_name
        lda #$09                ; DELETE_FILE
        jsr us_cmd
:       jmp n_shut

; ---------------------------------------------------------------------------
; I: BALLS (14 KB) from run64's folder APPS, and out of the disk image in
; that folder by a path; then each only opened, a byte read: the way there

t_lfold:
        jsr x_fold
        bne x_ld                ; (always)
t_limg: jsr x_img
x_ld:   jsr load_buf
        bcs :+
        lda ld_end              ; how much came
        sec
        sbc #<TB
        pha
        lda ld_end+1
        sbc #>TB
        tay
        pla
        ldx #0
        jmp set_n
:       rts
t_ofold:
        jsr x_fold
        jmp open_test
t_oimg: jsr x_img
        jmp open_test
x_fold: lda #<nm_fold
        ldy #>nm_fold
        ldx #nm_fold_len
        rts
x_img:  lda #<nm_img
        ldy #>nm_img
        ldx #nm_img_len
        rts

; ---------------------------------------------------------------------------
; U: 16 KB in the Ultimate's file system, 512 bytes a command

; x_ult: no Ultimate: N/A, and back from the test that asks
x_ult:  lda is_ult
        bne :+
        lda #RS_NA
        sta t_st
        pla
        pla
:       rts

; x_took: a test's time and 16 KB kept, or (carry set) the Ultimate's
; answer
x_took: php
        jsr t_stop
        plp
        bcs x_err
        jsr take_cyc
x_16k:  lda #0
        tax
        ldy #>(TB_END-TB)
        jsr set_n
        clc
        rts
; x_err: the status' two digits as the error's number
x_err:  lda #RS_ERR
        sta t_st
        lda uci_st
        and #$0F
        sta t_x
        asl a
        asl a
        adc t_x
        asl a
        sta t_x
        lda uci_st+1
        and #$0F
        clc
        adc t_x
        sta t_x
        sec
        rts

t_uwr:  jsr x_ult
        lda #0
        jsr fill
        jsr t_start
        jsr u_write
        jmp x_took

; u_need: the file there, else written now; carry set: it is not
u_need: lda u_have
        bne :+
        lda #0
        jsr fill
        jsr u_write
        bcs x_err
:       clc
        rts

t_uop:  jsr x_ult
        jsr u_need
        bcs :+
        jsr t_start
        lda #$01
        jsr u_open
        php
        jsr u_close
        plp
        jsr x_took
        lda #0                  ; (no bytes)
        tax
        tay
        jmp set_n
:       rts

t_urt:  jsr x_ult               ; at the turbo
        jsr x_fast
        bcs t_urx
        rts
t_urd:  jsr x_ult
t_urx:  jsr u_need
        bcs x_slow
        jsr clear_buf
        jsr x_tb
        jsr t_start
        jsr u_read
        jsr x_took
        jsr x_slow
        lda t_st
        cmp #RS_OK
        bne :+
        lda #0
        jmp verify
:       rts

; x_fast: the turbo to be had: carry set, xt 15 (x_tb switches it on);
; else N/A
x_fast: jsr tb_find
        bcs :+
        lda #RS_NA
        sta t_st
        clc
        rts
:       sta xt0
        lda #15
        sta xt
        rts
x_tb:   lda xt
        beq :+
        sta TB_REG
:       rts
; x_slow: as it was
x_slow: lda xt
        beq :+
        lda xt0
        sta TB_REG
        lda #0
        sta xt
:       rts

; t_ure: LOAD_REU: the file straight into the REU's bank 0. What was there
; waits in the buffer; swapped after, so it is back and the file here
t_ure:  jsr x_ult
        lda app_caps
        and #CM_REU
        bne :+
        lda #RS_NOREU
        sta t_st
        rts
:       jsr u_need
        bcs @r
        lda #0
        sta reu_i
        lda #$91
        jsr reu_go
        jsr t_start
        lda #$01
        jsr u_open
        bcs @k
        ldx #7
:       lda x_reuc,x
        sta us_cbuf+2,x
        dex
        bpl :-
        ldy #10
        lda #$21                ; LOAD_REU
        jsr us_cmd
        php
        jsr u_close
        plp
@k:     jsr x_took
        lda #$92
        jsr reu_go
        lda t_st
        cmp #RS_OK
        bne @r
        lda #0
        jmp verify
@r:     rts

; u_name: the file's path into us_cbuf from Y, $00; Y the length
u_name: ldx #$FF
:       inx
        lda x_uname,x
        sta us_cbuf,y
        iny
        cmp #0
        bne :-
        rts

; u_open: the file, attributes A ($01 read, $0E write, made anew)
u_open: sta us_cbuf+2
        ldy #3
        jsr u_name
        lda #$02
        jmp us_cmd
u_close:
        ldy #2
        lda #$03
        jmp us_cmd

; x_tb0: vp the buffer's start
x_tb0:  lda #<TB
        sta vp
        lda #>TB
        sta vp+1
        rts

; u_write: the 16 KB written. Carry set: refused
u_write:
        lda #$0E
        jsr u_open
        bcs @r
        inc u_have
        jsr x_tb0
@c:     jsr uci_wait_idle
        bcs @e
        lda #US_TARGET
        sta UCI_CMD
        lda #$05                ; WRITE_DATA 0 0
        sta UCI_CMD
        lda #0
        sta UCI_CMD
        sta UCI_CMD
        ldx #2
        tay
:       lda (vp),y
        sta UCI_CMD
        iny
        bne :-
        inc vp+1
        dex
        bne :-
        jsr x_push
        bcs @e
        lda vp+1
        cmp #>TB_END
        bcc @c
        jmp u_close
@e:     jsr u_close
        sec
@r:     rts

; x_push: the command sent, its answer taken; carry set unless it is
; quiet or "00"
x_push: lda #UCI_PUSH
        sta UCI_CTRL
        jsr uci_answer
        bcs x_no
x_ok:   lda uci_sn
        beq @ok
        lda uci_st
        ora uci_st+1
        cmp #'0'
        bne x_no
@ok:    clc
        rts
x_no:   sec
        rts

; u_read: opened, the 16 KB read, closed. Carry set: refused, no answer
u_read: lda #$01
        jsr u_open
        bcs x_no
        jsr x_tb0
        jsr uci_wait_idle
        bcs x_no
        ldx #0
:       lda x_rdc,x
        sta UCI_CMD
        inx
        cpx #4
        bcc :-
        lda #UCI_PUSH
        sta UCI_CTRL
@pk:    jsr uci_wait            ; a packet
        bcs @lost
        jsr x_bytes
        jsr x_acc
        beq @pk                 ; more to come
        jmp u_close
@lost:  jsr x_abort
        jsr u_close
        sec
        rts

; x_bytes: the answer's bytes to vp, vp after them (never past the buffer)
x_bytes:
        ldy vp                  ; (vp's low byte in Y, 0 in its place)
        lda #0
        sta vp
@b:     lda UCI_STATUS
        bpl @e
        lda UCI_DATA
        sta (vp),y
        iny
        bne @b
        inc vp+1
        lda vp+1
        cmp #>TB_END+1
        bcc @b
        dec vp+1
        bcs @b                  ; (always)
@e:     sty vp
        rts

; x_acc: the answer taken; Z set: more of it follows
x_acc:  lda UCI_STATUS
        and #UCI_STATE
        tax
:       bit UCI_STATUS
        bvc :+
        lda UCI_STAT
        jmp :-
:       lda #UCI_ACCEPT
        sta UCI_CTRL
        cpx #UCI_STATE
        rts

x_abort:
        lda #UCI_ABORT
        sta UCI_CTRL
        jmp uci_wait_idle

; ---------------------------------------------------------------------------
; N: the network

; x_ask: before a run with a network test: the computer's address, typed
; on the status line. Carry set: none given
x_ask:  lda n_len
        bne @have
        ldx #NTESTS-1           ; one of them to run?
:       lda rmask,x
        bne @ask
        dex
        cpx #T_NCON
        bcs :-
@have:  clc
        rts
@ask:   lda is_ult              ; (no Ultimate: they say N/A)
        beq @have
        jsr n_hint
        lda #0                  ; (once: what is typed quickly is kept)
        sta NDX
@show:  lda #<txt_addr
        ldy #>txt_addr
        jsr msg_cp
        ldx #0
        ldy #txt_addr_n
:       cpx n_len
        beq :+
        lda n_host,x
        jsr scr_rev
        sta msg_txt,y
        iny
        inx
        bne :-
:       lda #$9F                ; (the cursor: an underline)
        sta msg_txt,y
        lda #0
        sta msg_txt+1,y
        sta msg_t
        lda #COL_EDIT
        sta msg_col
        jsr msg_draw
@key:   jsr tick
        bcs @no
        jsr GETIN
        beq @key
        ldx n_len
        cmp #KEY_STOP
        beq @no
        cmp #KEY_RETURN
        beq @done
        cmp #$14                ; DEL
        bne :+
        txa
        beq @key
        dec n_len
        jmp @show
:       cmp #'-'                ; a letter, a digit, - or .
        bcc @key
        cmp #'Z'+1
        bcs @key
        cpx #X_HOST
        bcs @key
        sta n_host,x
        inc n_len
        jmp @show
@done:  txa
        beq @no
        lda #0
        sta n_host,x
        jsr draw_build          ; (the hint's row as it was)
        clc
        rts
@no:    lda #0
        sta n_len
        jsr draw_build
        sec
        rts

; n_hint: what the computer has to run, on the build's row
n_hint: jsr ln_clr
        lda #<txt_hint
        ldy #>txt_hint
        jsr ln_str
        ldx #BUILD_ROW
        jmp ln_row

; n_dead: no connection: the Ultimate's own words kept (n_txt) and told at
; the end (errbuf, unless there is an earlier error), the other network
; tests of this run left out, the address asked again next time
n_dead: jsr x_err
        ldx #0
        stx n_len
        lda uci_sn
        bne @c
:       lda txt_noans,x         ; (it said nothing)
        sta uci_st,x
        beq @c
        inx
        inc uci_sn
        bne :-
@c:     ldx #0
:       cpx uci_sn
        beq :+
        lda uci_st,x
        sta n_txt,x
        inx
        cpx #UCI_ST
        bcc :-
:       lda #0
        sta n_txt,x
        lda errlen
        bne :++
        stx errlen
:       dex
        bmi :+
        lda n_txt,x
        sta errbuf,x
        jmp :-
:       ldx #NTESTS-1
        lda #0
:       sta rmask,x
        dex
        cpx #T_NCON
        bcs :-
        jmp n_hint

; n_cmd: network command A, its bytes in nc from 2, Y the length; carry
; set unless it is quiet or "00"
n_cmd:  sta nc+1
        lda #NT
        sta nc
        sty n_cl
        jsr uci_wait_idle
        bcs :+
        lda #<nc
        ldx #>nc
        ldy n_cl
        jsr uci_cmd
        bcs :+
        jmp x_ok
:       rts

n_open: lda #<NS_PORT
        sta nc+2
        lda #>NS_PORT
        sta nc+3
        ldx #$FF
        ldy #3
:       inx
        iny
        lda n_host,x
        sta nc,y
        bne :-
        iny
        lda #$07                ; OPEN_TCP
        jsr n_cmd
        bcs :+
        lda uci_buf
        sta n_sock
        inc n_on
        clc
:       rts

; n_shut: the computer told, the socket closed
n_shut: lda n_on
        beq :+
        lda #0
        sta n_on
        lda #'Q'
        ldx #0
        jsr n_ask
        lda n_sock
        sta nc+2
        ldy #3
        lda #$09                ; CLOSE_SOCKET
        jsr n_cmd
:       rts

; n_ask: a letter A and X to the computer
n_ask:  sta nc+3
        stx nc+4
        lda n_sock
        sta nc+2
        ldy #5
        lda #$11                ; WRITE_SOCKET
        jmp n_cmd

; n_need: an Ultimate and a connection, else back from the test that asks
n_need: lda is_ult
        beq @na
        lda n_on
        bne :+
        jsr n_open
        bcs @e
:       rts
@e:     jsr n_dead
        jmp @x
@na:    lda #RS_NA
        sta t_st
@x:     pla
        pla
        rts

t_ncon: jsr x_ult
        jsr n_shut
        jsr t_start
        jsr n_open
        php
        jsr t_stop
        jsr take_cyc
        plp
        bcc :+
        jmp n_dead
:       rts

; t_necho: N_ECHO bytes there and back, one after another
t_necho:
        jsr n_need
        lda #0
        jsr n_size
        lda #N_ECHO
        sta n_rnd
        jsr t_start
@l:     lda #'E'
        ldx n_rnd
        jsr n_ask
        bcs @e
        lda #1
        ldx #0
        jsr n_read
        bcs @e
        lda TB
        cmp n_rnd
        sec
        bne @e
        dec n_rnd
        bne @l
        clc
@e:     jsr n_took
        ldy #4                  ; (/ 16)
        jsr x_div
        lda #0
        tax
        tay
        jmp set_n

; t_nscr: 1 KB asked for and read, N_SCR times
t_nscr: jsr n_need
        lda #2
        jsr n_size
        lda #N_SCR
        sta n_rnd
        jsr t_start
@l:     lda #'D'
        ldx #4
        jsr n_ask
        bcs @e
        lda #0
        ldx #4
        jsr n_read
        bcs @e
        dec n_rnd
        bne @l
        clc
@e:     jsr n_took
        ldy #3                  ; (/ 8)
        jsr x_div
        lda #0
        tax
        ldy #>1024
        jmp set_n

; t_n256 ...: 16 KB in answers of so many bytes; t_ntur at the turbo
t_ntur: jsr n_need
        jsr x_fast
        bcs t_n880x
        rts
t_n256: lda #0
        .byte $2C
t_n512: lda #1
        .byte $2C
t_n880: lda #2
        sta n_rnd
        jsr n_need
        lda n_rnd
        .byte $2C
t_n880x:
        lda #2
        jsr n_size
        jsr clear_buf
        jsr x_tb
        jsr t_start
        lda #'D'
        ldx #TB_PAGES
        jsr n_ask
        bcs @e
        lda #0
        ldx #TB_PAGES
        jsr n_read
@e:     jsr n_took
        jsr x_slow
        lda t_st
        cmp #RS_OK
        bne :+
        lda #0                  ; every byte right?
        jmp x_pat
:       rts

; t_nsend: 16 KB sent; the computer says whether they were right
t_nsend:
        jsr n_need
        lda #0                  ; (the answer's size)
        jsr n_size
        lda #1
        jsr x_pat
        jsr t_start
        lda #'U'
        ldx #TB_PAGES
        jsr n_ask
        bcs @e
        jsr n_write
        bcs @e
        lda #1
        ldx #0
        jsr n_read
@e:     jsr n_took
        lda t_st
        cmp #RS_OK
        bne :+
        lda TB
        cmp #'K'
        beq :+
        lda #RS_BAD
        sta t_st
:       rts

; n_took: x_took, and after a fault (no answer: 0) the connection shut
n_took: bcc :+
        lda uci_st              ; ("00" but no bytes: 99)
        ora uci_st+1
        cmp #'0'
        bne :+
        lda #'9'
        sta uci_st
        sta uci_st+1
:       jsr x_took
        bcc :+
        lda #0
        sta n_len
        jsr n_shut
        sec
:       rts

; x_div: the test's cycles / 2^Y
x_div:  lsr t_cyc+3
        ror t_cyc+2
        ror t_cyc+1
        ror t_cyc
        dey
        bne x_div
        rts

; x_pat: the computer's pattern: A 1 written, 0 compared (RS_BAD)
x_pat:  sta n_rnd
        jsr x_tb0
@p:     lda vp+1                ; $20 + the page
        sec
        sbc #>TB-$20
        sta n_cl
        ldy #0
@l:     tya
        eor n_cl
        ldx n_rnd
        beq :+
        sta (vp),y
:       cmp (vp),y
        bne @bad
        iny
        bne @l
        inc vp+1
        lda vp+1
        cmp #>TB_END
        bcc @p
        rts
@bad:   lda #RS_BAD
        sta t_st
        rts

; n_size: the answers' size number A
n_size: tax
        lda x_szl,x
        sta n_rl
        lda x_szh,x
        sta n_rl+1
        rts

; n_read: X pages and A bytes (one or the other 0) into the buffer. Carry
; set: closed, no answer, or nothing for about 5 seconds
n_read: clc
        adc #<TB
        sta n_end
        txa
        adc #>TB
        sta n_end+1
        jsr x_tb0
@again: lda #250
        sta n_idle
@ask:   jsr uci_wait_idle
        bcs @r
        ldx #0
        lda n_sock
        sta x_nrd+2
        lda n_rl
        sta x_nrd+3
        lda n_rl+1
        sta x_nrd+4
:       lda x_nrd,x
        sta UCI_CMD
        inx
        cpx #5
        bcc :-
        lda #UCI_PUSH
        sta UCI_CTRL
        jsr uci_wait
        bcs @lost
        jsr @byte               ; the count
        sta n_cnt
        jsr @byte
        cmp #$FF
        beq @none
        ora n_cnt
        beq @shut
@pk:    jsr x_bytes
        jsr x_acc
        bne :+
        jsr uci_wait            ; more of this answer
        bcs @lost
        bcc @pk
:       lda vp                  ; all of them?
        cmp n_end
        lda vp+1
        sbc n_end+1
        bcc @again
        clc
@r:     rts
@none:  jsr x_acc
        jsr n_wait              ; nothing yet: asked again
        bcc @ask
        rts
@shut:  jsr x_acc
        sec
        rts
@lost:  jsr x_abort
        sec
        rts
@byte:  lda UCI_STATUS          ; a byte of the answer (none: 0)
        bpl :+
        lda UCI_DATA
        rts
:       lda #0
        rts

; n_wait: carry set once 250 jiffies have gone with nothing
n_wait: lda TIME+2
        cmp n_last
        clc
        beq :+
        sta n_last
        dec n_idle
        bne :+
        sec
:       rts

; n_write: the 16 KB, 512 bytes a command (as many as are taken). Carry
; set: refused, no answer
n_write:
        jsr x_tb0
@c:     lda #250
        sta n_idle
@t:     lda vp+1
        cmp #>TB_END
        bcc :+
        clc
        rts
:       jsr uci_wait_idle
        bcs @r0
        bcc :+                  ; (always)
@r0:    rts
:       lda #NT
        sta UCI_CMD
        lda #$11
        sta UCI_CMD
        lda n_sock
        sta UCI_CMD
        lda vp
        sta cp
        lda vp+1
        sta cp+1
        lda #<TB_END            ; what is left, 512 at most: n_end pages
        sec                     ;  and n_cnt bytes
        sbc vp
        sta n_cnt
        lda #>TB_END
        sbc vp+1
        cmp #>512
        bcc :+
        lda #0
        sta n_cnt
        lda #>512
:       sta n_end
        tax
        ldy #0
        txa
        beq @rest
@b:     lda (cp),y
        sta UCI_CMD
        iny
        bne @b
        inc cp+1
        dex
        bne @b
@rest:  cpy n_cnt
        beq :+
        lda (cp),y
        sta UCI_CMD
        iny
        bne @rest
:       jsr x_push
        bcs @r
        lda uci_n               ; how many it took
        cmp #2
        bcs :+
        lda n_cnt               ; (not said: all)
        sta uci_buf
        lda n_end
        sta uci_buf+1
:       lda uci_buf+1
        bmi @no                 ; (-1: none, later)
        ora uci_buf
        beq @no
        clc
        lda vp
        adc uci_buf
        sta vp
        lda vp+1
        adc uci_buf+1
        sta vp+1
        jmp @c
@no:    jsr n_wait
        bcs @r
        jmp @t
@r:     rts

x_nrd:   .byte NT, $10, 0, 0, 0 ; READ_SOCKET, the socket, the length

        .segment "RODATA"
X_HOST   = 18                   ; an address, at most
x_szl:   .byte <256, <512, <880
x_szh:   .byte >256, >512, >880
x_uname: .byte "/SD/RUN64/SPEEDTEST.TMP", 0
x_rdc:   .byte US_TARGET, $04, 0, TB_PAGES      ; READ_DATA, 16 KB
x_reuc:  .dword 0, TB_PAGES*256
txt_addr: fcode "COMPUTER'S ADDRESS: "
txt_addr_n = * - txt_addr
         .byte 0
txt_hint: .byte "IT MUST BE RUNNING: MAKE NETSPEED", 0
txt_noans: .byte "NO ANSWER", 0
        fname nm_fold, "//RUN64/APPS/GAMES/:BALLS"
        fname nm_img, "//RUN64/RUN64-MAIN.D81/:BALLS"

        .segment "BSS"
xg0:     .res 1                 ; (k_grp)
xg1:     .res 1
xt:      .res 1                 ; 15: this test at the turbo
xt0:     .res 1                 ;  the speed as it was
ld_end:  .res 2                 ; (load_buf) LOAD's end
d_s:     .res 2                 ;  (d_sum) the sum of what it loaded
u_have:  .res 1                 ; 1: SPEEDTEST.TMP is there
n_on:    .res 1                 ; 1: connected
n_sock:  .res 1
n_len:   .res 1                 ; the address's length, 0 not typed
n_host:  .res X_HOST+1
n_txt:   .res UCI_ST+1          ; why there was no connection
n_rnd:   .res 1
n_idle:  .res 1
n_last:  .res 1
n_cl:    .res 1
n_rl:    .res 2
n_end:   .res 2
n_cnt:   .res 1
        .segment "HICODE"
