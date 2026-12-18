; ===========================================================================
; network_net.inc - NETWORK's tabs' work: the Ultimate's network target
; (target 3 of the command interface, common/uci.inc; docs/NETWORK.md)
;
; The commands (the firmware's software/io/network/network_target.h):
;   $01 IDENTIFY            -> "ULTIMATE-II NETWORK INTERFACE V1.0"
;   $02 GET_INTERFACE_COUNT -> 1 byte
;   $04 GET_NETADDR  i      -> the MAC, 6 bytes
;   $05 GET_IPADDR   i      -> 12 bytes: the address, netmask, gateway
;   $07 OPEN_TCP  port(lo hi) host,0 -> the socket, 1 byte (the firmware
;                              resolves the name itself; 84,UNRESOLVED HOST)
;   $08 OPEN_UDP  port(lo hi) host,0 -> the socket
;   $09 CLOSE_SOCKET s
;   $10 READ_SOCKET  s len(lo hi) -> a count (lo hi) and the bytes;
;                              FF FF and "02,NO DATA" when none yet, 00 00
;                              and "01,CONNECTION CLOSED BY HOST" at the end
;   $11 WRITE_SOCKET s bytes -> the count sent (lo hi)
; No DNS lookup, no ICMP, no socket list: LOOKUP asks a DNS server itself
; over UDP; PING is a TCP connect's time.
;
; net_cmd sends nc_buf and waits for the answer, polling the interface
; and the user (poll: STOP), timing it with CIA 2 (ms_start, ms_stop).
; The interface's handshake is hw_send, hw_busy, hw_answer, hw_abort:
; here the real one, in network_fake.inc a fake Ultimate (NET_FAKE).
; ===========================================================================

NT       = $03                  ; the network target
NC_IDENT = $01
NC_IFCNT = $02
NC_MAC   = $04
NC_IP    = $05
NC_TCP   = $07
NC_UDP   = $08
NC_CLOSE = $09
NC_READ  = $10
NC_WRITE = $11
RD_MAX   = 250                  ; a socket's read, at most (UCI_BUF 255)
W_NOUCI  = 1                    ; why there is no network (net_why)
W_NONET  = 2
W_NOIF   = 3
W_NOANS  = 4
CIA_LAT_PAL  = 984              ; a millisecond: 985 cycles (PAL), 1023
CIA_LAT_NTSC = 1022             ;  (NTSC), less one

; ---------------------------------------------------------------------------
; The command interface

; net_cmd: nc_buf, Y bytes, sent; the answer waited for, tmo frames at
; most (secs). Carry clear: the answer in uci_buf, uci_st (st_code);
; ms_val the milliseconds it took. Carry set: A 1 no answer in time, 2
; stopped (the command aborted).
net_cmd:
        sty nc_len
        jsr hw_send
@w:     jsr hw_busy
        bcc @done
        jsr poll
        bcs @stop
        lda frame
        cmp seen2
        beq @w
        sta seen2
        lda tmo
        bne :+
        dec tmo+1
:       dec tmo
        lda tmo
        ora tmo+1
        bne @w
        jsr ms_stop
        jsr hw_abort
        lda #1
        sec
        rts
@stop:  jsr ms_stop
        jsr hw_abort
        lda #2
        sec
        rts
@done:  jsr ms_stop
        jsr hw_answer
        clc
        rts

; net_q: net_cmd, at most 2 seconds
net_q:  lda #2
        jsr secs
        jmp net_cmd

; nc_hdr: nc_buf = the network target, the command A
nc_hdr: sta nc_buf+1
        lda #NT
        sta nc_buf
        rts

; st_code: the status's number ("00,OK": 0) in A, flags as A; $FF none
st_code:
        lda uci_sn
        cmp #2
        bcc @bad
        lda uci_st
        sec
        sbc #'0'
        cmp #10
        bcs @bad
        asl a
        sta tt
        asl a
        asl a
        clc
        adc tt
        sta tt
        lda uci_st+1
        sec
        sbc #'0'
        cmp #10
        bcs @bad
        clc
        adc tt
        rts
@bad:   lda #$FF
        rts

; st_errno: the number after the status's ":" (lwIP's errno), A; 0 none
st_errno:
        ldy #0
:       cpy uci_sn
        beq @none
        lda uci_st,y
        iny
        cmp #':'
        bne :-
        lda #0
        sta tt
:       cpy uci_sn
        beq @r
        lda uci_st,y
        iny
        cmp #' '
        beq :-
        sec
        sbc #'0'
        cmp #10
        bcs @r
        pha
        lda tt
        asl a
        asl a
        adc tt
        asl a
        sta tt
        pla
        adc tt
        sta tt
        jmp :-
@r:     lda tt
        rts
@none:  lda #0
        rts

; refused: carry set when the status is a refused connection (11 and
; ECONNRESET 104 or ECONNREFUSED 111: the host answered, nothing there)
refused:
        jsr st_code
        cmp #11
        bne @no
        jsr st_errno
        cmp #104
        beq @yes
        cmp #111
        beq @yes
@no:    clc
        rts
@yes:   sec
        rts

; open_tcp, open_udp: a socket to fs_buf's host at op_port, tmo frames
; (secs) at most; as net_cmd, the socket in uci_buf when st_code is 0
open_tcp:
        lda #NC_TCP
        .byte $2C
open_udp:
        lda #NC_UDP
        jsr nc_hdr
        lda op_port
        sta nc_buf+2
        lda op_port+1
        sta nc_buf+3
        ldy #0
:       lda fs_buf,y
        sta nc_buf+4,y
        beq :+
        iny
        bne :-
:       tya
        clc
        adc #5
        tay
        jmp net_cmd

; sock_close: socket A closed (the answer not looked at)
sock_close:
        sta nc_buf+2
        lda #NC_CLOSE
        jsr nc_hdr
        ldy #3
        jmp net_q

; sock_read: socket A, up to RD_MAX bytes; as net_q
sock_read:
        sta nc_buf+2
        lda #NC_READ
        jsr nc_hdr
        lda #RD_MAX
        sta nc_buf+3
        lda #0
        sta nc_buf+4
        ldy #5
        jmp net_q

; sock_write: socket A, the Y bytes at wr_buf; as net_q
sock_write:
        sta nc_buf+2
        sty tt
        lda #NC_WRITE
        jsr nc_hdr
        ldy #0
