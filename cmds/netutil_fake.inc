; ===========================================================================
; netutil_fake.inc - a fake Ultimate for NETUTIL's tests (NET_FAKE,
; build/netutilfake.prg): hw_send, hw_busy, hw_answer, hw_abort answer
; the network target's commands with made-up replies, after a few frames,
; so each tab's code runs in VICE (which has no command interface).
;
;   IDENTIFY, the interface count (1), the MAC 00:1A:2B:3C:4D:5E, the
;   address 192.168.1.64/255.255.255.0, gateway 192.168.1.1
;   OPEN_TCP: a host starting "no" is unresolved (84); ports 22, 43, 79,
;   80 open (79 a finger server, 43 a whois server: canned texts in parts,
;   "no data" between them, then closed); 81 never answers (STOP, the
;   time out); others refused (11, errno 104)
;   OPEN_UDP, then a question written: the first read "no data", then a
;   DNS answer made from the question: a name starting "no" NXDOMAIN;
;   "www.*" a CNAME to the rest and its A; other names an A 192.168.1.42;
;   PTR questions fake.lan
; ===========================================================================

FK_HANG = $FF

hw_send:
        lda frame
        sta fk_t0
        lda #0
        sta fk_dn
        lda #2
        sta fk_delay
        jsr ms_start
        jsr fk_ok
        lda nc_buf+1
        cmp #NC_IDENT
        bne :+
        ldx #fk_id_n
        lda #<fk_id
        ldy #>fk_id
        jmp fk_data
:       cmp #NC_IFCNT
        bne :+
        lda #1
        jmp fk_byte
:       cmp #NC_MAC
        bne :+
        ldx #6
        lda #<fk_mac
        ldy #>fk_mac
        jmp fk_data
:       cmp #NC_IP
        bne :+
        ldx #12
        lda #<fk_ip
        ldy #>fk_ip
        jmp fk_data
:       cmp #NC_TCP
        bne :+
        jmp fk_tcp
:       cmp #NC_UDP
        bne :+
        lda #4
        jsr fk_alloc
        jmp fk_byte
:       cmp #NC_CLOSE
        bne :+
        rts
:       cmp #NC_READ
        bne :+
        jmp fk_read
:       cmp #NC_WRITE
        bne :+
        jmp fk_write
:       lda #<fk_s21
        ldy #>fk_s21
        jmp fk_status

hw_busy:
        lda fk_delay
        cmp #FK_HANG
        beq @b
        lda frame
        sec
        sbc fk_t0
        cmp fk_delay
        bcc @b
        clc
        rts
@b:     sec
        rts

hw_answer:
        ldx #0
:       cpx fk_dn
        beq :+
        lda fk_buf,x
        sta uci_buf,x
        inx
        bne :-
:       stx uci_n
        ldx #0
:       lda fk_st,x
        beq :+
        sta uci_st,x
        inx
        bne :-
:       stx uci_sn
        lda #0
        sta uci_more
hw_abort:
        rts

; fk_ok, fk_status: the status "00,OK", or the text at A/Y
fk_ok:  lda #<fk_s00
        ldy #>fk_s00
fk_status:
        sta fk_p
        sty fk_p+1
        ldy #0
:       lda (fk_p),y
        sta fk_st,y
        beq :+
        iny
        bne :-
:       rts

; fk_byte: the answer one byte A; fk_data: X bytes at A/Y
fk_byte:
        sta fk_buf
        lda #1
        sta fk_dn
        rts
fk_data:
        sta fk_p
        sty fk_p+1
        stx fk_dn
        ldy #0
:       cpy fk_dn
        beq :+
        lda (fk_p),y
        sta fk_buf,y
        iny
        bne :-
:       rts

; fk_alloc: a socket of kind A (1 finger, 2 whois, 3 silent, 4 UDP) -> A
fk_alloc:
        ldx fk_next
        inx
        cpx #8
        bcc :+
        ldx #1
:       stx fk_next
        sta fk_kind,x
        lda #0
        sta fk_pos,x
        sta fk_posh,x
        sta fk_rd,x
        txa
        rts

fk_tcp: lda nc_buf+4            ; "no...": not resolved
        cmp #'n'
        bne :+
        lda nc_buf+5
        cmp #'o'
        bne :+
        lda #10
        sta fk_delay
        lda #<fk_s84
        ldy #>fk_s84
        jmp fk_status
