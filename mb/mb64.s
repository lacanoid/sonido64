; ===========================================================================
; Minibench (bench) - a small shell for the C64, in the style of KLING
;
; Lists the files on the current drive and runs the one chosen. A
; resident launcher in the tape buffer (launcher.inc) loads and RUNs it
; and, when the program ends, loads Minibench again. Keyboard, joystick
; (port 2, or port 1 until a mouse is seen) and 1351 mouse (port 1).
; Shares the font, the colours, text output and the port and pointer code
; with KLING (common/).
; ===========================================================================

        .include "sys.inc"
        .include "cartstub.inc" ; (the fake cartridge at $8000)
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
        .include "version.inc"
        .include "config.inc"
        .include "ultapi.inc"
        .macpack longbranch

SCREEN  = $0400
COLRAM  = $D800
SPR_DATA = $3700                ; the pointer: block $DC
.if MB_ROMFONT                  ; the ROM font (mb64): glyphs.inc's
VIC_FONT = $14                  ; screen $0400, the ROM's upper-case font
.else
CH_DOC   = $E0                  ; drawn by Minibench (FONT segment)
CH_DISK  = $E1
CH_DISCLOSE    = $E2            ; a fake folder's triangle: closed, open
CH_DISCLOSE_ON = $E3
FONT_AT = $3800                 ; (mb64.cfg: FONTRUN)
VIC_FONT = $10 | ((FONT_AT >> 10) & $0E)  ; screen $0400, the font
.endif
GLYPHS_FONT = MB_ROMFONT        ; (common/glyphs.inc)
        .include "font.inc"
PORTS_DCLICK = DCLICK           ; (config.inc)
PORTS_KEYS = 1                  ; the mouse's events through KEYD (0.76:
                                ;  each click once, docs/CONSOLE.md)
VIC_CTRL1 = $D011
VIC_RASTER = $D012
VIC_MEM = $D018
VIC_IRR = $D019
VIC_IMR = $D01A
VIC_BORDER = $D020
VIC_BG0 = $D021
U64_TURBO = $D031               ; the U64's speed: 0 1 MHz ... 15 full
CIA1_PRA = $DC00
CIA1_ICR = $DC0D
        .include "lines.inc"    ; (RS_TOP)
IRQ_LINE = RS_TOP               ; the top border: the IRQ (about 1000
                                ;  cycles, with the pointer and the sounds)
                                ;  leaves lines 256 and up free (the
                                ;  effects wait for them: from line 251 it
                                ;  ran past NTSC's last, 262, and RETURN
                                ;  hung in the grow, 2026-12-18)

KEY_RETURN = $0D
KEY_SRETURN = $8D               ; SHIFT + RETURN
KEY_SB = $C2                    ; SHIFT + B
KEY_DOWN = $11
KEY_UP  = $91
KEY_RIGHT = $1D
KEY_LEFT = $9D
KEY_HOME = $13
KEY_CLR = $93                   ; SHIFT + CLR/HOME
KEY_DEL = $14
KEY_F3  = $86
KEY_F5  = $87
KEY_CBM_Q = $AB

LIST_TOP = 2                    ; the file list: rows 2-21
LIST_ROWS = 20
BTN_ROW = 23
BTN_DC = 7                      ; the drives' strip on it (8 9 10 11, a
BTN_DW = 11                     ;  grey cell each side): its column, width
MAX_FILES = 144                 ; a 1541 directory holds 144
NAME_LEN = 26                   ; a name in the list (sd2iec, the
                                ; Ultimate's IEC drive and U give longer
                                ; ones than a 1541's 16)
DISK_LEN = 16                   ; the disk's name in the header
DNAME_LEN = DISK_LEN+6          ; it, a space, the ID

; ---------------------------------------------------------------------------

        .segment "ZEROPAGE"
scr:    .res 2                  ; screen output position (text.inc)
colp:   .res 2                  ; colour RAM at scr
ptr:    .res 2
ptr3:   .res 2

; ---------------------------------------------------------------------------
; BASIC stub: 10 SYS 2061

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIDXJGKSH #TKLREI"    ; (#E: FBLINE in EDITOR, so
                                ;  SCREEN parks while Bench runs, back for
                                ;  the programs it runs: docs/CONSOLE.md)

        .segment "CODE"

start:
        .assert start = PI_START, error, "SYS address in the BASIC stub is wrong"
        sei
        cld
        lda R6510               ; the ROMs, if PATCH64's were on: this RAM
        ora #$07                ;  is ours too (docs/PATCH64.md)
        sta R6510
        lda VIC_BORDER          ; black while Bench sets itself up (back
        sta scr                 ;  from a program's TV switched off: not
        lda VIC_BG0             ;  BASIC's colours between it and the TV
        sta scr+1               ;  switched on); kept for sys_init
        lda #0
        sta VIC_BORDER
        sta VIC_BG0
        jsr rx_keep             ; a copy in the REU, as loaded
        jsr copy_parts          ; HICODE (sh_start is there), the font:
        jsr clear_bss           ;  first, as the file may reach the BSS
        tsx                     ; quit returns to BASIC from here
        stx sp_save
        lda FA                  ; the drive Minibench came from
        cmp #8
        bcs :+
        lda #8
:       sta drive
        sta mb_drive
        lda #0
        sta back
        jsr sh_start            ; the launcher; back from a program?
        cmp #1
        bne @first
        inc back
        lda k_dev
        sta drive
        lda k_shdev
        sta mb_drive
        lda l_last
        sta sel
        lda l_top
        and #$7F
        sta top
        lda l_top               ; the view the user chose, kept
        and #$80
        sta vflip
        lda k_err
        sta last_err
        lda #$FF                ; (reported)
        sta k_err
@first:
        bit sh_new              ; KEEP's tiny preferences filled now: the
        bpl :+                  ;  boot sector's, if Minibench's drive has
        lda mb_drive            ;  run64's (common/prefs.inc)
        jsr bb_read
        bcs :+
        jsr bb_take
        bcs :+
        lsr sh_new              ; (TURBO from there: tb_start)
        jsr prefs_repeat
:       lda scr                 ; the colours as they came, for sys_init
        sta VIC_BORDER          ;  (and xd_auto, which may not come back)
        lda scr+1
        sta VIC_BG0
        jsr xd_auto             ; XDOS64 first, once (KP_NOCORE clear)
        jsr sys_init
        lda #$80                ; no SHIFT+C= font switch
        sta MODE
        lda #1
        sta BLNSW               ; no cursor
        lda #<VIC_FONT
        sta VIC_MEM
        lda #COL_FRAME
        sta VIC_BORDER
        lda #COL_INK
        sta VIC_BG0
        lda #0                  ; no KERNAL messages (SEARCHING ...)
        jsr SETMSG
        jsr ult_find            ; an Ultimate's command interface?
        .if MB_TURBO
        jsr tb_start            ; TURBO (a U64): as the user left it
        .endif
        jsr sid_off             ; every SID silent (0.74, common/sidoff.inc:
                                ;  a program may have left one sounding)
        jsr snd_init            ; xdos64's sound driver?
        jsr irq_init
        lda frame
:       cmp frame
        beq :-
        lda #0                  ; the pointer hidden until the mouse moves
        sta mouse_on            ;  (BSS: not cleared by the load)
        jsr mouse_init
        jsr mk_start            ; (mk_stop: quit_hook)
        .if MB_FX
        lda back                ; back from a program: the TV switched on
        beq :+
        jsr fx_back
:
        .endif
        jsr draw_all
        jsr hm_back             ; home, if the program took it (home.inc)
        jsr ap_load             ; the apps table (-APPS), if there is one
        jsr ps_start            ; the place kept (persist.inc), read
        lda back
        beq main_loop
        lda last_err            ; how the program ended
        cmp #$80
        beq main_loop
        cmp #$F0                ; not loaded ($F0 + the KERNAL's error)
        bcc :+
        lda #<txt_noload
        ldx #>txt_noload
        jsr msg_bad
        jmp main_loop
:       jsr msg_error

main_loop:
        lda #1                  ; the mouse's events: in the main loop
        sta mk_on               ;  (not in the menu, the feedback line)
        lda frame