:       cpy tt
        beq :+
        lda wr_buf,y
        sta nc_buf+3,y
        iny
        bne :-
:       iny
        iny
        iny
        jmp net_q

; ms_start, ms_stop: CIA 2's timers as a millisecond clock (A counts a
; millisecond's cycles, B its underflows down from $FFFF): ms_val
ms_start:
        lda #0
        sta CIA2_CRA
        sta CIA2_CRB
        lda #$FF
        sta CIA2_TBLO
        sta CIA2_TBHI
        ldx PALNTS
        lda lat_lo,x
        sta CIA2_TALO
        lda lat_hi,x
        sta CIA2_TAHI
        lda #$51                ; B: counts A's underflows, loaded, on
        sta CIA2_CRB
        lda #$11                ; A: the cycles, loaded, on
        sta CIA2_CRA
        rts
ms_stop:
        lda #0
        sta CIA2_CRA
        lda CIA2_TBLO
        eor #$FF
        sta ms_val
        lda CIA2_TBHI
        eor #$FF
        sta ms_val+1
        lda #0
        sta CIA2_CRB
        rts
lat_lo: .byte <CIA_LAT_NTSC, <CIA_LAT_PAL
lat_hi: .byte >CIA_LAT_NTSC, >CIA_LAT_PAL

.ifndef NET_FAKE
; the handshake (uci.inc's registers): the command written and pushed;
; running while the state is 01; the answer read and accepted
hw_send:
        lda UCI_STATUS          ; not idle (a command left): abort it
        and #UCI_STATE
        beq :+
        lda #UCI_ABORT
        sta UCI_CTRL
        jsr uci_wait_idle
:       lda #UCI_CLR_ERR
        sta UCI_CTRL
        ldy #0
:       lda nc_buf,y
        sta UCI_CMD
        iny
        cpy nc_len
        bne :-
        jsr ms_start
        lda #UCI_PUSH
        sta UCI_CTRL
        rts
hw_busy:
        lda UCI_STATUS
        and #UCI_STATE
        cmp #UCI_BUSY
        beq :+
        clc
        rts
:       sec
        rts
hw_answer:
        jsr uci_answer
        lda uci_more            ; (more parts: not asked for; dropped)
        beq :+
hw_abort:
        lda #UCI_ABORT
        sta UCI_CTRL
        jmp uci_wait_idle
:       rts
.endif

; ---------------------------------------------------------------------------
; Waiting

; wait1: the next frame, polling; carry set when stopped
wait1:  lda frame
        sta w1
:       jsr poll
        bcs :+
        lda frame
        cmp w1
        beq :-
        clc
:       rts

; dl_set: the deadline dl = A seconds; dl_dec: a frame less, Z set at 0
dl_set: jsr secs
        lda tmo
        sta dl
        lda tmo+1
        sta dl+1
        rts
dl_dec: lda dl
        bne :+
        dec dl+1
:       dec dl
        lda dl
        ora dl+1
        rts

; ---------------------------------------------------------------------------
; Finding the Ultimate: net_ok, net_ifs, net_why; ip_addr interface 0's

net_detect:
        lda #0
        sta net_ok
        jsr uci_detect
.ifdef NET_FAKE
        lda #MK_U64             ; (the fake Ultimate)
        sta uci_kind
.endif
        ldx #W_NOUCI
        lda uci_kind
        beq @no
        lda #NC_IDENT
        jsr nc_hdr
        ldy #2
        jsr net_q
        ldx #W_NOANS
        bcs @no
        ldx #W_NONET
        jsr st_code
        bne @no
        ldx uci_n               ; its name, kept
        cpx #39
        bcc :+
        ldx #38
:       stx id_n
        dex
        bmi :++
:       lda uci_buf,x
        sta id_txt,x
        dex
        bpl :-
:       lda #NC_IFCNT
        jsr nc_hdr
        ldy #2
        jsr net_q
        ldx #W_NOANS
        bcs @no
        ldx #W_NONET
        jsr st_code
        bne @no
        ldx #W_NOIF
        lda uci_buf
        sta net_ifs
        beq @no
        lda #1
        sta net_ok
        ldx #0
        jmp get_ip
@no:    stx net_why
        rts

; get_ip: interface X's address, netmask, gateway into if_ip (and
; interface 0's into ip_addr); carry set when not answered
get_ip: stx nc_buf+2
        lda #NC_IP
        jsr nc_hdr
        ldy #3
        jsr net_q
        bcs @r
        jsr st_code
        bne @bad
        lda uci_n
        cmp #12
        bcc @bad
        ldx #11
:       lda uci_buf,x
        sta if_ip,x
        ldy nc_buf+2
        bne :+
        sta ip_addr,x
:       dex
        bpl :--
        clc
        rts
@bad:   sec
@r:     rts

; ---------------------------------------------------------------------------
; INFO: the interfaces, or why there are none; what is not possible

do_info:
        jsr net_detect
        lda #<ti_head
        ldy #>ti_head
        jsr out_head
        jsr out_nl
        lda net_ok
        bne @ok
        ldx net_why             ; why: a line or two
        lda why_lo-1,x
        ldy why_hi-1,x
        jsr out_line
        ldx net_why
        cpx #W_NONET
        bne :+
        jsr out_status
        jsr out_nl
:       lda #<ti_needs
        ldy #>ti_needs
        jsr out_str
        jmp @notes
@ok:    lda #<id_txt            ; the target's name
        sta sp
        lda #>id_txt
        sta sp+1
        ldy #0
:       cpy id_n
        beq :+
        lda (sp),y
        sty oy2
        jsr out_ch
        ldy oy2
        iny
        bne :-
:       jsr out_nl
        lda #<ti_ifs
        ldy #>ti_ifs
        jsr out_str
        lda net_ifs
        jsr out_dec8
        jsr out_nl
        lda #0
        sta ifn
@if:    lda #'#'                ; each interface (4 at most)
        jsr out_ch
        lda ifn
        jsr out_dec8
        lda #<ti_mac
        ldy #>ti_mac
        jsr out_str
        lda ifn
        sta nc_buf+2
        lda #NC_MAC
        jsr nc_hdr
        ldy #3
        jsr net_q
        bcs @q
        jsr st_code
        bne @q
        lda #0
        sta iy
:       ldx iy
        lda uci_buf,x
        jsr out_hex
        inc iy
        lda iy
        cmp #6
        beq :+
        lda #':'
        jsr out_ch
        jmp :-
@q:     lda #'?'
        jsr out_ch
:       jsr out_nl
        ldx ifn
        jsr get_ip
        bcs @noip
        lda #<if_ip
        sta sp
        lda #>if_ip
        sta sp+1
        lda if_ip
        ora if_ip+1
        ora if_ip+2
        ora if_ip+3
        bne :+
        lda #<ti_noaddr         ; 0.0.0.0: no link, or no DHCP yet
        ldy #>ti_noaddr
        jsr out_line
        jmp @nx
:       lda #<ti_addr
        ldy #>ti_addr
        jsr out_str
        ldy #0
        jsr out_ip
        jsr out_nl
        lda #<ti_mask
        ldy #>ti_mask
        jsr out_str
        ldy #4
        jsr out_ip
        jsr out_nl
        lda #<ti_gw
        ldy #>ti_gw
        jsr out_str
        ldy #8
        jsr out_ip
        jsr out_nl
        lda ifn                 ; LOOKUP's DNS: the gateway, if not typed
        bne @nx
        ldx #F_DNS
        lda f_len,x
        bne @nx
        jsr dns_gw
        jmp @nx
@noip:  lda #<ti_noip
        ldy #>ti_noip
        jsr out_line
@nx:    inc ifn
        lda ifn
        cmp net_ifs
        bcs :+
        cmp #4
        bcs :+
        jmp @if
:       lda #<ti_dns
        ldy #>ti_dns
        jsr out_line
        ldx #0                  ; (interface 0's again, for the status line)
        jsr get_ip
@notes: jsr out_nl
        lda #<ti_not
        ldy #>ti_not
        jsr out_head
        jsr out_nl
        lda #<ti_not1
        ldy #>ti_not1
        jsr out_line
        lda #<ti_not2
        ldy #>ti_not2
        jsr out_line
        jmp status_back

; dns_gw: the gateway (if_ip+8) as text into the DNS field
dns_gw: lda #0
        sta tx_n
        ldx #8
:       stx ix
        lda if_ip,x
        jsr tx_dec8
        ldx ix
        cpx #11
        beq :+
        lda #'.'
        jsr tx_ch
        ldx ix
        inx
        bne :-
:       ldx #F_DNS
        jsr fbuf_x
        ldy #0
:       lda tx_buf,y
        sta (sp),y
        iny
        cpy tx_n
        bne :-
        tya
        ldx #F_DNS
        sta f_len,x
        rts

; tx_ch, tx_dec8: a character, A in decimal, to tx_buf (tx_n)
tx_ch:  ldx tx_n
        sta tx_buf,x
        inc tx_n
        rts
tx_dec8:
        ldx #0
        stx dz
        ldy #100
        jsr @d
        ldy #10
        jsr @d
        ora #'0'
        jmp tx_ch
@d:     sty tt
        ldy #0
:       cmp tt
        bcc :+
        sbc tt
        iny
        bne :-
:       pha
        tya
        bne :+
        ldx dz
        beq @z
:       ora #'0'
        jsr tx_ch
        inc dz
@z:     pla
        rts

; ---------------------------------------------------------------------------
; The fields a run needs

; need: field X's text into fs_buf, carry set (and said) when empty
need:   jsr f_str
        cpy #0
        bne :+
        lda fl_lo,x
        ldy fl_hi,x
        jsr out_str
        lda #<tx_empty
        ldy #>tx_empty
        jsr out_line
        sec
        rts
:       clc
        rts

; host_keep: fs_buf into hk_buf (fs_buf is used again)
host_keep:
        ldy #FLD_LEN
:       lda fs_buf,y
        sta hk_buf,y
        dey
        bpl :-
        rts
host_back:
        ldy #FLD_LEN
:       lda hk_buf,y
        sta fs_buf,y
        dey
        bpl :-
        rts

; out_hk: the host kept
out_hk: lda #<hk_buf
        ldy #>hk_buf
        jmp out_str

; bad_num: "PORT: NOT A NUMBER IN RANGE" for field X
bad_num:
        lda fl_lo,x
        ldy fl_hi,x
        jsr out_str
        lda #<tx_range
        ldy #>tx_range
        jmp out_line

; nc_fail: a connection's failure said: carry from net_cmd (A 1 no answer,
; 2 stopped) or the status (84 the name, refused, else its text)
nc_fail:
        bcc @st
        cmp #2
        beq @stop
        lda #<tx_noans
        ldy #>tx_noans
        jmp out_str
