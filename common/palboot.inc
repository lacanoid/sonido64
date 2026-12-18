; ===========================================================================
; palboot.inc - PALETTE.DAT: the colour palette PALETTE saves, loaded and
; sent to an Ultimate 64 (docs/PALETTE.md). The hook for the boot
; (RUN64, later PREFS): a few lines there, `lda drive / jsr pb_boot`.
;
; PALETTE.DAT, a PRG of PB_LEN bytes after its load address: "PAL", the
; format (1), then the 16 colours' R G B, 0-255 each (48 bytes).
;
;   pb_load   A the drive: PALETTE.DAT into PB_BUF (LOAD, its own address
;             ignored), its head checked. Carry clear: there; set: not
;             (A the KERNAL's error, or 0: not a palette). The caller
;             reads the drive's error channel after it.
;   pb_send   (not with PB_NOSEND) PB_BUF's colours to the Ultimate 64:
;             the command interface's control target, SET_PALETTE ($04
;             $52 and the 48 bytes; firmware 3.15 and later). Carry set:
;             no command interface ($DF1D is not $C9) or it stayed busy;
;             its answer (OK or 81,INVALID PARAMS, 21,UNKNOWN COMMAND on
;             older firmware or a 1541 Ultimate) read and dropped.
;   pb_boot   (not with PB_NOSEND) A the drive: pb_load, the error
;             channel read (the drive's light), then pb_send. For the
;             boot: nothing happens without the file or the Ultimate.
;
; Needs: sys.inc (SETLFS SETNAM LOAD OPEN CLOSE CHKIN CHRIN READST
; CLRCHN), PB_BUF (PB_LEN bytes; default: in BSS). About 80 bytes with
; pb_load alone, 190 with pb_send and pb_boot.
; ===========================================================================

PB_LEN   = 52                   ; "PAL", 1, 48 bytes of R G B
PB_LFN   = 14                   ; the file numbers used
PB_CMDLF = 15

.ifndef PB_BUF
        .pushseg
        .segment "BSS"
PB_BUF: .res PB_LEN
        .popseg
.endif
.ifndef PB_NOSEND
        .pushseg
        .segment "BSS"
pb_dv:  .res 1                  ; (pb_boot: the drive)
        .popseg
.endif

; pb_load: A the drive -> PB_BUF; carry set: not there or not a palette
pb_load:
        tax
        lda #PB_LFN
        ldy #0                  ; (secondary 0: to the address in X/Y)
        jsr SETLFS
        lda #pb_name_n
        ldx #<pb_name
        ldy #>pb_name
        jsr SETNAM
        lda #0                  ; (LOAD, not VERIFY)
        ldx #<PB_BUF
        ldy #>PB_BUF
        jsr LOAD
        bcs @r
        cpx #<(PB_BUF+PB_LEN)   ; the end: the whole file, no more
        bne @bad
        cpy #>(PB_BUF+PB_LEN)
        bne @bad
        ldx #3
:       lda PB_BUF,x
        cmp pb_head,x
        bne @bad
        dex
        bpl :-
        clc
@r:     rts
@bad:   lda #0
        sec
        rts

pb_name: .byte "PALETTE.DAT"
pb_name_n = * - pb_name
pb_head: .byte "PAL", 1

.ifndef PB_NOSEND
PB_UCI_CTRL = $DF1C             ; (common/ucidefs.inc's names, here only
PB_UCI_CMD  = $DF1D             ;  the four the boot needs)
PB_UCI_DATA = $DF1E
PB_UCI_STAT = $DF1F

; pb_boot: A the drive: PALETTE.DAT loaded and sent; carry set: not
pb_boot:
        sta pb_dv
        jsr pb_load
        php                     ; the drive's error channel read: its
        ldx pb_dv               ;  light stops if the file was not there
        lda #PB_CMDLF
        ldy #15
        jsr SETLFS
        lda #0
        jsr SETNAM
        jsr OPEN
        bcs @shut
        ldx #PB_CMDLF
        jsr CHKIN
        bcs @shut
:       jsr CHRIN
        cmp #$0D
        beq @shut
        jsr READST
        beq :-
@shut:  jsr CLRCHN
        lda #PB_CMDLF
        jsr CLOSE
        plp
        bcc pb_send
        rts

; pb_send: PB_BUF's 48 colour bytes, SET_PALETTE; carry set: no interface
pb_send:
        lda PB_UCI_CMD          ; the interface there ($C9 when read)
        cmp #$C9
        bne @no
        lda PB_UCI_CTRL         ; idle?
        and #$30
        bne @no
        lda #$04                ; the control target, SET_PALETTE
        sta PB_UCI_CMD
        lda #$52
        sta PB_UCI_CMD
        ldx #0
:       lda PB_BUF+4,x
        sta PB_UCI_CMD
        inx
        cpx #48
        bne :-
        lda #$01                ; push
        sta PB_UCI_CTRL
        ldx #0                  ; until not busy (about a second at most)
        ldy #0
:       lda PB_UCI_CTRL
        and #$30
        cmp #$10
        bne @done
        dex
        bne :-
        dey
        bne :-
        lda #$04                ; still busy: abort
        sta PB_UCI_CTRL
@no:    sec
        rts
@done:  bit PB_UCI_CTRL         ; the answer read and dropped
        bpl :+
        lda PB_UCI_DATA
        jmp @done
:       bvc :+
        lda PB_UCI_STAT
        jmp @done
:       lda #$02                ; accepted
        sta PB_UCI_CTRL
        clc
        rts
.endif
