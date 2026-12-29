; ===========================================================================
; netspeed.s - NETSPEED: how fast is the Ultimate's network for a program on
; the C64 (docs/WWW64.md needs to know)? It talks over TCP to
; tools/netspeed.py (make netspeed) on a computer in the same network:
; the time to connect, a byte there and back, 1 KB asked for (a screen of
; text), 16 KB read in answers of 256, 512 and 880 bytes, 16 KB sent; the
; reads at the U64's turbo again. Milliseconds (CIA 2's timers), bytes a
; second, and whether every byte was right. The report is sent as
; NETSPEED-REL-nnn.TXT (usave.inc). On the CLI disk's TOOLS (DEV: make u64).
;
; To the computer, a letter and n (n x 256 bytes, 1 to 64):
;   "E" b     the byte b comes back
;   "D" n     n pages come, each byte its number's low byte EOR $20 + page
;   "U" n ... n pages like that follow; "K" comes back (all right) or "B"
;   "Q" 0     the end
; The Ultimate's network target (3; cmds/netutil_net.inc has more):
;   $07 OPEN_TCP port, host, 0 -> the socket   $09 CLOSE_SOCKET s
;   $10 READ_SOCKET s, length -> a count, the bytes; $FFFF: none yet, 0: closed
;   $11 WRITE_SOCKET s, bytes -> the count taken
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "caps.inc"
        .include "release.inc"
US_HAVEREL = 1

.define NS_VERSION "0.03"
NS_PORT  = 6464

TBUF     = $2000                ; the test's bytes
PAGES    = $40
ECHOES   = 20                   ; there and back, so many times
SCREENS  = 8                    ; 1 KB asked for, so many times
NT       = 3                    ; the network target
WCHUNK   = 512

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

start:  lda #<rep
        sta rp
        lda #>rep
        sta rp+1
        lda #0
        sta has_t
        sta turbo
        sta sopen
        sta biggest
        sta biggest+1
        jsr SETMSG
        lda #147
        jsr CHROUT
        say "NETSPEED "
        say NS_VERSION
        say ": ULTIMATE NETWORK"
        jsr crlf
        jsr uci_detect
        lda uci_kind
        bne :+
        say "NO COMMAND INTERFACE: AN ULTIMATE"
        jsr crlf
        say "WITH IT ENABLED IN ITS MENU IS NEEDED"
        jmp crlf
:       say "RUN 'MAKE NETSPEED' ON YOUR COMPUTER,"
        jsr crlf
        say "THEN TYPE THE ADDRESS IT SHOWS."
        jsr crlf
        jsr ask
        bcc :+
        rts
:       lda CIA2_CRA            ; CIA 2's timers: kept, no NMIs
        sta old_cra
        lda CIA2_CRB
        sta old_crb
        lda #$7F
        sta CIA2_ICR
        jsr turbo_now           ; (for the report: fast at the start?
        sta t0
        lda TB_REG              ;  what the register says)
        sta r0
        lda TIME+2
        sta t1
@tb:    jsr tb_find             ; the turbo: to be had? 1 MHz for now
        bcs @tbok               ; (just started from the computer the U64 may
        ldy TB_REG              ;  not give it yet, 2026-12-29: asked again,
        iny                     ;  about 4 seconds, if its register is there)
        beq @tbno
        tay
        lda TIME+2
        sec
        sbc t1
        cmp #240
        tya
        bcc @tb
@tbno:  clc
@tbok:  php
        pha
        lda TIME+2
        sec
        sbc t1
        sta t1
        pla
        plp
        sta old_t
        bcc :+
        inc has_t
        lda #0
        sta TB_REG
:       say "TURBO "
        lda has_t
        jsr yesno
        say " (AT THE START "
        lda t0
        jsr hex2
        say ", D031 "
        lda r0
        jsr hex2
        say ", $"
        lda t1
        jsr hex2
        say " JIFFIES)"
        jsr crlf
        jsr crlf
        jsr t_start
        jsr nopen
        jsr t_stopc
        lda fail
        beq :+
        say "NO CONNECTION: "
        jsr nstat
        jmp done