@stop:  lda #<tx_stopped
        ldy #>tx_stopped
        jmp out_str
@st:    jsr st_code
        cmp #84
        bne :+
        lda #<tx_unres
        ldy #>tx_unres
        jmp out_str
:       jsr refused
        bcc :+
        lda #<tx_refused
        ldy #>tx_refused
        jmp out_str
:       jmp out_status

; ---------------------------------------------------------------------------
; LOOKUP: a DNS question of our own, over UDP to the DNS field's server

do_lookup:
        ldx #F_HOST
        jsr need
        bcs @end
        jsr host_keep
        lda #<tx_lookup
        ldy #>tx_lookup
        jsr out_head
        jsr out_hk
        jsr out_nl
        jsr dns_build           ; the question, in dq_buf
        bcc :+
        lda #<tx_badname
        ldy #>tx_badname
        jsr out_line
@end:   jmp run_end
:       ldx #F_DNS
        jsr need
        bcs @end
        lda #<tx_asking
        ldy #>tx_asking
        jsr out_str
        jsr out_fs
        lda #<tx_udp53
        ldy #>tx_udp53
        jsr out_line
        lda #53
        sta op_port
        lda #0
        sta op_port+1
        lda #3
        jsr secs
        jsr open_udp
        bcs @fail
        jsr st_code
        beq :+
        clc
        bcc @fail
:
        lda uci_buf
        sta dh
        ldy #0                  ; the question
:       lda dq_buf,y
        sta wr_buf,y
        iny
        cpy dq_len
        bne :-
        lda dh
        jsr sock_write
        bcs @failc
        jsr st_code
        bne @stf
        lda #3                  ; the answer: 3 s at most
        jsr dl_set
