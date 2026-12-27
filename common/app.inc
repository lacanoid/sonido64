; ===========================================================================
; app.inc - a program's start and end: the machine kept and given back,
; its capabilities found, its needs checked (docs/APPS.md; docs/SHELL.md,
; What a program gives back; docs/SYS.md, Capabilities)
;
; A program that takes the screen (its own colours, font, sprites, IRQ,
; sounds) calls sys_init first thing, and jumps to sys_quit to end: it
; returns to whoever ran it (BASIC's SYS: READY., or the shell through
; READY's hook), from any depth of subroutines, as it came. Neither the
; launcher in the tape buffer nor READY's hook ($0300) is touched; no
; RESTOR, IOINIT or CINT.
;
;   jsr sys_init   at the start, before anything is changed:
;                  - keeps the stack pointer (the caller's), VIC-II $D011
;                    $D015 $D018 $D01A $D020 $D021, COLOR, MODE, CINV,
;                    R6510, and the zero page QUIT_ZP_AT.. if defined;
;                  - the capabilities, in CAP_MACH's layout (caps.inc), the
;                    same with or without xdos64: app_caps, and app_known
;                    (which bits were tested: a clear one means "not
;                    known", not "no"). xdos64's CAP_MACH when its nucleus
;                    is there and has tested them (app_xd = 1), else PAL or
;                    NTSC, and with APP_DETECT the C128, JiffyDOS and a REU
;                    (detect.inc: the program gives det_p, 2 bytes of zero
;                    page). With APP_SID2 a second SID too (CM_SID2, its
;                    address in app_sid2): the program includes sidfind.inc
;                    with SID_SECOND and gives what it asks for;
;                  - the needs: the `!` letters of the program's prog_info
;                    (proginfo.inc: PI_NEED_MACH, PI_NEED_CORE, read from
;                    the same text when assembled). One that is tested and
;                    missing: "NEEDS A REU" printed and back to BASIC, the
;                    program not started. R F C turn APP_DETECT on, S needs
;                    APP_SID2. M J P N are not tested yet; APP_NOCHECK = 1
;                    leaves the check out.
;                  All registers used.
;   jmp sys_quit   the end: the keys let go first (at most about a second,
;                  port 1's lines, the mouse's, not counted), then
;                  sys_back, then RTS to the caller of the program's SYS.
;   jsr sys_back   all of it but the keys and the stack: for a program
;                  that goes on with the screen as BASIC knows it (prints
;                  an answer, runs a program: Minibench, CHOOSE).
;
; sys_back, in this order: quit_hook (if QUIT_HOOK), SEI, the SID silent
; (gates off, volume 0; also at QUIT_SID2 if defined), the raster IRQ off
; and acknowledged, CINV back, CIA 1's timer IRQ on, the zero page back,
; the VIC-II registers back (sprites off with $D015), COLOR, then the
; system's colours if KEEP has them (prefs_colours, common/prefs.inc: the
; border, background and COLOR the user chose), MODE, R6510
; (BASIC's ROM back), NDX QTSW INSRT RVS 0, the screen cleared (CLSR),
; the KERNAL's cursor reset: not blinking (BLNSW 1, until BASIC's or the
; shell's input turns it on), not shown (BLNON 0), the colour under it the
; cursor's (GDCOL = COLOR): else a blink seen on the program's screen, or
; one while READY and the shell print, leaves a colour of the program's
; screen as the cursor's (a white cursor in the shell); then CLI, RTS.
;
; Defined before the include (all optional):
;   QUIT_HOOK = 1     call quit_hook (the program's) first, IRQ still on:
;                     its own sound driver silent, the NMI vector, BASIC's
;                     pointers. It may SEI. (With APP_QUITFX, sys_quit's
;                     hook comes after the TV: the IRQ off; don't wait for it.)
;   QUIT_ZP_AT, QUIT_ZP_N   a zero-page range kept and given back (1-255
;                     bytes; KLING: BASIC's $02-$8F)
;   QUIT_SID2 = $D420 a second SID silenced too (fixed address; one found
;                     at run time: in quit_hook)
;   QUIT_DATA = 1     the variables in DATA, not BSS (a program that clears
;                     its BSS after sys_init)
;   APP_QUITFX = $XX00  sys_quit's last step before sys_back (before
;                     quit_hook; the IRQ off after it): the TV switched off (xdos64's fx_quit,
;                     docs/GUI.md, Transitions), in these FX_PAGES (6)
;                     pages lent (free then: not app.inc's code or
;                     variables, the font, the screen; below $A000 or
;                     $C000-$CBFF). 20 bytes; nothing without xdos64 0.19
;                     and an REU, or with the effects off (KD_NOFX).
;   APP_INIT_INIT = 1 sys_init in INIT (KLING: run once, then filebuf)
;   APP_INIT_HI = 1   sys_init (and the needs' check) in HICODE: a full CODE
;   APP_TVOFF = 1     with it, jsr sys_tvoff: the same alone (CHOOSE, before
;                     sys_back)
;   APP_DETECT, APP_SID2, APP_NOCHECK: above
; With FEEDBACK (make FEEDBACK=1, development builds) also app_drv, the
; drive the program came from (FA, 8 if lower), for common/feedback.inc.
; Its code goes where it is included (below $A000 or from $C000: the
; variables too, read after R6510 is back); its variables, 16 bytes and
; QUIT_ZP_N (2 more with APP_SID2), in BSS (or DATA). Needs sys.inc,
; proginfo.inc's prog_info. Registers by its own names (QU_...).
; ===========================================================================

.ifndef CK_MACH
        .include "caps.inc"
.endif
.ifdef APP_QUITFX
  .ifndef ULT_API
ULT_XDOS = 1                    ; (xfq: xdos64's stub)
        .include "ultapi.inc"
  .endif
.endif
.ifdef APP_NOCHECK
APP_CHECK = 0
.else
APP_CHECK = 1
.endif
.if PI_NEED_MACH & (CM_REU | CM_JIFFY | CM_C128)
  .ifndef APP_DETECT
APP_DETECT = 1
  .endif
.endif
.if (PI_NEED_MACH & CM_SID2) && APP_CHECK
  .ifndef APP_SID2
    .error "app.inc: !S needs APP_SID2 (and sidfind.inc with SID_SECOND)"
  .endif
.endif

QU_VIC      = $D000
QU_VIC_IRR  = $D019
QU_VIC_IMR  = $D01A
QU_SID      = $D400             ; voices' control at +4 +11 +18, volume +24
QU_CIA1_PRA = $DC00             ; keyboard columns
QU_CIA1_PRB = $DC01             ; keyboard rows, port 1's lines
QU_CIA1_ICR = $DC0D
QU_NREG     = 6                 ; qu_regs

        .pushseg
.ifdef QUIT_DATA
        .segment "DATA"
.else
        .segment "BSS"
.endif
qu_sp:    .res 1                ; the stack pointer at the program's SYS
qu_vic:   .res QU_NREG          ; the VIC-II's registers (qu_regs)
qu_color: .res 1
qu_mode:  .res 1
qu_cinv:  .res 2
.ifdef C128
qu_r6510: .res 1
.endif
qu_t:     .res 1                ; (the keys: port 1 alone; the needs)
app_caps: .res 1                ; the machine, as CAP_MACH (caps.inc)
app_known: .res 1               ; its bits that were tested
app_xd:   .res 1                ; 1: xdos64's nucleus is there
.ifdef FEEDBACK
app_drv:  .res 1                ; the drive it came from (feedback.inc)
.endif
.ifdef APP_SID2
app_sid2: .res 2                ; the second SID's address (CM_SID2)
.endif
.ifdef QUIT_ZP_AT
qu_zp:    .res QUIT_ZP_N
.endif
        .popseg

; ap_need BIT, TEXT: a needed bit missing (in qu_t): "NEEDS TEXT"
.macro ap_need bit, text
  .if PI_NEED_MACH & bit
        lda #bit
        and qu_t
        beq :+
        lda #text - ap_txt
        bne ap_miss
:
  .endif
.endmacro

.ifdef APP_INIT_HI
        .pushseg                ; (sys_init where there is room)
        .segment "HICODE"
.elseif .defined(APP_INIT_INIT)
        .pushseg                ; (run once, then the program's buffer)
        .segment "INIT"
.endif
sys_init:
        tsx                     ; the caller's: before this JSR (called from
                                ;  a subroutine of the start: add 2 to qu_sp)
        inx
        inx
        stx qu_sp
.ifdef QUIT_ZP_AT
        ldx #0                  ; (up, for more than 128)
:       lda QUIT_ZP_AT,x
        sta qu_zp,x
        inx
        cpx #QUIT_ZP_N
        bne :-
.endif
        ldx #QU_NREG-1
:       ldy qu_regs,x
        lda QU_VIC,y
        sta qu_vic,x
        dex
        bpl :-
        lda COLOR
        sta qu_color
        lda MODE
        sta qu_mode
        lda CINV
        sta qu_cinv
        lda CINV+1
        sta qu_cinv+1
.ifdef C128
        lda R6510
        sta qu_r6510
.else                           ; the ROMs in, also when PATCH64's RAM was
        lda #$37                ;  (it may be the program's: docs/PATCH64.md)
        sta R6510
.endif
.ifdef FEEDBACK
        lda FA                  ; the drive it came from (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta app_drv
.endif
        ldx #0                  ; the capabilities: xdos64's when its
        lda MEM_NUCLEUS         ;  nucleus is there ("XD") and has
        cmp #'X'                ;  tested the machine
        bne @own
        lda MEM_NUCLEUS+1
        cmp #'D'
        bne @own
        inx
        lda CAP_KNOWN
        and #CK_MACH
        beq @own
        lda #(CM_PAL | CM_NTSC | CM_C128 | CM_REU | CM_JIFFY | CM_ULT)
        ldy CAP_MACH
        bne @have
@own:
.ifdef APP_DETECT
        txa                     ; (det_mach: X and Y)
        pha
        jsr det_mach            ; PAL or NTSC, C128, JiffyDOS, a REU
        tay
        pla
        tax
        lda #(CM_PAL | CM_NTSC | CM_C128 | CM_REU | CM_JIFFY)
.else
        ldy #CM_NTSC            ; PAL or NTSC (the KERNAL counted the
        lda PALNTS              ;  raster lines)
        beq :+
        ldy #CM_PAL
:       lda #(CM_PAL | CM_NTSC)
.endif
@have:  sta app_known
        sty app_caps
        stx app_xd
.ifdef APP_SID2
        jsr sid_second          ; a second SID: A/Y its address, Y 0 none
        sta app_sid2
        sty app_sid2+1
        tya
        beq :+
        lda app_caps
        ora #CM_SID2
        sta app_caps
:       lda app_known
        ora #CM_SID2
        sta app_known
.endif
.if (PI_NEED_MACH | PI_NEED_CORE) && APP_CHECK
  .if PI_NEED_CORE
        lda app_xd              ; !X: the core
        bne :+
        lda #ap_core - ap_txt
        bne ap_miss
:
  .endif
        lda app_caps            ; what is needed, tested and not there
        eor #$FF
        and app_known
        and #PI_NEED_MACH
        sta qu_t
        ap_need CM_REU, ap_reu
        ap_need CM_SID2, ap_sid2
        ap_need CM_VDC, ap_vdc
        ap_need CM_JIFFY, ap_jiffy
        ap_need CM_C128, ap_c128
        ap_need CM_ULT, ap_ult
.endif
        rts

.if (PI_NEED_MACH | PI_NEED_CORE) && APP_CHECK
; ap_miss: "NEEDS " and the text at ap_txt + A; back to BASIC, the program
; not started (nothing was changed yet)
ap_miss:
        pha
        ldx #0
        jsr ap_puts
        pla
        tax
        jsr ap_puts
        lda #13
        jsr CHROUT
        ldx qu_sp
        txs
        rts
ap_puts:
:       lda ap_txt,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       rts
ap_txt:   .byte 13, "NEEDS ", 0
  .if PI_NEED_CORE
ap_core:  .byte "XDOS64", 0
  .endif
  .if PI_NEED_MACH & CM_REU
ap_reu:   .byte "A REU", 0
  .endif
  .if PI_NEED_MACH & CM_SID2
ap_sid2:  .byte "A SECOND SID", 0
  .endif
  .if PI_NEED_MACH & CM_VDC
ap_vdc:   .byte "THE VDC", 0
  .endif
  .if PI_NEED_MACH & CM_JIFFY
ap_jiffy: .byte "JIFFYDOS", 0
  .endif
  .if PI_NEED_MACH & CM_C128
ap_c128:  .byte "A C128", 0
  .endif
  .if PI_NEED_MACH & CM_ULT
ap_ult:   .byte "AN ULTIMATE", 0
  .endif
.endif
.ifdef APP_DETECT
        .include "detect.inc"
.endif
.if .defined(APP_INIT_HI) .or .defined(APP_INIT_INIT)
        .popseg
.endif

sys_quit:
        ldx #0                  ; the keys let go (C= + Q): none typed
        ldy #$80                ;  into BASIC or the shell; at most about
@k:     sei                     ;  a second
        lda #$FF                ; no column: port 1's lines alone (a mouse
        sta QU_CIA1_PRA         ;  or joystick there pulls rows down)
        lda QU_CIA1_PRB
        sta qu_t
        lda #0                  ; all columns
        sta QU_CIA1_PRA
        lda QU_CIA1_PRB
        cli
        eor qu_t                ; the rows only keys pull down
        beq @up
        dex
        bne @k
        dey
        bne @k
@up:    lda #$7F
        sta QU_CIA1_PRA
        ldx qu_sp               ; the stack as at the SYS: sys_back's RTS
        txs                     ;  returns there
.ifdef APP_QUITFX
        lda app_xd              ; the TV switched off (xdos64's fx_quit:
        beq :+                  ;  the IRQ off after it; then quit_hook)
        xfq APP_QUITFX
        .assert <(APP_QUITFX) = 0, lderror, "APP_QUITFX: a page boundary"
:
.endif
sys_back:
.ifdef QUIT_HOOK
        jsr quit_hook
.endif
        sei
        lda #0                  ; silent
        sta QU_SID+4
        sta QU_SID+11
        sta QU_SID+18
        sta QU_SID+24
.ifdef QUIT_SID2
        sta QUIT_SID2+4
        sta QUIT_SID2+11
        sta QUIT_SID2+18
        sta QUIT_SID2+24
.endif
        sta QU_VIC_IMR          ; no raster IRQ
        lda #$FF
        sta QU_VIC_IRR
        lda qu_cinv             ; the IRQ as it was, from CIA 1's timer
        sta CINV
        lda qu_cinv+1
        sta CINV+1
        lda #$81
        sta QU_CIA1_ICR
.ifdef QUIT_ZP_AT
        ldx #0
:       lda qu_zp,x
        sta QUIT_ZP_AT,x
        inx
        cpx #QUIT_ZP_N
        bne :-
.endif
        ldx #QU_NREG-1          ; VIC-II: sprites, font, colours
:       ldy qu_regs,x
        lda qu_vic,x
        sta QU_VIC,y
        dex
        bpl :-
        lda qu_color
        sta COLOR               ; the cursor's colour
        jsr prefs_colours       ; the system's colours, if KEEP has them
        lda qu_mode
        sta MODE                ; SHIFT + C= as it was
.ifdef C128
        lda qu_r6510            ; (BASIC's ROM back: last)
.else
        lda #$37                ; (BASIC's ROM back: last)
.endif
        sta R6510
        lda #0
        sta NDX                 ; no keys waiting
        sta QTSW                ; not in quotes
        sta INSRT               ; no inserts
        sta RVS                 ; no reverse
        jsr CLSR                ; the screen cleared, the cursor home
        sei
        lda #0                  ; the KERNAL's cursor: not shown, the
        sta BLNON               ;  colour under it the cursor's, and not
        lda COLOR               ;  blinking until BASIC's or the shell's
        sta GDCOL               ;  input turns it on
        lda #1
        sta BLNSW
        cli
        rts

.ifdef APP_TVOFF
; sys_tvoff: the same alone, before sys_back, for a program that goes on
; with BASIC's screen (CHOOSE)
sys_tvoff:
        lda app_xd
        beq :+
        xfq APP_QUITFX
:       rts
.endif

qu_regs: .byte $11, $15, $18, $1A, $20, $21
        .include "prefs.inc"    ; (prefs_colours; once)
quit_end:
