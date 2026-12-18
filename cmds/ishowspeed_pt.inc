; ===========================================================================
; ishowspeed_pt.inc - ISHOWSPEED's partitions (0.17; the user, 2026-12-18:
; "add u64 ramdisk speed measurement to ishowspeed so we can figure out how
; fast it really works"; docs/ISHOWSPEED.md, Partitions). In HICODE.
;
; A drive whose G-P answers (the Ultimate's software IEC drive, CMD, sd2iec)
; has its "$=P" list read when it is chosen (pt_probe: up to PT_MAX, the
; number and the name of each; the one it is in, pt_own, by G-P's number,
; else its name). P, or a click on the drive's row, picks the next one
; (k_part); a run selects it (CP n, pt_rgo) after opening the command
; channel and puts the drive's own back (pt_back) before closing it, so
; between runs, SPEED.RES and quitting the drive is where it was. The
; drive's row and the results name it: "DRIVE 10 RAMDISK  ...", "DRIVE 10
; SD  ..."; another partition than the drive's own: every test checked
; (nothing known there).
;
; IS_FAKEPT = 1 (a test build, docs/PARTITIONS.md): drive FK_DRV, VICE's
; host-folder drive, as a partitioned one: G-P answered here (fk_part),
; PARTS.LST (a "$=P" listing) read instead of "$=P", CP 1 the host
; folder itself (CD:.. back), any other CD:RAMDISK, a folder in it.
; ===========================================================================

.ifndef IS_FAKEPT
IS_FAKEPT = 0
.endif
FK_DRV  = 10                    ; (IS_FAKEPT: the fake drive)
PT_MAX  = 8
PT_ANS  = stbuf                 ; (parts.inc: the answer read)
PT_ZP   = cp
        .include "parts.inc"    ; (common/)

; drv_idp: what the drive is (drive_id), then its partitions
drv_idp:
        jsr drive_id
; pt_probe: the drive's partitions, pt_n of them (0: none, or it says no
; G-P); pt_sel the one it is in
pt_probe:
        lda #0
        sta pt_n
        sta pt_sel
        sta pt_own
        jsr SETNAM
        jsr cmd_open
        bcc :+
        rts
:       jsr read_status
        .if IS_FAKEPT
        lda fk_part
        bne :+
        inc fk_part
:       ldx #NAMEW_PT-1         ; (no name: matched by its number)
        lda #0
:       sta pt_gn,x
        dex
        bpl :-
        lda drive
        cmp #FK_DRV
        bne @real
        lda fk_part
        jmp @own
        .endif
@real:  lda #<pt_gp
        ldy #>pt_gp
        ldx #PT_GPN
        jsr send_cmd
        lda stlen
        jsr pt_gpok
        bcc :+
        jmp @close
:       pha
        lda #<pt_gn             ; its name, for when the number is not
        sta cp                  ;  in the list
        lda #>pt_gn
        sta cp+1
        jsr pt_gpnm
        pla
@own:   sta pt_own
        lda #2                  ; the list: dir_read's lines to pt_line
        sta ds_keep
        .if IS_FAKEPT
        lda drive
        cmp #FK_DRV
        bne @pd
        lda #<fk_dirp
        ldy #>fk_dirp
        ldx #FK_DIRN
        bne @dir
        .endif
@pd:    lda #<pt_dirp
        ldy #>pt_dirp
        ldx #PT_DIRN
@dir:   jsr dir_read
        lda #0
        sta ds_keep
        ldx pt_n                ; the drive's own: by its number
@n:     dex
        bmi @name
        lda pt_num,x
        cmp pt_own
        bne @n
        stx pt_sel
        jmp @close
@name:  ldx pt_n                ;  else by its name
@m:     dex
        bmi @none
        stx pl_s
        txa
        asl a
        asl a
        asl a
        asl a
        tay
        ldx #0
:       lda pt_nms,y
        cmp pt_gn,x
        bne @nx
        iny
        inx
        cpx #NAMEW_PT
        bcc :-
        ldx pl_s
        jmp @nm
@nx:    ldx pl_s
        jmp @m
@none:  lda #0                  ; not found: not put back
        sta pt_own
        beq @close
@nm:    stx pt_sel
        lda pt_num,x
        sta pt_own
@close: jmp cmd_close

; ds_line: dir_read's line (slot A) with ds_keep: 1 the first and last
; files (kl_line), 2 a partition (pt_line)
ds_line:
        ldx ds_keep
        cpx #2
        beq pt_line
        jmp kl_line

; pt_line: slot A's line as a partition: its number (the blocks column),
; its name (between the quotes); BLOCKS FREE has none (the header is not
; given here)
pt_line:
        sta pl_s
        lda #0
        sta kl_len
        lda pl_s
        jsr kl_try              ; (the name, whatever the type)
        lda kl_len
        beq @r
        ldx pt_n
        cpx #PT_MAX
        bcs @r
        ldy pl_s
        lda ds_nlo,y
        sta pt_num,x
        txa
        asl a
        asl a
        asl a
        asl a
        tay
        ldx #0
:       lda #0
        cpx kl_len
        bcs :+
        lda kl_nm,x
:       sta pt_nms,y
        iny
        inx
        cpx #NAMEW_PT
        bcc :--
        inc pt_n