@rd:    lda dh
        jsr sock_read
        bcs @failc
        jsr st_code
        beq @got
        cmp #2
        bne @stf
        jsr wait1               ; none yet
        lda #2
        bcs @failc
        jsr dl_dec
        bne @rd
        lda #<tx_nodns
        ldy #>tx_nodns
        jsr out_line
        jmp @close
@got:   lda uci_buf+1           ; (FF FF: none)
        bne @rd
        lda uci_buf
        beq @rd
        sta dm_n
        jsr dns_parse
@close: lda dh
        jsr sock_close
        jmp run_end
@stf:   clc
@failc: jsr nc_fail
        jsr out_nl
        lda dh
        jsr sock_close
        jmp run_end
@fail:  jsr nc_fail
        jsr out_nl
        jmp run_end

; dns_build: the question for hk_buf into dq_buf (dq_len): an address
; (a.b.c.d) asks for its name (PTR, d.c.b.a.in-addr.arpa), a name for its
; addresses (A); carry set when it is not a name
dns_build:
        inc dq_id               ; (a new id each time)
        lda frame
        sta dq_id+1
        lda #0
        sta tx_n
        jsr is_ip
        bcs @name
        ldx #3                  ; the address backwards, in-addr.arpa
:       stx ix
        lda ipq,x
        jsr tx_dec8
        lda #'.'
        jsr tx_ch
        ldx ix
        dex
        bpl :-
        ldy #0
:       lda tx_arpa,y
        beq :+
        jsr tx_ch
        iny
        bne :-
:       lda #12                 ; PTR
        bne @enc
@name:  ldy #0
:       lda hk_buf,y
        beq :+
        jsr tx_ch
        iny
        bne :-
:       lda #1                  ; A
@enc:   sta dq_type
        lda dq_id
        sta dq_buf
        lda dq_id+1
        sta dq_buf+1
        ldx #2                  ; the header: RD, one question
:       lda dq_hdr-2,x
        sta dq_buf,x
        inx
        cpx #12
        bne :-
        stx lpos                ; the labels: a length, the characters
        inx
        lda #0
        sta lcnt
        ldy #0
@c:     cpy tx_n
        beq @last
        lda tx_buf,y
        iny
        cmp #'.'
        beq @dot
        sta dq_buf,x
        inx
        inc lcnt
        lda lcnt
        cmp #64
        bcs @bad
        bcc @c
@dot:   lda lcnt
        beq @bad
        stx tt
        ldx lpos
        sta dq_buf,x
        ldx tt
        stx lpos
        inx
        lda #0
        sta lcnt
        beq @c
@last:  lda lcnt                ; (a dot at the end: that label is the end)
        stx tt
        ldx lpos
        sta dq_buf,x
        ldx tt
        lda lcnt
        beq :+
        lda #0
        sta dq_buf,x
        inx
:       lda #0                  ; the type, the class (IN)
        sta dq_buf,x
        lda dq_type
        sta dq_buf+1,x
        lda #0
        sta dq_buf+2,x
        lda #1
        sta dq_buf+3,x
        inx
        inx
        inx
        inx
        stx dq_len
        clc
        rts
@bad:   sec
        rts

; is_ip: hk_buf as a.b.c.d (each 0-255) into ipq; carry clear when it is
is_ip:  ldy #0
        ldx #0
@p:     lda #0
        sta tt
        sta lcnt                ; (digits)
@d:     lda hk_buf,y
        sec
        sbc #'0'
        cmp #10
        bcs @e
        sta oy
        lda tt                  ; tt * 10 + the digit, at most 255
        cmp #26
        bcs @no
        asl a
        asl a
        adc tt
        asl a
        adc oy
        bcs @no
        sta tt
        iny
        inc lcnt
        bne @d
@e:     lda lcnt
        beq @no
        lda tt
        sta ipq,x
        inx
        lda hk_buf,y
        iny
        cpx #4
        beq @end
        cmp #'.'
        beq @p
@no:    sec
        rts
@end:   cmp #0
        bne @no
        clc
        rts

; dns_parse: the answer (dm_n bytes at DM) said: its records (A, CNAME,
; PTR, AAAA), or why there are none
DM = uci_buf+2
dns_parse:
        lda DM
        cmp dq_id
        bne @notours
        lda DM+1
        cmp dq_id+1
        bne @notours
        lda DM+3                ; the answer's code
        and #$0F
        beq @ok
        cmp #3
        bne :+
        lda #<tx_nxd
        ldy #>tx_nxd
        jmp out_line
:       pha
        lda #<tx_rcode
        ldy #>tx_rcode
        jsr out_str
        pla
        jsr out_dec8
        jmp out_nl
@notours:
        lda #<tx_notours
        ldy #>tx_notours
        jmp out_line
@ok:    lda DM+5                ; the questions skipped
        sta lcnt
        ldx #12
:       lda lcnt
        beq :+
        jsr skip_name
        bcs @short
        txa
        clc
        adc #4
        bcs @short
        tax
        dec lcnt
        jmp :-
:       stx doff
        lda DM+7                ; the answers
        sta dn_an
        bne @rr
        lda #<tx_noaddr
        ldy #>tx_noaddr
        jmp out_line
@short: lda #<tx_short
        ldy #>tx_short
        jmp out_line
@rr:    ldx doff
        jsr skip_name
        bcs @short
        txa                     ; type, class, ttl, length: 10 bytes
        clc
        adc #10
        bcs @short
        cmp dm_n
        bcc :+
        bne @short
:       sta drd                 ; the data
        lda DM+9,x
        sta drl
        clc
        adc drd
        bcs @short
        cmp dm_n
        bcc :+
        bne @short
:       sta doff                ; the next record
        lda DM,x                ; (a type over 255: other)
        beq :+
        jmp @other
:
        lda DM+1,x
        sta dtype
        cmp #1
        bne @cn
        lda drl
        cmp #4
        bne @other
        lda #<tx_raddr
        ldy #>tx_raddr
        jsr out_str
        lda #<DM
        clc
        adc drd
        sta sp
        lda #>DM
        adc #0
        sta sp+1
        ldy #0
        jsr out_ip
        jmp @nx
