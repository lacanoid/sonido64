; ===========================================================================
; diskutil - DISK UTILITY, the disk app (docs/DISKUTIL.md; the user,
; 2026-12-19: "some kind of GUI "disk utility" would be nice. see also DUP,
; there is a lot of disk stuff there already."): DUP's engine
; (common/dupcore.inc) with a window around it, as the Mac's Disk Utility.
;
;   DISKUTIL              from a shell or BASIC; no arguments
;
; The window: the drives 8-11 on the left, each one's kind as it says
; (common/drive_id.inc); the chosen drive's disk on the right (DUP INFO's
; numbers, a bar, a map of the BAM, BOOT, the undo copy); FIRST AID (DUP
; CHECK and more) and its repairs; LABEL, FORMAT, VALIDATE, UNDO: each
; asked in a box naming the drive and the disk, the undo copy first
; (dupcore's undo_keep: the REU). DIR, the directory's window:
; diskutil_dir.inc. PROFILE, what the drive understands (DU_PROFILE = 1):
; diskutil_prof.inc. Built with DEV=1, PROBE: DRVPROBE's checks
; (common/drvprobe.inc) on the chosen drive, in the ROM font.
;
; Keys: CRSR up/down or 8 9 0 1 the drive; D or RETURN its directory, A
; FIRST AID, I INFO again, L LABEL, F FORMAT, U UNDO, V VALIDATE, B
; BOOTBLOCK (diskutil_boot.inc), P PROFILE,
; R ask again (a disk was changed), X PROBE (DEV); SHIFT + RETURN or the
; right button the menu; Q, RUN/STOP, C= + Q or the close box quit.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .import __OVL_LOAD__, __OVL_RUN__, __OVL_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md), the mac64 look
        .include "font.inc"     ; (fcode; glyphs.inc)
ULT_XDOS = 1                    ; (xcall: rx_put, the undo copy)
        .include "ultapi.inc"
        .include "devset.inc"   ; DEVBUILD: make DEV=1 (PROBE)
.if .xmatch(DEVBUILD, "1")
DU_PROBE = 1
.endif
        .include "duprof.inc"   ; DUPROFILE: make DU_PROFILE=0: no PROFILE
.if .xmatch(DUPROFILE, "1")
DU_PROFILE = 1
.else
DU_PROFILE = 0
.endif
.ifdef DU_PROBE
        .import __OVP_LOAD__, __OVP_RUN__, __OVP_SIZE__
        .include "caps.inc"
        .include "release.inc"  ; (the report's name)
US_HAVEREL = 1
DP_RPT     = $8900              ; drvprobe.inc's report, its LOAD and SAVE
DP_RPT_END = $A100              ;  buffer: over the disk's blocks (read
DP_BUF     = $A100              ;  again after it)
DP_BUF_END = $C000
DP_TMPBLK  = 31                 ; (PROBE.TMP's blocks: DP_BUF's room)
.endif

.define DU_VERSION "0.05"

        .segment "BSS"          ; (first in BSS, below FB_MOD: the IRQ counts
fcount: .res 1                  ;  on while FBLINE is at $C100-$CBFF)
        .assert fcount < $C100, lderror, "fcount in FBLINE's place"
        .segment "CODE"

.macro dlgs s                   ; a line of a box (dlg)
        jsr dlg_s
        .byte s, 0
.endmacro

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_IRR    = $D019
VIC_IMR    = $D01A
VIC_BORDER = $D020
VIC_BG0    = $D021
TB_REG     = $D031              ; the U64's turbo (turbo.inc's; 0: 1 MHz)
CIA1_PRA   = $DC00              ; (ports.inc: CIA1_PRB)
CIA1_ICR   = $DC0D
SPR_DATA   = $27C0              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a paper cell
IRQ_LINE   = 251                ; below the text (PAL and NTSC)
ROM_MEMSETUP = $15              ; $D018: the ROM font, upper case (PROBE)