:       lda nc_buf+3
        bne @ref
        lda nc_buf+2
        ldx #1
        cmp #79
        beq @open
        inx
        cmp #43
        beq @open
        inx
        cmp #22
        beq @open
        cmp #80
        beq @open
        cmp #81
        bne @ref
        lda #FK_HANG
        sta fk_delay
        rts
@open:  lda #3
        sta fk_delay
        txa
        jsr fk_alloc
        jmp fk_byte
@ref:   lda #1
        sta fk_delay
        lda #<fk_s11
        ldy #>fk_s11
        jmp fk_status

fk_write:
        lda nc_len              ; the count sent
        sec
        sbc #3
        sta fk_buf
        sta fk_qn
        lda #0
        sta fk_buf+1
        lda #2
        sta fk_dn
        ldx nc_buf+2
        lda fk_kind,x
        cmp #4
        bne @r
        lda #0
        sta fk_rd,x
        ldy #0                  ; a question: kept
:       cpy fk_qn
        beq @r
        lda nc_buf+3,y
        sta fk_q,y
        iny
        bne :-
@r:     rts

fk_nodata:
        lda #$FF
        sta fk_buf
        sta fk_buf+1
        lda #2
        sta fk_dn
        lda #<fk_s02
        ldy #>fk_s02
        jmp fk_status

fk_read:
        ldx nc_buf+2
        inc fk_rd,x
        lda fk_kind,x
        cmp #4
        bne @tcp
        lda fk_rd,x             ; UDP: the first read none, the second
        cmp #2                  ;  the answer, then none
        bne fk_nodata
        jmp fk_dns
@tcp:   cmp #3
        beq fk_nodata           ; (silent)
        lda fk_rd,x             ; every other read: none yet
        and #1
        beq fk_nodata
        lda fk_kind,x
        cmp #1
        bne :+
        lda #<fk_finger
        ldy #>fk_finger
        sta fk_p
        sty fk_p+1
        lda #<fk_finger_n
        ldy #>fk_finger_n
        jmp @txt
:       lda #<fk_whois
        ldy #>fk_whois
        sta fk_p
        sty fk_p+1
        lda #<fk_whois_n
        ldy #>fk_whois_n
@txt:   sta fk_len              ; what is left: len - pos
        sty fk_len+1
        lda fk_p
        clc
        adc fk_pos,x
        sta fk_p
        lda fk_p+1
        adc fk_posh,x
        sta fk_p+1
        lda fk_len
        sec
        sbc fk_pos,x
        sta fk_len
        lda fk_len+1
        sbc fk_posh,x
        sta fk_len+1
        ora fk_len
        bne :+
        lda #0                  ; all sent: closed
        sta fk_buf
        sta fk_buf+1
        lda #2
        sta fk_dn
        lda #<fk_s01
        ldy #>fk_s01
        jmp fk_status
:       lda fk_len+1            ; a part: 90 bytes at most (and as asked)
        bne :+
        lda fk_len
        cmp #90
        bcc :++
:       lda #90
:       cmp nc_buf+3
        bcc :+
        lda nc_buf+3
:       sta fk_buf
        clc
        adc fk_pos,x
        sta fk_pos,x
        bcc :+
        inc fk_posh,x
:       lda #0
        sta fk_buf+1
        ldy #0
:       lda (fk_p),y
        sta fk_buf+2,y
        iny
        cpy fk_buf
        bne :-
        iny
        iny
        sty fk_dn
        rts

; fk_dns: the answer to the question in fk_q (fk_qn bytes)
FR = fk_buf+2
fk_dns: ldy #0
:       lda fk_q,y
        sta FR,y
        iny
        cpy fk_qn
        bne :-
        lda FR+2
        ora #$80                ; an answer
        sta FR+2
        lda #$80                ; recursion available, no error
        sta FR+3
        lda FR+13               ; "no...": no such name
        cmp #'n'
        bne :+
        lda FR+14
        cmp #'o'
        bne :+
        lda #$83
        sta FR+3
        jmp @end
:       ldx fk_qn               ; the type: its low byte, 3 from the end
        lda FR-3,x
        cmp #12
        bne :+
        lda #<fk_ptr
        ldy #>fk_ptr
        ldx #fk_ptr_n
        jsr @add
        jmp @end