:       say "                MS       B/S"
        jsr crlf
        say "CONNECT     "
        lda #0
        jsr res_n
        jsr t_echo
        jsr t_screen
        lda #0                  ; 256, 512, 880 a time
        jsr t_read
        lda #1
        jsr t_read
        lda #2
        jsr t_read
        jsr t_write
        lda has_t
        beq @big
        say "AT THE TURBO:"
        jsr crlf
        lda #15
        sta turbo
        jsr t_echo
        jsr t_screen
        lda #1
        jsr t_read
        lda #2
        jsr t_read
        jsr t_write
        lda #0
        sta turbo
@big:   say "LARGEST ANSWER: "
        lda biggest
        sta num
        lda biggest+1
        sta num+1
        lda #0
        sta num+2
        sta num+3
        tax
        jsr dec32
        say " BYTES"
        jsr crlf
done:   lda sopen
        beq @nc
        lda #'Q'
        ldx #0
        jsr nask
        ldy #3                  ; the socket closed
        lda sock
        sta nc+2
        lda #$09
        jsr ncmd
@nc:    lda old_t               ; the speed, the timers as they were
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
; nstat: the Ultimate's status text, a new line
nstat:  ldx #0
:       cpx uci_sn
        beq crlf
        lda uci_st,x
        jsr out
        inx
        bne :-
; hex2: A as two hex digits
hex2:   pha
        lsr
        lsr
        lsr
        lsr
        jsr :+
        pla
        and #$0F
:       cmp #10
        bcc :+
        adc #6
:       adc #'0'
        jmp out

crlf:   lda #13
        jmp out

; ask: the computer's address, a line typed, into host with its 0; carry
; set: nothing typed
ask:    lda #'>'
        jsr CHROUT
        ldx #0
        lda preset+7            ; (the address put in by tools/netspeed.py --run)
        beq @l
@p:     lda preset+7,x
        sta host,x
        beq @pe
        jsr CHROUT
        inx
        bne @p
@pe:    lda #13
        jsr CHROUT
        clc
        rts
@l:     stx hn
        jsr CHRIN
        ldx hn
        cmp #13
        beq @e
        cmp #' '
        beq @l
        cmp #'>'                ; (the prompt itself, from the line's start)
        beq @l
        cpx #40
        bcs @l
        sta host,x
        inx
        bne @l
@e:     lda #0
        sta host,x
        lda #13
        jsr CHROUT
        cpx #1
        lda #0
        rol a
        eor #1
        lsr a
        rts

; ---------------------------------------------------------------------------
; The tests. fast, slow: the U64's speed while one runs

fast:   lda turbo
        beq :+
        sta TB_REG
:       jmp t_start
slow:   jsr t_stopc             ; (the carry into fail)
        lda has_t
        beq :+
        lda #0
        sta TB_REG
:       rts

; t_echo: ECHOES bytes there and back, one after another: the mean
t_echo: lda #0
        jsr rdset
        lda #ECHOES
        sta rnd
        jsr fast
@l:     lda #'E'
        ldx rnd
        jsr nask
        bcs @e
        lda #1                  ; one byte
        ldx #0
        jsr nread
        bcs @e
        lda TBUF
        cmp rnd
        sec
        bne @e
        dec rnd
        bne @l
        clc
@e:     jsr slow
        say "THERE+BACK  "
        lda #ECHOES
        jsr mean
        lda #0
        jmp res_n

; t_screen: 1 KB asked for and read, SCREENS times: the mean
t_screen:
        jsr clear
        lda #2                  ; (880 a time)
        jsr rdset
        lda #SCREENS
        sta rnd
        jsr fast
@l:     lda #'D'
        ldx #4
        jsr nask
        bcs @e
        lda #0
        ldx #4
        jsr nread
        bcs @e
        dec rnd
        bne @l
        clc
@e:     jsr slow
        say "1 KB ASKED  "
        lda #SCREENS
        jsr mean
        lda #0
        jmp res_n

