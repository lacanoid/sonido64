; ===========================================================================
; bootstub.inc - the boot stub of Minibench's B and the command BOOT
; (docs/MINIBENCH.md, Booting a program; mb/boot.inc says how it works):
; bs_img, BS_N bytes (256-512), copied to CART_COLD; then BS_DEV the drive,
; BS_LEN and BS_NAME the program's name (BL_NAME at most; 0: the disk in
; drive 8; another: BS_ANYDRV defined, its number written at BS_TXTD), with BS_TURBO not 0 BS_SPD its speed; then JMP (RESETV).
; Needs cartstub.inc's cart_hdr.
; ===========================================================================

; ---------------------------------------------------------------------------
; The stub, at CART_COLD on the fresh machine; its loader in the tape buffer

BL_NAME = 32                    ; the name's room

bs_img:
        .org CART_COLD
        cart_hdr bs_cold        ; (common/cartstub.inc, KICK64's header)
bs_cold:
        lda #0
        sta CART_SIG            ; the next reset is a normal one
        jsr IOINIT              ; as the KERNAL's reset
        jsr RAMTAS
        jsr RESTOR
        jsr CINT
        cli
        jsr INITV               ; as BASIC's cold start
        jsr INITCZ
        jsr INITMS
        ldx #$FB
        txs
        ldx BS_LEN              ; no name: the disk
        beq bs_disk
        ldx #BL_N               ; (over 128: not BPL)
:       lda bs_ld-1,x
        sta TBUFFR-1,x
        dex
        bne :-
        jmp bl_go
bs_disk:                        ; (X 0)
:       lda bs_txt,x            ; LOAD":*",8,1 where the cursor is after
        beq :+                  ;  READY
        jsr CHROUT
        inx
        bne :-
:       ldx #BS_KEYN
        stx NDX
:       lda bs_key-1,x
        sta KEYD-1,x
        dex
        bne :-
        ldx #$80                ; as BASIC's cold start ends: READY.
        jmp (IERROR)
bs_txt: .byte 13, 13, "LOAD", $22, ":*", $22, ",8,1", KEY_UP, KEY_UP, 0
.ifdef BS_ANYDRV
        .byte 0                 ; (room for a drive of two digits: BOOT)
BS_TXTD = bs_txt + 11           ; (the drive in it)
.endif
bs_key: .byte 13, "RUN", 13
BS_KEYN = * - bs_key
bs_ld:
        .org TBUFFR
bl_go:  lda #$80                ; SEARCHING FOR, LOADING, as typed
        jsr SETMSG
        lda bl_len
        ldx #<bl_name
        ldy #>bl_name
        jsr SETNAM
        lda #1
        ldx bl_dev
        ldy #0                  ; LOAD"NAME",8: to the start of BASIC
        jsr SETLFS
        lda #0
        ldx TXTTAB
        ldy TXTTAB+1
        jsr LOAD
        bcs bl_err
        .if BS_TURBO
        lda bl_spd              ; the program's speed (tb_run: loaded at
                                ;  1 MHz, set before the reset)
        bmi :+
        sta U64_TURBO
:
        .endif
        lda #$0D                ; (after LOADING)
        jsr CHROUT
        stx VARTAB              ; as RUN after a LOAD
        sty VARTAB+1
        jsr LNKPRG
        jsr RUNC
        jsr STXTPT
        jmp NEWSTT
bl_err: pha                     ; the drive's error channel read and shown
        lda #0                  ;  (its LED stops)
        jsr SETNAM
        lda #15
        ldx bl_dev
        tay
        jsr SETLFS
        jsr OPEN
        bcs @x
        ldx #15
        jsr CHKIN
        bcs @x
:       jsr CHRIN
        jsr CHROUT
        cmp #$0D
        beq @x
        lda STATUS
        beq :-
@x:     jsr CLRCHN
        lda #15
        jsr CLOSE
        pla                     ; then BASIC's error: ?FILE NOT FOUND ...
        tax
        bne :+
        ldx #30                 ; (0: BREAK)
:       jmp (IERROR)
bl_dev:  .byte 8
        .if BS_TURBO
bl_spd:  .byte $FF              ; the program's speed; $FF: not a U64
        .endif
bl_len:  .byte 0
bl_name: .res BL_NAME
bl_end:
        .reloc
BL_N = bl_end - bl_go           ; the loader, copied to the tape buffer
BS_N = BL_N + bs_ld - CART_COLD ; the whole stub
BS_DEV  = bs_ld + bl_dev - bl_go        ; (where they are at CART_COLD)
BS_LEN  = bs_ld + bl_len - bl_go
        .if BS_TURBO
BS_SPD  = bs_ld + bl_spd - bl_go
        .endif
BS_NAME = bs_ld + bl_name - bl_go
        .assert BL_N <= 192, error, "the boot loader is longer than the tape buffer"
        .assert BS_N >= 256 && BS_N <= 512, error, "the boot stub: copied as two pages, overlapping"

