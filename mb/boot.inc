; ===========================================================================
; boot.inc - Minibench: a program booted (0.61, 2026-12-12; docs/MINIBENCH.md,
; Booting a program), as the first run64's kmon64 `B` does: a fake
; cartridge at $8000 and a reset. For "nasty" programs (the `!B` letter,
; docs/SYS.md, The letters) that run right only on a machine as empty as
; after power-on. HICODE2 (copied to $8030 at start).
;
; How: a CBM80 header is copied to CART_COLD with the stub after it, the
; program's name and drive in it, then JMP (RESETV). RAM at $8000 is kept
; through a reset; the KERNAL's reset finds "CBM80" at CART_SIG and jumps
; through CART_COLD. On the fresh machine the stub takes the signature
; away (the next reset is a normal one), starts the machine as the
; KERNAL's own reset and BASIC's cold start do (IOINIT, RAMTAS: pages 0, 2
; and 3 cleared, its memory test leaves RAM as it was, $8000 too; RESTOR,
; CINT; BASIC's vectors, RAM, the banner and NEW), copies its loader to
; the tape buffer (a long program may load over $8000) and that LOADs the
; program to $0801 (LOAD"NAME",8), sets BASIC's pointers and RUNs it.
; Nothing of ours stays: KEEP's "SH" and the nucleus's "XD" are cleared
; first, so no shell or core is found there and nothing comes back.
;
; A whole disk (0.82; B on a disk image, SHIFT + B: the disk in drive 8):
; the same reset, but the stub types LOAD":*",8,1 and RUN, as a hand
; would: the line on the screen, RETURN, RUN, RETURN in the keyboard
; buffer, then BASIC's own READY. Nothing of ours is in the way of a file
; that loads over the tape buffer or the vectors, and JiffyDOS's BASIC
; does its own work. ":*", not "*": on a 1541 that is the last file loaded.
; ===========================================================================

        .segment "HICODE2"
        .if MB_BOOT

; k_boot: B, SHIFT + RETURN: the chosen program (a PRG on an IEC drive)
; booted
k_boot: lda nfiles
        beq @r
        ldx sel
        lda f_flag,x
        cmp #FD_FLAG            ; (a fake folder)
        beq @no
        jsr is_image            ; a disk image: the whole disk
        jcs k_bimg
        ldx sel
        lda f_type,x
        cmp #'P'
        bne @no
        lda f_len,x
        sta k_len
        lda sel
        jsr name_addr
        ldy k_len               ; the name in BUF, as run_len has it
        lda #0
        sta pi_ok               ; (its letters not looked at yet)
        sta BUF,y
        dey
:       lda (ptr3),y
        sta BUF,y
        dey
        bpl :-
        lda drive
        sta k_dev
        lda #SFX_ACTIVATE
        jsr snd_play
        jsr busy_on
        jsr keep_place          ; (the place: the REU, MB64.CFG)
        jmp boot_go
@no:    lda #<txt_noboot
        ldx #>txt_noboot
        jmp msg_bad
@r:     rts

; boot_go: the program BUF names (k_len characters, on drive k_dev)
; booted; the place already kept. Does not come back.
boot_go:
        .if MB_TURBO
        jsr tb_run              ; its speed (TURBO AUTO: its H), set by the
                                ;  loader after its LOAD (bl_spd)
        .endif
boot_2:                         ; (A the speed)
        .if MB_TURBO
        pha
        .endif
        jsr sys_back            ; the screen and the IRQ as BASIC knows them
        jsr sid_off             ; (every SID; the reset clears $D418 only)
        jsr l_keys              ; the keys let go (SHIFT + RETURN)
        sei
        lda #0
        sta k_sig               ; KEEP not valid, no core: nothing of ours
        sta N_SIG
        tax
:       lda bs_img,x            ; the stub to CART_COLD
        sta CART_COLD,x
        lda bs_img+BS_N-256,x   ; (over a page: its last 256 bytes too)
        sta CART_COLD+BS_N-256,x
        inx
        bne :-
        ldx k_len
        cpx #BL_NAME+1
        bcc :+
        ldx #BL_NAME
:       stx BS_LEN
        dex
:       lda BUF,x
        sta BS_NAME,x
        dex
        bpl :-
        lda k_dev
        sta BS_DEV
        .if MB_TURBO
        pla
        sta BS_SPD
        .endif
        jmp (RESETV)            ; (sys_back: the KERNAL in)

txt_noboot: stext "BOOT: A PRG OR A DISK IMAGE"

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
        .if MB_TURBO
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
        .if MB_TURBO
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
        .if MB_TURBO
BS_SPD  = bs_ld + bl_spd - bl_go
        .endif
BS_NAME = bs_ld + bl_name - bl_go
        .assert BL_N <= 192, error, "the boot loader is longer than the tape buffer"
        .assert BS_N >= 256 && BS_N <= 512, error, "the boot stub: copied as two pages, overlapping"

        .segment "CODE"         ; (HICODE2 is nearly full)
; k_bimg: B, the file menu's BOOT on a disk image: on an Ultimate's IEC
; drive mounted, as RETURN does, on the Ultimate's drive that is 8; an
; image in drive 8 (sd2iec) gone into; then the machine reset and the
; disk's first program loaded and run. The disk's directory is read on the
; way (k_image): not read, no boot, the drive's words stay
k_bimg: jsr img_iec
        beq :+
        lda drive
        cmp #8
        beq :+
        lda #<txt_bt8
        ldx #>txt_bt8
        jmp msg_bad
:       jsr bt_keep
        lda #0                  ; (1 when k_image has read the disk)
        sta d_ok
        jsr k_image
        jmp bt_disk
; k_bdisk: SHIFT + B: the disk in drive 8
; (Bench's drive 8 too: the disk there may be the game's by now, so
; MB64.CFG is not written to it; the place is kept in the REU alone)
k_bdisk:
        .if MB_PERSIST
        lda mb_drive
        cmp #8
        bne :+
        lda #SFX_ACTIVATE
        jsr snd_play
        jsr ps_now
        jsr ps_rput
        jmp :++
        .endif
:       jsr bt_keep
:       ldx #8
        jsr set_drive
bt_disk:
        lda d_ok
        beq bt_r
        lda drive               ; (mounted on another drive)
        cmp #8
        beq :+
        lda #<txt_bt9
        ldx #>txt_bt9
        jmp msg_bad
:       lda #0
        sta k_len               ; (no name: the disk)
        .if MB_TURBO
        ldx mk                  ; 1 MHz, as after a reset
        cpx #MK_U64
        bne :+
        sta tb_spd
        sta U64_TURBO
:
        .endif
        jmp boot_2
; bt_keep: the place kept as on quitting, before the disk in drive 8
; (Bench's own, maybe) is changed
bt_keep:
        lda #SFX_ACTIVATE
        jsr snd_play
        .if MB_PERSIST
        jsr busy_on
        jsr ps_quit
        jsr busy_off
        .endif
bt_r:   rts
txt_bt8: stext "BOOT: THE IMAGE MUST BE ON DRIVE 8"
txt_bt9: stext "BOOT: NO ULTIMATE DRIVE IS NUMBER 8"
        .segment "HICODE2"
        .endif

        .if MB_LETTERS

; pi_get: the letters of the program BUF names (k_len characters, on drive
; k_dev), once (pi_ok): pi_h bit 7 with `+H`, pi_b bit 7 with `!B`. With
; an -APPS (ap_file, 0.62) from the apps table alone, by the program's
; name (after its last ":"): a program not in it has none, and nothing is
; read from the disk (PREFS's SCAN finds the letters of new apps);
; without one, from the program's first block (pi_scan)
pi_get: lda pi_ok
        bne @r
        lda ap_file
        jeq pi_scan
        lda #0
        sta pi_h
        sta pi_b
        sta pi_in
        inc pi_ok
        tax                     ; the key: the name after its last ":"
        tay
@k:     cpy k_len
        bcs @f
        lda BUF,y
        iny
        cmp #':'
        bne :+
        ldx #0
        beq @k
:       cpx #KEY_LEN
        bcs :+
        sta ap_key,x
:       inx
        bne @k
@f:     cpx #KEY_LEN+1
        bcs @r
        stx ap_klen
        jsr app_find
        bcc @r
        lda ap_j
        jsr let_addr
        ldy #0
:       lda (ptr),y
        ldx pi_in
        jsr pi_let
        bcs @r
        iny
        bne :-
@r:     rts

; pi_let: A, a character of the letters, X the word's sign (pi_in, 0
; before the first): `+H` sets pi_h's bit 7, `!B` pi_b's; a sign starts a
; word (pi_in). Carry set at their end (not a letter, a space or a sign).
; A and Y kept
pi_let: cmp #'A'
        bcc @ns                 ; a letter:
        cpx #'+'
        bne :+
        cmp #'H'                ;  +H
        bne @c
        ror pi_h                ;  (carry set: bit 7)
        clc
        rts
:       cpx #'!'
        bne @c
        cmp #'B'                ;  !B
        bne @c
        ror pi_b
@c:     clc
        rts
@ns:    cmp #' '                ; between the words
        beq @c
        cmp #'+'                ; a word: its sign
        beq @sg
        cmp #'!'
        beq @sg
        cmp #'#'
        sec                     ; (else the end)
        bne @x
@sg:    sta pi_in
        clc
@x:     rts

; pi_scan: the letters of the program BUF names (k_len characters, on drive
; k_dev), "PI+..." after BASIC's end or "REMX +..." (line 20 of a NAME.R64),
; looked for in its first 256 bytes: pi_h bit 7 with `+H` (runs in turbo
; mode), pi_b bit 7 with `!B` (booted); pi_ok not 0 (looked at). Moved
; here from MAIN and made to read the `!` word too (0.61); since 0.62 only
; when there is no -APPS (pi_get)
pi_scan:
        lda #0
        sta pi_h
        sta pi_b
        lda drive
        pha
        lda k_dev
        sta drive
        lda k_len
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        jsr CLALL
        lda #2
        ldx drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @end
        ldx #2
        jsr CHKIN
        bcs @end
        lda #0
        sta pi_n
        sta pi_in
@b:     jsr getb
        ldx d_st
        bne @end
        ldx pi_in               ; in the letters? (the word's sign)
        bne @in
        cmp #'+'                ; the first word: after "PI" or REMX (and
        bne @nx                 ;  its space: spaces not kept in pi_p)
        ldx pi_p
        cpx #'I'
        beq @in
        cpx #'X'
        bne @nx
@in:    jsr pi_let
        bcs @end                ; (the 0: their end)
@nx:    cmp #' '
        beq :+
        sta pi_p
:       dec pi_n
        bne @b
@end:   jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr st_quiet
        pla
        sta drive
        lda #1
        sta pi_ok
        rts
        .endif

        .segment "CODE"
