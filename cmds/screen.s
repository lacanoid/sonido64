; ===========================================================================
; screen - SCREEN, the console driver (docs/CONSOLE.md): the 1351 mouse
; and its pointer for every program, from one IRQ; the text on a hires
; bitmap as an option
;
;   SCREEN          install (again: its vectors hooked again)
;   SCREEN OFF      remove (the vectors as found, the slots free)
;   SCREEN ?        what is there
;   SCREEN BITMAP   install, the bitmap part too, and switch it on (only
;                   with the RAM under the KERNAL free: not with xdos64)
;
; The driver (segment DRV, copied to DRIVER0-2, $C800-$CAFF): the header
; (driver.inc), "SC" and the version, the mouse's bytes at fixed places
; (common/screen.inc), then the code. Its vectors: CINV (the KERNAL's
; IRQ, 60 a second: the mouse read, the pointer moved, then the IRQ it
; found), KEYLOG (while a mouse button or the wheel holds a line of port
; 1 low, the KERNAL's scan finds no key: a click types nothing), NMINV
; (RUN/STOP + RESTORE as the KERNAL does it, then SCREEN hooked again
; and BASIC's warm start: it stays), IBSOUT with the bitmap part.
;
; The pointer: sprite 7, its picture at $02C0 (block 11), shown once the
; mouse has moved, while the screen is the one SCREEN draws on ($D018 and
; the VIC's bank): taken when sprite 7 is off, moved while its pointer
; ($07FF) is SCREEN's, left alone when a program has put its own there
; (its own pointer, ports.inc's).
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

.define SCREEN_VERSION "0.01"
SC_VER   = $01                  ; (BCD, in the driver)
        .import __DRV_LOAD__, __DRV_RUN__, __BMP_LOAD__, __BMP_RUN__

VIC_SPR7X   = $D00E
VIC_SPR7Y   = $D00F
VIC_SPRXHI  = $D010
VIC_CTRL1   = $D011
VIC_RASTER  = $D012
VIC_SPREN   = $D015
VIC_MEM     = $D018
VIC_SPR7COL = $D02E
SID_POTX    = $D419
SID_POTY    = $D41A
CIA1_PRA    = $DC00
CIA1_PRB    = $DC01
CIA2_PRA    = $DD00
COLRAM      = $D800
TEXT        = $0400             ; the KERNAL's screen
SPR_PTR7    = TEXT + $3FF       ; sprite 7's pointer (text mode)
SPR_DATA    = $02C0             ; its picture: block 11 (free to programs)
PTR_BIT     = $80
MB_LEFT     = $10
MB_RIGHT    = $01
HK_BASE     = KEYLOG - $0F      ; the vectors as offsets from here
P_ALLRAM    = $34               ; R6510: all RAM
P_CHARROM   = $33               ;  the ROMs, the font at $D000 (writes: RAM)
BMP         = $E000             ; the bitmap (under the KERNAL)
MATRIX      = $D800             ; its colours (under I/O)
SHADOW      = $D000             ; what the bitmap shows, as screen codes (under I/O)
BSPR        = $DC00             ; the pointer's picture in VIC bank 3
BSPR_PTR    = MATRIX + $3FF     ; sprite 7's pointer there

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEODAK #EH"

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
:       cmp #'B'
        bne install
        jsr core_up             ; the bitmap: the RAM under the KERNAL free?
        bcs :+
        ldx #t_nobmp-t
        jmp msg
:       jsr install
        bcs @r
        jsr bmp_load
        lda #SC_BMP_ON
        jsr CHROUT
        ldx #t_bmon-t
        jsr msg
@r:     rts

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

; bmp_load: the bitmap part into EDITOR, its CHROUT hooked
bmp_load:
        ldx #0
:       .repeat 8, i            ; (all EDITOR, $C000-$C7FF)
        lda __BMP_LOAD__+i*256,x
        sta __BMP_RUN__+i*256,x
        .endrep
        inx
        bne :-
        lda #<bm_out
        sta sc_out
        lda #>bm_out
        sta sc_out+1
        jmp f_hook

; remove: SCREEN out, if its IRQ is the first (else it is kept: another
; vector chained after it would be lost)
remove: jsr sc_there
        bcs not_there
        lda CINV+1
        cmp #>sc_irq
        beq :+
        ldx #t_busy-t
        jmp msg
:       lda sc_mode             ; the bitmap off first
        beq :+
        lda #SC_BMP_OFF
        jsr CHROUT
:       php
        sei
        ldx #6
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
        lda sc_out+1
        beq @r
        ldx #t_bmoff-t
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
t_inuse:  .byte "?DRIVER0-2 IN USE", 0
t_busy:   .byte "?IRQ CHAINED: KEPT", 0
t_nobmp:  .byte "?NO BITMAP WITH XDOS64", 0
        .assert * - t < 256, error, "msg: the texts in a page"
        .include "prefs.inc"    ; (prefs_ptr)

; ===========================================================================
; The driver: DRIVER0-2

        .segment "DRV"

sc_page:
        drv_header DC_POINTER, SCK_1351, f_hook-sc_page, f_shape-sc_page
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
hk_new:   .word sc_keylog, sc_irq, sc_nmi
sc_out:   .word 0               ; (the 4th vector: IBSOUT, the bitmap's)
sc_paper: .byte 6
spr_gen:  .byte 0
        .assert sc_x = SC_X && sc_btn = SC_BTN && sc_wheel = SC_WHEEL && sc_col = SC_COL, error, "screen.inc"
        .assert sc_seen = SC_SEEN && sc_mode = SC_MODE && sc_show = SC_SHOW && sc_hot = SC_HOT, error, "screen.inc"
        .assert sc_frame = SC_FRAME && sc_out = SC_OUT && sc_paper = SC_PAPER && spr_gen = SC_GEN, error, "screen.inc"

hk_old:   .word 0, 0, 0, 0      ; the vectors as found (KEYLOG, CINV, NMINV, IBSOUT)
old_key = hk_old
old_irq = hk_old+2
old_nmi = hk_old+4
old_out = hk_old+6
hk_off:   .byte <(KEYLOG-HK_BASE), <(CINV-HK_BASE), <(NMINV-HK_BASE), <(IBSOUT-HK_BASE)
        .assert IBSOUT-HK_BASE < 255 && KEYLOG >= HK_BASE, error, "hk_off"
in_potx:  .byte 0               ; read_ports: the POT lines,
in_poty:  .byte 0
in_p1:    .byte 0               ;  port 1's lines (bits set: pressed)
m_old:    .byte 0, 0            ; the POT values last kept
md_old:   .byte 0
md_new:   .byte 0
in_p2 = md_new                  ; (not read: a place for vicetest's fake_ports)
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
        ldx #6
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
        lda sc_out+1            ; (the bitmap part: text mode again)
        beq :+
        jsr BM_TEXT
:       jsr f_hook
        jmp (BWARMV)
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

; ===========================================================================
; The bitmap part: EDITOR, $C000-$C7FF

        .segment "BMP"

BM_TEXT:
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
        lda #>BMP
        sta @b+2
        lda #0
        tay
        ldx #32
@b:     sta BMP,y
        iny
        bne @b
        inc @b+2
        dex
        bne @b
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

BMP_END = *
        .assert BMP_END <= $C800, error, "the bitmap part: past EDITOR"
