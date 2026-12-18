; ===========================================================================
; screen - SCREEN, the console driver (docs/CONSOLE.md): the 1351 mouse
; and its pointer for every program; with FULL a raster list (raster.inc)
; and the screen dragged down by its top row; the text on a hires bitmap
; as an option
;
;   SCREEN          install (again: its vectors hooked again)
;   SCREEN FULL     install, the raster part too: the IRQ a raster list
;                   once a frame, programs' lists below the split (SF_LIST),
;                   the screen pulled down by its top row
;   SCREEN BITMAP   install, the bitmap part too, and switch it on (only
;                   with the RAM under the KERNAL free: not with xdos64)
;   SCREEN OFF      remove (the vectors as found, the slots free)
;   SCREEN ?        what is there
;
; The driver (segment DRV, copied to DRIVER0-2, $C800-$CAFF): the header
; (driver.inc), "SC" and the version, the mouse's bytes at fixed places
; (common/screen.inc), then the code. Its vectors: CINV (the KERNAL's
; IRQ, 60 a second: the mouse read, the pointer moved, then the IRQ it
; found; with FULL the raster part's IRQ instead), KEYLOG (while a mouse
; button or the wheel holds a line of port 1 low, the KERNAL's scan finds
; no key: a click types nothing), NMINV (RUN/STOP + RESTORE as the KERNAL
; does it, then SCREEN hooked again and BASIC's warm start: it stays),
; IGONE (the guard, below), IBSOUT with the bitmap part.
;
; The guard: CHECKLIST, MIDIPLAY, READ, txed64 ... write EDITOR ($C000-
; $CBFF, the `#E` of their letters, docs/SYS.md) and would overwrite
; SCREEN. IGONE sees every program start (BASIC's first statement, the
; SYS of line 10, at $0805: from any shell, the launcher, the REU's cache
; or RUN): its letters read there (g_let). With `#E` SCREEN parks: its
; parts off, its vectors as found, the pointer off, its slots free, its
; pages kept under the KERNAL ($F300-$FDFF: past FBLINE's $E800-$F2FF,
; and xdos64's REU window puts back what it borrows), and an 18-byte stub
; in IGONE (P2_STUB, $02AB). The next program start without `#E` (the shell coming
; back), or BASIC's direct mode, brings it back: the pages copied back and
; hooked again. The guard's code sits under the KERNAL too: $FF40-$FFF9
; (always) and $FE00-$FF3F (the part run at a program start; with the
; bitmap, which fills $E000-$FF3F, a copy in EDITOR instead).
;
; The pointer: sprite 7, its picture at $02C0 (block 11), shown once the
; mouse has moved, while the screen is the one SCREEN draws on ($D018 and
; the VIC's bank): taken when sprite 7 is off, moved while its pointer
; ($07FF) is SCREEN's, left alone when a program has put its own there
; (its own pointer, ports.inc's).
;
; FULL (segment FUL, copied to EDITOR): raster.inc with two lists. A,
; SCREEN's: at 14 the split and the drag (ft_top), the KERNAL's IRQ (the
; mouse first: once a frame); at 46 FLD (fld): the screen held back 8d
; lines, black, d the rows dragged. B, the program's (SF_LIST), from the
; split, 48 + 8d. The list's zero page (RS_ZP) is swapped in and out at
; every IRQ (ft_rirq, ft_chain, ft_ret): no byte of zero page is SCREEN's.
; A program with its own IRQ (+G, or no letters) pauses it: CINV back to
; the mouse's IRQ and CIA 1's timer, until a program without, or direct
; mode.
;
; The bitmap part (segment BMP, copied to $C000-$C7FF, EDITOR): the
; KERNAL's screen editor goes on as ever at $0400 (CHRIN, the cursor, LIST
; all as they are), and SCREEN's IRQ draws what changed there into the
; bitmap at $E000 (VIC bank 3), in the ROM's font: 5 rows an IRQ compared
; with a copy ($D000-$D3E7, the RAM under I/O), a scroll seen and moved at once. Each cell's
; colours in the matrix at $D800 (the RAM under I/O): ink (from the
; colour RAM) high, paper (SC_PAPER) low; printing sets the cell's paper,
; typing keeps it. CHR$(2) on, CHR$(130) off, CHR$(1) and a colour's code
; the paper. The pointer's picture copied to $DC00 (under I/O), its
; pointer at $DBFF.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
        .include "driver.inc"
        .include "screen.inc"
        .include "theme.inc"

.define SCREEN_VERSION "0.02"
SC_VER   = $02                  ; (BCD, in the driver)
        .import __DRV_LOAD__, __DRV_RUN__, __BMP_LOAD__, __BMP_RUN__
        .import __FUL_LOAD__, __FUL_RUN__
        .import __GACT_LOAD__, __GACT_RUN__, __GPK_LOAD__, __GPK_RUN__

VIC_SPR7X   = $D00E
VIC_SPR7Y   = $D00F
VIC_SPRXHI  = $D010
VIC_CTRL1   = $D011
VIC_RASTER  = $D012
VIC_SPREN   = $D015
VIC_MEM     = $D018
VIC_BG0     = $D021
VIC_SPR7COL = $D02E
SID_POTX    = $D419
SID_POTY    = $D41A
CIA1_PRA    = $DC00
CIA1_PRB    = $DC01
CIA2_PRA    = $DD00
COLRAM      = $D800
TEXT        = $0400             ; the KERNAL's screen
SPR_PTR7    = TEXT + $3FF       ; sprite 7's pointer (text mode)
SPR_DATA    = P2_SPRITE         ; its picture: block 11 (MEM_P2FREE)
PTR_BIT     = $80
MB_LEFT     = $10
MB_RIGHT    = $01
HK_BASE     = KEYLOG - $0F      ; the vectors as offsets from here
P_ALLRAM    = $34               ; R6510: all RAM
P_CHARROM   = $33               ;  the ROMs, the font at $D000 (writes: RAM)
P_KOFF      = $35               ;  the KERNAL and BASIC out, I/O in
P_BASIC     = $37               ;  as BASIC has it
BMP         = $E000             ; the bitmap (under the KERNAL)
MATRIX      = $D800             ; its colours (under I/O)
SHADOW      = $D000             ; what the bitmap shows, as screen codes (under I/O)
BSPR        = $DC00             ; the pointer's picture in VIC bank 3
BSPR_PTR    = MATRIX + $3FF     ; sprite 7's pointer there
PRG_START   = MEM_TPA + 3       ; TXTPTR at a program's first statement
ST_OFS      = $3300             ; the pages parked: $C000-$CAFF + this
SC_STUB     = P2_STUB           ; the stub in IGONE while parked (18 bytes)
G_ACT       = $FE00             ; the guard's part for a program's start
P_OFF       = MEM_EDITOR        ; a part's entries (FULL's, the bitmap's):
P_ON        = MEM_EDITOR + 3    ;  off (C set: could not), on again,
P_NMI       = MEM_EDITOR + 6    ;  after RUN/STOP + RESTORE, SF_LIST
P_LIST      = MEM_EDITOR + 9
RS_ZP       = ZP_FREE           ; FULL's list pointer (swapped at each IRQ)
RS_TWO      = 1
B_TOP       = 48                ; list B's top when not dragged
D_MAX       = 24                ; rows dragged at most

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEODAK #H"

; ===========================================================================
; The installer (not resident)

        .segment "CODE"

start:  lda BUF                 ; run from BASIC (a token): no word
        bmi @none
        ldx COUNT
:       lda BUF,x
        inx
        cmp #' '
        beq :-
        .byte $2C               ; (BIT abs: the LDA skipped)
@none:  lda #0
        cmp #'?'
        bne :+
        jmp status
:       cmp #'O'
        bne :+
        jmp remove
:       cmp #'F'
        beq full
        cmp #'B'
        bne small
        jsr core_up             ; the bitmap: the RAM under the KERNAL free?
        bcs :+
        ldx #t_nobmp-t
        jmp msg
:       jsr install
        bcs @r
        lda sc_part
        cmp #1
        beq :+
        jsr part_free
        bcs @r
        jsr bmp_load
:       jsr g_put
        lda #SC_BMP_ON
        jsr CHROUT
        ldx #t_bmon-t
        jsr msg
@r:     rts

small:  jsr install
        bcs :+
        jmp g_put
:       rts

full:   jsr install
        bcs @r
        lda sc_part
        cmp #2
        beq @on
        jsr part_free
        bcs @r
        ldx #0                  ; the raster part into EDITOR (all of it,
:       .repeat 8, i            ;  raster.inc's variables after it too)
        lda __FUL_LOAD__+i*256,x
        sta __FUL_RUN__+i*256,x
        .endrep
        inx
        bne :-
        lda #2
        sta sc_part
        lda #<ft_frame
        sta sc_frame
        lda #>ft_frame
        sta sc_frame+1
        jsr g_put
        jsr P_ON
@on:    ldx #t_fon-t
        jmp msg
@r:     rts

; part_free: carry clear when EDITOR holds no part of SCREEN's (else
; "?SCREEN OFF FIRST")
part_free:
        lda sc_part
        clc
        beq :+
        ldx #t_first-t
        jsr msg
        sec
:       rts

; install: SCREEN into its slots, or hooked again; carry set: not
install:
        jsr sc_there
        bcs :+
        jmp @again
:       jsr core_up             ; with the core: its three slots free?
        bcs @copy
        lda DRV_MAP
        and #7
        beq @copy
        ldx #t_inuse-t
        jsr msg
        sec
        rts
@copy:  sei
        ldx #0
:       lda __DRV_LOAD__,x
        sta __DRV_RUN__,x
        lda __DRV_LOAD__+256,x
        sta __DRV_RUN__+256,x
        lda __DRV_LOAD__+512,x
        sta __DRV_RUN__+512,x
        inx
        bne :-
        cli
        jsr core_up
        bcs :+
        lda DRV_MAP
        ora #7
        sta DRV_MAP
:       lda KEEP_PREFS2         ; the double click's time (PREFS)
        lsr a
        lsr a
        lsr a
        lsr a
        and #3
        tax
        lda KEEP_MARK
        cmp #'P'
        beq :+
        ldx #0
:       lda dc_tab,x
        sta dc_max
        lda #$7F                ; the mouse: from where it is now (a whole
        sta CIA1_PRA            ;  measure of the POT lines waited for)
        ldx #10
:       lda VIC_RASTER
:       cmp VIC_RASTER
        beq :-
        dex
        bne :--
        lda SID_POTX
        sta m_old
        lda SID_POTY
        sta m_old+1
        ldx #0                  ; the arrow, its colour the system's
        lda #COL_POINTER
        jsr prefs_ptr
        sta arrow+63
        lda #<arrow
        ldx #>arrow
        ldy #0
        jsr f_shape
@again: jsr f_hook
        ldx #t_on-t
        jsr msg
        clc
        rts

dc_tab: .byte 24, 36, 50, 15    ; frames: normal, long, longer, short

; the arrow (ports.inc's): 63 bytes, then its colour
arrow:  .byte $80,0,0, $C0,0,0, $E0,0,0, $F0,0,0, $F8,0,0, $FC,0,0
        .byte $FE,0,0, $FF,0,0, $F8,0,0, $D8,0,0, $8C,0,0, $0C,0,0
        .byte $06,0,0, $06,0,0
        .res 64 - 42, 0

; g_put: the guard under the KERNAL (writes go to the RAM there): its
; parked part at $FF40 always, its start part at $FE00 unless the bitmap
; is there (its own copy in EDITOR then: bmp_load); NMI under the KERNAL
; an RTI without the core (the guard runs with the KERNAL out)
g_put:  ldx #0
:       lda __GPK_LOAD__,x      ; ($FF40-$FFF9, GPK's place)
        sta __GPK_RUN__,x
        inx
        cpx #$BA
        bne :-
        lda sc_part
        cmp #1
        beq :+++
        ldx #0
:       lda __GACT_LOAD__,x     ; ($FE00-$FF3F, GACT's place)
        sta __GACT_RUN__,x
        cpx #$40
        bcs :+
        lda __GACT_LOAD__+256,x
        sta __GACT_RUN__+256,x
:       inx
        bne :--
        lda #<G_ACT
        sta g_actm
        lda #>G_ACT
        sta g_actm+1
        lda #<(G_ACT+1)
        sta g_actv
        lda #>(G_ACT+1)
        sta g_actv+1
:       jsr core_up
        bcc :+
        lda #<g_rti
        sta NMIV
        lda #>g_rti
        sta NMIV+1
:       rts

; bmp_load: the bitmap part into EDITOR, its CHROUT hooked, the guard's
; start part its copy there
bmp_load:
        ldx #0
:       .repeat 8, i            ; (all EDITOR, $C000-$C7FF)
        lda __BMP_LOAD__+i*256,x
        sta __BMP_RUN__+i*256,x
        .endrep
        inx
        bne :-
        lda #1
        sta sc_part
        lda #<bm_out
        sta sc_out
        lda #>bm_out
        sta sc_out+1
        lda #<g_act_bm
        sta g_actm
        lda #>g_act_bm
        sta g_actm+1
        lda #<(g_act_bm+1)
        sta g_actv
        lda #>(g_act_bm+1)
        sta g_actv+1
        jmp f_hook

; remove: SCREEN out, if its IRQ is the first (else it is kept: another
; vector chained after it would be lost)
remove: jsr sc_there
        bcs not_there
        lda CINV+1
        cmp hk_new+3
        beq :+
        ldx #t_busy-t
        jmp msg
:       lda sc_part             ; its part off first (FULL: the raster
        beq @vec                ;  list; the bitmap: text)
        cmp #2
        beq :+
        lda #SC_BMP_OFF
        jsr CHROUT
        jmp @vec
:       jsr P_OFF
@vec:   php
        sei
        ldx #8
@l:     txa
        lsr a
        tay
        lda hk_off,y
        tay
        lda HK_BASE+1,y
        cmp hk_new+1,x
        bne @n
        lda hk_old,x
        sta HK_BASE,y
        lda hk_old+1,x
        sta HK_BASE+1,y
@n:     dex
        dex
        bpl @l
        lda SPR_PTR7            ; the pointer off, if it is SCREEN's
        cmp #SPR_DATA/64
        bne :+
        lda VIC_SPREN
        and #<~PTR_BIT
        sta VIC_SPREN
:       lda #0
        sta SC_SIG              ; not there any more
        sta sc_part
        plp
        jsr core_up
        bcs not_there
        lda DRV_MAP
        and #<~7
        sta DRV_MAP
not_there:
        ldx #t_off-t
        jmp msg

status: jsr sc_there
        bcs not_there
        ldx #t_on-t
        jsr msg
        ldx #t_mouse-t
        lda sc_seen
        bne :+
        ldx #t_nomouse-t
:       jsr msg
        lda sc_part
        beq @r
        cmp #2
        bne @bm
        ldx #t_fon-t
        lda sc_pause
        beq :+
        ldx #t_fpause-t
:       jmp msg
@bm:    ldx #t_bmoff-t
        lda sc_mode
        beq :+
        ldx #t_bmon-t
:       jmp msg
@r:     rts

; sc_there: carry clear when SCREEN's page is there
sc_there:
        lda SC_SIG
        cmp #'S'
        bne :+
        lda SC_SIG+1
        cmp #'C'
        bne :+
        clc
        rts
:       sec
        rts

; core_up: carry clear when xdos64's nucleus is there (its "XD")
core_up:
        lda MEM_NUCLEUS
        cmp #'X'
        bne :+
        lda MEM_NUCLEUS+1
        cmp #'D'
        bne :+
        clc
        rts
:       sec
        rts

; msg: the text at t+X (0 ends it), then RETURN
msg:    lda t,x
        beq :+
        jsr CHROUT
        inx
        bne msg
:       lda #13
        jmp CHROUT

t:
t_on:     .byte "SCREEN ", SCREEN_VERSION, " ON", 0
t_off:    .byte "SCREEN OFF", 0
t_mouse:  .byte "MOUSE SEEN", 0
t_nomouse: .byte "NO MOUSE YET", 0
t_bmon:   .byte "BITMAP ON", 0
t_bmoff:  .byte "BITMAP OFF", 0
t_fon:    .byte "FULL ON", 0
t_fpause: .byte "FULL PAUSED", 0
t_first:  .byte "?SCREEN OFF FIRST", 0
t_inuse:  .byte "?DRIVER0-2 IN USE", 0
t_busy:   .byte "?IRQ CHAINED: KEPT", 0
t_nobmp:  .byte "?NO BITMAP WITH XDOS64", 0
        .assert * - t < 256, error, "msg: the texts in a page"
        .include "prefs.inc"    ; (prefs_ptr)

; ===========================================================================
; The driver: DRIVER0-2

        .segment "DRV"

sc_page:
        drv_header DC_POINTER, SCK_1351, f_hook-sc_page, f_shape-sc_page, f_list-sc_page
        .byte "SC", SC_VER
sc_x:     .word 160             ; (SC_X ...: common/screen.inc)
sc_y:     .word 100
sc_btn:   .byte 0
sc_click: .byte 0
sc_wheel: .byte 0
sc_col:   .byte 20
sc_row:   .byte 12
sc_seen:  .byte 0
sc_mode:  .byte 0
sc_tick:  .byte 0
sc_show:  .byte 1
sc_hot:   .byte 0
sc_frame: .word sc_rts
sc_paper: .byte 6
spr_gen:  .byte 0
sc_part:  .byte 0               ; EDITOR: 0 nothing, 1 the bitmap, 2 FULL
sc_pause: .byte 0               ; FULL's list paused
sc_drag:  .byte 0               ; FULL: rows dragged
hk_new:   .word sc_keylog, sc_irq, sc_nmi, sc_gone
sc_out:   .word 0               ; (the 5th vector: IBSOUT, the bitmap's)
        .assert sc_x = SC_X && sc_btn = SC_BTN && sc_wheel = SC_WHEEL && sc_col = SC_COL, error, "screen.inc"
        .assert sc_seen = SC_SEEN && sc_mode = SC_MODE && sc_show = SC_SHOW && sc_hot = SC_HOT, error, "screen.inc"
        .assert sc_frame = SC_FRAME && sc_out = SC_OUT && sc_paper = SC_PAPER && spr_gen = SC_GEN, error, "screen.inc"
        .assert sc_part = SC_PART && sc_pause = SC_PAUSE && sc_drag = SC_DRAG && sc_page+5 = SC_SIG, error, "screen.inc"

hk_old:   .word 0, 0, 0, 0, 0   ; the vectors as found (KEYLOG, CINV, NMINV, IGONE, IBSOUT)
old_key = hk_old
old_irq = hk_old+2
old_nmi = hk_old+4
old_gone = hk_old+6
old_out = hk_old+8
hk_off:   .byte <(KEYLOG-HK_BASE), <(CINV-HK_BASE), <(NMINV-HK_BASE), <(IGONE-HK_BASE), <(IBSOUT-HK_BASE)
        .assert IBSOUT-HK_BASE < 255 && KEYLOG >= HK_BASE && IGONE > HK_BASE, error, "hk_off"
in_potx:  .byte 0               ; read_ports: the POT lines,
in_poty:  .byte 0
in_p1:    .byte 0               ;  port 1's lines (bits set: pressed)
m_old:    .byte 0, 0            ; the POT values last kept
md_old:   .byte 0
in_p2:                          ; (not read: a place for vicetest's fake_ports)
md_new:   .byte 0
ma_d:     .byte 0
kb_hold:  .byte 0               ; the mouse's lines held (KEYLOG)
wh_prev:  .byte 0
dc_t:     .byte $FF             ; frames since the last left click
dc_max:   .byte 24
exp_mem:  .byte $10             ; the screen SCREEN draws on: $D018 AND $F8
exp_bank: .byte 3               ;  and the VIC's bank ($DD00 AND 3)

; f_hook: SCREEN's vectors in (those not yet), the ones found kept
f_hook: php
        sei
        ldx #8
@l:     lda hk_new+1,x
        beq @n                  ; (no bitmap part)
        txa
        lsr a
        tay
        lda hk_off,y
        tay
        lda HK_BASE+1,y
        cmp hk_new+1,x
        beq @n                  ; ours already
        sta hk_old+1,x
        lda HK_BASE,y
        sta hk_old,x
        lda hk_new,x
        sta HK_BASE,y
        lda hk_new+1,x
        sta HK_BASE+1,y
@n:     dex
        dex
        bpl @l
        plp
sc_rts: rts

; f_shape: A/X = the pointer's picture: 63 bytes, then its colour; Y =
; its hot spot's x (the arrow's 0, a hand's fingertip ...)
f_shape:
        sta @s+1
        stx @s+2
        sty sc_hot
        ldy #63
@s:     lda $FFFF,y
        sta SPR_DATA,y
        dey
        bpl @s
        inc spr_gen
        rts

; f_list: (FULL) A/Y the program's raster list; carry set: no FULL
f_list: ldx sc_part
        cpx #2
        bne :+
        jmp P_LIST
:       sec
        rts

; sc_gone: IGONE, before each statement BASIC runs. At a program's start
; (its first statement) and, while FULL waits, in direct mode: the
; guard's start part (under the KERNAL, or its copy in EDITOR, if its
; marks are there): it parks SCREEN for a program that writes EDITOR,
; pauses or resumes FULL; carry back set: FULL on again (the KERNAL in)
sc_gone:
        lda TXTPTR+1
        cmp #>PRG_START
        bne sg_d
        lda TXTPTR
        cmp #<PRG_START
        beq sg_go
sg_d:     lda sc_pause
        beq sg_p
        lda CURLIN+1
        cmp #$FF
        bne sg_p
sg_go:    sei
        lda #P_KOFF
        sta R6510
        lda g_sig
        cmp #'G'
        bne sg_x
g_actm = * + 1
        lda G_ACT
        cmp #'A'
        bne sg_x
g_actv = * + 1
        jsr G_ACT+1
        .byte $24               ; (BIT zp: the CLC skipped)
sg_x:     clc
        lda #P_BASIC
        sta R6510
        cli
        bcc sg_p
        jsr P_ON
sg_p:     jmp (old_gone)

; sc_rearm: from the stub, the pages back (the guard's): hooked again,
; its part on again; then the statement
sc_rearm:
        lda old_gone
        sta IGONE
        lda old_gone+1
        sta IGONE+1
        jsr f_hook
        lda sc_part
        beq :+
        jsr P_ON
:       jmp (old_gone)

; sc_nmi: RUN/STOP + RESTORE as the KERNAL does it (NMI_STOP), then
; SCREEN hooked again; any other NMI (RESTORE alone, RS-232) as before
sc_nmi: pha
        lda R6510               ; the char ROM in (the bitmap's drawing):
        and #4                  ;  no CIA to read, nothing to restore to:
        bne :+                  ;  RESTORE not seen
        pla
        rti
:       lda #$7F                ; RUN/STOP held? (column 7, row 7)
        sta CIA1_PRA
        lda CIA1_PRB
        bmi sc_pass
sc_stop:
        jsr RESTOR
        jsr IOINIT
        jsr CINT
        jsr f_hook
        lda sc_part             ; (the bitmap part: text mode again;
        beq :+                  ;  FULL: its list from the start)
        jsr P_NMI
:       jmp (BWARMV)
sc_pass:
        pla
        jmp (old_nmi)

; sc_keylog: the KERNAL's key decoding: no key while a mouse line is held
sc_keylog:
        lda kb_hold
        beq :+
        lda #$40
        sta SFDX
        lda #0
        sta SHFLAG
:       jmp (old_key)

; sc_irq: the KERNAL's IRQ comes here first (A X Y on the stack)
sc_irq: inc sc_tick
        jsr read_ports
        ldx #1                  ; the mouse's movement: y, then x
@ax:    lda in_potx,x
        ldy m_old,x
        jsr mdelta
        pha
        tya
        sta m_old,x
        pla
        dex
        bne :+
        eor #$FF                ; (y: up is +)
        clc
        adc #1
:       inx
        pha
        txa
        asl a
        tax
        pla
        jsr move_axis
        txa
        lsr a
        tax
        dex
        bpl @ax
        lda #0                  ; the lines: only once a mouse is seen
        ldx sc_seen
        beq :+
        lda in_p1
        and #$1D
:       sta kb_hold
        and #MB_LEFT | MB_RIGHT
        tax                     ; the buttons just pressed
        lda sc_btn
        eor #$FF
        stx sc_btn
        and sc_btn
        tay
        and #MB_LEFT
        beq @right
        lda #1                  ; a click; a double one if soon after
        ldx dc_t
        cpx dc_max
        bcs :+
        ora #2
:       ora sc_click
        sta sc_click
        lda #0
        sta dc_t
@right: tya
        and #MB_RIGHT
        beq :+
        lda #4
        ora sc_click
        sta sc_click
:       inc dc_t
        bne :+
        dec dc_t
:       lda kb_hold             ; the wheel: $04 a notch up, $08 down
        and #$0C
        tax
        eor wh_prev
        stx wh_prev
        and wh_prev
        lsr a
        lsr a
        lsr a
        bcc :+
        dec sc_wheel
:       lsr a
        bcc :+
        inc sc_wheel
:       lda sc_x+1              ; the cell under it
        lsr a
        lda sc_x
        ror a
        lsr a
        lsr a
        sta sc_col
        lda sc_y
        lsr a
        lsr a
        lsr a
        sta sc_row
        jsr ptr_upd
        jsr @frame
        jmp (old_irq)
@frame: jmp (sc_frame)

; read_ports: the POT lines and port 1's (at least 25 bytes: vicetest's
; fake_ports copies its bytes over it)
read_ports:
        lda SID_POTX
        sta in_potx
        lda SID_POTY
        sta in_poty
        lda #$FF                ; no keyboard column driven
        sta CIA1_PRA
        lda CIA1_PRB
        eor #$FF
        and #$1F
        sta in_p1
        lda #$7F                ; (port 1's POT lines, as the KERNAL leaves it)
        sta CIA1_PRA
        rts

; mdelta: A = POT value, Y = the last -> A = movement (signed), Y = the
; value to keep (ports.inc's); a movement: the mouse is seen
mdelta: sty md_old
        sta md_new
        sec
        sbc md_old
        and #$7F
        cmp #$40
        bcs @neg
        lsr a
        beq @zero
@mv:    ldy #1
        sty sc_seen
        ldy md_new
        rts
@neg:   ora #$C0
        cmp #$FF
        beq @zero
        sec
        ror a
        bne @mv
@zero:  lda #0
        rts

; move_axis: A = movement (signed), X = 0 x, 2 y: kept on the screen
move_axis:
        ldy #0
        ora #0
        bpl :+
        dey
:       clc
        adc sc_x,x
        sta sc_x,x
        tya
        adc sc_x+1,x
        sta sc_x+1,x
        bmi @zero
        lda pos_maxl,x          ; past the edge: there
        cmp sc_x,x
        lda pos_maxh,x
        sbc sc_x+1,x
        bcs @ok
        lda pos_maxl,x
        sta sc_x,x
        lda pos_maxh,x
        bcc @hi
@zero:  lda #0
        sta sc_x,x
@hi:    sta sc_x+1,x
@ok:    rts
pos_maxl: .byte <319, 0, 199
pos_maxh: .byte >319, 0, 0

; ptr_upd: the pointer, when the screen is the one SCREEN draws on: taken
; (sprite 7 off), moved or hidden (its pointer SCREEN's); a program's own
; pointer is left alone
ptr_upd:
        lda VIC_MEM
        and #$F8
        cmp exp_mem
        bne @r
        lda CIA2_PRA
        and #3
        cmp exp_bank
        bne @r
        lda VIC_SPREN
        and #PTR_BIT
        beq @off
        lda sc_mode             ; on: SCREEN's? (the bitmap's always)
        bne :+
        lda SPR_PTR7
        cmp #SPR_DATA/64
        bne @r
:       lda sc_seen
        and sc_show
        bne @pos
        lda VIC_SPREN           ; hidden
        and #<~PTR_BIT
        sta VIC_SPREN
@r:     rts
@off:   lda sc_seen
        and sc_show
        beq @r
        lda sc_mode
        bne :+
        lda #SPR_DATA/64
        sta SPR_PTR7
:       lda VIC_SPREN
        ora #PTR_BIT
        sta VIC_SPREN
@pos:   lda SPR_DATA+63         ; its colour
        sta VIC_SPR7COL
        lda #24                 ; x + 24 - the hot spot
        sec
        sbc sc_hot
        clc
        adc sc_x
        sta VIC_SPR7X
        lda sc_x+1
        adc #0
        lsr a                   ; (bit 8: carry)
        lda VIC_SPRXHI
        and #<~PTR_BIT
        bcc :+
        ora #PTR_BIT
:       sta VIC_SPRXHI
        lda sc_y
        clc
        adc #50
        sta VIC_SPR7Y
        rts

DRV_END = *
        .assert DRV_END <= DRIVER3, error, "the driver: past DRIVER2"

; ===========================================================================
; The guard's parked part, under the KERNAL at $FF40-$FFF9 (all the
; modes: the bitmap ends at $FF3F). Run with the KERNAL out (P_KOFF) and
; interrupts off, from the stub or from the start part.

        .segment "GPK"

g_sig:  .byte "G", SC_VER       ; (sc_gone checks it)

; g_pk: the stub's (parked): direct mode, or a program's start without
; `#E`: the pages back, then sc_rearm (the KERNAL in); else on to the
; statement. The pages not SCREEN's any more: IGONE as found, SCREEN gone
g_pk:   lda CURLIN+1
        cmp #$FF
        beq @up
        lda TXTPTR+1
        cmp #>PRG_START
        bne @stay
        lda TXTPTR
        cmp #<PRG_START
        bne @stay
        jsr g_let
        lsr a
        bcs @stay
@up:    lda SC_SIG+1+ST_OFS
        cmp #'C'
        bne @gone
        sec
        jsr g_copy
        lda #<sc_rearm          ; (sc_rearm: IGONE as found again)
        sta st_vec
        lda #>sc_rearm
        sta st_vec+1
        bne @stay
@gone:  lda st_vec              ; (the statement: IGONE as found)
        sta IGONE
        lda st_vec+1
        sta IGONE+1
@stay:  jmp st_tail

; g_let: the letters of the program at $0801 (proginfo.inc: "PI+..." or
; line 20's "REMX +..."): A bit 0 `#E` (EDITOR written), bit 1 `+G`
; (graphical: its own IRQ, sprites, raster), bit 2 letters found
g_let:  ldx #0
        ldy #4
@p:     iny                     ; the first "+" in the first page
        beq @r
        lda MEM_TPA-1,y
        cmp #'+'
        bne @p
        ldx #4
@g:     iny                     ; the capabilities, to a space
        beq @r
        lda MEM_TPA-1,y
        beq @r
        cmp #'G'
        bne :+
        ldx #6
:       cmp #' '
        bne @g
@h:     iny                     ; then "#", before the line's end
        beq @r
        lda MEM_TPA-1,y
        beq @r
        cmp #'#'
        bne @h
@e:     iny                     ; its letters, to a space or the end
        beq @r
        lda MEM_TPA-1,y
        cmp #'E'
        bne :+
        inx                     ; (bit 0: each letter once)
:       cmp #' '+1
        bcs @e
@r:     txa
        rts

; g_copy: the pages from g_first to DRIVER2: C clear to the RAM under the
; KERNAL (+ ST_OFS), C set back
g_copy: ror g_dir
        ldx g_first
@pg:    stx @w+2
        stx @r+2
        txa
        clc
        adc #>ST_OFS
        bit g_dir
        bmi :+
        sta @w+2
        bpl @go
:       sta @r+2
@go:    ldy #0
@r:     lda $FF00,y
@w:     sta $FF00,y
        iny
        bne @r
        inx
        cpx #>DRIVER3
        bne @pg
        rts

ST_N     = 18                   ; the stub: 16 bytes of code, its vector
st_tail  = SC_STUB + 8
st_vec   = SC_STUB + 16
        .assert SC_STUB + ST_N <= P2_SPRITE, error, "the stub: page 2 (docs/MEMORY.md)"

g_first: .byte 0                ; the first page parked
g_dir:  .byte 0
g_rti:  rti                     ; (NMI under the KERNAL, without the core)

; ===========================================================================
; The guard's start part (g_act_code): at $FE00 (segment GACT), and a
; copy in the bitmap part (the bitmap fills $E000-$FF3F). From sc_gone,
; the KERNAL out. Direct mode: FULL resumed if paused. A program's start:
; `#E` parks SCREEN; +G or no letters pauses FULL; else resumes it.
; Carry set: resume FULL (sc_gone does it, the KERNAL in)

.macro g_act_code
        .byte 'A'
        lda CURLIN+1
        cmp #$FF
        beq @plain
        jsr g_let
        lsr a
        bcs @park
        lsr a
        bcs @pause              ; +G
        lsr a
        bcc @pause              ; no letters
@plain: lda sc_pause
        beq @no
        lda #0
        sta sc_pause
        sec
        rts
@pause: lda sc_part
        cmp #2
        bne @no
        lda sc_pause
        bne @no
        jsr P_OFF
        bcs @no
        inc sc_pause
@no:    clc
        rts
@park:  lda sc_part             ; its part off (paused: off already)
        beq @vec
        lda sc_pause
        bne @vec
        jsr P_OFF
@vec:   lda #0
        sta sc_pause
        ldx #8                  ; the vectors as found (those still ours)
@l:     txa
        lsr a
        tay
        lda hk_off,y
        tay
        lda HK_BASE+1,y
        cmp hk_new+1,x
        bne @n
        lda hk_old,x
        sta HK_BASE,y
        lda hk_old+1,x
        sta HK_BASE+1,y
@n:     dex
        dex
        bpl @l
        lda SPR_PTR7            ; the pointer off, if SCREEN's
        cmp #SPR_DATA/64
        bne :+
        lda VIC_SPREN
        and #<~PTR_BIT
        sta VIC_SPREN
:       lda #>DRIVER0           ; the pages under the KERNAL (EDITOR's
        ldx sc_part             ;  too with a part)
        beq :+
        lda #>MEM_EDITOR
:       sta g_first
        clc
        jsr g_copy
        lda #0                  ; (the copy keeps "SC")
        sta SC_SIG
        ldx #ST_N-3             ; the stub in IGONE, on to IGONE as found
:       lda @img,x
        sta SC_STUB,x
        dex
        bpl :-
        lda old_gone
        sta st_vec
        lda old_gone+1
        sta st_vec+1
        lda #<SC_STUB
        sta IGONE
        lda #>SC_STUB
        sta IGONE+1
        clc
        rts
; the stub (copied to SC_STUB): the guard with the KERNAL out, and its
; way back to the statement (or to sc_rearm)
@img:   sei
        lda #P_KOFF
        sta R6510
        jmp g_pk
        lda #P_BASIC
        sta R6510
        cli
        jmp (st_vec)
.endmacro

        .segment "GACT"
g_act_fe:
        g_act_code
        .assert g_act_fe = G_ACT, error, "G_ACT"

; ===========================================================================
; FULL: EDITOR, $C000-$C77F (raster.inc's variables after it)

        .segment "FUL"

        jmp ft_off              ; P_OFF
        jmp ft_on               ; P_ON
        jmp ft_nmi              ; P_NMI
        jmp ft_list             ; P_LIST

        .include "raster.inc"
        .segment "FUL"

; ft_on: the raster list on (CINV the mouse's IRQ, ours: else carry set)
ft_on:  lda CINV
        cmp #<sc_irq
        bne @no
        lda CINV+1
        cmp #>sc_irq
        bne @no
        lda RS_ZP               ; (the zero page the caller's)
        pha
        lda RS_ZP+1
        pha
        lda #<l_a
        sta ft_keep
        lda #>l_a
        sta ft_keep+1
        lda #0
        sta sc_drag
        sta ft_n
        sta ft_hold
        ldx #<l_a
        ldy #>l_a
        jsr rs_start            ; (rs_cinv: sc_irq, CINV rs_irq)
        sei
        lda #<ft_rirq
        sta CINV
        sta hk_new+2
        lda #>ft_rirq
        sta CINV+1
        sta hk_new+3
        lda #<ft_chain
        sta rs_cinv
        lda #>ft_chain
        sta rs_cinv+1
        lda RS_ZP
        sta ft_keep
        lda RS_ZP+1
        sta ft_keep+1
        pla
        sta RS_ZP+1
        pla
        sta RS_ZP
        cli
        clc
        rts
@no:    sec
        rts

; ft_off: the list off: CINV the mouse's IRQ again, the VIC's IRQ mask as
; found, CIA 1's timer IRQ (carry set: CINV not ours, left)
ft_off: lda CINV
        cmp #<ft_rirq
        bne @no
        lda CINV+1
        cmp #>ft_rirq
        bne @no
        php
        sei
        lda rs_imr
        sta RS_IMR
        lda #1
        sta RS_IRR
        lda #<sc_irq
        sta CINV
        sta hk_new+2
        lda #>sc_irq
        sta CINV+1
        sta hk_new+3
        lda #$81
        sta RS_ICR1
        lda #0
        sta sc_drag
        plp
        clc
        rts
@no:    sec
        rts

; ft_nmi: after RUN/STOP + RESTORE (the VIC and the CIAs as new): the
; list from its start
ft_nmi: lda #<sc_irq
        sta CINV
        sta hk_new+2
        lda #>sc_irq
        sta CINV+1
        sta hk_new+3
        lda #0
        sta sc_pause
        jmp ft_on

; ft_list: A/Y the program's list B (0/0 none)
ft_list:
        php
        sei
        sta ft_bl
        sty ft_bh
        ora ft_bh
        bne :+
        lda #<l_none
        sta ft_bl
        lda #>l_none
        sta ft_bh
:       plp
        clc
        rts

; ft_rirq: CINV (A X Y on the stack): the caller's zero page kept on the
; stack, a frame for the RTI back to ft_ret, the list's pointer in; then
; raster.inc's IRQ
ft_rirq:
        lda RS_ZP+1
        pha
        lda RS_ZP
        pha
        lda #0                  ; (0: the list's in the zero page)
        pha
        lda #>ft_ret
        pha
        lda #<ft_ret
        pha
        php
        pha                     ; A X Y for raster.inc's end (or the
        pha                     ;  KERNAL's)
        pha
        lda ft_keep
        sta RS_ZP
        lda ft_keep+1
        sta RS_ZP+1
        jmp rs_irq
; ft_chain: raster.inc's way on (rs_cinv: its KERNAL, another IRQ): the
; list's pointer kept, the caller's zero page back; then the mouse's IRQ
ft_chain:
        sei
        lda RS_ZP
        sta ft_keep
        lda RS_ZP+1
        sta ft_keep+1
        tsx
        lda $0108,x
        sta RS_ZP
        lda $0109,x
        sta RS_ZP+1
        inc $0107,x
        cli
        jmp sc_irq
; ft_ret: (the RTI) the list's pointer kept, unless ft_chain did; the
; caller's zero page back
ft_ret: pla
        bne :+
        lda RS_ZP
        sta ft_keep
        lda RS_ZP+1
        sta ft_keep+1
:       pla
        sta RS_ZP
        pla
        sta RS_ZP+1
        pla
        tay
        pla
        tax
        pla
        rti

; ft_frame: (sc_frame, after the mouse) the cell's row on the screen
; dragged down: less the rows, $FF above it
ft_frame:
        lda sc_row
        sec
        sbc sc_drag
        bcs :+
        lda #$FF
:       sta sc_row
        rts

; ft_top: (A's CALL at 14) CIA 1's timer IRQ kept off, the drag, the
; split S = 48 + 8d, B the program's
ft_top: lda #$7F
        sta RS_ICR1
        lda RS_ICR1
        lda sc_btn              ; the left button just pressed, held, let go
        and #MB_LEFT
        tax
        eor ft_prev
        stx ft_prev
        and ft_prev
        tay                     ; (Y: just pressed)
        lda ft_hold
        bne @held
        tya
        beq @set
        lda sc_y                ; on the screen's top row?
        lsr a
        lsr a
        lsr a
        cmp sc_drag
        bne @set
        lda VIC_MEM             ; the screen SCREEN's, the pointer too
        and #$F8
        cmp exp_mem
        bne @set
        lda CIA2_PRA
        and #3
        cmp exp_bank
        bne @set
        lda VIC_SPREN
        bpl @set
        lda SPR_PTR7
        cmp #SPR_DATA/64
        bne @set
        inc ft_hold
        bne @set
@held:  txa
        bne :+
        sta ft_hold             ; let go: it stays there
        beq @set
:       lda sc_y                ; held: the top row at the pointer's
        lsr a
        lsr a
        lsr a
        cmp #D_MAX
        bcc :+
        lda #D_MAX
:       sta sc_drag
@set:   lda sc_drag
        asl a
        asl a
        asl a
        sta ft_n
        clc
        adc #B_TOP
        sta rs_split
        lda #0
        adc #0
        sta rs_split+1
        lda ft_bl
        sta rs_b
        lda ft_bh
        sta rs_b+1
        rts

; fld: (A's CALL at 46) 8d lines with no row started: each line YSCROLL
; set to the line after next (never its own: no bad line), the
; background black (where no row is, the VIC shows $3FFF's bits in black
; on it); then the screen's $D011 again, so its row 0 starts at 51 + 8d
; (RASTER's, cmds/raster.s), and $D021 (a program's list sets its own)
fld:    ldy ft_n
        beq @r
        lda VIC_BG0
        sta ft_bg
        lda VIC_CTRL1
        and #$7F
        sta ft_c11
        and #$78
        sta ft_c11m
        ldx #0
@l:     lda VIC_RASTER
:       cmp VIC_RASTER
        beq :-
        stx VIC_BG0
        adc #3                  ; (C clear: the line before + 3)
        and #7
        ora ft_c11m
        sta VIC_CTRL1
        dey
        bne @l
        lda ft_c11
        sta VIC_CTRL1
        lda ft_bh               ; the background back, unless the
        cmp #>l_none            ;  program's list sets its own at the
        bne @r                  ;  split
        lda ft_bl
        cmp #<l_none
        bne @r
        lda ft_bg
        sta VIC_BG0
@r:     rts

; A, SCREEN's: the split and the drag, the KERNAL's IRQ (the mouse's
; first), FLD; its END: B from the split
l_a:    RS_WAIT 14
        RS_CALL ft_top
        RS_KERNAL
        RS_WAIT 46
        RS_CALL fld
        RS_END
l_none: RS_END                  ; (B when the program has none)

ft_keep: .word l_a              ; the list's pointer between IRQs
ft_bl:  .byte <l_none           ; B
ft_bh:  .byte >l_none
ft_n:   .byte 0                 ; FLD's lines (8d)
ft_hold: .byte 0                ; the top row held
ft_prev: .byte 0                ; the left button last frame
ft_bg:  .byte 0
ft_c11: .byte 0
ft_c11m: .byte 0
FUL_END = *
        .assert FUL_END <= MEM_EDITOR + $780, error, "FULL: past $C77F"

; ===========================================================================
; The bitmap part: EDITOR, $C000-$C7FF

        .segment "BMP"

        jmp bm_poff             ; P_OFF
        jmp bm_pon              ; P_ON
        jmp bm_text             ; P_NMI
        sec                     ; P_LIST: none here
        rts

; bm_poff, bm_pon: (the guard) the bitmap off, kept whether it was on;
; on again if it was
bm_poff:
        lda sc_mode
        sta bm_was
        jsr bm_off
        clc
        rts
bm_pon: lda bm_was
        beq :+
        jsr bm_on
:       clc
        rts
bm_was: .byte 0

; bm_text: SCREEN back on the KERNAL's text screen (CINT has set the VIC,
; or a program has: nothing written to it)
bm_text:
        lda #0
        sta sc_mode
        sta bm_busy
        lda #$10
        sta exp_mem
        lda #3
        sta exp_bank
        lda #<sc_rts
        sta sc_frame
        lda #>sc_rts
        sta sc_frame+1
        rts

bm_io:    .byte $37             ; R6510 as the IRQ found it
bm_row:   .byte 0               ; the next row to compare
bm_case:  .byte $D0             ; the font's page: $D0 upper case, $D8 lower
bm_pfx:   .byte 0               ; CHR$(1) seen: a colour's code next
bm_save:  .byte 0               ; $D018 as it was (text)
bm_gen:   .byte 0               ; the pointer's picture copied (spr_gen)
bm_busy:  .byte 0               ; CHROUT scrolling: the IRQ does not draw
bm_x:     .byte 0
bm_y:     .byte 0
bm_ink:   .byte 0
bm_k:     .byte 0
bm_n:     .word 0               ; region's length

; bm_out: CHROUT (IBSOUT): the bitmap's codes; while on, a printed
; character's cell gets the colours (COLOR, SC_PAPER) first, CLR clears
; the bitmap
bm_out: pha
        lda DFLTO
        cmp #3
        bne @pass
        pla
        pha
        stx bm_x
        sty bm_y
        ldx bm_pfx
        beq @nopfx
        ldx #0                  ; CHR$(1), then a colour: the paper
        stx bm_pfx
        ldx #15
:       cmp col_codes,x
        beq @paper
        dex
        bpl :-
@nopfx: cmp #SC_PAPER_C
        beq @pfx
        cmp #SC_BMP_ON
        bne :+
        jsr bm_on
        jmp @done
:       cmp #SC_BMP_OFF
        bne :+
        jsr bm_off
        jmp @done
:       ldx sc_mode
        beq @text
        cmp #$93                ; CLR
        bne :+
        jsr @kernal             ; the KERNAL's first: the text, the cursor
        jsr bm_clr
        jmp @done
:       and #$7F
        cmp #$20
        bcs @cell
        lda QTSW                ; a control code: printed only in quotes
        ora INSRT               ;  and inserts
        beq @go
@cell:  jsr bm_cell
@go:    pla                     ; will the KERNAL scroll? then the bitmap
        pha                     ;  too, at once (before the next line's
        jsr bm_will             ;  paper is set in the matrix)
        ldx bm_x
        ldy bm_y
        bcc @pass
        inc bm_busy             ; (the IRQ's drawing waits)
        pla
        jsr @kernal
        pha
        jsr bm_sync
        dec bm_busy
        jmp @done
@text:  ldx bm_x                 ; text mode: X and Y back, the KERNAL's
        ldy bm_y
@pass:  pla
@kernal: jmp (old_out)
@pfx:   inc bm_pfx
        bne @done
@paper: stx sc_paper
@done:  pla
        ldx bm_x
        ldy bm_y
        clc
        rts

col_codes: .byte $90, $05, $1C, $9F, $9C, $1E, $1F, $9E
        .byte $81, $95, $96, $97, $98, $99, $9A, $9B

; bm_will: A = a character for the screen: carry set when printing it
; scrolls the screen (the cursor on the bottom row: RETURN, CRSR down, a
; character in the line's last column)
bm_will:
        ldx TBLX
        cpx #24
        bne @no
        cmp #$0D
        beq @yes
        cmp #$8D
        beq @yes
        cmp #$11
        beq @yes
        and #$7F
        cmp #$20
        bcc @no
        lda PNTR
        cmp #39
        beq @yes
        cmp #79
        beq @yes
@no:    clc
        rts
@yes:   sec
        rts

; bm_sync: the bitmap scrolled a row now (all RAM, interrupts off)
bm_sync:
        php
        sei
        lda R6510
        pha
        lda #P_ALLRAM
        sta R6510
        lda #1
        sta i_k
        jsr bm_up
        pla
        sta R6510
        plp
        rts

; bm_colour: A = COLOR * 16 + SC_PAPER
bm_colour:
        lda COLOR
        asl a
        asl a
        asl a
        asl a
        ora sc_paper
        rts

; bm_cell: the cursor's cell gets COLOR and SC_PAPER (in the matrix)
bm_cell:
        lda PNT                 ; PNT + PNTR - TEXT + MATRIX
        clc
        adc PNTR
        sta @w+1
        lda PNT+1
        adc #>(MATRIX-TEXT)
        sta @w+2
        jsr bm_colour
        php
        sei
        ldx R6510
        ldy #P_ALLRAM
        sty R6510
@w:     sta MATRIX
        stx R6510
        plp
        rts

; bm_clr: the bitmap cleared, the colours COLOR and SC_PAPER, the copy
; all spaces (as the KERNAL's screen after CLR: what is not a space is
; drawn by the IRQ)
bm_clr: php
        sei
        lda R6510
        pha
        lda #P_ALLRAM
        sta R6510
        lda #>BMP               ; (8000 bytes: the guard from $FF40)
        sta @b+2
        lda #0
        tay
        ldx #31
@b:     sta BMP,y
        iny
        bne @b
        inc @b+2
        dex
        bne @b
        ldy #$3F
:       sta BMP+31*256,y
        dey
        bpl :-
        lda #<bm_rti            ; the NMI while the KERNAL is out: an RTI
        sta NMIV
        lda #>bm_rti
        sta NMIV+1
        jsr bm_colour
        ldx #0
:       sta MATRIX,x
        sta MATRIX+$100,x
        sta MATRIX+$200,x
        sta MATRIX+$2E8,x
        inx
        bne :-
        lda #$20
:       sta SHADOW,x
        sta SHADOW+$100,x
        sta SHADOW+$200,x
        sta SHADOW+$2E8,x
        inx
        bne :-
        lda #<(BSPR/64)         ; sprite 7's pointer (after the matrix)
        sta BSPR_PTR
        pla
        sta R6510
        plp
        rts
bm_rti: rti

; bm_on: the bitmap on: VIC bank 3, the bitmap at $E000, the matrix at
; $D800; cleared, then drawn by the IRQ
bm_on:  lda sc_mode
        bne @r
        lda VIC_MEM
        sta bm_save
        jsr bm_clr
        lda #0
        sta bm_row
        php
        sei
        lda spr_gen             ; (the picture copied at the first IRQ)
        eor #$FF
        sta bm_gen
        lda #1
        sta sc_mode
        lda #$68
        sta exp_mem
        lda #0
        sta exp_bank
        lda CIA2_PRA            ; VIC bank 3
        and #$FC
        sta CIA2_PRA
        lda bm_save
        and #2                  ; (the case kept)
        ora #$68
        sta VIC_MEM
        lda VIC_CTRL1
        ora #$20
        sta VIC_CTRL1
        lda #<bm_frame
        sta sc_frame
        lda #>bm_frame
        sta sc_frame+1
        plp
@r:     rts

; bm_off: text again (the VIC as before bm_on)
bm_off: lda sc_mode
        beq @r
        php
        sei
        lda VIC_CTRL1
        and #<~$20
        sta VIC_CTRL1
        lda CIA2_PRA
        ora #3
        sta CIA2_PRA
        lda VIC_MEM
        and #2
        sta bm_k
        lda bm_save
        and #<~2
        ora bm_k
        sta VIC_MEM
        jsr bm_text
        plp
@r:     rts

; bm_frame: from SCREEN's IRQ: the pointer's picture copied when it
; changed, a scroll seen, then 5 rows compared and what changed drawn.
; The screen not SCREEN's any more (a program set the VIC): text mode
bm_frame:
        lda VIC_MEM
        and #$F8
        cmp #$68
        bne :+
        lda CIA2_PRA
        and #3
        beq @mine
:       jmp bm_text
@mine:  lda bm_busy
        beq :+
        rts
:       lda VIC_MEM             ; the font: upper case or lower
        and #2
        asl a
        asl a
        ora #$D0
        sta bm_case
        lda R6510
        sta bm_io
        lda spr_gen
        cmp bm_gen
        beq :++
        sta bm_gen
        lda #P_CHARROM          ; (I/O out: writes to the RAM under it)
        sta R6510
        ldx #62
:       lda SPR_DATA,x
        sta BSPR,x
        dex
        bpl :-
:       lda #P_ALLRAM           ; (the copy under I/O: all RAM, the
        sta R6510               ;  KERNAL out, until the rows are done)
        jsr bm_scroll
        ldx #5
@rows:  txa
        pha
        lda bm_row
        jsr bm_line
        pla
        tax
        ldy bm_row
        iny
        cpy #25
        bcc :+
        ldy #0
:       sty bm_row
        dex
        bne @rows
        lda bm_io
        sta R6510
        rts

; row_at: A = a row -> the offsets r*40 (bm_t) and r*320 (bm_u)
row_at: sta bm_t
        lda #0
        sta bm_t+1
        lda bm_t                ; r * 40 = r * 32 + r * 8
        asl a
        asl a
        asl a
        sta bm_u                ; (r * 8, r < 32: one byte)
        asl a
        rol bm_t+1
        asl a
        rol bm_t+1
        clc
        adc bm_u
        sta bm_t
        lda bm_t+1
        adc #0
        sta bm_t+1
        lda bm_t                ; r * 320 = (r * 40) * 8
        sta bm_u
        lda bm_t+1
        asl bm_u
        rol a
        asl bm_u
        rol a
        asl bm_u
        rol a
        sta bm_u+1
        rts
bm_t:   .word 0
bm_u:   .word 0

; bm_line: A = a row: its cells unlike the copy drawn
bm_line:
        jsr row_at
        lda bm_t
        sta @s+1
        sta @c+1
        sta @w+1
        sta cl_c
        sta cl_m
        sta cl_m2
        sta cl_sh
        lda bm_t+1
        ora #>TEXT
        sta @s+2
        sta @w+2
        lda bm_t+1
        ora #>SHADOW
        sta @c+2
        sta cl_sh+1
        lda bm_t+1
        ora #>COLRAM
        sta cl_c+1
        sta cl_m+1
        sta cl_m2+1
        lda bm_u
        sta cl_b
        lda bm_u+1
        ora #>BMP
        sta cl_b+1
        ldy #39
@s:     lda TEXT,y
@c:     cmp SHADOW,y
        beq @n
@w:     lda TEXT,y
        jsr bm_draw
@n:     dey
        bpl @s
        rts

; bm_draw: A = the screen code of cell Y of the row (bm_line's): drawn,
; its ink from the colour RAM, the paper kept; the copy too
bm_draw:
        sty i_y
cl_sh = * + 1
        sta SHADOW,y
        ldx #0                  ; its picture: the font at bm_case
        stx i_g
        asl a
        rol i_g
        asl a
        rol i_g
        asl a
        rol i_g
        sta bd_g+1
        lda i_g
        ora bm_case
        sta bd_g+2
        lda bm_io               ; the ink, from the colour RAM (I/O in)
        sta R6510
cl_c = * + 1
        lda COLRAM,y
        asl a
        asl a
        asl a
        asl a
        sta bm_ink
        lda #P_ALLRAM
        sta R6510
cl_m = * + 1
        lda MATRIX,y
        and #$0F
        ora bm_ink
cl_m2 = * + 1
        sta MATRIX,y
        lda #P_CHARROM
        sta R6510
        tya                     ; the bitmap: the row's + Y * 8
        ldx #0
        asl a
        asl a
        asl a
        bcc :+
        inx
:       clc
        adc cl_b
        sta bd_b+1
        txa
        adc cl_b+1
        sta bd_b+2
        ldy #7
bd_g:     lda $D000,y
bd_b:     sta BMP,y
        dey
        bpl bd_g
        lda #P_ALLRAM
        sta R6510
        ldy i_y
        rts
cl_b:   .word 0
i_y:    .byte 0
i_g:    .byte 0
i_k:    .byte 0
i_x:    .byte 0
i_fill: .byte 0
i_base: .byte 0
kt:     .word 0                 ; k rows: * 40, * 320
ku:     .word 0
r_o:    .word 0                 ; region's: the rows moved from, their length
r_m:    .word 0

; bm_scroll: the screen's row 0 is the copy's row k (and row 1 its k+1):
; the KERNAL scrolled k rows; the bitmap, the matrix and the copy moved
; up as much, the rows below cleared (the paper the current)
bm_scroll:
        lda #0
        tax
        jsr rows_eq
        beq @r                  ; row 0 as it was: no scroll
        ldx #1
@k:     stx i_k
        lda #0
        jsr rows_eq
        bne @next
        ldx i_k
        cpx #24
        beq @found
        inx
        lda #1
        jsr rows_eq
        beq @found
@next:  ldx i_k
        inx
        cpx #25
        bcc @k
@r:     rts
@found:
; bm_up: i_k rows scrolled up (all RAM)
bm_up:  lda i_k
        jsr row_at
        lda bm_t
        sta kt
        lda bm_t+1
        sta kt+1
        lda bm_u
        sta ku
        lda bm_u+1
        sta ku+1
        lda #25
        sec
        sbc i_k
        jsr row_at
        ldx #1
:       lda ku,x                ; the bitmap: (ku, u)
        sta r_o,x
        dex
        bpl :-
        lda bm_u
        sta r_m
        lda bm_u+1
        sta r_m+1
        lda #0
        ldx #>BMP
        jsr region
        lda kt                  ; the matrix and the copy: (kt, t)
        sta r_o
        lda kt+1
        sta r_o+1
        lda bm_t
        sta r_m
        lda bm_t+1
        sta r_m+1
        jsr bm_colour
        ldx #>MATRIX
        jsr region
        lda #$20
        ldx #>SHADOW
        jmp region

; rows_eq: A = a row of the screen, X = one of the copy: Z set when alike
rows_eq:
        stx i_x
        jsr row_at
        lda bm_t
        sta @a+1
        lda bm_t+1
        ora #>TEXT
        sta @a+2
        lda i_x
        jsr row_at
        lda bm_t
        sta @b+1
        lda bm_t+1
        ora #>SHADOW
        sta @b+2
        ldy #39
@a:     lda TEXT,y
@b:     cmp SHADOW,y
        bne @r
        dey
        bpl @a
        lda #0
@r:     rts

; region: X = an area's page (the bitmap, the matrix, the copy), A = the
; fill: r_m bytes from base + r_o moved to base, the r_o bytes after them
; filled with A
region: sta i_fill
        stx i_base
        lda #0
        sta mv_d1+1
        sta mv_d2+1
        stx mv_d1+2
        stx mv_d2+2
        lda r_o
        sta mv_s1+1
        sta mv_s2+1
        txa
        clc
        adc r_o+1
        sta mv_s1+2
        sta mv_s2+2
        lda r_m
        sta bm_n
        lda r_m+1
        sta bm_n+1
        ldy #0                  ; the move, ascending: pages, then the rest
        ldx bm_n+1
        beq rg_rest
rg_p:
mv_s1:  lda $FFFF,y
mv_d1:  sta $FFFF,y
        iny
        bne rg_p
        inc mv_s1+2
        inc mv_d1+2
        inc mv_s2+2
        inc mv_d2+2
        dex
        bne rg_p
rg_rest:  ldx bm_n
        beq rg_fill
mv_s2:  lda $FFFF,y
mv_d2:  sta $FFFF,y
        iny
        dex
        bne mv_s2
rg_fill:  lda r_m
        sta fl_d1+1
        sta fl_d2+1
        lda i_base
        clc
        adc r_m+1
        sta fl_d1+2
        sta fl_d2+2
        lda i_fill
        ldy #0
        ldx r_o+1
        beq rg_frest
rg_fp:
fl_d1:  sta $FFFF,y
        iny
        bne rg_fp
        inc fl_d1+2
        inc fl_d2+2
        dex
        bne rg_fp
rg_frest: ldx r_o
        beq rg_r
fl_d2:  sta $FFFF,y
        iny
        dex
        bne fl_d2
rg_r:     rts

; the guard's start part, its copy for the bitmap's mode
g_act_bm:
        g_act_code

BMP_END = *
        .assert BMP_END <= $C800, error, "the bitmap part: past EDITOR"