@w:     cmp frame
        beq @w
        jsr mouse_get           ; (the IRQ reads the ports, moves the pointer)
        jsr msg_tick
        .if MB_PERSIST
        jsr ps_tick             ; the place kept, once it is still
        .endif
        jsr mouse_poll          ; (lost in 0.51-0.57: no pointer, clicks
        jsr joy_ghost           ;  read as port 1's joystick)
        jsr joy_key             ; the joystick: as a key
        bne @key
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq main_loop
        cmp #MK_LDOWN           ; a mouse event (ports.inc's)
        bcc :+
        cmp #MK_LAST+1
        bcs :+
        jsr mb_mev
        jmp main_loop
:
@key:   ldx #0                  ; a key: no events while it is done (a
        stx mk_on               ;  menu, SHIFT + RETURN's, reads keys)
        ldx sel                 ; a key that chooses another file: the
        stx sel_old             ; next click on it is a first one (not
        jsr do_key              ; any key: the 1351's button in port 1
        lda sel                 ; can read as one)
        cmp sel_old
        beq main_loop
        lda #0
        sta click_ok
        jmp main_loop

; ---------------------------------------------------------------------------
; Start-up and the way out

; copy_parts: HICODE to $7300 first (in the file it is after the font,
; maybe where the font goes), then the font to $3800 (the launcher:
; sh_start), from its end down: in the file it may reach past $3800
; (MAIN ends at $4D00)
copy_parts:
        lda #<__HICODE2_LOAD__  ; HICODE2 to $8030 (after KICK64's stub)
        sta ptr
        lda #>__HICODE2_LOAD__
        sta ptr+1
        lda #<__HICODE2_RUN__
        sta ptr3
        lda #>__HICODE2_RUN__
        sta ptr3+1
        ldx #>__HICODE2_SIZE__+1
        jsr cp_pages
        lda #<__HICODE_LOAD__
        sta ptr
        lda #>__HICODE_LOAD__
        sta ptr+1
        lda #<__HICODE_RUN__
        sta ptr3
        lda #>__HICODE_RUN__
        sta ptr3+1
        ldx #>__HICODE_SIZE__+1 ; (whole pages: a little more is copied)
        jsr cp_pages
        lda #<__HICODE3_LOAD__  ; HICODE3 to $4900: after the two above
        sta ptr                 ;  (their images lie under it; its own is
        lda #>__HICODE3_LOAD__  ;  above it: copied upwards)
        sta ptr+1
        lda #<__HICODE3_RUN__
        sta ptr3
        lda #>__HICODE3_RUN__
        sta ptr3+1
        ldx #>__HICODE3_SIZE__+1
        .if MB_SMALL            ; (the small build: its image may lie over it
        lda ptr+1               ;  on either side: below it, copied from the
        cmp ptr3+1              ;  end down; $4900 is a page)
        bcs :+
        jsr cp_back
        jmp :++
:       jsr cp_pages
:
        .else
        jsr cp_pages
        .endif
        jsr cs_put              ; KICK64's stub at $8000 again (KD_KICK)
        .import __HICODE_LOAD__, __HICODE_RUN__, __HICODE_SIZE__
        .import __HICODE2_LOAD__, __HICODE2_RUN__, __HICODE2_SIZE__
        .import __HICODE3_LOAD__, __HICODE3_RUN__, __HICODE3_SIZE__
        .assert __HICODE3_SIZE__ < $700, error, "HICODE3: past $4FFF (the BSS)"
        .assert MN_BUF + $100 <= __HICODE3_RUN__, error, "HICODE3: over the menu's buffer"
        .if MB_SMALL
        .assert <__HICODE3_RUN__ = 0, error, "HICODE3: not at a page (copy_parts)"
        .else
        .assert __HICODE3_LOAD__ >= __HICODE3_RUN__ || __HICODE3_LOAD__ + __HICODE3_SIZE__ <= __HICODE3_RUN__, error, "HICODE3: its image just below it (copied upwards)"
        .endif
        ; (its bytes all below $4900, none written before it is read: the
        ;  whole pages' rest, past its end, lands past its end too)
        .assert __HICODE_SIZE__ < $D00, error, "HICODE: past $7FFF (KICK64's stub at $8000)"
.if MB_ROMFONT
        rts
.else
        lda #<(__FONT_LOAD__+$700)
        sta ptr
        lda #>(__FONT_LOAD__+$700)
        sta ptr+1
        lda #<(__FONT_RUN__+$700)
        sta ptr3
        lda #>(__FONT_RUN__+$700)
        sta ptr3+1
        ldx #8
@p:     ldy #$FF
:       lda (ptr),y
        sta (ptr3),y
        dey
        cpy #$FF
        bne :-
        dec ptr+1
        dec ptr3+1
        dex
        bne @p
        rts
        .assert __FONT_SIZE__ = $800, error, "copy_parts: 8 pages"
.endif
; cp_pages: X pages from (ptr) to (ptr3)
        .if MB_SMALL
; cp_back: as cp_pages, from the last page down (each page from its end):
; for an image moved up over itself (HICODE3 in the small build)
cp_back:
        dex
        txa
        clc
        adc ptr+1
        sta ptr+1
        txa
        clc
        adc ptr3+1
        sta ptr3+1
        inx
@p:     ldy #$FF
@b:     lda (ptr),y
        sta (ptr3),y
        dey
        cpy #$FF
        bne @b
        dec ptr+1
        dec ptr3+1
        dex
        bne @p
        rts
        .endif

cp_pages:
        ldy #0
:       lda (ptr),y
        sta (ptr3),y
        iny
        bne :-
        inc ptr+1
        inc ptr3+1
        dex
        bne :-
        rts

clear_bss:
        lda #<__BSS_RUN__
        sta ptr
        lda #>__BSS_RUN__
        sta ptr+1
        ldx #>__BSS_SIZE__
        inx
        ldy #0
        tya
:       sta (ptr),y
        iny
        bne :-
        inc ptr+1
        dex
        bne :-
        ldy #4*NAMEW            ; nav_r too (HIBSS, not cleared)
:       sta nav_rb-1,y
        dey
        bne :-
        rts

; sys_init / sys_back: what Minibench changes, kept and given back
; (common/app.inc; sys_back also before a program is run)
QUIT_HOOK = 1
PREFS_SECTOR = $9F00            ; (persist.inc's PS_BUF, not used yet then;
                                ;  $9D00 up is HIBSS since 0.74)
        .pushseg                ; the tiny preferences (sys_back's colours,
        .segment "HICODE"       ;  the pointer's, the boot sector's)
        .include "prefs.inc"
        .popseg
        .include "app.inc"

; quit_hook: KICK64's stub back (cs_put); the KERNAL's vectors as found
; (TURBO's 1 MHz hooks out); the sounds: the last one heard, then quiet
quit_hook:
        jsr mk_stop             ; KEYLOG as found
        .if MB_TURBO
        jsr tb_unhook
        .endif
        jsr cs_put
        lda snd
        beq @q
        lda frame
        clc
        adc #10
:       cmp frame
        bne :-
        ldx #0
        xcall "sfx_init"
        lda #0
        sta snd
@q:     rts

; k_quit: Q, C=+Q, the close box: to BASIC (READY.)
k_quit: lda #SFX_CLOSE
        jsr snd_play
        jsr busy_on
        .if MB_PERSIST
        jsr ps_quit             ; the place: the REU, MB64.CFG
        .endif
        .if MB_FX && MB_QUIT
        jsr fx_quit             ; the TV switched off (MB_QUIT builds)
        .endif
        .if MB_TURBO
        jsr tb_quit             ; BASIC's speed: full with TURBO ON only
        .endif
        jsr sys_back
        lda #$80                ; KERNAL messages as in direct mode
        jsr SETMSG
        jsr sh_leave            ; started by another shell: to it
        ldx sp_save
        txs
        rts

irq_init:
        sei
        lda #$7F                ; CIA 1 timer IRQ off: the raster drives it
        sta CIA1_ICR
        lda CIA1_ICR
        lda #<irq
        sta CINV
        lda #>irq
        sta CINV+1
        lda #IRQ_LINE
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$7F
        sta VIC_CTRL1
        lda #1
        sta VIC_IMR
        sta VIC_IRR
        cli
        rts

; irq: once a frame: count it, then the KERNAL's IRQ (keyboard, clock)
irq:    lda #1
        sta VIC_IRR
        inc frame
        jsr mouse_frame         ; the mouse, the pointer (ports.inc)
        lda snd                 ; xdos64's sound driver: a frame
        beq @k
        lda XFN                 ; (the main program may be setting it)
        pha
        lda #uf_sfx_frame
        sta XFN
        jsr XSTUB
        pla
        sta XFN
@k:     jmp KEY

; xd_auto: at a fresh start (from BASIC, not from a shell nor back from a
; program), with KP_NOCORE clear (docs/PREFERENCES.md) and no nucleus:
; XDOS64 from Minibench's drive (its current directory, as RUN64 has
; it), run as RUN64 runs it, k_id 0: when it ends the
; launcher loads Minibench again, which starts as from BASIC, finds the
; nucleus and goes on. KT_XTRIED (KEEP_TINY) is set first and cleared by a
; start that finds the nucleus, so a missing XDOS64 (one OPEN, then on as
; before) or one that put nothing is not tried again this session
xd_auto:
        lda sh_lrun+1           ; the nucleus there (sh_start found it)
        cmp #>N_RUN
        bne :+
        lda KEEP_TINY
        and #<~KT_XTRIED
        sta KEEP_TINY
@r:     rts
:       lda KEEP_TINY
        and #KT_XTRIED          ; (tried)
        ora sh_how              ; (0: from BASIC)
        bne @r
        lda KEEP_PREFS
        and #KP_NOCORE
        bne @r
        lda KEEP_TINY
        ora #KT_XTRIED
        sta KEEP_TINY
        ldx #xd_n
        stx k_len
        stx COUNT
        lda #0
        sta BUF,x
        sta k_state             ; (no place: it starts as from BASIC)
        sta k_state+1
:       lda xd_name-1,x
        sta BUF-1,x
        dex
        bne :-
        lda mb_drive
        sta k_dev
        cli
        jsr hm_line             ; (run64 in a folder: its SYSTEM)
        jsr sh_r64              ; there? (one OPEN and a byte)
        lda sh_t
        beq :+
        sei
        rts
:       lda mb_drive            ; it comes back to Minibench, as a start
        jsr sh_self
        lda #0
        sta k_id
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jsr sh_arm
        jmp (sh_lrun)
xd_name: .byte "//:XDOS64"
xd_n = * - xd_name

; xd_here: Z set when xdos64 is loaded (its signature)
xd_here:
        lda XSIG
        cmp #'X'
        bne :+
        lda XSIG+1
        cmp #'U'
:       rts

; snd_init: snd = 1 if xdos64 is there with its sound driver (API 2)
snd_init:
        lda #0
        sta snd
        lda KEEP_PREFS          ; the system's sounds off (KP_QUIET,
        and #KP_QUIET           ;  common/prefs.inc): no driver
        bne @r
        jsr xd_here
        bne @r
        ldx #0                  ; the built-in UI table
        xcall "sfx_init"
        bcs @r
        inc snd
@r:     rts

; snd_wait: until xdos64's sound is silent (sfx_busy; at most 50 frames),
; so the disk's I/O, which stops the IRQ, does not cut it short (the user,
; 2026-12-13: "effects also let you play sound effect in its entirety
; before i/o interrupts it")
snd_wait:
        lda snd
        beq @r
        ldy #50                 ; (Y: the stub keeps it)
@w:     xcall "sfx_busy"        ; (an older xdos64: A = 0)
        beq @r
        lda frame
:       cmp frame
        beq :-
        dey
        bne @w
@r:     rts

; snd_play: A = the effect (SFX_...), if there is the driver; keeps X, Y
snd_play:
        stx snd_x
        sty snd_y
        ldx snd
        beq @r
        xcall "sfx_play"
@r:     ldx snd_x
        ldy snd_y
        rts

; rx_keep: Minibench, as it was loaded (TXTTAB-VARTAB), kept in the REU
; under its SHELL_FILE, if xdos64 has an REU: the launcher then brings it
; back from there instead of loading it (xdos64 0.04, API 3)
rx_keep:
        jsr xd_here
        bne @r
        ldx #.strlen(SHELL_FILE)
        stx rx_nlen
        dex
:       lda sh_file-__HICODE_RUN__+__HICODE_LOAD__,x ; (HICODE not yet
        sta rx_name,x           ;  copied: its name where it was loaded;
        dex                     ;  before 0.67 a stray name, so Bench
        bpl :-                  ;  never came back from the REU)
        ldx #1
:       lda TXTTAB,x
        sta rx_start,x
        lda VARTAB,x
        sta rx_end,x
        dex
        bpl :-
        xcall "rx_put"
@r:     rts

; xc_stamp: the directory just read (d_sum, of every byte of the listing)
; told to xdos64's program cache: when the drive's last one was another,
; the programs it kept from that drive are dropped (another disk, a file
; saved or scratched, another directory: docs/XDOS.md, Who uses the REU)
xc_stamp:
        jsr xd_here
        bne @r
        lda d_sum
        sta rx_start
        lda d_sum+1
        sta rx_start+1
        lda drive
        xcall "xc_stamp"        ; (an older xdos64: carry set, nothing)
@r:     rts

.if MB_FX
; The effects (xdos64's part FX, docs/XDOS.md, Effects): run in FX_BUF,
; lent for it (free in every build: after HIBSS, before persist.inc's
; buffers), with the IRQ on (the busy pointer, the sounds). Nothing when
; the preference is off (KD_NOFX), or without xdos64 0.16 and an REU.
FX_BUF = $4000                  ; (after the font: the file's images there
                                ;  were copied at start; was $9400)
; fx_back: Bench back from a program: the TV switched on, to Bench's paper
fx_back:
        lda #0                  ; (the border Bench's already)
        sta fx_bd
        ldx #FXE_TV
        lda #COL_PAPER
        jmp fx_go
  .if MB_QUIT
; fx_quit: Bench quitting: the TV switched off (xdos64's fx_quit: its
; sound, the IRQ off after it: on again, quit_hook counts frames)
fx_quit:
        jsr xd_here
        bne @r
        xfq FX_BUF
        cli
@r:     rts
  .endif
; fx_open: before a program runs: the grow from the chosen file's row to
; the whole screen, in the colour BASIC's screen will have (sys_back)
fx_open:
        lda sel
        sec
        sbc top
        cmp #LIST_ROWS
        bcc :+
        lda #LIST_ROWS/2
:       adc #LIST_TOP           ; (carry clear)
        sta fxp_row
        lda #FX_COL
        sta fxp_col
        lda qu_vic+4            ; BASIC's border, or KEEP's: set when the
        jsr prefs_ok            ;  grow ends, before the load (the user,
        bcc :+                  ;  2026-12-13: "border should be set to the
        lda KEEP_COLS           ;  right final color immediately when the
        lsr a                   ;  transition ends")
        lsr a
        lsr a
        lsr a
:       and #$0F
        ora #FXP_BEND
        sta fx_bd
        lda qu_vic+5            ; BASIC's background, or KEEP's
        jsr prefs_ok
        bcc :+
        lda KEEP_COLS
:       and #$0F
        ldx #FXE_ZOOM
fx_go:  sta fxp_paper
        stx fxp_eff
        jsr prefs_ok            ; the preference (when KEEP has them): off?
        bcc :+
        lda KEEP_DRIVE
        and #KD_NOFX
        bne @r
:       jsr xd_here
        bne @r
        ldx #4                  ; dur, border, the colours; dir 0 (open)
:       lda fx_par,x
        sta fxp_dur,x
        dex
        bpl :-
        sta fxp_dir
        lda fx_bd
        sta fxp_bord
        xfx FX_BUF
@r:     rts
FX_COL = 6                      ; the name's first cell
.if THEME_IS_DARK
fx_par: .byte 0, 0, COL_SEL, COL_PAPER, COL_INK
.else
fx_par: .byte 0, 0, COL_SEL, COL_INK, COL_PAPER
.endif
        .assert fxp_bord = fxp_dur+1 && fxp_bright = fxp_dur+4, error, "fxp_dur ... fxp_bright: their order"
        .assert FX_BUF >= $4000 && FX_BUF + FX_PAGES*256 <= MN_RAM, error, "FX_BUF: not free"
.endif

; msg_bad: a message that something went wrong, with the ERROR sound
msg_bad:
        pha
        lda #SFX_ERROR
        jsr snd_play
        pla
        jmp msg

; ---------------------------------------------------------------------------
; Running a program

; k_run: RETURN, R, fire, a double click: run the chosen file
k_run:  lda nfiles
        bne :+
        rts
:
        ldx sel                 ; a fake folder: its files
        lda f_flag,x
        cmp #FD_FLAG
        bne :+
        jmp fd_open
:       jsr is_image            ; a disk image (NAME.D64 ...): gone into
        bcc :+                  ;  with CD, on an Ultimate's IEC drive too
        lda #SFX_OPEN           ;  (B mounts it: boot.inc)
        jsr snd_play
        jmp k_cdimg
:       ldx sel
        lda f_type,x
        cmp #'D'                ; DIR: into it
        bne :+
        lda f_type1,x
        cmp #'I'
        bne :+
        lda #SFX_OPEN
        jsr snd_play
        jmp k_cd
:       lda sel                 ; the apps table: the program that
        jsr doc_ext             ;  claims the name's extension
        bcc :+
        jmp k_apprun
:       jsr is_mid              ; (built in) a MIDI file, of any type (the
        bcc :+                  ;  Ultimate's menu copies files as PRG):
        lda #<txt_mid           ;  played by MIDIPLAY
        ldx #>txt_mid
        jmp k_open
:       ldx sel
        lda f_type,x
        cmp #'P'                ; PRG: run; SEQ, USR: edited
        beq @prg
        cmp #'S'
        beq @ed
        cmp #'U'
        beq @ed
        lda #<txt_noprg
        ldx #>txt_noprg
        jmp msg_bad
@ed:    jsr is_sn64             ; (built in) a .SN64 table: KLING.R64
        bcs @son
        ldx sel                 ; the table: the program that claims the
        lda f_type,x            ;  type (an extension outranks it)
        jsr doc_type
        jcs k_apprun
        .if MB_EDIT
        jmp k_edit              ; (built in) the editor
        .else
        lda #<txt_noprg
        ldx #>txt_noprg
        jmp msg_bad
        .endif
@son:   lda #<txt_son
        ldx #>txt_son
        jmp k_open
@prg:   lda sel                 ; NAME.APP: the program it is about
        ldx #<ext_app
        ldy #>ext_app
        jsr file_ends
        jcs k_appf
; run_prg: the chosen file run, as a program
run_prg:
        lda sel
        jsr name_addr
        ldx sel
        lda f_len,x
        sta k_len
        lda drive
; run_len: the program ptr3 names (k_len characters) run from drive A,
; with no arguments; it comes back to Minibench
run_len:
        sta k_dev
        lda #SFX_ACTIVATE
        jsr snd_play
        jsr busy_on             ; until sys_back (the pointer off)
        jsr keep_place
        lda mb_drive            ; the program comes back to Minibench
        jsr sh_self
        ldy k_len               ; the command line: the name alone
        sty COUNT               ; (docs/SHELL.md); no arguments: COUNT
        lda #0                  ;  at the $00
        sta BUF,y
        .if MB_LETTERS
        sta pi_ok               ; (its letters not looked at yet)
        .endif
        dey
        bmi run_go
:       lda (ptr3),y
        sta BUF,y
        dey
        bpl :-
        .if MB_BOOT
        jsr pi_get              ; its letters: `!B` booted (mb/boot.inc)
        bit pi_b
        bpl run_go
        jmp boot_go
        .endif
run_go: jsr busy_on
        .if MB_TURBO
        jsr tb_run              ; the speed for it (TURBO AUTO: its H)
        .endif
        jsr sys_back            ; the screen as BASIC knows it
        ldx #0                  ; "LOADING NAME"
:       lda txt_loading,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       ldy #0
:       cpy k_len
        beq :+
        lda BUF,y
        jsr CHROUT
        iny
        bne :-
:       lda #KEY_RETURN
        jsr CHROUT
        ldx #$FA                ; a fresh stack for BASIC
        txs
        jmp sh_run

; k_edit: E (and RETURN on a SEQ or USR file): the file opened in the
; editor: TXED64 from Minibench's own drive (its root on sd2iec and CMD
; drives), the command line TXED64 "NAME",T and /Dn when the file is on
; another drive (docs/EDITOR.md, With Minibench)
        .if MB_EDIT
k_edit: lda #<txt_txed
        ldx #>txt_txed
        .endif
; k_open: the chosen file opened in the program A/X names (//:NAME, 0),
; on Minibench's drive
k_open: sta ptr3
        stx ptr3+1
        ldy #0
        sty op_opt
        lda mb_drive
        sta op_drv
; k_open_d: the same, the program ptr3 names on drive op_drv
k_open_d:
        lda #SFX_OPEN
        jsr snd_play
        lda nfiles
        bne :+
        rts
:
        ldx sel
        lda f_type,x
        cmp #'P'
        beq :+
        cmp #'S'
        beq :+
        cmp #'U'
        beq :+
@no:    lda #<txt_noedit
        ldx #>txt_noedit
        jmp msg_bad
:       sta ii                  ; (the type's letter)
        stx op_sel
        jsr big_ask             ; a big text: asked first
        bcc :+
        rts
:
op_go:                          ; (op_sel: before 0.61 keep_place
        jsr op_line             ;  moved sel out of a fake folder)
        lda #' '
        sta BUF,y
        iny
        lda #'"'
        sta BUF,y
        iny
        sty ii+1
        lda op_sel              ; the document's name (0.58 had sel here:
        jsr name_addr           ;  from a fake folder another file's,
        ldx op_sel              ;  or none)
        lda f_len,x
        tax
        ldy #0
:       dex
        bmi :+
        lda (ptr3),y
        sty pc_y
        ldy ii+1
        sta BUF,y
        inc ii+1
        ldy pc_y
        iny
        bne :-
:       ldy ii+1
        lda #'"'
        sta BUF,y
        iny
        lda ii                  ; (0: MOUNT's, no type)
        beq op_dn
        lda #','
        sta BUF,y
        iny
        lda ii
        sta BUF,y
        iny
        lda drive               ; another drive: /Dn
        cmp op_drv
        beq op_end
op_dn:  jsr op_dn1
        jmp op_end
; op_dn1: " /Dn", the drive shown
op_dn1: lda #'D'
        jsr put_sw
        lda drive
        jsr dec_split
        pha
        cpx #'0'
        beq :+
        txa
        sta BUF,y
        iny
:       pla
        sta BUF,y
        iny
        rts
op_end: lda op_opt              ; the kind's run switch (.FOR/R): " /R"
        beq :+
        jsr put_sw
:       lda #0
        sta BUF,y
        jsr busy_on
        lda k_dev               ; the program's place before its name: C:,
        jsr hm_line             ;  ACC: ... or home (common/home.inc)
        jmp run_go
        .if MB_BOOT
        .pushseg
        .segment "HICODE3"
; k_mnt: MOUNT A, MOUNT B (A: the letter) of the file menu: the command
; MOUNT "NAME" /Dn /A on the chosen disk image
k_mnt:  sta op_opt
        lda #SFX_OPEN
        jsr snd_play
        lda #<txt_mnt
        sta ptr3
        lda #>txt_mnt
        sta ptr3+1
        lda mb_drive
        sta op_drv
        lda sel
        sta op_sel
        lda #0
        sta ii
        jmp op_go
        .popseg
        .endif
; op_line: the place kept; the command line begun: the program ptr3 names,
; from drive op_drv (Y its length)
op_line:
        jsr keep_place
        lda op_drv
        sta k_dev
        jsr sh_self
        ldy #0
:       lda (ptr3),y
        beq :+
        sta BUF,y
        iny
        bne :-
:       sty k_len
        sty COUNT
        rts
; put_sw: " /" and the switch's letter A at BUF + Y (Y after it)
put_sw: pha
        lda #' '
        sta BUF,y
        iny
        lda #'/'
        sta BUF,y
        iny
        pla
        sta BUF,y
        iny
        rts

        .if MB_EDIT
        .pushseg
        .segment "HICODE3"
; k_cli: C: CLI from Minibench's own drive, on the drive shown (/Dn); CLI's
; X, or its end, comes back here
k_cli:  lda #0
        jsr sh_line
        jsr op_dn1
; the folder shown after it, " //RUN64/C/": CLI's CD - can come back to it
; (docs/CLI.md); too long: left out
        sty cli_y
        lda #' '
        sta BUF,y
        lda #'/'
        sta BUF+1,y
        sta BUF+2,y
        iny
        iny
        iny
        lda #0
        sta ps_i
@l:     lda ps_i
        ldx drive
        cmp nav_d,x
        bcs @e
        cmp #NLEV
        bcs @no
        inc ps_i
        sty ii
        jsr nav_at              ; ptr3: its name
        ldx ii
        ldy #0
:       lda (ptr3),y
        beq :+
        sta BUF,x
        inx
        iny
        cpy #NAMEW
        bcc :-
:       lda #'/'
        sta BUF,x
        inx
        txa
        tay
        cpy #88-HM_MAX-7-NAMEW  ; (the line, CLI's own path to go into it)
        bcc @l
@no:    ldy cli_y
@e:     jmp op_end
cli_y:  .byte 0
; k_desk: D: DESK, as C; its end comes back here
k_desk: lda #txt_desk-txt_cli
        jsr sh_line
        jmp op_end
; sh_line: the shell at txt_cli + A, from Bench's own drive: its line begun
sh_line: pha
        lda #SFX_OPEN
        jsr snd_play
        pla
        clc
        adc #<txt_cli
        sta ptr3
        lda #0
        sta op_opt
        adc #>txt_cli
        sta ptr3+1
        lda mb_drive
        sta op_drv
        jmp op_line
txt_cli: .byte "//:CLI", 0
txt_desk: .byte "//:DESK.R64", 0
        .popseg
        .endif

; big_ask: file op_sel about to be opened by the program ptr3 names: when
; that keeps the text in memory (TXED64, READ) and the file may not fit,
; it is asked, NO lit (docs/MINIBENCH.md, Big files). Carry set: no.
; TXED64 has 27.6 KB, each line 4 bytes more there than on the disk; READ
; 26.25 KB: BIG_BLKS (24 KB) fits both
BIG_BLKS = 96                   ; more blocks than this: asked
big_ask:
        lda ptr3
        sta ptr
        lda ptr3+1
        sta ptr+1
        jsr spec_key            ; (Y: the program's name, past its path)
        sty de_y
        ldx #0
@c:     lda big_nm,x            ; one of big_nm?
        beq @ed
        cmp (ptr),y
        bne @nx
        inx
        iny
        bne @c
@nx:    lda big_nm,x            ; the next one
        inx
        tay
        bne @nx
        ldy de_y
        lda big_nm,x
        bne @c
@ok:    clc
        rts
@ed:    ldx op_sel
        lda f_blk_lo,x
        sta num
        ldy f_blk_hi,x
        sty num+1
        bne @ask
        cmp #BIG_BLKS+1
        bcc @ok
@ask:   lda #0                  ; (after a double click: no mouse events
        sta mk_on               ;  as keys in the menu)
        sta NDX
        sta msg_t
        lda #SFX_ALERT
        jsr snd_play
        jsr msg_row
        ldx #4
        jsr print_u16w
        lda #<txt_big
        ldx #>txt_big
        jsr print_txt
        lda #COL_PAPER
        sta pcolor
        jsr mn_at               ; NO, YES under the file's row
        lda #<big_mn
        ldx #>big_mn
        ldy #0
        jsr popup
        bcc @it
        ldx pu_why              ; a key: Y yes, any other no
        cpx #PU_KEY
        bne @no
        cmp #'Y'
        beq @ok
@no:    jsr msg_clear
        sec
        rts
@it:    tax                     ; (0 NO, 1 YES)
        bne @ok
        beq @no

; k_app: the chosen file opened in app A of the table (docs/RESOURCES.md);
; k_apprun: the same, with the run switch of the kind found (de_i)
k_apprun:                       ; (X: de_i, from doc_ext or doc_type)
        ldy doc_opt,x
        .byte $2C               ; (BIT abs: the LDY #0 skipped)
k_app:  ldy #0
        sty op_opt
        tax
        lda apt_drv,x
        sta op_drv
        txa
        jsr app_addr
        lda ptr
        sta ptr3
        lda ptr+1
        sta ptr3+1
        jmp k_open_d

; dec_split: A (0-99) -> X its tens' digit ('0' for none), A its units'
dec_split:
        ldx #'0'-1
:       inx
        sec
        sbc #10
        bcs :-
        adc #10+'0'
        rts

; is_mid: carry set when the chosen file's name ends in .MID
; (letters in any case: file_ends)
is_mid: lda sel
; is_mid_a: the same for file A
is_mid_a:
        ldx #<ext_mid
        ldy #>ext_mid
        jmp file_ends

; is_sn64: carry set when the chosen file's name ends in .SN64 or .SON64
is_sn64:
        lda sel
; is_sn64_a: the same for file A
is_sn64_a:
        ldx #<ext_sn64
        ldy #>ext_sn64
        jsr file_ends
        bcs :+
        lda de_f                ; (file_ends keeps the file there)
        ldx #<ext_son64
        ldy #>ext_son64
        jmp file_ends
:       rts

; file_ends: A = a file, X/Y = an extension (".MID", 0): carry set when
; the file's name ends in it
file_ends:
        stx ptr
        sty ptr+1
        sta de_f
        jsr name_addr
        ldx de_f
        lda f_len,x
        sta de_l
; name_ends: carry set when the name at ptr3 (de_l characters) ends in
; the text at ptr (to its 0), its letters in any case: an Ultimate's menu
; and PC tools give names in other PETSCII cases ($6D or $CD for M)
name_ends:
        ldy #0                  ; its length
:       lda (ptr),y
        beq :+
        iny
        bne :-
:       sty de_n
        lda de_l
        sec
        sbc de_n
        bcc @no
        sta de_o
        ldy #0
@c:     cpy de_n
        beq @yes
        sty de_y
        lda (ptr),y
        jsr fold
        sta ne_t
        tya
        clc
        adc de_o
        tay
        lda (ptr3),y
        jsr fold
        cmp ne_t
        bne @no
        ldy de_y
        iny
        bne @c
@yes:   sec
        rts
@no:    clc
        rts

; fold: A = a character, a letter in any PETSCII case ($4D, $6D, $CD) as
; one ($4D); below $40 (digits, ".") as it is
fold:   cmp #$40
        bcc :+
        and #$5F
:       rts

; ---------------------------------------------------------------------------
; Directories (sd2iec, CMD HD / FD / RAMLink): "CD:NAME" goes into a
; directory or a disk image, "CD" + left arrow back up

; is_image: carry set when the chosen file is a disk image: by its name
; (img_ext: .D64 .D71 .D81 .DNP .G64 .G71), whatever its type and size;
; or by its size when the name is cut (the Ultimate's IEC drive cuts long
; names to 16 characters since firmware 3.15, the extension with them): a
; name of 16 characters or more without an extension, as many
; blocks as an image has (im_sz)
is_image:
        lda sel
; is_img: the same for file A
is_img: sta ii
        jsr name_addr
        ldx ii
        lda f_len,x
        sec
        sbc #4
        bcc @no
        tay
        lda (ptr3),y            ; (an extension of three at all?)
        cmp #'.'
        bne @cut
        lda #0
        sta ii+1
@e:     lda ii+1                ; the next of img_ext
        clc
        adc #<img_ext
        tax
        lda #>img_ext
        adc #0
        tay
        lda ii
        jsr file_ends
        bcs @r
        lda ii+1
        clc
        adc #5
        sta ii+1
        cmp #IMG_N
        bcc @e
@no:    clc
@r:     rts
@cut:   cpy #16-4               ; a cut name
        bcc @no
        ldy #IM_N-3
@s:     lda f_blk_lo,x
        sec
        sbc im_sz,y
        sta ii+1
        lda f_blk_hi,x
        sbc im_sz+1,y
        bne :+
        lda ii+1
        cmp im_sz+2,y
        bcc @yes
:       dey
        dey
        dey
        bpl @s
        bmi @no
@yes:   sec
        rts
; the images' sizes in blocks, of 254 bytes or 256: the least, how many
; more (with or without the error bytes)
im_sz:  .word 683               ; .D64, 35 tracks: 683-692
        .byte 10
        .word 768               ;  40 tracks: 768-778
        .byte 11
        .word 1303              ; .G64: 1303-1314
        .byte 12
        .word 1366              ; .D71: 1366-1383
        .byte 18
        .word 3200              ; .D81: 3200-3238
        .byte 39
IM_N = * - im_sz

; file_icon: A = file: A = its icon (a folder, a program, a disk image,
; a document)
file_icon:
        tax
        txa                     ; a disk image by its extension, of any
        jsr is_img              ;  type (an Ultimate's IEC drive lists
        lda #CH_DISK            ;  them as PRG, SEQ ..., sd2iec as DIR):
        bcs @r
        ldx ii
        lda f_type,x
        cmp #'D'
        bne @prg
        lda f_type1,x
        cmp #'I'
        bne @doc
        lda #CH_FOLDER
@r:     rts
@prg:   cmp #'P'
        bne @cbm
        lda ii                  ; a document a program claims (the apps
        jsr doc_ext             ;  table, by its extension), or a MIDI
        bcs @d                  ;  file copied as a PRG
        lda ii
        jsr is_mid_a
        lda #CH_PROG
        bcc :+
@d:     lda #CH_DOC
:       rts
@cbm:   cmp #'C'                ; CBM: a partition (1581, CMD)
        bne @doc
        lda #CH_DISK
        rts
@doc:   lda #CH_DOC
        rts

; k_image: a disk image to be booted (boot.inc). On an Ultimate (command
; interface) whose software IEC drive this is: mounted on drive 8 (the
; emulated 1541), then drive 8 is shown. Elsewhere (sd2iec): gone into.
k_image:
        jsr img_iec
        beq im_mnt
; k_cdimg: into the chosen disk image with CD, as RETURN does
k_cdimg:
        jsr k_cd                ; refused (a 1541: 31; a drive with
        lda d_ok                ;  folders only: 62, 71): said plainly
        bne :++
        lda d_buf
        cmp #'3'
        beq :+
        cmp #'6'
        beq :+
        cmp #'7'
        bne :++
        lda d_buf+1
        cmp #'1'
        bne :++
:       lda #<txt_noimg
        ldx #>txt_noimg
        jmp msg_bad
:       rts
im_mnt: lda sel                 ; its name, for the library (ult.inc:
        jsr name_addr           ; ult_fatmnt: the path, the folder, the
        ldx sel                 ; mount)
        ldy f_len,x
        sty ult_nlen
        dey
:       lda (ptr3),y
        sta ult_name,y
        dey
        bpl :-
        ucall "fatmnt"
        bcs @fail
@ok:    lda drive               ; mounted: PARENT comes back here
        sta mount_from
        jmp mounted
@fail:
        lda ult_step            ; '0': no drive is on
        cmp #'0'
        bne :+
        jmp no_udrv
:       jsr msg_row             ; "COULD NOT MOUNT" and the status text
        lda #<txt_nomount       ; when it is one; the step first: 1 the
        ldx #>txt_nomount       ; image's path, 2 its directory, 3 the
        jsr print_txt           ; mount
        lda ult_step
        jsr ascii_to_font
        jsr put_char
        lda #' '
        jsr ascii_to_font
        jsr put_char
        lda uci_st              ; (step 1's $01, firmware before 3.15
        cmp #'0'
        bcc @end                ;  without GET_FATNAME: no text)
        ldx #0
:       lda uci_st,x
        jsr ascii_to_font
        jsr put_char
        inx
        cpx uci_sn
        bcc :-
@end:   jmp msg_end

; img_iec: Z set when the drive shown is an Ultimate's software IEC drive
img_iec:
        lda mk
        beq :+
        lda UCI_IEC_ID          ; its number
        cmp drive
        rts
:       lda #1
        rts

; mounted: an image is on drive ult_drv: half a second for the drive, then
; that drive is shown
mounted:
        ldx #25
:       lda frame
:       cmp frame
        beq :-
        dex
        bne :--
        ldx ult_drv
        cpx #NDRV
        bcs :+
        lda #0                  ; another disk: from its top
        sta d_sel,x
        sta d_top,x
        sta nav_d,x
:       jmp set_drive

; no_udrv: the Ultimate's drives are off
no_udrv:
        lda #<txt_nodrv
        ldx #>txt_nodrv
        jmp msg_bad

; k_cd: into the chosen directory or disk image
k_cd:   jsr pt_cdk              ; ('C'; a partition row: CP, parts.inc)
        sta cmdbuf
        lda #'D'
        sta cmdbuf+1
        lda #':'
        sta cmdbuf+2
        lda sel
        jsr name_addr
        ldx sel
        ldy f_len,x
        sty cs_len
        dey
        bmi @send
:       lda (ptr3),y
        sta cmdbuf+3,y
        dey
        bpl :-
@send:  lda cs_len
        sta nav_len             ; (the navigation bar: the name, kept)
        ldx #1
        stx nav_dir
        clc
        adc #3
        bne cd_send

; k_parent: P, DEL, the left arrow key, the PARENT button: back up
k_parent:
        lda #SFX_BACK
        jsr snd_play
        lda fd_ff               ; in a fake folder: back to the list,
        beq :+                  ;  the folder chosen
        jmp fd_upv              ;  (from the list kept; persist.inc)
:       lda mount_from          ; on the drive an image was mounted on:
        beq @cd                 ; back to the drive it came from
        ldx drive
        cpx ult_drv
        bne @cd
        tax
        lda #0
        sta mount_from
        jmp set_drive
@cd:
        lda #'C'
        sta cmdbuf
        lda #'D'
        sta cmdbuf+1
        lda #$5F                ; the left arrow (CMD: "CD_")
        sta cmdbuf+2
        ldx drive               ; at the top: nothing above it (no back
        lda nav_d,x             ;  button either: nav_w0), but a
        bne :+                  ;  partition's list (parts.inc)
        jmp pt_up
:       lda #$FF                ; (the navigation bar: a level up)
        sta nav_dir
        lda #3
cd_send:
        pha                     ; (the length: busy_on changes A, so since
        jsr busy_on             ;  0.59 the command went out as long as
        pla                     ;  the pointer's Y: FEEDBACK-0.73-015's 71;
        ldx #<cmdbuf            ;  off: read_dir's rd_done, or below)
        ldy #>cmdbuf
        jsr cd_cmd              ; the drive's answer (up: parts.inc)
        ldy nav_dir
        lda #0
        sta nav_dir
        ldx d_ok
        bne :+
        jmp busy_off            ; (an error: the list stays, the file
:       sta top                 ;  chosen too: 0.82)
        ldx drive               ; the levels gone down: a name and the
        tya                     ;  line chosen there, kept per drive
        beq @z
        bmi @out
        lda nav_d,x             ; in: the name, and the line it was on
        bne :+
        jsr nav_root
        lda #0
:       inc nav_d,x
        cmp #NLEV
        bcs @z
        jsr nav_at
        lda sel
        sta nav_s,y
        ldy #0
:       cpy nav_len
        bcs @end
        cpy #NAMEW
        bcs @z
        lda cmdbuf+3,y
        sta (ptr3),y
        iny
        bne :-
@end:   lda #0
        sta (ptr3),y
@z:     lda #0
        sta sel
        jmp rd_new
@out:   lda nav_d,x             ; out: that line again
        beq @z
        dec nav_d,x
        sec
        sbc #1
        cmp #NLEV
        bcs @z
        jsr nav_at
        lda nav_s,y
        sta sel
        jmp rd_new

; nav_root: the disk's name, as the top's, for the back button below it
; (VICE's host-folder drive names each folder: the name seen there); X =
; the drive, kept
nav_root:
        stx nav_y
        txa
        asl a
        asl a
        asl a
        asl a
        tay
        ldx #0
:       lda dname,x
        sta nav_r,y
        iny
        inx
        cpx #NAMEW
        bcc :-
        ldx nav_y
        rts

; nav_at: A = a level, X = the drive: Y = its place in nav_s, ptr3 = its
; name in nav_n; keeps X
nav_at: sta nav_t
        txa
        asl a
        asl a
        asl a
        ora nav_t
        tay
        sta ptr3
        lda #0
        sta ptr3+1
        asl ptr3
        rol ptr3+1
        asl ptr3
        rol ptr3+1
        asl ptr3
        rol ptr3+1
        asl ptr3
        rol ptr3+1
        lda ptr3
        clc
        adc #<nav_n
        sta ptr3
        lda ptr3+1
        adc #>nav_n
        sta ptr3+1
        rts
        .assert NLEV = 8 && NAMEW = 16, error, "nav_at: 8 levels, 16 characters"

; nav_name: A = a level, X = the drive: ptr3 = its name ("..." past NLEV)
nav_name:
        cmp #NLEV
        bcc nav_at
        lda #<txt_dots
        sta ptr3
        lda #>txt_dots
        sta ptr3+1
        rts

; Home: run64 in a folder of a big drive (docs/INSTALL.md); in HICODE,
; which starts a page lower for it (0.82)
        .pushseg
        .segment "HICODE"
HM_LINE  = 1
HM_FIND  = 1                    ; (0.86: C:, ACC:, APP: too)
HM_NAMES = 1
HM_DEV   = mb_drive
HM_NAMECODE = 1
HM_FINDHI3 = 1
fd_xd    = xd_here
fd_buf   = MN_RAM               ; (the menu's cells: it is closed then)
fd_exp   = MN_RAM+89
fd_len   = MN_RAM+$F0
fd_nm    = MN_RAM+$F1
fd_i     = MN_RAM+$F2
FD_LDEV  = MN_RAM+$F3
        .include "home.inc"

; hm_nav: at a start without a place kept, on home's drive: down to home
; from the root, its folders the navigation bar's levels
hm_nav: lda drive
        cmp mb_drive
        bne @r
        jsr hm_ok
        bcs @r
        ldx drive
        jsr nav_at0             ; (the top's name, not read: "/")
        lda #0
        sta nav_d,x
        sta nav_y
@l:     ldx drive
        lda nav_d,x
        inc nav_d,x
        jsr nav_at
        ldx nav_y
        ldy #0
@c:     lda HM_PATH,x
        inx
        cmp #'/'
        beq @e
        sta (ptr3),y
        iny
        bne @c
@e:     lda #0
        sta (ptr3),y
        stx nav_y
        cpx HM_LEN
        bcc @l
        jsr ps_cd
        bcc @r
        ldx drive               ; (gone: the root)
        lda #0
        sta nav_d,x
@r:     rts
nav_at0: txa
        asl a
        asl a
        asl a
        asl a
        tay
        lda #'/'
        sta nav_r,y
        rts

        .if MB_PERSIST
; hm_keep: HOME with the place in the REU (ps_rput); hm_back: HOME from
; there when the program Minibench is back from took it with the tape
; buffer (a start that is not back: RUN64's say)
hm_keep:
        ldx #HM_N-1
:       lda HM_MARK,x
        sta PS_BUF+PB_HOME,x
        dex
        bpl :-
hm_r1:  rts
hm_back:
        lda back
        beq hm_r1
        lda HM_MARK
        cmp #HM_SET
        beq hm_r1
        jsr xd_here
        bne hm_r1
        jsr ps_rxn
        xcall "rx_get"
        bcs hm_r1
        jsr ps_ok
        bcs hm_r1
        lda PS_BUF+PB_HOME
        cmp #HM_SET
        bne hm_r1
        ldx #HM_N-1
:       lda PS_BUF+PB_HOME,x
        sta HM_MARK,x
        dex
        bpl :-
        rts
        .else
hm_back = nav_rts
nav_rts: rts
        .endif
        .popseg

; The file API (docs/FILEAPI.md, step 3): the directory's lines through
; f_dir, xdos64's library or the stub, made records by fdir.inc
FS_FNLEN = FNLEN
FS_DIR  = 1
        .include "fstub.inc"
FC_NONE = fs_call
FC_DIR  = 1
        .include "fcall.inc"
FDR_NMAX = NAME_LEN             ; (sd2iec's long names)
FDR_LMAX = 79
FDR_BSS = 1
FDR_NOTYPE = 1
        .include "fdir.inc"

; ---------------------------------------------------------------------------
; The directory

; read_dir: the directory of drive into the file list
read_dir:
        lda #0
        sta d_sum               ; (the listing's stamp: getb)
        sta d_sum+1
        sta nfiles
        sta free
        sta free+1
        sta fd_cnt
        sta fd_nch
        ldx #MAX_FILES          ; (no file shown in an open folder)
:       sta f_ind-1,x
        dex
        bne :-
        lda #<txt_reading
        ldx #>txt_reading
        jsr msg
        jsr busy_on             ; the busy pointer (rd_done: off)
        ldx #DNAME_LEN-1        ; no disk name yet
        lda #' '
:       sta dname,x
        dex
        bpl :-
        ldx drive               ; the top, the first time this session:
        lda nav_d,x             ;  the drive's root really (CD//: a drive
        ora nav_rt,x            ;  left in a directory before, by a
        bne :+                  ;  program, shows what the header says;
        jsr ps_root             ;  persist.inc)
:       jsr CLALL
        jsr fc_find             ; (0.81) the file API: xdos64's files
        lda drive               ;  library (the bus at 1 MHz in its calls
        sta fdr_fcb+FC_DEV      ;  only), else the stub (fcall.inc)
        jsr pt_dname            ; "$", or "$=P" (parts.inc)
        jsr fdr_open            ; (common/fdir.inc: a record a line)
        bcc @line
        cmp #FE_EOF             ; OPEN's own error (5: not present):
        bcc rd_nodev            ;  NO DRIVE, as before; the bus's: the
        bcs @close              ;  drive's answer
@line:  jsr fdr_next
        bcs @close
        jsr d_stamp
        jsr parse_line
        jmp @line
@close: jsr fdr_close
        jsr pt_after            ; its answer; partitions, names alike
        jsr xc_stamp            ; xdos64's program cache: this directory
        jsr fd_save             ; the whole list kept (fd_ff's view of it)
rd_filt:
        jsr fd_filter           ; the fake folder's files (or the top's)
        jmp rd_done
rd_nodev: jsr CLRCHN
        jsr no_drive
        jsr fd_save
; rd_done: the list read: its view (the short list; when the whole one
; fits on a screen, only `-` and .CFG files hidden; the whole list when
; the user chose it: vflip), then shown
rd_done:
        jsr busy_off
        lda #COL_FRAME          ; (the border after ACTIVITY)
        sta VIC_BORDER
        lda nfiles
        sta nall
        lda #0
        sta vshort
        bit vflip               ; the whole list, chosen
        bmi :+
        lda #$FF                ; (no selection to follow)
        sta v_sel
        jsr v_dflt
:       lda sel                 ; the selection within the list
        cmp nfiles
        bcc :+
        lda #0
        sta sel
        sta top
:       jsr fix_top
        jsr draw_header
        jsr draw_list
        lda d_ok
        beq :+
        jsr msg_clear
:       rts

; rd_view: the list again from the one kept (fd_save), not read: into a
; fake folder and out, the whole list after the short one (0.59; the
; user: "you may not need to reread directory"). Read again only when the
; directory may have changed: another drive or directory, a start
; (after a program)
rd_view:
        jsr fd_load
        lda fd_cnt
        bne rd_filt
        beq rd_done             ; (no separators: the same files, their
                                ;  apps read)

; rd_new: another directory: read, in the view that fits it
rd_new: lda #0
        sta vflip
        sta fd_ff
        jmp read_dir

; ---------------------------------------------------------------------------
; The short list (docs/MINIBENCH.md, The short list): the first file, the
; apps (NAME.R64), the documents an app opens (an extension in the apps
; table, .MID, .SN64, .SON64), directories and disk images; plain
; programs, the rest hidden. Made from the list read, in place (the full
; one is read again when asked for)

; k_view: A, the other view: the short list made in place, or the whole
; directory read again
k_view: lda nall
        beq @r
        lda #SFX_SELECT
        jsr snd_play
        lda vflip
        eor #$80
        sta vflip
        lda #0
        ldx vshort
        beq @short
        sta sel                 ; the whole list: the one kept again
        sta top
        jmp rd_view
@short: sta top
        sta v_seln
        lda sel                 ; the chosen file, kept if it is shown
        sta v_sel
        jsr v_dflt
        lda v_seln
        sta sel
        jsr fix_top
        jsr draw_list
        jmp draw_status
@r:     rts

; v_dflt: the view not chosen: the short list, or, when the whole list
; fits on a screen (v_lite), the whole list without `-` files (-APPS) and
; .CFG files (0.63; the user: "-APPS was first shown, then I clicked on it
; and it magically disappeared": a list that fits was shown whole)
v_dflt: lda #0
        sta v_lite
        lda nfiles              ; (the files shown in open folders not
        sec                     ;  counted: the level's own size decides,
        sbc fd_nch              ;  0.64)
        sta tmp_t
        lda #LIST_ROWS
        cmp tmp_t               ; (carry set: it fits)
        rol v_lite
; v_short: the list (nfiles) made the short list (v_lite: the light one),
; in place; v_seln the new place of file v_sel
v_short:
        lda #1                  ; (the first file: always, but in a fake
        sta vshort              ;  folder, or when it is the system's:
        ldx fd_ff               ;  RUN64, 0.64)
        bne @z
        txa
        jsr v_sys
        lda #1
        bcs :+
@z:     lda #0
:       sta v_n
@l:     cmp nfiles
        bcs @end
        sta v_i
        jsr v_keep
        bcc @nx
        lda v_i
        cmp v_sel
        bne :+
        lda v_n
        sta v_seln
:       jsr v_move
        inc v_n
@nx:    lda v_i
        clc
        adc #1
        bne @l
@end:   lda v_n
        cmp nfiles
        bcc :+
        lda nfiles              ; (no files at all)
:       sta nfiles
        rts

; v_keep: carry set when file v_i (A) is in the short list (a file of an
; open fake folder: as going into the folder would show it, by its size)
v_keep:
        .if MB_TRIANGLES
        tax
        ldy f_ind,x
        beq @own
        bmi @own
        lda fd_fn-1,y           ; (its folder fits on a screen: only `-`
        cmp #LIST_ROWS+1        ;  and .CFG files hidden)
        txa
        bcc v_sys
        bcs @sh
@own:   txa
        .endif
        ldx v_lite
        bne v_sys
@sh:    tax
        lda f_type,x            ; a directory
        cmp #'D'
        bne :+
        lda f_type1,x
        cmp #'I'
        beq @yes
:       txa                     ; a disk image (ii: the file)
        jsr is_img
        bcs @yes
        lda ii                  ; a document an app opens
        jsr doc_ext
        bcs @yes
        lda v_i
        jsr is_mid_a
        bcs @yes
        lda v_i
        jsr is_sn64_a
        bcs @yes
        lda v_i                 ; an app
        ldx #<ext_r64
        ldy #>ext_r64
        jmp file_ends
@yes:   rts

; v_sys: carry clear when file A is the system's: a name starting with
; "-" (-APPS), a .CFG (MB64.CFG), RUN64 (the disk's first file: it must
; stay at the top, outside SYSTEM; 0.64, the user: "a folder (or fake
; folder) called system containing system stuff, so it doesn't clutter")
v_sys:  pha
        jsr name_addr
        ldy #0
        lda (ptr3),y
        tay
        pla
        cpy #'-'
        beq @no
        ldx #<ext_cfg
        ldy #>ext_cfg
        jsr file_ends
        bcs @no
        ldx de_f                ; (file_ends kept it)
        lda f_type,x            ; a folder called RUN64 is shown (0.76,
        cmp #'D'                ;  the user: "CANT SEE RUN64 DIR ON DRIVE
        beq @yes                ;  10"): only the file is the system's
        txa
        ldx #<nm_boot
        ldy #>nm_boot
        jsr file_ends
        bcs @no
@yes:   sec
        rts
@no:    clc
        rts

; v_move: file v_i to the place v_n (not after it)
v_move: ldx v_i
        ldy v_n
        lda f_blk_lo,x
        sta f_blk_lo,y
        lda f_blk_hi,x
        sta f_blk_hi,y
        lda f_len,x
        sta f_len,y
        lda f_type,x
        sta f_type,y
        lda f_type1,x
        sta f_type1,y
        lda f_type2,x
        sta f_type2,y
        lda f_flag,x
        sta f_flag,y
        lda f_ind,x
        sta f_ind,y
        tya
        jsr name_addr
        lda ptr3
        sta ptr
        lda ptr3+1
        sta ptr+1
        lda v_i
        jsr name_addr
        ldy #NAME_LEN-1
:       lda (ptr3),y
        sta (ptr),y
        dey
        bpl :-
        rts

; getb: A = the next byte of channel 2 (Z set when 0); d_st = its status
getb:   jsr CHRIN
        jsr d_add
        pha
        jsr READST
        sta d_st
        pla
        cmp #0
        rts
; d_add: A into d_sum, rotated in (the order counts): xdos64's stamp of
; the listing; A kept
d_add:  pha
        clc
        rol d_sum
        rol d_sum+1
        adc d_sum
        sta d_sum
        pla
        rts

; d_stamp: the line (fdr_line: the link, the blocks, the text to its 0)
; into d_sum, as getb does it
d_stamp:
        ldy #0
:       lda fdr_line,y
        jsr d_add
        iny
        cpy #5
        bcc :-
        tax
        bne :-
        rts

; parse_line: a record (fdr_rec, common/fdir.inc) -> the header, a file,
; or the blocks free; each a step for ACTIVITY (the border, KP_ACT:
; common/prefs.inc; rd_done puts it back)
parse_line:
        ACTIVITY
        lda fdr_rec+DE_KIND
        beq @file
        lsr a
        bcs @head
        lda fdr_rec+DE_BLK      ; (DEK_FREE) "BLOCKS FREE."
        sta free
        lda fdr_rec+DE_BLK+1
        sta free+1
        rts
@head:  ldx #4                  ; the header, from the line as sent: the
:       lda fdr_line,x          ;  name in its quotes
        beq @r
        inx
        cmp #'"'
        bne :-
        ldy #0
:       lda fdr_line,x
        beq @r
        cmp #'"'
        beq :+
        sta dname,y
        inx
        iny
        cpy #DISK_LEN
        bcc :-
:       inx                     ; the quote, a space: the ID
        lda fdr_line,x
        beq @r
        inx
        ldy #DISK_LEN
:       lda fdr_line,x
        beq @r
        sta dname+1,y
        inx
        iny
        cpy #DNAME_LEN-1
        bcc :-
@r:     rts
@file:  ldy nfiles
        cpy #MAX_FILES
        bcs @r
        lda fdr_rec+DE_BLK
        sta f_blk_lo,y
        lda fdr_rec+DE_BLK+1
        sta f_blk_hi,y
        lda fdr_rec+DE_NLEN
        sta f_len,y
        lda fdr_rec+DE_TEXT     ; the type's three letters
        sta f_type,y
        lda fdr_rec+DE_TEXT+1
        sta f_type1,y
        lda fdr_rec+DE_TEXT+2
        sta f_type2,y
        ldx #' '                ; "<" locked, else "*" not closed
        lda fdr_rec+DE_FLAG
        and #DEF_SPLAT
        beq :+
        ldx #'*'
:       lda fdr_rec+DE_FLAG     ; (DEF_LOCK: bit 7)
        bpl :+
        ldx #'<'
:       txa
        sta f_flag,y
        tya
        jsr name_addr
        ldy #NAME_LEN-1         ; the name, padded with spaces
:       lda fdr_rec+DE_NAME,y
        sta (ptr3),y
        dey
        bpl :-
        jsr mb_fake             ; (a separator: a folder)
        inc nfiles
        rts

; ---------------------------------------------------------------------------
; Fake folders (common/fakedir.inc, docs/MINIBENCH.md): the separators in
; a directory as folders. fd_ff: the folder shown (the how-manyth
; separator), 0 the top. The whole directory is read and kept (fd_save,
; fd_all: up to MAX_FILES entries); the list shown is made from it
; (fd_filter), so a folder is opened and left without reading (rd_view)

; mb_fake: file nfiles just parsed (ptr3 its name): a separator made a
; folder (its label, DIR, f_flag FD_FLAG), counted in fd_cnt; one with
; no label ("--------") the end of a folder (f_flag FD_END, not shown)
mb_fake:
        lda fdr_rec+DE_FLAG     ; (fdir.inc found it, fakedir.inc's rule)
        and #DEF_SEP
        beq @r
        inc fd_cnt
        ldx nfiles
        lda fdr_rec+DE_LLEN
        bne :+
        lda #FD_END
        sta f_flag,x
        rts
:       sta f_len,x
        ldx fdr_rec+DE_LOFF     ; the label to the name's start, padded
        ldy #0
:       lda #' '
        cpy fdr_rec+DE_LLEN
        bcs :+
        lda fdr_rec+DE_NAME,x
        inx
:       sta (ptr3),y
        iny
        cpy #NAME_LEN
        bcc :--
        ldx nfiles
        lda #'D'
        sta f_type,x
        lda #'I'
        sta f_type1,x
        lda #'R'
        sta f_type2,x
        lda #FD_FLAG
        sta f_flag,x
@r:     rts

; fd_filter: the list (all its nfiles, as read) made fd_ff's, in place:
; at the top the files not in a folder, and the folders, each open one's
; files after it (0.64: its disclosure triangle, fd_opn); in a folder the
; files after it up to the next separator, its label in fd_name. f_ind
; of each: $80 + its number for a folder, the folder's number for a file
; shown in an open one (drawn indented), 0 the rest; fd_nch those files
fd_filter:
        lda fd_cnt              ; (no separators: as it is)
        bne :+
        rts
:       lda #0
        sta v_i
        sta v_n
        sta fd_k
        sta fd_in
        sta fd_nch
        ldx #16                 ; (the folders' sizes)
:       sta fd_fn-1,x
        dex
        bne :-
@l:     lda v_i
        cmp nfiles
        jcs @end
        tax
        lda f_flag,x
        cmp #FD_END             ; the end of a folder: the top's again
        bne :+
        lda #0
        sta fd_in
        beq @nx
:       cmp #FD_FLAG
        bne @file
        inc fd_k
        lda fd_k
        sta fd_in
        lda fd_ff
        beq @fold               ; (the top: the folders)
        cmp fd_k
        bne @nx
        txa                     ; this folder's: its label
        jsr name_addr
        ldx v_i
        ldy f_len,x
        lda #0
        sta fd_name,y
        sec
:       dey
        bmi @nx
        lda (ptr3),y
        sta fd_name,y
        bcs :-                  ; (always)
@file:
        .if MB_TRIANGLES
        ldx fd_in                ; (counted: folders 1-16)
        beq :+
        cpx #17
        bcs :+
        inc fd_fn-1,x
:
        .endif
        lda fd_in
        cmp fd_ff
        beq @keep
        .if MB_TRIANGLES
        ldx fd_ff               ; at the top, a file of an open folder
        bne @nx
        jsr fd_bit
        and fd_opn,x
        beq @nx
        inc fd_nch
        lda fd_in
        bne @put                ; (always)
        .else
        bne @nx                 ; (always)
        .endif
@fold:  lda fd_k
        ora #$80
        bne @put                ; (always)
@keep:  lda #0
@put:   sta fd_cur
        jsr v_move
        ldy v_n
        lda fd_cur
        sta f_ind,y
        inc v_n
@nx:    inc v_i
        jmp @l                  ; (v_i under nfiles: no wrap)
@end:   lda v_n
        sta nfiles
        rts

; fd_save: the list read (f_blk_lo to the names' end, FD_ALL bytes) kept
; in fd_all; fd_load: the list from there again (about 2 frames each)
fd_save:
        lda nfiles
        sta fd_n
        lda #<f_blk_lo
        ldx #>f_blk_lo
        ldy #<fd_all
        sty ptr3
        ldy #>fd_all
        bne fd_copy             ; (always)
fd_load:
        lda fd_n
        sta nfiles
        lda #<f_blk_lo
        sta ptr3
        ldy #>f_blk_lo
        lda #<fd_all
        ldx #>fd_all
fd_copy:                        ; A/X -> ptr3 (low byte set), Y its high
        sta ptr
        stx ptr+1
        sty ptr3+1
        ldx #>FD_ALL
        ldy #0
@p:     lda (ptr),y             ; the whole pages
        sta (ptr3),y
        iny
        bne @p
        inc ptr+1
        inc ptr3+1
        dex
        bne @p
@b:     cpy #<FD_ALL            ; the rest
        beq @r
        lda (ptr),y
        sta (ptr3),y
        iny
        bne @b
@r:     rts
FD_ALL = MAX_FILES*7 + MAX_FILES*NAME_LEN
        .assert f_names = f_blk_lo + MAX_FILES*7, error, "fd_save: the list's arrays one after another"

; fd_open: into the chosen fake folder (the place kept, to come back)
fd_open:
        lda #SFX_OPEN
        jsr snd_play
        lda sel
        sta fd_sel
        tax
        lda top
        sta fd_top
        lda vflip
        sta fd_vf
        lda f_ind,x             ; the how-manyth folder
        and #$7F
        sta fd_ff
        lda #0
        sta sel
        sta top
        sta vflip
        jmp rd_view             ; (from the list kept, not read)

; fd_up: out of the fake folder: the place kept
fd_up:  lda #0
        sta fd_ff
        lda fd_sel
        sta sel
        lda fd_top
        sta top
        lda fd_vf
        sta vflip
        rts

; keep_place: the list's place, for coming back from a program (KEEP's
; two bytes, and the fake folder in the two after Minibench's own name)
; ptr3 (the program's name in k_open, the file's in run_len) and ptr are
; kept: ps_run's ps_fill and ps_xfer use them (0.57 launched the document
; itself in place of its program: RETURN on a .CHK hung, 2026-12-12)
keep_place:
        .if MB_FX               ; (every program run comes here first,
        jsr fx_open             ;  after its sound): the grow from its row,
        .endif                  ;  then the sound heard to its end, before
        jsr snd_wait            ;  MB64.CFG and the load stop the IRQ
        .if MB_PERSIST
        ldx #3
:       lda ptr,x               ; (ptr, ptr+1 and ptr3, ptr3+1 kept)
        pha
        dex
        bpl :-
        jsr ps_run              ; the whole place: the REU, MB64.CFG
        ldx #0
:       pla
        sta ptr,x
        inx
        cpx #4
        bne :-
        .endif
        lda fd_ff               ; the fake folder, in KEEP too (0.61:
        sta K_FD                ;  back into it without the REU; its
        eor #$FF                ;  complement to check it; l_last, l_top
        sta K_FD+1              ;  the place in it)
        .if MB_TRIANGLES
        lda drive               ; the drive's open folders (0.64)
        asl a
        tax
        lda fd_opn,x
        sta K_OPN
        lda fd_opn+1,x
        sta K_OPN+1
        .endif
        lda sel
        sta l_last
        lda top
        ora vflip               ; (bit 7: the other view, chosen)
        sta l_top
        rts

FD_FLAG = '/'                   ; f_flag: a fake folder
FD_END  = '|'                   ;  the end of one (an empty separator)

; name_addr: A = file -> ptr3 = its name
name_addr:
        ldx #0                  ; A * 26: * 16 + * 8 + * 2
        stx ptr3+1
        asl a
        rol ptr3+1
        sta na_t                ; * 2
        ldx ptr3+1
        stx na_t+1
        asl a
        rol ptr3+1
        asl a
        rol ptr3+1              ; * 8
        tax
        clc
        adc na_t
        sta na_t
        lda ptr3+1
        adc na_t+1
        sta na_t+1
        txa
        asl a
        rol ptr3+1              ; * 16
        clc
        adc na_t
        tax
        lda ptr3+1
        adc na_t+1
        sta ptr3+1
        txa
        clc
        adc #<f_names
        sta ptr3
        lda ptr3+1
        adc #>f_names
        sta ptr3+1
        rts
        .assert NAME_LEN = 26, error, "name_addr multiplies by 26"

; read_status: the drive's error channel; anything but 00 is shown
read_status:
        lda #0
; cmd_status: A = length, X/Y -> a command for the drive; then its answer
cmd_status:
        .if MB_FAKEPT
        jsr fk_cmd              ; (a test build: mb/fakept.inc)
        .endif
        sta cs_len
        stx cs_ptr
        sty cs_ptr+1
        jsr CLALL
        lda #1
        sta d_ok
        lda cs_len
        ldx cs_ptr
        ldy cs_ptr+1
        jsr SETNAM
        lda #15
        ldx drive
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs @nodev
        ldx #15
        jsr CHKIN
        bcs @nodev
        ldx #0
:       jsr CHRIN
        cmp #KEY_RETURN
        beq :+
        sta d_buf,x
        inx
        jsr READST
        bne :+
        cpx #39
        bcc :-
:       stx d_n
        jsr CLRCHN
        lda #15
        jsr CLOSE
        lda d_n
        beq @nodev
        lda d_buf               ; 00-19: not errors (01 SCRATCHED,
        cmp #'2'                ;  02 PARTITION SELECTED)
        bcc rs_done
        lda #0
        sta d_ok
        lda cs_quiet            ; (quiet: d_ok only)
        bne rs_done
        jsr msg_row
        ldx #0
:       lda d_buf,x
        jsr ascii_to_font
        jsr put_char
        inx
        cpx d_n
        bcc :-
        jmp msg_end
@nodev: jsr CLRCHN
        lda #15
        jsr CLOSE
no_drive:
        lda #0
        sta d_ok
        lda cs_quiet
        bne rs_done
        jsr msg_row
        lda #<txt_nodev
        ldx #>txt_nodev
        jsr print_txt
        lda drive
        jsr print_dec2
        jmp msg_end
rs_done: rts

; ---------------------------------------------------------------------------
; The screen

draw_all:
        jsr clear_screen
        ldx #39                 ; the title bar: the close box, a space,
        lda #CH_STRIPES         ; the title, stripes to the end
:       sta SCREEN,x
        dex
        bpl :-
        .if MB_ROMFONT          ; (the ROM font: the title bar coloured,
        lda #COL_TITLE_ROM      ;  docs/GUI.md)
        inx                     ; (0, after the stripes' loop)
:       sta COLRAM,x
        inx
        cpx #40
        bne :-
        .endif
        .if MB_QUIT
        lda #CH_CLOSE           ; (config.inc)
        sta SCREEN
        .if MB_ROMFONT
        lda #COL_CLOSE          ; the close box's own colour
        sta COLRAM
        .endif
        .endif
        lda #CH_SPACE
        sta SCREEN+1
        lda #<static
        sta ptr
        lda #>static
        sta ptr+1
        jsr print_texts
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        jsr draw_buttons
        jmp draw_status

; draw_header: row 1, the navigation bar (docs/GUI.md): the back button
; (the left arrow and the level above), the level shown, the drive and
; the disk's ID at the right
HDR = SCREEN+40                 ; (row 1 within a page: columns from scr)
        .assert >HDR = >(HDR+39), error, "row 1 across a page"
draw_header:
        ldx #1
        lda #0
        jsr set_pos
        lda #COL_PAPER
        sta pcolor
        jsr put_space
        jsr nav_where
        lda nb_k
        beq @t                  ; (none: the top)
        lda #COL_KEY
        sta pcolor
        lda #CH_LEFT
        jsr put_char
        lda #COL_BTN
        sta pcolor
        lda nb_k
        cmp #2
        bcc @nm
        lda mount_from
        cmp #10
        bcc @c0
        lda #'1'
        jsr ascii_to_font
        jsr put_char
        lda mount_from
        sec
        sbc #10
@c0:    ora #'0'
@c1:    jsr ascii_to_font
        jsr put_char
        jmp @sp
@nm:    ldx #BACK_LEN
        jsr put_nm
@sp:    jsr put_space
        lda #COL_PAPER
        sta pcolor
@t:     lda scr                 ; (the button's end, for a click)
        sec
        sbc #<HDR
        sta nb_end
        jsr put_space
        lda nt_lo
        sta ptr3
        lda nt_hi
        sta ptr3+1
        jsr hd_lvl              ; (in a partition: the path, parts.inc)
        lda #<(HDR+32)          ; the drive and the ID from column 32
        sec
        sbc scr
        beq :+
        jsr put_spaces
:       lda drive
        jsr print_dec2
        ldx #DISK_LEN           ; a space, the ID
:       lda dname,x
        jsr ascii_to_font
        stx nav_y
        jsr put_char
        ldx nav_y
        inx
        cpx #DNAME_LEN
        bcc :-
        rts

; nav_where: what the navigation bar shows: nb_k the back button (0 none:
; the top; 1 the name at ptr3, 3 mount_from's drive), nt_lo/hi
; the level shown
nav_where:
        jsr nav_w0
        lda fd_ff               ; in a fake folder: its label, the
        beq @r                  ;  level it is in on the button
        lda nt_lo
        sta ptr3
        lda nt_hi
        sta ptr3+1
        lda #<fd_name
        sta nt_lo
        lda #>fd_name
        sta nt_hi
        lda #1
        sta nb_k
@r:     rts
nav_w0: lda #1
        sta nb_k
        ldx drive
        lda nav_d,x
        bne @in
        lda #<dname             ; the top: the disk's name
        sta nt_lo
        lda #>dname
        sta nt_hi
        jsr pt_nb               ; above it: nothing (the root: read_dir
        ldy mount_from          ;  makes sure), the partitions, the image's
        beq :+                  ;  came from
        cpx ult_drv
        bne :+
        lda #3
:       sta nb_k
        rts
@in:    sec                     ; down: the last name, the one before
        sbc #1                  ;  it (or the disk's) on the button
        jsr nav_name
        lda ptr3
        sta nt_lo
        lda ptr3+1
        sta nt_hi
        lda nav_d,x
        sec
        sbc #2
        bcc :+
        jmp nav_name
:       txa                     ; (one down: the top's name)
        asl a
        asl a
        asl a
        asl a
        clc
        adc #<nav_r
        sta ptr3
        lda #>nav_r
        adc #0
        sta ptr3+1
        rts

; put_nm: the name at ptr3, up to X characters or a 0, without the spaces
; at its end
put_nm: stx nav_t
        ldy #0
:       cpy nav_t
        bcs :+
        lda (ptr3),y
        beq :+
        iny
        bne :-
:       dey
        bmi :+
        lda (ptr3),y
        cmp #' '
        beq :-
:       iny
        sty nav_l
        ldy #0
:       cpy nav_l
        bcs @r
        lda (ptr3),y
        jsr ascii_to_font
        sty nav_y
        jsr put_char
        ldy nav_y
        iny
        bne :-
@r:     rts

; print_dec2: A (8-11) as two characters
print_dec2:
        sta num
        lda #0
        sta num+1
        ldx #2
        jmp print_u16w

; fix_top: the chosen file on the list
fix_top:
        lda sel
        cmp top
        bcs :+
        sta top
        rts
:       sec
        sbc top
        cmp #LIST_ROWS
        bcc :+
        lda sel
        sec
        sbc #LIST_ROWS-1
        sta top
:       rts

; draw_list: rows 2-21: blocks, name, type; the chosen one cyan
draw_list:
        jsr sb_geom
        lda #COL_PAPER
        sta pcolor
        lda #0
        sta li
@row:
        lda li
        clc
        adc #LIST_TOP
        tax
        lda #0
        jsr set_pos
        lda li
        clc
        adc top
        sta fi
        cmp nfiles
        jcs @blank
        cmp sel
        bne :+
        lda #COL_SEL
        sta pcolor
:       jsr put_space           ; 0: a space; 1: "*" not closed, or a
        .if MB_TRIANGLES        ;  fake folder's disclosure triangle
        ldx fi
        lda f_ind,x
        bpl @nt
        and #$7F
        jsr fd_bit
        beq @nt                 ; (past 16: none)
        and fd_opn,x
        beq :+
        lda #CH_DISCLOSE_ON
        .byte $2C
:       lda #CH_DISCLOSE
        bne @c1                 ; (always)
        .endif
@nt:    ldx fi
        lda f_flag,x
        cmp #'*'
        beq :+
        lda #' '
:       jsr ascii_to_font
@c1:    jsr put_char
        lda #NAME_LEN           ; a file of an open folder: indented 2
        sta dl_w
        .if MB_TRIANGLES
        ldx fi
        lda f_ind,x
        beq :+
        bmi :+
        jsr put_space
        jsr put_space
        lda #NAME_LEN-2
        sta dl_w
:
        .endif
        ldx fi                  ; an app (a PRG, NAME.R64): NAME, APP
        lda f_type,x            ;  (display only: dl_n the letters shown)
        cmp #'P'
        bne @na
        txa
        ldx #<ext_r64
        ldy #>ext_r64
        jsr file_ends
        lda de_o                ; (the length without ".R64")
        bcs :+
@na:    lda #NAME_LEN
:       sta dl_n
        lda fi                  ; 2-27: the name
        jsr name_addr
        ldy #0
:       lda #' '
        cpy dl_n
        bcs :+
        lda (ptr3),y
:       sty pc_y
        jsr ascii_to_font
        jsr put_char
        ldy pc_y
        iny
        cpy dl_w
        bne :--
        jsr put_space           ; 29: the icon
        lda fi
        jsr file_icon
        sta ty_s
        jsr put_char
        jsr put_space           ; 31-33: the type; 34: "<" locked
        ldy #5                  ; a disk image: DIR, as sd2iec has them
        lda ty_s
        cmp #CH_DISK
        beq :+
        ldy #2                  ; an app: APP
        ldx fi
        lda dl_n
        cmp #NAME_LEN
        bcs @ty
:       ldx #2
:       lda txt_app,y
        sta ty_s,x
        dey
        dex
        bpl :-
        bmi @ty3
@ty:    lda f_type,x
        sta ty_s
        lda f_type1,x
        sta ty_s+1
        lda f_type2,x
        sta ty_s+2
@ty3:   ldx #0
:       lda ty_s,x
        jsr ascii_to_font
        jsr put_char
        inx
        cpx #3
        bne :-
        ldx fi
        lda f_flag,x
        cmp #'<'
        beq :+
        lda #' '
:       jsr ascii_to_font
        jsr put_char
        ldx fi                  ; 35-38: the blocks
        lda f_type,x            ; a directory: no blocks (always 0)
        cmp #'D'
        bne :+
        lda f_type1,x
        cmp #'I'
        bne :+
@nob:   lda #4
        jsr put_spaces
        jmp @arrow
:       lda f_blk_lo,x
        sta num
        lda f_blk_hi,x
        sta num+1
        ldx #4
        jsr print_u16w
        jmp @arrow
@blank: lda #39
        jsr put_spaces
@arrow: lda #COL_BTN            ; column 39: the scroll bar (while the
        sta pcolor              ; list is longer than the screen): the
        lda #CH_SPACE           ; arrows, the track, the thumb
        ldy nfiles
        cpy #LIST_ROWS+1
        bcs :+
        ldy #COL_PAPER
        sty pcolor
        bcc @put
:       ldx li
        bne :+
        lda #CH_UP
        bne @put
:       cpx #LIST_ROWS-1
        bne :+
        lda #CH_DOWN
        bne @put
:       dex                     ; the track: the thumb where it is
        txa
        sec
        sbc sb_pos
        cmp sb_size
        lda #CH_SB_TRACK
        bcs @put
        lda #CH_SB_THUMB
@put:   jsr put_char
        lda #COL_PAPER          ; (the next row's colour)
        sta pcolor
        inc li
        lda li
        cmp #LIST_ROWS
        jne @row
        rts

; draw_buttons: row 23; a letter that is a key in light blue
draw_buttons:
        ldx #BTN_ROW
        lda #0
        jsr set_pos
        lda #40
        jsr put_spaces
        ldx #BTN_DW-1           ; the drives' strip "8 9 10 11": grey,
        lda #COL_BTN            ;  the spaces between them too (one
:       sta COLRAM+BTN_ROW*40+BTN_DC,x ; control, docs/GUI.md)
        dex
        bpl :-
        ldx #0
@b:     cpx #NBTN
        beq @rr
        .if MB_TURBO
        cpx #BTN_TURBO          ; TURBO: on a U64 only
        bne :+
        lda mk
        cmp #MK_U64
        beq :+
        inx                     ; (not shown: the next)
        bne @b
        .else
        bne :+
        .endif
@rr:    jmp @r
:       lda btn_col,x
        cpx #BTN_D8             ; (8: its click from the strip's edge, its
        bne :+                  ;  digit a cell on)
        adc #0                  ; (carry set: equal)
:       stx bi
        pha
        ldx #BTN_ROW
        pla
        jsr set_pos
        ldx bi
        lda btn_txt_lo,x
        sta ptr
        lda btn_txt_hi,x
        sta ptr+1
        .if MB_TURBO
        cpx #BTN_TURBO          ; (TURBO AUTO: its own text)
        bne :+
        lda turbo
        cmp #1
        bne :+
        lda #<b_auto
        sta ptr
        lda #>b_auto
        sta ptr+1
:
        .endif
        ldy #0
@c:     ldx bi                  ; the current drive's button: lit
        lda #COL_BTN
        .if MB_TURBO
        cpx #BTN_TURBO          ; (TURBO: lit when on)
        bne :+
        lda tb_off              ; (dimmed: off in the U64's menu)
        beq @tn
        lda #COL_FRAME
        bne @k
@tn:    lda turbo               ; (ON: COL_ON, the colour of a button
        cmp #2                  ;  that is on)
        bne @k0
        lda #COL_ON
        bne @k
:
        .endif
        cpx #BTN_SHORT          ; ".": lit while the whole list shows,
        bne :+                  ;  hidden files too (0.67; the user:
        lda vshort              ;  "selected (green) shows hidden files")
        bne @k0
        lda #COL_ON
        bne @kl
:       cpx #BTN_D8
        bcc @k
        cpx #BTN_D8+4
        bcs @k
        txa
        clc
        adc #8-BTN_D8
        cmp drive
        bne @k0
        lda #COL_SEL            ; (a small button lit: all its characters,
        bne @kl                 ;  the key's too, in the lit colour)
@k0:    lda #COL_BTN
@k:     sta pcolor
        tya                     ; the key's character
        cmp btn_key,x
        bne :+
        lda #COL_KEY
@kl:    sta pcolor
:
        lda (ptr),y
        cmp #$FF
        beq @n
        sty pc_y
        jsr put_char
        ldy pc_y
        iny
        bne @c
@n:     ldx bi
        inx
        jmp @b
@r:     lda #COL_PAPER
        sta pcolor
        rts

; draw_status: row 24: blocks free, the drive (and row 23 again: the
; "." button lit or not)
draw_status:
        jsr draw_buttons
        ldx #24
        lda #0
        jsr set_pos
        lda #40
        jsr put_spaces
        ldx #24
        lda #1
        jsr set_pos
        jsr st_free             ; (parts.inc)
@nf:    lda vshort
        beq @all
        lda nfiles              ; the short list: "12 OF 59 FILES" (but
        cmp nall                ;  "7 FILES" when it hides none)
        beq @all
        jsr print_n3
        lda #<txt_of
        ldx #>txt_of
        jsr print_txt
        lda nall
        jsr print_n3
        lda scr                 ; (FILES if a space is left before XDOS)
        cmp #<(SCREEN+24*40+26)
        bcc @fl
        jsr xd_here
        beq @xd
        bne @fl
@all:   lda nfiles
        sta num
        lda #0
        sta num+1
        ldx #3
        jsr print_u16w
@fl:    lda #<txt_files
        ldx #>txt_files
        jsr print_txt
@xd:
        jsr xd_here             ; xdos64 loaded: XDOS, before the machine
        bne :+
        ldx #24
        lda #32
        jsr set_pos
        lda #<txt_xdos
        ldx #>txt_xdos
        jsr print_txt
:       ldx #24                 ; the machine, in the corner
        lda #37
        jsr set_pos
        lda mk
        asl a
        adc mk                  ; (* 3)
        tax
        ldy #3
:       lda txt_kind,x
        sty pc_y
        stx pc_n
        jsr put_char
        ldx pc_n
        inx
        ldy pc_y
        dey
        bne :-
        rts

; print_txt: A/X -> font text, $FF-terminated
print_txt:
        sta ptr
        stx ptr+1
        ldy #0
:       lda (ptr),y
        cmp #$FF
        beq :+
        sty pc_y
        jsr put_char
        ldy pc_y
        iny
        bne :-
:       rts

; ---------------------------------------------------------------------------
; Messages (row 24), for a few seconds

msg:    pha
        txa
        pha
        jsr msg_row
        pla
        tax
        pla
        jsr print_txt
msg_end:
        lda #COL_PAPER
        sta pcolor
        lda #200
        sta msg_t
        rts

msg_row:
        lda #COL_EDIT
        sta pcolor
        ldx #24
        lda #0
        jsr set_pos
        lda #40
        jsr put_spaces
        ldx #24
        lda #1
        jmp set_pos

msg_clear:
        lda #0
        sta msg_t
        jmp draw_status

msg_tick:
        lda msg_t
        beq :+
        dec msg_t
        bne :+
        jmp draw_status
:       rts

; msg_error: "ENDED WITH BASIC ERROR nn"
msg_error:
        jsr msg_row
        lda #<txt_ended
        ldx #>txt_ended
        jsr print_txt
        lda last_err
        jsr print_dec3
        jmp msg_end

; ---------------------------------------------------------------------------
; Keys

do_key: ldx #NKEYS-1
:       cmp keys,x
        beq @f
        dex
        bpl :-
        rts
@f:     txa
        asl a
        tax
        lda acts+1,x
        pha
        lda acts,x
        pha
        rts

k_down: lda #1
        bne go_rel
k_up:   lda #$FF
        bne go_rel
k_pgdn: lda #LIST_ROWS
        bne go_rel
k_pgup: lda #256-LIST_ROWS
; go_rel: choose the file A (signed) away from this one
go_rel: ldx nfiles
        beq @r
        cmp #0                  ; (the sign of A, not of nfiles)
        clc
        bmi @back
        adc sel
        bcs @last
        cmp nfiles
        bcc @set
@last:  ldx nfiles
        dex
        txa
        jmp @set
@back:  adc sel
        bcs @set
        lda #0
@set:   cmp sel
        beq @r
        sta sel
        lda #SFX_TICK
        jsr snd_play
        jsr fix_top
        jmp draw_list
@r:     rts

k_home: lda #SFX_TICK
        jsr snd_play
        lda #0
        sta sel
        sta top
        jmp draw_list

NDRV = 12                       ; d_sel, d_top: drives 0-11

; D: the next drive (8-11)
        .if MB_TURBO
        .segment "HICODE2"      ; (0.74: MAIN is full)
; k_turbo: T, the TURBO button (a U64): OFF -> AUTO -> ON -> OFF. The
; U64's turbo register ($D031: 0 1 MHz, 15 full; on in its menu, Turbo
; Control). The user's policy (0.77): OFF, no turbo, in Bench nor in the
; programs; AUTO (the default), Bench at full speed and a program whose
; letters have H (runs right in turbo, docs/SYS.md) too, any other at
; 1 MHz; ON, everything at full speed. Kept in KEEP's last byte while a
; program runs, so Minibench puts it back. Bench's own disk I/O is at
; 1 MHz whatever the setting (tb_hook)
k_turbo:
        lda mk
        cmp #MK_U64
        bne @r
        lda tb_off              ; off in the U64's menu: said so
        beq :+
        lda #<txt_tboff
        ldx #>txt_tboff
        jmp msg_bad
@r:     rts
:
        ldx turbo
        inx
        cpx #3
        bcc :+
        ldx #0
:       stx turbo
        lda #SFX_ON
        cpx #0
        bne :+
        lda #SFX_OFF
:       jsr snd_play
        jsr tb_apply
        jmp draw_buttons

; tb_run: the speed for the program about to run (BUF, k_len characters,
; on drive k_dev): OFF 1 MHz, ON full, AUTO full when it has H. It is
; loaded at 1 MHz (and Bench's I/O from here: tb_spd 0); its speed is set
; after the load, at its first BASIC statement (tbs_img). A = its speed
; (0, 15), $FF when not a U64 (boot.inc's loader sets it itself)
tb_run: lda mk
        cmp #MK_U64
        beq :+
        lda #$FF
        rts
:       lda #0
        sta tb_spd
        sta U64_TURBO
        lda turbo
        beq @r                  ; (OFF)
        cmp #2
        beq @fast               ; (ON)
        jsr pi_get              ; its letters (mb/boot.inc), once
        lda #0
        bit pi_h                ; (bit 7: H)
        bpl @r
@fast:  jsr tb_xd                ; xdos64's guard: its launcher sets the
        beq @f15                ;  speed after the load (0.78)
        lda IGONE               ; BASIC's next statement goes through the
        sta tbs_lo+1            ;  stub
        sta tbs_j+1
        lda IGONE+1
        sta tbs_hi+1
        sta tbs_j+2
        lda HM_MARK             ; HOME there (home.inc): not over it, but at
        cmp #HM_SET             ;  BUF's end (0.82)
        beq tb_buf
        ldx #TBS_N-1            ; the stub at the tape buffer's end
:       lda tbs_img,x
        sta TBS_AT,x
        dex
        bpl :-
        lda #<TBS_AT
        ldx #>TBS_AT
        sta IGONE
        stx IGONE+1
@f15:   lda #15
@r:     rts
tb_buf: jmp tb_buf1

; tbs_img: copied to TBS_AT for a program to run fast: at its first BASIC
; statement (its SYS, after the launcher's LOAD), full speed, IGONE as it
; was, then that statement. The tape buffer's last bytes and the 4 unused
; after it, $03EE-$03FF: past the launcher (asserted); HOME is there on a
; big drive: BUF's end then (the program reads its arguments after it ran)
tbs_img:
        lda #15
        sta U64_TURBO
tbs_lo: lda #0                  ; (IGONE as it was: put in by tb_run)
        sta IGONE
tbs_hi: lda #0
        sta IGONE+1
tbs_j:  jmp 0
TBS_N = * - tbs_img
TBS_AT = TBUFFR + $C4 - TBS_N   ; (to $03FF)
TBS_BF = BUF + 89 - TBS_N       ; (BUF's last bytes, with HOME)
        .assert __LAUNCH_RUN__ + __LAUNCH_SIZE__ <= TBS_AT, lderror, "TURBO's stub (tbs_img) over the launcher"

        .pushseg
        .segment "CODE"
; tb_buf1: tb_run's stub at BUF's end, HOME being where it goes else; the
; command line reaches it: none, the program runs at 1 MHz
tb_buf1:
        ldx #$FF
:       inx
        cpx #TBS_BF-BUF
        bcs @slow
        lda BUF,x
        bne :-
        ldx #TBS_N-1
:       lda tbs_img,x
        sta TBS_BF,x
        dex
        bpl :-
        lda #<TBS_BF
        sta IGONE
        lda #>TBS_BF
        sta IGONE+1
        lda #15
        rts
@slow:  lda #0
        rts
        .popseg

; tb_start: TURBO on a U64: back from a program, as the user left it;
; else ON when the CPU runs fast now (measured), else AUTO; then
; Minibench's own speed, and its disk I/O hooked to 1 MHz (tb_hook). Its
; turbo registers off in its menu (tb_find, common/turbo.inc; 0.74, the
; newest firmware's TurboEnable bit too): tb_off, the button dimmed, T
; says TB_MSG
tb_start:
        lda mk
        cmp #MK_U64
        bne tb_r
        jsr tb_find             ; (carry set: it switches; A the speed)
        php
        pha
        lda #0
        rol a
        eor #1
        sta tb_off
        pla
        plp
        bcc tb_r
        jsr tb_hook
        bit sh_new              ; KEEP's preferences new (no boot sector's):
        bmi :+                  ;  as the CPU runs now
        jsr tb_get
        bcc tb_apply
:       cmp #1                  ; (0 or 15) -> 1 AUTO or 2 ON
        lda #1
        adc #0
tb_set: sta turbo
; tb_apply: Minibench's own speed: full when AUTO or ON, 1 MHz when OFF;
; TURBO into KEEP_PREFS (the system's)
tb_apply:
        lda KEEP_PREFS
        and #<~KP_TURBO
        ora turbo
        sta KEEP_PREFS
        lda turbo
        cmp #1
tb_c:   lda #0                  ; (carry set: full)
        bcc :+
        lda #15
:       sta tb_spd
        sta U64_TURBO
tb_r:   rts

; tb_quit: quitting to BASIC: full speed with ON only (BASIC is a program
; without H)
tb_quit:
        lda mk
        cmp #MK_U64
        bne tb_r
        lda turbo
        cmp #2
        jmp tb_c

; tb_get: TURBO from KEEP_PREFS (3: AUTO); carry clear
tb_get: lda KEEP_PREFS
        and #KP_TURBO
        cmp #3
        bcc :+
        lda #1
:       sta turbo
        clc
        rts

        .segment "CODE"        ; (resident: HIRUN2 nearly full)
; tb_hook: while Bench runs, the KERNAL's OPEN, CLOSE, CHKIN, CHKOUT,
; CLRCHN, CLALL, LOAD and SAVE at 1 MHz (at the U64's 48 MHz a file read
; a byte at a time gets single wrong bytes: docs/SYS.md, Turbo); after
; each, Bench's speed (tb_spd) again when no file is the input or output
; (DFLTN, DFLTO the keyboard and the screen), so CHRIN and CHROUT to a
; file stay at 1 MHz between CHKIN and CLRCHN. Through their vectors, so
; every routine of Bench's (the directory, -APPS, SCAN, MB64.CFG, the
; boot sector, a program's letters) and xdos64's own hooks under them
; (0.78) are covered. tb_unhook (quit_hook: before a program runs, and
; quitting) puts the vectors back as they were. Only where the speed
; switches (tb_start)
tb_hook:
        jsr tb_xd               ; (xdos64 0.23 does it for every program)
        beq tv_r
        lda tb_hk
        bne tv_r
        inc tb_hk
        ldx #ISAVE+1-IOPEN
:       lda IOPEN,x             ; the vectors as they are
        sta tb_save,x
        dex
        bpl :-
        ldx #TV_N-1
:       ldy tv_off,x
        lda tv_lo,x
        sta IOPEN,y
        lda tv_hi,x
        sta IOPEN+1,y
        dex
        bpl :-
tv_r:   rts

; tb_xd: Z set when xdos64's turbo guard has the KERNAL's OPEN (its
; entries in the stub's page, docs/XDOS.md, The turbo)
tb_xd:  lda IOPEN+1
        cmp #>XSTUB
        rts

tb_unhook:
        lda tb_hk
        beq tv_r
        dec tb_hk
        ldx #ISAVE+1-IOPEN
:       lda tb_save,x
        sta IOPEN,x
        dex
        bpl :-
        rts

; tv_n: a vector's own: tb_disp, then the KERNAL's (or whoever's) routine
.macro tv vec
        jsr tb_disp
        jmp (tb_save+vec-IOPEN)
.endmacro
tv_0:   tv IOPEN
tv_1:   tv ICLOSE
tv_2:   tv ICHKIN
tv_3:   tv ICKOUT
tv_4:   tv ICLRCH
tv_5:   tv ICLALL
tv_6:   tv ILOAD
tv_7:   tv ISAVE
TV_N = 8
tv_off: .byte IOPEN-IOPEN, ICLOSE-IOPEN, ICHKIN-IOPEN, ICKOUT-IOPEN
        .byte ICLRCH-IOPEN, ICLALL-IOPEN, ILOAD-IOPEN, ISAVE-IOPEN
tv_lo:  .byte <tv_0, <tv_1, <tv_2, <tv_3, <tv_4, <tv_5, <tv_6, <tv_7
tv_hi:  .byte >tv_0, >tv_1, >tv_2, >tv_3, >tv_4, >tv_5, >tv_6, >tv_7

; tb_disp: 1 MHz, the routine (the stub's JMP after its JSR here), then
; Bench's speed when no file is open for CHRIN or CHROUT; A, X, Y and the
; flags as the routine leaves them
tb_disp:
        sta tb_a
        pla                     ; the stub's JMP: our return address + 1
        clc
        adc #1
        sta tb_j+1
        pla
        adc #0
        sta tb_j+2
        lda #0
        sta U64_TURBO
        lda tb_a
tb_j:   jsr 0
        php
        pha
        lda DFLTN
        ora DFLTO
        and #$FC                ; (both 0-3: no file)
        bne :+
        lda tb_spd
        sta U64_TURBO
:       pla
        plp
        rts

tb_hk:  .byte 0                 ; 1: hooked (HICODE2: 0 at each start)
tb_spd: .byte 0                 ; Bench's speed: 0, 15
tb_a:   .byte 0
        .segment "HICODE2"

        .include "turbo.inc"    ; (tb_find, turbo_now)
txt_tboff: stext TB_MSG
        .segment "CODE"
        .endif

k_d8:   ldx #8
        .byte $2C
k_d9:   ldx #9
        .byte $2C
k_d10:  ldx #10
        .byte $2C
k_d11:  ldx #11
set_drive:
        lda #SFX_SELECT
        jsr snd_play
        ldy drive               ; this drive's place kept (d_sel, d_top)
        cpy #NDRV
        bcs @nd
        lda sel
        sta d_sel,y
        lda top
        sta d_top,y
@nd:    cpx drive               ; another drive: the view as it fits
        beq :+
        lda #0
        sta vflip
:       stx drive
        lda #0                  ; that drive's place again (read_dir
        sta sel                 ; checks it against the list)
        sta top
        sta fd_ff               ; (not in a fake folder)
        cpx #NDRV
        bcs :+
        lda d_sel,x
        sta sel
        lda d_top,x
        sta top
:       jsr draw_buttons        ; (the drive's button lit)
        jmp read_dir

; ---------------------------------------------------------------------------
; Joystick: the cursor keys (docs/GUI.md): its directions are CRSR's, fire
; RETURN, given to do_key (main_loop) or the open menu (pu_tick)

; joy_key: A = the joystick's key this frame, 0 (Z set) none. Up and down
; repeat while held; left and right (into a folder, out of it) once a
; push, from the middle: held or rolled over it would run through
; several folders. On a diagonal up and down win
joy_key:
        lda in_p1               ; port 1 too, until a mouse is seen (its
        ldx in_potx             ;  POT not $FF: a mouse not moved yet, its
        inx                     ;  wheel is left and right)
        beq :+
        and #$13
:       ldx mouse_on
        beq :+
        lda #0
:       ora in_p2
        tax
        and #$10                ; fire just pressed
        beq @dirs
        and joy_prev
        bne @dirs
        stx joy_prev
        lda #KEY_RETURN
        rts
@dirs:  stx joy_prev
        txa
        and #$0F
        bne :+
        sta joy_dir
@no:    lda #0
        rts
:       and #$03
        bne @ud
        ldy joy_dir             ; left ($04), right ($08)
        bne @no
        lda #$80                ; (neither up nor down)
        sta joy_dir
        txa
        and #$04
        beq :+
        lda #KEY_LEFT
        rts
:       lda #KEY_RIGHT
        rts
@ud:    cmp joy_dir
        beq @held
        sta joy_dir
        lda #16
        bne @act
@held:  dec joy_rep
        bne @no
        lda #4
@act:   sta joy_rep
        lda joy_dir
        lsr a
        lda #KEY_UP
        bcs :+
        lda #KEY_DOWN
:       rts

; joy_ghost: a joystick in port 1 pulls the keyboard's lines (up reads as
; 1, down as <-, fire as SPACE): what the KERNAL's scan made of it dropped
joy_ghost:
        lda mouse_on            ; (a mouse: mk_key does it)
        bne :+
        lda in_p1
        beq :+
        lda #0
        sta NDX
:       rts

; ---------------------------------------------------------------------------
; Mouse: click a file to choose it, again (double click) to run it

mouse_poll:
        jsr mouse_move
        lda sb_mode             ; held on the scroll bar: on with it, each
        beq @r                  ;  frame, until let go (MK_LUP)
        lda ir_p1
        and #MB_LEFT
        beq @r
        jsr mouse_cell
        jmp sb_hold
@r:     rts
; mouse_move: the pointer follows the mouse (once a frame, the ports read)
mouse_move:
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:  rts
@still: rts

; mb_mev: A = a mouse event, from GETIN (ports.inc, PORTS_KEYS): each
; once, in order with the keys, the cell it was on (mk_pos). Before 0.76
; the button's lines were latched and read each frame: a let-go seen
; while drawing could make one press two (0.74's triangle)
mb_mev: sta mb_ev
        jsr mk_pos              ; mc_col, mc_row: where it happened
        lda mb_ev
        cmp #MK_LDOWN
        beq mouse_click
        cmp #MK_DOUBLE
        beq mouse_click
        cmp #MK_RDOWN           ; the right button: the file menu
        bne :+                  ;  (menu.inc), no events while it is open
        lda #0
        sta mk_on
        jmp mb_right
:       cmp #MK_LUP
        bne :+
        lda #0
        sta sb_mode
        rts
:       ldx #<-WHEEL_LINES      ; the wheel scrolls the list (3 lines)
        cmp #MK_WUP
        beq :+
        ldx #WHEEL_LINES
        cmp #MK_WDOWN
        bne @r
:       stx wheel
        lda top
        ldx sb_max
        jsr wheel_top
        beq @r
        sta top
        jmp draw_list
@r:     rts

mouse_click:
        lda mc_row
        bne @nt
        .if MB_QUIT
        lda mc_col              ; the close box
        bne @r
        jmp k_quit
        .else
        rts
        .endif
@nt:    cmp #1                  ; the navigation bar's back button
        bne @nh
        lda mc_col
        beq @r1
        cmp nb_end
        bcs @r1
        jmp k_parent
@r1:    rts
@nh:    cmp #BTN_ROW
        bne @nb
        ldx mc_col              ; the paper between buttons: nothing
        lda COLRAM+BTN_ROW*40,x
        and #$0F
        cmp #COL_PAPER
        beq @r1
        ldx #0                  ; a button
:       cpx #NBTN
        beq @r1
        lda btn_col,x
        .if MB_TURBO
        cpx #BTN_TURBO          ; (TURBO: on a U64 only)
        bne @bc
        lda mk
        cmp #MK_U64
        bne :+
        .endif
@bc:    lda mc_col
        cmp btn_col,x
        bcc :+
        lda btn_col+1,x         ; (up to the next one's column)
        cmp mc_col
        bcc :+
        beq :+
        txa
        asl a
        tay
        lda btn_act+1,y
        pha
        lda btn_act,y
        pha
        rts
:       inx
        bne :--
@nb:    sec
        sbc #LIST_TOP
        bcc @r
        cmp #LIST_ROWS
        bcs @r
        tay
        lda mc_col              ; column 39: the scroll bar
        cmp #39
        bne @f
        jmp sb_press
@f:     tya
        clc
        adc top
        cmp nfiles
        bcs @r
        .if MB_TRIANGLES
        ldx mc_col              ; columns 0-1 of a fake folder: its
        cpx #2                  ;  disclosure triangle (0.64)
        bcs @nd
        tax
        lda f_ind,x
        bpl @nd0
        stx sel
        lda #0                  ; (the next click a first one)
        sta click_ok
        jmp k_fold
@nd0:   txa
        .endif
@nd:    cmp sel
        bne @ch
        lda mb_ev               ; the chosen one double-clicked (ports.inc:
        cmp #MK_DOUBLE          ;  soon, on the same cell): run it
        bne @r
        jmp k_run
@ch:    sta sel
        lda #SFX_SELECT         ; chosen by a click
        jsr snd_play
        jmp draw_list
@r:     rts

; ---------------------------------------------------------------------------
; The scroll bar (column 39, as a desktop's): the arrows scroll a line,
; the track above or below the thumb a page, both again and again while
; the button is held (the track's until the thumb reaches the pointer);
; the thumb is dragged. The list scrolls, the chosen file stays chosen
; (the keys bring it back on the list). The thumb's size: the share of
; the list on the screen; its place: top's in the list.

SB_TRACK = LIST_ROWS-2          ; the track's cells
SB_DELAY = 20                   ; frames before a held button repeats
SB_REP   = 3                    ; then a step every 3 frames

; sb_geom: sb_max (the highest top), sb_size, sb_room (the track the
; thumb can move in), sb_pos (the thumb's first cell in the track)
sb_geom:
        lda nfiles
        sec
        sbc #LIST_ROWS
        bcc @none
        beq @none
        sta sb_max
        lda #<(SB_TRACK*LIST_ROWS) ; the size: SB_TRACK x the screen's
        sta dv                  ; share of the list (at least 1)
        lda #>(SB_TRACK*LIST_ROWS)
        sta dv+1
        lda nfiles
        jsr sb_div
        bne :+
        lda #1
:       sta sb_size
        lda #SB_TRACK
        sec
        sbc sb_size
        sta sb_room
        jsr sb_mul              ; the place: sb_room x top / sb_max
        lda sb_max
        jsr sb_div
        cmp sb_room
        bcc :+
        lda sb_room
:       sta sb_pos
        rts
@none:  lda #0
        sta sb_max
        sta sb_pos
        lda #SB_TRACK
        sta sb_size
        rts

; sb_mul: dv = sb_room x top
sb_mul: lda #0
        sta dv
        sta dv+1
        ldx sb_room
        beq @r
:       lda dv
        clc
        adc top
        sta dv
        bcc :+
        inc dv+1
:       dex
        bne :--
@r:     rts

; sb_div: A = dv / A (dv up to SB_TRACK x 255, the answer under 256)
sb_div: sta dvd
        ldx #0
:       lda dv
        sec
        sbc dvd
        tay
        lda dv+1
        sbc #0
        bcc :+
        sta dv+1
        sty dv
        inx
        bne :-
:       txa
        rts

; sb_press: the button down on the scroll bar, Y its row in the list
sb_press:
        lda nfiles
        cmp #LIST_ROWS+1
        bcc @r
        lda #SB_DELAY
        sta sb_rep
        tya
        bne :+
        lda #1                  ; the up arrow
        bne @go
:       cpy #LIST_ROWS-1
        bne :+
        lda #2                  ; the down arrow
        bne @go
:       dey                     ; the track: above the thumb, below it,
        tya                     ; on it
        sec
        sbc sb_pos
        bcs :+
        lda #3
        bne @go
:       cmp sb_size
        bcc :+
        lda #4
        bne @go
:       sta sb_grab             ; the thumb: where it was taken
        lda #5
        sta sb_mode
@r:     rts
@go:    sta sb_mode
        jmp sb_step

; sb_hold: each frame while the button is held after sb_press
sb_hold:
        lda sb_mode
        cmp #5
        bne :+
        jmp sb_drag
:       dec sb_rep
        bne @r
        lda #SB_REP
        sta sb_rep
        lda sb_mode             ; the track: until the thumb is there
        cmp #3
        bcc sb_step
        jsr sb_ptr
        bcc @r
        sec
        sbc sb_pos
        ldx sb_mode
        cpx #4
        beq :+
        bcs @r                  ; (3: the pointer above the thumb)
        bcc sb_step
:       bcc @r                  ; (4: below it)
        cmp sb_size
        bcs sb_step
@r:     rts

; sb_step: a step of sb_mode: 1 a line up, 2 down, 3 a page up, 4 down
sb_step:
        lda top
        ldx sb_mode
        cpx #3
        bcs @page
        cpx #1
        bne @dn
        cmp #0
        beq @r
        dec top
        jmp draw_list
@dn:    cmp sb_max
        bcs @r
        inc top
        jmp draw_list
@page:  bne @pdn
        sec
        sbc #LIST_ROWS-1
        bcs @set
        lda #0
        beq @set
@pdn:   clc
        adc #LIST_ROWS-1
        bcs :+
        cmp sb_max
        bcc @set
:       lda sb_max
@set:   cmp top
        beq @r
        sta top
        jmp draw_list
@r:     rts

; sb_ptr: A = the pointer's cell in the track (carry set), or carry clear
; when it is on neither
sb_ptr: lda mc_row
        sec
        sbc #LIST_TOP+1
        bcc @no
        cmp #SB_TRACK
        bcs @no
        sec
        rts
@no:    clc
        rts

; sb_drag: the thumb follows the pointer (as far as it goes), and the
; list with it
sb_drag:
        lda mc_row              ; the thumb's first cell: the pointer's
        sec                     ; row less where it was taken
        sbc #LIST_TOP+1
        bcs :+
        lda #0
:       sec
        sbc sb_grab
        bcs :+
        lda #0
:       cmp sb_room
        bcc :+
        lda sb_room             ; (sb_room: 1 or more, the list longer
:       sta tmp_t               ; top: the cell x sb_max / sb_room, the
        lda #0                  ; nearest
        sta dv
        sta dv+1
        ldx tmp_t
        beq @div
:       lda dv
        clc
        adc sb_max
        sta dv
        bcc :+
        inc dv+1
:       dex
        bne :--
@div:   lda sb_room
        lsr a
        clc
        adc dv
        sta dv
        bcc :+
        inc dv+1
:       lda sb_room
        jsr sb_div
        cmp sb_max
        bcc :+
        lda sb_max
:       cmp top
        beq @r
        sta top
        jmp draw_list
@r:     rts

; ---------------------------------------------------------------------------

        .include "text.inc"
PORTS_BUSY = 1                  ; the busy pointer (busy_on, busy_off)
PORTS_WHEEL = 1                 ; the wheel (wheel_poll, wheel_top)
PORTS_WHEEL_HI2 = 1             ;  (its IRQ part in HICODE2: HICODE is full)
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_HI = 1                ;  (its code in HICODE: CODE is full)
        .include "ports.inc"
SH_HICODE = 1                   ; (the shell's part in HICODE: MAIN is full;
        .include "launcher.inc" ;  copy_parts before sh_start)
        .segment "CODE"
l_last = k_state                ; the file last run (its place in the list)
l_top  = k_state+1              ; the list's first row then
K_FD   = k_shname+K_NAME-2      ; the fake folder then, and its complement
K_OPN  = k_shname+K_NAME-4      ; the drive's open fake folders (fd_opn)
        .assert .strlen(SHELL_FILE) <= K_NAME-4, error, "KEEP: no room for the folder after SHELL_FILE"
        .if !ULT_XDOS
        .include "ult.inc"
        .endif

; ult_find: mk = the machine (MK_...): an Ultimate's command interface,
; through the library; with xdos64's only when it is loaded
ult_find:
        lda #MK_C64
        sta mk
        sta ulib
        .if ULT_XDOS
        jsr xd_here
        bne @r
        .endif
        inc ulib
        ucall "detect"
        bcs @r
        sta mk
@r:     rts

        .include "apps.inc"

.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "MINIBENCH V", MB_VERSION
        .segment "HICODE"       ; ($7300, copied at start: copy_parts)
        .include "feedback.inc"
        .segment "CODE"
.endif
        .if MB_TRIANGLES
        .segment "HICODE"       ; (MAIN is full)
; fd_bit: A = a fake folder (1-16) -> A = its open bit's mask (fd_m; 0,
; Z set, past 16: no triangle), X its byte in fd_opn (the drive's two)
fd_bit: sec
        sbc #1
        cmp #16
        bcs @no
        pha
        and #7
        tax
        lda #0
        sec
:       rol a
        dex
        bpl :-
        sta fd_m
        pla
        cmp #8                  ; (carry: the second byte)
        lda drive
        rol a
        tax
        lda fd_m
        rts
@no:    lda #0
        tax
        rts

; k_fold: SPACE, the chosen fake folder's disclosure triangle (0.64): its
; files shown below it, indented, or not; "+" opens, "-" closes. On a
; file shown so, SPACE and "-" close its folder, chosen. The list made
; again from the one kept (rd_view, not read)
k_fopen:
        lda #1
        .byte $2C
k_fclose:
        lda #2
        .byte $2C
k_fold: lda #3
        sta fd_mode
        lda nfiles
        beq @r
        ldx sel
        lda f_ind,x
        beq @r
        bmi @f
        ldy fd_mode             ; a file in an open folder ("+": nothing)
        dey
        beq @r
        ora #$80                ; its folder, above it
:       dex
        cpx #$FF
        beq @r
        cmp f_ind,x
        bne :-
        stx sel
        lda #2                  ; (closed)
        sta fd_mode
        lda f_ind,x
@f:     and #$7F
        jsr fd_bit
        beq @r
        and fd_opn,x
        beq @c
        lda #1                  ; open: "+" does nothing
        .byte $2C
@c:     lda #2                  ; closed: "-" does nothing
        cmp fd_mode
        beq @r
        lda fd_opn,x
        eor fd_m
        sta fd_opn,x
        lda #SFX_SELECT
        jsr snd_play
        jmp rd_view
@r:     rts
        .endif

        .segment "HICODE2"
        .include "sidoff.inc"   ; (sid_off: at the start)
        .segment "HICODE2"
; cs_put: KICK64's stay stub (common/cartstub.inc) written to $8000 when
; KEEP says KICK64 is there and staying (KD_KICK, valid with KEEP_MARK's
; "P"): at the start (a program before may have written over it; Bench
; leaves $8000-$802F alone) and before every program and the way out
; (quit_hook, sys_back); a booted `!B` program's stub (boot.inc) goes over
; it after. Its JMP is cs_none's, as KICK64 leaves it: the ROM's own bytes
; at $8000-$800D. A, X used
cs_put: lda KEEP_MARK
        cmp #BB_P
        bne @r
        lda KEEP_DRIVE
        and #KD_KICK
        beq @r
        ldx #CS_N-1
:       lda cs_img,x
        sta CART_COLD,x
        dex
        bpl :-
@r:     rts
cs_img:
        .org CART_COLD
        cart_stub cs_none
        .reloc
        .assert CS_N <= $30, error, "the stub: past $802F (HICODE2)"

        .segment "HICODE3"     ; (CRSR right/left: HICODE2 is the stub's)
; k_into: CRSR right, as the Ultimate's menu (the user, 2026-12-18:
; "CRSR right and left on file listings should behave like they do on
; u64 firmware menu: enter and exit a directory"): a DIR, a partition
; row, a disk image or a fake folder gone into (as RETURN); a file:
; nothing
k_into: lda nfiles
        beq @r
        ldx sel
        lda f_flag,x
        cmp #FD_FLAG
        beq @run
        lda f_type,x            ; DIR (a partition row too)
        cmp #'D'
        bne :+
        lda f_type1,x
        cmp #'I'
        beq @run
:       jsr is_image
        bcc @r
@run:   jmp k_run
@r:     rts

; k_out: CRSR left: a file of an open fake folder, or the open folder:
; it closed; else the parent (as <-)
k_out:
        .if MB_TRIANGLES
        lda nfiles
        beq :+
        ldx sel
        lda f_ind,x
        beq :+
        jmp k_fclose
:
        .endif
        jmp k_parent
        .segment "HICODE2"

        .segment "CODE"
        .include "persist.inc"  ; the place kept (HICODE2)
        .include "mbparts.inc"  ; partitions as folders (HICODE2)
        .include "boot.inc"     ; B: a program booted (HICODE2)
        .include "menu.inc"     ; the file menu (HICODE)
        .segment "CODE"

        .segment "RODATA"

keys:   .byte KEY_DOWN, KEY_UP, KEY_RIGHT, KEY_LEFT, KEY_HOME, KEY_CLR
        .byte KEY_F5, KEY_F3
        .byte KEY_RETURN, 'R', '8', '9', '0', '1'
        .byte 'P', KEY_DEL, $5F
        .if MB_EDIT
        .byte 'E'
        .endif
        .if MB_TURBO
        .byte 'T'
        .endif
        .byte 'A', '.', 'M'
        .if MB_EDIT             ; (not on the small disk: no CLI, DESK there)
        .byte 'C', 'D'
        .endif
        .if MB_BOOT
        .byte 'B', KEY_SRETURN, KEY_SB
        .endif
        .if MB_TRIANGLES
        .byte ' ', '+', '-'
        .endif
        .if MB_QUIT
        .byte 'Q', KEY_CBM_Q
        .endif
NKEYS = * - keys
acts:   .word k_down-1, k_up-1, k_into-1, k_out-1, k_home-1, k_home-1
        .word k_pgdn-1, k_pgup-1
        .word k_run-1, k_run-1, k_d8-1, k_d9-1, k_d10-1, k_d11-1
        .word k_parent-1, k_parent-1, k_parent-1
        .if MB_EDIT
        .word k_edit-1
        .endif
        .if MB_TURBO
        .word k_turbo-1
        .endif
        .word k_view-1, k_view-1, k_menu-1
        .if MB_EDIT
        .word k_cli-1, k_desk-1
        .endif
        .if MB_BOOT
        .word k_boot-1, k_boot-1, k_bdisk-1
        .endif
        .if MB_TRIANGLES
        .word k_fold-1, k_fopen-1, k_fclose-1
        .endif
        .if MB_QUIT
        .word k_quit-1, k_quit-1
        .endif

; buttons (row 23): the column (each up to the next one's, and the last
; one's end), the key's character in the text; paper between any two
; (docs/GUI.md: buttons in a row do not touch; a click there does nothing),
; three cells of it here. Small buttons (one or two characters: the
; drives, ".") have no padding (docs/GUI.md, the user 2026-12-12): the
; drives 8 9 10 11 one space apart on one grey strip (one control; a
; drive's click area is its characters and the space after them), "."
; alone at the right end (column 39, where the pointer stops).
; Back up is the navigation bar's back button (row 1); QUIT with MB_QUIT
; (also the close box, Q, C= + Q).
; (No LIST button: the current drive's button, or its key, reads the
; directory again.)
BTN_D8 = 1                      ; the drive buttons 8 9 10 11
; TURBO (T) after it, two cells of paper each side of the strip as RUN
; (0.78: SCAN gone, the user: "sliming down bench: get rid of scan"),
; on a U64 only. "." (the key ".", or A): the short list or the whole
; one, lit while the whole one shows (hidden files too).
BTN_TURBO = 5                   ; (TURBO: not in the small Bench)
BTN_SHORT = BTN_TURBO + MB_TURBO
NBTN = BTN_SHORT + 1 + MB_QUIT
btn_col: .byte 0, BTN_DC, BTN_DC+3, BTN_DC+5, BTN_DC+8
        .if MB_TURBO
        .byte BTN_DC+BTN_DW+2   ; TURBO (column 20)
        .endif
        .byte 39                ; "."
        .if MB_QUIT
        .byte 40, 46
        .error "no room for QUIT on row 23 (it would end at 45)"
        .else
        .byte 40
        .endif
btn_key: .byte 1, 0, 0, 1, 1
        .if MB_TURBO
        .byte 1
        .endif
        .byte 0                 ; "."
        .if MB_QUIT
        .byte 1
        .endif
btn_act: .word k_run-1, k_d8-1, k_d9-1, k_d10-1, k_d11-1
        .if MB_TURBO
        .word k_turbo-1
        .endif
        .word k_view-1
        .if MB_QUIT
        .word k_quit-1
        .endif
btn_txt_lo: .byte <b_run, <b_d8, <b_d9, <b_d10, <b_d11
        .if MB_TURBO
        .byte <b_turbo
        .endif
        .byte <b_short
        .if MB_QUIT
        .byte <b_quit
        .endif
btn_txt_hi: .byte >b_run, >b_d8, >b_d9, >b_d10, >b_d11
        .if MB_TURBO
        .byte >b_turbo
        .endif
        .byte >b_short
        .if MB_QUIT
        .byte >b_quit
        .endif
b_run:   stext " RUN "
b_d8:    stext "8"
b_d9:    stext "9"
b_d10:   stext "10"
b_d11:   stext "11"
        .if MB_TURBO
b_turbo: stext " TURBO "
b_auto:  stext " T:AUTO"            ; (TURBO AUTO; as wide)
        .endif
b_short: stext "."
        .if MB_QUIT
b_quit:  stext " QUIT "
        .endif
txt_xdos:    stext "XDOS"
txt_dots:    .byte "...", 0

; static texts: row, column, paper, characters, $FF; $FF at the end
        .if MB_ROMFONT
static: .byte 0, 2, COL_TITLE_ROM
        .else
static: .byte 0, 2, COL_PAPER
        .endif
        .if MB_ULT_BUILTIN              ; (0.63; the user: "titlebar should
        fcode "UBENCH  V", MB_VERSION, " "  ;  say bench. maybe also a
        .elseif MB_ROMFONT              ;  variation (u,m)"; 0.66: UBENCH, BENCH,
        fcode "MINIBENCH  V", MB_VERSION, " " ; MB64 the file)
        .else
        fcode "BENCH  V", MB_VERSION, " "
        .endif
        .byte $FF
        .byte $FF

txt_nomount: stext "COULD NOT MOUNT "
txt_nodrv:   stext "THE ULTIMATE'S DRIVES ARE OFF"
txt_kind:    fcode "C64U64U2 ULT"   ; MK_C64, MK_U64, MK_U2, MK_ULT
txt_files:   stext " FILES"
txt_of:      stext " OF "
txt_reading: stext "READING THE DIRECTORY"
txt_nodev:   stext "NO DRIVE "
txt_noprg:   stext "NOT A PROGRAM (PRG)"
txt_noedit:  stext "EDIT: A PRG, SEQ OR USR FILE"
        .if MB_EDIT
txt_txed:    .byte "//:TXED64.R64", 0
        .endif
txt_son:     .byte "//:KLING.R64", 0
txt_mid:     .byte "//:MIDIPLAY.R64", 0
ext_sn64:    .byte ".SN64", 0
ext_son64:   .byte ".SON64", 0
ext_mid:     .byte ".MID", 0
ext_cfg:     .byte ".CFG", 0
nm_boot:     .byte "RUN64", 0
txt_app:     .byte "APP", "DIR"
img_ext:     .byte ".D64", 0, ".D71", 0, ".D81", 0, ".DNP", 0
             .byte ".G64", 0, ".G71", 0
IMG_N = * - img_ext
txt_noload:  stext "COULD NOT LOAD IT"
txt_noimg:   stext "THIS DRIVE CANNOT OPEN DISK IMAGES"
txt_big:     stext " BLOCKS MAY NOT FIT. OPEN IT?"
big_nm:      .byte "TXED64", 0, "READ.", 0, 0
big_mn:      .byte 2, 5         ; (popup.inc's: 2 items, 5 cells)
             fcode "NO"
             .byte 0
             fcode "YES"
             .byte 0
txt_ended:   stext "IT ENDED WITH BASIC ERROR "
txt_loading: .byte "LOADING ", 0


        .if !MB_ROMFONT
        .segment "FONT"
        .incbin "chars14_mac.bin", 0, $E0*8
        ; ($E0-$E3: KLING's waveforms) the icons: a document, a disk
        .byte $FF, $87, $B7, $B1, $BD, $BD, $81, $FF
        .byte $FF, $83, $99, $81, $BD, $BD, $81, $FF
        ; the disclosure triangles (0.64): closed (pointing right), open
        ; (pointing down)
        .byte $FF, $BF, $9F, $8F, $87, $8F, $9F, $BF
        .byte $FF, $FF, $01, $83, $C7, $EF, $FF, $FF
        .incbin "chars14_mac.bin", $E4*8

        .import __FONT_LOAD__, __FONT_RUN__, __FONT_SIZE__
        .endif
        .import __BSS_RUN__, __BSS_SIZE__
        .import __LAUNCH_LOAD__, __LAUNCH_SIZE__
        .assert __LAUNCH_LOAD__ <= SPR_DATA, error, "the code reaches the pointer's sprite ($3700)"
                                ; (the launcher's image, after the code, may:
                                ;  sh_start copies it to the tape buffer
                                ;  before the pointer is drawn, and the
                                ;  font's after it, HICODE's after that, before $4D00: MAIN)

; ---------------------------------------------------------------------------

        .segment "BSS"
snd:      .res 1         ; 1: xdos64's sound driver plays
snd_x:    .res 1
snd_y:    .res 1
sp_save:  .res 1
frame:    .res 1
drive:    .res 1
mb_drive: .res 1
back:     .res 1                ; 1: back from a program
fx_bd:    .res 1                ; fxp_bord for the effect (fx_go)
tb_off:   .res 1                ; 1: the U64's turbo registers off (tb_start)
turbo:    .res 1                ; TURBO: 0 OFF, 1 AUTO, 2 ON (KEEP_PREFS's
                                ;  bits 0-1: kept while a program runs)
last_err: .res 1
sel:      .res 1                ; the chosen file
top:      .res 1                ; the first on the list
d_sel:    .res NDRV             ; each drive's sel and top, kept while
d_top:    .res NDRV             ; another is shown (U = 1, 8-11)
nfiles:   .res 1
nall:     .res 1                ; the files read (nfiles: those shown)
vshort:   .res 1                ; 1: the short list shown
vflip:    .res 1                ; $80: the whole list, chosen in this
                                ; directory (A; 0.62: the other view
                                ; than the one that fits)
v_i:      .res 1
v_n:      .res 1
v_sel:    .res 1
v_lite:   .res 1                ; not 0: the short list hides only
                                ; `-` and .CFG files (the list fits)
v_seln:   .res 1
free:     .res 2
li:       .res 1
fi:       .res 1
bi:       .res 1
msg_t:    .res 1
joy_prev: .res 1
joy_dir:  .res 1                ; 1 up, 2 down, $80 left or right, 0 none
joy_rep:  .res 1
mb_prev:  .res 1
rb_prev:  .res 1                ; the right button, last frame (the file menu)
click_ok: .res 1                ; 1: the last choice was a click
mb_ev:    .res 1                ; the mouse event (mb_mev)
sb_mode:  .res 1                ; the scroll bar held: 0 not, 1 up arrow,
                                ; 2 down arrow, 3-4 the track, 5 the thumb
sb_rep:   .res 1                ; frames to the next step
sb_max:   .res 1                ; the highest top
sb_size:  .res 1                ; the thumb's cells
sb_room:  .res 1                ; the cells it can move
sb_pos:   .res 1                ; its first cell in the track
sb_grab:  .res 1                ; where on it it was taken
dv:       .res 2                ; (sb_div)
dvd:      .res 1
tmp_t:    .res 1
sel_old:  .res 1
d_st:     .res 1
d_sum:    .res 2                ; the listing's stamp (getb, xc_stamp)
d_link:   .res 1                ; (apps.inc)
d_n:      .res 1
d_ok:     .res 1
d_buf:    .res 80
ii:       .res 2
mount_from: .res 1              ; the drive an image on 8 was mounted from
pi_ok:    .res 1                ; pi_scan: not 0 when it has looked,
pi_h:     .res 1                ;  bit 7: +H, bit 7: !B
pi_b:     .res 1
pi_n:     .res 1                ; pi_scan: the bytes left to look at,
pi_in:    .res 1                ;  in the letters, the byte before
pi_p:     .res 1
dl_n:     .res 1                ; draw_list: the name's letters shown
ty_s:     .res 3                ;  and the type shown
mk:       .res 1                ; the machine (MK_...): uci_kind, kept
ulib:     .res 1                ; the Ultimate library is there (xdos64's)
cmdbuf:   .res 3+NAME_LEN       ; "CD:" and a name
cs_len:   .res 1
cs_ptr:   .res 2
dname:    .res DNAME_LEN        ; the disk's name, a space, its ID
NLEV = 8                        ; the navigation bar: levels kept a drive
NAMEW = 16                      ;  and a name's characters
BACK_LEN = 12                   ;  (on the back button)
nav_d:    .res NDRV             ; each drive's levels gone down
nav_rt:   .res NDRV             ; its root made sure of (ps_root)
nav_sb:   .res 4*NLEV           ; the line chosen at each (drives 8-11, as
nav_s = nav_sb - 8*NLEV         ;  the next: 0-7 took 1 KB until 0.86)
nav_nb:   .res 4*NLEV*NAMEW     ; each one's name
nav_n = nav_nb - 8*NLEV*NAMEW
nav_dir:  .res 1                ; cd_send: 1 in, $FF out
nav_len:  .res 1
nav_t:    .res 1
nav_l:    .res 1
nav_y:    .res 1
nb_k:     .res 1
fd_ff:    .res 1                ; the fake folder shown (0: none)
fd_cnt:   .res 1                ; separators read
fd_sel:   .res 1                ; the place at the top, kept in a folder
fd_top:   .res 1
fd_vf:    .res 1
fd_name:  .res NAME_LEN+1       ; the folder's label (0 at its end)
fd_k:     .res 1                ; (fd_filter) folders passed
fd_in:    .res 1                ;  the folder the files are in (0 none)
fd_n:     .res 1                ; the files kept in fd_all
fd_opn:   .res NDRV*2           ; each drive's open fake folders: bits, 1-16
fd_nch:   .res 1                ; (fd_filter) the files shown in open ones
fd_fn:    .res 16               ;  each folder's files (1-16)
fd_cur:   .res 1
fd_m:     .res 1                ; (fd_bit) the mask
fd_mode:  .res 1                ; (k_fold) 1 open, 2 close, 3 either
dl_w:     .res 1                ; (draw_list) the name's width
nb_end:   .res 1
nt_lo:    .res 1
nt_hi:    .res 1
f_blk_lo: .res MAX_FILES
f_blk_hi: .res MAX_FILES
f_len:    .res MAX_FILES
f_type:   .res MAX_FILES        ; the type's three letters
f_type1:  .res MAX_FILES
f_type2:  .res MAX_FILES
f_flag:   .res MAX_FILES        ; "*" not closed, "<" locked
f_names:  .res MAX_FILES*NAME_LEN
na_t:     .res 2

        .segment "HIBSS"        ; after HICODE, to FX_BUF (mb64.cfg)
        .if MB_TURBO
tb_save: .res ISAVE+2-IOPEN     ; the KERNAL's vectors as tb_hook found them
        .endif
fd_all:   .res FD_ALL           ; the whole list read (fd_save)
f_ind:    .res MAX_FILES        ; (fd_filter) a fake folder ($80 + its
                                ;  number), a file of an open one (its
                                ;  number), 0; cleared by read_dir
nav_rb:   .res 4*NAMEW          ; the top's name, when gone down from it
                                ;  (0.78: from BSS, ubench's was full)
nav_r = nav_rb - 8*NAMEW
