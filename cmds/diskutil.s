; ===========================================================================
; diskutil - DISK UTILITY, the disk app (docs/DISKUTIL.md; the user,
; 2026-12-19: "some kind of GUI "disk utility" would be nice. see also DUP,
; there is a lot of disk stuff there already."): DUP's engine
; (common/dupcore.inc) with a window around it, as the Mac's Disk Utility.
;
;   DISKUTIL              from a shell or BASIC; no arguments
;
; 0.01 (step 2): the drives 8-11 on the left, each one's kind as it says
; (common/drive_id.inc); the chosen drive's disk on the right (INFO: DUP
; INFO's numbers, a bar, a map of the BAM); FIRST AID's check (DUP CHECK,
; read only: its findings listed); LABEL and FORMAT, each asked (naming the
; drive and the disk; FORMAT twice), the undo copy first (dupcore's
; undo_keep: the REU). Built with DEV=1, PROBE: DRVPROBE's checks
; (common/drvprobe.inc) on the chosen drive, in the ROM font.
;
; Keys: CRSR up/down or 8 9 0 1 the drive; I INFO, A FIRST AID, L LABEL,
; F FORMAT, R ask again (a disk was changed), P PROBE (DEV); SHIFT + RETURN
; or the right button the menu; Q, RUN/STOP, C= + Q or the close box quit.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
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
        .include "caps.inc"
        .include "release.inc"  ; (drvprobe.inc's report's name)
US_HAVEREL = 1
DP_RPT     = $6000              ; its report and its LOAD and SAVE buffer:
DP_RPT_END = $7800              ;  over the disk's blocks (read again
DP_BUF     = $7800              ;  after it), below the variables (at
DP_BUF_END = $C000              ;  $C000 in this build: the Makefile)
.endif

.define DU_VERSION "0.01"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_IRR    = $D019
VIC_IMR    = $D01A
VIC_BORDER = $D020
VIC_BG0    = $D021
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
KEY_RMENU  = $FE                ; (the right button: the menu at the pointer)

