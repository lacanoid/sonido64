; ===========================================================================
; xdos64 - the core, for a start: puts the nucleus at $CF00 (docs/SYS.md,
; Resident and transient). A normal program: run it once (from BASIC or a
; shell), and it stays until the machine is switched off or something
; overwrites $CF00-$CFFF.
;
; The nucleus holds, for now, a copy of the shells' launcher
; (common/launcher.inc): the shells then run programs through it instead
; of the one in the tape buffer, which some programs overwrite.
;
;   $CF00  "XD"            the signature
;   $CF02  LAUNCH_VERSION  of the launcher in it
;   $CF03  JMP l_run       run a program (as the shells' sh_run)
;   $CF06  JMP l_hook      READY's hook
;   $CF09  the launcher
;
; And the Ultimate library (common/ult.inc, common/ultapi.inc), for the
; smaller Minibench builds (bench, mb64) and other programs:
;
;   $CC00  the exchange area: the answers, the status text, a name
;   $CDDA  xl_load: the nucleus's LOAD, through the program cache
;   $CDFE  "XU", then at $CE00 the stub: the KERNAL switched out (I/O
;          stays), the function XFN called under it, the KERNAL back
;   $E000  "XU", ULT_API, the functions' table, the library: in the RAM
;          under the KERNAL, which BASIC programs do not use; NMI and IRQ
;          there point at an RTI (they are off during a call anyway)
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "caps.inc"
        .include "resmem.inc"
        .include "driver.inc"

.define XDOS_VERSION "0.33"     ; (4 characters: kept at XD_VER)

; The REU's partitions (docs/XDOS.md, The REU): make XDOS_REU="..." sets
; the default, e.g. "XDOS 07 07,RAMDISK 00 03"; empty: XDOS is the REU's
; top two banks (0.24; the top bank with 128 KB). The command line
; XDOS64 REU:... sets them too.
        .include "xdosreu.inc"          ; (made by make: XDOS_REU)

; XDOS_EMBED = 1: the REU's part alone (the nucleus, the stub, the REU's
; code), as a binary run at $4000 that returns: CLI carries it and puts
; it when xdos64 is not there (make: build/xdosemb.bin, xdos/xdosemb.cfg).
; No Ultimate library, no sound driver: their calls answer carry set.
.ifndef XDOS_EMBED
XDOS_EMBED = 0
.endif