@cn:    cmp #5
        bne @ptr
        lda #<tx_rcname
        ldy #>tx_rcname
        jsr out_str
        jmp @nm
@ptr:   cmp #12
        bne @v6
        lda #<tx_rname
        ldy #>tx_rname
        jsr out_str
@nm:    ldx drd
        jsr out_name
        jmp @nx
@v6:    cmp #28
        bne @other
        lda drl
        cmp #16
        bne @other
        lda #<tx_rv6
        ldy #>tx_rv6
        jsr out_str
        lda #0
        sta iy
:       lda iy
        clc
        adc drd
        tax
        lda DM,x
        jsr out_hex
        lda DM+1,x
        jsr out_hex
        inc iy
        inc iy
        lda iy
        cmp #16
        beq @nx
        lda #':'
        jsr out_ch
        jmp :-
@other: lda #<tx_rother
        ldy #>tx_rother
        jsr out_str
        ldx doff                ; (the type, again: before the data)
        lda drd
        sec
        sbc #9
        tax
        lda DM,x
        jsr out_dec8
@nx:    jsr out_nl
        dec dn_an
        beq :+
        jmp @rr
:       rts

; skip_name: X past the name at DM+X; carry set past the answer's end
skip_name:
:       cpx dm_n
        bcs @bad
        lda DM,x
        beq @end
        cmp #$C0
        bcs @ptr
        stx tt                  ; X + the length + 1
        sec
        adc tt
        bcs @bad
        tax
        jmp :-
@ptr:   inx
@end:   inx
        clc
        rts
@bad:   sec
        rts

; out_name: the name at DM+X out (labels with dots, pointers followed,
; at most 16 of them)
out_name:
        lda #16
        sta njump
        lda #0
        sta nfirst
@l:     cpx dm_n
        bcs @r
        lda DM,x
        beq @r
        cmp #$C0
        bcc @lab
        and #$3F                ; a pointer (in the first 256 bytes)
        bne @r
        dec njump
        beq @r
        lda DM+1,x
        tax
        jmp @l
@lab:   sta nlen
        inx
        stx nx
        lda nfirst
        beq :+
        lda #'.'
        jsr out_ch
:       inc nfirst
@c:     ldx nx
        cpx dm_n
        bcs @r
        lda DM,x
        inc nx
        jsr out_ch
        dec nlen
        bne @c
        ldx nx
        jmp @l
@r:     rts

; ---------------------------------------------------------------------------
; PING: TCP connects to the host's port, timed

do_ping:
        ldx #F_PORT
        jsr f_num
        bcs @bp
        lda num
        ora num+1
        bne :+
@bp:    jsr bad_num
        jmp run_end
:       lda num
        sta op_port
        lda num+1
        sta op_port+1
        ldx #F_TRIES
        jsr f_num
        bcs @bt
        lda num+1
        bne @bt
        lda num
        beq @bt
        cmp #21
        bcc :+
@bt:    jsr bad_num
        jmp run_end
:       sta p_tries
        ldx #F_HOST
        jsr need
        bcc :+
        jmp run_end
:       jsr host_keep
        lda #<tx_ping
        ldy #>tx_ping
        jsr out_head
        jsr out_hk
        jsr out_port
        jsr out_nl
        lda #0
        sta p_n
        sta p_ans
        sta p_sum
        sta p_sum+1
        sta p_sum+2
        sta p_max
        sta p_max+1
        lda #$FF
        sta p_min
        sta p_min+1
@try:   inc p_n
        lda #<tx_try
        ldy #>tx_try
        jsr out_str
        lda p_n
        jsr out_dec8
        lda #8
        jsr out_spc
        jsr host_back
        lda #5
        jsr secs
        jsr open_tcp
        bcs @f
        jsr st_code
        bne @st
        lda uci_buf             ; connected
        sta dh
        lda #<tx_conn
        ldy #>tx_conn
        jsr out_str
        jsr p_time
        lda dh
        jsr sock_close
        jmp @nx
@st:    jsr refused
        bcc @stx
        lda #<tx_refin          ; refused: the host answered
        ldy #>tx_refin
        jsr out_str
        jsr p_time
        lda #<tx_closed
        ldy #>tx_closed
        jsr out_str
        jmp @nx
@stx:   clc                     ; another status: said, and 84 ends it
        jsr nc_fail
        jsr out_nl
        jsr st_code
        cmp #84
        beq @sum
        jmp @nx2
@f:     sta p_why               ; no answer, or stopped (2: the end)
        jsr nc_fail
        jsr out_nl
        lda p_why
        cmp #2
        beq @sum
        jmp @nx2
@nx:    jsr out_nl
@nx2:   lda p_n
        cmp p_tries
        bcs @sum
        lda #1                  ; a second between tries
        jsr wait_secs
        bcs :+
        jmp @try
:
        lda #<tx_stopped
        ldy #>tx_stopped
        jsr out_line
@sum:   lda p_ans               ; "4 OF 4 ANSWERED, MIN 3 AVG 4 MAX 7 MS"
        jsr out_dec8
        lda #<tx_of
        ldy #>tx_of
        jsr out_str
        lda p_n
        jsr out_dec8
        lda #<tx_answered
        ldy #>tx_answered
        jsr out_str
        lda p_ans
        bne :+
        jsr out_nl
        jmp run_end
:       jsr out_nl
        lda #<tx_min
        ldy #>tx_min
        jsr out_str
        lda p_min
        sta num
        lda p_min+1
        sta num+1
        jsr out_dec
        lda #<tx_avg
        ldy #>tx_avg
        jsr out_str
        jsr p_avg
        jsr out_dec
        lda #<tx_max
        ldy #>tx_max
        jsr out_str
        lda p_max
        sta num
        lda p_max+1
        sta num+1
        jsr out_dec
        lda #<tx_ms
        ldy #>tx_ms
        jsr out_line
        jmp run_end

; out_port: " PORT n" (op_port)
out_port:
        lda #<tx_port
        ldy #>tx_port
        jsr out_str
        lda op_port
        sta num
        lda op_port+1
        sta num+1
        jmp out_dec