HEAD_ROW = 1                    ; the header: DRIVES, the chosen disk
LST_ROW  = 3                    ; the drive list, rows 3-6, columns 0-10
LST_W    = 11
PAN_COL  = 13                   ; the panel, columns 13-39
PAN_ROW  = 3                    ;  rows 3-20
PAN_W    = 27
AID_ROW  = 5                    ; FIRST AID's findings, rows 5-20
AID_ROWS = 16
MAP_ROW  = 11                   ; the BAM's map, 20 tracks a row
MAP_COL  = 17
BAR_ROW  = 22                   ; the button bar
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

        .segment "LOADADDR"
        .word $0801

        .include "diskutil.r64.inc"     ; (its resource lines: DISKUTIL.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIG #T"

        .segment "CODE"

start:  lda #<__BSS_RUN__       ; the variables 0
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
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        jsr draw_screen
        jsr scan                ; the drives, the chosen one read

; the main loop, once a frame: the mouse, the keys, the message's time
loop:   jsr wait_frame
        jsr msg_tick
        jsr ui_frame
        bcc :+
        jsr do_key
        jmp loop
:       jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
        jsr do_key
        jmp loop

; do_key: the key A
do_key: ldx #NKEYS-1
:       cmp keys,x
        beq @do
        dex
        bpl :-
        rts
@do:    txa
        asl a
        tax
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
        rts

keys:   .byte KEY_UP, KEY_DOWN, '8', '9', '0', '1', 'I', KEY_RETURN, 'A'
        .byte 'L', 'F', 'R', 'P', KEY_MENU, KEY_RMENU
        .byte 'Q', KEY_STOP, KEY_CBM_Q, KEY_CLOSE
NKEYS = * - keys
key_acts:
        .word k_up-1, k_down-1, k_d8-1, k_d9-1, k_d10-1, k_d11-1
        .word k_info-1, k_info-1, k_aid-1, k_label-1, k_format-1, scan-1
        .word k_probe-1, menu_key-1, menu_ptr-1
        .word quit-1, quit-1, quit-1, quit-1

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
        jsr draw_list
        jmp read_panel

k_info: lda #0
        sta pmode
        jmp read_panel

quit:   lda #0                  ; BASIC's BITS (ep+1 here) 0 again, as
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
        lda frame
:       cmp frame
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
        inc frame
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

; click: the left button at mc_row, mc_col
click:  lda mc_row
        bne @rows
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
@rows:  cmp #BAR_ROW
        bcc @list
        ldx mc_col
        cmp #STA_ROW            ; a question's answers
        bne :+
        lda ask_key,x
        bne @key
        beq @no
:       cmp #BAR_ROW
        bne @no
        lda bar_key,x           ; a button (0: none)
        beq @no
@key:   sec
        rts
@list:  sec
        sbc #LST_ROW
        bcc @no
        cmp #NDRV
        bcs @no
        ldx mc_col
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
        lda #MB_RIGHT
        sta pu_btn
        ldy #$FF
        lda #<mn_data
        ldx #>mn_data
        jsr popup_ptr
        jmp mn_done
menu_key:
        lda #0
        sta pu_btn
        lda #PAN_ROW
        sta pu_r
        lda #1
        sta pu_c
        ldy #0
        lda #<mn_data
        ldx #>mn_data
        jsr popup
mn_done:
        php
        tax
        lda in_p1               ; (the buttons as they are now)
        and #MB_LEFT
        sta mb_prev
        lda in_p1
        and #MB_RIGHT
        sta rb_prev
        txa
        plp
        bcs @r
        tax
        lda mn_act,x
        jmp do_key
@r:     rts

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
        sta dr_len,x
        lda dr_off,x
        tay
        ldx #0
:       cpx di_len
        bcs :+
        lda di_txt,x
        sta dr_txt,y
        iny
        inx
        cpx #DI_MAX
        bcc :-
:       ldx di_i
        inx
        cpx #NDRV
        bcc @d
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
        jsr draw_list
        ; (falls into read_panel)

; read_panel: the chosen drive's disk read (pstate), the panel drawn
read_panel:
        ldx cur
        txa
        clc
        adc #8
        sta udrv
        lda #0
        sta pstate
        lda dr_kind,x
        beq @draw               ; (no drive)
        lda #<txt_reading
        ldy #>txt_reading
        jsr smsg_now
        jsr log_clear
        ldx cur
        lda dr_kind,x           ; a 1541, 1571, 1581: its blocks (U1)
        cmp #DK_1541
        bcc @head
        cmp #DK_1581+1
        bcs @head
        lda #<rd_cbm
        ldx #>rd_cbm
        jsr act
        bcs @head
        lda #1
        bne @st
@head:  jsr log_clear           ; else (or not a CBM disk) the directory's
        lda #<dir_head          ;  header and blocks free
        ldx #>dir_head
        jsr act
        lda #2
        bcc @st
        lda #3                  ; nothing read: the drive's answer
@st:    sta pstate
@draw:  jsr draw_head
        jsr draw_bar
        jsr draw_panel
        jmp status_back

; rd_cbm: the disk (dupcore: prep_dir) and its numbers, as DUP INFO's;
; the BAM's tracks into pmap
rd_cbm: jsr prep_dir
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
                                ; (on to rd_boot)
; rd_boot: track 1, sector 0, the C128's boot block (the user: "disk
; utility should probably indicate if there is c128/run64 bootblock"):
; pboot 0 none, 1 "CBM" (its message in pbname), 2 run64's (data/boot:
; JMP $0B22 at 14, ":*" at 21); read only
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
        ldx #4
:       ldy bb_at,x             ; run64's?
        lda BLK,y
        cmp bb_r64,x
        bne @r
        dex
        bpl :-
        inc pboot