@r:     rts

        .assert NAMEW_PT = 16, error, "pt_nms: 16 bytes a name"
        .assert NAME_MAX >= NAMEW_PT, error, "kl_nm: a partition's name"

; pt_label: " NAME", the partition picked, into the line (none: nothing)
pt_label:
        lda pt_n
        beq @r
        lda #' '
        jsr ln_chr
        lda pt_sel
        asl a
        asl a
        asl a
        asl a
        tax
        ldy #NAMEW_PT
:       lda pt_nms,x
        beq @r
        jsr ln_chr
        inx
        dey
        bne :-
@r:     rts

; drv_head: "DRIVE 10 RAMDISK  ULTIMATE ..." into the line (the drive's
; row, the results)
drv_head:
        lda #<txt_drive
        ldy #>txt_drive
        jsr ln_str
        lda drive
        jsr drv_digits
        cmp #' '
        beq :+
        jsr ln_chr
:       txa
        jsr ln_chr
        jsr pt_label
        lda #' '
        jsr ln_chr
        jsr ln_chr
        ldx #0
:       cpx drv_len
        beq :+
        lda drv_txt,x
        jsr ln_chr
        inx
        bne :-
:       rts

; pt_moved: Z clear when the partition picked is not the drive's own
pt_moved:
        lda pt_n
        beq :+
        ldx pt_sel
        lda pt_num,x
        cmp pt_own
:       rts

; pt_rgo: a run's start: the partition picked selected (CP n); carry set:
; the drive said no, the run ended (its answer on the status line)
pt_rgo: jsr pt_moved
        beq @ok
        lda pt_num,x
        jsr pt_cp
        bcc @ok
        jsr keep_err
        jsr cmd_close
        jsr irq_on
        lda #<txt_error
        ldy #>txt_error
        jsr err_msg
        sec
        rts
@ok:    clc
        rts

; pt_back: a run's end: the drive's own partition again
pt_back:
        jsr pt_moved
        beq :+
        lda pt_own
        beq :+                  ; (not known: left)
        jmp pt_cp
:       rts

; pt_cp: CP A sent, its answer read; carry set: an error
pt_cp:
        .if IS_FAKEPT
        ldx drive
        cpx #FK_DRV
        bne :+
        jmp fk_cp
:
        .endif
        jsr pt_cpstr            ; (A its length, X/Y it)
        sta pl_l
        txa
        ldx pl_l
        jmp send_cmd

; pt_chk: (set_checks' end) another partition than the drive's own:
; nothing is known there, every test checked (not @0:)
pt_chk: jsr pt_moved
        beq @r
        lda #$FF                ; (no known figures shown)
        sta sk_i
        lda #NTESTS-1
        sta ck_n
        ldx #NTESTS-1
@l:     lda #1
        cpx #T_REPL
        bne :+
        lda #0
:       sta chk,x
        dex
        bpl @l
@r:     rts

; k_part: P or a click on the drive's row: the next partition
k_part: lda pt_n
        cmp #2
        bcs :+
        lda #<txt_nopart
        ldy #>txt_nopart
        jmp msg_e
:       jsr ask_save            ; the results so far belong to the other
        bcs :+
        rts
:       inc pt_sel
        lda pt_sel
        cmp pt_n
        bcc :+
        lda #0
        sta pt_sel
:       jsr clear_res
        jsr draw_drive
        jsr set_checks
        jsr draw_tests
        jsr status_back
; kn_msg2: all known here said; else, with partitions, how to pick one
kn_msg2:
        jsr known_msg
        lda ck_n
        beq :+
        lda pt_n
        cmp #2
        bcc :+
        lda #<txt_ppart
        ldy #>txt_ppart
        jmp msg
:       rts

        .if IS_FAKEPT
; fk_cp: CP A on the fake drive: 1 the host folder, else its RAMDISK
fk_cp:  sta fk_part
        cmp #1
        bne @in
        lda fk_dep
        beq @ok
        lda #<fk_dd
        ldy #>fk_dd
        ldx #fk_ddn
        jsr send_cmd
        bcs @r
        lda #0
        sta fk_dep
@ok:    clc
@r:     rts
@in:    lda fk_dep
        bne @ok
        lda #<fk_cd
        ldy #>fk_cd
        ldx #fk_cdn
        jsr send_cmd
        bcs @r
        inc fk_dep
        clc
        rts
fk_dirp: .byte "PARTS.LST"
FK_DIRN = * - fk_dirp
fk_dd:  .byte "CD:.."
fk_ddn = * - fk_dd
fk_cd:  .byte "CD:RAMDISK"
fk_cdn = * - fk_cd
        .endif

txt_ppart:  fcode "P PICKS THE PARTITION (OR A CLICK)"
            .byte 0
txt_nopart: fcode "NO PARTITIONS ON THIS DRIVE"
            .byte 0

        .pushseg
        .segment "BSS"
pt_n:    .res 1                 ; the drive's partitions (0: none)
pt_sel:  .res 1                 ; the one picked (its place in the list)
pt_own:  .res 1                 ; the drive's own (its number; 0: not known)
pt_num:  .res PT_MAX            ; each one's number
pt_nms:  .res PT_MAX*16         ;  and name (0 after it)
pt_gn:   .res NAMEW_PT          ; G-P's name
pl_s:    .res 1
pl_l:    .res 1
        .if IS_FAKEPT
fk_part: .res 1
fk_dep:  .res 1
        .endif
        .popseg