; p_time: ms_val out ("12 MS"), counted: min, max, the sum
p_time: lda ms_val
        sta num
        lda ms_val+1
        sta num+1
        jsr out_dec
        lda #<tx_ms
        ldy #>tx_ms
        jsr out_str
        inc p_ans
        clc
        lda p_sum
        adc ms_val
        sta p_sum
        lda p_sum+1
        adc ms_val+1
        sta p_sum+1
        bcc :+
        inc p_sum+2
:       lda ms_val              ; min
        cmp p_min
        lda ms_val+1
        sbc p_min+1
        bcs :+
        lda ms_val
        sta p_min
        lda ms_val+1
        sta p_min+1
:       lda p_max               ; max
        cmp ms_val
        lda p_max+1
        sbc ms_val+1
        bcs :+
        lda ms_val
        sta p_max
        lda ms_val+1
        sta p_max+1
:       rts

; p_avg: num = p_sum / p_ans (rounded down)
p_avg:  lda #0
        sta rem
        ldx #24
:       asl p_sum
        rol p_sum+1
        rol p_sum+2
        rol rem
        lda rem
        bcs @sub                ; (more than 8 bits: subtract)
        cmp p_ans
        bcc @n
@sub:   sbc p_ans
        sta rem
        inc p_sum
@n:     dex
        bne :-
        lda p_sum
        sta num
        lda p_sum+1
        sta num+1
        rts

; ---------------------------------------------------------------------------
; SCAN: a TCP connect to each port from FROM to TO of one host

do_scan:
        ldx #F_FROM
        jsr f_num
        bcs @bf
        lda num
        ora num+1
        bne :+
@bf:    jsr bad_num
        jmp run_end
:       lda num
        sta s_from
        sta op_port
        lda num+1
        sta s_from+1
        sta op_port+1
        ldx #F_TO
        jsr f_num
        bcs @bt
        lda num                 ; TO at least FROM
        cmp s_from
        lda num+1
        sbc s_from+1
        bcs :+
@bt:    jsr bad_num
        jmp run_end
:       lda num
        sta s_to
        lda num+1
        sta s_to+1
        ldx #F_HOST
        jsr need
        bcc :+
        jmp run_end
:       jsr host_keep
        lda #<tx_scan
        ldy #>tx_scan
        jsr out_head
        jsr out_hk
        jsr out_nl
        lda #<tx_ports
        ldy #>tx_ports
        jsr out_str
        lda s_from
        sta num
        lda s_from+1
        sta num+1
        jsr out_dec
        lda #'-'
        jsr out_ch
        lda s_to
        sta num
        lda s_to+1
        sta num+1
        jsr out_dec
        lda #<tx_bytcp
        ldy #>tx_bytcp
        jsr out_line
        lda #0
        ldx #5
:       sta s_open,x
        dex
        bpl :-
        sta s_stop
@port:  jsr s_progress
        jsr host_back
        lda #2
        jsr secs
        jsr open_tcp
        bcc @ans
        ldx #4                  ; no answer in 2 s
        cmp #2
        bne @cnt
        jmp @stopped
@ans:   jsr st_code
        bne @err
        lda uci_buf             ; open
        sta dh
        lda #<tx_pport
        ldy #>tx_pport
        jsr out_str
        lda op_port
        sta num
        lda op_port+1
        sta num+1
        jsr out_dec
        lda #13
        jsr out_spc
        lda #<tx_open
        ldy #>tx_open
        jsr out_str
        jsr out_service
        jsr out_nl
        lda dh
        jsr sock_close
        ldx #0
        beq @cnt
@err:   cmp #84
        bne :+
        lda #<tx_unres
        ldy #>tx_unres
        jsr out_line
        jmp @sum
:       jsr refused
        ldx #2
        bcs @cnt
        ldx #4                  ; (unreachable, timed out: no answer)
@cnt:   inc s_open,x
        bne :+
        inc s_open+1,x
:       lda op_port             ; the next, to TO
        cmp s_to
        bne :+
        lda op_port+1
        cmp s_to+1
        beq @sum
:       inc op_port
        bne :+
        inc op_port+1
:       lda stop_req
        bne :+
        jmp @port
:
@stopped:
        lda #<tx_stopat
        ldy #>tx_stopat
        jsr out_str
        lda op_port
        sta num
        lda op_port+1
        sta num+1
        jsr out_dec
        jsr out_nl
@sum:   ldx #0                  ; "2 OPEN, 96 CLOSED, 2 NO ANSWER"
@s:     stx ix
        lda s_open,x
        sta num
        lda s_open+1,x
        sta num+1
        jsr out_dec
        lda ix
        lsr a
        tax
        lda sum_lo,x
        ldy sum_hi,x
        jsr out_str
        ldx ix
        inx
        inx
        cpx #6
        bne @s
        jsr out_nl
        jsr status_back
        jmp run_end

; s_progress: the status line: "PORT 23 (1-100)  2 OPEN  STOP STOPS"
s_progress:
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #COL_EDIT
        sta pcol
        lda #<tx_pport
        ldy #>tx_pport
        jsr pr
        lda op_port
        sta num
        lda op_port+1
        sta num+1
        jsr pdec16
        lda #<tx_sopen
        ldy #>tx_sopen
        jsr pr
        lda s_open
        sta num
        lda s_open+1
        sta num+1
        jsr pdec16
        lda #<tx_sstop
        ldy #>tx_sstop
        jmp pr

; pdec16: num in decimal on the screen
pdec16: lda #0
        sta dz
        ldx #3
@p:     ldy #0
@s:     lda num
        sec
        sbc p10_lo,x
        sta tt
        lda num+1
        sbc p10_hi,x
        bcc @d
        sta num+1
        lda tt
        sta num
        iny
        bne @s
@d:     tya
        bne :+
        lda dz
        beq @z
:       tya
        ora #'0'
        jsr putch
        inc dz
@z:     dex
        bpl @p
        lda num
        ora #'0'
        jmp putch

; out_service: the port's usual service, if it is one we know
out_service:
        ldx #0
:       lda sv_port+1,x
        cmp op_port+1
        bne :+
        lda sv_port,x
        cmp op_port
        beq @f
:       inx
        inx
        cpx #NSV*2
        bne :--
        rts
@f:     txa
        lsr a
        tax
        lda sv_lo,x
        ldy sv_hi,x
        jmp out_str

