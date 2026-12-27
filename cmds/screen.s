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
;   SCREEN BITMAP [LOW|HIGH]  install, the bitmap part too, and switch it
;                   on: HIGH under the KERNAL (VIC bank 3), LOW at $2000
;                   (bank 0, TXTTAB at $4001, on at BASIC's READY); not
;                   asked: LOW with xdos64, else HIGH
;   SCREEN MOUSE    the mouse alone: under the KERNAL, a trampoline in page
;                   2, a copy of the mouse's bytes in DRIVER0; no guard
;                   needed (below, SCREEN MOUSE)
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
; IGONE (the guard, below), IBSOUT with a part, IMAIN with the bitmap's.
;
; The guard: CHECKLIST, MIDIPLAY, READ, txed64 ... write EDITOR ($C000-
; $CBFF, the `#E` of their letters, docs/SYS.md) and would overwrite
; SCREEN. IGONE sees every program start (BASIC's first statement, the
; SYS of line 10, at $0805: from any shell, the launcher, the REU's cache
; or RUN): its letters read there (g_let). With `#E` SCREEN parks: its
; parts off, its vectors as found, the pointer off, its slots free, its
; pages kept under the KERNAL ($F200-$FCFF: below $FD30-$FD4F, which
; RESTOR writes; xdos64's REU window puts back what it borrows), and an
; 18-byte stub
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
; bitmap, in the ROM's font: 5 rows an IRQ compared with a copy ($D000-
; $D3E7, the RAM under I/O), a scroll seen and moved at once. Each cell's
; colours in the matrix: ink (from the colour RAM) high, paper (SC_PAPER)
; low; printing sets the cell's paper, typing keeps it. CHR$(2) on,
; CHR$(130) off, CHR$(1) and a colour's code the paper. Two layouts, set
; at install (bm_lay; SC_BMP, SC_MTX say which, as the C128's VM2):
; HIGH, the bitmap at $E000 (under the KERNAL), the matrix at $D800 (under
; I/O), the pointer's picture copied to $DC00, VIC bank 3; LOW, the bitmap
; at $2000, the matrix at $0C00, the picture at $02C0 as in text, VIC bank
; 0, BASIC from $4001 (TXTTAB): IMAIN (bm_main) makes the move at READY
; and sees a program loaded at $0801 (its first bytes over LOW's mark
; there: TXTTAB back, text again).
; ===========================================================================

        .include "sys.inc"
        .include "caps.inc"
        .include "resmem.inc"
        .include "proginfo.inc"
        .include "driver.inc"
        .include "screen.inc"
        .include "theme.inc"

.define SCREEN_VERSION "0.08"
SC_VER   = $06                  ; (BCD, in the driver; SCREEN MOUSE: + $80)
        .import __DRV_LOAD__, __DRV_RUN__, __BMP_LOAD__, __BMP_RUN__
        .import __FUL_LOAD__, __FUL_RUN__
        .import __GACT_LOAD__, __GACT_RUN__, __GPK_LOAD__, __GPK_RUN__
        .import __MMT_LOAD__, __MMT_RUN__, __MMD_LOAD__, __MMD_RUN__
        .import __MM_LOAD__, __MM_RUN__, __MMV_LOAD__, __MMV_RUN__

        .include "scmouse.inc"  ; (the mouse's code, VIC_ SID_ CIA names)
VIC_CTRL1   = $D011
VIC_RASTER  = $D012
VIC_BG0     = $D021
COLRAM      = $D800
HK_BASE     = KEYLOG - $0F      ; the vectors as offsets from here
P_ALLRAM    = $34               ; R6510: all RAM
P_CHARROM   = $33               ;  the ROMs, the font at $D000 (writes: RAM)
P_KOFF      = $35               ;  the KERNAL and BASIC out, I/O in
P_BASIC     = $37               ;  as BASIC has it
BMP         = $E000             ; HIGH: the bitmap (under the KERNAL),
MATRIX      = $D800             ;  its colours (under I/O): VIC bank 3
BMP_LO      = $2000             ; LOW: the bitmap, its colours, VIC bank 0
MATRIX_LO   = $0C00             ;  (TXTTAB at $4001; MEM_TPA its mark)
TXT_LO      = $4001             ; LOW's TXTTAB, as the C128's GRAPHIC
SHADOW      = $D000             ; what the bitmap shows, as screen codes (under I/O)
BSPR        = $DC00             ; the pointer's picture in VIC bank 3
BSPR_PTR    = MATRIX + $3FF     ; sprite 7's pointer there
PRG_START   = MEM_TPA + 3       ; TXTPTR at a program's first statement
ST_OFS      = $3200             ; the pages parked: $C000-$CAFF + this
                                ;  ($F200-$FCFF: at $3300 DRIVER2 sat on
                                ;  $FD30-$FD4F, RESTOR's, and came back
                                ;  with $CA30-$CA4F broken)
        .assert $CAFF + ST_OFS < $FD30, error, "parked: on RESTOR's $FD30-$FD4F"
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
        prog_info "+PNCEODAXK #H"  ; (E and I, by what it is asked for, in
                                ;  RES_MEM: with #E its guard would park it)

; ===========================================================================
; SCREEN MOUSE, the mouse alone: no part, no guard. Its code is under the
; KERNAL (MM), which programs that write EDITOR leave alone (their letters
; have no H); CINV and NMINV come to it through a trampoline of 19 bytes
; in page 2 (MMT, at P2_STUB: SCREEN's stub, never needed with it), which
; switches the KERNAL out and back. Each IRQ it copies its bytes for
; programs (SC_X ... SC_DRAG) to DRIVER0 (MMD, common/screen.inc's places)
; while the copy's mark and sum are there: a program that writes DRIVER0
; ends the copy (SCREEN MOUSE again makes it), never the mouse.

SC_CHK  = SC_SIG + 24           ; the sum of SC_PAGE ... SC_BTN (13 bytes)
SUM_N   = SC_BTN - SC_PAGE + 1

; ---------------------------------------------------------------------------
; Under the KERNAL: run with the KERNAL out and interrupts off

        .segment "MMV"
.scope mm
m_sig:    .byte "M", SC_VER     ; (mm_there)
d0:       .byte 0               ; 1: DRIVER0's slot taken in DRV_MAP (the core)
mv:                             ; SC_X ... SC_DRAG's own copy
sc_x:     .word 160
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
sc_frame: .word mmd_f_rts
sc_paper: .byte 6
spr_gen:  .byte 0
sc_part:  .byte 0
sc_pause: .byte 0
sc_drag:  .byte 0
MV_N = * - mv
        .assert MV_N = SC_DRAG - SC_X + 1 && sc_seen - mv = SC_SEEN - SC_X, error, "mm: screen.inc's order"
in_potx:  .byte 0
in_poty:  .byte 0
in_p1:    .byte 0
m_old:    .byte 0, 0
md_old:   .byte 0
in_p2:                          ; (vicetest's fake_ports)
md_new:   .byte 0
ma_d:     .byte 0
kb_hold:  .byte 0
wh_prev:  .byte 0
dc_t:     .byte $FF
dc_max:   .byte 24
exp_mem:  .byte $10
exp_bank: .byte 3
old:      .word 0, 0, 0         ; CINV's (+0) and NMINV's (+4) as found, - 1
ent:      .word tr_irq, 0, tr_nmi
klog:     .word 0               ; KEYLOG as it was, while DRIVER0's key has it
pend:     .byte 0               ; RUN/STOP + RESTORE: hooked again next
nok:      .byte 0               ; bit 7: no copy in DRIVER0 this IRQ
kw:       .byte 0               ; $80: DRIVER0's key wanted in KEYLOG
fgn:      .byte 0               ; not 0: sprite 7 moved by a program (mm_upd)
wr:       .byte 0, 0, 0         ; sprite 7 as SCREEN put it: x, y, bit 8
st_i:     .byte 0
st_t:     .word 0
st_s:     .res 6
chain:    .word RESTOR-1, IOINIT-1, CINT-1, tr_irq-1, BASSFT-1   ; RUN/STOP +
                                ; RESTORE as the KERNAL's, hooked again, BASIC

        sc_mouse_subs

; hook: CINV and NMINV to the trampoline (those not yet; the ones found
; kept, - 1)
hook:   ldx #4
@l:     lda CINV,x
        cmp ent,x
        bne @set
        lda CINV+1,x
        cmp ent+1,x
        beq @n
@set:   lda CINV,x
        sec
        sbc #1
        sta old,x
        lda CINV+1,x
        sbc #0
        sta old+1,x
        lda ent,x
        sta CINV,x
        lda ent+1,x
        sta CINV+1,x
@n:     dex
        dex
        dex
        dex
        bpl @l
        lda #0
        sta pend
        rts

; mm_upd: ptr_upd, unless a program moves sprite 7 itself (txed64's
; pointer is block 11 too, and SCREEN MOUSE does not park): then left to
; it while it is on
mm_upd: lda VIC_SPREN
        and #PTR_BIT
        beq @mine               ; off: SCREEN's to take
        lda fgn
        bne @r
        lda VIC_SPR7X           ; where SCREEN put it?
        cmp wr
        bne @fgn
        lda VIC_SPR7Y
        cmp wr+1
        bne @fgn
        lda VIC_SPRXHI
        and #PTR_BIT
        cmp wr+2
        bne @fgn
@mine:  lda #0
        sta fgn
        jsr ptr_upd
        lda VIC_SPR7X
        sta wr
        lda VIC_SPR7Y
        sta wr+1
        lda VIC_SPRXHI
        and #PTR_BIT
        sta wr+2
@r:     rts
@fgn:   lda #1
        sta fgn
        rts

; mir_ok: carry clear when DRIVER0 holds the copy: its first 8 bytes as
; MMD's and the sum of SC_PAGE ... SC_BTN as kept
mir_ok: ldx #7
:       lda SC_PAGE,x
        cmp mark,x
        bne @no
        dex
        bpl :-
        jsr mir_sum
        cmp SC_CHK
        bne @no
        clc
        rts
@no:    sec
        rts
mark:   drv_header DC_POINTER, SCK_1351, mmd_f_hook-mmd_pg, mmd_f_shape-mmd_pg, mmd_f_list-mmd_pg
        .byte "SC", SC_VER | $80

; mir_out: the bytes to DRIVER0 (KEYLOG's too), the sum
mir_out:
        ldx #MV_N-1
:       lda mv,x
        sta SC_X,x
        dex
        bpl :-
        lda klog
        sta mmd_kold
        lda klog+1
        sta mmd_kold+1
        jsr mir_sum
        sta SC_CHK
        rts
mir_sum:
        lda #0
        ldx #SUM_N-1
:       eor SC_PAGE,x
        dex
        bpl :-
        rts

nrti:   rti                     ; (NMI under the KERNAL, without the core)
MMV_END = *

        .segment "MM"
; go: from the trampoline. C clear: the IRQ (or, pend set, the chain's
; hooking again); set: the NMI
go:     bcc :+
        jmp nmi
:       lda pend
        beq :+
        jmp hook
:       jsr mir_ok              ; DRIVER0's bytes in (a program's writes:
        ror nok                 ;  clicks cleared, the shape, SC_SHOW)
        bit nok
        bmi :++
        ldx #MV_N-1
:       lda SC_X,x
        sta mv,x
        dex
        bpl :-
:       sc_mouse_irq mm_upd
        lda kb_hold             ; KEYLOG: DRIVER0's key while a line is
        beq :+                  ;  held and the copy is there, else as
        lda nok                 ;  it was
        eor #$80
        and #$80
:       sta kw
        ldx KEYLOG
        ldy KEYLOG+1
        cpx #<mmd_key
        bne @not
        cpy #>mmd_key
        bne @not
        lda kw                  ; ours now: kept, or back
        bne @kok
        lda klog
        sta KEYLOG
        lda klog+1
        sta KEYLOG+1
        jmp @kok
@not:   lda kw                  ; not ours: ours, or left
        beq @kok
        stx klog
        sty klog+1
        stx mmd_kold
        sty mmd_kold+1
        lda #<mmd_key
        sta KEYLOG
        lda #>mmd_key
        sta KEYLOG+1
@kok:   bit nok
        bmi :+
        jsr mir_out
:       lda old
        ldy old+1
        jsr push_t              ; then the IRQ as found
        rts

; nmi: RUN/STOP held: the chain under the trampoline's bytes (RESTOR,
; IOINIT, CINT as the KERNAL's NMI does, then the trampoline's IRQ entry
; with pend set: hooked again; then BASIC's warm start); else the NMI as
; found
nmi:    lda #$7F                ; RUN/STOP held? (column 7, row 7)
        sta CIA1_PRA
        lda CIA1_PRB
        bmi @pass
        lda #1
        sta pend
        lda #8
        sta st_i
:       ldx st_i
        lda chain,x
        ldy chain+1,x
        jsr push_t
        dec st_i
        dec st_i
        bpl :-
        rts
@pass:  lda old+4
        ldy old+5
        jsr push_t
        rts

; push_t: A/Y (an address - 1) put under the trampoline's two bytes and
; go's return, for the trampoline's RTS
push_t: sta st_t
        sty st_t+1
        ldx #5
:       pla
        sta st_s,x
        dex
        bpl :-
        lda st_t+1
        pha
        lda st_t
        pha
        ldx #0
:       lda st_s,x
        pha
        inx
        cpx #6
        bne :-
        rts

.endscope
MM_END = *
        .assert MM_END <= $FFFA, error, "SCREEN MOUSE: into the CPU's vectors"

        .segment "MMT"
tr_irq: clc                     ; CINV: C clear
        .byte $24               ; (BIT zp: the SEC skipped)
tr_nmi: sec                     ; NMINV: C set
        pha                     ; (the NMI's A, for the KERNAL's NMI)
        lda R6510
        pha
        lda #P_KOFF
        sta R6510
        jsr mm::go              ; (it puts under these where to go next)
        pla
        sta R6510
        pla
        rts                     ; the IRQ, the NMI or the chain mm::go chose
TR_END = *
        .assert TR_END <= P2_SPRITE, error, "the trampoline: past P2_STUB's bytes"

; ---------------------------------------------------------------------------
; DRIVER0's copy: the header, "SC" and the version + $80, the bytes, the
; sum, then what runs there: the functions, KEYLOG's while a button is held


        .segment "MMD"
mmd_pg:     drv_header DC_POINTER, SCK_1351, mmd_f_hook-mmd_pg, mmd_f_shape-mmd_pg, mmd_f_list-mmd_pg
        .byte "SC", SC_VER | $80
        .res SC_DRAG - SC_X + 1 ; (mm's bytes, copied here)
        .res SC_CHK - SC_PAGE - (* - mmd_pg), 0
        .byte 0                 ; the sum
        .res SC_OUT - SC_PAGE - (* - mmd_pg), 0
        .word 0                 ; no bitmap
mmd_kold:   .word 0                 ; KEYLOG as it was (mmd_key)
; mmd_key: KEYLOG while a mouse line is held: no mmd_key (SFDX $40, no SHIFT)
mmd_key:    lda #$40
        sta SFDX
        lda #0
        sta SHFLAG
        jmp (mmd_kold)
; mmd_f_hook: the vectors in again
mmd_f_hook: php
        sei
        lda R6510
        pha
        lda #P_KOFF
        sta R6510
        jsr mm::hook
        pla
        sta R6510
        plp
        rts
; mmd_f_shape: A/X a picture (63 bytes, its colour), Y its hot spot's x
mmd_f_shape:
        sta @s+1
        stx @s+2
        sty SC_HOT
        ldy #63
@s:     lda $FFFF,y
        sta SPR_DATA,y
        dey
        bpl @s
        inc SC_GEN
mmd_f_rts:  rts
mmd_f_list: sec                     ; (no FULL)
        rts
MMD_END = *
        .assert MMD_END <= DRIVER0 + 256, error, "SCREEN MOUSE's copy: one page"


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
:       cmp #'M'
        bne :+
        jmp mouse
:       cmp #'F'
        bne :+
        jmp full
:       cmp #'B'
        beq :+
        jmp small
:       lda BUF,x               ; BITMAP: to its word's end,
        beq @auto
        inx
        cmp #' '
        bne :-
:       lda BUF,x               ;  then the next word's letter
        inx
        cmp #' '
        beq :-
        cmp #'L'
        beq @low
        cmp #'H'
        beq @high
@auto:  jsr core_up             ; the layout: LOW with xdos64 (its library
        bcc @low                ;  under the KERNAL), else HIGH
@high:  jsr core_up             ; HIGH: the RAM under the KERNAL free?
        bcs :+
        ldx #t_nobmp-t
        jmp msg
:       lda #0
        .byte $2C               ; (BIT abs: the LDA skipped)
@low:   lda #1
        sta lay
        jsr install
        bcs @r
        lda sc_part
        cmp #1
        beq :+
        jsr part_free
        bcs @r
        jsr bmp_load
:       lda #RM_EDITOR | RM_IO
        jsr res_set
        lda #SC_BMP_OFF         ; (on in another layout: off first)
        jsr CHROUT
        lda lay
        jsr bm_lay
        jsr g_put
        lda #SC_BMP_ON
        jsr CHROUT
        ldx #t_bmon-t
        lda lay
        beq :+
        ldx #t_bmlow-t
:       jsr msg
@r:     rts
lay:    .byte 0                 ; 0 HIGH, 1 LOW

small:  jsr install
        bcs :+
        lda #RM_EDITOR          ; (DRIVER0-2)
        jsr res_set
        jmp g_put
:       rts

; res_set: A, the areas SCREEN holds now (RES_MEM, resmem.inc: E and I are
; its), the others' bits kept
res_set:
        pha
        res_there
        bne @no
        lda RES_MEM
        and #<~(RM_EDITOR | RM_IO)
        sta RES_MEM
        lda IMAIN+1             ; (CEDIT there: EDITOR is its too)
        cmp #>MEM_EDITOR
        bcc :+
        cmp #>MEM_DRIVERS
        bcs :+
        inc RES_MEM             ; (bit 0)
:       pla
        ora RES_MEM
        sta RES_MEM
        rts
@no:    pla
        rts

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
        lda #RM_EDITOR
        jsr res_set
        lda #<ft_frame
        sta sc_frame
        lda #>ft_frame
        sta sc_frame+1
        lda #<ft_pout        ; IBSOUT: the PETSCII codes
        sta sc_out
        lda #>ft_pout
        sta sc_out+1
        lda #0                  ; (no IMAIN: the bitmap's)
        sta sc_main
        sta sc_main+1
        jsr f_hook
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
        jsr mm_there            ; SCREEN MOUSE there: off first
        bcs :+
        ldx #t_first-t
        jsr msg
        sec
        rts
:       jsr sc_there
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
:       jsr dc_get
        sta dc_max
        jsr pot_now
        sta m_old
        sty m_old+1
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

; dc_get: A = the double click's time in frames (PREFS' KEEP_PREFS2)
dc_get: lda KEEP_PREFS2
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
        rts
dc_tab: .byte 24, 36, 50, 15    ; frames: normal, long, longer, short

; pot_now: A/Y = the POT lines now: the mouse from where it is (a whole
; measure of the POT lines waited for)
pot_now:
        lda #$7F
        sta CIA1_PRA
        ldx #10
:       lda VIC_RASTER
:       cmp VIC_RASTER
        beq :-
        dex
        bne :--
        lda SID_POTX
        ldy SID_POTY
        rts

; arrow_put: the arrow as the pointer's picture, its colour the system's
; (SCREEN MOUSE: its hot spot 0, mm's start)
arrow_put:
        ldx #0
        lda #COL_POINTER
        jsr prefs_ptr
        sta arrow+63
        ldx #63
:       lda arrow,x
        sta SPR_DATA,x
        dex
        bpl :-
        rts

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
        lda #<bm_pout        ; (the PETSCII codes, then bm_out)
        sta sc_out
        lda #>bm_pout
        sta sc_out+1
        lda #<bm_main        ; (IMAIN: LOW's work at READY)
        sta sc_main
        lda #>bm_main
        sta sc_main+1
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
remove: jsr mm_there
        bcs :+
        jmp mm_remove
:       jsr sc_there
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
        ldx #HK_N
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
        jsr ptr_off
        lda #0
        sta SC_SIG              ; not there any more
        sta sc_part
        plp
        lda #0
        jsr res_set
        jsr core_up
        bcs not_there
        lda DRV_MAP
        and #<~7
        sta DRV_MAP
not_there:
        ldx #t_off-t
        jmp msg

; ptr_off: the pointer off, if it is SCREEN's
ptr_off:
        lda SPR_PTR7
        cmp #SPR_DATA/64
        bne :+
        lda VIC_SPREN
        and #<~PTR_BIT
        sta VIC_SPREN
:       rts

status: jsr mm_there
        bcs :+
        jmp mm_status
:       jsr sc_there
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
        lda sc_bmp
        bmi :+
        ldx #t_bmlow-t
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
        lda SC_SIG+2            ; (SCREEN MOUSE's copy: SC_VER + $80)
        cmp #SC_VER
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
t_bmlow:  .byte "BITMAP LOW ON", 0
t_bmoff:  .byte "BITMAP OFF", 0
t_fon:    .byte "FULL ON", 0
t_fpause: .byte "FULL PAUSED", 0
t_first:  .byte "?SCREEN OFF FIRST", 0
t_inuse:  .byte "?DRIVER0-2 IN USE", 0
t_busy:   .byte "?IRQ CHAINED: KEPT", 0
t_nobmp:  .byte "?NO BITMAP HIGH WITH XDOS64", 0
t_mon:    .byte "SCREEN ", SCREEN_VERSION, " MOUSE ON", 0
t_nocopy: .byte "DRIVER0 NOT COPIED", 0
        .assert * - t < 256, error, "msg: the texts in a page"
        .include "prefs.inc"    ; (prefs_ptr)

; ===========================================================================
; SCREEN MOUSE's installer: the trampoline in page 2, the code under the
; KERNAL, the copy in DRIVER0 (MMD); again: hooked again, the copy again

mouse:  jsr sc_there            ; the whole driver there: off first
        bcs :+
        ldx #t_first-t
        jmp msg
:       jsr mm_there
        bcc @again
        sei
        ldx #TR_END-tr_irq-1    ; the trampoline
:       lda __MMT_LOAD__,x
        sta __MMT_RUN__,x
        dex
        bpl :-
        lda #<mmv_cp            ; the code (writes reach the RAM under the
        ldx #>mmv_cp            ;  KERNAL)
        jsr copy
        lda #<mm_cp
        ldx #>mm_cp
        jsr copy
        cli
        jsr dc_get              ; the double click's time (PREFS)
        sta mm::dc_max
        jsr pot_now
        sta mm::m_old
        sty mm::m_old+1
        jsr arrow_put
        jsr core_up             ; NMI under the KERNAL: an RTI (the core's
        bcc @again              ;  is one already)
        lda #<mm::nrti
        sta NMIV
        lda #>mm::nrti
        sta NMIV+1
@again: jsr core_up             ; DRIVER0's copy: with the core, its slot
        bcs @copy               ;  free, or ours
        lda #<mm::d0
        ldx #>mm::d0
        jsr kread
        bne :+
        lda DRV_MAP
        lsr a
        bcs @hook               ; (another driver's: no copy)
        lda DRV_MAP
        ora #1
        sta DRV_MAP
:       lda #1
        sta mm::d0
@copy:  sei
        ldx #MMD_END-mmd_pg-1
:       lda __MMD_LOAD__,x
        sta __MMD_RUN__,x
        dex
        bpl :-
        lda #<mm::mir_out       ; the bytes as they are now
        ldx #>mm::mir_out
        jsr kcall
@hook:  lda #<mm::hook
        ldx #>mm::hook
        jsr kcall
        ldx #t_mon-t
        jsr msg
        lda SC_SIG+2
        cmp #SC_VER | $80
        beq :+
        ldx #t_nocopy-t
        jmp msg
:       rts

; copy: A/X = 6 bytes: from, to, how many (sei: under the KERNAL)
copy:   sta @p+1
        stx @p+2
        ldx #5
@p:     lda $FFFF,x
        sta cp_par,x
        dex
        bpl @p
        lda cp_par
        sta @s+1
        lda cp_par+1
        sta @s+2
        lda cp_par+2
        sta @d+1
        lda cp_par+3
        sta @d+2
        ldx cp_par+4
        ldy cp_par+5
@s:     lda $FFFF
@d:     sta $FFFF
        inc @s+1
        bne :+
        inc @s+2
:       inc @d+1
        bne :+
        inc @d+2
:       cpx #0
        bne :+
        dey
:       dex
        bne @s
        tya
        bne @s
        rts
cp_par: .res 6
mmv_cp: .word __MMV_LOAD__, __MMV_RUN__, mm::MMV_END - __MMV_RUN__
mm_cp:  .word __MM_LOAD__, __MM_RUN__, MM_END - __MM_RUN__

; mm_there: carry clear when SCREEN MOUSE is installed (its mark under
; the KERNAL and its trampoline in page 2)
mm_there:
        ldx #TR_END-tr_irq-1
:       lda __MMT_RUN__,x
        cmp __MMT_LOAD__,x
        bne @no
        dex
        bpl :-
        lda #<mm::m_sig
        ldx #>mm::m_sig
        jsr kread
        cmp #'M'
        bne @no
        lda #<(mm::m_sig+1)
        ldx #>(mm::m_sig+1)
        jsr kread
        cmp #SC_VER
        bne @no
        clc
        rts
@no:    sec
        rts

mm_status:
        ldx #t_mon-t
        jsr msg
        lda #<mm::sc_seen
        ldx #>mm::sc_seen
        jsr kread
        ldx #t_mouse-t
        tay
        bne :+
        ldx #t_nomouse-t
:       jmp msg

; mm_remove: out, if its IRQ is the first (as remove)
mm_remove:
        lda CINV+1
        cmp #>tr_irq
        bne :+
        lda CINV
        cmp #<tr_irq
        beq :++
:       ldx #t_busy-t
        jmp msg
:       lda #<mm_unhook
        ldx #>mm_unhook
        jsr kcall
        jsr ptr_off
        ldx #7                  ; DRIVER0's copy, if it is ours
:       lda SC_PAGE,x
        cmp __MMD_LOAD__,x
        bne :+
        dex
        bpl :-
        lda #0
        sta SC_SIG
:       jsr core_up
        bcs :+
        lda #<mm::d0
        ldx #>mm::d0
        jsr kread
        beq :+
        lda DRV_MAP
        and #<~1
        sta DRV_MAP
:       ldx #t_off-t
        jmp msg

; mm_unhook (kcall, the KERNAL out): the vectors as found (those still
; ours), KEYLOG too; the mark off
mm_unhook:
        ldx #4
@l:     lda CINV,x
        cmp mm::ent,x
        bne @n
        lda CINV+1,x
        cmp mm::ent+1,x
        bne @n
        lda mm::old,x
        clc
        adc #1
        sta CINV,x
        lda mm::old+1,x
        adc #0
        sta CINV+1,x
@n:     dex
        dex
        dex
        dex
        bpl @l
        lda KEYLOG
        cmp #<mmd_key
        bne :+
        lda KEYLOG+1
        cmp #>mmd_key
        bne :+
        lda mm::klog
        sta KEYLOG
        lda mm::klog+1
        sta KEYLOG+1
:       lda #0
        sta mm::m_sig
        rts

; kcall: JSR A/X with the KERNAL out, interrupts off
kcall:  sta @j+1
        stx @j+2
        php
        sei
        lda R6510
        pha
        lda #P_KOFF
        sta R6510
@j:     jsr $FFFF
        pla
        sta R6510
        plp
        rts

; kread: A = the byte at A/X in the RAM under the KERNAL (Z by it)
kread:  sta @a+1
        stx @a+2
        php
        sei
        lda R6510
        pha
        lda #P_KOFF
        sta R6510
@a:     ldy $FFFF
        pla
        sta R6510
        plp
        tya
        rts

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
sc_main:  .word 0               ; (the 6th: IMAIN, the bitmap's: LOW at READY)
sc_bmp:   .byte 0               ; the bitmap's page: $E0 HIGH, $20 LOW
sc_mtx:   .byte 0               ;  its colours' page: $D8 HIGH, $0C LOW
        .assert sc_x = SC_X && sc_btn = SC_BTN && sc_wheel = SC_WHEEL && sc_col = SC_COL, error, "screen.inc"
        .assert sc_seen = SC_SEEN && sc_mode = SC_MODE && sc_show = SC_SHOW && sc_hot = SC_HOT, error, "screen.inc"
        .assert sc_frame = SC_FRAME && sc_out = SC_OUT && sc_paper = SC_PAPER && spr_gen = SC_GEN, error, "screen.inc"
        .assert sc_part = SC_PART && sc_pause = SC_PAUSE && sc_drag = SC_DRAG && sc_page+5 = SC_SIG, error, "screen.inc"
        .assert sc_bmp = SC_BMP && sc_mtx = SC_MTX, error, "screen.inc"

hk_old:   .word 0, 0, 0, 0, 0, 0 ; the vectors as found (KEYLOG, CINV, NMINV, IGONE, IBSOUT, IMAIN)
old_key = hk_old
old_irq = hk_old+2
old_nmi = hk_old+4
old_gone = hk_old+6
old_out = hk_old+8
old_main = hk_old+10
hk_off:   .byte <(KEYLOG-HK_BASE), <(CINV-HK_BASE), <(NMINV-HK_BASE), <(IGONE-HK_BASE), <(IBSOUT-HK_BASE), <(IMAIN-HK_BASE)
        .assert IBSOUT-HK_BASE < 255 && KEYLOG >= HK_BASE && IGONE > HK_BASE && IMAIN > HK_BASE, error, "hk_off"
HK_N = 2 * 5                    ; (the last vector's offset in hk_new)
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
        ldx #HK_N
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
sc_irq:
        sc_mouse_irq ptr_upd
        jsr @frame
        jmp (old_irq)
@frame: jmp (sc_frame)

        sc_mouse_subs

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
        ldx #HK_N               ; the vectors as found (those still ours)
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

; pet_out next: IBSOUT with a part (FULL, the bitmap): SCREEN's PETSCII
; codes (docs/CONSOLE.md, PETSCII extensions), to the screen and out of
; quotes, then `next` (A the character, X and Y as given):
;   ESC = row col  the cursor there (each + 32; row 0-24, col 0-39, kept
;                  in), as the ADM-3A's; ESC and another: that other alone
;   RVS ON + CLR   the border the old background, the background the text
;                  colour, the text colour the old background, RVS off;
;                  then CLR (the first run64's vdc64, feature_bgcolor)
VIC_BORDER  = $D020
.macro pet_out next
px_out: pha
        lda DFLTO
        cmp #3
        bne @pass
        lda QTSW                ; (in quotes, inserting: as the KERNAL's)
        ora INSRT
        bne @pass
        pla
        stx px_x
        ldx px_st               ; 0, or ESC (1), "=" (2), the row (3) seen
        bne @seq
        cmp #$1B
        beq @more
        cmp #$93
        bne @nx
        ldx RVS
        beq @nx
        lda VIC_BG0             ; the colours from RVS ON + CLR
        and #$0F
        tax
        stx VIC_BORDER
        lda COLOR
        sta VIC_BG0
        stx COLOR
        ldx #0
        stx RVS
        lda #$93
@nx:    ldx px_x
        jmp next
@more:  inc px_st
@eat:   ldx px_x
        clc
        rts
@pass:  pla
        jmp next
@seq:   dex
        bne @rc
        cmp #'='
        beq @more
        ldx #0                  ; ESC and another: that other
        stx px_st
        beq @nx
@rc:    dex
        bne @col
        sec                     ; the row
        sbc #32
        cmp #25
        bcc :+
        lda #24
:       sta px_r
        jmp @more
@col:   sty px_y                ; the column: there
        sec
        sbc #32
        cmp #40
        bcc :+
        lda #39
:       tay
        ldx px_r
        lda #0
        sta px_st
        clc
        jsr PLOT
        ldy px_y
        jmp @eat
px_st:  .byte 0
px_r:   .byte 0
px_x:   .byte 0
px_y:   .byte 0
.endmacro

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
ft_pout:                        ; (fx::px_out)
.scope fx
        pet_out ft_kout         ; (IBSOUT: the codes)
.endscope
ft_kout: jmp (old_out)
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
        ora bm_pend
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
        sta bm_pend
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
bm_low:   .byte 0               ; the layout: 0 HIGH, 1 LOW (bm_lay)
bm_vm:    .byte $68             ; $D018 for it (the matrix, the bitmap)
bm_bk:    .byte 0               ; $DD00 AND 3 for it (0: bank 3)
bm_sp:    .byte <(BSPR/64)      ; sprite 7's pointer there
bm_mt:    .byte >(MATRIX-TEXT)  ; the matrix's page - the text's
bm_pend:  .byte 0               ; LOW: on at the next READY (bm_main)
bm_tt:    .byte 0               ; LOW: TXTTAB moved to TXT_LO by SCREEN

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
:       jsr bm_ok               ; (LOW: a program over it: text)
        bcs @text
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

bm_pout:                        ; (bx::px_out)
.scope bx
        pet_out bm_out          ; (IBSOUT: the codes, then the bitmap's)
.endscope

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
        adc bm_mt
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
        lda sc_bmp              ; (8000 bytes: HIGH's guard from $FF40)
        sta @b+2
        clc
        adc #31
        sta @e+2
        ldx sc_mtx              ; (the matrix's four pages)
        stx @m0+2
        inx
        stx @m1+2
        inx
        stx @m2+2
        stx @m3+2
        inx
        stx @sp+2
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
@e:     sta BMP+31*256,y
        dey
        bpl @e
        lda #<bm_rti            ; the NMI while the KERNAL is out: an RTI
        sta NMIV
        lda #>bm_rti
        sta NMIV+1
        jsr bm_colour
        ldx #0
@m0:    sta MATRIX,x
@m1:    sta MATRIX+$100,x
@m2:    sta MATRIX+$200,x
@m3:    sta MATRIX+$2E8,x
        inx
        bne @m0
        lda #$20
:       sta SHADOW,x
        sta SHADOW+$100,x
        sta SHADOW+$200,x
        sta SHADOW+$2E8,x
        inx
        bne :-
        lda bm_sp               ; sprite 7's pointer (after the matrix)
@sp:    sta BSPR_PTR
        pla
        sta R6510
        plp
        rts
bm_rti: rti

; bm_on: the bitmap on: VIC bank 3, the bitmap at $E000, the matrix at
; $D800; cleared, then drawn by the IRQ
bm_on:  lda sc_mode
        bne @r
        lda bm_low              ; LOW: TXTTAB up and its mark there? else
        beq @go                 ;  at the next READY (bm_main)
        jsr bm_mk
        bcc @go
        lda #1
        sta bm_pend
@r:     rts
@go:    lda VIC_MEM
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
        lda bm_vm
        sta exp_mem
        lda bm_bk
        sta exp_bank
        lda CIA2_PRA            ; VIC bank 3 (LOW: 0)
        and #$FC
        ora bm_bk
        sta CIA2_PRA
        lda bm_save
        and #2                  ; (the case kept)
        ora bm_vm
        sta VIC_MEM
        lda VIC_CTRL1
        ora #$20
        sta VIC_CTRL1
        lda #<bm_frame
        sta sc_frame
        lda #>bm_frame
        sta sc_frame+1
        plp
        rts

; bm_off: text again (the VIC as before bm_on); LOW's wait ended
bm_off: lda #0
        sta bm_pend
        lda sc_mode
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
        cmp bm_vm
        bne :+
        lda CIA2_PRA
        and #3
        cmp bm_bk
        beq @mine
:       jmp bm_text
@mine:  jsr bm_ok               ; (LOW: a program loaded over it: text)
        bcs :+
        lda bm_busy
        beq :++
:       rts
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
        lda bm_t+1
        ora sc_mtx
        sta cl_m+1
        sta cl_m2+1
        lda bm_u
        sta cl_b
        lda bm_u+1
        ora sc_bmp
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
        ldx sc_bmp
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
        ldx sc_mtx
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

; bm_lay: A = the layout (0 HIGH, 1 LOW): the bitmap's places, the VIC's
; values for them (the bitmap off)
bm_lay: tax
        stx bm_low
        lda ly_bmp,x
        sta sc_bmp
        lda ly_mtx,x
        sta sc_mtx
        sec
        sbc #>TEXT
        sta bm_mt
        lda ly_vm,x
        sta bm_vm
        lda ly_bk,x
        sta bm_bk
        lda ly_sp,x
        sta bm_sp
        rts
ly_bmp: .byte >BMP, >BMP_LO
ly_mtx: .byte >MATRIX, >MATRIX_LO
ly_vm:  .byte $68, ((MATRIX_LO & $3C00) >> 6) | 8
ly_bk:  .byte 0, 3
ly_sp:  .byte <(BSPR/64), SPR_DATA/64
        .assert (BMP_LO & $3FFF) = $2000 && MATRIX_LO < $1000, error, "LOW: VIC bank 0"

; bm_ok: carry clear when the bitmap is on and still SCREEN's (LOW: bm_mk),
; else carry set (LOW's memory taken: text again, bm_off); A kept
bm_ok:  ldx sc_mode
        beq @no
        ldx bm_low
        beq @yes
        pha
        jsr bm_mk
        bcc @ok
        jsr bm_off
        pla
@no:    sec
        rts
@ok:    pla
@yes:   clc
        rts

; bm_mk: carry clear when LOW's memory is its own: TXTTAB above it and the
; mark at MEM_TPA (a program loaded there, a shell come back, writes it
; first: from the disk, the REU's cache, the REU's swap)
bm_mk:  lda TXTTAB+1
        cmp #>TXT_LO
        bcc @no
        ldx #3
:       lda MEM_TPA,x
        cmp bm_sig,x
        bne @no
        dex
        bpl :-
        clc
        rts
@no:    sec
        rts
bm_sig: .byte "SC", $C2, $CD

; bm_main: IMAIN, BASIC's direct mode (READY, each line typed). LOW: a
; program loaded over the bitmap (its mark gone): TXTTAB back at MEM_TPA,
; as for any load there. The bitmap asked for (bm_pend) with TXTTAB below
; TXT_LO: NEW there when the program at TXTTAB is none or machine code
; (its first statement SYS: SCREEN itself, a shell); a BASIC program is
; kept and the bitmap stays off, with ?PROGRAM IN THE WAY (0.07; until
; 0.06 it was moved up, as the C128's GRAPHIC does). Then the mark
; written, the bitmap on
TK_SYS = $9E                    ; (BASIC's token)
bm_main:
        lda bm_tt
        beq @pend
        jsr bm_mk
        bcc @pend
        lda #0                  ; TXTTAB back
        sta bm_tt
        sta MEM_TPA-1
        lda #<MEM_TPA
        sta TXTTAB
        lda #>MEM_TPA
        sta TXTTAB+1
        jsr LNKPRG
        jsr bm_off
@pend:  lda bm_pend
        and bm_low
        bne :+
        jmp (old_main)
:       lda #0
        sta bm_pend
        lda TXTTAB+1
        cmp #>TXT_LO
        bcs @mark               ; (above already: kept)
        ldy #1                  ; none (a 0 link), or SYS first?
        lda (TXTTAB),y
        beq @new
        ldy #4
        lda (TXTTAB),y
        cmp #TK_SYS
        bne @move
@new:   lda #0                  ; NEW at TXT_LO
        sta TXT_LO
        sta TXT_LO+1
        lda #<(TXT_LO+2)
        ldy #>(TXT_LO+2)
        bne @set                ; (A: <(TXT_LO+2), not 0)
@move:  ldx #0                  ; a BASIC program: kept, the bitmap not
:       lda bm_way,x            ;  on (the user: "CHR$(2) never moves a
        beq @r                  ;  program"): SAVE, NEW, CHR$(2), LOAD
        jsr CHROUT
        inx
        bne :-
@set:   sta VARTAB
        sty VARTAB+1
        lda #0
        sta TXT_LO-1
        lda #<TXT_LO
        sta TXTTAB
        lda #>TXT_LO
        sta TXTTAB+1
        jsr LNKPRG
        jsr RUNC                ; (CLR: the stack reset, so no RTS after)
        inc bm_tt
@mark:  ldx #3
:       lda bm_sig,x
        sta MEM_TPA,x
        dex
        bpl :-
        jsr bm_on
@r:     jmp (old_main)

bm_way:   .byte 13, "?PROGRAM IN THE WAY: SAVE, NEW", 13, 0

; the guard's start part, its copy for the bitmap's mode
g_act_bm:
        g_act_code

BMP_END = *
        .assert BMP_END <= $C800, error, "the bitmap part: past EDITOR"