; t_read: 16 KB, the answers' size number A
t_read: pha
        jsr rdset
        jsr clear
        jsr fast
        lda #'D'
        ldx #PAGES
        jsr nask
        bcs @e
        lda #0
        ldx #PAGES
        jsr nread
@e:     jsr slow
        pla
        tax
        ldy rname,x
        ldx #12
:       lda rnames,y
        jsr out
        iny
        dex
        bne :-
        jmp result

; t_write: 16 KB sent; the computer says whether they were right
t_write:
        jsr pattern
        jsr fast
        lda #'U'
        ldx #PAGES
        jsr nask
        bcs @e
        jsr nwrite
        bcs @e
        lda #1
        ldx #0
        jsr nread
        bcs @e
        lda TBUF
        cmp #'K'
        beq :+
        sec
        bcs @e
:       clc
@e:     jsr slow
        say "SEND 512    "
        jmp result_w

; mean: cyc / A
mean:   sta den
        lda #0
        sta den+1
        sta den+2
        sta den+3
        ldx #3
:       lda cyc,x
        sta num,x
        dex
        bpl :-
        jsr div32
        ldx #3
:       lda num,x
        sta cyc,x
        dex
        bpl :-
        rts

; ---------------------------------------------------------------------------
; The network target

; ncmd: command A, its bytes in nc from 2, Y the length; the answer in
; uci_buf. Carry set unless "00"
ncmd:   sta nc+1
        lda #NT
        sta nc
        sty ncl
        jsr uci_wait_idle
        bcs @r
        lda #<nc
        ldx #>nc
        ldy ncl
        jsr uci_cmd
        bcc okay
@r:     rts
okay:   lda uci_sn              ; (no text: well)
        beq @ok
        lda uci_st
        cmp #'0'
        bne @no
        lda uci_st+1
        cmp #'0'
        beq @ok
@no:    sec
        rts
@ok:    clc
        rts

nopen:  lda #<NS_PORT
        sta nc+2
        lda #>NS_PORT
        sta nc+3
        ldx #$FF
        ldy #3
:       inx
        iny
        lda host,x
        sta nc,y
        bne :-
        iny
        lda #$07
        jsr ncmd
        bcs :+
        lda uci_buf
        sta sock
        inc sopen
        clc
:       rts

; nask: a letter A and X to the computer
nask:   sta nc+3
        stx nc+4
        lda sock
        sta nc+2
        ldy #5
        lda #$11
        jmp ncmd

; rdset: the answers' size number A
rdset:  tax
        lda rs_lo,x
        sta rlen
        lda rs_hi,x
        sta rlen+1
        rts

; nread: X pages and A bytes (one or the other 0) into TBUF. Carry set:
; closed, no answer, or nothing for about 5 seconds
nread:  clc
        adc #<TBUF
        sta rend
        txa
        adc #>TBUF
        sta rend+1
        jsr bstart
@again: lda #250
        sta idle
@ask:   jsr uci_wait_idle
        bcc @f454
        jmp @r
@f454:  lda #NT
        sta UCI_CMD
        lda #$10
        sta UCI_CMD
        lda sock
        sta UCI_CMD
        lda rlen
        sta UCI_CMD
        lda rlen+1
        sta UCI_CMD
        lda #UCI_PUSH
        sta UCI_CTRL
        jsr uci_wait
        bcc @f468
        jmp @lost
@f468:  jsr @byte               ; the count
        sta cnt
        jsr @byte
        sta cnt+1
        cmp #$FF
        beq @none
        ora cnt
        beq @shut
        lda biggest             ; (the largest seen)
        cmp cnt
        lda biggest+1
        sbc cnt+1
        bcs @pk
        lda cnt
        sta biggest
        lda cnt+1
        sta biggest+1