@r:     rts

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
; directory's header (the name and ID in quotes) and its last line (blocks
; free), of a directory of no files ($0: and a name no file has)
dir_head:
        lda udrv
        ldy #LF_CMD
        jsr copen
        ldx #17                 ; (no name: blanks)
        lda #$A0
:       sta pcn,x
        dex
        bpl :-
        lda #0
        sta dh_n
        sta dh_end
        lda #txt_dir_len
        ldx #<txt_dir
        ldy #>txt_dir
        jsr SETNAM
        lda #LF_DIR
        ldx udrv
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs @end
        ldx #LF_DIR
        jsr CHKIN
        bcs @end
        jsr dbyte               ; the load address
        jsr dbyte
@line:  jsr dbyte               ; the link: 0 0 at the end
        sta dh_v
        jsr dbyte
        bcs @end
        ora dh_v
        beq @done
        jsr dbyte               ; the line's number
        sta pfree
        jsr dbyte
        bcs @end
        sta pfree+1
        ldx #0                  ; its text, to a 0 (the first: the header)
:       jsr dbyte
        bcs @end
        cmp #0
        beq :+
        sta dh_txt,x
        cpx #39
        bcs :-
        inx
        bne :-
:       lda dh_n
        bne :+
        jsr dh_name
:       inc dh_n
        lda dh_n
        cmp #60                 ; (a drive that does not filter: enough)
        bcc @line
        bcs @end
@done:  inc dh_end
@end:   jsr CLRCHN
        lda #LF_DIR
        jsr CLOSE
        ldx #LF_CMD             ; its answer (the LED stops flashing)
        jsr st_get
        bcc :+
        jsr pr_st
        jmp abort
:       lda dh_end              ; to its end: a header and a last line
        beq :+
        lda dh_n
        cmp #2
        bcs @r
:       ldx #t_nodir-t_msg
        jsr msg
        jmp abort
@r:     rts

; dh_name: the header's name (in quotes) and its ID (after it) into pcn
dh_name:
        ldx #0
:       lda dh_txt,x
        cmp #'"'
        beq :+
        inx
        cpx #39
        bcc :-
        rts
:       ldy #0
@n:     inx
        lda dh_txt,x
        cmp #'"'
        beq @id
        cpy #16
        bcs @n
        sta pcn,y
        iny
        cpx #39
        bcc @n
        rts
@id:    inx                     ; '" ID'
        inx
        lda dh_txt,x
        sta pcn+16
        lda dh_txt+1,x
        sta pcn+17
        rts

; dbyte: a byte of the directory; carry set at its end (or no answer)
dbyte:  jsr READST
        bne @e
        jsr CHRIN
        clc
        rts
@e:     lda #0
        sec
        rts

; ---------------------------------------------------------------------------
; Doing: an action of dupcore's, its text (out) into the findings; abort
; and stopped come back from any depth, the channels closed

; act: the routine at A/X; carry set when it aborted
act:    sta act_v
        stx act_v+1
        tsx
        stx act_sp
        jsr @call
        jsr close_all
        clc
        rts
@call:  jmp (act_v)

abort:  ldx act_sp
        txs
        jsr close_all
        sec
        rts

stopped:
        jsr CLRCHN
        ldx #t_stop-t_msg
        jsr msg
        jmp abort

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