:       lda FR+12               ; "www."
        cmp #3
        bne @a
        lda FR+13
        cmp #'w'
        bne @a
        lda FR+14
        cmp #'w'
        bne @a
        lda #<fk_cname
        ldy #>fk_cname
        ldx #fk_cname_n
        jsr @add
        lda #<fk_a2
        ldy #>fk_a2
        ldx #fk_a_n
        jsr @add
        jmp @end
@a:     lda #<fk_a
        ldy #>fk_a
        ldx #fk_a_n
        jsr @add
@end:   lda fk_qn
        sta fk_buf
        lda #0
        sta fk_buf+1
        lda fk_qn
        clc
        adc #2
        sta fk_dn
        rts
@add:   sta fk_p                ; a record (X bytes at A/Y) after the rest
        sty fk_p+1
        stx tt
        inc FR+7
        ldy #0
        ldx fk_qn
:       lda (fk_p),y
        sta FR,x
        inx
        iny
        cpy tt
        bne :-
        stx fk_qn
        rts

        .pushseg
        .segment "RODATA"
fk_s00: .byte "00,OK", 0
fk_s01: .byte "01,CONNECTION CLOSED BY HOST", 0
fk_s02: .byte "02,NO DATA: 11", 0
fk_s11: .byte "11,ERROR ON CONNECT: 104", 0
fk_s21: .byte "21,UNKNOWN COMMAND", 0
fk_s84: .byte "84,UNRESOLVED HOST", 0
fk_id:  .byte "ULTIMATE-II NETWORK INTERFACE V1.0"
fk_id_n = * - fk_id
fk_mac: .byte $00, $1A, $2B, $3C, $4D, $5E
fk_ip:  .byte 192, 168, 1, 64, 255, 255, 255, 0, 192, 168, 1, 1
fk_a:   .byte $C0, $0C, 0, 1, 0, 1, 0, 0, $0E, $10, 0, 4, 192, 168, 1, 42
fk_a_n = * - fk_a
fk_a2:  .byte $C0, $10, 0, 1, 0, 1, 0, 0, $0E, $10, 0, 4, 192, 168, 1, 42
fk_cname: .byte $C0, $0C, 0, 5, 0, 1, 0, 0, $0E, $10, 0, 2, $C0, $10
fk_cname_n = * - fk_cname
fk_ptr: .byte $C0, $0C, 0, 12, 0, 1, 0, 0, $0E, $10, 0, 10, 4, "fake", 3, "lan", 0
fk_ptr_n = * - fk_ptr
fk_finger:
        .byte "Login: demo", 9, 9, 9, "Name: Demo User", $0D, $0A
        .byte "Directory: /home/demo", 9, "Shell: /bin/sh", $0D, $0A
        .byte "On since Fri Dec 18 10:00 (CET) on tty1", $0D, $0A
        .byte "No mail.", $0D, $0A
        .byte "Plan:", $0D, $0A
        .byte 9, "To see NETUTIL's FINGER tab work", $0D, $0A
        .byte 9, "on a C64 (this is a fake answer).", $0D, $0A
fk_finger_n = * - fk_finger
fk_whois:
        .byte "% IANA WHOIS server (a fake answer)", $0A
        .byte "% for more information on IANA, visit http://www.iana.org", $0A
        .byte $0A
        .byte "domain:       EXAMPLE", $0A
        .byte $0A
        .byte "organisation: Internet Assigned Numbers Authority", $0A
        .byte "address:      12025 Waterfront Drive", $0A
        .byte "address:      Los Angeles CA 90094", $0A
        .byte $0A
        .repeat 3, i
        .byte "contact:      administrative", $0A
        .byte "name:         Example Contact ", '1'+i, $0A
        .byte "e-mail:       nobody@example.invalid", $0A
        .byte $0A
        .endrep
        .byte "nserver:      A.IANA-SERVERS.NET", $0A
        .byte "nserver:      B.IANA-SERVERS.NET", $0A
        .byte "status:       ACTIVE", $0A
        .byte "remarks:      Registration information: http://www.iana.org", $0A
        .byte $0A
        .byte "created:      1992-01-01", $0A
        .byte "source:       IANA", $0A
fk_whois_n = * - fk_whois

        .segment "BSS"
fk_t0:    .res 1
fk_delay: .res 1
fk_len:   .res 2
fk_buf:   .res 256
fk_dn:    .res 1
fk_st:    .res 32
fk_next:  .res 1
fk_kind:  .res 8
fk_pos:   .res 8
fk_posh:  .res 8
fk_rd:    .res 8
fk_q:     .res 128
fk_qn:    .res 1
        .popseg
