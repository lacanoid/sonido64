; uci.inc - the Ultimate Command Interface (Ultimate 64, 1541 Ultimate II/II+)
;
; Four registers in I/O 2, there only when "Command Interface" is enabled
; in the Ultimate's menu (from the 1541ultimate sources and documentation,
; software/io/command_interface and docs uci/core_uci_architecture):
;   $DF1C write: control (1 push the command, 2 data accepted, 4 abort,
;                8 clear the error)
;   $DF1C read:  status (bit 7 response data there, bit 6 status there,
;                bits 5-4 the state: 00 idle, 01 busy, 10 the last data,
;                11 more data; bit 3 an error)
;   $DF1D write: the command, a byte at a time (target, command, parameters)
;   $DF1D read:  $C9 (the interface is there)
;   $DF1E read:  response data
;   $DF1F read:  status text ("00,OK")
; Targets: 1 and 2 DOS, 3 network, 4 control.

UCI_IEC_ID = $DF1B                ; read: the software IEC drive's number
UCI_CTRL   = $DF1C
UCI_STATUS = $DF1C
UCI_CMD    = $DF1D
UCI_ID     = $DF1D
UCI_DATA   = $DF1E
UCI_STAT   = $DF1F

UCI_IDENT      = $C9
UCI_PUSH       = $01
UCI_ACCEPT     = $02
UCI_ABORT      = $04
UCI_CLR_ERR    = $08
UCI_STATE      = $30
UCI_BUSY       = $10
UCI_DATA_AV    = $80
UCI_STAT_AV    = $40

UCI_BUF = 128                   ; response bytes kept (the rest is read and
                                ; dropped)

UCI_ST = 30                     ; status text kept

; machine kinds (uci_kind)
MK_C64  = 0                     ; no command interface
MK_U64  = 1                     ; Ultimate 64, 64 Elite, 64-II
MK_U2   = 2                     ; 1541 Ultimate II, II+, II+L
MK_ULT  = 3                     ; an Ultimate that did not say which

; uci_detect: is the command interface there? uci_kind as above
uci_detect:
        lda #MK_C64
        sta uci_kind
        lda UCI_ID
        cmp #UCI_IDENT
        bne @no
        lda UCI_STATUS          ; not idle (a program left a command):
        and #UCI_STATE          ; abort it
        beq :+
        lda #UCI_ABORT
        sta UCI_CTRL
        jsr uci_wait_idle
        bcs @no
:       lda #UCI_CLR_ERR
        sta UCI_CTRL
        lda #<uci_c_hwinfo      ; the control target: GET_HWINFO, which
        ldx #>uci_c_hwinfo      ; answers with the product's name
        ldy #3
        jsr uci_cmd
        bcs @no                 ; (no answer: not an Ultimate after all)
        ldx #1                  ; a status text, two digits first ("00,OK",
:       lda uci_st,x            ; "21,UNKNOWN COMMAND" on old firmware):
        cmp #'0'                ; an Ultimate
        bcc @no
        cmp #'9'+1
        bcs @no
        dex
        bpl :-
        lda #MK_ULT
        sta uci_kind
        lda uci_st              ; "00,OK" and "Ultimate 64..." or
        ora uci_st+1            ; "Ultimate II...": which one
        cmp #'0'
        bne @no
        lda uci_n
        cmp #11
        bcc @no
        lda uci_buf+9
        ldx #MK_U64
        cmp #'6'
        beq :+
        ldx #MK_U2
        cmp #'I'
        bne @no
:       stx uci_kind
@no:    rts

; uci_cmd: A/X -> the command, Y = its length. Sends it, waits for the
; answer: the response in uci_buf (uci_n bytes), the status text in uci_st
; (uci_sn bytes, at most UCI_ST). Carry set when the interface did not answer (it is then
; told to abort). The data are accepted, so the interface is idle again
; when the answer was the last part; uci_more is nonzero when more parts
; follow (uci_next gets the next one).
uci_cmd:
        sta ptr
        stx ptr+1
        sty uci_len
        ldy #0
:       cpy uci_len
        beq :+
        lda (ptr),y
        sta UCI_CMD
        iny
        bne :-
:       lda #UCI_PUSH
        sta UCI_CTRL
uci_answer:
        jsr uci_wait            ; until no longer busy
        bcs @lost
        ldy #0                  ; the response
:       lda UCI_STATUS
        bpl :+
        lda UCI_DATA
        cpy #UCI_BUF
        bcs :-
        sta uci_buf,y
        iny
        bne :-
:       sty uci_n
        ldy #0                  ; the status ("00,OK")
        sty uci_st
        sty uci_st+1
:       bit UCI_STATUS
        bvc :+
        lda UCI_STAT
        cpy #UCI_ST
        bcs :-
        sta uci_st,y
        iny
        bne :-
:       sty uci_sn
        lda UCI_STATUS
        and #UCI_STATE
        sta uci_more
        lda #UCI_ACCEPT
        sta UCI_CTRL
        lda uci_more            ; more parts: $30
        cmp #UCI_STATE
        beq :+
        lda #0
        sta uci_more
:       clc
        rts
@lost:  lda #UCI_ABORT
        sta UCI_CTRL
        jsr uci_wait_idle
        sec
        rts

; uci_next: the next part of a long answer
uci_next = uci_answer

; uci_wait: until the state is no longer "busy" (at most about a second);
; carry set if it stays busy
uci_wait:
        ldx #0
        ldy #0
:       lda UCI_STATUS
        and #UCI_STATE
        cmp #UCI_BUSY
        bne @ok
        dex
        bne :-
        dey
        bne :-
        sec
        rts
@ok:    clc
        rts

; uci_wait_idle: until the state is idle (at most about a second)
uci_wait_idle:
        ldx #0
        ldy #0
:       lda UCI_STATUS
        and #UCI_STATE
        beq @ok
        dex
        bne :-
        dey
        bne :-
        sec
        rts
@ok:    clc
        rts

uci_c_hwinfo: .byte $04, $28, $00       ; control: GET_HWINFO, product name

        .pushseg
        .segment "BSS"
uci_kind: .res 1
uci_len:  .res 1
uci_n:    .res 1
uci_more: .res 1
uci_sn:   .res 1
uci_st:   .res UCI_ST
uci_buf:  .res UCI_BUF
        .popseg
