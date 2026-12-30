; ===========================================================================
; runboot.inc - RUN64's work, shared by RUN64 (cmds/run64.s, a program at
; $0801) and KICK64 (cart/kick64.s, the boot cartridge): the tiny
; preferences into KEEP, KEEP's launcher part made valid, the colours, one
; line, then the shell (or XDOS64 first, READY hooked) by the launcher
; (common/launcher.inc, LAUNCH_ONLY) from the tape buffer. docs/RUN64.md.
;
;   jsr rb_keep     KEEP's tiny preferences: KEEP's own (its "SH" and the
;                   mark), else filled from the colours as they are now
;   (then the includer reads the boot sector: lda drive, jsr bb_read,
;   bcs :+, jsr bb_take)
;   jmp rb_go       KEEP's launcher part, the colours, t_hello, the shell;
;                   it ends with jmp RB_RUN (l_run unless the includer
;                   sets another that ends in l_run: KICK64 clears its
;                   copy at $8000 first). KEEP's shell not on the drive:
;                   two lines say so, another is taken (rb_find); none,
;                   or no drive: jmp RB_FAIL (default: RTS, back to
;                   BASIC's SYS, so READY under the lines)
;
; The includer gives: drive (the boot drive), sector (BB_N bytes, the
; boot sector's), t_hello (the line, $93 first, a 0 at its end), and
; includes caps.inc, sys.inc. This file includes prefs.inc (PREFS_SECTOR
; = sector) and launcher.inc (LAUNCH_ONLY: the LAUNCH segment).
; ===========================================================================

PREFS_SECTOR = sector
        .include "prefs.inc"
LAUNCH_ONLY = 1                 ; (the launcher's resident part only)
        .include "launcher.inc"
        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__

        .segment "CODE"

.ifndef RB_RUN
RB_RUN = l_run
.endif
.ifndef C128
.ifndef RB_FAIL
RB_FAIL = rb_rts
.endif
.endif

BT_PTR   = 2                    ; the pointer's colour (red, the light
                                ; theme's: launcher.inc SH_PTR)
BT_PREFS = 1                    ; TURBO AUTO, the rest 0 (SH_PREFS)

; rb_keep: the tiny preferences: KEEP's when it has them (and its "SH"),
; else as prefs_fill (common/launcher.inc) makes them
rb_keep:
        lda k_sig
        cmp #'S'
        bne @fill
        lda k_sig+1
        cmp #'H'
        bne @fill
        lda KEEP_MARK
        cmp #BB_P
        beq @r
@fill:  ldx #KEEP_TINY_N-4      ; (as prefs_fill: the rest 0)
        lda #0
:       sta KEEP_TINY,x
        dex
        bpl :-
        lda #BB_P
        sta KEEP_MARK
        lda PF_BORDER           ; border and background as they are
        asl a
        asl a
        asl a
        asl a
        sta KEEP_COLS
        lda PF_BG
        and #$0F
        ora KEEP_COLS
        sta KEEP_COLS
        lda COLOR               ; the text colour, the pointer red
        asl a
        asl a
        asl a
        asl a
        ora #BT_PTR
        sta KEEP_COLS+1
        lda #BT_PREFS
        sta KEEP_PREFS
@r:     rts

; rb_go: KEEP's launcher part, the colours, the line, the shell
rb_go:  lda #'S'                ; KEEP's launcher part: valid, fresh
        sta k_sig
        lda #'H'
        sta k_sig+1
        lda #$FF
        sta k_err
        lda #0
        sta k_id                ; (no shell ran anything)
        sta k_uplen             ; (none to go back to)
        jsr prefs_repeat
        jsr prefs_colours
        ldx #0                  ; the screen cleared, one line
:       lda t_hello,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       ; the shell: K2_SHELL's
        jsr rb_shell            ; (X: its name in sh_names)
        jsr rb_name
        lda drive
        sta k_shdev
        sta k_dev
.ifndef C128
        jsr bb_shell            ; (the disk's own shell, by name)
.endif
.ifndef C128
        jsr rb_find             ; on the drive? (else another; or said
        bcc :+                  ;  why)
        jmp RB_FAIL
:
.endif
        ldx #0                  ; the launcher to the tape buffer
:       lda __LAUNCH_LOAD__,x
        sta __LAUNCH_RUN__,x
        inx
        cpx #<__LAUNCH_SIZE__
        bne :-
        ldx IERROR              ; READY as it is (BASIC's), for l_hook;
        lda IERROR+1            ;  run from a shell (another disk's RUN64
        cmp #>l_hook            ;  from Bench) it is a launcher's hook: then
        beq :+                  ;  KEEP's k_old is BASIC's, put back (else the
        cmp #>N_HOOK            ;  hook stayed for good, and Bench came back
        bne :++                 ;  to itself on quitting)
:       ldx k_old
        stx IERROR
        lda k_old+1
        sta IERROR+1
:       stx k_old
        sta k_old+1
.ifndef C128                    ; (KICK128 in C128 mode: no core)
        lda KEEP_PREFS          ; the core first? (unless KP_NOCORE)
        and #KP_NOCORE
        bne @shell
        lda KEEP_TINY           ; (tried: Bench does not run it again)
        ora #KT_XTRIED
        sta KEEP_TINY
        ldx #5                  ; XDOS64, READY hooked: then the shell
:       lda t_core,x
        sta BUF,x
        dex
        bpl :-
        ldy #6
.ifdef RB_HOME
        lda drive               ; (in run64's folder: its SYSTEM)
        jsr hm_ok
        bcs :+
        lda #9
        ldx #<rb_core
        ldy #>rb_core
        jsr hm_name
        tay
:
.endif
        lda #<l_hook
        sta IERROR
        lda #>l_hook
        sta IERROR+1
        bne @run
.endif
@shell:
.ifdef RB_HOME
        lda rb_in
        beq :+
        jsr rb_hm
        tay
        bne @run
:
.endif
        ldy k_shlen             ; the shell, READY not hooked: as if
        dey                     ;  loaded and RUN from BASIC
:       lda k_shname,y
        sta BUF,y
        dey
        bpl :-
        ldy k_shlen
@run:   sty k_len               ; the name, no arguments
        sty COUNT
        lda #0
        sta BUF,y
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jmp RB_RUN

.ifndef C128
; rb_find: the shell on the drive? KEEP's (k_shname) is there (one OPEN
; on channel 0, as LOAD's, and the error channel): carry clear. Not there
; (KEEP may name another disk's shell, as CLI from the CLI disk): it says
; so under the line, "NO CLI ON DRIVE 8:" and the drive's answer
; ("62,FILE NOT FOUND,00,00"; "74,DRIVE NOT READY": no disk, or one the
; drive cannot read, as a .d81 in a 1541), then the first of UBENCH,
; BENCH, CLI, IMON that is there becomes the shell (k_shname; KEEP's
; preference is left as it is): "UBENCH INSTEAD"; none: "NO OTHER
; SHELL", carry set. Another answer (the disk not read): carry set, no
; other tried. No drive: "NO DRIVE 8", carry set. (Else the launcher
; would end at READY with nothing said: docs/RUN64.md, When it does not
; boot.)
rb_find:
        jsr rb_open
        bcc @r                  ; there
        tay
        bne @f                  ; (no drive: said)
        ldx #rb_tno-rb_t        ; "NO CLI ON DRIVE 8:", the answer
        jsr rb_px
        jsr rb_pname
        ldx #rb_ton-rb_t
        jsr rb_px
        jsr rb_num
        ldx #rb_tcol-rb_t
        jsr rb_px
        ldx #0
:       lda BUF,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       lda BUF                 ; another shell only after 62 (the
        cmp #'6'                ;  disk read, the name not on it; else
        bne @f                  ;  each try would fail as slowly)
        lda BUF+1
        cmp #'2'
        bne @f
        ldy #3                  ; another that is there
@try:   tya
        pha
        ldx rb_alt,y
        jsr rb_name
        jsr rb_open
        pla
        tay
        bcc @alt
        dey
        bpl @try
        ldx #rb_tnone-rb_t      ; "NO OTHER SHELL"
        jsr rb_px
@f:     sec
@r:     rts
@alt:   jsr rb_pname            ; "UBENCH INSTEAD"
        ldx #rb_tinst-rb_t
        jsr rb_px
        clc
        rts

; rb_pname: the shell's name (k_shname) printed
rb_pname:
        ldx #0
:       lda k_shname,x
        jsr CHROUT
        inx
        cpx k_shlen
        bne :-
        rts

; rb_open: carry clear when k_shname opens on the drive (the error
; channel's answer 00); else carry set, A = 0 and the answer in BUF (the
; name comes there after), or A = $FF: no drive ("NO DRIVE 8" said)
RB_LF = 14                      ; (the file; 15 the error channel)
rb_open:
.ifdef RB_HOME
        lda #0                  ; run64 in a folder: in its SYSTEM first
        sta rb_in
        lda drive
        jsr hm_ok
        bcs :+
        jsr rb_hm
        jsr rb_op
        bcs :+
        inc rb_in               ; (carry clear)
        rts
:
.endif
        lda k_shlen
        ldx #<k_shname
        ldy #>k_shname
rb_op:  jsr SETNAM
        lda #RB_LF
        ldx drive
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @nodrv              ; (5: no device)
        lda #0
        jsr SETNAM
        lda #15
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        bcs @nodrv
        ldx #15
        jsr CHKIN
        bcs @nodrv
        ldy #0                  ; its answer, to the CR (at most 40)
:       jsr CHRIN
        sta BUF,y
        iny
        cmp #13
        beq :+
        jsr READST
        bne :+
        cpy #40
        bne :-
:       lda #0
        sta BUF,y
        jsr CLRCHN
        lda #RB_LF
        jsr CLOSE
        lda #15
        jsr CLOSE
        lda BUF                 ; "00": there
        ora BUF+1
        cmp #'0'+1
        lda #0
        rts
@nodrv: jsr CLALL               ; (a CLOSE would leave it in the table)
        ldx #rb_tdrv-rb_t       ; "NO DRIVE 8"
        jsr rb_px
        jsr rb_num
        lda #13
        jsr CHROUT
        sec
        lda #$FF
rb_rts: rts

.ifdef RB_HOME
; rb_hm: A, X/Y, in BUF: the shell's name in home's SYSTEM
rb_hm:  ldx k_shlen
:       lda k_shname-1,x
        sta rb_b+2,x
        dex
        bne :-
        lda k_shlen
        clc
        adc #3
        ldx #<rb_b
        ldy #>rb_b
        jmp hm_name
rb_in:  .byte 0                 ; 1: the shell is there
rb_core: .byte "//:XDOS64"
rb_b:   .byte "//:"
        .res K_NAME
.endif

; rb_num: the drive's number, in decimal
rb_num: lda drive
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #10+'0'
        pha
        cpx #'0'
        beq :+
        txa
        jsr CHROUT
:       pla
        jmp CHROUT

; rb_px: the text at rb_t+X, to its 0
rb_px:  lda rb_t,x
        beq :+
        jsr CHROUT
        inx
        bne rb_px
:       rts

rb_t:
rb_tno:  .byte "NO ", 0
rb_ton:  .byte " ON DRIVE ", 0
rb_tcol: .byte ":", 13, 0
rb_tdrv: .byte "NO DRIVE ", 0
rb_tinst: .byte " INSTEAD", 13, 0
rb_tnone: .byte "NO OTHER SHELL", 13, 0
rb_alt:  .byte sh_im-sh_names, sh_am-sh_names, sh_mb+1-sh_names, sh_mb-sh_names
.endif

; rb_name: X = a shell's name in sh_names: it is the shell (k_shname,
; k_shlen)
rb_name:
        ldy #0
:       lda sh_names,x
        beq :+
        sta k_shname,y
        inx
        iny
        bne :-
:       sty k_shlen
        rts

.ifndef C128
; bb_shell: K2_SHELL 5 (KD_SHELL4 and 1): the shell is the one named in the
; boot sector of the drive, BB_SHELL, up to 12 letters and a 0 (k_shname);
; no name, not read: as it was (Bench). So a disk has any program as its
; shell (the user, 2026-12-29: "store a shell name somewhere")
bb_shell:
        bit KEEP_DRIVE
        bpl @r
        lda KEEP_PREFS2
        and #K2_SHELL
        beq @r
        lda drive
        jsr bb_read             ; (run64's sector?)
        bcs @r
        lda drive
        sta bb_dev
        jsr bb_open
        bcs @no
        ldx #bb_u1-bb_cmds
        jsr bb_cmd
        bcs @no
        ldx #BB_LF
        jsr CHKIN
        bcs @no
        ldy #BB_SHELL           ; (up to it read: no B-P)
:       jsr CHRIN
        dey
        bne :-
        jsr CHRIN
        cmp #0
        beq @no                 ; (none)
        ldy #0
:       sta k_shname,y
        iny
        sty k_shlen
        cpy #K_NAME
        bcs @no
        jsr CHRIN
        cmp #0
        bne :-
@no:    jmp bb_done
@r:     rts
.endif

; rb_shell: X = the shell's name in sh_names (KEEP_PREFS2's K2_SHELL)
rb_shell:
        lda KEEP_PREFS2
        and #K2_SHELL
        bit KEEP_DRIVE          ; (KD_SHELL4 is bit 7)
        bpl :+
        ora #4
:       tax
        lda sh_at,x
        tax
        rts

; the shells by K2_SHELL: 0 Bench, 1 imon, 2 CLI, 3 DESK, 4 CARDS, 5 the disk's own (bb_shell; Bench without); BENCH is sh_mb+1 (rb_find's others)
.ifdef C128                     ; (KICK128 in C128 mode: the C128 builds;
sh_at:  .byte sh_am-sh_names, sh_im-sh_names, sh_am-sh_names, sh_am-sh_names, sh_am-sh_names, sh_am-sh_names
sh_names:                       ;  no Bench: CLI128)
sh_im:  .byte "IMON128", 0
sh_am:  .byte "CLI128", 0
.else
sh_at:  .byte sh_mb-sh_names, sh_im-sh_names, sh_am-sh_names, sh_de-sh_names, sh_ca-sh_names, sh_mb-sh_names
sh_names:
sh_mb:  .byte "UBENCH", 0
sh_im:  .byte "IMON", 0
sh_am:  .byte "CLI", 0
sh_de:  .byte "DESK.R64", 0
sh_ca:  .byte "CARDS.R64", 0
t_core: .byte "XDOS64"
.endif