@pk:    ldy bp                  ; the bytes (bp's low byte in Y)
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
        lda #>TBUF+PAGES        ; (one page more is ours: over)
        sta bp+1
        bne @b
@pe:    sty bp
        jsr @accept
        cpx #UCI_STATE          ; more of this answer?
        bne :+
        jsr uci_wait
        bcs @lost
        jmp @pk
:       lda bp                  ; all of them?
        cmp rend
        lda bp+1
        sbc rend+1
        bcs @f513
        jmp @again
@f513:  clc
@r:     rts
@none:  jsr @accept
        lda TIME+2              ; nothing yet: asked again, 250 jiffies
        cmp last
        bne @f519
        jmp @ask
@f519:  sta last
        dec idle
        beq @f522
        jmp @ask
@f522:  sec
        rts
@shut:  jsr @accept
        sec
        rts
@lost:  lda #UCI_ABORT
        sta UCI_CTRL
        jsr uci_wait_idle
        sec
        rts
@byte:  lda UCI_STATUS          ; a byte of the answer (none: 0)
        bpl :+
        lda UCI_DATA
        rts
:       lda #0
        rts
@accept:                        ; the answer taken; X its state
        lda UCI_STATUS
        and #UCI_STATE
        tax
:       bit UCI_STATUS
        bvc :+
        lda UCI_STAT
        jmp :-
:       lda #UCI_ACCEPT
        sta UCI_CTRL
        rts

; nwrite: TBUF's 16 KB, WCHUNK bytes a command (as many as are taken).
; Carry set: refused, no answer
nwrite: jsr bstart
        lda #250
        sta idle
@c:     sec                     ; what is left, at most WCHUNK
        lda #<(TBUF+PAGES*256)
        sbc bp
        sta cnt
        lda #>(TBUF+PAGES*256)
        sbc bp+1
        sta cnt+1
        ora cnt
        bne :+
        clc
        rts
:       lda cnt+1
        cmp #>WCHUNK
        bcc :+
        lda #<WCHUNK
        sta cnt
        lda #>WCHUNK
        sta cnt+1
:       jsr uci_wait_idle
        bcc @f575
        jmp @r
@f575:  lda #NT
        sta UCI_CMD
        lda #$11
        sta UCI_CMD
        lda sock
        sta UCI_CMD
        lda bp
        sta tp
        lda bp+1
        sta tp+1
        ldy #0
        ldx cnt+1
        beq @rest
:       lda (tp),y
        sta UCI_CMD
        iny
        bne :-
        inc tp+1
        dex
        bne :-
@rest:  cpy cnt
        beq :+
        lda (tp),y
        sta UCI_CMD
        iny
        bne @rest
:       lda #UCI_PUSH
        sta UCI_CTRL
        jsr uci_answer
        bcs @r
        jsr okay
        bcs @r
        lda uci_n               ; how many it took
        cmp #2
        bcs :+
        lda cnt                 ; (not said: all)
        sta uci_buf
        lda cnt+1
        sta uci_buf+1
:       lda uci_buf+1
        bmi @no                 ; (-1: none, later)
        ora uci_buf
        beq @no
        clc
        lda bp
        adc uci_buf
        sta bp
        lda bp+1
        adc uci_buf+1
        sta bp+1
        lda #250
        sta idle
        jmp @c
@no:    lda TIME+2
        cmp last
        beq :+
        sta last
        dec idle
        beq @f
:       jmp @c
@f:     sec
@r:     rts

        .include "speedlib.inc"

        .segment "RODATA"
preset: .byte "PRESET:"         ; tools/netspeed.py looks for this
        .res 41, 0
sname:  .byte "NETSPEED.TXT"
sn_len  = * - sname
rs_lo:  .byte <256, <512, <880
rs_hi:  .byte >256, >512, >880
rname:  .byte 0, 12, 24
rnames: .byte "READ 256    "
        .byte "READ 512    "
        .byte "READ 880    "

        .segment "BSS"
old_t:   .res 1
has_t:   .res 1
turbo:   .res 1
t0:      .res 1
t1:      .res 1
r0:      .res 1
sopen:   .res 1
sock:    .res 1
rnd:     .res 1
idle:    .res 1
last:    .res 1
hn:      .res 1
ncl:     .res 1
rlen:    .res 2
rend:    .res 2
cnt:     .res 2
biggest: .res 2
host:    .res 41
nc:      .res 48