; ---------------------------------------------------------------------------
; FINGER and WHOIS: a line sent to a TCP port, the answer shown

do_finger:
        ldx #F_USER             ; the user (none: everyone)
        jsr f_str
        jsr send_fs
        ldx #F_HOST
        jsr need
        bcc :+
        jmp run_end
:       jsr host_keep
        lda #79
        sta op_port
        lda #<tx_finger
        ldy #>tx_finger
        jsr out_head
        ldx #F_USER
        jsr f_str
        jsr out_fs
        lda #'@'
        jsr out_ch
        jsr out_hk
        jmp converse

do_whois:
        ldx #F_QUERY
        jsr need
        bcc :+
        jmp run_end
:       jsr send_fs
        ldx #F_SERVER
        jsr need
        bcc :+
        jmp run_end
:       jsr host_keep
        lda #43
        sta op_port
        lda #<tx_whois
        ldy #>tx_whois
        jsr out_head
        ldx #F_QUERY
        jsr f_str
        jsr out_fs
        lda #<tx_at
        ldy #>tx_at
        jsr out_str
        jsr out_hk
        jmp converse

; send_fs: fs_buf and CR LF into wr_buf (wr_n)
send_fs:
        ldy #0
:       lda fs_buf,y
        beq :+
        sta wr_buf,y
        iny
        bne :-
:       lda #$0D
        sta wr_buf,y
        iny
        lda #$0A
        sta wr_buf,y
        iny
        sty wr_n
        rts

; converse: connect to hk_buf's host at op_port (its high byte 0), send
; wr_buf, show what comes back until the host closes, 15 s pass with
; nothing, or STOP
converse:
        lda #0
        sta op_port+1
        jsr out_nl
        jsr host_back
        lda #10
        jsr secs
        jsr open_tcp
        bcs @f
        jsr st_code
        beq :+
        clc
@f:     jsr nc_fail
        jsr out_nl
        jmp run_end
:       lda uci_buf
        sta dh
        ldy wr_n
        jsr sock_write
        bcs @fc
        jsr st_code
        beq :+
        clc
@fc:    jsr nc_fail
        jsr out_nl
        jmp @close
:       lda #0
        sta c_n
        sta c_n+1
        sta c_end
        lda #15
        jsr dl_set
@rd:    lda dh
        jsr sock_read
        bcs @fc2
        jsr st_code
        bne @nd
        lda uci_buf+1           ; (FF FF: none)
        bne @wait
        lda uci_buf
        beq @wait
        sta c_k                 ; the bytes out
        clc
        adc c_n
        sta c_n
        bcc :+
        inc c_n+1
:       ldx #0
@b:     stx c_x
        lda uci_buf+2,x
        cmp #$7F
        bcs @q
        cmp #$20
        bcs @ch
        cmp #$09
        beq @ch
        cmp #$0A
        beq @ch
        bne @skip
@q:     lda #'?'
@ch:    jsr out_ch
@skip:  ldx c_x
        inx
        cpx c_k
        bne @b
        lda #15                 ; (the deadline again)
        jsr dl_set
        jmp @rd
@nd:    cmp #2
        bne @nd2
@wait:  jsr wait1               ; nothing yet
        bcs @stop
        jsr dl_dec
        bne @rd
        jsr out_flush
        lda #<tx_quiet
        ldy #>tx_quiet
        jsr out_line
        jmp @done
@nd2:   cmp #1
        bne @fc2c
        inc c_end               ; closed by the host
        jmp @done
@fc2:   cmp #2                  ; no answer, or stopped
        beq @stop
        jsr out_flush
        lda #<tx_noans
        ldy #>tx_noans
        jsr out_line
        jmp @done
@fc2c:  jsr out_flush           ; another status: said
        clc
        jsr nc_fail
        jsr out_nl
        jmp @done
@stop:  jsr out_flush
        lda #<tx_stopped
        ldy #>tx_stopped
        jsr out_line
@done:  jsr out_flush
        lda c_n
        sta num
        lda c_n+1
        sta num+1
        jsr out_dec
        lda #<tx_bytes
        ldy #>tx_bytes
        jsr out_str
        lda c_end
        beq :+
        lda #<tx_byhost
        ldy #>tx_byhost
        jsr out_str
:       jsr out_nl
        lda c_end
        bne :+
@close: lda dh
        jsr sock_close
:       jmp run_end

; ---------------------------------------------------------------------------
; Texts (ASCII)

        .pushseg
        .segment "RODATA"
ti_head:    .byte "THE ULTIMATE'S NETWORK", 0
why_lo:     .byte <tw1, <tw2, <tw3, <tw4
why_hi:     .byte >tw1, >tw2, >tw3, >tw4
tw1:        .byte "NO ULTIMATE COMMAND INTERFACE", 0
tw2:        .byte "THE ULTIMATE HAS NO NETWORK TARGET:", 0
tw3:        .byte "THE ULTIMATE HAS NO NETWORK INTERFACE", 0
tw4:        .byte "THE ULTIMATE DID NOT ANSWER", 0
ti_needs:   .byte "NETWORK NEEDS AN ULTIMATE 64 OR", $0A
            .byte "ULTIMATE II+, ITS COMMAND INTERFACE ON", $0A
            .byte "(MENU: C64 AND CARTRIDGE SETTINGS)", $0A, 0
