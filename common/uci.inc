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
;
; It uses a zero-page pointer, uci_ptr (the program's `ptr` unless set
; before), and keeps its answers in BSS, unless UCI_EXT is set: then the
; includer places uci_kind ... uci_buf itself (xdos64's exchange area,
; common/ultapi.inc).

.ifndef uci_ptr
uci_ptr = ptr
.endif

        .include "ucidefs.inc"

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
.ifdef UCI_SMALL                ; (FBLINE: which Ultimate is not asked; one
        lda #MK_ULT             ;  that does not answer fails at the first
        sta uci_kind            ;  command instead)
.else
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
        lda uci_st              ; "00,OK" and the product's name: a 6 in it
        ora uci_st+1            ; ("Ultimate 64", "ULTIMATE 64", "Ultimate
        cmp #'0'                ; 64 Elite", "Ultimate 64-II" ..., wherever
        bne @d31                ; it is: 0.74, for the newest firmware): a
        ldx #MK_U64             ; U64; else 11 letters or more ("Ultimate
        ldy uci_n               ; II", "II+", "II+L"): a cartridge
@f:     dey
        bmi @u2
        lda uci_buf,y
        cmp #'6'
        bne @f
@k:     stx uci_kind
@no:    rts
@u2:    ldx #MK_U2
        lda uci_n
        cmp #11
        bcs @k
@d31:   lda UCI_TURBO           ; not said: a U64 when its turbo register
        cmp #$FF                ; is there ($D031 reads $FF elsewhere, and
        beq @no                 ; on a U64 with its turbo registers off)
        ldx #MK_U64
        bne @k
.endif
.ifdef UCI_SMALL
@no:    rts
.endif

; uci_cmd: A/X -> the command, Y = its length. Sends it, waits for the
; answer: the response in uci_buf (uci_n bytes), the status text in uci_st
; (uci_sn bytes, at most UCI_ST). Carry set when the interface did not answer (it is then
; told to abort). The data are accepted, so the interface is idle again
; when the answer was the last part; uci_more is nonzero when more parts
; follow (uci_next gets the next one).
uci_cmd:
        sta uci_ptr
        stx uci_ptr+1
        sty uci_len
        ldy #0
:       cpy uci_len
        beq :+
        lda (uci_ptr),y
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

; uci_wait: until the state is no longer "busy"; uci_wait_idle: until it
; is idle (V set). At most about a second (UCI_LONG seconds when the
; program sets it: the DOS target's commands on an SD card can take
; longer, common/usave.inc), timed by the frames (0.74: bit 7 of the
; raster line flips twice a frame; counted loops were 48 times shorter in
; a U64's turbo); carry set if the time ran out
UCI_HALVES = 100                ; (50 frames)
uci_wait:
        clv
        bvc uw_go
uci_wait_idle:
        bit uw_rts              ; ($60: V set)
uw_go:
.ifdef UCI_LONG
        lda #UCI_LONG
        sta uci_tmo
.endif
@s:     ldy #UCI_HALVES
        ldx UCI_CTRL1
@p:     lda UCI_STATUS
        and #UCI_STATE
        beq @ok                 ; idle: either
        bvs @t                  ; (uci_wait_idle: not yet)
        cmp #UCI_BUSY
        bne @ok
@t:     txa                     ; bit 7 flipped: a half frame
        eor UCI_CTRL1
        bpl @p
        ldx UCI_CTRL1
        dey
        bne @p
.ifdef UCI_LONG
        dec uci_tmo
        bne @s
.endif
        sec
        rts
@ok:    clc
uw_rts: rts

.ifndef UCI_SMALL
uci_c_hwinfo: .byte $04, $28, $00       ; control: GET_HWINFO, product name
.endif

.ifndef UCI_EXT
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
.endif
.ifdef UCI_LONG
        .pushseg
        .segment "BSS"
uci_tmo:  .res 1                ; (uci_wait: the seconds left)
        .popseg
.endif