; The builds (docs/XDOS.md, Builds; the user, 2026-12-19), the letter at
; XD_BLD: XDOS64 (0), new firmware (3.15 on): drive U's old functions left
; out (ult.inc's ULT_OLDFW 0: opendir, cd, up, mount, nameat). XDOS64O
; (XDOS_OLD = 1, 'O'), old firmware: the library whole. XDOS64S
; (XDOS_SMALL = 1, 'S'), a plain C64: no Ultimate library (detect answers
; none), no turbo guard, effects, file library or crash record. A function
; a build leaves out keeps its slot and answers carry set (ult_nox).
.ifndef XDOS_OLD
XDOS_OLD = 0
.endif
.ifndef XDOS_SMALL
XDOS_SMALL = 0
.endif
.if XDOS_OLD
XD_LETTER = 'O'
.define XD_NAME "XDOS64O"
.elseif XDOS_SMALL
XD_LETTER = 'S'
.define XD_NAME "XDOS64S"
.else
XD_LETTER = 0
.define XD_NAME "XDOS64"
.endif
ULT_OLDFW = XDOS_OLD
XD_ULT    = (XDOS_SMALL | XDOS_EMBED) = 0     ; the Ultimate library, the turbo
XD_FLOAD  = XD_ULT & (1 - XDOS_OLD)           ; LOAD past the bus (docs/FASTDISK.md)
XD_FULL   = (XDOS_SMALL | XDOS_EMBED) = 0     ; effects, files, crash record

; DEV_NMI: make DEV=1 only (build/devset.inc; docs/XDOS.md, The crash
; dump): RESTORE takes the crash dump with the registers. NMINV points at
; a trampoline of 5 bytes in the nucleus (DN_TR, after the capabilities),
; which switches the KERNAL out and BRKs to dn_brk in the library
        .include "devset.inc"
.if .xmatch(DEVBUILD, "1")
DEV_NMI = XD_FULL               ; (not CLI's, not XDOS64S)
.else
DEV_NMI = 0
.endif
; SU_ON: CTRL + RESTORE suspends the program to the REU (docs/SUSPEND.md),
; through the same trampoline and dn_brk, in XDOS64 and XDOS64O; the code
; in SULIB, kept in the REU (RX_SU) and run in the window as RXLIB is.
; XDOS64S: not (its 22 blocks are full); XDOS64O's DEV build: not (its
; library would reach the window: the dump alone, as before)
SU_ON = XD_FULL & (1 - (XDOS_OLD & DEV_NMI))
DN_ON = SU_ON | DEV_NMI        ; the trampoline, dn_brk
; AS_ON: the assigns (API 15; docs/FILEAPI.md, Names and assigns): f_open
; and f_dir names through the table in the REU (RX_AS), f_assign; the code
; in RXLIB (as_fo, as_ask), the library only its entries. Not XDOS64S (no
; file library: the program's stub answers FE_AS)
AS_ON = XD_FULL

        .segment "ZEROPAGE"
ptr:    .res 2
dst:    .res 2
cnt:    .res 2
IN_NUCLEUS = 1                  ; (launcher.inc: assembled for $CF09)
.if !XDOS_EMBED                 ; (0.28: no shell's part, never called;
LAUNCH_ONLY = 1                 ;  CLI's xdosemb.bin kept as it was)
.endif
SHELL_ID = 'X'                  ; (launcher.inc wants these; xdos64 is
.define SHELL_FILE ""           ;  not a shell)

        .if !XDOS_EMBED
        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIODAXTH #TCNHR"
        .endif

        .segment "CODE"

        .if DN_ON
; RESTORE's trampoline (SU_ON; DEV_NMI's dump too), put at DN_TR: the CPU port rotated twice
; (from $37 or $36: $x5, the KERNAL out, the I/O in; dn_nmi undoes it),
; then BRK through the RAM's $FFFE to dn_brk (its return address DN_PC)
DN_TR  = CAP_TYPE + 1           ; $CFFB-$CFFF: the nucleus's last 5 bytes
DN_N   = 5
DN_PC  = DN_TR + 6              ; ($D001: no code runs there)
        .assert DN_TR + DN_N = MEM_NUCLEUS_END + 1, error, "DN_TR: the nucleus's end"

; dn_put SRC: the trampoline from SRC to DN_TR, $FFFE (the RAM's) to
; dn_brk, and NMINV to the trampoline when it is the KERNAL's (not a
; program's or SCREEN's: they chain to it). A, X
.macro dn_put src
        .local l, n
        ldx #DN_N-1
l:      lda src,x
        sta DN_TR,x
        dex
        bpl l
        lda #<dn_brk
        sta $FFFE
        lda #>dn_brk
        sta $FFFF
        lda NMINV
        cmp #<NMI_KERNAL
        bne n
        lda NMINV+1
        cmp #>NMI_KERNAL
        bne n
        lda #<DN_TR
        sta NMINV
        lda #>DN_TR
        sta NMINV+1
n:
.endmacro
        .endif

start:
        .if !XDOS_EMBED
        lda R6510               ; the ROMs, if PATCH64's were on: this RAM
        ora #$07                ;  is ours too (docs/PATCH64.md)
        sta R6510
        .endif
        .if XDOS_EMBED
        jsr det_reu             ; CLI's: only for an REU; without one
        bcc :+                  ;  nothing is put (the shells' launcher
        rts                     ;  runs from the tape buffer)
:
        .endif
        lda N_SIG               ; there already? (said; put again anyway:
        cmp #'X'                ; a program may have overwritten the rest)
        bne @put
        lda N_SIG+1
        cmp #'D'
        bne @put
        lda N_VER
        cmp #LAUNCH_VERSION
        bne @put
        lda #1
        sta was
@put:   sei
        .if XD_ULT
        jsr tg_out              ; (the guard's page is put again)
        .endif
        ldx #0                  ; the nucleus to $CF00
:       lda __NUCHEAD_LOAD__,x
        sta NUC,x
        inx
        cpx #<NUC_SIZE
        bne :-
        lda #<__XSTUB_LOAD__    ; the stub to $CDFE
        ldx #>__XSTUB_LOAD__
        ldy #<__XSTUB_RUN__
        sty dst
        ldy #>__XSTUB_RUN__
        sty dst+1
        ldy #<__XSTUB_SIZE__
        sty cnt
        ldy #>__XSTUB_SIZE__
        sty cnt+1
        jsr copy
        lda #<__XLOAD_LOAD__    ; xl_load before it
        ldx #>__XLOAD_LOAD__
        ldy #<__XLOAD_RUN__
        sty dst
        ldy #>__XLOAD_RUN__
        sty dst+1
        ldy #<__XLOAD_SIZE__
        sty cnt
        ldy #>__XLOAD_SIZE__
        sty cnt+1
        jsr copy
        ldx #DRV_BUSY-DRV_CORE  ; the built-in driver's header to $CC00,
:       lda __DRVHDR_LOAD__,x   ;  the drivers' map and busy bits
        sta DRV_CORE,x
        dex
        bpl :-
        .if XDOS_EMBED
        lda #0                  ; no library: the stub finds none there
        sta ULT_LIB
        .else
        lda #<__ULTLIB_LOAD__   ; the library to $E000 (writes there go to
        ldx #>__ULTLIB_LOAD__   ; the RAM under the KERNAL)
        ldy #<__ULTLIB_RUN__
        sty dst
        ldy #>__ULTLIB_RUN__
        sty dst+1
        ldy #<__ULTLIB_SIZE__
        sty cnt
        ldy #>__ULTLIB_SIZE__
        sty cnt+1
        jsr copy
        .endif
        lda #<__RXLIB_LOAD__    ; the REU's code to its window, for
        ldx #>__RXLIB_LOAD__    ; rx_mount (which keeps it in the REU)
        ldy #<__RXLIB_RUN__
        sty dst
        ldy #>__RXLIB_RUN__
        sty dst+1
        ldy #<__RXLIB_SIZE__
        sty cnt
        ldy #>__RXLIB_SIZE__
        sty cnt+1
        jsr copy
        lda #<ult_rti           ; NMI and IRQ under the KERNAL: an RTI
        sta $FFFA
        sta $FFFE
        lda #>ult_rti
        sta $FFFB
        sta $FFFF
        .if DN_ON
        dn_put dn_tr0           ; RESTORE's trampoline, IRQ/BRK to dn_brk
        .endif
        lda #0
        sta uci_kind
        sta rxc_ok              ; (no REU code until rx_mount keeps it)
        .if !XDOS_EMBED
        lda PALNTS              ; the sound driver: NTSC pitch and speed
        eor #1
        and #1
        sta ntsc
        .endif
        cli
        jsr caps                ; the capabilities: the machine's
        .if XD_ULT
        jsr tb_find             ; the turbo: the file calls at 1 MHz
        lda #0                  ;  where the speed switches (a U64, its
        rol a                   ;  turbo registers on)
        sta tg_ok
        lda R6510
        pha
        sei
        lda #$35
        sta R6510
        jsr tb_in
        pla
        sta R6510
        cli
        .endif
        ldx #3                  ; the version, for INFO and others
:       lda xd_vtxt,x
        sta XD_VER,x
        dex
        bpl :-
        .if !XDOS_EMBED         ; (CLI's: as it was, CLI unchanged)
        lda #XD_LETTER          ; and the build's letter (0.28)
        sta XD_BLD
        .endif
        ldx #<txt_put
        ldy #>txt_put
        lda was
        beq @say
        ldx #<txt_there
        ldy #>txt_there
@say:   jsr say
        jsr reu                 ; the REU's partitions
        .if XD_FULL             ; (CLI's: no library, so no driver is
        jsr drv_back            ;  called: its slots stay empty; XDOS64S:
                                ;  none kept, DRV_MAP says no slot is used)
        .endif
        .if AS_ON && (XDOS_EMBED = 0)
        jsr as_file             ; the assigns kept in the file ASSIGNS
        .endif
        .if XD_FULL
        jsr cr_boot             ; a start that did not come back?
        .endif
@r:     rts
        .if AS_ON && (XDOS_EMBED = 0)
; as_file: the assigns saved (ASSIGN /S, PREFS; common/asgedit.inc) after
; those in the table: the names it has not (the table is kept through a
; reset, and when another run64 is started, a floppy's and then the
; installed one: what is there stays as it is, 0.86). The file: ASSIGNS, a
; PRG, in home's SYSTEM or, with no home, beside the shell; not there: nothing
AF_TAB  = $5700                 ; (free now: above the BSS, XD_HIGH's)
AF_FILE = $5800
as_file:
        lda #FAS_GET
        ldx #<AF_TAB
        ldy #>AF_TAB
        jsr af_ask
        bcs @no                  ; (no REU)
        ldx #AS_FIRST           ; the table's end
:       jsr @len
        bne :-
        stx af_x
        lda k_shdev
        ldy HM_MARK
        cpy #HM_SET
        bne :+
        lda HM_DRV
:       cmp #8
        bcc @no
        cmp #31
        bcs @no
        sta af_drv
        bne @go                 ; (always)
@no:    rts
@go:        lda #af_n_e-af_n
        ldx #<af_n
        ldy #>af_n
        jsr hm_name
        jsr SETNAM
        lda #1
        ldx af_drv
        ldy #0
        sty AF_FILE
        jsr SETLFS
        lda MSGFLG              ; no SEARCHING, LOADING
        pha
        lda #0
        sta MSGFLG
        ldx #<AF_FILE
        ldy #>AF_FILE
        jsr LOAD
        pla
        sta MSGFLG
        bcs @st
        ldy #0
        ldx af_x                ; the entries after the table's
@e:     lda AF_FILE,y
        beq @put
        sta af_l
        and #AS_LMAX
        cmp #AS_TXT+1
        bcc @st                 ; (not our file)
        sta cnt
        bit af_l                ; (one more place: with its name, or not)
        bvs :+
        jsr af_has
:       lda af_sk
        beq :+
        tya                     ; the table has the name: left out
        clc
        adc cnt
        tay
        bcc @e
        bcs @put
:       txa
        clc
        adc cnt
        cmp #AS_END
        bcs @put                ; (what fits)
:       lda AF_FILE,y
        sta AF_TAB,x
        inx
        iny
        dec cnt
        bne :-
        beq @e
@put:   lda #0
        sta AF_TAB,x
        lda #FAS_PUT
        ldx #<AF_TAB
        ldy #>AF_TAB
        jsr af_ask
@st:    lda #0                  ; the drive's answer read: its LED off
        jsr SETNAM
        lda #15
        ldx af_drv
        tay
        jsr SETLFS
        jsr OPEN
        bcs @c
        ldx #15
        jsr CHKIN
        bcs @c
:       jsr CHRIN
        cmp #13
        beq @c
        jsr READST
        beq :-
@c:     jsr CLRCHN
        lda #15
        jmp CLOSE
@len:   lda AF_TAB,x
        and #AS_LMAX
        beq @r
        stx cnt
        clc
        adc cnt
        tax                     ; (Z clear)
@r:     rts
; af_has: af_sk not 0 when the table has the name of the file's entry at Y
; already (X, Y kept)
af_has: stx af_xs
        sty af_y
        ldx #AS_FIRST
@t:     lda AF_TAB,x
        beq @n
        cpx af_x                ; (its own end: what was put after is the
        bcs @n                  ;  file's)
        stx af_t
        asl a                   ; (AS_F_MORE to bit 7: no name in it)
        bmi @nx
        ldy af_y
:       lda AF_TAB+AS_TXT,x
        cmp AF_FILE+AS_TXT,y
        bne @nx
        inx
        iny
        cmp #':'
        bne :-
        lda #1
        bne @s
@nx:    ldx af_t
        lda AF_TAB,x
        and #AS_LMAX
        clc
        adc af_t
        tax
        bcc @t
@n:     lda #0
@s:     sta af_sk
        ldx af_xs
        ldy af_y
        rts
af_ask: pha
        lda #uf_f_assign
        sta XFN
        pla
        jmp XSTUB
af_n:   .byte "//:ASSIGNS"
af_n_e:
af_drv: .byte 0
af_x:   .byte 0                 ; the table's end, as it was
af_xs:  .byte 0
af_y:   .byte 0
af_t:   .byte 0
af_l:   .byte 0
af_sk:  .byte 0
        .endif

        .if DN_ON
dn_tr0: ror R6510
        ror R6510
        brk
        .assert * - dn_tr0 = DN_N, error, "dn_tr0"
        .endif

        .if XD_ULT
; tg_out: the vectors that go through the guard (xdos64 run again: its
; page is about to be put again) back to the routines kept in its entries
tg_out: ldx #0
        ldy #0
@l:     lda tg_vo-__ULTLIB_RUN__+__ULTLIB_LOAD__,y
        sty px
        tay
        lda IOPEN+1,y
        cmp #>tg_e
        bne @n
        txa
        clc
        adc #<tg_e
        cpx #0
        bne :+
        lda #<fl_e
:       cmp IOPEN,y
        bne @n
        lda tg_e+3,x
        sta IOPEN,y
        lda tg_e+4,x
        sta IOPEN+1,y
@n:     txa
        clc
        adc #TG_L
        tax
        ldy px
        iny
        cpy #TG_N
        bne @l
        rts
        .include "turbo.inc"    ; (tb_find)
        .endif

        .if XD_FULL
        .segment "BSS"
cr_rec: .res 79                 ; (cr_boot: CR_N, asserted below)
        .segment "CODE"
; cr_boot: the crash record (docs/XDOS.md, The crash record) at the core's
; start, at every boot by RUN64: a program still running there did not
; come back (a crash, a reset): logged, and said here (only here since
; Bench 0.82; INFO /C lists them).
; Not xdos64 itself, run through the nucleus's launcher (its record says
; running: it is this start)
cr_boot:
        lda #CRA_REC
        ldx #<cr_rec
        ldy #>cr_rec
        jsr cr_call
        bcs @r
        lda a:cr_rec+CR_STATE
        cmp #CRS_RUN
        bne @r
        ldx a:cr_rec+CR_NLEN      ; the name ends in XDOS64?
        lda a:cr_rec+CR_NAME-1,x  ; (or XDOS64O, XDOS64S: a build's
        cmp #'A'                  ;  letter after it, 0.28)
        bcc :+
        dex
:       ldy #5
:       dex
        bmi @look
        lda a:cr_rec+CR_NAME,x
        cmp txt_x64,y
        bne @look
        dey
        bpl :-
        rts
@look:  lda #CRA_LOOK
        ldx #<cr_rec
        ldy #>cr_rec
        jsr cr_call
        bcs @r
        ldx #<txt_lost          ; LAST RUN: NAME DID NOT RETURN
        ldy #>txt_lost
        jsr say
        ldx #0
:       cpx a:cr_rec+CR_NLEN
        beq :+
        lda a:cr_rec+CR_NAME,x
        jsr CHROUT
        inx
        bne :-
:       ldx #<txt_dnr
        ldy #>txt_dnr
        jmp say
@r:     rts
cr_call:
        pha
        lda #uf_cr_ask
        sta XFN
        pla
        jmp XSTUB
txt_x64:  .byte "XDOS64"
txt_lost: .byte "LAST RUN: ", 0
txt_dnr:  .byte " DID NOT RETURN", $0D, 0
        .endif

        .if XD_FULL
; drv_back: the drivers kept in the REU (the blocks DRIVER0-DRIVER3, each
; its slot's page: docs/XDOS.md, Device drivers) back into their slots,
; DRV_MAP's bits set for them. Then drives 8-11's nybbles in KEEP (with
; its "P"): a slot (bit 3) stays only when its driver came back, else 0
; (not known: never a stale slot called); a kind becomes the slot of a
; disk driver that came back for that kind
drv_back:
        ldx #5
:       lda txt_drv,x
        sta rx_name,x
        dex
        bpl :-
        lda #7
        sta rx_nlen
        ldy #DRV_N-1
@g:     sty pe
        lda rxc_ok              ; (no REU, or its code not there: none)
        beq @k
        tya
        ora #'0'
        sta rx_name+6
        lda #uf_rx_get
        sta XFN
        jsr XSTUB
        ldy pe
        bcs @gn
        jsr bitof
        ora DRV_MAP
        sta DRV_MAP
@gn:    dey
        bpl @g
@k:     lda KEEP_MARK
        cmp #'P'
        beq :+
        rts
:       ldx #3                  ; drives 11 ... 8
@v:     stx px
        txa
        lsr a                   ; (carry: the byte's high nybble)
        tax
        lda KEEP_DRIVES,x
        bcc :+
        lsr a
        lsr a
        lsr a
        lsr a
:       and #$0F
        sta pv
        beq @n
        cmp #KK_SLOT
        bcc @kind
        and #7                  ; a slot: its driver there?
        tay
        cpy #DRV_N
        bcs @z
        jsr bitof
        and DRV_MAP
        bne @n
@z:     lda #0
        sta pv
        beq @p
@kind:  ldy #DRV_N-1            ; a kind: a disk driver for it back?
@s:     jsr bitof
        and DRV_MAP
        beq @sn
        tya
        clc
        adc #>DRIVER0
        sta ptr+1
        lda #0
        sta ptr
        sty pd
        ldy #DV_KIND
        lda (ptr),y             ; (class 0, this kind: the same byte)
        ldy pd
        cmp pv
        bne @sn
        tya
        ora #KK_SLOT
        sta pv
        bne @p
@sn:    dey
        bpl @s
        bmi @n
@p:     lda px                  ; pv into drive px's nybble
        lsr a
        tax
        lda pv
        bcc @lo
        asl a
        asl a
        asl a
        asl a
        sta pd
        lda KEEP_DRIVES,x
        and #$0F
        jmp @st
@lo:    sta pd
        lda KEEP_DRIVES,x
        and #$F0
@st:    ora pd
        sta KEEP_DRIVES,x
@n:     ldx px
        dex
        bmi :+
        jmp @v
:       rts

; bitof: A = 1 << Y (Y kept)
bitof:  tya
        tax
        lda #1
:       dex
        bmi :+
        asl a
        bne :-
:       rts
        .endif

; reu: the partition table: from the command line (REU:...), else the
; build's default (XDOS_REU), else XDOS = the top two banks; to rx_mount,
; which keeps the one in the EBR unless the command line gave one. Then
; the REU's size and the table in use, as they would be typed.
reu:    lda CAP_MACH
        and #CM_REU
        bne :+
        rts
:       lda #0
        sta force
        .if XD_FULL             ; (CLI's, XDOS64S: no REU: argument)
        lda BUF                 ; typed RUN: no command line
        bmi @def
        ldx COUNT               ; (at the space before the arguments)
        dex
:       inx
        lda BUF,x
        cmp #' '
        beq :-
        ldy #0
:       lda BUF,x
        cmp txt_rarg,y
        bne @def
        inx
        iny
        cpy #4
        bne :-
        txa                     ; "REU:" there: the rest is the table
        clc
        adc #<BUF
        sta ptr
        lda #>BUF
        adc #0
        sta ptr+1
        jsr parse
        bcs @bad
        inc force
        bne @mount
@bad:   ldx #<txt_bad
        ldy #>txt_bad
        jsr say
        .endif
@def:
.if XDOS_EMBED && .strlen(XDOS_REU) > 0
        jsr p_clear             ; (CLI's: the build made the table)
        ldx #reu_tab_n-1
:       lda reu_tab,x
        sta rx_tab,x
        dex
        bpl :-
        ldx #reu_tab_n-16
@rt:    lda rx_tab+15,x         ; the last bank: $FF the REU's; inside it
        cmp #$FF
        bne :+
        lda CAP_REU
        sta rx_tab+15,x
:       cmp CAP_REU
        bcc :+
        bne @none
        lda rx_tab+14,x         ; up to its end: not the EBR's page
        cmp #$FF
        bne :+
        dec rx_tab+14,x
:       txa
        sec
        sbc #16
        tax
        bcs @rt
        bcc @mount
@none:  rts                     ; (a smaller REU: no partitions)
.elseif .strlen(XDOS_REU) > 0
        lda #<reu_def
        sta ptr
        lda #>reu_def
        sta ptr+1
        jsr parse
        bcc @mount
        ldx #<txt_bad
        ldy #>txt_bad
        jsr say
.endif
.if !(XDOS_EMBED && .strlen(XDOS_REU) > 0)
        jsr p_clear             ; XDOS: the top two banks (0.24; the top
        ldx #3                  ;  bank alone with 128 KB): room for the
:       lda txt_xdos,x          ;  swap's frame (READ's EDIT) above the
        sta rx_tab,x            ;  cache, FX and Bench's copy
        dex
        bpl :-
        lda CAP_REU
        sta rx_tab+15
        cmp #3
        bcc :+
        sbc #1
:       sta rx_tab+13
        lda #0
        sta rx_tab+12
        lda #$FE                ; (its last page: the EBR)
        sta rx_tab+14
        .if SU_ON
        lda CAP_REU             ; SUSPEND (0.28, docs/SUSPEND.md): banks 2
        cmp #3                  ;  up to XDOS's (256 KB: 0-1; 128 KB:
        bcc @mount              ;  none), a frame a bank after its first
        ldx #6
:       lda txt_susp,x
        sta rx_tab+16,x
        dex
        bpl :-
        lda CAP_REU
        sbc #2                  ; (C set)
        sta rx_tab+16+15
        lda #$FF
        sta rx_tab+16+14
        ldx #0
        stx rx_tab+16+12
        cmp #4
        bcc :+
        ldx #2
:       stx rx_tab+16+13
        .endif
.endif
@mount: sei                     ; rx_mount, here: not through the stub
        lda R6510               ; (the code is not in the REU yet:
        pha                     ; rx_mount puts it there)
        lda #$35
        sta R6510
        lda force
        jsr rx_mount
        sta was
        pla
        sta R6510
        cli
        ldx #<txt_reu
        ldy #>txt_reu
        jsr say
        lda CAP_REU
        jsr kb
        ldx #<txt_kept
        ldy #>txt_kept
        lda was
        cmp #1
        beq :+
        ldx #<txt_new
        ldy #>txt_new
        cmp #0
        beq :+
        ldx #<txt_noxd
        ldy #>txt_noxd
:       jsr say
        ldx #0                  ; the partitions: NAME BBPP00 BBPPFF
@pl:    lda rx_tab,x
        beq @pn
        stx px
        lda #' '
        jsr CHROUT
        ldy #12
:       lda rx_tab,x
        beq :+
        jsr CHROUT
        inx
        dey
        bne :-
:       lda #' '
        jsr CHROUT
        ldx px
        lda rx_tab+13,x
        jsr hex2
        lda rx_tab+12,x
        jsr hex2
        lda #0
        jsr hex2
        lda #' '
        jsr CHROUT
        lda rx_tab+15,x
        jsr hex2
        lda rx_tab+14,x
        jsr hex2
        lda #$FF
        jsr hex2
        lda #$0D
        jsr CHROUT
@pn:    txa
        and #$F0
        clc
        adc #16
        tax
        cpx #64
        bne @pl
        rts

; the parser: for the command line's REU:, and a build's XDOS_REU
XD_PARSE = XD_FULL || (.strlen(XDOS_REU) > 0 && XDOS_EMBED = 0)
        .if XD_PARSE
; parse: the partitions at ptr ("NAME FIRST [LAST],...", hex as Supermon
; writes it, without $: 2 digits a bank, 4 a bank and a page, 6 a full
; address; a first ends in 00, a last in FF; no last: to the REU's end)
; into rx_tab; carry set: wrong (or a range outside the REU, or two that
; overlap). A range up to the REU's end leaves the last page to the EBR.
parse:  jsr p_clear
        lda #0
        sta px
        ldy #0
@part:  jsr p_sp
        lda px                  ; at most 4
        cmp #64
        bcs @bad
        tax
        clc
        adc #12
        sta pe
@nm:    lda (ptr),y             ; the name, up to 12
        beq @bad
        cmp #' '
        beq @nme
        cpx pe
        bcs @bad
        sta rx_tab,x
        inx
        iny
        bne @nm
@nme:   cpx px
        beq @bad
        jsr p_sp
        jsr p_hex               ; the first
        bcs @bad
        lda pv
        bne @bad                ; (6 digits: xx xx 00)
        ldx px
        lda pv+1
        sta rx_tab+12,x
        lda pv+2
        sta rx_tab+13,x
        jsr p_sp
        lda (ptr),y
        beq @top
        cmp #','
        beq @top
        jsr p_hex               ; the last
        bcs @bad
        lda pd
        cmp #6
        beq :++
        cmp #4
        beq :+
        lda #$FF                ; a bank: to its end
        sta pv+1
:       lda #$FF                ; a page: to its end
        sta pv
:       lda pv
        cmp #$FF
        bne @bad
        ldx px
        lda pv+1
        sta rx_tab+14,x
        lda pv+2
        sta rx_tab+15,x
        jmp @chk
@bad:   sec
        rts
@top:   ldx px                  ; to the REU's end
        lda #$FF
        sta rx_tab+14,x
        lda CAP_REU
        sta rx_tab+15,x
@chk:   lda rx_tab+15,x         ; inside the REU
        cmp CAP_REU
        beq :+
        bcs @bad
        bcc @ord
:       lda rx_tab+14,x         ; up to its end: not the EBR's page
        cmp #$FF
        bne @ord
        lda #$FE
        sta rx_tab+14,x
@ord:   lda rx_tab+15,x         ; first <= last
        cmp rx_tab+13,x
        bcc @bad
        bne :+
        lda rx_tab+14,x
        cmp rx_tab+12,x
        bcc @bad
:       lda px
        clc
        adc #16
        sta px
        jsr p_sp
        lda (ptr),y
        beq @over
        cmp #','
        bne @bad
        iny
        jmp @part
@over:  ldx #0                  ; no two overlap
@oi:    txa
        clc
        adc #16
        tay
@oj:    cpy px
        bcs @onx
        lda rx_tab+15,x         ; X's last < Y's first?
        cmp rx_tab+13,y
        bcc @ok
        bne :+
        lda rx_tab+14,x
        cmp rx_tab+12,y
        bcc @ok
:       lda rx_tab+15,y         ; Y's last < X's first?
        cmp rx_tab+13,x
        bcc @ok
        bne @bad2
        lda rx_tab+14,y
        cmp rx_tab+12,x
        bcs @bad2
@ok:    tya
        clc
        adc #16
        tay
        bne @oj
@onx:   txa
        clc
        adc #16
        tax
        cpx px
        bcc @oi
        clc
        rts
@bad2:  sec
        rts

; p_hex: hex digits at (ptr),y: 2, 4 or 6 into pv (low first, the missing
; low bytes 0), pd the digits; carry set: not 2, 4 or 6
p_hex:  lda #0
        sta pv
        sta pv+1
        sta pv+2
        sta pd
@d:     lda (ptr),y
        cmp #'0'
        bcc @end
        cmp #'9'+1
        bcc @dig
        cmp #'A'
        bcc @end
        cmp #'F'+1
        bcs @end
        sbc #'A'-11             ; (carry clear: -1 more)
@dig:   and #$0F
        ldx #4
:       asl pv
        rol pv+1
        rol pv+2
        dex
        bne :-
        ora pv
        sta pv
        iny
        inc pd
        lda pd
        cmp #7
        bcs @no
        bne @d
@end:   lda pd                  ; 2: a bank, 4: a bank and a page
        cmp #6
        beq @ok
        cmp #4
        beq @four
        cmp #2
        bne @no
        lda pv
        sta pv+2
        lda #0
        sta pv+1
        sta pv
        clc
        rts
@four:  lda pv+1
        sta pv+2
        lda pv
        sta pv+1
        lda #0
        sta pv
@ok:    clc
        rts
@no:    sec
        rts

; p_sp: past spaces
p_sp:   lda (ptr),y
        cmp #' '
        bne :+
        iny
        bne p_sp
:       rts

        .endif                  ; (XD_PARSE)

; p_clear: rx_tab empty
p_clear:
        lda #0
        ldx #63
:       sta rx_tab,x
        dex
        bpl :-
        rts

; hex2: A in two hex digits (keeps X)
hex2:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @n
        pla
        and #$0F
@n:     ora #'0'
        cmp #'9'+1
        bcc :+
        adc #6
:       jmp CHROUT

; kb: print (A + 1) * 64: the KB in banks 0-A
kb:     clc
        adc #1
        sta cnt
        lda #0
        rol a
        sta cnt+1
        ldy #6
:       asl cnt
        rol cnt+1
        dey
        bne :-
        lda cnt+1
        ldx cnt
        jmp LINPRT

; say: the text at X/Y (0 at its end)
say:    stx ptr
        sty ptr+1
        ldy #0
:       lda (ptr),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       rts

; caps: the capability bytes in the nucleus's page: the machine's quick
; tests (detect.inc; this part of xdos64 is not kept), an Ultimate by the
; library's detect
caps:   jsr det_mach
        sta CAP_MACH
        lda det_rlast
        sta CAP_REU
        lda #0
        sta CAP_ULT
        ldx #30-8
:       sta CAP_DRV+8,x
        dex
        bpl :-
        lda #uf_detect          ; an Ultimate's command interface?
        sta XFN                 ; (through the stub: ultapi.inc is
        jsr XSTUB               ;  further down)
        bcs :+
        cmp #MK_C64             ; (A: the kind; MK_C64 none)
        beq :+
        lda CAP_MACH
        ora #CM_ULT
        sta CAP_MACH
:
        .if XDOS_EMBED
        lda #CK_MACH
        .else
        ldx uci_kind            ; what the machine is (machine.inc)
        jsr det_type
        sta CAP_TYPE
        lda CAP_MACH            ; CM_C128 from det_type: $D030 is not $FF
        and #<~CM_C128          ; on a U64 with the TurboEnable bit or a
        sta CAP_MACH            ; MEGA65 either
        tya
        ora CAP_MACH
        sta CAP_MACH
        lda #CK_MACH | CK_TYPE
        .endif
        ora #CK_MEM
        sta CAP_KNOWN

; what is resident (RES_MEM): the core's own, and what was there before it:
; SCREEN (its page's "SC"), CEDIT (IMAIN in EDITOR)
        ldx #RM_KEEP | RM_CORE | RM_NUC | RM_KERNAL
        lda DRIVER0+5
        cmp #'S'
        bne @ce
        lda DRIVER0+6
        cmp #'C'
        bne @ce
        inx                     ; (RM_EDITOR)
        lda DRIVER0+5+21        ; (SC_PART, screen.inc)
        cmp #1                  ;  the bitmap's: under the I/O too
        bne @set
        ldx #RM_KEEP | RM_CORE | RM_NUC | RM_KERNAL | RM_EDITOR | RM_IO
        bne @set
@ce:    lda IMAIN+1
        cmp #>MEM_EDITOR
        bcc @set
        cmp #>MEM_DRIVERS
        bcs @set
        inx
@set:   stx RES_MEM
        rts
        .assert RM_EDITOR = 1, error, "RM_EDITOR: bit 0"

det_p = dst                     ; (detect.inc: the copying is done)
        .include "detect.inc"
        .if !XDOS_EMBED
        .include "machine.inc"
        .endif

; copy: cnt bytes from A/X to dst
copy:   sta ptr
        stx ptr+1
        ldy #0
@b:     lda cnt
        ora cnt+1
        beq @r
        lda (ptr),y
        sta (dst),y
        inc ptr
        bne :+
        inc ptr+1
:       inc dst
        bne :+
        inc dst+1
:       lda cnt
        bne :+
        dec cnt+1
:       dec cnt
        jmp @b
@r:     rts

        .if XDOS_EMBED
txt_put:   .byte "XDOS64 V", XDOS_VERSION, " (CLI'S): THE NUCLEUS", $0D
           .byte "AT $CF00, THE REU'S PART ONLY", $0D, 0
        .elseif XDOS_SMALL
txt_put:   .byte XD_NAME, " V", XDOS_VERSION, ": THE NUCLEUS AT $CF00,", $0D
           .byte "SOUND AT $E000", $0D, 0
        .else
txt_put:   .byte XD_NAME, " V", XDOS_VERSION, ": THE NUCLEUS AT $CF00,", $0D
           .byte "THE ULTIMATE LIBRARY AND SOUND AT $E000", $0D, 0
        .endif
txt_there: .byte XD_NAME, " V", XDOS_VERSION, ": THERE (PUT AGAIN)", $0D, 0
xd_vtxt:   .byte XDOS_VERSION        ; (XD_VER)
        .assert .strlen(XDOS_VERSION) = 4, error, "XDOS_VERSION: 4 characters"
txt_reu:   .byte "REU: ", 0
txt_kept:  .byte " KB, THE EBR KEPT:", $0D, 0
txt_new:   .byte " KB, A NEW EBR:", $0D, 0
txt_noxd:  .byte " KB, NO XDOS PARTITION:", $0D, 0
        .if XD_PARSE
txt_bad:   .byte "REU: BAD RANGE", $0D, 0
        .endif
        .if XD_FULL
txt_rarg:  .byte "REU:"
        .endif
txt_xdos:  .byte "XDOS"
        .if XD_FULL
        .if SU_ON
txt_susp:  .byte "SUSPEND"
        .endif
txt_drv:   .byte "DRIVER"
        .endif
.if XDOS_EMBED && .strlen(XDOS_REU) > 0
reu_tab:   .include "xdosreutab.inc"
reu_tab_n = * - reu_tab
.elseif .strlen(XDOS_REU) > 0
reu_def:   .byte XDOS_REU, 0
.endif
was:       .byte 0
force:     .byte 0
px:        .byte 0
pe:        .byte 0
pd:        .byte 0
pv:        .res 3

; The built-in driver's header ("DRIVER4", the exchange page's start:
; docs/XDOS.md, Device drivers): any drive, through the KERNAL's serial
; bus; its one function so far, DF_CHG, is the library's dv_chg
        .segment "DRVHDR"
        .if !XD_FULL
        drv_header DC_DISK, 0, 0        ; (no library, XDOS64S: not there)
        .else
        drv_header DC_DISK, 0, uf_dv_chg
        .endif
        .assert * - __DRVHDR_RUN__ = DRV_MAP - DRV_CORE, error, "DRV_MAP's place"
        .byte DRV_OS | DRV_BUILTIN      ; DRV_MAP: no drivers loaded
        .byte DRV_OS                    ; DRV_BUSY: the OS's pages

        .segment "NUCHEAD"
        .byte "XD", LAUNCH_VERSION
        jmp l_run
        jmp l_hook

        .include "launcher.inc"

; ---------------------------------------------------------------------------
; The Ultimate library and its stub

ULT_XDOS = 1
uci_ptr = $FB                   ; (the stub keeps $FB-$FC as they were)
        .include "ultapi.inc"
        .if AS_ON && (XDOS_EMBED = 0)
HM_NAMES = 1                    ; (as_file's: the file ASSIGNS)
HM_OKCODE = 1
HM_NAMECODE = 1
HM_DEV  = af_drv
HM_BUF  = $5600
        .else
HM_NOCODE = 1
        .endif
        .include "home.inc"     ; (HOME's names)
xs_a  = XCHG+15
xs_x  = XCHG+16
xs_01 = XCHG+17
xs_i  = XCHG+18
xs_zp = XCHG+19                 ; 2 bytes
        .assert xs_zp+2 <= uci_st, error, "the exchange area: the stub's bytes"
        .assert ult_cbuf+3+UCI_BUF+1 <= fxp_eff, error, "the exchange area: ult_cbuf"
        .assert fxp_bright < rx_name, error, "the exchange area: the effects"
        .assert xs_y < XLOAD, error, "the exchange area: rx_..."

        .segment "XSTUB"
        .byte "XU"
; xstub (XSTUB): the library's function XFN, with A X Y; carry and A back
xstub:  php
        sei
        sta xs_a
        pla
        and #$04                ; the interrupts were off?
        sta xs_i
        stx xs_x
        lda uci_ptr
        sta xs_zp
        lda uci_ptr+1
        sta xs_zp+1
        lda R6510
        sta xs_01
        lda #$35                ; the KERNAL and BASIC out, I/O in
        sta R6510
        .if XDOS_EMBED          ; (CLI's: no library, the REU's functions
        lda XFN                 ;  from the REU here; xdos64's: through
        cmp #uf_rx_mount        ;  the library's table, xr_call, so this
        bcs @rx                 ;  page has room for the turbo guard)
        .endif
@lib:   lda ULT_LIB             ; the library still there?
        cmp #'X'
        bne @gone
        lda ULT_LIB+1
        cmp #'U'
        bne @gone
        lda ULT_LIB+2
        cmp #ULT_API
        bne @gone
        lda XFN
        cmp #UF_N
        bcs @gone
        asl a
        tax
        lda ULT_LIB+3,x
        sta @j+1
        lda ULT_LIB+4,x
        sta @j+2
        ldx xs_x
        lda xs_a
@j:     jsr $FFFF
@st:    sta xs_a
@back:  lda xs_01               ; (loads and stores keep the carry)
        sta R6510
        lda xs_zp
        sta uci_ptr
        lda xs_zp+1
        sta uci_ptr+1
        lda xs_i                ; (A read before an IRQ can come: one may
        bne :+                  ;  call the stub too; after CLI the 6502
        cli                     ;  runs one instruction more first)
:       lda xs_a
        rts
@gone:  lda #0
        sec
        bcs @st
        .if XDOS_EMBED
@rx:    cmp #uf_dec16           ; (after the REU's: the library's again)
        bcs @lib
        jsr xr_call
        jmp @back
        .endif

; xr_call: the REU's function XFN (uf_rx_mount ... uf_fx_get): RXLIB's
; code brought into its window, called with A (xs_a), the window put back;
; carry, A, X and Y as it leaves them. In the stub's page for CLI's
; (XDOS_EMBED), in the library for xdos64's (its table's entries)
.macro xr_code
xr_call:
        lda rxc_ok
        bne :+
xr_no:  lda #0                  ; (no REU code: X and Y kept)
        sec
        rts
:       ldx #RX_CODE            ; the window kept, after the code's pages
        lda #$90
        jsr xs_dma
        ldx #0                  ; the code into the window
        ldy #RX_CODE
        lda #$91
        jsr xs_dma2
        lda XFN                 ; (RXLIB's table from uf_rx_mount)
        asl a
        tax
        lda RXW-2*uf_rx_mount,x
        sta xr_k+1
        lda RXW+1-2*uf_rx_mount,x
        sta xr_k+2
xr_ka:  lda xs_a                ; (A in; X and Y out: no REU function
xr_k:   jsr $FFFF               ;  takes them)
        sta xs_a
        stx xs_x
        sty xs_y
        php
        ldx #RX_CODE            ; the window as it was
        lda #$91
        jsr xs_dma
        plp
        ldx xs_x
        ldy xs_y
        lda xs_a
        rts

; xs_dma: A = the command ($90 C64 -> REU, $91 back), the window's pages
; (RX_WIN) at RXW and the REU's page rxc_pg + X; xs_dma2: Y pages
xs_dma: ldy #RX_WIN
xs_dma2:
        sty REU_LEN+1
        ldy #0
        sty REU_C64
        sty REU_ADDR
        sty REU_LEN
        sty REU_ACR
        ldy #>RXW
        sty REU_C64+1
        pha
        txa
        clc                     ; (in one bank: rx_mount sees to that)
        adc rxc_pg
        sta REU_ADDR+1
        lda rxc_pg+1
        sta REU_BANK
        pla
        sta REU_CMD             ; (runs now)
        rts
.endmacro
        .if XDOS_EMBED
        xr_code
        .endif

; xk_call: the KERNAL's routine at $FF00 + xk_j+1 (its jump table: the
; serial bus's LISTEN ... ACPTR), for the library under the KERNAL (the
; built-in driver, dv_chg): the KERNAL in for it (BASIC stays out), out again, the
; interrupts off again (ACPTR and TKSA end with CLI). A in and out; Y lost
        .if XD_FULL             ; (XDOS64S: no built-in driver's code)
xk_call:
        ldy #$36                ; (0.26: BASIC out, the RAM under it read:
        sty R6510               ;  COBOL's names there; the KERNAL needs no BASIC)
xk_j:   jsr $FF00
        sei
        ldy #$35
        sty R6510
        rts
        .endif

        .if XD_ULT
; The turbo's guard (the library's tb_in hooks the vectors to it): an
; entry a vector, JSR tg and the vector as it was; tg at 1 MHz (the speed
; it found kept in tg_s, unless slow already: a file still the input or
; output), the routine, then that speed again when DFLTN and DFLTO are
; not the serial bus's (0-3: the keyboard, tape, RS-232, the screen). A,
; X, Y and the flags as the routine leaves them; the speed a program set
; itself is the one put back
TG_REG = $D031                  ; the U64's speed: 0 1 MHz ... 15 full
TG_KP  = $03                    ; (common/prefs.inc's KP_TURBO)
; fl_e: LOAD's vector: first the Ultimate's own drive past the bus (xf_load;
; docs/FASTDISK.md), else the guard's first entry
        .if XD_FLOAD
fl_e:   sta VERCK
        ldx #uf_f_load          ; (X/Y are in MEMUSS already)
        jsr xl_call
        bcs :+
        cmp #1                  ; (an error: carry set)
        rts
:       lda VERCK
        .else
fl_e:
        .endif
tg_e:
        .repeat 8
        jsr tg
        .word 0
        .endrepeat
TG_L = 5
tg:     sta tg_a
        pla                     ; the entry's word: our return + 1
        sta tg_j+1
        inc tg_j+1
        pla
        sta tg_j+2
        bit tg_s                ; (bit 7: not slow yet)
        bpl :+
        lda TG_REG
        and #$7F
        sta tg_s
        lda #0
        sta TG_REG
:       lda tg_a
        jsr tg_j
        php
        pha
        lda DFLTN
        ora DFLTO
        and #$FC
        bne :+
        lda tg_s
        sta TG_REG
        ora #$80
        sta tg_s
:       pla
        plp
        rts
tg_j:   jmp ($0000)
tg_a:   .byte 0
tg_s:   .byte $80               ; the speed to put back; bit 7: not slow
        .assert >fl_e = >(tg-1), error, "the turbo's entries: in one page"
        .endif

; xl_load: the nucleus's launcher's LOAD (l_load: the name and the drive
; set): the program from the REU when the cache has it, else from the
; disk, then kept there (xc_get, xc_put: from the REU). X/Y its end, carry
; set: not loaded (A the KERNAL's error). Without an REU the calls answer
; carry set (X and Y kept): a plain LOAD
        .segment "XLOAD"
        .if XDOS_EMBED
xl_load:
        lda #uf_xc_get
        jsr xl_call
        bcc xl_r
        lda #0
        ldx #<MEM_TPA
        ldy #>MEM_TPA
        jsr LOAD
        bcs xl_r
        lda #uf_xc_put
        jsr xl_call             ; (X/Y kept, or EAL: the end again)
        clc
xl_r:   rts
; xl_shell: the shell kept in the REU (rx_shell), for l_hook
xl_shell:
        lda #uf_rx_shell
xl_call:
        sta XFN
        jmp XSTUB
        .else
xl_load:
        ldx #uf_xc_get
        jsr xl_call
        bcc xl_r
xl_disk:
        lda #0
        ldx #<MEM_TPA
        ldy #>MEM_TPA
        jsr LOAD
        bcs :+                  ; (A the error, 0 for RUN/STOP)
        lda #0
:       rol a                   ; 0: loaded; else 2 x the error + 1
        ldx #uf_xc_put          ; kept; or has sh_path another place for it?
        jsr xl_call
        bmi xl_disk             ; (A = $FF: again, by the name it made)
xl_r:   rts
xl_call:
        stx XFN
        jmp XSTUB
        .endif

        .segment "XSTUB"
        .if XDOS_EMBED
ult_rti: rti                    ; (NMI and IRQ under the KERNAL)
        .else
; xl_shell: the shell kept in the REU (rx_shell), for l_hook
xl_shell:
        ldx #uf_rx_shell
        jmp xl_call

; ---------------------------------------------------------------------------
        .segment "ULTLIB"
        .byte "XU", ULT_API
        .if XD_ULT
        .word ult_detect, ult_cmd, ult_next, ult_stop, ult_drive
        .else                   ; (XDOS64S: no Ultimate, detect says none)
        .word ult_none, ult_nox, ult_nox, ult_nox, ult_nox
        .endif
        .word ult_mount, ult_cd, ult_up, ult_nameat, ult_fatmnt
        .word ult_opendir
        .word xs_init, xs_play, xs_stop, xs_frame
        .word xr_call, xr_call, xr_call, xw_shell, xr_call
        .word xw_get, xl_put, xr_call, xr_call
                                ; (the REU's: from the REU, RXLIB below,
                                ; through xr_call; the launcher's three
                                ; with the turbo's hooks and speed: xw_)
        .word xd_dec, xd_hex, xs_busy
        .word dv_find, dv_chg
        .word xs_swrun
        .word xs_fxq
        .if XD_FULL
        .word xs_crask
        .word xf_call, xf_call, xf_call, xf_call
        .else                   ; (XDOS64S: no crash record, no files:
        .word ult_nox           ;  fcall.inc's probe finds its own stub)
        .word ult_nox, ult_nox, ult_nox, ult_nox
        .endif
        .word xb_ask
        .if XD_FULL
        .word xf_call           ; (f_dir: uf_f_open + FN_DIR)
        .assert uf_f_dir = uf_f_open + FN_DIR, error, "uf_f_dir: uf_f_open + FN_DIR"
        .else
        .word ult_nox
        .endif
        .if SU_ON
        .word su_ask            ; (SULIB's, from the REU)
        .else
        .word ult_nox
        .endif
        .if AS_ON
        .word xa_ask            ; (RXLIB's as_ask)
        .else
        .word ult_nox
        .endif
        .if XD_FLOAD
        .word xf_load
        .else
        .word ult_nox           ; (XDOS64O: no room; XDOS64S: no Ultimate)
        .endif
        .assert * - ULT_LIB - 3 = UF_N * 2, error, "the table and UF_N"
ult_rti: rti
ult_nox: lda #0
        sec
        rts

; xl_put (uf_xc_put, from xl_load): A = 0: just loaded, kept (xw_put), A = 0,
; X/Y its end; else (2 x the KERNAL's error + 1) sh_path: A = $FF when the
; load is to be tried again, or the error; carry set
xl_put: lsr a
        bcs @bad
        jsr xw_put
        ldx EAL
        ldy EAL+1
        lda #0
        clc
        rts
@bad:
        .if (XDOS_OLD || DEV_NMI) = 0   ; (XDOS64O, DEV: no room)
        pha
        jsr sh_path
        pla
        bcs @r
        lda #$FF
        .endif
@r:     sec
        rts

        .if (XDOS_OLD || DEV_NMI) = 0   ; (XDOS64O, DEV: no room)
; sh_path (from xl_put): a load failed. Was it the launcher's
; last try for the shell (k_shname itself is the name)? Then the KERNAL's
; name becomes the shell's in home's APPS/LANGS (docs/INSTALL.md), made in BUF:
; carry clear, load again. Carry set: another file, or no home on that drive
sh_path:
        lda FNADR
        cmp #<k_shname
        bne ult_nox
        lda FNADR+1
        cmp #>k_shname
        bne ult_nox
        lda HM_MARK
        cmp #HM_SET
        bne ult_nox
        lda HM_DRV
        cmp k_shdev
        bne ult_nox
        lda #'/'
        sta BUF
        sta BUF+1
        ldx #0                  ; home's path ("RUN64/")
@h:     cpx HM_LEN
        bcs @a
        lda HM_PATH,x
        sta BUF+2,x
        inx
        bne @h
@a:     ldy #0
@b:     lda sp_apps,y
        beq @c
        sta BUF+2,x
        inx
        iny
        bne @b
@c:     ldy #0
@n:     lda k_shname,y
        sta BUF+2,x
        inx
        iny
        cpy k_shlen
        bcc @n
        inx
        inx
        stx FNLEN
        lda #<BUF
        sta FNADR
        lda #>BUF
        sta FNADR+1
        clc
        rts
sp_apps: .byte "APPS/LANGS/:", 0
        .endif
        .if !XD_ULT
ult_none:
        lda #MK_C64
        clc
        rts
        .endif
; the functions a build leaves out (docs/XDOS.md, Builds): carry set
        .if (ULT_OLDFW & XD_ULT) = 0
ult_mount   = ult_nox           ; (drive U's, firmware before 3.15)
ult_cd      = ult_nox
ult_up      = ult_nox
ult_nameat  = ult_nox
ult_opendir = ult_nox
        .endif
        .if !XD_ULT
ult_fatmnt  = ult_nox
xs_swrun    = ult_nox           ; (XDOS64S: no swap, no effects)
xs_fxq      = ult_nox
        .else

; xs_swrun: sw_run (API 8) is the REU's code's (RXLIB), but the stub sends
; only uf_rx_mount ... uf_fx_get there, and its page is full: so it comes
; here and goes on to the stub's REU part, as XFN uf_rx_mount, whose place
; in RXLIB's table sw_run has (rx_mount is never called through the stub).
; Y kept for it in xs_y; the stub's JSR here dropped (SP as for the others)
; Before it goes on: the caller's letters (+W), the name in BUF, the end
; page (Y; 0: MEMSIZ's, rounded up; $09-$CC), KEEP as a shell sets it to
; run a program (docs/SHELL.md): k_len, COUNT (at the space), k_dev (A),
; k_err $FF. Carry set: SWE_W, SWE_LINE, SWE_ROOM (the stub's: SWE_REU)
xs_swrun:
        sta k_dev
        tya
        bne :+
        lda MEMSIZ
        cmp #1
        lda MEMSIZ+1
        adc #0
:       cmp #(>MEM_TPA)+1       ; at least the screen and $0800
        bcs :+
        lda #(>MEM_TPA)+1
:       sta xs_y
        cmp #(>XCHG)+1          ; at most to the core
        lda #SWE_ROOM
        bcs @no
        jsr sw_w                ; +W?
        lda #SWE_W
        bcs @no
        ldx #0                  ; the name: to a space or the end
:       lda BUF,x
        beq :+
        cmp #' '
        beq :+
        inx
        bne :-
:       stx k_len
        stx COUNT
        lda #SWE_LINE
        cpx #1
        bcc @no
        lda #$FF                ; (a program run: the cache may keep it)
        sta k_err
        lda #uf_rx_mount        ; on to the REU's part (sw_run: SW_RET)
        sta XFN
        .if XD_ULT
        jsr xr_call
        bcs :+
        jmp tb_go               ; (back from the other: its own speed)
:       rts
        .else
        jmp xr_call
        .endif
@no:    sec
        rts

; xs_fxq: fx_quit (API 9; docs/XDOS.md, Effects): a program's quit, the
; TV switched off. A = the lent buffer's page. Off (KD_NOFX, when KEEP has
; the preferences): carry set. Else the sprites off (the pointer), the
; interrupts left off after the call (the program's IRQ, its splits and
; its sounds stopped: the part plays SFX_CLOSE itself), FXE_QUIT asked
; for, and on to fx_get as xs_swrun goes on to sw_run: carry clear, the
; part ready in the buffer, jsr there; carry set: not there
XQ_NOFX = $10                   ; (common/prefs.inc's KD_NOFX, KEEP_DRIVE)
XQ_SPENA = $D015                ; (the VIC-II's sprites on)
xs_fxq: ldx KEEP_MARK
        cpx #'P'
        bne :+
        lda KEEP_DRIVE
        and #XQ_NOFX
        bne @no
:       lda #0
        sta XQ_SPENA
        lda #4
        sta xs_i
        lda #FXE_QUIT
        sta fxp_eff
        lda #uf_fx_get          ; on to the REU's part: fx_get, A the
        sta XFN                 ;  page still in xs_a
        jmp xr_call
@no:    sec
        rts


; sw_w: carry clear when the caller's letters (the PI after its BASIC
; lines, common/proginfo.inc) have W among the + ones; pi_has: the letter
; A in the program at uci_ptr's
sw_w:   lda TXTTAB
        sta uci_ptr
        lda TXTTAB+1
        sta uci_ptr+1
        lda #'+'
        sta pi_w
        lda #'W'
pi_has: sta pi_ch
        ldx #8                  ; lines at most (the SYS, 11, 20, an app's)
@ln:    ldy #1
        lda (uci_ptr),y
        beq @end                ; (the link 0: BASIC's end)
        pha
        dey
        lda (uci_ptr),y
        sta uci_ptr
        pla
        sta uci_ptr+1
        dex
        bne @ln
@no:    sec
        rts
@end:   iny
        lda (uci_ptr),y
        cmp #'P'
        bne @no
        iny
        lda (uci_ptr),y
        cmp #'I'
        bne @no
        ldx #0                  ; X: in the word pi_w ('+', or '#': su_arm)
@l:     iny
        beq @no
        lda (uci_ptr),y
        beq @no
        cmp pi_w
        bne :+
        ldx #1
:       cmp #'A'
        bcs :+
        cmp pi_w
        beq @l
        ldx #0                  ; (a space, ! or #: another word)
        beq @l
:       cmp pi_ch
        bne @l
        txa
        beq @l
        clc
        rts
pi_ch:  .byte 0
pi_w:   .byte '+'
        .endif                  ; (XD_FULL: xs_swrun, xs_fxq)

; ---------------------------------------------------------------------------
; The turbo (docs/XDOS.md, The turbo; docs/SYS.md, Turbo): at the U64's
; 48 MHz a file read or written a byte at a time gets single wrong bytes.
; Where the speed switches (tb_find at xdos64's start: tg_ok), the KERNAL's
; OPEN, CLOSE, CHKIN, CHKOUT, CLRCHN, CLALL, LOAD and SAVE go through the
; guard in the stub's page (tg_e, tg), at 1 MHz, the program's speed back
; when no file is the input or output. The launcher's loads (xw_get,
; xw_put, xw_shell: its xc_get, xc_put and rx_shell) put the hooks in
; again first (a program may have RESTORed them) and set the speed of the
; program loaded after (tb_go): TURBO in KEEP_PREFS, AUTO by its H

        .if !XDOS_EMBED
; xb_ask: the clipboard (API 12): X/Y kept for it (the REU's functions take
; A alone), then RXLIB's cb_ask in the window; no REU: carry set, A = 0 (no
; library: clip.inc's own copy of the RAM clip's code). xa_ask: f_assign
; (API 15), RXLIB's as_ask the same way; xa_res: f_open's name through
; the assigns (as_fo). On into xr_call
        .if AS_ON
xa_res: lda #uf_rx_mount + RXT_AR
        .byte $2C
xa_ask: lda #uf_rx_mount + RXT_AA
        .byte $2C
        .endif
xb_ask: lda #uf_rx_mount + RXT_CB
        stx cb_bp
        sty cb_bp+1
        sta XFN
        .endif
xr_code                         ; (xr_call, xs_dma: the REU's functions)

        .if !XD_ULT             ; (XDOS64S: no turbo, no hooks)
xw_get   = xr_call
xw_shell = xr_call
xw_put   = xr_call
        .else
xw_get: jsr tb_in               ; the hooks: the LOAD after a miss slow
        jsr xr_call
        bcc xw_ok
        rts
xw_shell:
        jsr tb_in
        jsr xr_call
        bcc tb_go
        rts
xw_put: jsr xr_call             ; (X/Y the end, kept: no REU, no matter)
xw_ok:
        .if SU_ON
        jsr su_arm              ; CTRL + RESTORE, by the program's letters
        .endif

; tb_go: the speed for the program just loaded at MEM_TPA: TURBO OFF
; (KEEP_PREFS) 1 MHz, ON full, AUTO (or no preferences) full when its
; letters have H. A, X, Y kept; carry clear
tb_go:  sta tb_a
        stx tb_x
        sty tb_y
        lda tg_ok
        beq @r
        ldx KEEP_MARK
        cpx #'P'
        bne @auto
        lda KEEP_PREFS
        and #TG_KP
        beq @set                ; (OFF: 0)
        cmp #2
        beq @fast               ; (ON)
@auto:  lda #<MEM_TPA
        sta uci_ptr
        lda #>MEM_TPA
        sta uci_ptr+1
        lda #'H'
        jsr pi_has
        lda #0
        bcs @set
@fast:  lda #15
@set:   sta TG_REG
@r:     lda tb_a
        ldx tb_x
        ldy tb_y
        clc
        rts

        .if XD_FLOAD
; xf_load (uf_f_load, from fl_e): LOAD from the Ultimate's software IEC drive
; by its own commands ($10 opens the file, $11 puts it into memory by DMA;
; docs/FASTDISK.md). Carry clear: A = 0, EAL the end, or 4: not there. Carry
; set: over the bus: another drive, VERIFY, the interface not there or in
; use, no or a long name, a place in the stack's page or from the core
; up, nothing come, any other answer
XF_TGT  = 5                     ; the drive's target
xf_no:  sec
        rts
xf_load:
        lda KEEP_TINY
        and #KT_BUS
        ora VERCK
        bne xf_no
        ldy UCI_ID
        cpy #UCI_IDENT
        bne xf_no
        ldy FA
        cpy UCI_IEC_ID
        bne xf_no
        lda UCI_STATUS
        and #UCI_STATE
        bne xf_no
        lda FNLEN
        beq xf_no
        cmp #UCI_BUF
        bcs xf_no
        lda #$10
        ldx SA
        jsr @cmd
        lda MEMUSS
        sta UCI_CMD
        lda MEMUSS+1
        sta UCI_CMD
        sta UCI_CMD             ; (SAVE's end: not read)
        sta UCI_CMD
        ldy #0
:       lda (FNADR),y
        sta UCI_CMD
        iny
        cpy FNLEN
        bne :-
        jsr @go
        bcs @bus
        lda uci_st
        cmp #1
        bne :+
        lda #4                  ; FILE NOT FOUND
        clc
        rts
:       lda uci_n               ; its own address: opened
        cmp #2
        bne @bus
        ldx uci_buf
        ldy uci_buf+1
        lda SA
        bne :+
        ldx MEMUSS
        ldy MEMUSS+1
:       stx EAL
        sty EAL+1
        cpy #>XCHG
        bcs @shut
        cpy #>STACK+1
        bcc @shut
        bit MSGFLG              ; typed in BASIC: LOADING
        bpl @ex
        lda #<CHROUT
        sta xk_j+1
        ldx #@tn-@t-1
:       lda @t,x
        jsr xk_call
        dex
        bpl :-
@ex:    lda #$11
        jsr @cmd
        jsr @go
        bcs @bus
        lda uci_sn
        cmp #3
        bne @bus
        lda uci_st
        bne @bus
        ldx uci_st+1
        ldy uci_st+2
        cpx EAL
        bne @ok
        cpy EAL+1               ; (an empty file: the bus says so)
        beq @bus
@ok:    stx EAL
        sty EAL+1
        lda #$40
        sta STATUS
        lda #0
        clc
        rts
@shut:  lda #$14                ; its channel 0 closed
        ldx #0
        jsr @cmd
        jsr @go
@bus:   sec
        rts
@cmd:   ldy #XF_TGT
        sty UCI_CMD
        sta UCI_CMD
        stx UCI_CMD
        lda #0
        sta UCI_CMD
        rts
@go:    lda #UCI_PUSH
        sta UCI_CTRL
        jmp uci_answer
@t:     .byte "GNIDAOL", 13
@tn:
        .endif

; tb_in: the hooks, where the speed switches: each vector that is the
; KERNAL ROM's ($E000 up: as RESTOR leaves it, the stock KERNAL's or
; JiffyDOS's) kept in its entry and pointed at it; one that is a program's
; (or the guard's already) left alone. The guard not slow (between
; programs). X, Y lost
tb_in:  lda tg_ok
        beq @r
        lda #$80
        sta tg_s
        ldx #0                  ; X: the entry's offset, tb_k the vector
        stx tb_k
@l:     ldy tb_k
        lda tg_vo,y
        tay
        lda IOPEN+1,y
        cmp #>TG_ROM
        bcc @n
        sta tg_e+4,x
        lda IOPEN,y
        sta tg_e+3,x
        txa
        clc
        adc #<tg_e
        cpx #0
        bne :+
        lda #<fl_e              ; (LOAD's)
:       sta IOPEN,y
        lda #>tg_e              ; (the entries in one page: asserted)
        sta IOPEN+1,y
@n:     txa
        clc
        adc #TG_L
        tax
        inc tb_k
        lda tb_k
        cmp #TG_N
        bne @l
@r:     rts
TG_ROM = $E000                  ; (the KERNAL ROM's start)
tg_vo:  .byte ILOAD-IOPEN       ; (the first: fl_e before its entry)
        .byte IOPEN-IOPEN, ICLOSE-IOPEN, ICHKIN-IOPEN, ICKOUT-IOPEN
        .byte ICLRCH-IOPEN, ICLALL-IOPEN, ISAVE-IOPEN
TG_N = 8
tg_ok:  .byte 0                 ; 1: the speed switches (xdos64's start)
tb_k:   .byte 0
tb_a:   .byte 0
tb_x:   .byte 0
tb_y:   .byte 0
        .endif
        .if XD_ULT
        .include "ult.inc"
        .else
        .include "ucidefs.inc"   ; (MK_C64, UCI_BUF)
        .endif

; ---------------------------------------------------------------------------
; The sound driver (apps/kling/sound.s, as in KLING) and the UI
; table (data/tables/ui.s), under the KERNAL with the library: Minibench
; and other programs play their sounds with it (xcall "sfx_play").

SND_CORE = 1
SND_SMALL = 1                   ; (the interface's sounds: apps/kling/sound.s)
SID     = $D400
SIGVOL  = $D418
        .include "ui.s"                 ; fx_tab: the built-in table
idea_tab = fx_tab
        .include "sound.s"

; xs_init: silence; X = 0: the built-in table, else A/X the table
xs_init:
        cpx #0
        bne :+
        lda #<fx_tab
        ldx #>fx_tab
:       sta tab_lo
        stx tab_hi
        ldx #2
:       lda #$FF                ; no chains waiting
        sta sv_next,x
        lda #0
        sta sv_idle,x
        dex
        bpl :-
        lda #6
        sta xs_six
        jsr sound_init
        clc
        rts

; xs_play: A = the effect (the table's)
xs_play:
        jsr sfx_play
        clc
        rts

; xs_stop: A = the voice
xs_stop:
        jsr sfx_stop
        clc
        rts

; xs_frame: once a video frame; on NTSC (60 Hz) every sixth is left out,
; so the effects keep their 50 Hz length (as KLING does)
xs_frame:
        lda ntsc
        beq @go
        dec xs_six
        bne @go
        lda #6
        sta xs_six
        clc
        rts
@go:    jsr snd_frame
        clc
        rts

; xs_busy: A = 0 when every voice is silent (its effect and its release
; done: sv_idle), else not 0
xs_busy:
        ldx #2
        lda #0
:       ora sv_dur,x
        ora sv_idle,x
        dex
        bpl :-
        clc
        rts

; ---------------------------------------------------------------------------
; Numbers as text (docs/XDOS.md): the digits at xd_num, Y how many. The
; decimal is common/decimal.inc, the source programs include themselves.
D16_OUT = xd_num
D16_NOPRT = 1
        .include "decimal.inc"
xd_dec: jsr dec16
        clc
        rts

; xd_hex: A (high) X (low) in hex, 4 digits; Y = 2: X's 2 only
xd_hex: cpy #2
        php
        ldy #0
        plp
        beq :+
        jsr @byte
:       txa
        jsr @byte
        clc
        rts
@byte:  pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @dig
        pla
        and #$0F
@dig:   cmp #10
        bcc :+
        adc #6                  ; (carry set: + 7)
:       adc #'0'
        sta xd_num,y
        iny
        rts

        .if XD_FULL             ; (XDOS64S: the built-in driver has no
                                ;  function: Bench's stamps alone tell
                                ;  the program cache another disk)
; ---------------------------------------------------------------------------
; Device drivers (docs/XDOS.md, Device drivers; common/driver.inc)

; dv_find: A = a drive: X = the page of its driver ($C8 + n, DRIVERn),
; carry clear: drives 8-11 the slot their nybble in KEEP_DRIVES names (bit
; 3; KEEP_MARK's "P": they are there), when that page holds one
; (DRV_MAP), else, and for every other drive, the built-in (DRIVER4);
; carry set: none (the core's page overwritten)
dv_find:
        ldx #DRV_N              ; (n = 4: the built-in)
        ldy KEEP_MARK
        cpy #'P'
        bne @b
        sec
        sbc #8
        cmp #4
        bcs @b
        lsr a                   ; (8, 9: the first byte; odd: the high
        tay                     ;  nybble)
        lda KEEP_DRIVES,y
        bcc :+
        lsr a
        lsr a
        lsr a
        lsr a
:       and #$0F
        cmp #KK_SLOT            ; (bit 3: a slot is named)
        bcc @b
        and #7
        tax
@b:     txa                     ; DRV_MAP's bit n: a driver there?
        tay
        lda DRV_MAP
:       lsr a
        dey
        bpl :-
        bcs @y
        cpx #DRV_N              ; (the built-in not there either)
        beq dv_no
        ldx #DRV_N
        bne @b
@y:     txa                     ; (carry set)
        adc #(>DRIVER0)-1
        tax
        clc
        rts
dv_no:  sec
        rts

DOS_SIG = $E5C5                 ; (the 1541's, 1571's ROM: "1541", "1571"
                                ;  in its messages)
DOS_BAM = $0790                 ; (its BAM's buffer, $0700: the disk's
DOS_BAMN = 20                   ;  name, 2 shifted spaces, its ID)

; dv_chg: the built-in driver's DF_CHG. A = a drive: its disk changed since
; the last call? Carry clear: A = 0 (Z) the same, else another; carry set:
; not told (not there, a drive past 15, not a 1541 or 1571). The drive's
; DOS is asked once (M-R $E5C5: "54" a 1541, "57" a 1570 or 1571; kept in
; CAP_DRV), then each call is one M-R of the disk's name and ID in the
; DOS's BAM buffer ($0790, 20 bytes): a stamp of them, another than the
; last: another disk. (The DOS reads the BAM of a new disk before it does
; the M-R: the change flag at $1C is cleared by then; VICE, docs/XDOS.md.)
; Two disks of the same name and ID are not told apart.
VIC_IRQEN = $D01A               ; the VIC's interrupts on (raster ...)
dv_chg:
        cmp #8
        bcc dv_no
        cmp #16
        bcs dv_no
        sta dv_dev
        lda DRV_BUSY            ; in use, around the call
        ora #DRV_BUILTIN
        sta DRV_BUSY
        lda CINV                ; an IRQ while the KERNAL is in (ACPTR
        pha                     ;  ends with CLI): the KERNAL's own, no
        lda CINV+1              ;  raster's (the program's could call
        pha                     ;  the stub, which is busy)
        lda NMINV               ; and an NMI (RESTORE): the KERNAL's, not
        pha                     ;  SCREEN MOUSE's trampoline, whose code
        lda NMINV+1             ;  under the KERNAL ($FB00-$FED8) is in
        pha                     ;  the REU's window during xc_disk
        lda #<KEY
        sta CINV
        lda #>KEY
        sta CINV+1
        lda #<NMI_KERNAL
        sta NMINV
        lda #>NMI_KERNAL
        sta NMINV+1
        lda VIC_IRQEN
        pha
        lda #0
        sta VIC_IRQEN
        ldx dv_dev
        lda CAP_DRV,x
        bmi @known
        lda #<DOS_SIG           ; its DOS: one M-R of its ROM
        ldx #>DOS_SIG
        ldy #2
        jsr dv_mr
        bcs @out
        ldy #CD_TESTED | CD_THERE
        lda dv_buf
        cmp #'5'
        bne :+
        lda dv_buf+1
        iny                     ; (KK_1541)
        cmp #'4'
        beq :+
        iny                     ; (KK_1571: a 1570 too)
        cmp #'7'
        beq :+
        ldy #CD_TESTED | CD_THERE
:       tya
        ldx dv_dev
        sta CAP_DRV,x
@known: and #7
        beq @not                ; (0: not one the built-in tells)
        cmp #KK_1581            ; (a 1541 or 1571 only)
        bcs @not
        lda #<DOS_BAM           ; the disk's name and ID, as the DOS has
        ldx #>DOS_BAM           ;  them (in its BAM's buffer)
        ldy #DOS_BAMN
        jsr dv_mr
        bcs @out
        lda #0                  ; their stamp: a Fletcher sum, 2 bytes
        sta dv_s+1
        ldy #DOS_BAMN-1
:       clc
        adc dv_buf,y
        sta dv_s
        clc
        adc dv_s+1
        sta dv_s+1
        lda dv_s
        dey
        bpl :-
        lda dv_dev
        and #7
        asl a
        tax
        ldy #0                  ; (Y: 0 the same disk)
        lda dv_id,x             ; none known yet: this one, the same
        ora dv_id+1,x
        beq @keep
        lda dv_s
        cmp dv_id,x
        bne :+
        lda dv_s+1
        cmp dv_id+1,x
        beq @keep
:       iny                     ; another disk
@keep:  lda dv_s
        sta dv_id,x
        lda dv_s+1
        sta dv_id+1,x
        clc
        .byte $24               ; (BIT zp: the SEC left out)
@not:   sec
@out:   pla                     ; (carry kept)
        sta VIC_IRQEN
        pla
        sta NMINV+1
        pla
        sta NMINV
        pla
        sta CINV+1
        pla
        sta CINV
        lda DRV_BUSY            ; (carry kept)
        and #<~DRV_BUILTIN
        sta DRV_BUSY
        tya                     ; (Z as A)
        rts

; dv_mr: Y bytes of drive dv_dev's memory at A/X (M-R) into dv_buf, through
; the KERNAL (xk_call); carry set: no answer. Y kept in dv_n
dv_mr:  sta dv_cmd+3
        stx dv_cmd+4
        sty dv_cmd+5
        sty dv_n
        lda #0
        sta STATUS
        lda dv_dev
        ldy #<LISTEN
        jsr xk
        lda #$6F                ; the command channel, 15
        ldy #<SECOND
        jsr xk
        bit STATUS              ; no drive there: $80
        bmi @un
        ldx #0
:       stx dv_i
        lda dv_cmd,x
        ldy #<CIOUT
        jsr xk
        ldx dv_i
        inx
        cpx #6
        bne :-
        ldy #<UNLSN
        jsr xk
        lda dv_dev
        ldy #<TALK
        jsr xk
        lda #$6F
        ldy #<TKSA
        jsr xk
        ldx #0
:       stx dv_i
        ldy #<ACPTR
        jsr xk
        ldx dv_i
        sta dv_buf,x
        inx
        cpx dv_n
        bne :-
        ldy #<UNTLK
        jsr xk
        lda STATUS              ; (a timeout: $02, $03)
        and #$83
        cmp #1
        rts
@un:    ldy #<UNLSN
        jsr xk
        sec
        rts

; xk: the KERNAL's routine $FF00+Y (a jump table entry), A in and out
xk:     sty xk_j+1
        jmp xk_call

dv_cmd: .byte "M-R", 0, 0, 0
dv_dev: .byte 0
dv_n:   .byte 0
dv_i:   .byte 0
dv_buf: .res DOS_BAMN
dv_s:   .res 2
dv_id:  .res 16                 ; the disks' stamps, 2 bytes a drive (8-15;
                                ;  0: none known)
        .else
dv_find = ult_nox
dv_chg  = ult_nox
        .endif

        .endif                  ; (!XDOS_EMBED)
        .if XD_FULL             ; (XDOS64S: no file library)
; xf_call: f_open ... f_close (XFN uf_f_open ...; docs/FILEAPI.md): the
; serial bus source, common/fstub.inc, its KERNAL calls through xk_call;
; guarded as dv_chg (the built-in driver busy, the KERNAL's IRQ and NMI,
; the VIC's interrupts off), the speed as tg_ok says
xf_call:
        pha
        lda XFN
        sec
        sbc #uf_f_open
        sta xf_y
        lda DRV_BUSY
        ora #DRV_BUILTIN
        sta DRV_BUSY
        ldy #5
:       lda CINV,y              ; (CINV, CBINV, NMINV: $0314 ... $0319)
        sta xf_v,y
        dey
        bpl :-
        lda VIC_IRQEN
        sta xf_v+6
        lda #0
        sta VIC_IRQEN
        lda #<KEY
        sta CINV
        lda #>KEY
        sta CINV+1
        lda #<NMI_KERNAL
        sta NMINV
        lda #>NMI_KERNAL
        sta NMINV+1
        pla
        ldy xf_y
        jsr fs_call
        pha
        php
        lda xf_v+6
        sta VIC_IRQEN
        sty xf_y
        ldy #5
:       lda xf_v,y
        sta CINV,y
        dey
        bpl :-
        ldy xf_y
        lda DRV_BUSY
        and #<~DRV_BUILTIN
        sta DRV_BUSY
        plp
        pla
xf_r:   rts
xf_y:   .byte 0
xf_v:   .res 7
        .assert NMINV = CINV + 4, error, "xf_call: CINV, CBINV, NMINV"
FS_LIB = 1
.ifndef XDOS_OLD
FS_BRK = 1                      ; RUN/STOP ends f_read (XDOS64O: no room)
.endif
FS_DIR = 1
FS_FNLEN = FNLEN
        .if AS_ON
fk_open   = xf_aop
        .else
fk_open   = xf_open
        .endif
fk_close  = xf_close
fk_chkin  = xf_chkin
fk_chkout = xf_chkout
fk_clrchn = xf_clrchn
fk_chrin  = xf_chrin
fk_chrout = xf_chrout
        .if AS_ON
; xf_aop: f_open's name (FNADR, FNLEN, FA) through the assigns first
; (RXLIB's as_fo: FC_DEV in the FCB the assign's drive too); no REU: as
; it is; not assigned: carry, A = FE_AS
xf_aop: jsr xa_res
        bcc xf_open
        tax
        bne xf_r
        .endif
xf_open:   ldy #<OPEN
        .byte $2C
xf_close:  ldy #<CLOSE
        .byte $2C
xf_chkin:  ldy #<CHKIN
        .byte $2C
xf_chkout: ldy #<CHKOUT
        .byte $2C
xf_clrchn: ldy #<CLRCHN
        .byte $2C
xf_chrin:  ldy #<CHRIN
        .byte $2C
xf_chrout: ldy #<CHROUT
        jmp xk
        .include "fstub.inc"
        .endif                  ; (XD_FULL)

; ---------------------------------------------------------------------------
; The REU's code: RXLIB, run at RXW (see below); its table first, in the
; order of the functions' numbers (uf_rx_mount ...)

        .segment "RXLIB"
        .if XDOS_EMBED          ; (rx_mount: not here, below; its place
        .word rx_no             ;  is sw_run's, through the library's
        .elseif XD_FULL         ;  xs_swrun)
        .word sw_run
        .else
        .word rx_no             ; (XDOS64S: no swap)
        .endif
        .word rx_put, rx_get, rx_shell, rx_part
        .if XDOS_EMBED          ; (CLI's: no program cache, so the
        .word rx_no, xc_end, rx_no ;  launcher's xl_load is a plain LOAD;
        .word rx_no             ;  no effects)
        .else
        .word xc_get, xc_put, xc_stamp
        .if XD_FULL
        .word fx_get
        .else
        .word rx_no             ; (XDOS64S: no effects)
        .endif
RXT_CB = 9                      ; (xb_ask's: the next number, RXLIB's only)
        .assert * - RXW = RXT_CB * 2, error, "RXLIB's table: RXT_CB"
        .word cb_ask
        .if AS_ON
RXT_AR = 10                     ; (xa_res's, xa_ask's)
RXT_AA = 11
        .word as_fo0, as_ask0
        .endif
        .endif
; The REU (docs/XDOS.md, The REU). The REU's last page is the EBR, the
; expansion boot record, at a fixed place so it is found after a reset:
;
;    0  "XEBR", its version
;    5  the next free page of XDOS's partition (2 bytes: page, bank)
;    7  RX_RES when the blocks were kept (xdos64 0.15: 13, 0.18: 17, 0.21:
;       21, 0.27: 45, the clipboard's 16 and the window's 4;
;       before, 0 and 7 pages): another value, and the blocks start empty
;    8  the swap's frames: how many, the lowest's first page (page, bank)
;   16  4 partitions of 16 bytes: a name (12, 0 after it), its first and
;       its last page (2 bytes each: page, bank); the name 0: none
;   80  7 blocks of 24 bytes: a name (16) and its length, where it goes in
;       the C64's memory (start, end), its first page in the REU (page,
;       bank) and how many pages
;
; xdos64 keeps its blocks in the partition named XDOS. Everything moves in
; whole pages; a block stays in one bank and off its last page (so never on
; the EBR).
;
; This code (RXLIB, RX_CODE pages, the last the program cache's list) is kept in the REU too, in the first pages of
; XDOS's partition (RX_RES: the code, then room for the window), and run in
; a window under the KERNAL, RXW ($F100-$FEFF since 0.81): for each call the stub
; keeps the window in the REU, brings the code in, runs it and puts the
; window back (docs/XDOS.md, The REU's code). So nothing of it stays in
; the C64's memory. Each call reads the EBR into RX_EBR, the window's last
; page, and writes it back after a change. A block must not be in the
; window (RXW-$FEFF).

RX_EBR  = RXW + RX_CODE*256     ; (a whole page: the DMA moves pages)
RX_LIST = RX_EBR - 256          ; the program cache's list: the code's
                                ; last page (xc_get below)
RX_VER  = 3                     ; 3: the code's pages first in XDOS's
P_TAB   = 16                    ; the partitions
P_END   = P_TAB + 4*16
B_TAB   = 80                    ; the blocks
B_END   = B_TAB + 7*24
E_NLEN  = 16                    ; a block's fields
E_START = 17
E_END   = 19
E_PAGE  = 21
E_PAGES = 23
SW_CNT  = 8                     ; the swap's frames (sw_run, below): how
SW_BOT  = 9                     ;  many, the lowest's first page (page, bank)
        .assert rx_nlen = rx_name+E_NLEN && rx_start = rx_name+E_START && rx_end = rx_name+E_END, error, "rx_name ... rx_end: not in a block entry's order"

; rx_open: the EBR read into RX_EBR, XDOS's partition found: rx_ok 1
; (rx_p0, rx_p1 set); 0 when there is none (the code comes without its
; variables: they are made again for each call)
; The caller's rx_name and rx_nlen are kept: rx_xdos finds the partition
; XDOS through rx_name, and before 2026-12-10 that left "XDOS" there, so
; every block was kept as XDOS (each shell kept replaced the last, and the
; shell asked for back was always the last one kept: CLI came back to
; itself) and rx_part always found XDOS.
rx_open:
        ldx #E_NLEN             ; rx_name and rx_nlen (after it) kept
:       lda rx_name,x
        sta rx_nsave,x
        dex
        bpl :-
        jsr @open
        ldx #E_NLEN
:       lda rx_nsave,x
        sta rx_name,x
        dex
        bpl :-
        rts
@open:  lda #0
        sta rx_ok
        jsr rx_ebr
        lda #$91
        jsr rx_dma
        ldx #4
:       lda RX_EBR,x
        cmp rx_sig,x
        bne @r
        dex
        bpl :-
        jsr rx_xdos
        bcs @r
        inc rx_ok
        .if !XDOS_EMBED
        lda RX_EBR+SW_CNT       ; frames (the swap, below): the blocks end
        beq @r                  ;  before the lowest
        lda RX_EBR+SW_BOT
        sec
        sbc #1
        sta rx_p1
        lda RX_EBR+SW_BOT+1
        sbc #0
        sta rx_p1+1
        .endif
@r:     rts

rx_nsave: .res E_NLEN+1        ; rx_open: the caller's rx_name, rx_nlen

; rx_xdos: rx_p0, rx_p1: the partition XDOS (carry set: none)
rx_xdos:
        ldx #3
:       lda rx_xname,x
        sta rx_name,x
        dex
        bpl :-
        lda #4
        sta rx_nlen
; rx_pfind: the partition rx_name (rx_nlen 1-12): rx_p0 its first page,
; rx_p1 its last, carry clear; carry set: none
rx_pfind:
        ldx #P_TAB
@p:     stx rx_e
        ldy #0
:       lda RX_EBR,x
        cmp rx_name,y
        bne @nx
        inx
        iny
        cpy rx_nlen
        bne :-
        cpy #12                 ; the whole name: it ends here too
        beq :+
        lda RX_EBR,x
        bne @nx
:       ldx rx_e
        ldy #0
:       lda RX_EBR+12,x
        sta rx_p0,y
        inx
        iny
        cpy #4
        bne :-
        clc
        rts
@nx:    lda rx_e
        clc
        adc #16
        tax
        cpx #P_END
        bne @p
        sec
        rts

; rx_part: the partition rx_name: rx_start its first page, rx_end its last
; (each: page, bank, as the REU's address registers take them); carry set:
; not there (API 4)
rx_part:
        jsr rx_open
        lda rx_ok
        beq rx_nop
        lda rx_nlen
        beq rx_nop
        jsr rx_pfind
        bcs rx_nop
        ldx #3
:       lda rx_p0,x
        sta rx_start,x          ; (rx_end follows rx_start)
        dex
        bpl :-
        clc
        rts

rx_nop: sec                     ; (rx_put, rx_part: no)
        rts

; rx_put: keep rx_start-rx_end (whole pages) as rx_name: in its own place
; again if it fits there, else in new pages; carry set: no room, or no REU
rx_put: jsr rx_open
        lda rx_ok
        beq rx_nop
        jsr rx_pages
        beq rx_nop              ; (256 pages: too big)
        jsr rx_find
        bcc @have
        cpx #0
        beq rx_nop              ; no free entry
        bne @new
@have:  lda rx_n                ; fits where it was?
        cmp RX_EBR+E_PAGES,x
        beq :+
        bcs @new
:       lda RX_EBR+E_PAGE,x
        sta rx_rp
        lda RX_EBR+E_PAGE+1,x
        sta rx_rp+1
        jmp @keep
@new:   lda RX_EBR+5            ; the next free page; a block stays in
        sta rx_rp               ; one bank and off its last page
        lda RX_EBR+6
        sta rx_rp+1
        lda rx_rp
        clc
        adc rx_n
        bcc :+
        inc rx_rp+1             ; the next bank
        lda #0
        sta rx_rp
        lda rx_n
:       sta rx_nf               ; (the next free page after it)
        lda rx_rp+1             ; its last page (bank, rx_nf - 1) inside
        cmp rx_p1+1             ; XDOS's partition?
        bcc @in
        bne rx_nop
        ldy rx_nf
        dey
        cpy rx_p1
        beq @in
        bcs rx_nop
@in:    lda rx_nf
        sta RX_EBR+5
        lda rx_rp+1
        sta RX_EBR+6
        lda rx_n
        sta RX_EBR+E_PAGES,x
        lda rx_rp
        sta RX_EBR+E_PAGE,x
        lda rx_rp+1
        sta RX_EBR+E_PAGE+1,x
@keep:  ldy #0                  ; the entry: the name, its length, where
:       lda rx_name,y           ; it goes (the parameters are in the
        sta RX_EBR,x            ; entry's order: one copy)
        inx
        iny
        cpy #E_END+2
        bne :-
        lda rx_start+1
        sta rx_c64
        lda #$90                ; C64 -> REU
        jsr rx_dma
        jsr rx_save
        clc
        rts

; rx_shell: rx_get for the shell in KEEP (the launcher, when a program
; ends); but a program waiting in a frame (sw_run) comes back first
rx_shell:
        .if XD_FULL
        ldx #2                  ; (0.21) the crash record: back
        jsr cr_go
        .endif
        .if XD_FULL
        jsr rx_open
        lda rx_ok
        beq :+
        lda RX_EBR+SW_CNT
        beq :+
        jmp sw_back
:
        .endif
        ldx k_shlen
        beq rx_no
        cpx #17
        bcs rx_no
        stx rx_nlen
        dex
:       lda k_shname,x
        sta rx_name,x
        dex
        bpl :-
; rx_get: rx_name back from the REU to where it was: rx_start, rx_end,
; X/Y the end; carry set: not there
rx_get: jsr rx_open
        lda rx_ok
        beq rx_no
        jsr rx_find
        bcs rx_no
        lda RX_EBR+E_START,x
        sta rx_start
        lda RX_EBR+E_START+1,x
        sta rx_start+1
        sta rx_c64
        lda RX_EBR+E_END,x
        sta rx_end
        lda RX_EBR+E_END+1,x
        sta rx_end+1
        lda RX_EBR+E_PAGE,x
        sta rx_rp
        lda RX_EBR+E_PAGE+1,x
        sta rx_rp+1
        jsr rx_pages
        .if !XDOS_EMBED         ; (CLI's core: no room in CLI for it)
        lda rx_c64              ; (0.21) not into the zero page and the
        cmp #2                  ;  stack, nor over the core or the window
        bcc rx_no               ;  (an EBR spoilt by another program)
        clc
        adc rx_n
        bcs rx_no
        cmp #(>XCHG)+1
        bcs rx_no
        .endif
        lda #$91                ; REU -> C64
        jsr rx_dma
        ldx rx_end
        ldy rx_end+1
        clc
        rts
rx_no:  sec
        rts

; rx_pages: rx_n = the pages from rx_start to rx_end (Z: 256, too many)
rx_pages:
        lda rx_end              ; the page of rx_end - 1
        cmp #1
        lda rx_end+1
        sbc #0
        sec
        sbc rx_start+1
        tay
        iny
        sty rx_n
        rts

; rx_find: X = rx_name's block, carry clear; or carry set and X a free
; one (0: none)
rx_find:
        lda #0
        sta rx_free
        ldx #B_TAB
@e:     lda RX_EBR+E_NLEN,x
        bne @cmp
        lda rx_free
        bne @nx
        stx rx_free
        beq @nx
@cmp:   cmp rx_nlen
        bne @nx
        stx rx_e
        ldy #0
:       lda RX_EBR,x
        cmp rx_name,y
        bne @no
        inx
        iny
        cpy rx_nlen
        bne :-
        ldx rx_e
        clc
        rts
@no:    ldx rx_e
@nx:    txa
        clc
        adc #24
        tax
        cpx #B_END
        bne @e
        ldx rx_free
        sec
        rts

; rx_save: the EBR's copy written back
rx_save:
        jsr rx_ebr
        lda #$90
; rx_dma: A = the command ($90 C64 -> REU, $91 REU -> C64): rx_n pages
; between the C64's page rx_c64 and the REU's page rx_rp (page, bank)
rx_dma: ldy #0
        sty REU_C64
        sty REU_ADDR
        sty REU_LEN
        sty REU_ACR
        ldy rx_c64
        sty REU_C64+1
        ldy rx_rp
        sty REU_ADDR+1
        ldy rx_rp+1
        sty REU_BANK
        ldy rx_n
        sty REU_LEN+1
        sta REU_CMD             ; (runs now)
        rts

; rx_ebr: the EBR's page: the REU's last, to and from RX_EBR
rx_ebr: lda #$FF
        sta rx_rp
        lda CAP_REU
        sta rx_rp+1
        lda #>RX_EBR
        sta rx_c64
        lda #1
        sta rx_n
        rts

        .if !XDOS_EMBED
; ---------------------------------------------------------------------------
; The program cache (docs/XDOS.md, Who uses the REU): the programs the
; nucleus's launcher loads by name from the shell's drive (k_shdev), kept
; in the block CACHE (XC_PAGES pages, made by rx_mount), so the next load
; is a DMA. Its list is RX_LIST, the code's last page: it comes in with
; the code and goes back with xc_save; a fresh xdos64 starts it empty.
; The oldest goes when it is full: the pages are used in a ring, and the
; entries in turn (XL_SLOT).
;
;    0  the block's pages (0: no cache), the next page to use (from 0),
;       the next entry (32 ... 224), the block's first page (page, bank)
;   16  8 stamps of 2 bytes, one a drive (its number & 7): the last
;       directory the shell read there (xc_stamp)
;   32  7 entries of 32 bytes: the name (16), its length (0: none), the
;       drive, the end (as LOAD leaves it in EAL), its first page in the
;       block, how many pages (from $0800), the sum of its bytes (xc_sum,
;       2; xdos64 0.21: checked before it is run), the drive's stamp
;       when it was kept (2; 0.24: found only under it, so a directory
;       visited and left does not drop the programs of the one before)
XL_N     = 0
XL_NEXT  = 1
XL_SLOT  = 2
XL_PG    = 3
XL_ID    = 16
XE_NLEN  = 16
XE_DRV   = 17
XE_END   = 18
XE_PAGE  = 20
XE_PAGES = 21
XE_SUM   = 22
XE_DIR   = 24

; xc_get: the file being loaded from the cache to $0801: X/Y its end,
; carry clear; carry set: not there (rx_no). Not in the cache: a block
; named "^" and the name, kept at $0801 (a program pinned: CHOOSE keeps
; itself so; xc_mount makes such blocks stale), brought back by rx_get
xc_get:
        .if XD_FULL             ; (CLI's core: no library, no record)
        ldx #0                  ; (0.21) the crash record: running
        jsr cr_go
        .endif
        jsr xc_ok
        bcs xc_no
        .if XD_FULL
        jsr xc_disk             ; (another disk: its programs dropped)
        .endif
        jsr xc_find
        bcs xc_pin
        .if !XDOS_EMBED         ; (CLI's core: no cache, so no checks)
        lda RX_LIST+XE_PAGE,x   ; (xdos64 0.21) its pages inside the block,
        clc                     ;  or the list is not ours: dropped, so
        adc RX_LIST+XE_PAGES,x  ;  no DMA lands over the core
        bcs xc_bad
        cmp RX_LIST+XL_N
        beq :+
        bcs xc_bad
:
        .endif
        jsr xc_at
        lda #$91                ; REU -> C64
        jsr rx_dma
        ldy RX_LIST+XE_END+1,x  ; the end, as LOAD gives it
        lda RX_LIST+XE_END,x
        sta EAL
        sty EAL+1
        .if !XDOS_EMBED
        jsr xc_sum              ; (0.21) the bytes as they were kept, or
        cmp RX_LIST+XE_SUM,x    ;  dropped and loaded from the disk
        bne xc_bad
        tya
        cmp RX_LIST+XE_SUM+1,x
        bne xc_bad
        ldx EAL
        ldy EAL+1
        .else
        tax
        .endif
        clc
        rts
        .if !XDOS_EMBED
xc_bad: lda #0
        sta RX_LIST+XE_NLEN,x
        jsr xc_save
        .endif
xc_no:  sec
        rts

        .if !XDOS_EMBED
; xc_sum: the sum of the bytes from $0801 to EAL (not included), as a
; 16-bit A (low), Y (high): a carry-chained add, about 13 cycles a byte
; (0.1 s for 8 KB). Keeps X
xc_sum: stx rx_e
        lda #0
        sta rx_nf               ; (the high byte)
        sta uci_ptr
        lda #>MEM_TPA
        sta uci_ptr+1
        ldx EAL+1               ; the whole pages before EAL's
        ldy #<MEM_TPA           ;  (from $0801)
        lda #0
        clc
@p:     cpx uci_ptr+1
        beq @last
@b:     adc (uci_ptr),y
        bcc :+
        inc rx_nf
:       iny
        bne @b
        inc uci_ptr+1
        bne @p
@last:  cpy EAL                 ; then up to EAL
        beq @r
        adc (uci_ptr),y
        bcc :+
        inc rx_nf
:       iny
        bne @last
@r:     ldy rx_nf
        ldx rx_e
        rts
        .endif

xc_pin: ldy FNLEN               ; rx_name: "^" and the name (1-15)
        cpy #16
        bcs xc_no
        iny
        sty rx_nlen
        dey
:       dey
        lda (FNADR),y
        sta rx_name+1,y
        tya
        bne :-
        lda #'^'
        sta rx_name
        jsr rx_open
        jsr rx_find
        bcs xc_no
        lda RX_EBR+E_START+1,x  ; at $0801 (0: stale)
        cmp #>MEM_TPA
        bne xc_no
        jsr rx_get
        stx EAL                 ; the end, as LOAD gives it
        sty EAL+1
        rts

xc_end: ldx EAL                 ; (xc_put)
        ldy EAL+1
        rts

; xc_put: the file just loaded (to $0801, EAL its end) kept, in place of
; the oldest; X/Y = EAL always (the launcher's end)
xc_put: jsr xc_ok
        bcs xc_end
        jsr xc_find             ; an older copy: dropped
        bcs :+
        lda #0
        sta RX_LIST+XE_NLEN,x
:       lda EAL                 ; its pages, from $0800: (EAL - 1) / 256
        cmp #1                  ;  - 7
        lda EAL+1
        sbc #(>MEM_TPA)-1
        sta rx_n
        lda RX_LIST+XL_N        ; (not bigger than the block)
        cmp rx_n
        bcc xc_end
        lda RX_LIST+XL_NEXT     ; its first page: the next, or the
        sta rx_nf               ;  block's first when it does not fit
        clc                     ;  before the end
        adc rx_n
        bcs :+
        cmp RX_LIST+XL_N
        bcc :++
        beq :++
:       lda #0
        sta rx_nf
        lda rx_n
:       sta RX_LIST+XL_NEXT     ; (rx_nf to the next: its pages)
        sta rx_free
        ldx #32                 ; the files in those pages: dropped
@ov:    lda RX_LIST+XE_PAGE,x
        cmp rx_free
        bcs @on
        adc RX_LIST+XE_PAGES,x  ; (carry clear)
        cmp rx_nf
        beq @on
        bcc @on
        lda #0
        sta RX_LIST+XE_NLEN,x
@on:    txa
        clc
        adc #32
        tax
        bne @ov
        ldx RX_LIST+XL_SLOT     ; the oldest entry
        txa
        clc
        adc #32
        bne :+
        lda #32
:       sta RX_LIST+XL_SLOT
        stx rx_e
        ldy #0
:       lda (FNADR),y
        sta RX_LIST,x
        inx
        iny
        cpy FNLEN
        bne :-
        ldx rx_e
        tya
        sta RX_LIST+XE_NLEN,x
        lda FA
        sta RX_LIST+XE_DRV,x
        jsr xc_dy               ; (0.24) the directory it came from
        lda RX_LIST+XL_ID,y
        sta RX_LIST+XE_DIR,x
        lda RX_LIST+XL_ID+1,y
        sta RX_LIST+XE_DIR+1,x
        lda EAL
        sta RX_LIST+XE_END,x
        lda EAL+1
        sta RX_LIST+XE_END+1,x
        lda rx_nf
        sta RX_LIST+XE_PAGE,x
        lda rx_n
        sta RX_LIST+XE_PAGES,x
        .if !XDOS_EMBED
        jsr xc_sum              ; (0.21: checked by xc_get)
        sta RX_LIST+XE_SUM,x
        tya
        sta RX_LIST+XE_SUM+1,x
        lda RX_LIST+XE_PAGE,x   ; (xc_sum used rx_nf)
        sta rx_nf
        .endif
        jsr xc_at
        lda #$90                ; C64 -> REU
        jsr rx_dma
        jsr xc_save
        jmp xc_end

; xc_stamp: A = a drive, rx_start a stamp of its directory (Minibench:
; of every byte of the listing it read), kept as the drive's: its files
; kept under another stamp are not found (xc_find) while it is not that
; one (another directory, a file saved or scratched), and are found again
; when it is (0.24: dropped before, so a folder visited lost them all)
;
; xc_disk: the same for the disk in the shell's drive (FA), asked from its
; driver, the library's built-in (dv_chg: a 1541's ID and change flag):
; another disk drops its programs. Not told (no library, not a 1541):
; Minibench's stamps alone, as before
        .if XD_FULL             ; (XDOS64S: no dv_chg)
xc_disk:
        lda ULT_LIB+2           ; the library there (the RAM under the
        cmp #ULT_API            ;  KERNAL may have been used meanwhile)
        bne xc_r
        lda FA
        jsr dv_chg
        bcs xc_r
        beq xc_r
        lda FA                  ; xc_stamp, bit 7: only dropped
        ora #$80
        .endif
xc_stamp:
        tay
        and #7
        sta rx_e
        asl a
        tax
        tya
        bmi @drop
        lda rx_start
        cmp RX_LIST+XL_ID,x
        bne :+
        lda rx_start+1
        cmp RX_LIST+XL_ID+1,x
        beq @r
:       lda rx_start
        sta RX_LIST+XL_ID,x
        lda rx_start+1
        sta RX_LIST+XL_ID+1,x
        jmp @sv
@drop:  ldx #32
@d:     lda RX_LIST+XE_DRV,x
        and #7
        cmp rx_e
        bne :+
        lda #0
        sta RX_LIST+XE_NLEN,x
:       txa
        clc
        adc #32
        tax
        bne @d
@sv:    jsr xc_save
@r:     clc
xc_r:   rts

; xc_ok: carry clear when the file being loaded (FNADR, FNLEN, FA) is
; one for the cache: there is one, a program run (k_err $FF: not the
; shell coming back, which keeps itself: rx_shell), from the shell's
; drive, a name of 1-16 characters with no * or ?, not the directory ($)
xc_ok:  lda RX_LIST+XL_N
        beq @no
        lda k_err
        cmp #$FF
        bne @no
        lda FA
        cmp k_shdev
        bne @no
        ldy FNLEN
        beq @no
        cpy #17
        bcs @no
:       dey
        lda (FNADR),y
        cmp #'*'
        beq @no
        cmp #'?'
        beq @no
        tya
        bne :-
        lda (FNADR),y
        cmp #'$'
        beq @no
        clc
        rts
@no:    sec
        rts

; xc_find: X = the entry of the file being loaded, carry clear; carry
; set: none
xc_find:
        ldx #32
@e:     lda RX_LIST+XE_NLEN,x
        cmp FNLEN
        bne @nx
        lda RX_LIST+XE_DRV,x
        cmp FA
        bne @nx
        jsr xc_dy               ; (0.24) kept under the drive's stamp now
        lda RX_LIST+XL_ID,y
        cmp RX_LIST+XE_DIR,x
        bne @nx
        lda RX_LIST+XL_ID+1,y
        cmp RX_LIST+XE_DIR+1,x
        bne @nx
        stx rx_e
        ldy #0
:       lda (FNADR),y
        cmp RX_LIST,x
        bne @no
        inx
        iny
        cpy FNLEN
        bne :-
        ldx rx_e
        clc
        rts
@no:    ldx rx_e
@nx:    txa
        clc
        adc #32
        tax
        bne @e
        sec
        rts

; xc_dy: Y = the shell drive's (FA) stamp in the list, less XL_ID
xc_dy:  lda FA
        and #7
        asl a
        tay
        rts

; xc_at: rx_rp, rx_n, rx_c64: entry X's pages in the REU and at $0800
; (keeps X)
xc_at:  lda RX_LIST+XE_PAGE,x
        clc
        adc RX_LIST+XL_PG
        sta rx_rp
        lda RX_LIST+XL_PG+1
        sta rx_rp+1
        lda RX_LIST+XE_PAGES,x
        sta rx_n
        lda #>MEM_TPA
        sta rx_c64
        rts

; xc_save: the list back to the REU: the code's last page
xc_save:
        lda rxc_pg
        clc
        adc #RX_CODE-1
        sta rx_rp
        lda rxc_pg+1
        sta rx_rp+1
        lda #>RX_LIST
        sta rx_c64
        lda #1
        sta rx_n
        lda #$90
        jmp rx_dma

        .if XD_FULL             ; (XDOS64S: no effects, no swap)
; ---------------------------------------------------------------------------
; fx_get: the effects' part (the block FX, xdos/fxpart.s) to the page A
; (the caller's buffer, below $CC00), relocated there: each byte the
; part's bitmap marks gets the page added. Carry set: not there, or the
; buffer would reach the core. rx_name is changed
fx_no:  sec
        rts
fx_get: ldx #1
:       lda fx_bname,x
        sta rx_name,x
        dex
        bpl :-
        lda #2
        sta rx_nlen
        jsr rx_open
        lda rx_ok
        beq fx_no
        jsr rx_find
        bcs fx_no
        lda xs_a                ; the page (the stub's A; rx_find used rx_e)
        sta rx_e
        lda RX_EBR+E_PAGE,x
        sta rx_rp
        lda RX_EBR+E_PAGE+1,x
        sta rx_rp+1
        lda RX_EBR+E_PAGES,x
        sta rx_n
        clc
        adc rx_e
        bcs fx_no
        cmp #(>XCHG)+1         ; (its end at $CC00 at most)
        bcs fx_no
        lda rx_e
        sta rx_c64
        lda #$91                ; REU -> C64
        jsr rx_dma
        ldy #0                  ; (uci_ptr: the stub keeps it)
        sty uci_ptr
        lda rx_e
        sta uci_ptr+1
        ldy #3                  ; the bitmap: after the code
        lda (uci_ptr),y
        sta @bm+1
        sta rx_nf               ;  (the code's end too)
        iny
        lda (uci_ptr),y
        adc rx_e                ; (carry clear: from the cmp)
        sta @bm+2
        sta rx_free
        ldy #0
        sty rx_n                ; (the bit count)
@l:     lda rx_n
        and #7
        bne @b
@bm:    lda $FFFF               ; the next 8 bits
        sta rx_p0
        inc @bm+1
        bne @b
        inc @bm+2
@b:     lsr rx_p0
        bcc @n
        lda (uci_ptr),y
        clc
        adc rx_e
        sta (uci_ptr),y
@n:     inc rx_n
        iny
        bne :+
        inc uci_ptr+1
:       cpy rx_nf
        bne @l
        lda uci_ptr+1
        cmp rx_free
        bne @l
        clc
        rts
fx_bname: .byte "FX"
        .endif

; ---------------------------------------------------------------------------
; The swap (docs/XDOS.md, Swapping a program out to the REU; API 8): a
; program with +W in its letters calls sw_run with a command line in BUF;
; it is kept in a frame at the top of XDOS's partition and the other is
; run through the nucleus's launcher; when that one ends (l_hook, then
; rx_shell) the frame comes back and sw_run returns to its caller, carry
; clear. The library's xs_swrun checks the caller and the line first.
; Frames stack downwards from the partition's last page (the blocks then
; end below the lowest: rx_open); EBR byte 8 their number, 9-10 the
; lowest's first page. A frame, end the end page kept, is end + 4 pages
; from its first page F, in one bank:
;
;   F+0      the zero page ($02-$FF)
;   F+1..4   the colour RAM
;   F+5      the header (sw_hdr, at its start), then $0140-$01FF: the
;            stack (not KEEP, $0110-$013E: the launcher's, kept as it is)
;   F+6..    $0200 to end*256-1: BASIC's pages, the screen, the program
;
; The stack is kept as it is inside this call, and so is the stub's state
; (xs_01, xs_i, xs_zp, in the header): coming back, the stack pointer is
; put back and sw_run "returns" through the stub as from this call. The
; VIC: what makes the screen look as it did (sw_regs); the rest of the
; VIC, the SID and the CIAs are as the caller left them for the other
; program (as on quitting), and it sets its own again.
SW_RET  = $0107                 ; the caller's return at sw_run's TSX:
                                ;  over xr_call's, xs_swrun's, the stub's
SWH_SP  = 0                     ; the header: the stack pointer here
SWH_01  = 1                     ;  the stub's xs_01, xs_i, xs_zp (2)
SWH_PRV = 5                     ;  SW_BOT before it (page, bank)
SWH_END = 7                     ;  the end page
SWH_VIC = 8                     ;  the VIC's sw_regs
SWH_N   = SWH_VIC + 5
SW_VIC  = $D000
SW_GAP  = 16                    ; pages kept free above the blocks (UILAB's
                                ;  slides borrow 16 at the next free page)

        .if XD_FULL
sw_full:
        lda #SWE_ROOM
sw_no:  sec                     ; A: why
        rts
sw_run: tsx
        stx sw_hdr+SWH_SP
        jsr rx_open
        lda #SWE_REU
        ldx rx_ok
        beq sw_no
        lda xs_y                ; the end page (xs_swrun)
        sta sw_hdr+SWH_END
        jsr sw_len
        clc                     ; its pages, below the top (the lowest
        adc #4+2                ;  frame, else the partition's end:
        sta rx_n                ;  rx_p1 + 1)
        ldx rx_p1+1
        ldy rx_p1
        iny
        bne :+
        inx
:       cpy rx_n                ; in one bank: from the start of the
        bcs :+                  ;  top's bank down when it would cross
        ldy #0
:       tya
        sec
        sbc rx_n
        sta sw_f
        txa
        sbc #0
        sta sw_f+1
        bcc sw_full             ; (below bank 0)
        lda RX_EBR+5            ; not below the next free page + SW_GAP
        clc
        adc #SW_GAP
        tay
        lda RX_EBR+6
        adc #0
        cmp sw_f+1
        bcc :+
        bne sw_full
        cpy sw_f
        beq :+
        bcs sw_full
:       ldx #3                  ; the header: the stub's bytes, the
:       lda xs_01,x             ;  lowest frame before this one, the
        sta sw_hdr+SWH_01,x     ;  screen's registers
        dex
        bpl :-
        lda RX_EBR+SW_BOT
        sta sw_hdr+SWH_PRV
        lda RX_EBR+SW_BOT+1
        sta sw_hdr+SWH_PRV+1
        ldx #4
:       ldy sw_regs,x
        lda SW_VIC,y
        sta sw_hdr+SWH_VIC,x
        dex
        bpl :-
        ldx #0                  ; all of it to the REU
:       lda #$90
        jsr sw_reg
        cpx #4*7
        bne :-
        inc RX_EBR+SW_CNT       ; the frame: the lowest now
        lda sw_f
        sta RX_EBR+SW_BOT
        lda sw_f+1
        sta RX_EBR+SW_BOT+1
        jsr rx_save
        lda IERROR+1            ; READY hooked to the nucleus, keeping
        ldx IERROR              ;  the vector it had unless it is so
        cmp #>N_HOOK
        bne :+
        cpx #<N_HOOK
        beq :++
:       stx k_old
        sta k_old+1
        lda #<N_HOOK
        sta IERROR
        lda #>N_HOOK
        sta IERROR+1
:       lda #$37                ; the stub returns to the launcher (as
        sta xs_01               ;  a shell runs a program, xs_swrun set
        lda #0                  ;  KEEP): BASIC and the KERNAL in, the
        sta xs_i                ;  interrupts on
        ldx sw_hdr+SWH_SP       ; (the caller's JSR, after the stub's,
        lda #<(l_run-1)         ;  xs_swrun's and xr_call's)
        sta SW_RET,x
        lda #>(l_run-1)
        sta SW_RET+1,x
        clc
        rts

; sw_back: the lowest frame back (rx_shell, the EBR read), then back into
; the stub as sw_run's return there: carry clear, A = k_err
sw_back:
        dec RX_EBR+SW_CNT
        lda RX_EBR+SW_BOT
        sta sw_f
        lda RX_EBR+SW_BOT+1
        sta sw_f+1
        ldx #0                  ; the header
        lda #$91
        jsr sw_reg
        lda sw_hdr+SWH_PRV
        sta RX_EBR+SW_BOT
        lda sw_hdr+SWH_PRV+1
        sta RX_EBR+SW_BOT+1
        jsr rx_save
        jsr sw_len              ; (the main part's length)
        ldx #7                  ; the colour RAM, the zero page (no zero
        lda #$91                ;  page used after it)
        jsr sw_reg
        lda #$91
        jsr sw_reg
        ldx #4                  ; the screen's registers
:       ldy sw_regs,x
        lda sw_hdr+SWH_VIC,x
        sta SW_VIC,y
        dex
        bpl :-
        ldx #3                  ; the stub's bytes, as in sw_run
:       lda sw_hdr+SWH_01,x
        sta xs_01,x
        dex
        bpl :-
        lda #0                  ; last the stack and the rest: no JSR
        ldx #3*7                ;  after it
        jsr sw_reg
        lda #$91
        sta REU_CMD
        ldx sw_hdr+SWH_SP
        txs
        lda k_err
        clc
        rts

; sw_len: the main part's length from the end page: end * 256 - $0140
; (A: its high byte)
sw_len: lda sw_hdr+SWH_END
        sec
        sbc #2
        sta sw_tab+3*7+6
        rts

; sw_reg: part X/7 of the frame (sw_tab) to the REU's registers, X on
; to the next; A the command ($90 C64 -> REU, $91 back; 0: not yet)
sw_reg: pha
        ldy #0
:       lda sw_tab,x
        cpy #3
        bne :+
        clc
        adc sw_f
:       cpy #4
        bne :+
        lda sw_f+1
:       sta REU_C64,y
        inx
        iny
        cpy #7
        bne :---
        pla
        beq :+
        sta REU_CMD
:       rts

; the parts: the C64's address, the REU's byte and page in the frame, the
; bank (sw_f's), the length (REU_C64 ... REU_LEN's order)
sw_tab: .byte <sw_hdr, >sw_hdr, 0, 5, 0, SWH_N, 0
        .byte $00, $D8, 0, 1, 0, $00, 4         ; the colour RAM
        .byte $02, $00, 2, 0, 0, $FE, 0         ; the zero page
        .byte $40, $01, $40, 5, 0, $C0, 0       ; $0140 to the end (sw_len)
sw_regs: .byte $11, $16, $18, $20, $21          ; the VIC's (the screen)
sw_hdr: .res SWH_N
sw_f:   .res 2                  ; the frame's first page (page, bank)
        .endif
        .endif                  ; (!XDOS_EMBED: the program cache, FX, the swap)

        .if XDOS_EMBED
xc_end: ldx EAL                 ; (uf_xc_put: X/Y the program's end, as
        ldy EAL+1               ;  xl_load gives it on: the call took them,
        rts                     ;  and BASIC's programs were out of memory)
        .endif

rx_sig:   .byte "XEBR", RX_VER
rx_xname: .byte "XDOS"
rx_ok:    .byte 0               ; 1: XDOS's partition is set up
rx_p0:    .word 0               ; a partition's first page (page, bank)
rx_p1:    .word 0               ;  and its last
rx_rp:    .word 0               ; a REU page (page, bank)
rx_c64:   .byte 0               ; a C64 page
rx_n:     .byte 0               ; how many pages
rx_nf:    .byte 0
rx_e:     .byte 0
rx_free:  .byte 0

; cr_go: the crash record's part in the library (X 0: cr_start, 2:
; cr_back), when the library is there (a program may have overwritten it)
        .if XD_FULL
cr_go:  lda ULT_LIB
        cmp #'X'
        bne @r
        lda ULT_LIB+1
        cmp #'U'
        bne @r
        lda ULT_LIB+2
        cmp #ULT_API
        bne @r
        lda cr_jt+1,x
        pha
        lda cr_jt,x
        pha
@r:     rts
cr_jt:  .word cr_start-1, cr_back-1
        .endif
        .if !XDOS_EMBED

; The clipboard (API 12; docs/CLIPBOARD.md): cb_ask, common/clip.inc's
; core with both stores, run in the window (xb_ask): the RAM clip ($DD00,
; $34 for each copy) and the REU clip (RX_CLIP: XDOS's partition's first
; page + 29 to 44, by DMA straight from the caller's bytes, $35: what is
; under BASIC is RAM in both, as xk_call's lesson of 0.26). Its variables
; and the block's copy over ult_cbuf (CBVARS: idle outside an Ultimate call)
CLIP_LIB = 1
CB_ZP    = uci_ptr              ; (the stub keeps it)
        .include "clip.inc"
        .endif

        .if AS_ON
; The assigns (API 15; docs/FILEAPI.md, Names and assigns): their code,
; ASLIB, is a page of its own in XDOS's partition (RX_ASC), brought over
; the program cache's list (RX_LIST: only xc_save writes it back) by
; as_fo0 and as_ask0; the table, a page (RX_AS), to AS_TAB (the EBR's)
as_fo0: ldx #<as_res             ; (f_open's: FA after it the drive)
        .byte $2C
as_ask0: ldx #<as_ask
        stx as_j+1
        pha
        jsr as_pgc
        pla
as_j:   jmp ASW
; as_fin: as_res's end (ASLIB has no room): the drive; a folder in the rest
; before the ":", "//RUN64/APPS/:GAMES/BALLS" as the drives take it,
; "//RUN64/APPS/GAMES/:BALLS" (not without a path: a disk's names may have
; a "/"); the name's start
as_fin: ldy #AS_DEV             ; the drive: its own, the program's or
        lda (uci_ptr),y         ; the system's (KEEP)
        cmp #AS_PROG
        bcc @d
        lsr a                   ; (carry: AS_SYS, $FF)
        lda k_dev               ; (AS_PROG)
        bcc :+
        lda k_shdev             ; (AS_SYS)
:       cmp #31                 ; (KEEP's: not set, no shell, 8)
        bcs :+
        cmp #8
        bcs @d
:       lda #8
@d:     sta FA
        cpx as_c                ; (no path)
        beq @np
        ldy #AS_MAX             ; the rest's last "/"
@s:     cpy as_c
        beq @pre
        dey
        lda AS_BUF,y
        cmp #'/'
        bne @s
        sty @sl+1
        ldy as_c                ; what is before it one down, over the ":"
:       lda AS_BUF+1,y
        sta AS_BUF,y
        iny
@sl:    cpy #0                  ; (changed)
        bne :-
        lda #':'
        sta AS_BUF,y
@pre:   ldy as_pre              ; the "$" or "@" back
        beq @e
        dey
        lda (FNADR),y
        dex
        sta AS_BUF,x
        bne @e
@np:    cpx #AS_MAX             ; no path, no "$": no ":" either ("NAME")
        beq @pre
        lda as_pre
        bne @pre
        inx
@e:     txa
        clc
        adc #<AS_BUF
        sta FNADR
        eor #$FF                ; AS_BUF + AS_MAX - it (carry clear: one
        adc #<AS_BUF+AS_MAX+1   ;  page)
        sta FNLEN
        lda #>AS_BUF
        sta FNADR+1
        clc
as_fr:  rts
; as_dir: the name as_nm is no assign: with home, the folder it means there
; (ASLIB3, a page brought over ASLIB, and ASLIB back), then on with SYS:
; (0.32). Without home, or for a second place: FE_AS
as_dir: ldy #RX_ASF
        jsr as_pg
        jsr ASW
        php
        jsr as_pgc
        plp
        lda #FE_AS
        bcs as_fr
        jmp as_lv
as_pgc: ldy #RX_ASC             ; ASLIB
as_pg:  lda #$91                ; REU -> C64
        ldx #>ASW
        bne as_pdma
; as_pdma: XDOS's page Y (RX_AS, RX_ASC) to or from the C64's page X, A
; the command; carry clear
as_pdma: stx rx_c64
        pha
        tya
        clc                     ; (RX_RES: in one bank, so no carry)
        adc rxc_pg
        sta rx_rp
        lda rxc_pg+1
        sta rx_rp+1
        lda #1
        sta rx_n
        pla
        jmp rx_dma
        .endif

        .assert * - RXW <= RX_CODE * 256 - 256, error, "RXLIB: more than RX_CODE pages (and the list)"

        .if AS_ON
; ASLIB: the assigns' code (API 15; docs/FILEAPI.md, Names and assigns),
; run at ASW (RX_LIST) in the REU's window, brought by RXLIB's as_fo0 and
; as_ask0. The table (RX_AS) comes to AS_TAB (the EBR's page: no assign
; call reads the EBR); its header's bytes are the variables meanwhile, its
; last ones more code (ASLIB2)
ASW     = RX_LIST
AS_TAB  = RX_EBR
        .segment "ASLIB2"
; as_name: a name (1-4 letters) and ":" at uci_ptr + Y, before as_e, to
; as_nm: carry clear, Y after it; else carry set
as_name: ldx #0
@l:     cpy as_e
        bcs @no
        lda (uci_ptr),y
        iny
        sta as_nm,x
        cmp #':'
        beq @c
        cmp #'A'
        bcc @no
        cmp #'Z'+1
        bcs @no
        inx
        cpx #5
        bcc @l
@no:    sec
        rts
@c:     cpx #1                  ; (a ":" alone: none)
        bcc @no
        clc
        rts
; as_next: A = the low byte of the entry after uci_ptr's; Y 0
as_next: ldy #0
        lda (uci_ptr),y
        and #AS_LMAX
        clc
        adc uci_ptr
        rts
; as_src: uci_ptr, as_e: the name as SETNAM has it
as_src:
        lda FNADR
        sta uci_ptr
        lda FNADR+1
        sta uci_ptr+1
        lda FNLEN
        sta as_e
        rts
        .assert * - AS_TAB <= 256, error, "ASLIB2: over the table's page"

        .segment "ASLIB"
as_pre  = AS_TAB+4              ; 1: the name's "$" or "@" kept
as_nm   = AS_TAB+5              ; the name and ":" (5)
as_rest = AS_TAB+10             ; the rest's start in the name
as_e    = AS_TAB+11             ; where the name's text ends
as_pl   = AS_TAB+12             ; the place asked for
as_x    = AS_TAB+13             ; what is made starts here in AS_BUF
as_c    = AS_TAB+14             ; its ":" is here
as_dp   = AS_TAB+15             ; assigns that name others: how many more
AS_MAX  = 120                   ; AS_BUF's bytes at most (before fxp_eff)
        .assert <AS_BUF + AS_MAX < 256, error, "AS_BUF: in one page"
as_bad: lda #FE_AS
        sec
        rts
; as_ask: f_assign, A = FAS_GET or FAS_PUT (cb_bp: X/Y, a page in plain
; RAM, its low byte 0), FAS_RES, FAS_NTH (cb_bp: the place)
as_ask: cmp #FAS_RES
        beq as_res
        bcc as_bad
        ldx cb_bp
        cmp #FAS_NTH
        beq as_nth
        bcs as_bad
        ldx cb_bp+1
        lsr a                   ; (carry: FAS_GET)
        lda #$90
        adc #0                  ; $91: REU -> C64
; as_dma: the table's page to or from the C64's page X (A the command)
as_dma: ldy #RX_AS
        jmp as_pdma             ; (carry clear)
as_no:  clc
        rts
; as_res: FNADR, FNLEN, FA made the assign's when the name starts with
; one (1-4 letters and ":", after a "$" or "@" kept; not channel 15):
; the drive, then (the "$" or "@") the path, ":" and the rest, made from
; its end at AS_BUF + AS_MAX down, as an assign may name another, whose
; path comes before. Carry set, A = FE_AS: no such assign. as_nth: X the
; name's place (0 the first)
as_res: ldx #0
as_nth: stx uci_ptr
        lda #$91
        ldx #>AS_TAB
        jsr as_dma
        lda uci_ptr
        sta as_pl
        lda FNLEN+FC_SA
        cmp #15
        beq as_no
        jsr as_src
        ldy #0
        lda (FNADR),y
        cmp #'$'
        beq :+
        cmp #'@'
        bne :++
:       iny
:       sty as_pre
        jsr as_name
        bcs as_no
        sty as_rest
        lda #4
        sta as_dp
        ldx #AS_MAX             ; the rest, and ":" before it
        ldy FNLEN
        cpy as_rest
        beq @rd
@r:     dey
        lda (FNADR),y
        dex
        beq as_bad
        sta AS_BUF,x
        cpy as_rest
        bne @r
        dex
        lda #':'
        sta AS_BUF,x
@rd:    stx as_c
as_l0   = *
        stx as_x
as_lv   = *                     ; (as_dir's: as_x is set)
        lda #>AS_TAB            ; the name's entry
        sta uci_ptr+1
        lda #AS_FIRST
@f:     sta uci_ptr
        ldy #0
        lda (uci_ptr),y
        beq @df                 ; (none: a folder in home?)
        and #AS_F_MORE
        bne @nx
        tax
        ldy #AS_TXT
:       lda (uci_ptr),y
        cmp as_nm,x
        bne @nx
        iny
        inx
        cmp #':'
        bne :-
        ldx as_pl
        beq @got
@p:     jsr as_next             ; its place
        sta uci_ptr
        lda (uci_ptr),y
        and #AS_F_MORE
        beq @bd
        dex
        bne @p
        stx as_pl               ; (another's: the first)
        ldy #AS_TXT
        bne @got
@bd:    jmp as_bad
@nx:    jsr as_next
        bne @f
@got:   ldx #0                  ; Y: the path, or the other's name
        lda (uci_ptr,x)
        asl a                   ; (carry: an assign's)
        php
        lsr a
        and #AS_LMAX
        sta as_e
        plp
        bcc :+
        jsr as_name
        sec
:       php
        sty as_rest
        ldx as_x
        ldy as_e
@c:     cpy as_rest
        beq @cd
        dey
        lda (uci_ptr),y
        dex
        beq @no
        sta AS_BUF,x
        bne @c
@cd:    plp
        bcs :+
        jmp as_fin              ; (RXLIB's end: no room here)
:       dec as_dp
        bne as_l0
        .byte $24
@no:    plp
        jmp as_bad
@df:    jmp as_dir
        .assert * - ASW <= 256, error, "ASLIB: more than a page"

; ASLIB3: home's folder for the name as_nm: three letters stand for the
; folders in asd_t (the user: "3 letters names are kind of neat and unix
; has them too"), any other name for the folder of that name (C:). Its
; name and "/" before what is made, as_x there, as_nm SYS:; carry set:
; no home (but APP:), a second place asked for, or no room
        .segment "ASLIB3"
asd_go: lda as_pl               ; (the page's first: as_dir calls it there)
        bne @no1
        lda AS_TAB+AS_HOME
        beq @disk
        ldx #0
@t:     ldy #0                  ; X: an entry: the letters
        lda asd_t,x
        beq @own
@c:     lda asd_t,x
        cmp as_nm,y
        bne @sk
        inx
        iny
        cpy #3
        bne @c
        lda as_nm,y
        cmp #':'
        beq @is
@sk:    lda asd_t,x             ; the next one
        inx
        cmp #'/'
        bne @sk
        beq @t
@is:    stx @st+1               ; its folder: from X to the "/"
        dex
:       inx
        lda asd_t,x
        cmp #'/'
        bne :-
        ldy as_x
:       lda asd_t,x             ; from its end down
        dey
        beq @no
        sta AS_BUF,y
        dex
@st:    cpx #0                  ; (changed)
        bcs :-
        sty as_x
        bcc @sys
@disk:  ldy #2                  ; no home: APP: is the disk run64 is from,
:       lda asd_t,y             ;  SYS: (the user, 2026-12-30)
        cmp as_nm,y
        bne @no
        dey
        bpl :-
        lda as_nm+3
        cmp #':'
        beq @sys
@no1:   sec
        rts
@own:   iny                     ; (Y 0) its own name
        lda as_nm,y
        cmp #':'
        bne @own
        ldx as_x
        lda #'/'
        bne :++
:       lda as_nm,y
:       dex
        beq @no
        sta AS_BUF,x
        dey
        bpl :--
        stx as_x
@sys:   ldy #3
:       lda asd_sys,y
        sta as_nm,y
        dey
        bpl :-
        clc
        rts
@no:    sec
        rts
asd_sys: .byte "SYS:"
asd_t:  .byte "APPAPPS/ACCACCS/DOCDOCS/LIBLIBS/"
        .byte "MUSMUSIC/SNDSOUNDS/MANHELP/PICPICTURES/MOVMOVIES/", 0
        .assert * - ASW <= 256, error, "ASLIB3: more than a page"
        .segment "RXLIB"
        .endif

; rx_mount and what only it uses are not in RXLIB: it runs once, at
; xdos64's start, from where xdos64 was loaded (with RXLIB already in its
; window, which it calls), and it is what keeps RXLIB in the REU; then
; it is not needed again, so the code kept in the REU is a page shorter

        .segment "CODE"

; rx_mount: the EBR read from the REU's last page, or a new one made. The
; caller puts a partition table at rx_tab (4 x 16 bytes, as in the EBR)
; and A = 1 to use it (the command line), 0 only if there is no EBR yet
; (the default). Back: rx_tab the table in use; A = 1 if XDOS's blocks were
; kept, 0 new, $80 no XDOS partition (xdos64 then leaves the REU alone).
rx_mount:
        sta rx_force
        lda #0
        sta rx_ok
        sta rxc_ok              ; (the stub: none until it is kept)
        lda CAP_MACH
        and #CM_REU
        bne :+
        sec
        rts
:       jsr rx_ebr
        lda #$91                ; REU -> C64
        jsr rx_dma
        ldx #4
:       lda RX_EBR,x
        cmp rx_sig,x
        bne @new
        dex
        bpl :-
        lda rx_force            ; there: its table, unless one is given
        .if XDOS_EMBED
        beq @keep
        .else
        bne :+                  ;  or it is the old default (0.23's: XDOS
        jsr rx_old              ;  the top bank alone; the new one then;
        .if SU_ON               ;  or 0.24's, XDOS alone where the default
        beq :+                  ;  puts it: SUSPEND added, 0.28)
        jsr rx_up
        .endif
        bne @keep
:
        .endif
        jsr rx_xdos             ; XDOS where it was (none: $FFFF)
        bcc :+
        lda #$FF
        sta rx_p0
        sta rx_p0+1
:       ldx #3
:       lda rx_p0,x
        sta rx_o0,x
        dex
        bpl :-
        jsr rx_tabin
        jsr rx_xdos
        bcs @clr
        ldx #3                  ; the same place: the blocks stay
:       lda rx_p0,x
        cmp rx_o0,x
        bne @clr
        dex
        bpl :-
@keep:  lda RX_EBR+7             ; kept with this layout (RX_RES)?
        cmp #RX_RES
        bne @clr
        lda #1
        bne @go
@new:   lda #0                  ; a new EBR: the signature, the table
        tax
:       sta RX_EBR,x
        inx
        bne :-
        ldx #4
:       lda rx_sig,x
        sta RX_EBR,x
        dex
        bpl :-
        jsr rx_tabin
@clr:   lda #0                  ; no blocks
        ldx #B_TAB
:       sta RX_EBR,x
        inx
        bne :-
@go:    sta rx_kept
        lda #0                  ; no frames (a fresh core: none to go
        sta RX_EBR+SW_CNT       ;  back to)
        lda #RX_RES
        sta RX_EBR+7
        jsr rx_xdos
        bcs @noxd
        lda rx_p0               ; the code's pages: XDOS's first, in one
        ldx rx_p0+1             ; bank (the next one's first when they
        cmp #$100-RX_RES        ; would not fit in this one)
        bcc :+
        inx
        lda #0
:       sta rxc_pg
        stx rxc_pg+1
        cpx rx_p1+1             ; their last inside XDOS's partition?
        bcc @fit
        bne @noxd
        clc
        adc #RX_RES-1
        cmp rx_p1
        beq @fit
        bcs @noxd
@fit:   lda rx_kept
        bne :+
        lda rxc_pg              ; no blocks: the next free page is the
        clc                     ; one after the code's
        adc #RX_RES
        sta RX_EBR+5
        lda rxc_pg+1
        sta RX_EBR+6
:       inc rx_ok
        lda rxc_pg              ; the code into the REU, for the stub
        sta rx_rp
        lda rxc_pg+1
        sta rx_rp+1
        lda #>RXW
        sta rx_c64
        lda #RX_CODE
        sta rx_n
        lda #$90
        jsr rx_dma
        inc rxc_ok
        .if SU_ON
        jsr su_mount            ; SULIB after the REU clip (RX_SU)
        .endif
        .if AS_ON
        jsr as_mount            ; ASLIB, the assigns' table
        .endif
        .if XDOS_EMBED
        jmp @save
        .else
        jsr rx_save
        jsr xc_mount
        .if XD_FULL             ; (XDOS64S: no effects)
        jsr fx_mount
        .endif
        jmp @tab
        .endif
@noxd:  lda #$80
        sta rx_kept
@save:  jsr rx_save
@tab:   ldx #P_END-P_TAB-1      ; the table in use, back to the caller
:       lda RX_EBR+P_TAB,x
        sta rx_tab,x
        dex
        bpl :-
        lda rx_kept
        clc
        rts

        .if !XDOS_EMBED         ; (CLI's core: xdos64's boot does it)
; rx_old: Z set when the EBR's table is xdos64 0.23's default, XDOS the
; top bank alone (CAP_REU:00 to CAP_REU:FE), no other partition
rx_old: ldx #P_END-P_TAB-1
@l:     lda #0
        cpx #4
        bcs :+
        lda rx_xname,x
:       cpx #13
        beq @b
        cpx #15
        bne :+
@b:     lda CAP_REU
:       cpx #14
        bne :+
        lda #$FE
:       cmp RX_EBR+P_TAB,x
        bne @r
        dex
        bpl @l
        lda #0
@r:     rts
        .endif

        .if SU_ON
; rx_up: Z set when the default (rx_tab) has a second partition (SUSPEND)
; and the EBR's table is its first alone (0.24-0.27's default)
rx_up:  lda rx_tab+16
        beq @no
        ldx #15
:       lda rx_tab,x            ; (rx_tab: the EBR's P_TAB to P_END)
        cmp RX_EBR+P_TAB,x
        bne @r
        dex
        bpl :-
        lda RX_EBR+P_TAB+16
        ora RX_EBR+P_TAB+32
        ora RX_EBR+P_TAB+48
@r:     rts
@no:    lda #1
        rts
        .endif

        .if SU_ON
; su_mount: SULIB (its image at __SULIB_LOAD__) into the REU at RX_SU,
; through FX_TMP (rx_dma moves whole pages)
su_mount:
        .if DEV_NMI             ; (DNLIB first, the same way)
        lda #<__DNLIB_LOAD__
        ldx #>__DNLIB_LOAD__
        ldy #<__DNLIB_SIZE__
        sty cnt
        ldy #>__DNLIB_SIZE__
        sty cnt+1
        ldy #RX_DN
        sty rx_rp
        ldy #DN_PAGES
        jsr @put
        .import __DNLIB_LOAD__, __DNLIB_SIZE__
        .endif
        lda #<__SULIB_LOAD__
        ldx #>__SULIB_LOAD__
        ldy #<__SULIB_SIZE__
        sty cnt
        ldy #>__SULIB_SIZE__
        sty cnt+1
        ldy #RX_SU
        sty rx_rp
        ldy #SU_PAGES
@put:   sty rx_n
        ldy #<FX_TMP
        sty dst
        ldy #>FX_TMP
        sty dst+1
        jsr copy
        lda rxc_pg
        clc
        adc rx_rp
        sta rx_rp
        lda rxc_pg+1
        sta rx_rp+1
        lda #>FX_TMP
        sta rx_c64
        lda #$90
        jmp rx_dma
        .import __SULIB_LOAD__, __SULIB_SIZE__
        .endif

        .if AS_ON
; as_mount: ASLIB (its image at __ASLIB_LOAD__) into the REU at RX_ASC;
; the assigns' table (RX_AS) kept, or made anew (the given ones alone)
; when the blocks are (rx_kept 0) or its header is not as_def's
as_mount:
        ldx #<__ASLIB_LOAD__
        ldy #>__ASLIB_LOAD__
        jsr @img
        lda #$90
        ldx #>FX_TMP
        ldy #RX_ASC
        jsr as_pdma
        ldx #<__ASLIB3_LOAD__   ; the folders' page
        ldy #>__ASLIB3_LOAD__
        jsr @img
        lda #$90
        ldx #>FX_TMP
        ldy #RX_ASF
        jsr as_pdma
        lda #$91                ; the table, as it is
        ldx #>AS_OLD
        ldy #RX_AS
        jsr as_pdma
        ldx #<(__ASLIB2_LOAD__ - AS_END) ; the new one: ASLIB2 at AS_END,
        ldy #>(__ASLIB2_LOAD__ - AS_END) ;  zeros before it
        jsr @img
        ldx #AS_END-1
        lda #0
:       sta FX_TMP,x
        dex
        cpx #$FF
        bne :-
        ldx #3
        lda rx_kept
        beq @def
:       lda AS_OLD-1,x          ; ("AS", the version)
        cmp as_def-1,x
        bne @def
        dex
        bne :-
        lda #<(AS_OLD+AS_FIRST)
        ldy #>AS_OLD
        bne :+
@def:   lda #0                  ; (no home's path there before)
        sta AS_OLD+AS_HOME
        lda #<as_defe
        ldy #>as_defe
:       sta ptr
        sty ptr+1
        ldx #2
:       lda as_def,x
        sta FX_TMP,x
        dex
        bpl :-
; SYS: (while it is the system's drive, AS_SYS) with home's path, when the
; shell's drive has it (HOME, common/home.inc: RUN64 set it); a path put
; here before (the header's byte AS_HOME) taken out when not
        lda #0
        ldy k_shdev
        cpy HM_DRV
        bne :+
        ldy HM_MARK
        cpy #HM_SET
        bne :+
        lda #1
:       sta FX_TMP+AS_HOME
        ora AS_OLD+AS_HOME
        sta sys_new
        ldx #AS_FIRST           ; the entries over, one by one
@en:    ldy #0
        lda (ptr),y
        bne :+
        jmp @w
:       and #AS_LMAX
        sta cnt
        iny
        lda (ptr),y             ; (AS_DEV)
        cmp #AS_SYS
        bne @cp
        lda sys_new
        beq @cp
        ldy #AS_TXT             ; ("SYS:" and no other name)
:       lda (ptr),y
        cmp as_sys-AS_TXT,y
        bne @cp
        iny
        cpy #AS_TXT+4
        bne :-
        stx @l+1
        ldy #0
:       lda as_syse,y           ; the entry without a path
        sta FX_TMP,x
        inx
        iny
        cpy #AS_TXT+4
        bne :-
        lda FX_TMP+AS_HOME
        beq @sn
        lda #'/'
        sta FX_TMP,x
        inx
        sta FX_TMP,x
        inx
        ldy #0
:       cpy HM_LEN
        beq @sn
        lda HM_PATH,y
        sta FX_TMP,x
        inx
        iny
        bne :-
@sn:    txa                     ; its length
        sec
        sbc @l+1
@l:     sta FX_TMP              ; (changed: the entry's place)
        jmp @nx
@cp:    ldy #0
:       lda (ptr),y
        sta FX_TMP,x
        inx
        iny
        cpy cnt
        bne :-
@nx:    lda ptr
        clc
        adc cnt
        sta ptr
        bcc :+
        inc ptr+1
:                               ; (never over: SYS: grew, the table full)
        ldy #0
        lda (ptr),y
        and #AS_LMAX
        sta cnt
        txa
        clc
        adc cnt
        cmp #AS_END
        bcs :+
        jmp @en
:       lda #0
        sta FX_TMP,x
@w:     lda #$90
        ldx #>FX_TMP
        ldy #RX_AS
        jmp as_pdma
@img:   stx ptr                 ; a page from X/Y to FX_TMP
        sty ptr+1
        ldy #0
:       lda (ptr),y
        sta FX_TMP,y
        iny
        bne :-
        rts
AS_OLD  = FX_TMP + $100
        .assert HM_MAX+2+AS_TXT+4 <= AS_LMAX, error, "SYS:: home's path"
        .import __ASLIB_LOAD__, __ASLIB2_LOAD__, __ASLIB3_LOAD__
; the table's start: the header ("AS", its version), and the given ones:
; PROG (the program's drive) and SYS (the system's)
as_def: .byte "AS", AS_VER
as_defe: .byte AS_TXT+5, AS_PROG, "PROG:"
as_syse: .byte AS_TXT+4, AS_SYS
as_sys: .byte "SYS:", 0
        .endif

; rx_tabin: the caller's table into the EBR
rx_tabin:
        ldx #P_END-P_TAB-1
:       lda rx_tab,x
        sta RX_EBR+P_TAB,x
        dex
        bpl :-
        rts

        .if !XDOS_EMBED
; xc_mount: the program cache, empty: its block (CACHE, XC_PAGES pages,
; where it was if the EBR has it) and the list, with the code into the
; REU again (the list is the code's last page). No room: no cache
XC_PAGES = 80                   ; 20 KB: PREFS, CHOOSE, INFO; XDOS in two
XC_BIG   = 128                  ;  banks (an REU of 256 KB or more): 32 KB,
        .assert XC_BIG <= 128, error, "XC_BIG"  ; so MIDIPLAY too (at most
                                ;  128: xc_put adds pages in a byte)
xc_mount:
        ldx #0                  ; the list: empty
        txa
:       sta RX_LIST,x
        inx
        bne :-
        lda #32
        sta RX_LIST+XL_SLOT
        ldx #4
:       lda xc_bname,x
        sta rx_name,x
        dex
        bpl :-
        lda #5
        sta rx_nlen
        lda #0                  ; (what is at $0800 now: nothing kept)
        sta rx_start
        sta rx_end
        lda #>MEM_TPA
        sta rx_start+1
        lda #XC_PAGES
        ldx rx_p0+1             ; (two banks: the big one)
        cpx rx_p1+1
        bcs @sz
        lda #XC_BIG
@sz:    sta @n+1
        clc
        adc #>MEM_TPA
        sta rx_end+1
        jsr rx_put
        bcc :+
        lda @n+1                ; no room: the small one, or none
        cmp #XC_PAGES
        beq @none
        lda #XC_PAGES
        bne @sz
:
        jsr rx_find             ; its first page, from its entry
        lda RX_EBR+E_PAGE,x
        sta RX_LIST+XL_PG
        lda RX_EBR+E_PAGE+1,x
        sta RX_LIST+XL_PG+1
@n:     lda #0                  ; (patched: @sz)
        sta RX_LIST+XL_N
@none:  ldx #B_TAB              ; the pinned programs ("^NAME"): stale
@pin:   lda RX_EBR+E_NLEN,x     ;  (their start 0), so loaded from the
        beq :+                  ;  disk again, and pinned again in their
        lda RX_EBR,x            ;  place
        cmp #'^'
        bne :+
        lda #0
        sta RX_EBR+E_START+1,x
:       txa
        clc
        adc #24
        tax
        cpx #B_END
        bne @pin
        jsr rx_save
        lda rxc_pg              ; the code, with the list
        sta rx_rp
        lda rxc_pg+1
        sta rx_rp+1
        lda #>RXW
        sta rx_c64
        lda #RX_CODE
        sta rx_n
        lda #$90
        jmp rx_dma
xc_bname: .byte "CACHE"

; fx_mount: the effects' part (xdos/fxpart.s, made relocatable by
; tools/fxreloc.py) kept in the REU as the block FX, for fx_get: copied to
; a page first (rx_put moves whole pages)
        .if XD_FULL
FX_TMP = $6000                  ; (free while xdos64 starts, above its BSS)
fx_mount:
        lda #<fx_img
        ldx #>fx_img
        ldy #<FX_TMP
        sty dst
        sty rx_start
        ldy #>FX_TMP
        sty dst+1
        sty rx_start+1
        ldy #<FX_IMG_N
        sty cnt
        sty rx_end
        ldy #>FX_IMG_N
        sty cnt+1
        jsr copy
        lda #>(FX_TMP+FX_IMG_N)
        sta rx_end+1
        ldx #1
:       lda fx_bname,x
        sta rx_name,x
        dex
        bpl :-
        lda #2
        sta rx_nlen
        jmp rx_put
fx_img: .incbin "fxpart.bin"
FX_IMG_N = * - fx_img
        .assert <FX_TMP = 0, error, "FX_TMP: on a page"
        .endif
        .endif

rx_force: .byte 0
rx_kept:  .byte 0
        .if AS_ON
sys_new:  .byte 0                 ; (as_mount) SYS:'s path made anew
        .endif
rx_o0:    .res 4                ; XDOS's partition, as it was


        .if !XDOS_EMBED
        .segment "ULTLIB"
xs_six:   .byte 6
ntsc:     .byte 0
sv_start: .res 3
sv_wave:  .res 3
sv_flo:   .res 3
sv_fhi:   .res 3
sv_slo:   .res 3
sv_shi:   .res 3
sv_dur:   .res 3
sv_ad:    .res 3
sv_sr:    .res 3
sv_pw:    .res 3
sv_loop:  .res 3
sv_lcnt:  .res 3
sv_next:  .res 3
sv_idle:  .res 3
tmp_sid:  .res 1
tmp_sv:   .res 1

        .if XD_FULL             ; (XDOS64S: none)
; ---------------------------------------------------------------------------
; The crash record (API 10; at the library's end, after the sound
; driver's state; FBLINE's FB_KEEP is under the I/O now, it ran over $E800-; docs/XDOS.md, The crash record; the user,
; 2026-12-18: "when a program is started, it could store information about
; that in the REU. if the system crashes or is reset, this can be found").
; Two fixed pages in the REU after the REU's code and its window (RX_CR:
; rxc_pg + 19, + 20): the record of the program started last (CR_..., in
; ultapi.inc) and a log of 8 that did not come back (32 bytes each: the
; record's first 32 as they were). Written by DMA straight from where the
; bytes are (BUF, KEEP), a few bytes each time: no buffer but cr_buf.
;
; cr_start: from xc_get (cr_go: the nucleus's xl_load, the library there):
; a program run (k_err $FF; FNADR FNLEN FA its name) is recorded as
; running. Called from RXLIB, not through the stub: the cache works as
; before when a program has overwritten the library. A record that says running already: a
; program that ran another through the launcher (GETINFO's RUN), not
; lost; but when the one run now is RUN64, XDOS64 or the shell (KEEP's
; k_shname), a boot or a shell's start: the one before did not come back
; (cr_look). The shell itself is not recorded (a reset in Bench or CLI is
; no crash; and a program quits to it through xl_shell, with k_err set)
cr_start:
        .if DEV_NMI
        jsr dn_arm              ; (RESTORE's dump: again after RESTOR)
        .endif
        lda k_err
        cmp #$FF
        bne @r
        jsr cr_get
        bcc :+
@r:     rts
:       ldx #t_cr64-t_crn       ; RUN64, XDOS64: a boot
        jsr cr_end
        beq @boot
        ldx FNLEN               ; XDOS64, or a build of it (XDOS64O,
        stx cr_l                ;  XDOS64S: its letter not compared)
        ldy FNLEN
        dey
        lda (FNADR),y
        cmp #'A'
        bcc :+
        dec FNLEN
:       ldx #t_crx-t_crn
        jsr cr_end
        php
        ldx cr_l
        stx FNLEN
        plp
        beq @boot
        lda k_shlen             ; the shell
        beq @rec
        cmp #17
        bcs @rec
        sta cr_a
        ldx #0
        jsr cr_endx
        bne @rec
        jsr cr_look             ; (a shell: not recorded)
        jmp @on
@boot:  jsr cr_look
@rec:   inc cr_buf+CR_COUNT
        bne :+
        inc cr_buf+CR_COUNT+1
:       lda #CRS_RUN
        sta cr_buf+CR_STATE
        ldx #2
:       lda TIME,x
        sta cr_buf+CR_TIME,x
        dex
        bpl :-
        lda FA
        sta cr_buf+CR_DRIVE
        ldy FNLEN
        cpy #17
        bcc :+
        ldy #16
:       sty cr_buf+CR_NLEN
:       dey
        bmi :+
        lda (FNADR),y
        sta cr_buf+CR_NAME,y
        bne :-                  ; (always: a name has no $00)
:       jsr cr_puth
        lda #CR_KEEP            ; KEEP as it is now, after the header
        ldx #<KEEP
        ldy #>KEEP
        jsr cr_at
        lda #47
        sta REU_LEN
        lda #$90
        sta REU_CMD
@on:    rts

; cr_back: from rx_shell (cr_go: the nucleus's xl_shell, a program has
; ended): the record says so, with how (k_err)
cr_back:
        jsr cr_get
        bcs @on
        lda cr_buf+CR_STATE
        cmp #CRS_RUN
        bne @on
        lda #CRS_BACK
        sta cr_buf+CR_STATE
        lda k_err
        sta cr_buf+CR_HOW
        jmp cr_puth
@on:    rts

; xs_crask: A = CRA_..., X/Y the caller's buffer. CRA_LOOK (xdos64's
; start): a record that says running is a start that did not come back:
; logged. Then (CRA_TELL too) carry clear when the last one logged is not
; told yet, its 32 bytes to X/Y (CRA_TELL: now told: Bench's, to 0.81).
; CRA_LOG: the log's page to X/Y; CRA_REC: the record (CR_N); CRA_CLEAR:
; the log emptied; CRA_DONE: a running one marked back (a program that
; leaves the shell on purpose: PREFS's REBOOT). Carry set: no record
xs_crask:
        sta cr_a
        stx uci_ptr             ; (the stub keeps $FB-$FC)
        sty uci_ptr+1
        jsr cr_get
        bcs @r
        lda cr_a
        cmp #CRA_LOG
        bcs @more
        cmp #CRA_LOOK           ; (CRA_TELL: told only, not looked: the
        bne :+                  ;  shell's start is not recorded, the one
        jsr cr_look             ;  before logged by then)
:       lda cr_buf+CR_TELL
        beq @no
        ldy #31
:       lda cr_buf,y
        sta (uci_ptr),y
        dey
        bpl :-
        lda cr_a                ; CRA_TELL: said
        beq @ok
        lda #0
        sta cr_buf+CR_TELL
        jsr cr_puth
@ok:    clc
@r:     rts
@no:    sec
        rts
@more:  cmp #CRA_CLEAR
        bcs @set
        lsr a                   ; CRA_LOG (2): the log's page, 256 bytes;
        lda #0                  ;  CRA_REC (3): the record, CR_N
        ldx #CR_N
        bcs :+
        inc cr_pg
        ldx #0
:       pha
        txa
        pha
        lda #0
        ldx uci_ptr
        ldy uci_ptr+1
        jsr cr_at
        pla
        sta REU_LEN
        bne :+
        inc REU_LEN+1           ; (0: a whole page)
:       pla
        lda #$91
        sta REU_CMD
        clc
        rts
@set:   bne @done
        lda #0                  ; CRA_CLEAR
        sta cr_buf+CR_NEXT
        sta cr_buf+CR_LOGN
        sta cr_buf+CR_TELL
        beq @put
@done:  lda cr_buf+CR_STATE     ; CRA_DONE
        cmp #CRS_RUN
        bne @put
        lda #CRS_BACK
        sta cr_buf+CR_STATE
        lda #$FE                ; (left on purpose)
        sta cr_buf+CR_HOW
@put:   jsr cr_puth
        clc
        rts

; cr_look: a record that says running: lost (CRS_LOST, to be told), its
; first 32 bytes to the log at CR_NEXT
cr_look:
        lda cr_buf+CR_STATE
        cmp #CRS_RUN
        bne cr_r
        lda #CRS_LOST
        sta cr_buf+CR_STATE
        lda #1
        sta cr_buf+CR_TELL
        lda cr_buf+CR_NEXT
        and #7
        tax
        inx
        txa
        and #7
        sta cr_buf+CR_NEXT
        dex
        txa
        asl a
        asl a
        asl a
        asl a
        asl a
        inc cr_pg               ; (the log's page)
        jsr cr_buf32
        lda #$90
        sta REU_CMD
        lda cr_buf+CR_LOGN
        cmp #8
        bcs cr_puth
        inc cr_buf+CR_LOGN
; cr_puth: cr_buf, the record's first 32 bytes, back to the REU
cr_puth:
        lda #0
        jsr cr_buf32
        lda #$90
        sta REU_CMD
cr_r:   rts

; cr_get: the record's first 32 bytes to cr_buf, carry clear (made new
; when it has no "CR": the first time, or after another layout); carry
; set: no REU's code here (no REU, or not set up)
cr_get: lda rxc_ok
        beq @no
        lda #0
        sta cr_pg
        jsr cr_buf32
        lda #$91
        sta REU_CMD
        lda cr_buf
        cmp #'C'
        bne @new
        lda cr_buf+1
        cmp #'R'
        beq @ok
@new:   ldx #31
        lda #0
:       sta cr_buf,x
        dex
        bpl :-
        lda #'C'
        sta cr_buf
        lda #'R'
        sta cr_buf+1
@ok:    clc
        rts
@no:    sec
        rts

; cr_buf32: the REU's registers for cr_buf and 32 bytes at A in the page
; cr_pg (0 the record, 1 the log; set back to 0); cr_at: the same for the
; C64's X/Y, the length not set (0, 1)
cr_buf32:
        ldx #<cr_buf
        ldy #>cr_buf
        jsr cr_at
        lda #32
        sta REU_LEN
        rts
cr_at:  sta REU_ADDR
        stx REU_C64
        sty REU_C64+1
        lda rxc_pg
        clc
        adc #RX_CR
        adc cr_pg
        sta REU_ADDR+1
        lda rxc_pg+1
        sta REU_BANK
        lda #0
        sta cr_pg
        sta REU_LEN+1
        sta REU_ACR
        rts

; cr_end: Z set when the name run (FNADR, FNLEN) ends in t_crn's name X
; (its length, then its letters); cr_endx: in cr_a letters at k_shname
; (X 0), or at t_crn + X + 1 (X > 0 ... from cr_end)
cr_end: lda t_crn,x
        sta cr_a
        inx
        txa
        clc
        adc #<t_crn
        sta uci_ptr
        lda #>t_crn
        adc #0
        sta uci_ptr+1
        bne cr_cmp
cr_endx:
        lda #<k_shname
        sta uci_ptr
        lda #>k_shname
        sta uci_ptr+1
cr_cmp: lda FNLEN               ; the name's last cr_a letters
        sec
        sbc cr_a
        bcc @no
        tax                     ; (where they start in the name)
        ldy #0
@c:     cpy cr_a
        beq @r                  ; (Z set: all equal)
        txa
        pha
        tya
        pha
        txa
        tay
        lda (FNADR),y
        sta cr_c
        pla
        tay
        pla
        tax
        lda (uci_ptr),y
        cmp cr_c
        bne @r
        inx
        iny
        bne @c
@no:    lda #1                  ; (Z clear)
@r:     rts
t_crn:
t_cr64: .byte 5, "RUN64"
t_crx:  .byte 6, "XDOS64"

cr_c:   .byte 0
cr_buf: .res 32                 ; the record's first 32 bytes
        .assert CR_N = 79, error, "cr_rec: CR_N"
cr_pg:  .byte 0
cr_a:   .byte 0
cr_l:   .byte 0                 ; (cr_start: FNLEN kept)
        .endif


; ---------------------------------------------------------------------------
; RESTORE (SU_ON; docs/SUSPEND.md, The key): NMINV -> DN_TR (the nucleus)
; -> BRK -> dn_brk, the KERNAL out. CTRL held: the suspend (SULIB, from
; the REU: su_in), unless the PC is in the core ($CD00-$CFFF: the stub,
; xl_load, the launcher; an xdos64 call's window is borrowed then); back
; here only when SULIB refuses. Else (DEV_NMI) the crash dump: while the
; crash record says a program runs, the I/O to $DBFF (bank B+1, pages
; 1-12), the 64 KB (bank B, the ROMs out), the header "taken by RESTORE"
; (CDW_NMI; common/crashdump.inc); the registers are on the stack at
; CDH_LOST's first byte. Then on to the KERNAL's NMI with A X Y and the
; CPU port as they were (RUN/STOP + RESTORE as before), by STA $01, PLA,
; RTI written below the stack's top
        .if DN_ON
        .if DEV_NMI
        .segment "DNLIB"        ; (the dump's own code: in the REU, below)
        jmp dn_dump
        .include "crashdump.inc"
        .segment "ULTLIB"
        .endif

DN_PUSHED = 7                   ; $01 Y X A, the BRK's P PCL PCH

; dn_arm: (DEV: from cr_start, a program starts, after a RESTOR) NMINV to
; the trampoline again when it is the KERNAL's (the trampoline and $FFFE
; stay); SULIB's SUA_ARM does it all, by the program's letters
        .if DEV_NMI
dn_arm: lda NMINV+1
        cmp #>NMI_KERNAL
        bne :+
        lda #<DN_TR
        sta NMINV
        lda #>DN_TR
        sta NMINV+1
:       rts
        .endif

        .if SU_ON
; su_arm: (the launcher's load done: xw_get, xw_put) SULIB's SUA_ARM: CTRL
; + RESTORE armed unless the program's # letters say C, N or H. A, X, Y
; kept (through su_ask: xs_a, xs_x, xs_y are the stub's, the call's
; answer read from A, X, Y)
su_arm: php
        pha
        txa
        pha
        tya
        pha
        lda xs_a                ; (the stub's xs_a, xs_x, xs_y: the call's
        pha                     ;  answer, kept)
        lda xs_x
        pha
        lda xs_y
        pha
        lda #SUA_ARM
        sta xs_a
        jsr su_ask
        pla
        sta xs_y
        pla
        sta xs_x
        pla
        sta xs_a
        pla
        tay
        pla
        tax
        pla
        plp
        rts

; su_ask: SULIB's calls (API 14: SUA_LIST, SUA_DROP, SUA_RESUME): X/Y kept
; for it, the window kept, SULIB in, its SU_ASK, the window back (as
; xr_call does RXLIB's)
su_ask: stx su_x
        sty su_y
        lda rxc_ok
        bne :+
        jmp xr_no
:       jsr su_in
        lda #<SU_ASK
        sta xr_k+1
        lda #>SU_ASK
        sta xr_k+2
        jmp xr_ka

; su_in: the window kept (RX_CODE: where a call keeps it), SULIB's pages
; (RX_SU) into it
su_in:  ldx #RX_CODE
        lda #$90
        jsr xs_dma
        ldx #RX_SU
        ldy #SU_PAGES
        lda #$91
        jmp xs_dma2
        .endif

        .if DN_ON
su_back: ldx #RX_CODE           ; the window as it was
        lda #$91
        jmp xs_dma
        .endif

; dn_brk: the RAM's IRQ and BRK vector: the trampoline's BRK is dn_nmi,
; anything else an RTI (as ult_rti)
dn_brk: pha
        txa
        pha
        tsx
        lda STACK+5,x           ; (X, A, then the BRK's P, PCL, PCH)
        cmp #>DN_PC
        bne @rti
        lda STACK+4,x
        cmp #<DN_PC
        beq dn_nmi
@rti:   pla
        tax
        pla
        rti

dn_nmi: cld
        tya
        pha
        lda R6510               ; the CPU port as it was: the RORs undone
        asl a                   ;  (its bit 0 now bit 7; bit 1 set: the
        asl a                   ;  KERNAL was in)
        ora #2
        bit R6510
        bpl :+
        ora #1
:       pha                     ; the stack: $01 Y X A, the BRK's 3, the NMI's
        sta dn_o
        tsx
        stx dn_s
        lda #$35                ; the I/O in
        sta R6510
        .if SU_ON
        lda ENABL               ; (RS-232's NMIs: not a key)
        bne @dump
        lda STACK+DN_PUSHED+3,x ; the NMI's PC: in the core, refused
        cmp #>XLOAD
        bcc :+
        cmp #>MEM_NUCLEUS_END+1
        bcc @dump
:       lda rxc_ok
        beq @dump
        ldx #8                  ; the REU's registers, the program's (su_in
:       lda REU_C64,x           ;  takes them; SULIB keeps them)
        sta su_rs,x
        dex
        bpl :-
        jsr su_in
        jsr SU_TAKE             ; (back only when not taken: A = 0, CTRL
        pha                     ;  not held)
        jsr su_back
        pla
        bne dn_out
        .endif
@dump:
        .if DEV_NMI
        lda rxc_ok              ; DNLIB's pages into the window, kept
        beq dn_out              ;  meanwhile (so in the dump $F100-$F2FF is
        ldx #RX_CODE            ;  DNLIB itself)
        lda #$90
        jsr xs_dma
        ldx #RX_DN
        ldy #DN_PAGES
        lda #$91
        jsr xs_dma2
        jsr RXW
        jsr su_back
        .endif
dn_out: pla                     ; ($01: dn_o)
        pla
        sta dn_y
        pla
        sta dn_x
        pla
        sta dn_a
        pla                     ; (the BRK's 3)
        pla
        pla
        lda #>NMI_KERNAL        ; an RTI's frame for the KERNAL's NMI
        pha
        lda #<NMI_KERNAL
        pha
        lda #$04                ; (I set)
        pha
        lda dn_a                ; A, for the PLA
        pha
        tsx                     ; below them: STA $01, PLA, RTI (the port
        lda #$85                ;  written whole: rotated back by RORs, its
        sta a:STACK-3,x         ;  bit 3 took the cassette's sense line, 1,
        lda #R6510              ;  and the next RESTORE's trampoline left
        sta a:STACK-2,x         ;  the KERNAL in: its BRK a warm start)
        lda #$68                ; (a: not the zero page's ,X)
        sta a:STACK-1,x
        lda #$40
        sta STACK,x
        dex
        dex
        dex
        stx dn_j
        lda #>STACK
        sta dn_j+1
        lda dn_o                ; the CPU port as it was
        ldx dn_x
        ldy dn_y
        jmp (dn_j)

dn_o:   .byte 0                 ; the CPU port as it was
dn_s:   .byte 0                 ; S after the pushes (SULIB's frame)
dn_a:   .byte 0
dn_x:   .byte 0
dn_y:   .byte 0
dn_j:   .word 0
su_x:   .byte 0                 ; (su_ask's X, Y for SULIB)
su_y:   .byte 0
su_rs:  .res 9                  ; the REU's $DF02-$DF0A at the key
        .endif

; ---------------------------------------------------------------------------
; DNLIB (DEV builds): the dump RESTORE takes, kept in the REU (RX_DN) and run
; in the window, as SULIB
        .if DEV_NMI
        .segment "DNLIB"
dn_dump:
        jsr cd_ok               ; xdos64's REU code, an REU
        bcs dn_no
        ldx #DNT_REC            ; the record's first 9: running?
        jsr cd_dma
        lda dn_h
        cmp #'C'
        bne dn_no
        lda dn_h+1
        cmp #'R'
        bne dn_no
        lda dn_h+CR_STATE
        cmp #CRS_RUN
        bne dn_no
        jsr cd_bank             ; Y: B
        bcs dn_no
        ldx #DNT_IO             ; the VIC, the SID, the colour RAM (not
        jsr cd_dma              ;  the CIAs: read, they would change)
        ldx #DNT_ALL            ; the 64 KB: armed, at the write to $FF00
        jsr cd_dma
        lda #$34                ; (RAM everywhere)
        sta R6510
        lda REU_FF00
        sta REU_FF00
        lda #$35
        sta R6510
        ldx #2                  ; the header: "DM", 0, the record's id,
:       lda dn_dm,x             ;  taken by RESTORE, the I/O, the bytes
        sta dn_h,x              ;  it pushed (the registers first)
        dex
        bpl :-
        lda #CDS_TAKEN
        sta dn_h+CDH_STATE
        lda #CDW_NMI
        sta dn_h+CDH_HOW
        lda #CDF_IO
        sta dn_h+CDH_FLAGS
        ldx dn_s
        inx
        stx dn_h+CDH_LOST
        txa
        clc
        adc #DN_PUSHED-1
        sta dn_h+CDH_LOST+2
        lda #>STACK
        sta dn_h+CDH_LOST+1
        sta dn_h+CDH_LOST+3
        ldx #DNT_HDR
        jsr cd_dma
dn_no:  rts
DN_IOPG   = 12                  ; $D000-$DBFF
.macro cdt c64, rb, rp, bank, len, cmd
        .word c64
        .byte rb, rp, bank
        .word len
        .byte cmd
.endmacro
cd_t:
DNT_REC = * - cd_t
        cdt dn_h, 0, 0, CD_REC, 9, $91
DNT_IO  = * - cd_t
        cdt SW_VIC, 0, 1, 1, DN_IOPG*256, $90
DNT_ALL = * - cd_t
        cdt 0, 0, 0, 0, 0, $80
DNT_HDR = * - cd_t
        cdt dn_h, 0, 0, 1, CDH_N, $90
dn_dm:  .byte "DM", 0
dn_h:   .res CDH_N
        .endif

; ---------------------------------------------------------------------------
; SULIB, the suspend's code (docs/SUSPEND.md): kept in the REU (RX_SU, in
; XDOS's first pages, written by rx_mount) and run at RXW, the window, as
; RXLIB is; brought in by su_in (dn_nmi at CTRL + RESTORE, su_ask), the
; window kept meanwhile, so it runs over nothing of the program's.
;
; su_take (CTRL + RESTORE, from dn_nmi; dn_s, dn_o the program's): a
; program running (the crash record CRS_RUN), no refusal, a free slot in
; the partition SUSPEND: the CIAs read (their timers stopped), the VIC,
; the 64 KB to the slot's bank by one DMA (the ROMs and I/O out), the
; window's pages put into it from where su_in kept them; the latches (a
; forced load), the interrupt masks (each timer made to underflow) and
; the raster compare line probed; the header and the colour RAM to the
; slot's pages; the SID silent, the crash record CRS_SUSP, KEEP from its
; copy, then RUN/STOP + RESTORE's way back (RESTOR, IOINIT, CINT, BASIC's
; warm start: the launcher brings the shell). Back only when refused
; (carry set; the border red for a frame when it was a refusal)
;
; su_call (su_ask): SUA_LIST, SUA_DROP, SUA_RESUME. The resume: the header
; read, the machine quieted, the VIC, the colour RAM, the CIAs, then the
; tail (su_tail, patched) written in the dead stack below the program's
; S and into the frame at the same place, so the 64 KB DMA that
; overwrites it leaves the same bytes: it ends with the program's
; registers and an RTI from the NMI's frame
;
; The partition SUSPEND: its first bank the slots' headers and colour RAM
; (5 pages a slot from its first page), each bank after it a frame (whole
; banks: none with the EBR). SU_MAX slots at most
        .if SU_ON
        .segment "SULIB"
SU_TAKE = RXW                   ; (dn_nmi, su_ask: the entries)
SU_ASK  = RXW + 3
        jmp su_take
        jmp su_call

SU_HDR   = RX_EBR - $200        ; the header built or read (a window page)
SU_BNC   = $2000                ; the window's pages, on the way into the
                                ;  frame (the C64's memory is in it then)
SU_EXA   = STACK + $40          ; the way back to the shell (su_exit)
SUH_00   = 32                   ; the header's rest: the CPU's port DDR,
SUH_VIC  = 48                   ;  the VIC's 47,
SUH_RAS  = 96                   ;  the raster compare line (low, bit 8),
SUH_REU  = 98                   ;  the REU's $DF02-$DF0A (9),
SUH_CIA1 = 112                  ;  the CIAs' 16 each (the timers' counters
SUH_CIA2 = 128                  ;  as stopped; 8-11 the latches, 13 the
                                ;  interrupt mask: su_cia),
SUH_KEEP = 144                  ;  the record's KEEP (47: the program's
                                ;  start's, for its next suspend),
SUH_CR   = 192                  ;  the crash record's first 32
SU_TN    = su_tend - su_tail
SU_SMIN  = $48 + SU_TN          ; S at least: the tail fits above KEEP
CIA1     = $DC00
CIA2     = $DD00
su_p1    = $FB                  ; (su_cia; at the key kept in su_zs)
su_p2    = $FD
SU_VIC   = $D000
SU_SID   = $D400
SU_COL   = $D800
.ifndef REU_FF00
REU_FF00 = $FF00
.endif

; su_cia: X = 0 CIA 1, 1 CIA 2: su_p1 at it, su_p2 at its part of the
; header (16 bytes: as the CIA's registers; 8-11 the latches, TA TB, 13
; the interrupt mask, timers A and B). X kept
su_cia: lda #0
        sta su_p1
        txa
        clc
        adc #>CIA1
        sta su_p1+1
        txa
        asl a
        asl a
        asl a
        asl a
        adc #<(SU_HDR+SUH_CIA1)
        sta su_p2
        lda #>SU_HDR
        sta su_p2+1
        rts

; su_rd: the CIA's CRs into the header, its timers stopped (bits 0 and 4
; off), then its ports, DDRs, counters (still now) and SDR
su_rd:  ldy #$0F
:       lda (su_p1),y
        sta (su_p2),y
        and #$EE
        sta (su_p1),y
        dey
        cpy #$0D
        bne :-
        ldy #$0C
        lda (su_p1),y
        sta (su_p2),y
        ldy #7
:       lda (su_p1),y
        sta (su_p2),y
        dey
        bpl :-
        rts

; su_pr: the CIA's latches by a forced load (stopped: the counters become
; them), then which timer interrupts are on: each made to underflow once
; (one-shot, 4), the ICR's bit 7 read
su_pr:  ldy #$0E
:       lda (su_p2),y
        and #$EE
        ora #$10
        sta (su_p1),y
        iny
        cpy #$10
        bne :-
        ldy #7
:       lda (su_p1),y
        pha
        dey
        cpy #3
        bne :-
        ldy #8
:       pla
        sta (su_p2),y
        iny
        cpy #12
        bne :-
        lda #0
        sta su_m
        txa
        pha
        lda #4
        ldx #$0E
        jsr su_ost
        bpl :+
        inc su_m
:       lda #6
        ldx #$0F
        jsr su_ost
        bpl :+
        lda su_m
        ora #2
        sta su_m
:       pla
        tax
        lda su_m
        ldy #$0D
        sta (su_p2),y
        rts
; su_ost: the timer at A (its low byte's register; X its CR) made to
; underflow once: the ICR read after it (N: an interrupt of it is on)
su_ost: tay
        lda #4
        sta (su_p1),y
        iny
        lda #0
        sta (su_p1),y
        ldy #$0D
        lda (su_p1),y
        txa
        tay
        lda #$09
        sta (su_p1),y
:       lda (su_p1),y
        lsr a
        bcs :-
        ldy #$0D
        lda (su_p1),y
        rts

; su_pt: the CIA as in the header, its timers stopped with their counters
; (a latch written while stopped loads the counter), the flags read off;
; its CRs and latches come in the tail
su_pt:  ldy #$0D
        lda #$7F
        sta (su_p1),y
        iny
:       lda (su_p2),y
        and #$EE
        sta (su_p1),y
        iny
        cpy #$10
        bne :-
        ldy #0                  ; (each timer's low byte first)
:       lda (su_p2),y
        sta (su_p1),y
        iny
        cpy #8
        bne :-
        ldy #$0C
        lda (su_p2),y
        sta (su_p1),y
        iny
        lda (su_p1),y
        rts

; su_take: the suspend (above); carry set: refused
su_take:
        .ifdef SU_FAKE                  ; (tests: VICE cannot hold CTRL; bit 2
        lda MEM_P2FREE+1        ;  of vicetest's fake port 1 byte instead)
        tay
        .else
        lda CIA1+2              ; CTRL held? (CIA 1's port A $7F, port B
        pha                     ;  bit 2; the ports and DDRs as they were)
        lda CIA1+3
        pha
        lda CIA1
        pha
        lda #$FF
        sta CIA1+2
        lda #0
        sta CIA1+3
        lda #$7F
        sta CIA1
        lda CIA1+1
        tay
        pla
        sta CIA1
        pla
        sta CIA1+3
        pla
        sta CIA1+2
        .endif
        tya
        and #$04
        beq :+
        lda #0                  ; (not: A = 0, the dump's in DEV)
        sec
        rts
:       ldx #3                  ; (the zero page's 4 bytes: su_cia's)
:       lda su_p1,x
        sta su_zs,x
        dex
        bpl :-
        lda #$91                ; the crash record: a program running?
        jsr su_crx
        lda su_crb
        cmp #'C'
        bne @q
        lda su_crb+1
        cmp #'R'
        bne @q
        lda su_crb+CR_STATE
        cmp #CRS_RUN
        beq @run
@q:     jmp su_q
@nn:    jmp su_no
@run:
        lda LDTND               ; a file open (LDTND 1-10)
        beq :+
        cmp #11
        bcc @nn
:       lda ENABL               ; RS-232
        bne @nn
        lda DRV_BUSY            ; a call in the built-in driver
        and #$10
        bne @nn
        lda CIA2                ; ATN, CLK or DATA out: a bus transfer
        and #$38
        bne @nn
        ldx dn_s                ; the PC in the KERNAL's serial bus code
        lda STACK+9,x
        cmp #<SER_LO
        lda STACK+10,x
        sbc #>SER_LO
        bcc :+
        lda STACK+9,x
        cmp #<SER_HI
        lda STACK+10,x
        sbc #>SER_HI
        bcc @nn
:
        lda dn_o                ; the cassette's motor on
        and #$20
        bne :+
        lda D6510
        and #$20
        bne @nn
:       lda dn_s                ; room for the resume's tail
        cmp #SU_SMIN
        bcc @nn
        jsr su_find
        bcs @nn
        lda RX_EBR+SW_CNT       ; a sw_run frame waiting (READ's EDIT)
        bne @nn
        ldx #0                  ; a free slot
@f:     jsr su_at
        jsr su_h4
        lda su_crb+32
        cmp #'S'
        bne su_got
        lda su_crb+33
        cmp #'U'
        bne su_got
        lda su_crb+32+SUH_STATE
        cmp #SUS_KEPT
        bne su_got
        ldx su_k
        inx
        cpx su_n
        bne @f
su_no:  lda SU_VIC+$20          ; refused: the border red for a frame
        pha
        lda #2
        sta SU_VIC+$20
        jsr su_frame
        pla
        sta SU_VIC+$20
su_q:   lda #1                  ; (refused: no dump)
        sec
        rts
su_got: ldx #0                  ; the header: "SU", the version, kept
        txa
:       sta SU_HDR,x
        inx
        bne :-
        lda #'S'
        sta SU_HDR
        lda #'U'
        sta SU_HDR+1
        lda #SU_VER
        sta SU_HDR+2
        lda #SUS_KEPT
        sta SU_HDR+SUH_STATE
        lda #$91                ; the record's KEEP
        jsr su_ck
        ldx #31                 ; the record (the name from it)
:       lda su_crb,x
        sta SU_HDR+SUH_CR,x
        dex
        bpl :-
        ldx #16
:       lda su_crb+CR_NLEN,x
        sta SU_HDR+SUH_NLEN,x
        dex
        bpl :-
        lda CIA1+$0B            ; the clock (hours first: latched)
        sta SU_HDR+SUH_TOD
        lda CIA1+$0A
        sta SU_HDR+SUH_TOD+1
        lda CIA1+$09
        sta SU_HDR+SUH_TOD+2
        lda CIA1+$08            ; (tenths: free again)
        ldx dn_s                ; the CPU: from the stack
        lda STACK+10,x
        sta SU_HDR+SUH_PC+1
        lda STACK+9,x
        sta SU_HDR+SUH_PC
        lda STACK+8,x
        sta SU_HDR+SUH_S+4      ; (P)
        lda STACK+4,x
        sta SU_HDR+SUH_S+1      ; (A)
        lda STACK+3,x
        sta SU_HDR+SUH_S+2      ; (X)
        lda STACK+2,x
        sta SU_HDR+SUH_S+3      ; (Y)
        stx SU_HDR+SUH_S
        lda dn_o                ; (bits 6-7: no lines)
        and #$3F
        sta SU_HDR+SUH_01
        lda D6510
        sta SU_HDR+SUH_00
        ldx #8                  ; the REU's registers (dn_nmi's su_rs)
:       lda su_rs,x
        sta SU_HDR+SUH_REU,x
        dex
        bpl :-
        ldx #$2E                ; the VIC
:       lda SU_VIC,x
        sta SU_HDR+SUH_VIC,x
        dex
        bpl :-
        ldx #1                  ; the CIAs, their timers stopped
:       jsr su_cia
        jsr su_rd
        dex
        bpl :-
        ldx #3                  ; (the zero page's 4 bytes as they were)
:       lda su_zs,x
        sta su_p1,x
        dex
        bpl :-
        lda #0                  ; the 64 KB, one DMA (armed: at the write
        ldx #6                  ;  to $FF00, all RAM)
:       sta su_rg,x
        dex
        bpl :-
        lda su_fbk
        sta su_rg+4
        lda #$80
        jsr su_go
        lda #$34
        sta R6510
        lda REU_FF00            ; (its RAM byte kept: the frame has it)
        sta REU_FF00
        lda #$35
        sta R6510
        lda rxc_pg              ; the window's pages as su_in kept them,
        clc                     ;  into the frame at RXW
        adc #RX_CODE
        sta su_rg+3
        lda rxc_pg+1
        sta su_rg+4
        ldx #>SU_BNC
        ldy #RX_WIN
        lda #$91
        jsr su_pgs
        lda #>RXW
        sta su_rg+3
        lda su_fbk
        sta su_rg+4
        ldx #>SU_BNC
        ldy #RX_WIN
        lda #$90
        jsr su_pgs
        lda $FFFA               ; (the probes' nested NMIs: an RTI)
        pha
        lda $FFFB
        pha
        lda #<su_rti
        sta $FFFA
        lda #>su_rti
        sta $FFFB
        ldx #1
:       jsr su_cia
        jsr su_pr
        dex
        bpl :-
        pla
        sta $FFFB
        pla
        sta $FFFA
        lda #1                  ; the raster compare line: the line when
        sta SU_VIC+$19          ;  the VIC's flag comes (at most a frame)
        lda #2
        sta su_t
        ldy #0
        lda SU_VIC+$12
        sta su_l
@w:     lda SU_VIC+$19
        lsr a
        bcs @hit
        lda SU_VIC+$12
        cmp su_l
        beq @w
        sta su_l
        dey
        bne @w
        dec su_t
        bne @w
        lda SU_HDR+SUH_VIC+$12  ; (none in 512 lines: as it was read)
        ldx SU_HDR+SUH_VIC+$11
        jmp @ras
@hit:   lda SU_VIC+$12
        ldx SU_VIC+$11
@ras:   sta SU_HDR+SUH_RAS
        txa
        and #$80
        sta SU_HDR+SUH_RAS+1
        jsr su_slot             ; the header, the colour RAM to the slot
        ldx #>SU_HDR
        ldy #1
        lda #$90
        jsr su_pgs
        inc su_rg+3
        ldx #>SU_COL
        ldy #4
        lda #$90
        jsr su_pgs
        jsr su_sid              ; the SID silent
        lda #CRS_SUSP           ; the record: suspended
        sta su_crb+CR_STATE
        lda #$90
        jsr su_crx
        jsr su_crs              ; KEEP as at the program's start
        lda #<KEEP
        sta su_rg
        lda #>KEEP
        sta su_rg+1
        lda #CR_KEEP
        sta su_rg+2
        lda #47
        sta su_rg+5
        lda #$91
        jsr su_go
        ldx #SU_EXN-1           ; RUN/STOP + RESTORE's way back, from the
:       lda su_exit,x           ;  stack's page (the ROMs come in)
        sta SU_EXA,x
        dex
        bpl :-
        ldx #$FF
        txs
        lda #$37
        jmp SU_EXA
su_exit: sta R6510
        jsr RESTOR
        jsr IOINIT
        jsr CINT
        jsr INITCZ              ; (CHRGET: the program's zero page)
        jmp (BWARMV)
SU_EXN = * - su_exit
su_rti: rti

; su_call: su_ask's call A (SUA_...), su_x/su_y its X/Y
su_call:
        cmp #SUA_ARM
        bne :+
        jmp su_arm2
:       pha
        jsr su_find
        pla
        bcc :+
        lda #SUE_PART
        rts
:       cmp #SUA_DROP
        beq su_drop
        bcc :+
        jmp su_resume
:
        lda su_x                ; SUA_LIST: each slot's first SUH_N bytes
        sta su_rg
        lda su_y
        sta su_rg+1
        ldx #0
@l:     jsr su_at
        jsr su_slot
        lda #SUH_N
        sta su_rg+5
        lda #$91
        jsr su_go
        lda su_rg
        clc
        adc #SUH_N
        sta su_rg
        bcc :+
        inc su_rg+1
:       ldx su_k
        inx
        cpx su_n
        bne @l
        lda su_n
        clc
        rts
su_drop:
        ldx su_x                ; SUA_DROP: its state free
        cpx su_n
        bcc :+
        jmp su_bad
:       jsr su_at
su_free:
        jsr su_slot
        lda #<su_zero
        sta su_rg
        lda #>su_zero
        sta su_rg+1
        lda #SUH_STATE
        sta su_rg+2
        lda #1
        sta su_rg+5
        lda #$90
        jsr su_go
        clc
        rts

; su_arm2: SUA_ARM (su_arm: the launcher's load done): the trampoline at
; DN_TR, $FFFE to dn_brk and NMINV to it when the KERNAL's, unless the
; program's # letters (at MEM_TPA) say C, N or H; else NMINV the KERNAL's
; again when ours (a program before armed it; DEV: armed anyway, the dump)
su_arm2:
        jsr rm_ck               ; (what it writes over: asked first)
        lda #'#'
        sta pi_w
        jsr su_ar
        lda #'+'                ; (left '#', tb_go found no program's +H:
        sta pi_w                ;  all at 1 MHz with AUTO, 0.83 and 0.84)
        clc
        rts
su_ar:
        ldx #2
su_al:     stx su_k
        lda #<MEM_TPA
        sta uci_ptr
        lda #>MEM_TPA
        sta uci_ptr+1
        lda su_lt,x
        jsr pi_has
        bcc su_an
        ldx su_k
        dex
        bpl su_al
        dn_put su_tr
        clc
        rts
su_an:
        .if !DEV_NMI
        lda NMINV+1
        cmp #>DN_TR
        bne :+
        lda #>NMI_KERNAL
        sta NMINV+1
        lda #<NMI_KERNAL
        sta NMINV
:
        .endif
        clc
        rts
su_tr:  ror R6510
        ror R6510
        brk
su_lt:  .byte "CNH"

; rm_ck: the program just loaded against what is resident (RES_MEM,
; docs/SYS.md, Memory taken): its # letters KCNHI. One with X knows the
; core (K, C, N, H are its business); one with E is stepped aside for, I
; too. Else the bottom line asks (the KERNAL is out: written and read
; here): Y runs it; N leaves an empty program in its place, so
; the shell comes back
rm_ck:  lda RES_MEM
        sta rm_m
        lda #'X'                ; (pi_w: '+')
        jsr rm_has
        bcs :+
        lda #RM_IO
        and rm_m
        sta rm_m
:       lda #'#'
        sta pi_w
        lda #'E'
        jsr rm_has
        bcs :+
        lda #<~RM_IO
        and rm_m
        sta rm_m
:       ldx #RM_LN-1            ; the letters that hit stay in the line
@l:     stx su_k
        lda rm_lb,x
        and rm_m
        beq @n
        lda rm_tl,x
        jsr rm_has
        ldx su_k
        bcs @n
        inc rm_n
        bne @h
@n:     lda #' '
        sta rm_tl,x
@h:     dex
        bpl @l
        lda rm_n
        beq rm_r
        ldy #RM_TN-1            ; the screen's bottom line, and its colours
:       lda rm_t,y
        and #$3F                ; (its screen code, reversed)
        ora #$80
        sta RM_AT,y
        lda COLOR
        sta RM_AT+$D400,y
        dey
        bpl :-
@k:     lda #$F7                ; Y?
        ldx #$02
        jsr rm_key
        beq @up
        lda #$EF                ; N?
        ldx #$80
        jsr rm_key
        bne @k
        lda #0                  ; an empty program (its link 0)
        sta MEM_TPA+1
        sta MEM_TPA
@up:    lda #0                  ; the keys let go, a while long
        sta CIA1
        ldy #40
:       lda CIA1+1
        cmp #$FF
        bne @up
        dex
        bne :-
        dey
        bne :-
        lda #$7F
        sta CIA1
        ldy #RM_TN-1
        lda #' '
:       sta RM_AT,y
        dey
        bpl :-
rm_r:   rts
rm_has: ldx #<MEM_TPA
        stx uci_ptr
        ldx #>MEM_TPA
        stx uci_ptr+1
        jmp pi_has
rm_key: sta CIA1                ; Z set: the key (A the column, X the bit)
        txa
        and CIA1+1
        rts
RM_AT = $0400 + 24*40
rm_m:   .byte 0                 ; (all as new each time: SULIB is fetched)
rm_n:   .byte 0
rm_lb:  .byte RM_KEEP, RM_CORE, RM_NUC, RM_KERNAL, RM_IO
RM_LN = * - rm_lb
rm_t:   .byte "MEMORY IN USE! RUN IT? Y/N "
rm_tl:  .byte "KCNHI"
RM_TN = * - rm_t

su_bad: lda #SUE_SLOT
        sec
        rts

; su_resume: (above)
su_resume:
        ldx su_x
        cpx su_n
        bcs su_bad
        jsr su_at
        jsr su_slot             ; its header
        ldx #>SU_HDR
        ldy #1
        lda #$91
        jsr su_pgs
        lda SU_HDR
        cmp #'S'
        bne su_bad
        lda SU_HDR+1
        cmp #'U'
        bne su_bad
        lda SU_HDR+SUH_STATE
        cmp #SUS_KEPT
        bne su_bad
        lda SU_HDR+SUH_S
        cmp #SU_SMIN
        bcs :+
        lda #SUE_STACK
        sec
        rts
:       sec                     ; T, the tail's place: S - SU_TN + 1;
        sbc #SU_TN-1            ;  our stack below it
        sta su_jv
        tax
        dex
        txs
        lda #>STACK
        sta su_jv+1
        jsr su_sid              ; quiet: the SID, the VIC's sprites
        lda #0
        sta SU_VIC+$15
        ldx #1                  ; the CIAs
:       jsr su_cia
        jsr su_pt
        dex
        bpl :-
        ldx #$2E                ; the VIC (its $D011 again in the tail,
:       lda SU_HDR+SUH_VIC,x    ;  with the compare line's bit 8)
        sta SU_VIC,x
        dex
        bpl :-
        lda SU_HDR+SUH_RAS
        sta SU_VIC+$12
        jsr su_slot             ; the colour RAM
        inc su_rg+3
        ldx #>SU_COL
        ldy #4
        lda #$91
        jsr su_pgs
        lda SU_HDR+SUH_CIA1+$0D ; the tail: its values
        ora #$80
        sta st_m1
        lda SU_HDR+SUH_CIA2+$0D
        ora #$80
        sta st_m2
        lda SU_HDR+SUH_CIA1+$0E
        and #$EF
        sta st_ca1
        lda SU_HDR+SUH_CIA1+$0F
        and #$EF
        sta st_cb1
        lda SU_HDR+SUH_CIA2+$0E
        and #$EF
        sta st_ca2
        lda SU_HDR+SUH_CIA2+$0F
        and #$EF
        sta st_cb2
        ldx #0                  ; the latches: 8 bytes, 5 apart
        ldy #0
:       lda SU_HDR+SUH_CIA1+8,x
        sta st_l,y
        lda SU_HDR+SUH_CIA2+8,x
        sta st_l+20,y
        tya
        clc
        adc #5
        tay
        inx
        cpx #4
        bne :-
        lda SU_HDR+SUH_VIC+$11
        and #$7F
        ora SU_HDR+SUH_RAS+1
        sta st_d011
        lda SU_HDR+SUH_00
        sta st_00
        lda SU_HDR+SUH_01
        sta st_01
        lda SU_HDR+SUH_S
        clc
        adc #DN_PUSHED
        sta st_s                ; (S at the NMI's frame)
        lda SU_HDR+SUH_S+1
        sta st_a
        lda SU_HDR+SUH_S+2
        sta st_x
        lda SU_HDR+SUH_S+3
        sta st_y
        ldx #8                  ; the REU's registers, and where the tail
:       lda SU_HDR+SUH_REU,x    ;  has them in the stack's page
        sta st_r,x
        dex
        bpl :-
        lda su_jv
        clc
        adc #st_r-su_tail
        sta st_rp
        lda #>STACK
        sta st_rp+1
        ldy su_jv               ; the tail into the stack's page
        ldx #0
:       lda su_tail,x
        sta STACK,y
        iny
        inx
        cpx #SU_TN
        bne :-
        lda #<su_tail           ; and into the frame, at the same place
        sta su_rg
        lda #>su_tail
        sta su_rg+1
        lda su_jv
        sta su_rg+2
        lda #>STACK
        sta su_rg+3
        lda su_fbk
        sta su_rg+4
        lda #SU_TN
        sta su_rg+5
        lda #0
        sta su_rg+6
        lda #$90
        jsr su_go
        jsr su_free             ; the slot free, the record running again
        ldx #31
:       lda SU_HDR+SUH_CR,x
        sta su_crb,x
        dex
        bpl :-
        lda #CRS_RUN
        sta su_crb+CR_STATE
        lda #$90
        jsr su_crx
        lda #$90                ; its KEEP too (a TASKS run since)
        jsr su_ck
        lda #0                  ; the 64 KB back (armed: the tail's write
        ldx #6                  ;  to $FF00)
:       sta su_rg,x
        dex
        bpl :-
        lda su_fbk
        sta su_rg+4
        lda #$81
        jsr su_go
        jmp (su_jv)

; su_tail: runs in the stack's page, below the program's S, and is in the
; frame there too: the 64 KB DMA, then the I/O's last bits and the CPU
su_tail:
        lda #$34                ; all RAM
        sta R6510
        sta REU_FF00            ; (the DMA)
        lda #$35
        sta R6510
        ldx #8                  ; the REU's registers, the program's
st_rp = * + 1
:       lda st_r,x              ; (patched: st_r in the stack's page)
        sta REU_C64,x
        dex
        bpl :-
        lda #$FF
        sta SU_VIC+$19          ; the VIC's flags off
st_m1 = * + 1
        lda #$80                ; the interrupt masks
        sta CIA1+$0D
st_m2 = * + 1
        lda #$80
        sta CIA2+$0D
st_ca1 = * + 1
        lda #0                  ; the timers started together
        sta CIA1+$0E
st_cb1 = * + 1
        lda #0
        sta CIA1+$0F
st_ca2 = * + 1
        lda #0
        sta CIA2+$0E
st_cb2 = * + 1
        lda #0
        sta CIA2+$0F
st_l = * + 1                    ; their latches (running: the counters
        .repeat 4, i            ;  stay)
        lda #0
        sta CIA1+4+i
        .endrepeat
        .repeat 4, i
        lda #0
        sta CIA2+4+i
        .endrepeat
st_d011 = * + 1
        lda #0                  ; the screen, the compare line's bit 8
        sta SU_VIC+$11
st_00 = * + 1
        lda #0
        sta D6510
st_01 = * + 1
        lda #0
        sta R6510
st_s = * + 1
        ldx #0
        txs
st_x = * + 1
        ldx #0
st_y = * + 1
        ldy #0
st_a = * + 1
        lda #0
        rti
st_r:   .res 9                  ; (the REU's registers: su_resume)
su_tend:

; su_find: the partition SUSPEND in the EBR (read to RX_EBR): its first
; page su_hp and bank su_hb, the frames' first bank su_fb, the slots su_n;
; carry set: none (or no whole bank for a frame)
su_find:
        lda #$FF
        sta su_rg+3
        lda CAP_REU
        sta su_rg+4
        ldx #>RX_EBR
        ldy #1
        lda #$91
        jsr su_pgs
        ldx #P_TAB
@p:     stx su_t
        ldy #0
@c:     lda RX_EBR,x
        cmp su_pname,y
        bne @n
        inx
        iny
        cpy #8
        bne @c
        ldx su_t
        lda RX_EBR+12,x
        sta su_hp
        lda RX_EBR+13,x
        sta su_hb
        sta su_fb
        inc su_fb
        lda RX_EBR+14,x         ; the last whole bank
        cmp #$FF
        lda RX_EBR+15,x
        sbc #0                  ; (C clear: one less)
        sec
        sbc su_fb
        bcc @none
        adc #0                  ; (C set: the banks for frames)
        cmp #SU_MAX
        bcc :+
        lda #SU_MAX
:       sta su_n
        lda #256-4              ; at most as many as fit in the first
        sec                     ;  bank, 5 pages each
        sbc su_hp
        ldx #0
:       cpx su_n
        beq @ok
        inx
        sbc #5
        bcs :-
        dex
        stx su_n
@ok:    lda su_n
        beq @none
        clc
        rts
@n:     lda su_t
        clc
        adc #16
        tax
        cpx #P_END
        bne @p
@none:  sec
        rts

; su_at: slot X (su_k): its header's page su_sp (in su_hb), its bank su_fbk
su_at:  stx su_k
        txa
        asl a
        asl a
        adc su_k
        adc su_hp
        sta su_sp
        txa
        clc
        adc su_fb
        sta su_fbk
        rts

; su_slot: the registers' REU part at the slot's header (su_sp, su_hb)
su_slot:
        lda #0
        sta su_rg+2
        sta su_rg+6
        lda su_sp
        sta su_rg+3
        lda su_hb
        sta su_rg+4
        rts

; su_h4: the slot's header's first 4 bytes to su_crb+32
su_h4:  jsr su_slot
        lda #<(su_crb+32)
        sta su_rg
        lda #>(su_crb+32)
        sta su_rg+1
        lda #4
        sta su_rg+5
        lda #$91
        bne su_go

; su_crx: A = the command: the crash record's first 32 bytes, su_crb;
; su_crs: its registers set, the length and command not
su_crx: pha
        jsr su_crs
        lda #32
        sta su_rg+5
        pla
        bne su_go
; su_ck: A = the command: the record's KEEP and the header's SUH_KEEP
su_ck:  pha
        jsr su_crs
        lda #<(SU_HDR+SUH_KEEP)
        sta su_rg
        lda #>(SU_HDR+SUH_KEEP)
        sta su_rg+1
        lda #CR_KEEP
        sta su_rg+2
        lda #47
        sta su_rg+5
        pla
        jmp su_go
su_crs: lda #<su_crb
        sta su_rg
        lda #>su_crb
        sta su_rg+1
        lda #0
        sta su_rg+2
        sta su_rg+6
        lda rxc_pg
        clc
        adc #RX_CR
        sta su_rg+3
        lda rxc_pg+1
        sta su_rg+4
        rts

; su_pgs: A = the command, X the C64's page, Y the pages, the REU's page
; and bank in su_rg+3, +4; su_go: su_rg as it is, A the command
su_pgs: stx su_rg+1
        sty su_rg+6
        ldx #0
        stx su_rg
        stx su_rg+2
        stx su_rg+5
su_go:  pha
        ldx #6
:       lda su_rg,x
        sta REU_C64,x
        dex
        bpl :-
        lda #0
        sta REU_ACR
        pla
        sta REU_CMD
        rts

; su_sid: the SID silent
su_sid: ldx #$18
        lda #0
:       sta SU_SID,x
        dex
        bpl :-
        rts

; su_frame: about one frame (the raster at line 248 twice)
su_frame:
        ldx #2
@a:     lda SU_VIC+$12
        cmp #$F8
        beq @a
@b:     lda SU_VIC+$12
        cmp #$F8
        bne @b
        dex
        bne @a
        rts

su_pname: .byte "SUSPEND", 0
su_zero:  .byte 0
su_rg:  .res 7                  ; the REU's $DF02-$DF08: C64, REU, bank, length
su_crb: .res 36                 ; the crash record's 32 (and a header's 4)
su_hp:  .res 1
su_hb:  .res 1
su_fb:  .res 1
su_n:   .res 1
su_k:   .res 1
su_sp:  .res 1
su_fbk: .res 1
su_t:   .res 1
su_l:   .res 1
su_m:   .res 1
su_jv:  .res 2
su_zs:  .res 4
        .assert * - RXW <= SU_PAGES * 256, error, "SULIB: more than SU_PAGES pages"
        .assert SU_HDR >= *, error, "SULIB: into its header's page"
        .segment "ULTLIB"
        .endif
        .import __ULTLIB_LOAD__, __ULTLIB_RUN__, __ULTLIB_SIZE__
        .endif

        .import __XSTUB_LOAD__, __XSTUB_RUN__, __XSTUB_SIZE__
        .import __XLOAD_LOAD__, __XLOAD_RUN__, __XLOAD_SIZE__
        .import __DRVHDR_LOAD__, __DRVHDR_RUN__, __DRVHDR_SIZE__
        .assert DRV_CORE + __DRVHDR_SIZE__ <= uci_kind, error, "the header and the exchange area"
        .assert __XLOAD_RUN__ = XLOAD, error, "xl_load's place"
        .assert XLOAD + __XLOAD_SIZE__ <= XSIG, error, "xl_load: too long for its place before the stub"
        .import __RXLIB_LOAD__, __RXLIB_RUN__, __RXLIB_SIZE__
        .assert __XSTUB_RUN__ + 2 = XSTUB, error, "the stub's place"
        .if !XDOS_EMBED
        .assert __ULTLIB_RUN__ + __ULTLIB_SIZE__ <= $F200, error, "the library: past $F1FF (SCREEN's parked pages)"
        .assert __ULTLIB_RUN__ + __ULTLIB_SIZE__ <= RXW, error, "the library: into the REU's code's window"
        .endif

        .import __NUCHEAD_LOAD__, __NUCHEAD_SIZE__, __LAUNCH_SIZE__
NUC_SIZE = __NUCHEAD_SIZE__ + __LAUNCH_SIZE__
        .assert NUC_SIZE <= XD_BLD - NUC, error, "the nucleus: up to the build's letter"