ti_ifs:     .byte "INTERFACES ", 0
ti_mac:     .byte "  MAC      ", 0
ti_addr:    .byte "    ADDRESS  ", 0
ti_mask:    .byte "    NETMASK  ", 0
ti_gw:      .byte "    GATEWAY  ", 0
ti_noaddr:  .byte "    NO ADDRESS (NO LINK OR NO DHCP)", 0
ti_noip:    .byte "    ADDRESS ?", 0
ti_dns:     .byte "DNS: NOT TOLD; LOOKUP ASKS THE GATEWAY", 0
ti_not:     .byte "NOT POSSIBLE ON THE ULTIMATE", 0
ti_not1:    .byte "TRACEROUTE, ICMP PING: NO RAW SOCKETS", 0
ti_not2:    .byte "NETSTAT: IT LISTS NO SOCKETS", 0
tx_empty:   .byte ": TYPE ONE", 0
tx_range:   .byte ": NOT A NUMBER IN RANGE", 0
tx_noans:   .byte "NO ANSWER", 0
tx_stopped: .byte "STOPPED", 0
tx_unres:   .byte "UNRESOLVED HOST", 0
tx_refused: .byte "REFUSED: NOTHING ON THAT PORT", 0
tx_lookup:  .byte "LOOKUP ", 0
tx_badname: .byte "NOT A NAME NOR AN ADDRESS", 0
tx_asking:  .byte "ASKING ", 0
tx_udp53:   .byte " (UDP 53)", 0
tx_nodns:   .byte "NO ANSWER FROM THE DNS SERVER IN 3 S", 0
tx_arpa:    .byte "in-addr.arpa", 0
dq_hdr:     .byte $01, $00, 0, 1, 0, 0, 0, 0, 0, 0
tx_nxd:     .byte "NO SUCH NAME", 0
tx_rcode:   .byte "THE SERVER SAYS ERROR ", 0
tx_notours: .byte "AN ANSWER TO ANOTHER QUESTION", 0
tx_noaddr:  .byte "NO RECORDS IN THE ANSWER", 0
tx_short:   .byte "THE ANSWER IS CUT SHORT", 0
tx_raddr:   .byte "ADDRESS  ", 0
tx_rcname:  .byte "ALIAS OF ", 0
tx_rname:   .byte "NAME     ", 0
tx_rv6:     .byte "IPV6 ", 0
tx_rother:  .byte "A RECORD OF TYPE ", 0
tx_ping:    .byte "PING ", 0
tx_port:    .byte " PORT ", 0
tx_try:     .byte "TRY ", 0
tx_conn:    .byte "CONNECTED IN ", 0
tx_refin:   .byte "REFUSED IN ", 0
tx_closed:  .byte ": PORT CLOSED", 0
tx_ms:      .byte " MS", 0
tx_of:      .byte " OF ", 0
tx_answered: .byte " ANSWERED", 0
tx_min:     .byte "MIN ", 0
tx_avg:     .byte "  AVG ", 0
tx_max:     .byte "  MAX ", 0
tx_scan:    .byte "SCAN ", 0
tx_ports:   .byte "PORTS ", 0
tx_bytcp:   .byte ", TCP CONNECT", 0
tx_pport:   .byte "PORT ", 0
tx_open:    .byte "OPEN  ", 0
tx_stopat:  .byte "STOPPED AT PORT ", 0
tx_sopen:   .byte "  OPEN ", 0
tx_sstop:   .byte "  STOP STOPS", 0
sum_lo:     .byte <ts0, <ts1, <ts2
sum_hi:     .byte >ts0, >ts1, >ts2
ts0:        .byte " OPEN, ", 0
ts1:        .byte " CLOSED, ", 0
ts2:        .byte " NO ANSWER", 0
tx_finger:  .byte "FINGER ", 0
tx_whois:   .byte "WHOIS ", 0
tx_at:      .byte " AT ", 0
tx_quiet:   .byte "NOTHING MORE IN 15 S", 0
tx_bytes:   .byte " BYTES", 0
tx_byhost:  .byte ", CLOSED BY THE HOST", 0
; the services we name (SCAN)
sv_port:    .word 21, 22, 23, 25, 53, 79, 80, 110, 143, 443, 445, 548, 631, 3389, 5900, 8080, 6510, 64
NSV = (* - sv_port) / 2
sv_lo:      .byte <sv0, <sv1, <sv2, <sv3, <sv4, <sv5, <sv6, <sv7, <sv8, <sv9, <sv10, <sv11, <sv12, <sv13, <sv14, <sv15, <sv16, <sv17
sv_hi:      .byte >sv0, >sv1, >sv2, >sv3, >sv4, >sv5, >sv6, >sv7, >sv8, >sv9, >sv10, >sv11, >sv12, >sv13, >sv14, >sv15, >sv16, >sv17
sv0:        .byte "FTP", 0
sv1:        .byte "SSH", 0
sv2:        .byte "TELNET", 0
sv3:        .byte "SMTP", 0
sv4:        .byte "DNS", 0
sv5:        .byte "FINGER", 0
sv6:        .byte "HTTP", 0
sv7:        .byte "POP3", 0
sv8:        .byte "IMAP", 0
sv9:        .byte "HTTPS", 0
sv10:       .byte "SMB", 0
sv11:       .byte "AFP", 0
sv12:       .byte "IPP (PRINTER)", 0
sv13:       .byte "RDP", 0
sv14:       .byte "VNC", 0
sv15:       .byte "HTTP", 0
sv16:       .byte "VICE MONITOR", 0
sv17:       .byte "ULTIMATE (DMA)", 0

        .segment "BSS"
nc_buf:     .res 256            ; a command
nc_len:     .res 1
net_ok:     .res 1
net_why:    .res 1
net_ifs:    .res 1
id_txt:     .res 39
id_n:       .res 1
ifn:        .res 1
if_ip:      .res 12             ; an interface's address, netmask, gateway
ip_addr:    .res 12             ; interface 0's
ms_val:     .res 2
w1:         .res 1
dl:         .res 2
op_port:    .res 2
dh:         .res 1              ; the socket
dh_x:       .res 1
wr_buf:     .res 128            ; what is sent
wr_n:       .res 1
hk_buf:     .res FLD_LEN+2      ; the host
tx_buf:     .res 64
tx_n:       .res 1
dq_buf:     .res 100            ; the DNS question
dq_len:     .res 1
dq_id:      .res 2
dq_type:    .res 1
ipq:        .res 4
lpos:       .res 1
lcnt:       .res 1
dm_n:       .res 1
doff:       .res 1
dn_an:      .res 1
drd:        .res 1
drl:        .res 1
dtype:      .res 1
njump:      .res 1
nfirst:     .res 1
nlen:       .res 1
nx:         .res 1
p_tries:    .res 1
p_why:      .res 1
p_n:        .res 1
p_ans:      .res 1
p_sum:      .res 3
p_min:      .res 2
p_max:      .res 2
s_from:     .res 2
s_to:       .res 2
s_open:     .res 2              ; (open, closed, silent: 2 bytes each)
s_closed:   .res 2
s_silent:   .res 2
s_stop:     .res 1
c_n:        .res 2
c_k:        .res 1
c_x:        .res 1
c_end:      .res 1
        .popseg
