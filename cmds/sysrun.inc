; ===========================================================================
; sysrun.inc - SYSINFO's RUN64 tab (0.15; the user, 2026-12-29: "sysinfo
; could show the installation status (where we are running from). also
; perhaps aliases"): where run64 runs from (home, home.inc, or a disk),
; the release, the assigns (xdos64's table), CLI.APP's commands (ALIAS).
; find_run asks, with the drives; pg_run draws.
; ===========================================================================

RN_AS   = $5000                 ; the assigns' table, a page
RN_CLI  = $5200                 ; CLI.APP
RN_AS1  = 9                     ; the assigns' rows
RN_ASN  = 6
RN_CM1  = 17                    ; the commands' rows, to W_BOT

        .segment "HICODE"
HM_NAMES = 1
HM_DEV   = rn_drv
        .include "home.inc"

find_run:
        ldx #0
        stx rn_home
        stx rn_as
        stx rn_cli
        lda ld_drive
        ldx k_ok                ; the shell's drive (KEEP), home's
        beq :+
        lda K_SHDEV
:       ldx HM_MARK
        cpx #HM_SET
        bne :+
        lda HM_DRV
        inc rn_home
:       sta rn_drv
        lda XSIG                ; the assigns
        cmp #'X'
        bne @app
        lda XSIG+1
        cmp #'U'
        bne @app
        lda #FAS_GET
        ldx #<RN_AS
        ldy #>RN_AS
        xcall "f_assign"
        bcs @app
        inc rn_as
@app:   lda #RT_CLI_N           ; CLI.APP
        ldx #<(rt_cli+3)
        ldy #>(rt_cli+3)
        pha
        lda rn_home
        beq :+
        pla
        lda #RT_CLI_N+3
        ldx #<rt_cli
        ldy #>rt_cli
        jsr hm_name
        pha
:       pla
        jsr SETNAM
        lda #1
        ldx rn_drv
        ldy #0
        jsr SETLFS
        lda MSGFLG
        pha
        lda #0
        sta MSGFLG
        ldx #<RN_CLI
        ldy #>RN_CLI
        jsr LOAD
        stx ptr
        sty ptr+1
        pla
        sta MSGFLG
        bcs @no
        jsr READST
        and #$BF
        bne @no
        tay                     ; (two 0s: it ends even if cut)
        sta (ptr),y
        iny
        sta (ptr),y
        inc rn_cli
        rts
@no:    lda rn_drv              ; its error read: the light
        sta drive
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcs :+
        jsr read_status
        jsr cmd_close
:       rts

pg_run: ldx #3
        lda #<rt_h
        ldy #>rt_h
        jsr heading
        ldx #4                  ; FROM: DRIVE 10 //RUN64/
        lda #<rt_from
        ldy #>rt_from
        jsr label
        lda #<rt_drive
        ldy #>rt_drive
        jsr pr
        lda rn_drv
        jsr pdec8
        lda rn_home
        beq @st
        lda #' '
        jsr putch
        lda #'/'
        jsr putch
        lda #'/'
        jsr putch
        ldx #0
:       cpx HM_LEN
        beq @st
        lda HM_PATH,x
        jsr putch
        inx
        bne :-
@st:    ldx #5                  ; INSTALLED
        lda #<rt_state
        ldy #>rt_state
        jsr label
        ldx rn_home
        beq :+
        lda #COL_ON
        sta pcol
        lda #<rt_inst
        ldy #>rt_inst
        jsr pr
        jmp @rel
:       lda #<rt_disk
        ldy #>rt_disk
        jsr pr
@rel:   ldx #6
        lda #<rt_rel
        ldy #>rt_rel
        jsr label
        lda #<rt_relno
        ldy #>rt_relno
        jsr pr
        ldx #RN_AS1-1           ; the assigns
        lda #<rt_has
        ldy #>rt_has
        jsr heading
        ldx #RN_AS1
        ldy #1
        jsr at
        lda rn_as
        bne :+
        lda #<rt_noas
        ldy #>rt_noas
        jsr pr
        jmp @cm
:       ldx #RN_AS1
        stx rn_row
        ldx #AS_FIRST
        lda RN_AS,x
        bne @a
        lda #<rt_none
        ldy #>rt_none
        jsr pr
        jmp @cm
@a:     stx rn_x
        lda RN_AS,x
        beq @cm
        ldx rn_row
        cpx #RN_AS1+RN_ASN
        bcs @cm
        ldy #1
        jsr at
        jsr as_line
        inc rn_row
        ldx rn_x
        jmp @a
@cm:    ldx #RN_CM1-1           ; CLI's commands
        lda #<rt_hcm
        ldy #>rt_hcm
        jsr heading
        ldx #RN_CM1
        stx rn_row
        ldy #1
        jsr at
        lda rn_cli
        bne @cl
        lda #<rt_nocli
        ldy #>rt_nocli
        jmp pr
@cl:    lda #<RN_CLI
        sta ptr
        lda #>RN_CLI
        sta ptr+1
@l:     ldy #1
        lda (ptr),y
        beq @r
        ldy #4                  ; REMX and a letter: a command
        lda (ptr),y
        cmp #$8F
        bne @nx
        ldy #7
        lda (ptr),y
        cmp #'A'
        bcc @nx
        cmp #'Z'+1
        bcs @nx
@len:   lda (ptr),y             ; its length: does it fit?
        beq :+
        cmp #' '
        beq :+
        iny
        bne @len
:       tya
        sec
        sbc #7
        clc
        adc cx
        cmp #39
        bcc @fit
        inc rn_row
        ldx rn_row
        cpx #W_BOT+1
        bcs @r
        ldy #1
        jsr at
@fit:   ldy #7
:       lda (ptr),y
        beq :+
        cmp #' '
        beq :+
        jsr putch
        iny
        bne :-
:       inc cx                  ; (a space)
@nx:    ldy #4                  ; past its 0
:       lda (ptr),y
        beq :+
        iny
        bne :-
:       iny
        tya
        clc
        adc ptr
        sta ptr
        bcc @l
        inc ptr+1
        bne @l
@r:     rts

; as_line: the assign at rn_x (ASSIGN's line: NAME: or +, the drive, the
; path), cut at column 38; rn_x at the next
as_line:
        ldx rn_x
        lda RN_AS,x
        sta rn_f
        and #AS_LMAX
        clc
        adc rn_x
        sta rn_nx
        lda RN_AS+AS_DEV,x
        sta rn_d
        inx
        inx
        bit rn_f
        bvc @nm
        lda #'+'
        jsr putch
        jmp @dr
@nm:    lda RN_AS,x
        jsr putch
        lda RN_AS,x             ; (putch: A not kept)
        inx
        cmp #':'
        bne @nm
@dr:    ldy #7                  ; the drive, right-aligned
        sty cx
        bit rn_f
        bmi @pth
        lda rn_d
        cmp #AS_PROG
        bne :+
        lda ld_drive            ; (PROG: SYSINFO's own)
:       bcc :+
        cmp #AS_PROG+1
        bcc :+
        lda rn_drv
:       cmp #10
        bcs :+
        inc cx
:       jsr pdec8
        lda #':'
        jsr putch
@pth:   lda #10
        sta cx
:       cpx rn_nx
        bcs @e
        lda cx
        cmp #39
        bcs @e
        lda RN_AS,x
        jsr putch
        inx
        bne :-
@e:     lda rn_nx
        sta rn_x
        rts

        .segment "RODATA"
        .include "release.inc"
rt_cli:  .byte "//:CLI.APP"
RT_CLI_N = 7
rt_h:    .byte "WHERE RUN64 RUNS FROM", 0
rt_from: .byte "FROM", 0
rt_drive: .byte "DRIVE ", 0
rt_state: .byte "STATE", 0
rt_inst: .byte "INSTALLED", 0
rt_disk: .byte "NOT INSTALLED, FROM A DISK", 0
rt_rel:  .byte "RELEASE", 0
rt_relno: .byte RUN64_RELEASE, 0
rt_has:  .byte "ASSIGNS (ASSIGN IN CLI)", 0
rt_noas: .byte "NEED XDOS64 AND AN REU", 0
rt_none: .byte "NONE", 0
rt_hcm:  .byte "CLI'S COMMANDS (ALIAS IN CLI)", 0
rt_nocli: .byte "CLI'S OWN (NO CLI.APP)", 0

        .segment "BSS"
rn_home: .res 1                 ; 1: installed
rn_drv:  .res 1                 ; run64's drive
rn_as:   .res 1                 ; 1: the table read
rn_cli:  .res 1                 ; 1: CLI.APP read
rn_row:  .res 1
rn_x:    .res 1
rn_nx:   .res 1
rn_f:    .res 1
rn_d:    .res 1
        .segment "CODE"