KEY_RETURN = $0D
KEY_MENU   = $8D                ; SHIFT + RETURN: the menu
KEY_STOP   = $03
KEY_UP     = $91
KEY_DOWN   = $11
KEY_BACK   = $5F                ; <-
KEY_CBM_Q  = $AB                ; C= + Q, as GETIN gives it
KEY_CLOSE  = $FF                ; (the close box, the menu's QUIT)
KEY_F3     = $86                ; a page up, down
KEY_F5     = $87
KEY_RIGHT  = $1D
KEY_LEFT   = $9D
KEY_HOME   = $13
KEY_DEL    = $14
KEY_RMENU  = $FE                ; (the right button: the menu at the pointer)

HEAD_ROW = 1                    ; the header: DRIVES, the chosen disk
LST_ROW  = 3                    ; the drive list, rows 3-6, columns 0-10
LST_W    = 11
PAN_COL  = 13                   ; the panel, columns 13-39
PAN_ROW  = 3                    ;  rows 3-20
PAN_W    = 27
AID_ROW  = 5                    ; FIRST AID's findings, rows 5-20
AID_ROWS = 14
MAP_ROW  = 13                   ; the BAM's map, 20 tracks a row
MAP_COL  = 17
BAR_ROW  = 20                   ; the buttons, two rows
BAR2_ROW = 22
DLG_C    = 1                    ; a box: columns 1-38
DLG_W    = 38
DBL_T    = 25                   ; a double click's frames
ASK_ROW  = 23                   ; a question, a name typed
STA_ROW  = 24                   ; the status line
NDRV     = 4

; the findings (out): lines of PAN_W characters
LOG_N    = 32
LOG_W    = PAN_W

LF_DAT  = 2                     ; dupcore's: the data channel "#"
LF_DAT2 = 3
LF_CMD  = 15                    ; the command channels
LF_CMD2 = 14
LF_DIR  = 4                     ; a directory's header (dir_head)
DI_LF   = 15                    ; (drive_id.inc)

NM_MAX  = 19                    ; a name typed: 16, ",", the ID

        .segment "ZPX": zeropage ; $57-$6E
bp:     .res 2                  ; (dupcore.inc) a block's buffer
p1:     .res 2                  ;  entries
p2:     .res 2
np:     .res 2                  ;  a name (fakedir.inc's FD_P); the BAM
FD_P = np
op:     .res 2                  ;  in ORD
oq:     .res 2
cp:     .res 2                  ; a text
dp:     .res 2                  ; the screen
ep:     .res 2                  ;  and its colour RAM
pu_zp:  .res 6                  ; (popup.inc)
BITS = $68                      ; BASIC's (docs/ROM.md): ep+1 here
PU_ZP = pu_zp
FR_ZP = dp                      ; (frame.inc: dp, ep)

        .segment "LOADADDR"
        .word $0801

        .include "diskutil.r64.inc"     ; (its resource lines: DISKUTIL.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIGKXH #TBERI"

        .segment "CODE"

start:
        lda #<__BSS_RUN__       ; the variables 0
        sta cp
        lda #>__BSS_RUN__
        sta cp+1
        ldx #>__BSS_SIZE__+1
        ldy #0
        tya
:       sta (cp),y
        iny
        bne :-
        inc cp+1
        dex
        bne :-
        jsr sys_init            ; (app.inc: the machine kept)
        lda #$36                ; BASIC's ROM out: the disk's blocks there
        sta R6510               ;  (sys_quit puts it back)
        jsr fc_find             ; (the file API: xdos64's, else the stub)
        jsr ovl_move            ; the overlay to its place
        jsr ovl_keep            ; (an REU: the overlay kept in it)
        lda FA                  ; the drive we came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta ld_drive
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        sta VIC_SPREN
        sta pu_hook+1           ; (popup.inc: no hook)
        jsr gui_on
        jsr irq_on
        lda fcount
:       cmp fcount
        beq :-
        jsr mouse_init
        jsr draw_screen
        jsr scan                ; the drives, the chosen one read

; the main loop, once a frame: the mouse, the keys, the message's time,
; the disk read a moment after the drive was chosen (rd_wait: CRSR past a
; drive does not wait for it)
loop:   jsr wait_frame
        jsr msg_tick
        lda rd_wait
        beq :+
        dec rd_wait
        bne :+
        jsr read_panel
        jmp loop
:       jsr ui_frame
        bcs @k
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
@k:     jsr do_key
        jmp loop

; do_key: the key A, in the window shown (wmode)
do_key: sta dk_k
        lda wmode
        cmp #1
        bne :+
        lda dk_k
        jsr dw_key              ; (an entry being moved)
        bcs @r
:       lda dk_k
        ldy wmode
        ldx key_end,y
:       cmp keys,x
        beq @do
        dex
        txa                     ; (A lost: kept in dk_k)
        cmp key_beg,y
        bmi @r
        lda dk_k
        jmp :-
@do:    txa
        asl a
        tax
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
@r:     rts

k_up:   ldx cur
        dex
        bpl go_drv
        ldx #NDRV-1
        bne go_drv
k_down: ldx cur
        inx
        cpx #NDRV
        bcc go_drv
        ldx #0
        beq go_drv
k_d8:   ldx #0
        .byte $2C
k_d9:   ldx #1
        .byte $2C
k_d10:  ldx #2
        .byte $2C
k_d11:  ldx #3
go_drv: stx cur
        lda #0
        sta pmode
        sta pstate
        jsr set_drv
        ldx cur
        lda dr_kind,x
        beq :+
        lda #4                  ; (to be read)
        sta pstate
:       jsr draw_main
        lda #1
        ldx cur
        ldy dr_kind,x
        beq :+
        lda #15
:       sta rd_wait
        rts

k_info: lda #0
        sta pmode
        jmp read_panel
k_scan: lda #0
        sta pmode
        jmp scan

; need_disk: before an action: a drive just chosen is read now; A pstate
need_disk:
        lda rd_wait
        beq :+
        jsr read_panel
:       lda pstate
        rts

k_quit: jsr dw_leave            ; (changes not written: asked)
        bcc quit
        rts
quit:
        jsr dr_back             ; (a 1571 back as it was)
        lda #0                  ; BASIC's BITS (ep+1 here) 0 again, as
        sta BITS                ;  FADD and LOAD's numbers need it
        jmp sys_quit

; gui_on: our font and colours (again after PROBE's ROM screen)
gui_on: lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        lda #40                 ; (putc: no clipping)
        sta clip
        rts

; ---------------------------------------------------------------------------
; Frames: the IRQ counts them (as NETWORK's)

wait_frame:
        lda fcount
:       cmp fcount
        beq :-
        rts

irq_on: sei
        lda #$7F                ; CIA 1's timer IRQ off: the raster drives
        sta CIA1_ICR            ;  the keyboard scan and the clock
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

irq:    lda #1
        sta VIC_IRR             ; acknowledged
        inc fcount
        jsr UDTIM               ; the clock (and the STOP flag)
        lda #$FF                ; anything pressed in port 1 (the mouse's
        sta CIA1_PRA            ;  buttons, a joystick)? It would read as
        lda CIA1_PRB            ;  keys: no keyboard scan this frame
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F                ; port 1 for the POT registers
        sta CIA1_PRA
        lda CIA1_ICR
        pla                     ; as the KERNAL's IRQ ends
        tay
        pla
        tax
        pla
        rti

; ---------------------------------------------------------------------------
; The mouse, once a frame: the pointer moved; carry set and A a key when
; something was clicked (a button's key, a drive's, KEY_CLOSE, KEY_RMENU);
; mb_yes set when the click was on a question's YES

mouse_mv:
        jsr read_ports
        jsr joy_keys
        lda in_potx
        ldy mx_old
        jsr mdelta
        sty mx_old
        sta mdx
        lda in_poty
        ldy my_old
        jsr mdelta
        sty my_old
        eor #$FF
        clc
        adc #1
        sta mdy
        ora mdx
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:  lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jsr pointer_pos
@still: rts

ui_frame:
        jsr mouse_mv
        jsr dw_wheel
        lda mouse_on
        bne :+
        clc
        rts
:       lda in_p1               ; the right button pressed: the menu
        and #MB_RIGHT
        tax
        eor rb_prev
        stx rb_prev
        beq @lb
        txa
        beq @lb
        jsr mouse_cell
        lda #KEY_RMENU
        sec
        rts
@lb:    lda in_p1               ; the left button pressed
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @no
        txa
        beq @no
        jsr mouse_cell
        jmp click
@no:    clc
        rts

; click: the left button at mc_row, mc_col: carry set and A its key
click:  lda dl_on               ; a box: its buttons alone
        beq :+
        lda mc_row
        cmp ask_row
        bne @no0
        ldx mc_col
        lda ask_key,x
        beq @no0
        sec
        rts
@no0:   clc
        rts
:       lda mc_row
        bne @rows
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
@rows:  ldx mc_col
        ldy wmode
        beq @main
        dey
        bne @back
        jmp dw_click            ; (the directory's window)
@back:  cmp #HEAD_ROW           ; (PROFILE's: its back button, its own)
        bne :+
        cpx #7
        bcs @no
        lda #KEY_BACK
@key:   sec
        rts
:
.if DU_PROFILE
        jmp pf_click
.else
        bne @no
.endif
@main:  cmp #BAR_ROW
        bne :+
        lda bar_key,x           ; a button (0: none)
        bne @key
        beq @no
:       cmp #BAR2_ROW
        bne :+
        lda bar_key+40,x
        bne @key
        beq @no
:       sec
        sbc #LST_ROW
        bcc @no
        cmp #NDRV
        bcs @no
        cpx #LST_W
        bcs @no
        clc
        adc #'8'                ; '8', '9', ':', ';': the keys 8 9 0 1
        cmp #':'
        bcc @key
        sbc #':'-'0'
        bne @key                ; (always)
@no:    clc
        rts

; ---------------------------------------------------------------------------
; The menu (popup.inc): the right button at the pointer, SHIFT + RETURN
; under the button bar's start

menu_ptr:
        lda wmode               ; (a row under the pointer: chosen first)
        cmp #1
        bne :+
        jsr dw_point
:       lda #MB_RIGHT
        sta pu_btn
        jsr mn_which
        ldy #$FF
        jsr popup_ptr
        jmp mn_done
menu_key:
        lda #0
        sta pu_btn
        lda #PAN_ROW
        sta pu_r
        lda #1
        sta pu_c
        jsr mn_which
        ldy #0
        jsr popup
mn_done:
        jsr pu_done
        bcs @r
        tax
        lda mn_act,x
        ldy wmode
        beq :+
        lda mn_act2,x
:       jmp do_key
@r:     rts
mn_which:
        lda #<mn_data
        ldx #>mn_data
        ldy wmode
        beq :+
        lda #<mn_data2
        ldx #>mn_data2
:       rts
; pu_done: after a menu: the buttons as they are now (A, carry kept)
pu_done:
        php
        tax
        lda in_p1
        and #MB_LEFT
        sta mb_prev
        lda in_p1
        and #MB_RIGHT
        sta rb_prev
        txa
        plp
        rts

pu_tick:
        jsr wait_frame
        jsr mouse_mv
        lda in_p1
        and #MB_LEFT|MB_RIGHT
        beq :+
        lda #0
        sta NDX
:       rts

; ---------------------------------------------------------------------------
; The drives: each one's kind (drive_id.inc), the chosen one read

; scan: R: every drive asked again, the chosen one (the one we came from,
; else the first there, else 8) read
scan:   lda #<txt_asking
        ldy #>txt_asking
        jsr smsg_now
        jsr bus_on
        ldx #0
@d:     stx di_i
                txa
        clc
        adc #8
        jsr di_id
        ldx di_i
        lda di_kind
        sta dr_kind,x
        lda di_len
        cmp #DI_MAX+1
        bcc :+
        lda #DI_MAX
        sta di_len
:       sta dr_len,x
        lda dr_off,x
        tay
        ldx #0
:       cpx di_len
        bcs :+
        lda di_txt,x
        sta dr_txt,y
        iny
        inx
        bne :-
:       ldx di_i
        inx
        cpx #NDRV
        bcc @d
        jsr bus_off
        lda scanned             ; the first time: the drive to start on
        bne @list
        inc scanned
        lda ld_drive
        sec
        sbc #8
        cmp #NDRV
        bcs @first
        tax
        lda dr_kind,x
        bne @set
@first: ldx #0
:       lda dr_kind,x
        bne @set
        inx
        cpx #NDRV
        bcc :-
        ldx #0
@set:   stx cur
@list:  lda #0
        sta pmode
        ; (falls into read_panel)

; read_panel: the chosen drive's disk read (pstate), the window drawn
read_panel:
        lda #0
        sta rd_wait
        sta pstate
        sta pundo
        sta pparts
        jsr set_drv
        lda dr_kind,x
        beq @draw               ; (no drive)
        lda #4                  ; (nothing old shown while it reads)
        sta pstate
        jsr draw_main
        lda #<txt_reading
        ldy #>txt_reading
        jsr smsg_now
        jsr log_clear
        jsr cbm_ok              ; its blocks (U1), when it may have them
        bcs @head
        lda #<rd_cbm
        ldx #>rd_cbm
        jsr act
        lda #1
        bcc @st
        lda stop_f              ; (RUN/STOP: no more tries)
        bne @none
        ldx #0                  ; no disk in it (74): that is the answer
        jsr lg_at
        ldy #0
        lda (cp),y
        cmp #'7'
        bne @head
        iny
        lda (cp),y
        cmp #'4'
        beq @none
@head:  jsr log_clear           ; else (or not a CBM disk) the directory's
        lda #<dir_head          ;  header and blocks free
        ldx #>dir_head
        jsr act
        lda #2
        bcc @st
@none:  lda #3                  ; nothing read: the drive's answer
@st:    sta pstate
@draw:  jsr draw_main
        jmp status_back

; set_drv: udrv the chosen drive; X = cur
set_drv:
        ldx cur
        txa
        clc
        adc #8
        sta udrv
        rts

; cbm_ok: carry clear when the drive's blocks may be asked for (U1): a
; 1541, 1571, 1581, one that did not say what it is, or (PROFILE) one
; that answered U1
cbm_ok: ldx cur
.if DU_PROFILE
        lda pf_u1,x             ; (1 yes, 2 no)
        beq :+
        lsr a                   ; (carry: yes)
        lda #0
        bcs @y
        sec
        rts
@y:     clc
        rts
:
.endif
        lda dr_kind,x
        cmp #DK_OTHER
        beq fk_y
; fmt_ok: carry clear on a 1541, 1571 or 1581
fmt_ok: ldx cur
        lda dr_kind,x
        cmp #DK_1541
        bcc fk_n
        cmp #DK_1581+1
        rts
fk_y:   clc
        rts
fk_n:   sec
        rts

; rd_cbm: the disk (dupcore: prep_dir) and its numbers, as DUP INFO's;
; the BAM's tracks into pmap
rd_cbm: jsr prep
        ldx cur                 ; a 1571 starts as a 1541 on a C64, and
        lda dr_kind,x           ;  reads one side: both for a disk of two
        cmp #DK_1571
        bne @k
        lda kind
        cmp #1
        bne @k
        lda HDR+3
        bpl @k
        lda dr_m1,x
        bne @k
        inc dr_m1,x
        jsr shut_dat            ; (the switch closes the drive's channels)
        ldx #c_m1-t_cmds
        jsr sendt
        jsr open_dat
        jsr detect
        jsr chk
@k:     jsr rd_dir
        ldx #17
:       lda cn,x
        sta pcn,x
        dex
        bpl :-
        lda kind
        sta pkind
        lda noff
        clc
        adc #$15
        tax
        lda HDR,x
        sta pdos
        lda HDR+1,x
        sta pdos+1
        jsr free_n
        lda n24
        sta pfree
        lda n24+1
        sta pfree+1
        lda nblk
        sta pnblk
        jsr n_empty
        lda n24
        sta pefree
        lda n24+1
        sta pefree+1
        lda maxtrk
        sta pmaxt
        lda dtrk
        sta pdtrk
        lda #0                  ; each track: its free blocks; the total
        sta ptotal
        sta ptotal+1
        sta bs
        lda #1
        sta bt
@t:     jsr t_free
        ldx bt
        sta pmap-1,x
        lda bt                  ; (the DOS's total: not the directory's
        cmp dtrk                ;  track, nor a 1571's 53)
        beq @nx
        cmp #53
        bne :+
        ldx kind
        cpx #2
        beq @nx
:       lda bt
        jsr spt
        clc
        adc ptotal
        sta ptotal
        bcc @nx
        inc ptotal+1
@nx:    inc bt
        lda maxtrk
        cmp bt
        bcs @t
        jsr undo_look
                                ; (on to rd_boot)
; rd_boot: track 1, sector 0, the C128's boot block (the user: "disk
; utility should probably indicate if there is c128/run64 bootblock"):
; pboot 0 none, 1 "CBM" (its message in pbname), 2 run64's own (its loader,
; data/boot: JMP $0B22 at 14, and the message RUN64), 3 its loader for
; another program (BOOTBLOCK's: its name in pbname), 4 for the first; pbn: how many
; blocks follow it on track 1; read only
rd_boot:
        lda #0
        sta pboot
        sta pbnl
        lda #1
        sta bt
        lda #0
        sta bs
        lda #>BLK
        jsr bp_set
        jsr rd_blk
        bcs @r                  ; (an error: none)
        ldx #2
:       lda BLK,x
        cmp bb_cbm,x
        bne @r
        dex
        bpl :-
        inc pboot
        ldx #0                  ; its message: to a 0, 16 at most
:       lda BLK+7,x
        beq :+
        sta pbname,x
        inx
        cpx #16
        bcc :-
:       stx pbnl
        lda BLK+6
        cmp #20                 ; (track 1's, 21 at least)
        bcc :+
        lda #0
:       sta pbn
        ldx #2                  ; run64's loader?
:       lda BLK+14,x
        cmp bo_s0+14,x
        bne @r
        dex
        bpl :-
        inc pboot
        ldx #4
:       lda BLK+7,x
        cmp bo_s0+7,x
        bne :+
        dex
        bpl :-
        rts
:       inc pboot
        ldx #0
        lda BLK+21              ; (":*")
        cmp #':'
        bne :+
        inc pboot
:       lda BLK+21,x
        beq :+
        sta pbname,x
        inx
        cpx #13
        bcc :-
:       stx pbnl
@r:     rts

; rd_dir: the directory (after prep) into ENT, in its order, the used
; entries first; its blocks' sums (dw_sum: a disk changed meanwhile is
; found out before a write)
rd_dir: lda #0
        sta ent_ok
        jsr dir_load
        jsr ord_used
        ldx #0
:       cpx nblk
        bcs :+
        txa
        clc
        adc #>ENT
        jsr pg_sum
        sta sum_lo,x
        tya
        sta sum_hi,x
        inx
        bne :-
:       lda #1
        sta ent_ok
        rts

; pg_sum: page A's sum (A low, Y high), the entries' first two bytes (the
; link, our flags) left out; X kept
pg_sum: sta bp+1
        lda #0
        sta bp
        sta ps_v
        sta ps_v+1
        ldy #2
@l:     lda ps_v+1              ; (turned a bit, added)
        asl a
        lda ps_v
        rol a
        rol ps_v+1
        clc
        adc (bp),y
        sta ps_v
        bcc :+
        inc ps_v+1
:       iny
        beq @e
        tya
        and #$1F
        bne @l
        iny
        iny
        bne @l
@e:     lda ps_v
        ldy ps_v+1
        rts

; undo_look: is the undo copy this disk's? pundo 0 no, 1 yes, 2 no REU
; (or no xdos64); the copy is looked at in UB (the disk's blocks stay)
undo_look:
        lda #2
        sta pundo
        jsr rx_ok
        bne @r
        lda #0
        sta pundo
        jsr uk_name
        jsr uk_mark
        xcall "rx_get"
        bcs @r
        lda UB
        cmp #'D'
        bne @r
        lda UB+1
        cmp #'U'
        bne @r
        lda UB+2
        cmp #1
        bne @r
        lda UB+U_KIND
        cmp kind
        bne @r
        ldx #>UB
        jsr un_same
        bcs @r
        lda #1
        sta pundo
@r:     rts

; un_same: carry clear when the copy at page X is of the disk pcn: the
; same name and ID, or our last write (lw_cn, on this drive) changed them
un_same:
        stx np+1
        lda #U_CN
        sta np
        ldy #17
:       lda (np),y
        cmp pcn,y
        bne @lw
        dey
        bpl :-
        clc
        rts
@lw:    lda lw_drv
        cmp udrv
        bne @no
        ldy #17
:       lda lw_cn,y
        cmp pcn,y
        bne @no
        dey
        bpl :-
        clc
        rts
@no:    sec
        rts

; t_free: track bt's free blocks, as free_n counts them (A)
t_free: jsr bam_at
        lda kind
        cmp #2
        bne @m
        lda bt
        cmp #36
        bcc @m
        adc #$DD-36-1           ; 1571's side 2: its counts at 18,0 $DD
        tax
        lda BAM,x
        rts
@m:     lda np                  ; the count: the byte before the bits
        bne :+
        dec np+1
:       dec np
        ldy #0
        lda (np),y
        rts

; dir_head: a drive with no CBM blocks (or a disk that is not one): its
; directory's header and blocks free (diskutil_dir.inc's reader), of a
; directory of no files ($0: and a name no file has); its partition (G-P)
dir_head:
        jsr dd_chan
        lda #txt_dir_len
        ldx #<txt_dir
        ldy #>txt_dir
        jsr dd_open
@l:     jsr fdr_next
        bcs @e
        lda fdr_rec+DE_KIND
        cmp #DEK_FREE
        beq @free
        cmp #DEK_HEAD
        bne @l
        jsr dd_name             ; the header: its name and ID
        jmp @l
@free:  jsr dd_free
        jsr dd_shut
        jmp dd_part
@e:     jsr dd_shut             ; (its answer; else no BLOCKS FREE line)
        ldx #t_nodir-t_msg
        jsr msg
        jmp abort

; ---------------------------------------------------------------------------
; The overlay (diskutil.cfg): the directory's window, FIRST AID, PROFILE at
; $6000, where the undo copy goes too (DUP's place). With an REU the
; overlay is kept in it (DU.OVL) and act brings it back after an undo
; copy came over it; without one no undo copy is made, and it stays

.macro ov_to load, size, run    ; an overlay copied, for ov_copy
        lda #>size+1
        sta tmp
        lda #<load
        sta cp
        lda #<run
        sta dp
        lda #>load+>size
        sta cp+1
        lda #>run+>size
        sta dp+1
.endmacro

ovl_move:
.ifdef DU_PROBE                 ; (PROBE lies before it in the file: this one
        ov_to __OVL_LOAD__, __OVL_SIZE__, ENT   ; out of its way, PROBE to
        jsr ov_copy             ;  their place and into the REU, this one back)
        ov_to __OVP_LOAD__, __OVP_SIZE__, __OVL_RUN__
        jsr ov_copy
        jsr rx_ok
        bne :+
        jsr ovp_name
        xcall "rx_put"
        lda #0
        rol a
        eor #1
        sta pr_ok
:       ov_to ENT, __OVL_SIZE__, __OVL_RUN__
.else
        ov_to __OVL_LOAD__, __OVL_SIZE__, __OVL_RUN__
.endif
        ; (falls into ov_copy)
; ov_copy: tmp pages from cp to dp, the last first (cp, dp: the last's)
ov_copy:
        ldy #0
@p:     dey
        lda (cp),y
        sta (dp),y
        tya
        bne @p
        dec cp+1
        dec dp+1
        dec tmp
        bne @p
        rts

; ovl_keep: the overlay kept in the REU; no room there: no undo copies
; (uk_off), or it would be lost
ovl_keep:
        jsr rx_ok
        bne @r
        jsr ov_name
        xcall "rx_put"
        lda #0
        rol a
        sta uk_off
@r:     rts
; ovl_in: it back, after UB was used
ovl_in: lda ov_out
        beq :+
        jsr ov_name
        xcall "rx_get"
        lda #0
        sta ov_out
:       rts
.ifdef DU_PROBE
ovp_name:
        jsr ov_name
        lda #'P'                ; DU.OVP
        sta rx_name+5
        lda #<(__OVP_RUN__+__OVP_SIZE__)
        sta rx_end
        lda #>(__OVP_RUN__+__OVP_SIZE__)
        sta rx_end+1
        rts
.endif
ov_name:
        ldx #5
:       lda t_ovname,x
        sta rx_name,x
        dex
        bpl :-
        lda #6
        sta rx_nlen
        lda #<__OVL_RUN__
        sta rx_start
        lda #>__OVL_RUN__
        sta rx_start+1
        lda #<(__OVL_RUN__+__OVL_SIZE__)
        sta rx_end
        lda #>(__OVL_RUN__+__OVL_SIZE__)
        sta rx_end+1
        rts

; ---------------------------------------------------------------------------
; Doing: an action of dupcore's, its text (out) into the findings; abort
; and stopped come back from any depth, the channels closed

; act: the routine at A/X; carry set when it aborted. The bus at 1 MHz
; meanwhile (a U64's turbo: common/turbo.inc), the pointer busy
act:    sta act_v
        stx act_v+1
        lda #0
        sta stop_f
        sta wa_x
        tsx
        stx act_sp
        jsr bus_on
        jsr act_go
        clc
act_end:
        php
        jsr close_all
        jsr bus_off
        jsr ovl_in
        plp
        rts
act_go: jmp (act_v)

abort:  ldx act_sp
        txs
        sec
        bcs act_end

stopped:
        inc stop_f
        jsr CLRCHN
        ldx #t_stop-t_msg
        jsr msg
        jmp abort

bus_on: lda TB_REG
        sta tb_sp
        lda #0
        sta TB_REG
        jmp busy_on
bus_off:
        lda tb_sp
        sta TB_REG
        jsr busy_off
        lda stop_f              ; RUN/STOP stopped it: let go, not a key
        beq @r                  ;  that quits too
:       jsr STOP
        beq :-
        lda #0
        sta NDX
@r:     rts

; dc_hook: (dupcore, before each block) which one, on the status line
dc_hook:
        lda dl_on
        bne @r
        ldx #STA_ROW
        ldy #30
        jsr at
        lda #COL_EDIT
        sta pcol
        lda #'T'
        jsr putch
        lda bt
        jsr pn3
        lda #' '
        jsr putch
        lda #'S'
        jsr putch
        lda bs
        jmp pn3
@r:     rts
; pn3: A right-aligned in 3 columns
pn3:    ldx #0
        ldy #3
; pnr: A/X right-aligned in Y columns
pnr:    sty pn_w
        sta pn_v
        stx pn_v+1
        ldy #1
@c:     lda pn_v                ; how many digits
        cmp pn_10-1,y
        lda pn_v+1
        sbc pn_10h-1,y
        bcc @n
        iny
        cpy #5
        bne @c
@n:     sty pn_n
:       lda pn_n
        cmp pn_w
        bcs :+
        lda #' '
        jsr putch
        inc pn_n
        bne :-
:       lda pn_v
        ldx pn_v+1
        jmp pnum

close_all:
        jsr CLRCHN
        lda #LF_DAT
        jsr CLOSE
        lda #LF_DAT2
        jsr CLOSE
        lda #LF_CMD2
        jsr CLOSE
        lda #LF_DIR
        jsr CLOSE
        lda #LF_CMD
        jmp CLOSE

; ask: (dir_save's, before its first write: asked before it here)
ask:    rts
; uk_mark: (dupcore's, before UB is used) the overlay is to be brought back
uk_mark:
        lda #1
        sta ov_out
        rts
; uk_fail: (undo_keep's) the REU has no room: nothing is written
uk_fail:
        ldx #t_ukf-t_msg
        jsr msg
        jmp abort

; msg: the text at t_msg + X out (dosch.inc's ?NO DRIVE too)
msg:    lda t_msg,x
        beq :+
        jsr out
        inx
        bne msg
:       rts
msg2:   lda t_msg2,x
        beq :+
        jsr out
        inx
        bne msg2
:       rts

; ---------------------------------------------------------------------------
; The findings: what dupcore prints, in lines of LOG_W (a long line broken
; at its last space)

log_clear:
        lda #0
        sta lg_ln
        sta lg_col
        tax
        jmp lg_blank

; out: A into the findings (RETURN: a new line); A, X, Y kept
out:    sta lg_a
        stx lg_x
        sty lg_y
        cmp #$0D
        bne :+
        jsr lg_nl
        jmp @r
:       lda lg_col
        cmp #LOG_W
        bcc :+
        jsr lg_wrap
:       ldx lg_ln
        jsr lg_at
        ldy lg_col
        lda lg_a
        and #$7F                ; (a shifted space: a space)
        sta (cp),y
        inc lg_col
@r:     lda lg_a
        ldx lg_x
        ldy lg_y
        rts

; lg_nl: the next line (the last one again when they are all used)
lg_nl:  lda #0
        sta lg_col
        ldx lg_ln
        cpx #LOG_N-1
        bcs :+
        inx
        stx lg_ln
:       ; (falls into lg_blank)
; lg_blank: line X spaces
lg_blank:
        jsr lg_at
        ldy #LOG_W-1
        lda #' '
:       sta (cp),y
        dey
        bpl :-
        rts

; lg_wrap: the line full: what is after its last space to a new one
lg_wrap:
        ldx lg_ln
        jsr lg_at
        ldy #LOG_W-1
:       lda (cp),y
        cmp #' '
        beq :+
        dey
        bne :-
        jmp lg_nl               ; (no space: broken where it is)
:       sty lg_sp
        lda cp                  ; (the old line's place)
        sta dp
        lda cp+1
        sta dp+1
        jsr lg_nl
        ldx lg_ln
        jsr lg_at
        ldy lg_sp
@m:     iny
        cpy #LOG_W
        bcs @r
        lda (dp),y
        pha
        lda #' '
        sta (dp),y
        tya
        sec
        sbc lg_sp
        sty lg_sp2
        tay
        dey
        pla
        sta (cp),y
        inc lg_col
        ldy lg_sp2
        bne @m
@r:     rts

; lg_at: cp = line X's place (X kept)
lg_at:  lda #<lg_buf
        sta cp
        lda #>lg_buf
        sta cp+1
        txa
        beq @r
        pha
:       lda cp
        clc
        adc #LOG_W
        sta cp
        bcc :+
        inc cp+1
:       dex
        bne :--
        pla
        tax
@r:     rts

; lg_lines: the lines written (A)
lg_lines:
        lda lg_ln
        ldx lg_col
        beq :+
        clc
        adc #1
:       rts

; lg_last: cp = the last line written
lg_last:
        jsr lg_lines
        tax
        beq :+
        dex
:       jmp lg_at

; pr_line: line at cp (LOG_W, trailing spaces cut) on the screen
pr_line:
        ldy #LOG_W
:       dey
        bmi @r
        lda (cp),y
        cmp #' '
        beq :-
        iny
        sty pl_n
        ldy #0
:       lda (cp),y
        jsr putch
        iny
        cpy pl_n
        bcc :-
@r:     rts

; ---------------------------------------------------------------------------
; FIRST AID: DUP CHECK's tests and ours, read only; the findings in the
; panel, the repairs as buttons under them (each asked)

        .segment "OVL"
k_aid:  lda pmode               ; (again: INFO back)
        beq :+
        lda #0
        sta pmode
        jsr draw_main
        jmp status_back
:       jsr need_cbm
        bcs ai_r
ai_run: lda #<txt_check
        ldy #>txt_check
        jsr smsg_now
        jsr log_clear
        lda #0
        sta ai_rep
        lda #<ck_go
        ldx #>ck_go
        jsr act
        lda #1
        sta pmode
        jsr draw_main
        jsr status_back
        lda ai_rep
        beq ai_r
        lda #<txt_canval        ; (kept on the status line)
        ldy #>txt_canval
        jmp smsg_now
ai_r:   rts
; need_cbm: a CBM disk read, else said: carry set
need_cbm:
        jsr need_disk
        cmp #1
        beq @y
        jsr need_say
        sec
        rts
@y:     clc
        rts
; need_say: why not: no drive, no disk, another kind
need_say:
        lda #<txt_nodrive
        ldy #>txt_nodrive
        ldx pstate
        beq @s
        lda #<txt_noread
        ldy #>txt_noread
        cpx #3
        beq @s
        lda #<txt_nocbm
        ldy #>txt_nocbm
@s:     jmp smsg

ck_go:  jsr prep
        jsr rd_dir
        lda #0
        sta nbad
        sta ai_nrel
        sta ai_sum
        sta ai_sum+1
        jsr p1_first
@e:     beq @done
        ldy #R_FL
        lda (p1),y
        and #F_USED
        beq @nx
        ldy #R_SIZE             ; the blocks its files say they have
        lda ai_sum
        clc
        adc (p1),y
        sta ai_sum
        iny
        lda ai_sum+1
        adc (p1),y
        sta ai_sum+1
        ldy #R_TYP
        lda (p1),y
        bmi :+                  ; not closed: a splat
        lda #2
        jsr ai_bad
        ldx #t_splat-t_msg
        jsr msg
        jsr pr_name
        jsr crlf
        ldy #R_TYP
:       lda (p1),y
        and #7
        cmp #4
        bne @nx
        inc ai_nrel
@nx:    jsr p1_next
        jmp @e
@done:  jsr free_n              ; the BAM's used against the files'
        lda ptotal
        sec
        sbc n24
        sta ai_u
        lda ptotal+1
        sbc n24+1
        sta ai_u+1
        lda pboot               ; (the boot block is in no file)
        beq :++++
        lda #1
        sta bt
        lda pbn
        sta bs
:       jsr is_free
        bne :++
        lda ai_u
        bne :+
        dec ai_u+1
:       dec ai_u
:       dec bs
        bpl :---
:       lda ai_u
        sec
        sbc ai_sum
        tax
        lda ai_u+1
        sbc ai_sum+1
        bcc @less
        bne @lost
        cpx #0
        beq @notes
@lost:  jsr ai_num              ; blocks used that no file has: lost
        ldx #t_lost-t_msg
        jmp @v
@less:  pha                     ; the files have more than the BAM says
        txa
        eor #$FF
        clc
        adc #1
        tax
        pla
        eor #$FF
        adc #0
        jsr ai_num
        ldx #t_more-t_msg
@v:     jsr msg
        lda #2
        jsr ai_bad
@notes: lda pboot
        beq :+
        ldx #t_nboot-t_msg
        jsr msg
:       jsr is_geos
        bne :+
        ldx #t_ngeos-t_msg
        jsr msg
:       lda ai_nrel
        beq :+
        jsr pr8
        ldx #t_nrel-t_msg
        jsr msg
:       lda nbad
        pha
        jsr dc_check
        pla                     ; (a directory block free in the BAM, two
        cmp nbad                ;  entries on a block: VALIDATE's too)
        beq :+
        lda ai_rep
        ora #2
        sta ai_rep
:       rts
ai_bad: ora ai_rep
        sta ai_rep
        inc nbad
        rts
; ai_num: "?" and the number X (low) A (high)
ai_num: stx n24
        sta n24+1
        lda #0
        sta n24+2
        lda #'?'
        jsr out
        jmp pr24

; is_geos: Z set on a GEOS disk ("GEOS format" at $AD in the header)
is_geos:
        ldx #3
:       lda HDR+$AD,x
        cmp bb_geos,x
        bne :+
        dex
        bpl :-
        lda #0
:       rts

        .segment "HICODE"
; need_undo: carry set, and said, when there is no undo copy to be had
; (docs/DISKUTIL.md: the directory is not written then)
need_undo:
        jsr rx_ok
        clc
        beq :+
        lda #<txt_needreu
        ldy #>txt_needreu
        jsr smsg
        sec
:       rts

; ---------------------------------------------------------------------------
; VALIDATE: the drive's V0, never unasked; the undo copy first; a boot
; block marked used again (B-A) after it

k_valid:
        jsr need_cbm
        bcs @r
        jsr need_undo
        bcs @r
        jsr log_clear
        lda #<va_go
        ldx #>va_go
        jmp write_act
@r:     rts
va_go:  jsr prep
        jsr same_disk
        jsr is_geos             ; (its lines)
        php
        lda #3
        plp
        bne :+
        lda #4
:       ldx pboot
        beq :+
        clc
        adc #2
:       ldx #dt_valid-dl_txt
        jsr dlg
        jsr dlg_disk
        dlgs "THE DRIVE MAKES THE BAM AGAIN FROM"
        dlgs "ITS FILES, OPEN FILES ARE REMOVED"
        jsr is_geos
        bne :+
        dlgs "A GEOS DISK: THIS BREAKS ITS FILES!"
:       lda pboot
        beq :+
        dlgs "THE BOOTBLOCK IS FREED, THEN MARKED"
        dlgs "AS USED AGAIN"
:       lda #<btn_valid
        ldy #>btn_valid
        jsr dlg_ask
        cmp #'V'
        beq :+
        jmp ask_no
:       jsr undo_keep
        jsr shut_dat
        ldx #c_v0-t_cmds
        jsr sendt
        jsr chk
        lda pboot
        beq :+
        jsr bt_mark
:       ldx #t_valid-t_msg2
        jmp msg2

; shut_dat: the "#" channel closed (the drive's commands want it free)
shut_dat:
        lda #1
        sta dc_dch
        lda c_dat
        jmp CLOSE

; same_disk: the disk in the drive (cn) is the one shown (pcn), else
; nothing is written
same_disk:
        ldx #17
:       lda cn,x
        cmp pcn,x
        bne @no
        dex
        bpl :-
        rts
@no:    ldx #t_other-t_msg2
        jsr msg2
        jmp abort

; ---------------------------------------------------------------------------
; UNDO: the undo copy written back, asked; the disk as it is kept first,
; so UNDO again puts it back

k_undo: lda wmode
        beq :+
        lda #<txt_noord
        ldy #>txt_noord
        ldx dw_dos
        bne @say
        lda #<txt_wfirst
        ldy #>txt_wfirst
        ldx dw_ch
        bne @say
:       jsr need_cbm
        bcs @r
        jsr need_undo
        bcs @r
        lda pundo
        bne :+
        lda #<txt_noundo
        ldy #>txt_noundo
@say:   jmp smsg
:       jsr log_clear
        lda #<un_go
        ldx #>un_go
        jmp write_act
@r:     rts
un_go:  jsr prep
        jsr same_disk
        lda #0                  ; (the copy goes over ENT)
        sta ent_ok
        jsr undo_get
        php
        jsr ovl_in              ; (the box's: over UB, RB has the copy)
        plp
        bcs @no
        lda RB+U_KIND
        cmp kind
        bne @no
        ldx #>RB
        jsr un_same
        bcc @ok
@no:    ldx #t_noun-t_msg2
        jsr msg2
        jmp abort
@ok:
        lda #5
        ldx #dt_undo-dl_txt
        jsr dlg
        jsr dlg_disk
        dlgs "THE DIRECTORY AS IT WAS KEPT BEFORE"
        dlgs "THE LAST CHANGE IS PUT BACK, OF:"
        jsr dlg_nl
        ldx #17                 ; its name then
:       lda RB+U_CN,x
        sta nw_cn,x
        dex
        bpl :-
        ldx #nw_cn-cn_base
        jsr pr_dsk
        dlgs "UNDO AGAIN PUTS THIS ONE BACK"
        lda #<btn_undo
        ldy #>btn_undo
        jsr dlg_ask
        cmp #'U'
        beq :+
        jmp ask_no
:       jsr undo_keep
        jsr undo_put
        lda pboot               ; (a boot block written since: used still)
        beq :+
        jsr bt_mark
:       ldx #t_undone-t_msg2
        jmp msg2

; ---------------------------------------------------------------------------
; LABEL: the disk renamed (its header block), asked, the undo copy first

k_label:
        jsr need_cbm
        bcs @r
        jsr nm_fill
        lda #<txt_lname
        ldy #>txt_lname
        jsr get_nid
        bcs @r
        lda nm_id               ; (no ID typed: the disk's own)
        bne :+
        lda pcn+16
        sta nw_cn+16
        lda pcn+17
        sta nw_cn+17
:       jsr log_clear
        lda #<lb_go
        ldx #>lb_go
        jmp write_act
@r:     rts

lb_go:  jsr prep                ; the disk as it is now
        jsr same_disk
        lda #2
        ldx #dt_label-dl_txt
        jsr dlg_n
        jsr dlg_disk
        jsr dlg_new
        jsr dlg_note
        lda #<btn_label
        ldy #>btn_label
        jsr dlg_ask
        cmp #'L'
        beq :+
        jmp ask_no
:       ldy noff
        ldx #0
:       lda nw_cn,x
        sta HDR,y
        iny
        inx
        cpx #16
        bcc :-
        iny
        iny
        lda nw_cn+16
        sta HDR,y
        lda nw_cn+17
        sta HDR+1,y
        jsr undo_keep           ; the directory's track kept (an REU)
        lda dtrk
        sta bt
        lda #0
        sta bs
        lda #>HDR
        jsr bp_set
        jsr wr_blk
        jsr chk
        lda #>BLK2              ; read again, compared
        jsr bp_set
        jsr rd_blk
        jsr chk
        ldx #0
:       lda HDR,x
        cmp BLK2,x
        bne @vf
        inx
        bne :-
        ldx #c_i0-t_cmds
        jsr sendt
        jsr chk
        ldx #t_named-t_msg
        jmp msg
@vf:    ldx #t_vfail-t_msg2
        jsr msg2
        jmp abort

; ---------------------------------------------------------------------------
; FORMAT: N0:NAME,ID, or QUICK (N0:NAME: the directory only, the ID kept);
; asked, the undo copy first (after a full one it is of no use: made void)

k_format:
        jsr need_disk
        jsr fmt_ok
        bcc :+
        lda #<txt_nofmt
        ldy #>txt_nofmt
        jmp smsg
:       jsr nm_fill
        lda #<txt_fname
        ldy #>txt_fname
        jsr get_nid
        bcs fm_r
        lda #0
        sta fm_quick
        lda nm_id
        bne @go
        inc fm_quick
        lda pstate              ; (no ID: only on a disk that has one)
        cmp #1
        beq @go
        lda #<txt_needid
        ldy #>txt_needid
        jmp smsg
@go:    jsr log_clear
        lda #<fm_go
        ldx #>fm_go
        jmp write_act
fm_r:   rts

fm_go:  lda udrv                ; the drive opened, its disk's name read
        sta s_drv
        ldx #0
        jsr open_dr
        jsr dname
@ask:   lda dn_ok               ; (a disk not read has nothing to keep)
        bne :+
        sta fm_quick
:       lda fm_quick
        beq :+
        lda cn+16               ; quick: the ID stays
        sta fm_id
        lda cn+17
        sta fm_id+1
        jmp :++
:       lda nw_cn+16
        sta fm_id
        lda nw_cn+17
        sta fm_id+1
:       lda #4
        ldx #dt_format-dl_txt
        jsr dlg_n
        jsr dlg_disk
        ldx #1                  ; (the new name with the ID it will have)
:       lda nw_cn+16,x
        pha
        lda fm_id,x
        sta nw_cn+16,x
        dex
        bpl :-
        jsr dlg_new
        pla
        sta nw_cn+16
        pla
        sta nw_cn+17
        dlgs "ALL FILES ON THIS DISK ARE LOST"
        lda fm_quick
        beq :+
        dlgs "QUICK: THE DIRECTORY ONLY"
        jmp :++
:       dlgs "FULL: EVERY TRACK, A MINUTE OR TWO"
:       jsr dlg_note
        lda #<btn_fmt
        ldy #>btn_fmt
        ldx dn_ok
        beq :+
        ldx nm_id               ; (no ID typed: QUICK it is)
        beq :+
        lda #<btn_fmtq
        ldy #>btn_fmtq
:       jsr dlg_ask
        cmp #'Q'
        bne :+
        lda fm_quick
        eor #1
        sta fm_quick
        jmp @ask
:       cmp #'F'
        beq :+
        jmp ask_no
:       jsr undo_keep           ; the directory's track kept (an REU)
        lda #<txt_fmtg
        ldy #>txt_fmtg
        jsr smsg_now
        jsr cb0
        ldx #c_n0-t_cmds
        jsr cbt
        ldy #0
@n:     lda nw_cn,y
        cmp #$A0
        beq :+
        jsr cbc
        iny
        cpy #16
        bcc @n
:       lda fm_quick
        bne :+
        lda #','
        jsr cbc
        lda nw_cn+16
        jsr cbc
        lda nw_cn+17
        jsr cbc
:       jsr send
        jsr chk
        lda fm_quick
        bne :+
        jsr un_void
:       ldx #t_fmtd-t_msg
        jmp msg

; un_void: the undo copy is of files that are gone: marked as none
un_void:
        lda #0
        sta lw_drv
        jsr rx_ok
        bne :+
        lda dn_ok
        beq :+
        lda #0
        sta UB+2
        jsr uk_name
        xcall "rx_put"
:       rts

; ask_no: (in an action) cancelled
ask_no: inc wa_x
        jmp abort

        .segment "CODE"
; write_act: act on A/X (a write, asked in it), then the disk read again
; and the action's last line (the drive's answer) shown; cancelled:
; nothing read. Our write is remembered (lw_cn): UNDO knows the disk again
write_act:
        jsr act
        ror wa_c                ; (bit 7: it failed)
        lda wa_x
        beq wa_done
        lda wmode               ; (UNDO's copy went over the entries)
        beq :+
        lda ent_ok
        bne :+
        jsr read_panel
        jsr dw_again
:       lda #<txt_cancel
        ldy #>txt_cancel
        jmp smsg
wa_done:
        jsr wa_keep
        lda #0
        sta pmode
        jsr read_panel
        jsr lw_set
        jsr dw_again
wa_show:
        lda #<wa_txt            ; its last line
        sta cp
        lda #>wa_txt
        sta cp+1
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #COL_EDIT
        sta pcol
        jsr pr_line
        bit wa_c                ; (an error stays until the next key)
        bpl :+
        lda #0
        sta msg_t
        rts
:       jmp msg_time
; wa_keep: the last line of the findings kept (read_panel clears them)
wa_keep:
        jsr lg_last
        ldy #LOG_W-1
:       lda (cp),y
        sta wa_txt,y
        dey
        bpl :-
        rts
; lw_set: after a write of ours that went well: the disk's name now
lw_set: bit wa_c
        bmi @r
        lda pstate
        cmp #1
        bne @r
        ldx #17
:       lda pcn,x
        sta lw_cn,x
        dex
        bpl :-
        lda udrv
        sta lw_drv
        lda pundo
        bne @r
        jsr undo_look
        jsr ovl_in
        jmp draw_main
@r:     rts

; nm_fill: the name typed starts as the disk's: NAME,ID (none read: empty)
nm_fill:
        lda #0
        sta nm_len
        lda pstate
        cmp #1
        bne @r
        ldx #0
:       lda pcn,x
        cmp #$A0
        beq :+
        sta nm_buf,x
        inx
        cpx #16
        bcc :-
:       lda #','
        sta nm_buf,x
        inx
        lda pcn+16
        sta nm_buf,x
        inx
        lda pcn+17
        sta nm_buf,x
        inx
        stx nm_len
@r:     rts

; get_nid: a disk's name typed (get_name), taken apart: nw_cn the name
; ($A0 after it) and the ID, nm_id 1 when one was typed. Carry set:
; cancelled, or not a name (said)
get_nid:
        ldx #NM_MAX
        stx le_max
        jsr get_name
        bcc :+
@can:   lda #<txt_cancel
        ldy #>txt_cancel
        jmp @say
:       ldx #15
        lda #$A0
:       sta nw_cn,x
        dex
        bpl :-
        lda #0
        sta nm_id
        ldx #0
@n:     cpx nm_len
        bcs @e
        lda nm_buf,x
        cmp #','
        beq @id
        cpx #16
        bcs @bad
        sta nw_cn,x
        inx
        bne @n
@e:     txa
        beq @can                ; (nothing typed)
        clc
        rts
@id:    txa
        beq @bad
        inx                     ; ",ID": two characters
        lda nm_buf,x
        sta nw_cn+16
        inx
        lda nm_buf,x
        sta nw_cn+17
        inx
        cpx nm_len
        bne @bad
        inc nm_id
        clc
        rts
@bad:   lda #<txt_badid
        ldy #>txt_badid
@say:   jsr smsg
        sec
        rts

; ---------------------------------------------------------------------------
; Asking: a box (frame.inc) in the middle of the window: its title VERB and
; the drive, lines of text, its buttons; a name typed on row 23

        .segment "HICODE"
; dlg_n: dlg with one line more when there is no undo copy (dlg_note)
dlg_n:  pha
        txa
        pha
        jsr rx_ok
        beq :+
        pla
        tax
        pla
        clc
        adc #1
        bne dlg
:       pla
        tax
        pla
        ; (falls into dlg)
; dlg: a box with A lines, its title the text at dl_txt + X and DRIVE n
dlg:    sta fr_h
        txa
        pha
        jsr clear_status
        pla
        tax
        ldy #0
:       lda dl_txt,x
        beq :+
        jsr asc2f
        sta dl_t,y
        iny
        inx
        bne :-
:       ldx #0
:       lda txt_dlgd,x          ; " DRIVE "
        beq :+
        jsr asc2f
        sta dl_t,y
        iny
        inx
        bne :-
:       ldx udrv
        lda #'1'
        cpx #10
        bcc :+
        jsr asc2f
        sta dl_t,y
        iny
:       lda dl_num-8,x
        jsr asc2f
        sta dl_t,y
        lda #0
        sta dl_t+1,y
        lda fr_h
        clc
        adc #5
        sta fr_h
        eor #$FF                ; (25 - its height) / 2
        sec
        adc #25
        lsr a
        sta fr_r
        clc
        adc #1
        sta dl_row
        lda #DLG_C
        sta fr_c
        lda #DLG_W
        sta fr_w
        lda #1
        sta dl_on
        lda #<dl_t
        ldx #>dl_t
        jsr frame
        inc dl_row
        lda #DLG_C+DLG_W-1
        sta clip
        rts
; dlg_s: the text after the JSR on a line (the macro dlgs)
dlg_s:  jsr dlg_nl
        pla
        sta cp
        pla
        sta cp+1
        ldy #1
:       lda (cp),y
        beq :+
        jsr putch
        iny
        bne :-
:       tya
        clc
        adc cp
        tay
        lda cp+1
        adc #0
        pha
        tya
        pha
        rts
; dlg_nl: its next line
dlg_nl: inc dl_row
        ldx dl_row
        dex
        ldy #DLG_C+1
        jsr at
        jmp paper
; dlg_disk: the disk as read just now; dlg_new: TO BE "NAME" ID
dlg_disk:
        jsr dlg_nl
        lda dn_ok
        bne :+
        lda #<txt_nonam
        ldy #>txt_nonam
        jmp pr
:       ldx #17
:       lda cn,x
        sta dl_cn,x
        dex
        bpl :-
        inx                     ; (dl_cn: 0)
        lda cn
        cmp #$A0                ; (a folder of no name: VICE's)
        bne pr_dsk
        rts
pr_dsk: lda #COL_SEL            ; (lit: what it is about)
        sta pcol
        lda #'"'
        jsr putch
        ldy #0
:       lda cn_base,x
        inx
        iny
        cmp #$A0
        beq :+
        jsr putch
:       cpy #16
        bcc :--
        lda #'"'
        jsr putch
        lda #' '
        jsr putch
        lda cn_base,x
        jsr putch
        lda cn_base+1,x
        jsr putch
        jmp paper
dlg_new:
        jsr dlg_nl
        lda #<txt_becom
        ldy #>txt_becom
        jsr pr
        ldx #nw_cn-cn_base
        jmp pr_dsk
; dlg_note: without an REU: no undo copy
dlg_note:
        jsr rx_ok
        beq :+
        jsr dlg_nl
        lda #COL_EDIT
        sta pcol
        lda #<txt_nound
        ldy #>txt_nound
        jmp pr
:       rts

; dlg_ask: the buttons at A/Y (btns); A the key of the one chosen: its
; letter, a click, CRSR left/right and RETURN; Y the first one's; another
; key: C (CANCEL). The window drawn again, WORKING said
dlg_ask:
        sta dl_b
        sty dl_b+1
        lda fr_r
        clc
        adc fr_h
        sbc #1                  ; (the row above the bottom line)
        sta ask_row
        lda #0
        sta NDX
        sta bt_n
        jsr dl_btns
        ldx bt_n                ; the focus: the last, CANCEL
        dex
        stx dl_f
@draw:  jsr dl_btns
@w:     jsr wait_frame
        jsr ui_frame
        bcs @k
        jsr GETIN
        beq @w
        cmp #$1D                ; CRSR right, left
        bne :+
        inc dl_f
        lda dl_f
        cmp bt_n
        bcc @draw
        lda #0
        sta dl_f
        beq @draw
:       cmp #$9D
        bne :+
        dec dl_f
        bpl @draw
        ldx bt_n
        dex
        stx dl_f
        bpl @draw
:       cmp #KEY_UP
        beq @w
        cmp #KEY_DOWN
        beq @w
        cmp #KEY_RETURN
        bne :+
        ldx dl_f
        lda bt_ks,x
        bne @k
:       cmp #'Y'
        bne @k
        lda bt_ks
@k:     ldx bt_n                ; one of the buttons', else CANCEL
:       dex
        bmi :+
        cmp bt_ks,x
        beq :++
        bne :-
:       lda #'C'
:       pha
        lda #0
        sta dl_on
        ldx #39
:       sta ask_key,x
        dex
        bpl :-
        lda #40
        sta clip
        jsr draw_win
        lda #<txt_working
        ldy #>txt_working
        jsr smsg_now
        pla
        rts
dl_btns:
        ldx ask_row
        ldy #DLG_C+1
        jsr at
        lda dl_b
        ldy dl_b+1
        jmp btns

; get_name: row 23: the text at A/Y, then the name (nm_buf, nm_len) typed
; (lineed.inc, le_max at most): RETURN carry clear; RUN/STOP or <- carry set
get_name:
        sta gn_p
        sty gn_p+1
        lda nm_len
        sta le_len
        jsr le_init
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #<txt_nmhint
        ldy #>txt_nmhint
        jsr pr
        lda #0                  ; (keys typed before: not the name's)
        sta NDX
@draw:  jsr clear_ask
        ldx #ASK_ROW
        ldy #1
        jsr at
        lda gn_p
        ldy gn_p+1
        jsr pr
        ldx #0
@c:     lda #COL_EDIT
        cpx le_pos
        bne :+
        lda #COL_SEL
:       sta pcol
        lda #' '
        cpx le_len
        bcs :+
        lda nm_buf,x
:       jsr putch
        inx
        cpx le_max
        bcc @c
        beq @c
@w:     jsr wait_frame
        jsr mouse_mv
        jsr GETIN
        beq @w
        cmp #KEY_RETURN
        beq @ok
        cmp #KEY_STOP
        beq @no
        cmp #KEY_BACK
        beq @no
        jsr le_key
        bcc @draw
        cmp #$20                ; a character: $20-$5F, not a quote
        bcc @w
        cmp #$60
        bcs @w
        cmp #'"'
        beq @w
        jsr le_type
        jmp @draw
@ok:    lda le_len
        sta nm_len
        jsr clear_ask
        jsr status_back
        clc
        rts
@no:    jsr clear_ask
        jsr status_back
        sec
        rts

clear_ask:
        ldx #ASK_ROW
        jmp clear_row

; btns: the buttons at A/Y on the row at dp (at): "^K" a button of key K
; (its first letter in the key's colour; the one with the focus, dl_f,
; lit; QUICK in COL_ON when it is on), "_" a space of the button, " " a
; paper cell; their keys into ask_key by column and bt_ks (bt_n of them)
btns:   sta cp
        sty cp+1
        lda #0
        sta bt_i
        sta bt_k
        sta bt_n
@n:     ldy bt_i
        lda (cp),y
        bne :+
        rts
:       inc bt_i
        cmp #'^'
        bne @ch
        iny
        lda (cp),y
        sta bt_k
        inc bt_i
        ldx bt_n
        sta bt_ks,x
        ldy #COL_BTN            ; its colour, its key's
        sty bt_col
        ldy #COL_KEY
        cpx dl_f
        bne :+
        ldy #COL_SEL
        sty bt_col
        bne @t
:       cmp #'Q'
        bne @t
        lda fm_quick
        beq @t
        ldy #COL_ON
        sty bt_col
@t:     sty bt_c
        inc bt_n
        jmp @n
@ch:    cmp #' '
        bne @btn
        jsr paper
        lda #0
        sta bt_k
        lda #' '
        jsr putch
        jmp @n
@btn:   ldx bt_col
        cmp #'_'
        bne :+
        lda #' '
        bne @put
:       ldy bt_c                ; the first letter: the key's
        beq @put
        ldx bt_c
        ldy #0
        sty bt_c
@put:   stx pcol
        pha
        lda acol
        clc
        adc cx
        tax
        lda bt_k
        sta ask_key,x
        pla
        jsr putch
        jmp @n

; ---------------------------------------------------------------------------
; The screen

; draw_win: the window there is, whole; draw_main: the drives' window
; (nothing in another), the frame left as it is
draw_win:
        lda wmode
        beq draw_screen
        cmp #1
        bne :+
        jmp dw_draw
:
.if DU_PROFILE
        jmp pf_draw
.else
        rts
.endif
draw_main:
        lda wmode
        bne :+
        jsr draw_head
        jsr draw_list
        jsr draw_bar
        jmp draw_panel
:       rts

; draw_screen: everything
draw_screen:
        jsr cls
        jsr draw_main
        jmp status_back

; cls: paper, the title bar
cls:    ldx #0
:       lda #CH_BLOCK
        sta SCREEN+40,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #COL_PAPER
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne :-
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        ldx #0
        ldy #2
        jsr at
        jsr paper
        lda #<txt_title
        ldy #>txt_title
        jsr puts
.ifdef FEEDBACK
        jmp fb_icon             ; the @ in the title bar's corner
.else
        rts
.endif

; draw_head: row 1: DRIVES, the chosen drive and its disk's name and ID
draw_head:
        ldx #HEAD_ROW
        jsr clear_row
        ldx #HEAD_ROW
        ldy #1
        jsr at
        jsr paper
        lda #<txt_drives
        ldy #>txt_drives
        jsr pr
        ldx #HEAD_ROW
        ldy #PAN_COL
        jsr at
        lda udrv
        jsr pdec8
        lda #':'
        jsr putch
        lda pstate
        cmp #1
        beq :+
        cmp #2
        bne @r
:       lda #' '
        jsr putch
        jmp pr_pcn
@r:     rts

; pr_pcn: "NAME" ID (pcn)
pr_pcn: lda pcn                 ; (VICE's host folder: no name)
        cmp #$A0
        beq @r
        lda #'"'
        jsr putch
        ldx #0
:       lda pcn,x
        cmp #$A0
        beq :+
        jsr putch
        inx
        cpx #16
        bcc :-
:       lda #'"'
        jsr putch
        lda #' '
        jsr putch
        lda pcn+16
        jsr putch
        lda pcn+17
        jmp putch
@r:     rts

; draw_list: the drives, the chosen one lit: " 8  1581"
draw_list:
        ldx #0
@d:     stx dl_i
        txa
        clc
        adc #LST_ROW
        tax
        ldy #0
        jsr at
        ldx dl_i
        lda #COL_PAPER
        cpx cur
        bne :+
        lda #COL_SEL
:       sta pcol
        lda #' '
        jsr putch
        cpx #2                  ; the numbers to the right (the user:
        bcs :+                  ;  "align device numbers 8,9,10,11 on
        lda #' '                ;  the right side")
        jsr putch
:       lda dl_i
        clc
        adc #8
        jsr pdec8
        lda #' '
        jsr putch
        ldx dl_i
        lda dr_kind,x           ; its kind's name
        asl a
        sta tt
        asl a
        adc tt                  ; (6 a name)
        tax
        ldy #6
:       lda di_kname,x
        jsr putch
        inx
        dey
        bne :-
:       lda cx
        cmp #LST_W
        bcs :+
        lda #' '
        jsr putch
        jmp :-
:       ldx dl_i
        inx
        cpx #NDRV
        bcc @d
        rts

; draw_bar: the buttons, two rows: DIR AID VALIDATE FORMAT
; UNDO, LABEL BOOTBLOCK REREAD PROFILE; one that does not apply greyed (the word on the
; paper; pressed, it says why)
draw_bar:
        ldx #BAR_ROW
        jsr clear_row
        ldx #BAR2_ROW
        jsr clear_row
        ldx #79
        lda #0
:       sta bar_key,x
        dex
        bpl :-
        ldx #0
@b:     stx bb_i
        lda bb_col0,x           ; its place
        tay
        lda bb_row,x
        tax
        jsr at
        ldx bb_i
        lda bb_txt_lo,x
        sta cp
        lda bb_txt_hi,x
        sta cp+1
        jsr bb_on               ; A: 0 greyed, else its colour
        sta bt_col
        ldy #0
@c:     lda (cp),y
        beq @nx
        ldx bt_col
        bne :+
        ldx #COL_PAPER
        bne @put
:       cpy #1                  ; the key letter (after its space)
        bne @put
        cpx #COL_SEL            ; (lit: the whole button lit)
        beq @put
        ldx #COL_KEY
@put:   stx pcol
        pha
        lda acol                ; its key by the column
        clc
        adc cx
        ldx bb_i
        cpx #NBB1
        bcc :+
        adc #39                 ; (carry set: 40)
:       tax
        sty bb_n
        ldy bb_i
        lda bb_key,y
        sta bar_key,x
        ldy bb_n
        pla
        jsr putch
        iny
        bne @c
@nx:    ldx bb_i
        inx
        cpx #NBB
        bcc @b
        rts

; bb_on: button bb_i: A its colour (COL_SEL lit, COL_BTN, 0 greyed), by
; what the disk (pstate) and the drive are
bb_on:  ldx bb_i
        ldy cur
        lda bb_key,x
        cmp #'R'                ; REREAD: always
        beq @btn
        cmp #'D'
        bne :+
        lda pstate              ; DIR: a disk read
        cmp #1
        beq @btn
        cmp #2
        beq @btn
        bne @grey
:       cmp #'F'
        beq @fmt
        cmp #'P'
        bne :+
        lda dr_kind,y           ; PROFILE: a drive
        beq @grey
        bne @btn
:       ldy pstate              ; the others: a CBM disk
        cpy #1
        bne @grey
        ldy pundo
        cmp #'U'                ; UNDO: a copy of this disk's
        bne :+
        dey
        beq @btn
        bne @grey
:       cmp #'V'                ; VALIDATE: the REU; lit when FIRST AID
        bne :+                  ;  says so
        cpy #2
        beq @grey
        lda pmode
        beq @btn
        lda ai_rep
        beq @btn
        lda #COL_ON
        rts
:       cmp #'A'
        bne @btn
        lda pmode
        beq @btn
        lda #COL_SEL
        rts
@fmt:   jsr fmt_ok
        bcs @grey
        lda pstate
        cmp #4
        beq @btn
@btn:   lda #COL_BTN
        rts
@grey:  lda #0
        rts

        .segment "HICODE"
; draw_panel: the chosen drive's panel (pmode 0 INFO, 1 FIRST AID)
draw_panel:
        ldx #PAN_ROW
:       stx dl_i
        jsr pan_clear
        ldx dl_i
        inx
        cpx #BAR_ROW
        bcc :-
        lda pmode
        beq :+
        jmp pan_aid
:       ldx #PAN_ROW            ; KIND
        lda #<txt_kind
        ldy #>txt_kind
        jsr pan_label
        ldx cur
        lda dr_kind,x
        bne :+
        lda #<txt_nodrive
        ldy #>txt_nodrive
        jmp pr
:       lda pstate
        cmp #1
        bne @dk
        lda pkind               ; 1581 DISK, DOS 3D
        asl a
        asl a
        tax
        ldy #4
:       lda txt_dkinds-4,x
        jsr putch
        inx
        dey
        bne :-
        lda #<txt_disk
        ldy #>txt_disk
        jsr pr
        lda pdos
        jsr putch
        lda pdos+1
        jsr putch
        jmp @dos
@dk:    ldx cur                 ; (not a CBM disk: the drive's kind)
        lda dr_kind,x
        asl a
        sta tt
        asl a
        adc tt
        tax
        ldy #6
:       lda di_kname,x
        jsr putch
        inx
        dey
        bne :-
@dos:   lda pstate              ; (being read: no more yet)
        cmp #4
        bne :+
        rts
:       ldx #PAN_ROW+1          ; DOS: what the drive says it is
        lda #<txt_dosl
        ldy #>txt_dosl
        jsr pan_label
        ldx cur
        lda dr_off,x
        tay
        lda dr_len,x
        sta pl_n
        ldx #0
:       cpx pl_n
        bcs :+
        lda dr_txt,y
        jsr putch
        iny
        inx
        bne :-
:       lda pstate
        cmp #3
        bne :+
        ldx #PAN_ROW+3          ; nothing read: the drive's answer
        ldy #PAN_COL
        jsr at
        lda #COL_EDIT
        sta pcol
        ldx #0
        jsr lg_at
        jmp pr_line
:       ldx #PAN_ROW+2          ; FREE  926 OF 3160
        lda #<txt_free
        ldy #>txt_free
        jsr pan_label
        lda pstate
        cmp #1
        beq @cbm
        jsr pr_free
        lda pparts              ; PART  1 "NAME"
        beq :+
        ldx #PAN_ROW+3
        lda #<txt_part
        ldy #>txt_part
        jsr pan_label
        lda ppnum
        jsr pdec8
        lda #' '
        jsr putch
        lda #<ppnam
        ldy #>ppnam
        jsr pr
:       ldx #PAN_ROW+5          ; (not a CBM disk: no more)
        ldy #PAN_COL
        jsr at
        jsr fmt_ok              ; (a CBM drive: not formatted, or not by
        bcs :+                  ;  its DOS)
        lda #<txt_unfmt
        ldy #>txt_unfmt
        jsr pr
        ldx #PAN_ROW+6
        ldy #PAN_COL
        jsr at
        lda #<txt_unfm2
        ldy #>txt_unfm2
        jmp pr
:       lda #<txt_notcbm
        ldy #>txt_notcbm
        jsr pr
        ldx #PAN_ROW+6
        ldy #PAN_COL
        jsr at
        lda #<txt_notcb2
        ldy #>txt_notcb2
        jmp pr
@cbm:   lda pfree
        ldx pfree+1
        jsr pnum
        lda #<txt_of
        ldy #>txt_of
        jsr pr
        lda ptotal
        ldx ptotal+1
        jsr pnum
        ldx #PAN_ROW+3          ; USED  2234
        lda #<txt_used
        ldy #>txt_used
        jsr pan_label
        lda ptotal
        sec
        sbc pfree
        sta pu
        lda ptotal+1
        sbc pfree+1
        sta pu+1
        bcs :+
        lda #0                  ; (more free than there are: 0)
        sta pu
        sta pu+1
:       lda pu
        ldx pu+1
        jsr pnum
        jsr pan_bar             ; the bar: used of the total
        ldx #PAN_ROW+5          ; DIR   11 BLOCKS, 210 FREE
        lda #<txt_dirl
        ldy #>txt_dirl
        jsr pan_label
        lda pnblk
        ldx #0
        jsr pnum
        lda #<txt_dblk          ; " BLOCK", "S" unless 1, ", "
        ldy #>txt_dblk
        jsr pr
        lda pnblk
        cmp #1
        beq :+
        lda #'S'
        jsr putch
:       lda #<txt_comma
        ldy #>txt_comma
        jsr pr
        lda pefree
        ldx pefree+1
        jsr pnum
        lda #<txt_efree
        ldy #>txt_efree
        jsr pr
        jsr pan_boot
        jsr pan_undo
        jmp pan_map

; pan_undo: UNDO  A COPY IS KEPT, NONE, NO REU
pan_undo:
        ldx #PAN_ROW+7
        lda #<txt_undol
        ldy #>txt_undol
        jsr pan_label
        ldx pundo
        lda pun_lo,x
        ldy pun_hi,x
        jmp pr

; pan_boot: BOOT  RUN64, STARTS "NAME", C128 "MESSAGE", NONE
pan_boot:
        ldx #PAN_ROW+6
        lda #<txt_bootl
        ldy #>txt_bootl
        jsr pan_label
pr_boot:
        ldx pboot
        lda bb_txt,x            ; (its text's offset)
        ldy #>bb_txt0
        clc
        adc #<bb_txt0
        bcc :+
        iny
:       jsr pr
        lda pboot
        lsr a                   ; (1 and 3: a name)
        bcc @r
        lda #'"'
        jsr putch
        ldx #0
:       cpx pbnl
        bcs :+
        lda pbname,x
        jsr putch
        inx
        bne :-
:       lda #'"'
        jmp putch
@r:     rts

; pan_bar: row PAN_ROW+4: the used share of the total, 26 cells
pan_bar:
        ldx #PAN_ROW+4
        ldy #PAN_COL
        jsr at
        lda #0                  ; cells = used * 26 / total (16 bits:
        sta pb_n                ;  26 steps of subtracting)
        sta pb_r
        sta pb_r+1
        ldx #26
@m:     lda pb_r                ; r += used; while r >= total: cell
        clc
        adc pu
        sta pb_r
        lda pb_r+1
        adc pu+1
        sta pb_r+1
        lda pb_r
        cmp ptotal
        lda pb_r+1
        sbc ptotal+1
        bcc :+
        sta pb_r+1
        lda pb_r
        sbc ptotal
        sta pb_r
        inc pb_n
:       dex
        bne @m
        ldx #0
:       lda #COL_SEL
        cpx pb_n
        bcc :+
        lda #COL_BTN
:       sta pcol
        lda #CH_BLOCK
        jsr putc
        inx
        cpx #26
        bcc :--
        rts

; pan_map: the BAM, a cell a track (20 a row): all free COL_ON, some used
; COL_KEY, full COL_FRAME, the directory's COL_SEL; the legend under it
pan_map:
        ldx #MAP_ROW-1
        lda #<txt_bam
        ldy #>txt_bam
        jsr pan_label
        lda #1
        sta pm_t
@row:   lda pm_t                ; a row: its first track's number
        sec
        sbc #1
        ldx #0
:       cmp #20
        bcc :+
        sbc #20
        inx
        bne :-
:       txa
        clc
        adc #MAP_ROW
        tax
        ldy #PAN_COL
        jsr at
        jsr paper
        lda pm_t
        cmp #10
        bcs :+
        lda #' '
        jsr putch
:       lda pm_t
        jsr pdec8
        lda #MAP_COL-PAN_COL
        sta cx
@cell:  ldx pm_t
        lda pm_t
        cmp pdtrk
        bne :+
        lda #COL_SEL
        bne @put
:       lda pmap-1,x
        bne :+
        lda #COL_FRAME          ; full
        bne @put
:       sta tt
        lda pm_t
        jsr spt_k
        cmp tt
        beq :+
        bcc :+
        lda #COL_KEY            ; some used
        bne @put
:       lda #COL_ON             ; all free
@put:   sta pcol
        lda #CH_BLOCK
        jsr putc
        inc pm_t
        lda pmaxt
        cmp pm_t
        bcc @leg
        lda pm_t
        sec
        sbc #1
:       cmp #20                 ; (a row of 20 done)
        bcc :+
        sbc #20
        bcs :-
:       cmp #0
        bne @cell
        jmp @row
@leg:   ldx #MAP_ROW+4          ; the legend
        ldy #PAN_COL
        jsr at
        ldx #0
@l:     stx pm_t
        lda lg_col_t,x
        sta pcol
        lda #CH_BLOCK
        jsr putc
        jsr paper
        ldx pm_t
        lda lg_lo,x
        ldy lg_hi,x
        jsr pr
        ldx pm_t
        inx
        cpx #4
        bcc @l
        rts

; spt_k: track A's blocks on this disk (pkind's, as dupcore's spt)
spt_k:  ldx pkind
        cpx #3
        bne :+
        lda #40
        rts
:       cmp #36
        bcc :+
        sbc #35
:       cmp #18
        bcs :+
        lda #21
        rts
:       cmp #25
        bcs :+
        lda #19
        rts
:       cmp #31
        bcs :+
        lda #18
        rts
:       lda #17
        rts

; pan_aid: FIRST AID's findings, as DUP CHECK gives them
pan_aid:
        ldx #PAN_ROW
        ldy #PAN_COL
        jsr at
        jsr paper
        lda #<txt_aidh
        ldy #>txt_aidh
        jsr pr
        jsr lg_lines
        sta pa_n
        lda #0
        sta pa_i
@l:     lda pa_i
        cmp pa_n
        bcs @r
        cmp #AID_ROWS
        bcs @r
        clc
        adc #AID_ROW
        tax
        ldy #PAN_COL
        jsr at
        jsr paper
        ldx pa_i                ; ? at its start: a finding, lit
        jsr lg_at
        ldy #0
        lda (cp),y
        cmp #'?'
        bne :+
        lda #COL_EDIT
        sta pcol
:       jsr pr_line
        inc pa_i
        bne @l
@r:     rts

; pan_label: row X: the label at A/Y, then dp at the value's column
pan_label:
        pha
        tya
        pha
        ldy #PAN_COL
        jsr at
        jsr paper
        pla
        tay
        pla
        jsr pr
        lda #6
        sta cx
        rts

; pan_clear: row X's panel (columns 12-39) paper
pan_clear:
        ldy #PAN_COL-1
        jsr at
        ldy #39-PAN_COL+1
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        rts

        .segment "CODE"
; clear_row: row X paper
clear_row:
        ldy #0
        jsr at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        rts

; ---------------------------------------------------------------------------
; The status line: the drive and its blocks free; a message for 3 seconds

status_back:
        lda wmode
        cmp #1
        bne :+
        jmp dw_status
:
.if DU_PROFILE
        bcc :+
        jmp pf_stat
:
.endif
        lda #0
        sta msg_t
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #<txt_drive
        ldy #>txt_drive
        jsr pr
        lda udrv
        jsr pdec8
        lda #':'
        jsr putch
        lda #' '
        jsr putch
        lda pstate
        bne :+
        lda #<txt_nodrive
        ldy #>txt_nodrive
        jmp pr
:       cmp #3
        bne :+
        lda #<txt_noread
        ldy #>txt_noread
        jmp pr
:       cmp #4                  ; (about to be read)
        bne :+
        rts
:       jmp pr_free

; smsg: the text at A/Y (ASCII) on the status line, in COL_EDIT, for a
; while; smsg_now: the same, kept (until status_back)
smsg:   jsr smsg_now
msg_time:
        lda #150
        sta msg_t
        rts
smsg_now:
        pha
        tya
        pha
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #COL_EDIT
        sta pcol
        pla
        tay
        pla
        jmp pr

msg_tick:
        lda msg_t
        beq :+
        dec msg_t
        bne :+
        jmp status_back
:       rts

clear_status:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda #COL_PAPER
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        jmp paper

; ---------------------------------------------------------------------------
; Text on the screen (as NETWORK's)

at:     sty acol
        tya
        clc
        adc row_lo,x
        sta dp
        sta ep
        lda row_hi,x
        adc #0
        sta dp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta ep+1
        lda #0
        sta cx
        rts

; puts: the text at A/Y (font codes, $00 at its end) at dp + cx, in pcol
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr putc
        iny
        bne :-
:       rts

; pr: the text at A/Y (ASCII, $00 at its end): putch each
pr:     sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr putch
        iny
        bne :-
:       rts

; putch: the ASCII character A
putch:  jsr asc2f
; putc: the font code A at dp + cx, in pcol; cx moves on; nothing past
; the column clip (A, X, Y kept)
putc:   sty pc_y
        pha
        lda cx
        clc
        adc acol
        cmp clip
        bcs :+
        ldy cx
        pla
        pha
        sta (dp),y
        lda pcol
        sta (ep),y
:       pla
        inc cx
        ldy pc_y
        rts

paper:  lda #COL_PAPER
        sta pcol
        rts

; asc2f: ASCII A to its code in chars14_mac (others as "?")
asc2f:  and #$7F
        cmp #$20
        bcc @bad
        cmp #$40
        bcc @lo
        bne :+
        lda #$C0                ; @
        rts
:       cmp #$60
        bcc @up
        beq @bad
        cmp #$7B
        bcs @bad
        clc
        adc #$60                ; a-z
        rts
@up:    clc
        adc #$40
        rts
@lo:    ora #$80
        rts
@bad:   lda #CH_QUEST
        rts
scr_rev = asc2f

; pdec8: A in decimal on the screen
pdec8:  ldx #0
; pnum: A/X (16 bits) in decimal on the screen
pnum:   sta pn_v
        stx pn_v+1
        lda #0
        sta pn_n
@d:     lda #0                  ; pn_v / 10, the digits on the stack
        ldx #16
:       asl pn_v
        rol pn_v+1
        rol a
        cmp #10
        bcc :+
        sbc #10
        inc pn_v
:       dex
        bne :--
        pha
        inc pn_n
        lda pn_v
        ora pn_v+1
        bne @d
:       pla
        ora #'0'
        jsr putch
        dec pn_n
        bne :-
        rts

; ---------------------------------------------------------------------------
; PROBE (the DEV build): DRVPROBE's checks on the chosen drive, in the ROM
; font as DRVPROBE shows them; its report sent or saved (drvprobe.inc)

k_probe:
.ifdef DU_PROBE
        jmp pr_go
.else
        rts
.endif

; ---------------------------------------------------------------------------
; The pieces

        .segment "HICODE"
DC_HOOK = 1                     ; (dc_hook, uk_mark, uk_off, uk_fail)
        .include "dupcore.inc"  ; the disk: blocks, kind, BAM, directory
        .include "dosch.inc"    ; f_open, st_get, pr_st, crlf, copen
        .include "fakedir.inc"  ; fd_sep (dupcore's labels)
        .include "drive_id.inc" ; the drives' kinds
        .include "frame.inc"    ; a box
        .segment "HICODE"
FC_DIR = 1                      ; the file API: f_dir (the DOS drives'
FC_NONE = fs_call               ;  listing)
FS_DIR = 1
FS_NOAS = 1
FS_FNLEN = FNLEN
        .include "fstub.inc"
        .include "fcall.inc"
FDR_NMAX = 17                   ; (one more: a name too long is seen)
FDR_LFN = LF_DIR
FDR_BSS = 1
        .include "fdir.inc"
PT_ANS = sbuf
PT_ZP = np
        .include "parts.inc"
        .include "diskutil_dir.inc"
        .include "diskutil_boot.inc"
        .segment "HICODE"

; dr_back: at the end: the 1571s put in their two-sided mode by us
; (rd_cbm) back in the 1541's a C64 finds them in
dr_back:
        ldx #0
@d:     lda dr_m1,x
        beq @n
        stx di_i
        txa
        clc
        adc #8
        sta udrv
        lda #<db_go
        ldx #>db_go
        jsr act
        ldx di_i
@n:     inx
        cpx #NDRV
        bcc @d
        rts
db_go:  jsr dd_chan
        ldx #c_m0-t_cmds
        jmp sendt
.if DU_PROFILE
        .include "diskutil_prof.inc"
        .segment "HICODE"
.else
k_prof: rts
.endif
.ifdef DU_PROBE
        .segment "OVP"
DP_ONESEG = 1
        .include "drvprobe.inc" ; PROBE: an overlay of its own

        .segment "HICODE"
pr_go:  jsr need_disk
        ldx cur
        lda dr_kind,x
        bne :+
        jmp need_say
:       lda pr_ok
        bne :+
        lda #<txt_prreu
        ldy #>txt_prreu
        jmp smsg
:       jsr log_clear
        lda #<pr_ask
        ldx #>pr_ask
        jsr act
        bcs @no
        lda #0                  ; (the report goes over the entries)
        sta ent_ok
        jsr ovp_name            ; PROBE over the overlay
        inc ov_out
        xcall "rx_get"
        bcs @back
        jsr pr_run
@back:  jsr ovl_in
        jsr gui_on
        jsr draw_screen
        jmp read_panel
@no:    lda #<txt_cancel
        ldy #>txt_cancel
        jmp smsg
pr_ask: lda #3
        ldx #dt_probe-dl_txt
        jsr dlg
        jsr dlg_dd
        dlgs "TEST WRITING TOO? (A FOLDER, PROBE,"
        dlgs "AND A FILE PROBE.TMP, REMOVED AFTER)"
        lda #<btn_yn
        ldy #>btn_yn
        jsr dlg_ask
        ldx #0
        cmp #'N'
        beq :+
        ldx #$80
        cmp #'Y'
        beq :+
        jmp ask_no
:       stx pr_wr
        rts
pr_run:
        sei                     ; the ROM font, the pointer off
        lda #0
        sta VIC_SPREN
        sta mouse_on
        lda #ROM_MEMSETUP
        sta VIC_MEMSETUP
        lda #COL_PAPER
        sta VIC_BG0
        lda #COL_INK
        sta COLOR
        cli
        lda #$80                ; (dp's text out: not logged yet)
        sta dp::logoff
        lda #147
        jsr CHROUT
        dpsay "DISK UTILITY "
        dpsay DU_VERSION
        dpsay ": PROBE"
        jsr dp::crlf
        lda udrv
        ldx pr_wr
        ldy ld_drive
        jsr dp::run
        dpsay "PRESS A KEY"
        lda #0
        sta NDX
:       jsr GETIN
        beq :-
        rts

.endif

; pr24: n24 (3 bytes) in decimal through out (textout.inc's)
pr24:   lda #0
        sta tmp2
@d:     lda #0
        ldx #24
:       asl n24
        rol n24+1
        rol n24+2
        rol a
        cmp #10
        bcc :+
        sbc #10
        inc n24
:       dex
        bne :--
        pha
        inc tmp2
        lda n24
        ora n24+1
        ora n24+2
        bne @d
:       pla
        ora #'0'
        jsr out
        dec tmp2
        bne :-
        rts
        .segment "CODE"

        .include "app.inc"
PORTS_BUSY = 1                  ; the busy pointer (bus_on)
PORTS_BUSY_HI = 1
PORTS_WHEEL = 1
PORTS_WHEEL_HI = 1
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
        .include "ports.inc"
        .segment "CODE"
PU_MODE = PU_HYBRID
PU_MAX = 180                    ; (the longest: 12 x 15 cells)
        .include "popup.inc"
        .segment "CODE"
LE_BUF = nm_buf
        .include "lineed.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "DISKUTIL V", DU_VERSION
        .segment "HICODE"
        .include "feedback.inc"
        .segment "CODE"
.endif

; ---------------------------------------------------------------------------
; Texts

        .segment "RODATA"

.ifdef DU_PROBE
txt_title:   fcode "DISK UTILITY  V", DU_VERSION, " DEV "
.else
txt_title:   fcode "DISK UTILITY  V", DU_VERSION, " "
.endif
             .byte 0
txt_asking:  .byte "ASKING THE DRIVES", 0
txt_reading: .byte "READING THE DISK", 0
txt_working: .byte "WORKING", 0
txt_check:   .byte "FIRST AID: CHECKING (NOTHING WRITTEN)", 0
txt_drives:  .byte "DRIVES", 0
txt_drive:   .byte "DRIVE ", 0
txt_nodrive: .byte "NO DRIVE", 0
txt_noread:  .byte "NO DISK READ", 0
txt_bfree:   .byte " BLOCKS FREE", 0
txt_nocbm:   .byte "NOT A 1541, 1571 OR 1581 DISK", 0
txt_nofmt:   .byte "FORMAT: ONLY ON A 1541, 1571, 1581", 0
txt_cancel:  .byte "CANCELLED", 0
txt_noundo:  .byte "NO UNDO COPY OF THIS DISK", 0
txt_nound:   .byte "NO UNDO COPY (NO REU)", 0
txt_lname:   .byte "NEW NAME,ID: ", 0
txt_fname:   .byte "NAME,ID: ", 0
txt_nmhint:  .byte "RETURN OK, RUN/STOP CANCELS", 0
txt_kind:    .byte "KIND", 0
txt_dosl:    .byte "DOS", 0
txt_free:    .byte "FREE", 0
txt_used:    .byte "USED", 0
txt_dirl:    .byte "DIR", 0
txt_bam:     .byte "BAM", 0
txt_bootl:   .byte "BOOT", 0
bb_txt:      .byte bb_none-bb_txt0, bb_c128-bb_txt0, bb_run64-bb_txt0
             .byte bb_ours-bb_txt0, bb_frst-bb_txt0
bb_txt0:
bb_none:     .byte "NONE", 0
bb_c128:     .byte "C128 ", 0
bb_run64:    .byte "RUN64", 0
bb_ours:     .byte "STARTS ", 0
bb_frst:     .byte "STARTS THE FIRST FILE", 0
bb_cbm:      .byte $43, $42, $4D                ; "CBM" (PETSCII)
txt_of:      .byte " OF ", 0
txt_disk:    .byte " DISK, DOS ", 0
txt_dblk:    .byte " BLOCK", 0
txt_comma:   .byte ", ", 0
txt_efree:   .byte " FREE", 0
txt_unfmt:   .byte "NO CBM DIRECTORY ON IT", 0
txt_unfm2:   .byte "(FORMAT MAKES A NEW ONE)", 0
txt_notcbm:  .byte "FILES AND FOLDERS: DIR", 0
txt_notcb2:  .byte "(NO CBM BLOCKS TO SHOW)", 0
txt_16mb:    .byte "16 MB OR MORE FREE", 0
txt_part:    .byte "PART", 0
txt_undol:   .byte "UNDO", 0
txt_un0:     .byte "NONE", 0
txt_un1:     .byte "A COPY IS KEPT", 0
txt_un2:     .byte "- (NO REU)", 0
pun_lo:      .byte <txt_un0, <txt_un1, <txt_un2
pun_hi:      .byte >txt_un0, >txt_un1, >txt_un2
t_ovname:    .byte "DU.OVL"
.ifdef DU_PROBE
txt_prreu:   .byte "PROBE NEEDS THE REU AND XDOS64", 0
.endif
txt_needreu: .byte "NEEDS AN REU (THE UNDO COPY)", 0
txt_canval:  .byte "VALIDATE (V) CAN REPAIR THIS", 0
txt_needid:  .byte "TYPE AN ID TOO: NAME,ID", 0
txt_badid:   .byte "NAME (1-16), THEN ,ID (2)", 0
txt_fmtg:    .byte "FORMATTING: A MINUTE OR TWO", 0
txt_becom:   .byte "TO BE ", 0
txt_nonam:   .byte "(NO DISK READ)", 0
txt_dlgd:    .byte " DRIVE ", 0
dl_num:      .byte "8901"
txt_aidh:    .byte "FIRST AID: CHECK", 0
txt_dkinds:  .byte "1541", "1571", "1581"
txt_lfree:   .byte "FREE ", 0
txt_lsome:   .byte "SOME ", 0
txt_lfull:   .byte "FULL ", 0
txt_ldir:    .byte "DIR", 0
lg_lo:       .byte <txt_lfree, <txt_lsome, <txt_lfull, <txt_ldir
lg_hi:       .byte >txt_lfree, >txt_lsome, >txt_lfull, >txt_ldir
lg_col_t:    .byte COL_ON, COL_KEY, COL_FRAME, COL_SEL
txt_dir:     .byte "$0:", $01   ; (no file has this name)
txt_dir_len = * - txt_dir
dr_off:      .byte 0, DI_MAX, DI_MAX*2, DI_MAX*3
ag_bits:     .byte $01, $02, $04, $08, $10, $20, $40, $80   ; (dupcore's bam_at)

; the buttons
NBB1 = 5                        ; on the first row
NBB = 8 + DU_PROFILE
bb_txt_lo:   .byte <bb0, <bb1, <bb2, <bb3, <bb4, <bb5, <bb6, <bb8
.if DU_PROFILE
             .byte <bb7
.endif
bb_txt_hi:   .byte >bb0, >bb1, >bb2, >bb3, >bb4, >bb5, >bb6, >bb8
.if DU_PROFILE
             .byte >bb7
.endif
bb_key:      .byte 'D', 'A', 'V', 'F', 'U', 'L', 'B', 'R', 'P'
bb_col0:     .byte 1, 7, 13, 24, 33, 1, 9, 21, 30
bb_row:      .byte BAR_ROW, BAR_ROW, BAR_ROW, BAR_ROW, BAR_ROW
             .byte BAR2_ROW, BAR2_ROW, BAR2_ROW, BAR2_ROW
bb0:         .byte " DIR ", 0
bb1:         .byte " AID ", 0
bb2:         .byte " VALIDATE ", 0
bb3:         .byte " FORMAT ", 0
bb4:         .byte " UNDO ", 0
bb5:         .byte " LABEL ", 0
bb6:         .byte " BOOTBLOCK ", 0
bb8:         .byte " REREAD ", 0
.if DU_PROFILE
bb7:         .byte " PROFILE ", 0
.endif
btn_valid:   .byte "^V_VALIDATE_ ^C_CANCEL_", 0
btn_undo:    .byte "^U_UNDO_ ^C_CANCEL_", 0
btn_label:   .byte "^L_LABEL_ ^C_CANCEL_", 0
btn_fmt:     .byte "^F_FORMAT_ ^C_CANCEL_", 0
btn_fmtq:    .byte "^Q_QUICK_ ^F_FORMAT_ ^C_CANCEL_", 0
btn_yn:      .byte "^Y_YES_ ^N_NO_ ^C_CANCEL_", 0
; the boxes' titles (dl_txt + X)
dl_txt:
dt_valid:  .byte "VALIDATE", 0
.ifdef DU_PROBE
dt_probe:  .byte "PROBE", 0
.endif
dt_undo:   .byte "UNDO", 0
dt_label:  .byte "LABEL", 0
dt_boot:   .byte "BOOTBLOCK", 0
dt_format: .byte "FORMAT", 0
dt_write:  .byte "WRITE", 0
dt_chg:    .byte "LEAVE", 0
dt_scr:    .byte "SCRATCH ON", 0
dt_ren:    .byte "RENAME ON", 0
dt_md:     .byte "NEW FOLDER ON", 0
.if DU_PROFILE
dt_prof:   .byte "PROFILE OF", 0
dt_save:   .byte "SAVE ON", 0
.endif
pn_10:     .byte <10, <100, <1000, <10000
pn_10h:    .byte >10, >100, >1000, >10000
bb_geos:   .byte $47, $45, $4F, $53

; the keys, by window (wmode): keys, key_acts; key_beg, key_end
keys:
k0_:    .byte KEY_UP, KEY_DOWN, '8', '9', '0', '1', 'D', KEY_RETURN
        .byte 'A', 'I', 'L', 'F', 'U', 'V', 'B', 'P', 'R', 'X'
        .byte KEY_MENU, KEY_RMENU, 'Q', KEY_STOP, KEY_CBM_Q, KEY_CLOSE
k1_:    .byte KEY_UP, KEY_DOWN, KEY_F3, KEY_F5, KEY_LEFT, KEY_RIGHT
        .byte KEY_HOME, KEY_RETURN, ' ', 'M', 'S', 'T', 'L', 'R', 'C'
        .byte KEY_DEL, 'F', 'N', 'W', 'B', 'U', 'P', KEY_BACK, KEY_STOP
        .byte KEY_MENU, KEY_RMENU, 'Q', KEY_CBM_Q, KEY_CLOSE
k2_:    .byte KEY_BACK, KEY_STOP, KEY_DEL, KEY_RETURN, 'P', 'S', 'M'
        .byte 'Q', KEY_CBM_Q, KEY_CLOSE
k3_:
key_beg: .byte k0_-keys, k1_-keys, k2_-keys
key_end: .byte k1_-keys-1, k2_-keys-1, k3_-keys-1
key_acts:
        .word k_up-1, k_down-1, k_d8-1, k_d9-1, k_d10-1, k_d11-1
        .word k_dir-1, k_dir-1, k_aid-1, k_info-1, k_label-1, k_format-1
        .word k_undo-1, k_valid-1, k_boot-1, k_prof-1, k_scan-1, k_probe-1
        .word menu_key-1, menu_ptr-1, k_quit-1, k_quit-1, k_quit-1
        .word k_quit-1
        .assert (* - key_acts)/2 = k1_ - k0_, error, "keys, key_acts"
k1a_:   .word kd_up-1, kd_dn-1, kd_pgu-1, kd_pgd-1, kd_pgu-1, kd_pgd-1
        .word kd_home-1, kd_open-1, kd_spc-1, kd_move-1, kd_sort-1
        .word kd_type-1, kd_lock-1, kd_ren-1, kd_scr-1, kd_scr-1
        .word kd_fold-1, kd_fold-1, kd_write-1, kd_boot-1, k_undo-1, kd_parts-1
        .word k_back-1, k_back-1, menu_key-1, menu_ptr-1, k_quit-1
        .word k_quit-1, k_quit-1
        .assert (* - k1a_)/2 = k2_ - k1_, error, "keys, key_acts"
.if DU_PROFILE
k2a_:   .word pf_back-1, pf_back-1, pf_back-1, pf_back-1, k_prof-1
        .word pf_save-1, pf_more-1, k_quit-1, k_quit-1, k_quit-1
        .assert (* - k2a_)/2 = k3_ - k2_, error, "keys, key_acts"
.endif

; dupcore's commands (t_cmds + X)
t_cmds:
c_bp:   .byte "B-P", 0
c_d0:   .byte " 0", 0
c_i0:   .byte "I0", 0
c_n0:   .byte "N0:", 0
c_v0:   .byte "V0", 0
c_ba:   .byte "B-A 0 1 ", 0
c_bf:   .byte "B-F 0 1 ", 0
c_m1:   .byte "U0>M1", 0
c_m0:   .byte "U0>M0", 0
c_s0:   .byte "S0:", 0
c_s:    .byte "S:", 0
c_r0:   .byte "R:", 0
c_rd:   .byte "RD:", 0
c_md:   .byte "MD:", 0
c_cd:   .byte "CD:", 0
c_cdup: .byte "CD", $5F, 0
c_cdd:  .byte "CD:..", 0
c_gp:   .byte "G-P", 0
; the findings' texts (msg: t_msg + X)
t_msg:
t_nodrv:  .byte "?NO DRIVE", $0D, 0
t_stop:   .byte "STOPPED", $0D, 0
t_named:  .byte "NAMED", $0D, 0
t_fmtd:   .byte "FORMATTED", $0D, 0
t_nodir:  .byte "?NO DIRECTORY", $0D, 0
t_ukf:    .byte "?NOT DONE: NO ROOM FOR UNDO", $0D, 0
t_splat:  .byte "?NOT CLOSED: ", 0
t_lost:   .byte " BLOCKS IN NO FILE", $0D, 0
t_more:   .byte " BLOCKS TOO FEW IN THE BAM", $0D, 0
t_nboot:  .byte "NOTE: A BOOTBLOCK", $0D, 0
t_ngeos:  .byte "NOTE: A GEOS DISK", $0D, 0
t_nrel:   .byte " REL FILES (NOTE)", $0D, 0
t_msg2:                         ; (msg2: past 256)
t_vfail:  .byte "?VERIFY FAILED", $0D, 0
t_valid:  .byte "VALIDATED", $0D, 0
t_other:  .byte "?ANOTHER DISK IS IN THE DRIVE", $0D, 0
t_dirch:  .byte "?THE DISK CHANGED MEANWHILE", $0D, 0
t_undone: .byte "THE COPY PUT BACK", $0D, 0
t_noun:   .byte "?NO UNDO COPY OF THIS DISK", $0D, 0
t_scrd:   .byte "SCRATCHED", $0D, 0
t_nosc:   .byte "?NOT SCRATCHED", $0D, 0
t_attop:  .byte "AT THE TOP ALREADY", $0D, 0
t_rend:   .byte "RENAMED", $0D, 0
t_made:   .byte "FOLDER MADE", $0D, 0
.if DU_PROFILE
t_saved:  .byte "PROFILE.TXT WRITTEN", $0D, 0
.endif

; the menus (popup.inc's form: codes, a 0 each)
.macro mn_ t
        fcode t
        .byte 0
.endmacro
mn_data: .byte mn_acte-mn_act, 15
        mn_ "DIRECTORY"
        mn_ "INFO"
        mn_ "FIRST AID"
        mn_ "LABEL..."
        mn_ "FORMAT..."
        mn_ "UNDO..."
        mn_ "VALIDATE..."
        mn_ "BOOTBLOCK..."
.if DU_PROFILE
        mn_ "PROFILE"
.endif
.ifdef DU_PROBE
        mn_ "PROBE..."
.endif
        mn_ "REREAD DRIVES"
        mn_ "QUIT"
mn_act: .byte 'D', 'I', 'A', 'L', 'F', 'U', 'V', 'B'
.if DU_PROFILE
        .byte 'P'
.endif
.ifdef DU_PROBE
        .byte 'X'
.endif
        .byte 'R', KEY_CLOSE
mn_acte:
mn_data2: .byte 11, 13
        mn_ "RENAME..."
        mn_ "LOCK"
        mn_ "TYPE..."
        mn_ "SCRATCH..."
        mn_ "MOVE"
        mn_ "SORT..."
        mn_ "NEW FOLDER"
        mn_ "WRITE..."
        mn_ "BOOTBLOCK..."
        mn_ "BACK"
        mn_ "QUIT"
mn_act2: .byte 'R', 'L', 'T', 'C', 'M', 'S', 'F', 'W', 'B', KEY_BACK, KEY_CLOSE

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

; ---------------------------------------------------------------------------
; The font: chars14_mac at $2000 (diskutil.cfg), where the VIC sees RAM
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $7C0
        .assert font = $2000, error, "the font must be at $2000"
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font
        .segment "CODE"

        .segment "BSS"
ld_drive:  .res 1               ; the drive we came from
scanned:   .res 1
cur:       .res 1               ; the chosen drive (0-3: 8-11)
wmode:     .res 1               ; the window: 0 the drives, 1 a directory,
                                ;  2 PROFILE
rd_wait:   .res 1               ; frames to the chosen disk's reading
dk_k:      .res 1
pmode:     .res 1               ; the panel: 0 INFO, 1 FIRST AID
dr_kind:   .res NDRV            ; the drives: kinds (DK_), texts
dr_len:    .res NDRV
dr_m1:     .res NDRV            ; 1: a 1571 we put in two-sided mode
.if DU_PROFILE
pf_u1:     .res NDRV            ; PROFILE's: U1 taken (1), not (2)
.endif
dr_txt:    .res NDRV*DI_MAX
di_i:      .res 1
pstate:    .res 1               ; the disk: 0 no drive, 1 a CBM disk read,
pkind:     .res 1               ;  2 its header only, 3 nothing read, 4 not yet
pcn:       .res 18              ; its name and ID
pdos:      .res 2
pboot:     .res 1               ; the boot block: 0 none, 1 C128, 2 run64's, 3, 4 BOOTBLOCK's
pbnl:      .res 1               ;  its message's length
pbname:    .res 16              ;  and the message (3: the program)
pbn:       .res 1               ;  the blocks after it
bo_first:  .res 1               ; BOOT: the disk's first file
bo_ts:     .res 2               ;  the program's first block, its address
bo_la:     .res 2
bo_mode:   .res 1               ;  0 C64, 1 C128, 2 its 80 columns
bo_col:    .res 1
bo_cmd:    .res 1
pfree:     .res 2
ptotal:    .res 2
pnblk:     .res 1
pefree:    .res 2
pmaxt:     .res 1
pdtrk:     .res 1
pmap:      .res 80              ; each track's free blocks
pu:        .res 2
pb_n:      .res 1
pb_r:      .res 2
pm_t:      .res 1
pa_i:      .res 1
pa_n:      .res 1
pundo:     .res 1               ; the undo copy: 0 none, 1 kept, 2 no REU
pparts:    .res 1               ; it has partitions
ent_ok:    .res 1               ; ENT is the chosen disk's directory
sum_lo:    .res 37              ;  its blocks' sums
sum_hi:    .res 37
ps_v:      .res 2
ai_rep:    .res 1               ; FIRST AID: 2 VALIDATE would help
ai_nrel:   .res 1
ai_sum:    .res 2
ai_u:      .res 2
lw_drv:    .res 1               ; our last write: the drive, the disk's
lw_cn:     .res 18              ;  name after it
cn_base:                        ; (pr_dsk: cn_base + X)
dl_cn:     .res 18              ; the disk a box is about
nw_cn:     .res 18              ; a new name and ID
nm_id:     .res 1
fm_quick:  .res 1
fm_id:     .res 2
stop_f:    .res 1
wa_x:      .res 1
wa_c:      .res 1
ov_out:    .res 1               ; UB went over the overlay
uk_off:    .res 1               ; no undo copies: the REU has no room
tb_sp:     .res 1
dl_on:     .res 1               ; a box is shown
dl_row:    .res 1
dl_b:      .res 2
dl_f:      .res 1               ; its button with the focus
dl_t:      .res 24
ask_row:   .res 1
bt_n:      .res 1
bt_ks:     .res 4
pn_w:      .res 1
act_v:     .res 2               ; act
act_sp:    .res 1
lg_ln:     .res 1               ; the findings: the line, its column
lg_col:    .res 1
lg_a:      .res 1
lg_x:      .res 1
lg_y:      .res 1
lg_sp:     .res 1
lg_sp2:    .res 1
lg_buf:    .res LOG_N*LOG_W
wa_txt:    .res LOG_W
pl_n:      .res 1
nm_buf:    .res NM_MAX+1        ; the name typed
nm_len:    .res 1
gn_p:      .res 2
ask_key:   .res 40              ; its answers' keys by column
bar_key:   .res 80              ; the button bars'
bt_i:      .res 1
bt_k:      .res 1
bt_c:      .res 1
bt_col:    .res 1
bb_i:      .res 1
bb_n:      .res 1
dl_i:      .res 1
msg_t:     .res 1
pr_wr:     .res 1
pr_ok:     .res 1               ; PROBE is in the REU
rb_prev:   .res 1
mb_prev:   .res 1
pn_v:      .res 2
pn_n:      .res 1
tt:        .res 1
cx:        .res 1
acol:      .res 1
clip:      .res 1
pcol:      .res 1
pc_y:      .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
; dupcore's and dosch.inc's
udrv:      .res 1
w_at:      .res 8
w_end:     .res 8
tmp:       .res 1
tmp2:      .res 1
tmp3:      .res 1
tmp4:      .res 1
n24:       .res 3
obuf:      .res 2
obl:       .res 1
sbuf:      .res 40
slen:      .res 1
fd_a:      .res 1               ; (fakedir.inc)
fd_b:      .res 1
fd_c:      .res 1

; the disk's blocks, whole pages (dupcore.inc)
        .segment "BUFS"
HDR:    .res 256                ; the header block
BAM:    .res 512                ; the BAM, 2 blocks
BLK:    .res 256
BLK2:   .res 256
ORD:    .res 768                ; the order (296 entries)
ORD2:   .res 768
UB  = $6000                     ; the undo copy, where DUP keeps its own
                                ;  (rx_get: back where it was); the overlay
ENT = $8900                     ; the directory (37 pages)
RB  = ENT                       ; UNDO's copy of the copy (41 pages)
        .assert UB_PAGES = 41, error, "diskutil: UB's 41 pages, to $88FF"