; ask: (dir_save's, before its first write: not used in 0.01)
ask:    rts

; msg: the text at t_msg + X out (dosch.inc's ?NO DRIVE too)
msg:    lda t_msg,x
        beq :+
        jsr out
        inx
        bne msg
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
; FIRST AID: DUP CHECK's tests, read only; the findings in the panel

k_aid:  lda pstate
        cmp #1
        beq :+
        jmp no_cbm
:       lda #<txt_check
        ldy #>txt_check
        jsr smsg_now
        jsr log_clear
        lda #<ck_go
        ldx #>ck_go
        jsr act
        lda #1
        sta pmode
        jsr draw_bar
        jsr draw_panel
        jmp status_back
ck_go:  jsr prep_dir
        jmp dc_check

no_cbm: lda #<txt_nocbm
        ldy #>txt_nocbm
        jmp smsg

; ---------------------------------------------------------------------------
; LABEL: the disk renamed (its header block), asked, the undo copy first

k_label:
        lda pstate
        cmp #1
        beq :+
        jmp no_cbm
:       jsr nm_fill
        lda #<txt_lname
        ldy #>txt_lname
        jsr get_name
        bcc :+
        jmp cancelled
:       jsr log_clear
        lda #<lb_go
        ldx #>lb_go
        jmp write_act

lb_go:  jsr prep                ; the disk as it is now
        jsr qb_start
        ldx #q_label-q_txt      ; LABEL DRIVE 8, "NAME" ID?
        jsr qb_str
        jsr qb_drv
        lda #'?'
        jsr qb_c
        jsr ask_yn
        bcc :+
        jmp ask_no
:       ldx noff                ; the name typed, to "," (16), $A0 after
        ldy #0
        lda #16
        sta tmp
@n:     cpy nm_len
        bcs @pad
        lda nm_buf,y
        cmp #','
        beq @pad
        sta HDR,x
        iny
        inx
        dec tmp
        bne @n
@pad:   lda tmp
        beq @id
        lda #$A0
:       sta HDR,x
        inx
        dec tmp
        bne :-
@id:    cpy nm_len              ; ",ID": the two characters after it
        bcs @w
        lda nm_buf,y
        cmp #','
        bne @w
        iny
        lda noff
        clc
        adc #$12
        tax
        lda #2
        sta tmp
:       cpy nm_len
        bcs @w
        lda nm_buf,y
        sta HDR,x
        iny
        inx
        dec tmp
        bne :-
@w:     jsr undo_keep           ; the directory's track kept (an REU)
        lda dtrk
        sta bt
        lda #0
        sta bs
        lda #>HDR
        jsr bp_set
        jsr wr_blk
        jsr chk
        ldx #c_i0-t_cmds
        jsr sendt
        jsr chk
        ldx #t_named-t_msg      ; NAMED "NAME" ID
        jsr msg
        jmp pr_dname

; ---------------------------------------------------------------------------
; FORMAT: N0:NAME,ID (DUP NEW), asked twice, the undo copy first

k_format:
        ldx cur
        lda dr_kind,x
        cmp #DK_1541
        bcc @no
        cmp #DK_1581+1
        bcc :+
@no:    lda #<txt_nofmt
        ldy #>txt_nofmt
        jmp smsg
:       jsr nm_fill
        lda #<txt_fname
        ldy #>txt_fname
        jsr get_name
        bcc :+
        jmp cancelled
:       lda nm_len
        bne :+
        jmp cancelled
:       jsr log_clear
        lda #<fm_go
        ldx #>fm_go
        jmp write_act

fm_go:  lda udrv                ; the drive opened, its disk's name read
        sta s_drv
        ldx #0
        jsr open_dr
        jsr dname
        jsr qb_start            ; FORMAT DRIVE 9, "NAME" ID?
        ldx #q_format-q_txt
        jsr qb_str
        jsr qb_drv
        lda #'?'
        jsr qb_c
        jsr ask_yn
        bcs ask_no
        jsr qb_start            ; 9, "NAME" ID: ALL FILES GO?
        lda c_drv
        jsr qb_dec
        jsr qb_name
        ldx #q_gone-q_txt
        jsr qb_str
        jsr ask_yn
        bcs ask_no
        jsr undo_keep           ; the directory's track kept (an REU)
        jsr cb0
        ldx #c_n0-t_cmds
        jsr cbt
        ldx #0
:       cpx nm_len
        bcs :+
        lda nm_buf,x
        stx tmp
        jsr cbc
        ldx tmp
        inx
        bne :-
:       jsr send
        jmp pr_st

ask_no: ldx #t_cancel-t_msg
        jsr msg
        jmp abort

cancelled:
        jsr clear_ask
        lda #<txt_cancel
        ldy #>txt_cancel
        jmp smsg

; write_act: act on A/X (a write, asked in it), then the disk read again
; and the action's last line (the drive's answer, CANCELLED) shown
write_act:
        jsr act
        jsr clear_ask
        jsr lg_last             ; kept: read_panel clears them
        ldy #LOG_W-1
:       lda (cp),y
        sta wa_txt,y
        dey
        bpl :-
        lda #0
        sta pmode
        jsr read_panel
        lda #<wa_txt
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
        jmp msg_time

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

; ---------------------------------------------------------------------------
; Asking: a question on rows 23 (the question) and 24 (YES, NO); a name
; typed on row 23

; qb_start, qb_c, qb_str (q_txt + X), qb_dec (A), qb_drv (" 8, "NAME" ID"
; with dn_ok), qb_name (", "NAME" ID" with dn_ok): the question built in qb
qb_start:
        lda #0
        sta qb_n
        rts
qb_c:   ldx qb_n
        cpx #39
        bcs :+
        sta qb,x
        inc qb_n
:       rts
qb_str: lda q_txt,x
        beq :+
        stx qb_x
        jsr qb_c
        ldx qb_x
        inx
        bne qb_str
:       rts
qb_dec: ldy #0                  ; (8-30)
:       cmp #10
        bcc :+
        sbc #10
        iny
        bne :-
:       pha
        tya
        beq :+
        ora #'0'
        jsr qb_c
:       pla
        ora #'0'
        jmp qb_c
qb_drv: lda c_drv
        jsr qb_dec
qb_name:
        lda dn_ok
        beq @r
        lda #','
        jsr qb_c
        lda #' '
        jsr qb_c
        lda #'"'
        jsr qb_c
        ldx #0
:       lda cn,x
        cmp #$A0
        beq :+
        stx qb_y
        jsr qb_c
        ldx qb_y
        inx
        cpx #16
        bcc :-
:       lda #'"'
        jsr qb_c
        lda #' '
        jsr qb_c
        lda cn+16
        jsr qb_c
        lda cn+17
        jmp qb_c
@r:     rts

; ask_yn: the question in qb; YES (Y, a click on it) carry clear, anything
; else (a key, a click elsewhere) carry set. The undo copy's note when
; there is no REU
ask_yn: jsr clear_ask
        ldx #ASK_ROW
        ldy #1
        jsr at
        lda #COL_EDIT
        sta pcol
        ldx #0
:       cpx qb_n
        bcs :+
        lda qb,x
        jsr putch
        inx
        bne :-
:       jsr clear_status
        ldx #STA_ROW            ; YES  NO
        ldy #1
        jsr at
        lda #<btn_yn
        ldy #>btn_yn
        jsr btns
        jsr rx_ok               ; no REU: no undo copy, said
        beq :+
        lda #<txt_noundo
        ldy #>txt_noundo
        jsr pr
:       lda #0
        sta NDX
@w:     jsr wait_frame
        jsr ui_frame
        bcs @k
        jsr GETIN
        beq @w
@k:     pha
        ldx #0                  ; (the answer buttons gone)
        txa
:       sta ask_key,x
        inx
        cpx #40
        bcc :-
        jsr clear_ask
        pla
        cmp #'Y'
        beq :+
        jsr status_back
        sec
        rts
:       lda #<txt_working       ; (the undo copy, the writes: a while)
        ldy #>txt_working
        jsr smsg_now
        clc
        rts

; get_name: row 23: the text at A/Y, then the name (nm_buf, nm_len) typed
; (lineed.inc): RETURN carry clear; RUN/STOP or <- carry set
get_name:
        sta gn_p
        sty gn_p+1
        lda nm_len
        sta le_len
        lda #NM_MAX
        sta le_max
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
        cpx #NM_MAX+1
        bcc @c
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

; btns: the buttons at A/Y on the row at dp (at): "^K" the key of the one
; that follows (its first letter in the key's colour), "_" a space of the
; button, " " a paper cell; their keys into ask_key by column
btns:   sta cp
        sty cp+1
        lda #0
        sta bt_i
        sta bt_k
        sta bt_c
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
        lda #1                  ; the next letter: the key's colour
        sta bt_c
        jmp @n
@ch:    cmp #' '
        bne @btn
        jsr paper
        lda #0
        sta bt_k
        lda #' '
        jsr putch
        jmp @n
@btn:   ldx #COL_BTN
        cmp #'_'
        bne :+
        lda #' '
        bne @put
:       ldy bt_c
        beq @put
        ldx #COL_KEY
        dec bt_c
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

; draw_screen: everything
draw_screen:
        ldx #0
:       lda #CH_BLOCK
        sta SCREEN,x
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
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        jsr draw_head
        jsr draw_list
        jsr draw_bar
        jsr draw_panel
        jmp status_back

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
pr_pcn: lda #'"'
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

; draw_bar: the button bar: INFO AID LABEL FORMAT (PROBE); the panel's
; button lit, those that do not apply greyed (the word on the paper, no
; key)
draw_bar:
        ldx #BAR_ROW
        jsr clear_row
        ldx #39
        lda #0
:       sta bar_key,x
        dex
        bpl :-
        ldx #BAR_ROW
        ldy #1
        jsr at
        lda #0
        sta bb_i
@b:     ldx bb_i
        lda bb_txt_lo,x
        sta cp
        lda bb_txt_hi,x
        sta cp+1
        jsr bb_on               ; A: 0 greyed, else its colour
        sta bt_col
        ldy #0
        sty bb_n
@c:     ldy bb_n
        lda (cp),y
        beq @nx
        inc bb_n
        ldx bt_col
        bne :+
        jsr paper               ; greyed: no key, no button
        lda (cp),y
        jmp @put
:       stx pcol
        cpy #1                  ; the key letter (after its space)
        bne :+
        ldx bb_i
        lda bb_col,x            ; (lit: the whole button lit)
        cmp #COL_SEL
        beq :+
        lda #COL_KEY
        sta pcol
:       lda acol
        clc
        adc cx
        tax
        ldy bb_i
        lda bb_key,y
        sta bar_key,x
        ldy bb_n
        dey
        lda (cp),y
@put:   jsr putch
        jmp @c
@nx:    jsr paper               ; a paper cell between buttons
        lda #' '
        jsr putch
        inc bb_i
        lda bb_i
        cmp #NBB
        bcc @b
        rts

; bb_on: button bb_i: A its colour (COL_SEL lit, COL_BTN, 0 greyed), also
; in bb_col. INFO, PROBE: a drive; AID (lit: its panel), LABEL: a CBM
; disk; FORMAT: a 1541, 1571 or 1581
bb_on:  ldx bb_i
        lda pstate
        beq @grey
        cpx #0
        beq @pan
        cpx #3
        beq @fmt
        cpx #4
        beq @btn
        cmp #1                  ; AID, LABEL
        bne @grey
        cpx #1
        bne @btn
@pan:   lda pmode
        cmp bb_i
        bne @btn
        lda #COL_SEL
        bne @set
@fmt:   ldy cur
        lda dr_kind,y
        cmp #DK_1541
        bcc @grey
        cmp #DK_1581+1
        bcs @grey
@btn:   lda #COL_BTN
        bne @set
@grey:  lda #0
@set:   sta bb_col,x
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
@dos:   ldx #PAN_ROW+1          ; DOS: what the drive says it is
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
        lda pfree
        ldx pfree+1
        jsr pnum
        lda pstate
        cmp #1
        beq :+
        jsr pan_boot            ; BOOT  -
        ldx #PAN_ROW+4          ; (not a CBM disk: no more)
        ldy #PAN_COL
        jsr at
        lda #<txt_notcbm
        ldy #>txt_notcbm
        jmp pr
:       lda #<txt_of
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
        jmp pan_map

; pan_boot: BOOT  RUN64, C128 "NAME", NONE; - when not read (no blocks)
pan_boot:
        ldx #PAN_ROW+6
        lda #<txt_bootl
        ldy #>txt_bootl
        jsr pan_label
        lda pstate
        cmp #1
        beq :+
        lda #'-'
        jmp putch
:       ldx pboot
        lda bb_txt,x            ; (its text's offset)
        ldy #>bb_txt0
        clc
        adc #<bb_txt0
        bcc :+
        iny
:       jsr pr
        lda pboot
        cmp #1
        bne @r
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
@leg:   ldx #MAP_ROW+5          ; the legend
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
:       lda pfree
        ldx pfree+1
        jsr pnum
        lda #<txt_bfree
        ldy #>txt_bfree
        jmp pr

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
        .include "dupcore.inc"  ; the disk: blocks, kind, BAM, directory
        .include "dosch.inc"    ; f_open, st_get, pr_st, crlf, copen
        .include "fakedir.inc"  ; fd_sep (dupcore's labels)
        .include "drive_id.inc" ; the drives' kinds
.ifdef DU_PROBE
        .include "drvprobe.inc" ; PROBE

pr_go:
        lda pstate
        bne :+
        lda #<txt_nodrive
        ldy #>txt_nodrive
        jmp smsg
:       jsr qb_start            ; WRITE TESTS (MD:PROBE, PROBE.TMP)?
        ldx #q_probe-q_txt
        jsr qb_str
        lda #0
        sta dn_ok
        jsr ask_yn
        lda #0
        bcs :+
        lda #$80
:       sta pr_wr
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
        jsr gui_on
        jsr draw_screen
        jmp read_panel          ; (its buffers were the disk's blocks)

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
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
        .include "ports.inc"
        .segment "CODE"
PU_MODE = PU_HYBRID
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
txt_noundo:  .byte "  NO UNDO COPY (NO REU)", 0
txt_lname:   .byte "LABEL: ", 0
txt_fname:   .byte "FORMAT: ", 0
txt_nmhint:  .byte "NAME,ID  RETURN OK  STOP CANCELS", 0
txt_kind:    .byte "KIND", 0
txt_dosl:    .byte "DOS", 0
txt_free:    .byte "FREE", 0
txt_used:    .byte "USED", 0
txt_dirl:    .byte "DIR", 0
txt_bam:     .byte "BAM", 0
txt_bootl:   .byte "BOOT", 0
bb_txt:      .byte bb_none-bb_txt0, bb_c128-bb_txt0, bb_run64-bb_txt0
bb_txt0:
bb_none:     .byte "NONE", 0
bb_c128:     .byte "C128 ", 0
bb_run64:    .byte "RUN64", 0
bb_cbm:      .byte $43, $42, $4D                ; "CBM" (PETSCII)
bb_at:       .byte $0E, $0F, $10, $15, $16      ; run64's: JMP $0B22, ":*"
bb_r64:      .byte $4C, $22, $0B, $3A, $2A
txt_of:      .byte " OF ", 0
txt_disk:    .byte " DISK, DOS ", 0
txt_dblk:    .byte " BLOCK", 0
txt_comma:   .byte ", ", 0
txt_efree:   .byte " FREE", 0
txt_notcbm:  .byte "(NO CBM BLOCKS: INFO ONLY)", 0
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

; the button bar
NBB = 4 + .defined(DU_PROBE)
bb_txt_lo:   .byte <bb0, <bb1, <bb2, <bb3, <bb4
bb_txt_hi:   .byte >bb0, >bb1, >bb2, >bb3, >bb4
bb_key:      .byte 'I', 'A', 'L', 'F', 'P'
bb0:         .byte " INFO ", 0
bb1:         .byte " AID ", 0
bb2:         .byte " LABEL ", 0
bb3:         .byte " FORMAT ", 0
bb4:         .byte " PROBE ", 0
btn_yn:      .byte "^Y_YES_ ^N_NO_", 0

; the questions' pieces (qb_str)
q_txt:
q_label:  .byte "LABEL DRIVE ", 0
q_format: .byte "FORMAT DRIVE ", 0
q_gone:   .byte ": ALL FILES GO?", 0
q_probe:  .byte "PROBE: WRITE TESTS (MD, PROBE.TMP)?", 0

; dupcore's commands (t_cmds + X)
t_cmds:
c_bp:   .byte "B-P", 0
c_d0:   .byte " 0", 0
c_i0:   .byte "I0", 0
c_n0:   .byte "N0:", 0
; the findings' texts (msg: t_msg + X)
t_msg:
t_nodrv:  .byte "?NO DRIVE", $0D, 0
t_stop:   .byte "STOPPED", $0D, 0
t_cancel: .byte "CANCELLED", $0D, 0
t_named:  .byte "NAMED ", 0
t_nodir:  .byte "?NO DIRECTORY", $0D, 0

; the menu (popup.inc's form: codes, a 0 each)
mn_data: .byte 6 + .defined(DU_PROBE), 13
        fcode "INFO"
        .byte 0
        fcode "FIRST AID"
        .byte 0
        fcode "LABEL..."
        .byte 0
        fcode "FORMAT..."
        .byte 0
        fcode "ASK AGAIN"
        .byte 0
.ifdef DU_PROBE
        fcode "PROBE..."
        .byte 0
.endif
        fcode "QUIT"
        .byte 0
.ifdef DU_PROBE
mn_act: .byte 'I', 'A', 'L', 'F', 'R', 'P', KEY_CLOSE
.else
mn_act: .byte 'I', 'A', 'L', 'F', 'R', KEY_CLOSE
.endif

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
frame:     .res 1               ; frames (the IRQ counts)
ld_drive:  .res 1               ; the drive we came from
scanned:   .res 1
cur:       .res 1               ; the chosen drive (0-3: 8-11)
pmode:     .res 1               ; the panel: 0 INFO, 1 FIRST AID
dr_kind:   .res NDRV            ; the drives: kinds (DK_), texts
dr_len:    .res NDRV
dr_txt:    .res NDRV*DI_MAX
di_i:      .res 1
pstate:    .res 1               ; the disk: 0 no drive, 1 a CBM disk read,
pkind:     .res 1               ;  2 its header only, 3 nothing read
pcn:       .res 18              ; its name and ID
pdos:      .res 2
pboot:     .res 1               ; the boot block: 0 none, 1 C128, 2 run64's
pbnl:      .res 1               ;  its message's length
pbname:    .res 16              ;  and the message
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
dh_n:      .res 1               ; dir_head
dh_end:    .res 1
dh_v:      .res 1
dh_txt:    .res 40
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
qb:        .res 40              ; the question
qb_n:      .res 1
qb_x:      .res 1
qb_y:      .res 1
ask_key:   .res 40              ; its answers' keys by column
bar_key:   .res 40              ; the button bar's
bt_i:      .res 1
bt_k:      .res 1
bt_c:      .res 1
bt_col:    .res 1
bb_i:      .res 1
bb_n:      .res 1
bb_col:    .res 5
dl_i:      .res 1
msg_t:     .res 1
pr_wr:     .res 1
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
ORD:    .res 768                ; the order (296 entries); RB, UNDO's
ORD2:   .res 768                ;  copy (not used here)
ENT = $6000                     ; the directory (37 pages), the undo copy
UB  = ENT                       ;  over it (41: kept before a write, which
                                ;  does not need ENT), where DUP keeps its
                                ;  own (rx_get: back where it was)
RB = ORD                        ; (UNDO's copy: not used here)
        .assert UB_PAGES = 41, error, "diskutil: ENT's 41 pages, to $88FF"
