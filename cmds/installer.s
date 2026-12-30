; ===========================================================================
; installer - run64 copied from its disk to a folder of a big drive, as the
; Mac's Installer (docs/INSTALL.md, The installer)
;
;   INSTALLER       from the disk it is on: welcome, where to, copying, done
;
; Easy install only (0.01): everything on the disk, by the list the build
; made of it (INSTALL.INF, tools/mkdisk.py: folder, name, type, blocks, sum,
; and K for a file the user may have changed, kept when it is there).
; Each file is read whole, its sum checked, then written: S:NAME, then
; NAME,T,W in the current directory, which CD: has put in the folder (paths
; in names are not needed). In a folder: RUN64's field HOME: filled
; (common/home.inc) and the starters BOOT64, UBENCH and CLI put at the
; partition's root (cmds/home64.s; a file there that is not one stays). A
; drive without folders (a 1581): everything in its directory, no home.
; INSTALL.INF is written last of home's: there, the copy was finished.
;
; RUN/STOP while copying: the file being written is scratched, the rest
; stays; installing again goes over it. The disks at 1 MHz (fstub.inc).
; ===========================================================================

        .include "sys.inc"
        .include "ucidefs.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"
ULT_XDOS = 1                    ; (app.inc's TV)
        .include "ultapi.inc"

.define INSTALLER_VERSION "0.03"

SCREEN  = $0400
COLRAM  = $D800
VIC_SP0X   = $D000              ; (ports.inc)
VIC_SP0Y   = $D001
VIC_SPXMSB = $D010
VIC_RASTER = $D012
VIC_SPENA  = $D015
VIC_SPYEXP = $D017
VIC_MEMSETUP = $D018
VIC_SPPRI  = $D01B
VIC_SPMC   = $D01C
VIC_SPXEXP = $D01D
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_SP0COL = $D027
CIA1_PRA = $DC00                ; (ports.inc)
CIA2_TOD10 = $DD08              ; CIA 2's clock, the time it takes: it goes on
CIA2_TODS  = $DD09              ;  while the serial bus holds the IRQs (TIME
CIA2_TODM  = $DD0A              ;  does not); reading the hours holds the
CIA2_TODH  = $DD0B              ;  others, the tenths let them go
CIA2_CRA   = $DD0E              ; bit 7: it counts 50 Hz (1) or 60
CIA2_CRB   = $DD0F              ; bit 7: written, the clock (0) or its alarm
SPR_DATA = $3000                ; the pointer's sprite (ports.inc)
CH_BLOCK = $A0                  ; a reversed space: the cell all colour

KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_RETURN = $0D
KEY_DEL  = $14
KEY_DOWN = $11
KEY_UP   = $91
KEY_LEFT = $5F                  ; the left arrow: cancel (docs/GUI.md)
KEY_STOP = $03

BAR_ROW  = 1
STA_ROW  = 24
SRC_ROW  = 4                    ; where from
DRV_ROW  = 10                   ; the drives' first row
DRV_1ST  = 8
DRV_N    = 8                    ; 8 to 15
FLD_ROW  = 18                   ; the folder's
PRG_ROW  = 13                   ; the progress bar's
TM_ROW   = PRG_ROW+6            ; the time so far
FMAX     = 10                   ; the folder's name (HM_MAX with its "/")

INF      = $4900                ; INSTALL.INF
INF_END  = $5C00
FBUF     = $5C00                ; the file
FBUF_END = $C000                ; (a longer one in parts: more)
CHUNK    = 4                    ; pages read or written at a time

LF_FILE  = 2                    ; the KERNAL's file numbers: the file,
LF_OUT   = 3                    ;  the one written (flf: which),
LF_SRC   = 14                   ;  the two command channels
LF_DST   = 15

        .segment "ZEROPAGE"
cp:     .res 2                  ; (a text)
dp:     .res 2                  ; (where on the screen)
det_p:  .res 2                  ; (app.inc: detect.inc)
bp:     .res 2                  ; the file's bytes
        .segment "ZPX": zeropage ; $57-$5C (installer.cfg)
ip:     .res 2                  ; the place in INSTALL.INF

        .segment "LOADADDR"
        .word $0801

        .include "installer.r64.inc"   ; (its resource lines)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDWSGKH #T"

; say R, C, TEXT: a text on the screen
.macro say r, c, t
        lda #<t
        ldx #>t
        jsr txt_at
        .byte r, c
.endmacro
; cmd_d TEXT: a command with the folder's name, or alone
.macro cmdt t
        lda #<t
        ldx #>t
.endmacro

        .segment "CODE"

start:  lda FA                  ; the disk INSTALLER came from
        cmp #8
        bcs :+
        lda #8
:       sta src
        jsr sys_init            ; what quit gives back (app.inc)
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda R6510               ; BASIC's ROM out: RAM to $BFFF (sys_quit
        and #$FE                ;  puts it back)
        sta R6510
        lda #0
        sta mb_prev
        sta NDX
        sta dst
        sta more
        sta led
        sta s_sel
        sta s_on
        sta s_act
        sta s_open
        sta p_len
        ldx #LF_FILE
        stx flf
        ldx #t_folder_n-1       ; the folder's name: RUN64
:       lda t_folder,x
        sta fold,x
        dex
        bpl :-
        lda #t_folder_n
        sta flen
        jsr mouse_init
        jsr mouse_irq_on
        jmp p_welcome

APP_QUITFX = $5800              ; the TV off on quitting: 6 pages lent
        .include "app.inc"
quit:   jmp sys_quit

FS_FNLEN = FNLEN
FS_NOAS = 1
        .include "fstub.inc"
        .include "drive_id.inc"
        .include "instult.inc"
        .include "instsrc.inc"  ; the disk's image read by it
        .include "instpick.inc" ; and chosen
        .include "instupd.inc"  ; the run64 there already: an update

; ---------------------------------------------------------------------------
; 1. Welcome

        .pushseg
        .segment "HICODE"
p_welcome:
        jsr uci_detect          ; (an Ultimate: disk images too)
        lda #<b_welcome
        ldx #>b_welcome
        jsr page
        jsr picture
        say 11, 5, t_w1
        say 12, 5, t_w2
        say 14, 5, t_w3
        say 15, 5, t_w4
        say 16, 5, t_w5
        lda #<t_ok
        ldx #>t_ok
        jsr status
@k:     jsr key
        cmp #'C'
        beq @go
        cmp #KEY_RETURN
        beq @go
        jsr is_quit
        bcc @k
        jmp quit
@go:    jmp p_where
        .popseg

; ---------------------------------------------------------------------------
; 2. Where from (a drive, or a disk image: instpick.inc) and where to: the
; other drives, the folder. foc: 1 the cursor is on where from

        .pushseg
        .segment "HICODE"
p_where:
        lda #0
        sta d_ok                ; (the drives, the image: looked for)
        sta f_src
        sta f_len
p_where1:                       ; (back from the choice: known)
        lda #<b_where
        ldx #>b_where
        jsr page
        lda #0
        sta foc
        say SRC_ROW-1, 2, t_whsrc
        say DRV_ROW-1, 2, t_whdrv
        jsr draw_fold
        jsr draw_from
        lda d_ok
        bne :+
        lda #<t_look
        ldx #>t_look
        jsr status
        jsr drives
        inc d_ok
:       jsr dst_def
        jsr draw_from
        jsr draw_drives
        lda #<t_wait
        ldx #>t_wait
        jsr status
        jsr src_info
        jsr s_hunt              ; (its image, on an Ultimate)
        jsr draw_img
        jsr dst_new             ; (and what is there)
        lda inf_ok
        beq @k
        lda dst
        bne @help
        lda #<t_nodrv
        ldx #>t_nodrv
        jsr status_e
        jmp @k
@draw:  jsr draw_from
        jsr draw_drives
        jsr dst_info
@help:  jsr help
@k:     jsr key
        cmp #KEY_DOWN
        beq @dn
        cmp #KEY_UP
        beq @up
        cmp #'S'
        beq @src
        cmp #'F'
        beq @fo
        cmp #'N'
        bne :+
@fo:    jmp @fold
:       cmp #'I'
        beq @in
        cmp #KEY_RETURN
        bne :+
        ldx foc
        bne @src
@in:    jmp @inst
@src:   jmp p_disk
:       cmp #'B'
        beq @back
        cmp #KEY_LEFT
        beq @back
        cmp #DRV_CLICK          ; (a drive's row clicked: DRV_CLICK + n)
        bcc :+
        cmp #DRV_CLICK+DRV_N
        bcs :+
        sbc #DRV_CLICK-1        ; (carry clear)
        tax
        lda d_row,x
        beq @k
        sta dst
        lda #0
        sta foc
        jmp @draw
:       jsr is_quit
        bcc @k
        jmp quit
@back:  jmp p_welcome
@k2:    jmp @k
@dn:    lda dst
        beq @k2
        ldx foc                 ; from where from: to the drives
        beq :+
        dec foc
        jmp @draw
:       tax                     ; the next drive that will do
:       inx
        cpx #DRV_1ST+DRV_N
        bcs @k2
        txa
        jsr can_be
        bcs :-
        stx dst
        jmp @draw
@up:    lda foc
        bne @k2
        ldx dst
        beq @top
:       dex
        cpx #DRV_1ST
        bcc @top
        txa
        jsr can_be
        bcs :-
        stx dst
        jmp @draw
@top:   inc foc
        jmp @draw
@fold:  jsr type_fold
        jsr dst_new
        jmp @k
@inst:  lda inf_ok              ; (why not: on the status line)
        bne :+
        jsr src_why
        jmp @k
:       lda dst
        beq @k1
        lda flen
        beq @fold
        jsr dest                ; the folder made, asked when it is there
        bcs @k1
        jmp p_copy
@k1:    jmp @k                  ; (why, or CANCELLED, on the status line)

help:   lda #<t_whelp
        ldx #>t_whelp
        ldy foc
        beq :+
        lda #<t_shelp
        ldx #>t_shelp
:       jmp status

; draw_img: under where from: the image the disk is read from
        .pushseg
        .segment "CODE"
draw_img:
        lda s_sel
        bne @r
        lda f_len
        beq @r
        say SRC_ROW+3, 7, t_fimg
        lda f_len               ; (its last 26)
        sec
        sbc #26
        bcs :+
        lda #0
:       tax
:       lda f_path,x
        jsr pk_put
        inx
        cpx f_len
        bcc :-
@r:     rts
        .popseg

; draw_from: where from: the drive's row, or the image's path (its end)
draw_from:
        ldy #COL_PAPER
        lda foc
        beq :+
        ldy #COL_SEL
:       lda #SRC_ROW
        ldx #2
        jsr row_col
        lda #SRC_ROW
        ldx #3
        jsr at
        lda s_sel
        bne :+
        lda src
        ldy d_ok
        bne drv_text
        jmp drv_num
:       lda s_plen              ; (its last 34)
        sec
        sbc #34
        bcs :+
        lda #0
:       tax
:       lda s_path,x
        jsr pk_put
        inx
        cpx s_plen
        bcc :-
        rts

; drv_text: drive A's row at dp: " 8  1581   what it says"; drv_num: its
; number alone
drv_text:
        pha
        jsr drv_num
        lda #' '
        jsr putc
        jsr putc
        pla
        sta pk_i
        tax
        lda d_kind-DRV_1ST,x
        asl a
        tax
        lda t_kinds,x
        pha
        lda t_kinds+1,x
        tax
        pla
        jsr puts
        lda pk_i
        sec
        sbc #DRV_1ST
        jsr d_at
        ldy #0
:       lda (cp),y
        sty ty
        jsr putc
        ldy ty
        iny
        cpy #22
        bcc :-
        rts
drv_num:
        cmp #10                 ; (right-aligned)
        bcs :+
        pha
        lda #' '
        jsr putc
        pla
:       jmp put_dec

; src_info: the source's INSTALL.INF: its label, its size; inf_ok, or why
; not on the status line
src_info:
        jsr inf_read
        lda #1
        bcc :+
        lda #0
:       sta inf_ok
        beq src_why
        jsr on_home             ; (an installed one: no)
        bcc :+
        dec inf_ok
        lda #<t_ishome
        ldx #>t_ishome
        jmp status_e
:       lda #SRC_ROW+1
        ldx #7
        jsr at
        jsr put_label
        lda #SRC_ROW+2
        ldx #7
        jsr at
        jsr put_need
        jmp help
src_why:
        lda #<t_noinf
        ldx #>t_noinf
        jmp status_e
        .popseg

DRV_CLICK = $E0

; can_be: drive A can be the destination: carry clear, X = it (there, and
; not the disk's)
can_be: tax
        cmp src
        beq @no
        lda d_kind-DRV_1ST,x
        beq @no
        clc
        rts
@no:    sec
        rts

; drives: 8 to 15: d_kind, d_txt (common/drive_id.inc)
drives: lda VIC_SPENA           ; (no sprite over the bus: MIDIPLAY's
        pha                     ;  cmd_open says why)
        lda #0
        sta VIC_SPENA
        lda #DRV_1ST
        sta dn
@l:     lda FS_TB               ; (1 MHz for drive_id's calls)
        pha
        lda #0
        sta FS_TB
        lda dn
        jsr di_id
        pla
        sta FS_TB
        ldx dn
        lda di_kind
        cmp #DK_VICE            ; (a drive as any: not chosen for its folders)
        bne :+
        lda #DK_OTHER
:       sta d_kind-DRV_1ST,x
        txa                     ; its text: d_txt + 24 (dn - 8)
        sec
        sbc #DRV_1ST
        jsr d_at
        ldy #0
:       lda #' '
        cpy di_len
        bcs :+
        lda di_txt,y
:       sta (cp),y
        iny
        cpy #24
        bcc :--
        inc dn
        lda dn
        cmp #DRV_1ST+DRV_N
        bcc @l
        pla
        sta VIC_SPENA
        rts
; dst_def: dst: as it was, or the first with folders (the Ultimate's,
; CMD's, sd2iec), or the first
dst_def:
        lda dst
        beq :+
        jsr can_be
        bcc @r
:       lda #0
        sta dst
        ldx #DRV_1ST+DRV_N-1
@f:     txa
        jsr can_be
        bcs @n
        lda dst                 ; one so far: only a better one
        beq @take
        lda d_kind-DRV_1ST,x
        cmp #DK_SD2IEC
        bcs @take
        ldy dst
        lda d_kind-DRV_1ST,y
        cmp #DK_SD2IEC
        bcs @n
@take:  stx dst
@n:     dex
        cpx #DRV_1ST
        bcs @f
@r:     rts

d_at:   tax                     ; cp = d_txt + 24 A
        lda #<d_txt
        sta cp
        lda #>d_txt
        sta cp+1
:       dex
        bmi :+
        lda cp
        clc
        adc #24
        sta cp
        bcc :-
        inc cp+1
        bcs :-
:       rts

; draw_drives: a row a drive that will do, d_row its number; the one the
; source is on is left out
draw_drives:
        lda #DRV_1ST
        sta dn
        lda #0
        sta tr
@l:     lda dn
        jsr can_be
        bcs @n
        ldy #COL_PAPER
        cpx dst
        bne :+
        ldy #COL_SEL
        lda foc                 ; (the cursor is on where from)
        beq :+
        ldy #COL_BTN
:       jsr @row
        lda dn
        jsr drv_text
@n:     inc dn
        lda dn
        cmp #DRV_1ST+DRV_N
        bcc @l
        lda #0                  ; the rows left: blank
        sta dn
:       ldy tr
        cpy #DRV_N
        bcs @r
        ldy #COL_PAPER
        jsr @row
        jmp :-
@r:     rts
@row:   ldx tr                  ; the next row, in colour Y, at its column 3
        lda dn
        sta d_row,x
        inc tr
        txa
        clc
        adc #DRV_ROW
        pha
        ldx #2
        jsr row_col
        pla
        ldx #3
        jmp at

draw_fold:
        lda #FLD_ROW
        ldx #2
        ldy #COL_PAPER
        jsr row_col
        say FLD_ROW, 2, t_fold
        ldx #0
:       cpx flen
        beq :+
        lda fold,x
        stx tx
        jsr putc
        ldx tx
        inx
        bne :-
:       rts

; type_fold: the folder's name typed: letters, digits, "-"; RETURN takes
; it, RUN/STOP or the left arrow leaves it as it was
type_fold:
        lda #<t_type
        ldx #>t_type
        jsr status
        ldx #FMAX
:       lda fold,x
        sta fold0,x
        dex
        bpl :-
        lda flen
        sta flen0
@d:     jsr draw_fold
        lda #COL_EDIT           ; the field, and the cell typed next
        ldx #FMAX
:       sta COLRAM+FLD_ROW*40+10,x
        dex
        bpl :-
        ldx flen
        lda #COL_SEL
        sta COLRAM+FLD_ROW*40+10,x
@k:     jsr key
        cmp #KEY_RETURN
        beq @ok
        cmp #KEY_LEFT
        beq @esc
        cmp #KEY_STOP
        beq @esc
        cmp #KEY_CLOSE
        beq @esc
        cmp #KEY_DEL
        bne :+
        lda flen
        beq @k
        dec flen
        jmp @d
:       cmp #'-'
        beq @put
        cmp #'0'
        bcc @k
        cmp #'9'+1
        bcc @put
        cmp #'A'
        bcc @k
        cmp #'Z'+1
        bcs @k
@put:   ldx flen
        cpx #FMAX
        bcs @k
        sta fold,x
        inc flen
        jmp @d
@ok:    lda flen
        beq @k
        bne @e
@esc:   ldx #FMAX
:       lda fold0,x
        sta fold,x
        dex
        bpl :-
        lda flen0
        sta flen
@e:     jsr draw_fold
        lda #<t_whelp
        ldx #>t_whelp
        jmp status

; dest: the destination made ready: the command channels opened, CD// and
; the folder (made, or asked when it is there), the room looked at. Carry
; clear: the drive is in it, flat 0 (a folder) or 1 (a drive without);
; set: not, the reason on the status line, all closed
dest:   lda #<t_wait
        ldx #>t_wait
        jsr status
        jsr bus_on
        lda #0
        sta flat
        sta was
        cmdt c_root             ; CD//: to the partition's root
        jsr command
        bcc @dir
        lda #<t_qflat           ; no folders: in its directory?
        ldx #>t_qflat
        jsr ask
        bcs @no1
        inc flat
        bne @list
@dir:   cmdt c_md               ; MD:RUN64 (63 when it is there)
        jsr command_f
        bcc @cd
        cmp #63
        beq :+
        jmp @bad
:
        inc was
@cd:    cmdt c_cd
        jsr command_f
        bcs @bad1
        lda was
        bne @list
        jsr all                 ; (new: everything)
        jmp @room
@list:  jsr upd_ask             ; there already: an update?
        bcc @room
        lda flat
        bne @no1
        jmp @back
@room:  jsr room                ; the blocks free
        bcc :+
@bad1:  jmp @bad
:
        lda was
        bne @ok                 ; (some of them may be there already)
        lda free
        cmp need
        lda free+1
        sbc need+1
        bcs @ok
        lda flat                ; (in a directory: perhaps too: asked)
        beq :+
        lda #<t_qfull
        ldx #>t_qfull
        jsr ask
        bcc @ok
@no1:   jmp @no
:
        cmdt c_root             ; not enough: the folder made goes
        jsr command
        cmdt c_rd
        jsr command_f
        jsr bus_off
        lda #STA_ROW
        sta tr
        lda #<t_full
        ldx #>t_full
        jsr status_e
        lda free
        ldx free+1
        jsr put_num
        jmp @x
@ok:    clc
        rts
@back:  cmdt c_root
        jsr command
@no:    jsr bus_off
        lda #<t_whelp
        ldx #>t_whelp
        jsr status
        sec
        rts
@bad:   jsr bus_off
        jsr status_st           ; the drive's answer
@x:     sec
        rts

; ---------------------------------------------------------------------------
; 3. Copying: every line of INSTALL.INF

p_copy: lda #<b_copy
        ldx #>b_copy
        jsr page
        jsr picture
        inc led                 ; (the drive's light blinks: stopped)
        say PRG_ROW-2, 16, t_copying
        say TM_ROW, 14, t_time
        jsr tm_start
        lda #PRG_ROW            ; the bar's trough
        ldx #3
        ldy #COL_BTN
        jsr row_col
        lda #COL_PAPER
        sta COLRAM+PRG_ROW*40+2
        sta COLRAM+PRG_ROW*40+37
        lda #<t_stop
        ldx #>t_stop
        jsr status
        lda #0
        sta VIC_SPENA           ; (no pointer over the bus)
        sta done
        sta done+1
        sta count
        sta barn
        sta nkept
        sta nstart
        sta cur                 ; the folder now: home
        sta deep
        sta err
        jsr u_find              ; the Ultimate's own drive: fast
        jsr s_find              ; the disk's image there: fast too
        jsr inf_name            ; the list there: gone until all is done
        cmdt c_scr              ;  (in home, before 0.86 was; in SYSTEM)
        jsr command_n
        jsr sys_dir
        bcs @drv
        cmdt c_scr
        jsr command_n
        jsr inf_first
@l:     jsr inf_line            ; the next one: carry set: all done
        bcs @last
        jsr go_dir
        bcs @drv
        jsr upd_same            ; the same as there: not copied
        bcs :+
        jsr stopped
        bcc @l
        lda #2
        bcs @fail
:       lda l_type              ; a file of ours that was in home once
        cmp #'X'
        bne :+
        cmdt c_scr
        jsr command_n
        jmp @l
:
        jsr one
        bcc :+
        cmp #3                  ; (not by the Ultimate: over the bus)
        beq :-
        bne @fail               ; (always)
:
        inc count
        lda blk
        clc
        adc done
        sta done
        bcc :+
        inc done+1
:       jsr bar_draw
        jmp @l
@fail:  sta err                 ; 1 read wrong, 2 stopped, 0 the drive's
        jmp @end
@drv:   lda #0
        sta err
@bad:   jmp @end
@last:  jsr sys_dir
        bcs @drv
        jsr put_inf             ; the list itself, then the starters
        bcs @drv
        lda flat
        bne :+
        jsr starters
        bcs @drv
:       jsr tm_get              ; (what it took)
        jsr bus_off
        jsr mouse_back
        jmp p_done
@end:   jsr tm_get
        lda flat                ; (to the root, the answer kept)
        bne :+
        jsr st_keep
        cmdt c_root
        jsr command
        jsr st_back
:       jsr bus_off
        jsr mouse_back
        jmp p_failed

mouse_back:
        jsr s_end               ; (the image closed)
        lda #0
        sta led
        sta NDX
        sta mouse_on            ; (it shows again when it moves)
        rts

; go_dir: the current directory: the line's folder (l_fold, l_flen; none:
; home), under home. Carry set: the drive's error
go_dir: lda flat
        bne @ok
        ldx l_flen              ; the folder's mark: a sum (tools/mkdisk.py:
        beq :++                 ;  no two alike, none 0); home's 0
        lda #0
:       asl a
        adc l_fold-1,x
        dex
        bne :-
        tax
:       cpx cur
        beq @ok
        stx ss
        jsr cd_home
        bcs @r
        lda ss
        sta cur
        beq @ok
        lda #0
        sta se
@seg:   ldy se                  ; MD:NAME, CD:NAME, each of APPS/GAMES
        sty ss
:       lda l_fold,y
        iny
        cpy l_flen
        beq @e
        cmp #'/'
        bne :-
@e:     sty se                  ; (past it, and its "/")
        cmdt c_md
        jsr command_c
        bcc :+
        cmp #63                 ; (there already)
        bne @bad
:       cmdt c_cd
        jsr command_c
        bcs @r
        inc deep
        lda se
        cmp l_flen
        bcc @seg
@ok:    clc
        rts
@bad:   sec
@r:     rts

; sys_dir: the current directory: home's SYSTEM
sys_dir:
        ldx #6
        stx l_flen
:       lda t_sys-1,x
        sta l_fold-1,x
        dex
        bne :-
        jmp go_dir

cd_home:
        lda flat
        bne :+
        lda cur
        beq :+
        lda #0
        sta cur
@up:    cmdt c_up
        jsr command
        bcs @r2
        dec deep
        bne @up
:       clc
@r2:    rts

; one: the line's file copied. Carry set: A = 0 the drive's error (stbuf),
; 1 not as the build made it, 2 stopped
one0:   say TM_ROW+2, 10, t_blank
        jsr u_row               ; (direct, or why not)
        jsr s_row
        say PRG_ROW+2, 9, t_blank
        lda l_nlen              ; its name, centred
        lsr a
        eor #$FF
        sec
        adc #20
        tax
        lda #PRG_ROW+2
        jsr at
        ldx #0
:       lda l_name,x
        stx tx
        jsr putc
        ldx tx
        inx
        cpx l_nlen
        bcc :-
        lda #PRG_ROW+4          ; 12 OF 111
        ldx #16
        jsr at
        lda count
        clc
        adc #1
        ldx #0
        jsr put_num
        lda #<t_of
        ldx #>t_of
        jsr puts
        lda files
        ldx #0
        jsr put_num
        lda l_keep              ; the user's, there already: kept
        beq @rd
        lda dst
        jsr there
        bcs @rd
        inc nkept
        clc
        rts
@rd:    lda src
        jsr f_part              ; the file into FBUF
        bcs @r
        jsr sum                 ; as the build made it?
        lda more                ; (a long one: f_out sees it at its end)
        bne @out
        jsr sum_ok
        bcs @r
        jsr patch               ; (RUN64's home)
@out:   jsr f_out
        bcs @r
        jmp u_check             ; (the first one: read back)
@r:     rts

; sum_ok: sm the line's sum? Carry set, A = 1: not
sum_ok: lda sm
        cmp l_sum
        bne :+
        lda sm+1
        cmp l_sum+1
        bne :+
        clc
        rts
:       lda #1
        sec
        rts

; there: the file l_name on drive A: carry clear when it is there (opened
; for reading, closed again)
there:  ldx #'R'
        jsr f_open
        php
        jsr f_close
        plp
        rts

; f_in: l_name from drive A to FBUF, fend its end. Carry set: A as one's
; (1: too long)
f_in:   jsr f_part
        bcs :+
        lda more
        beq :+                  ; (carry clear)
        jsr src_end
        lda #1
        sec
:       rts

; src_end: a file still open for its next part, closed
src_end:
        lda #0
        sta more
        ldx s_act
        beq :+
        sta s_act
        rts
:
        jmp f_close

; f_part: as f_in, but a file longer than FBUF stays open, more 1: f_next
; its next part
f_part: ldx #0
        stx more
        jmp s_first
f_bus:
        ldx #'R'
        jsr f_open
        bcc f_next
        jsr f_close
        lda #0
        sec
        rts
f_next: lda s_act
        beq :+
        jmp s_next
:       lda #0
        sta more
        lda #<FBUF
        sta bp
        lda #>FBUF
        sta bp+1
@l:     jsr stopped
        bcs @stop
        ldy #FN_READ
        lda #0
        ldx #CHUNK
        jsr f_rw
        php
        pha
        txa                     ; what came
        clc
        adc bp
        sta bp
        tya
        adc bp+1
        sta bp+1
        pla
        plp
        bcs @end
        lda bp+1
        cmp #>FBUF_END
        bcc @l
        inc more
        bne @to                 ; (always)
@end:   cmp #FE_EOF
        bne @err
        jsr f_close
@to:    lda bp
        sta fend
        lda bp+1
        sta fend+1
        clc
        rts
@err:   jsr f_close
        jsr status_get
        lda #0
        sec
        rts
@stop:  jsr f_close
        lda #2
        sec
        rts

; f_out: FBUF to fend written as l_name on the destination, over the one
; there; then a long one's other parts (more), read in turn, both files
; open, and its sum checked. Carry set: A as one's, the file scratched
f_out:  jsr f_out1
        bcc :+
        cmp #3                  ; the Ultimate would not: the bus, when
        sec                     ;  all of it is still in FBUF
        bne :+
        lda parts
        beq f_out
        lda #3
:       rts
f_out1: lda more
        sta parts
        lda #LF_OUT
        sta flf
        jsr f_wr
        php
        pha
        lda #LF_FILE
        sta flf
        lda more                ; (not read to its end)
        beq :+
        jsr src_end
:       pla
        plp
        rts
f_wr:   cmdt c_scr              ; S:NAME (01; 62 on some)
        jsr command_n
        lda dst
        ldx #'W'
        jsr f_open
        bcc :+
        jsr f_close
        lda #0
        sec
        rts
:       lda u_on                ; the Ultimate's: made; its bytes there
        beq @buf
        jsr f_close
        jsr status_get
        jsr u_begin
        bcc @buf
        jmp u_off
@buf:   lda #<FBUF
        sta bp
        lda #>FBUF
        sta bp+1
@l:     jsr stopped
        bcc :+
        jmp @stop
:       lda fend                ; what is left, CHUNK pages at most
        sec
        sbc bp
        tay
        lda fend+1
        sbc bp+1
        tax
        tya
        bne :+
        cpx #0
        beq @done
:       cpx #CHUNK
        bcc :+
        ldx #CHUNK
        lda #0
:       sta wn
        stx wn+1
        jsr o_rw
        bcs @err
        lda bp
        clc
        adc wn
        sta bp
        lda bp+1
        adc wn+1
        sta bp+1
        jmp @l
@done:  lda more
        beq @last
        lda #LF_FILE            ; the next part
        sta flf
        jsr f_next
        ldx #LF_OUT
        stx flf
        bcs @src
        jsr sum_on
        jmp @buf
@src:   pha                     ; (0: its answer in stbuf)
        jsr st_keep
        jsr o_close
        cmdt c_scr
        jsr command_n
        jsr st_back
        pla
        sec
        rts
@last:  lda u_act
        beq :+
        jsr u_last              ; (read back: the same?)
        bcc @pt
        rts
:       jsr f_close
        jsr status_get          ; (72, disk full, comes here)
        bcs @bad
@pt:    lda parts
        beq :+
        jsr sum_ok
        bcc :+
        cmdt c_scr
        jsr command_n
        lda #1
        sec
        rts
:       clc
        rts
@err:   lda u_act
        beq :+
        jmp u_off
:       jsr f_close
        jsr status_get
@bad:   jsr st_keep
        cmdt c_scr
        jsr command_n
        jsr st_back
        lda #0
        sec
        rts
@stop:  jsr o_close
        cmdt c_scr
        jsr command_n
        lda #2
        sec
        rts

; stopped: carry set when RUN/STOP is held
stopped:
        lda led                 ; the copying page: the light, each KB
        beq :+
        eor #$80
        sta led
        asl a
        lda #COL_ON
        bcc @l
        lda #COL_FRAME
@l:     sta LED
        jsr tm_tick
:       lda STKEY
        cmp #$7F
        beq :+
        clc
        rts
:       sec
        rts

; sum: sm = FBUF to fend, as tools/mkdisk.py: each byte added to twice the
; sum and its bit 15; sum_on: a long file's next part added
sum:    lda #0
        sta sm
        sta sm+1
sum_on: lda #0
        sta bp
        lda #>FBUF
        sta bp+1
        ldy #0
@l:     lda bp+1
        cmp fend+1
        bne :+
        cpy fend
        beq @r
:       asl sm
        rol sm+1
        lda (bp),y
        adc sm
        sta sm
        bcc :+
        inc sm+1
:       iny
        bne @l
        inc bp+1
        bne @l
@r:     rts
        .assert <FBUF = 0, error, "sum: FBUF a page"

; patch: RUN64 in FBUF (l_name): its field HOME: gets the folder, "/"
patch:  lda flat
        bne @r
        jsr is_run64
        bne @r
        jsr find_f              ; (not there: an older RUN64, as it is)
        bcc field
@r:     rts
; find_f: bp at "HOME:" in FBUF, its whole field before fend (what is past
; it is the last file's); carry set: none
find_f: lda #<FBUF
        sta bp
        lda #>FBUF
        sta bp+1
@f:     lda bp                  ; bp + 17 <= fend: "HOME:", the length,
        clc                     ;  HM_MAX bytes
        adc #5+1+HM_MAX
        tax
        lda bp+1
        adc #0
        tay
        cpx fend
        tya
        sbc fend+1
        bcc @c
        bne @no                 ; (past it; equal: only at the very end)
        cpx fend
        bne @no
@c:     ldy #4
:       lda (bp),y
        cmp t_home,y
        bne @n
        dey
        bpl :-
        clc
        rts
@n:     inc bp
        bne @f
        inc bp+1
        bne @f
@no:    sec
        rts
; field: the length and the path after the "HOME:" at bp
field:  ldy #5
        ldx flen
        inx
        txa
        sta (bp),y
        ldx #0
:       iny
        lda fold,x
        sta (bp),y
        inx
        cpx flen
        bcc :-
        iny
        lda #'/'
        sta (bp),y
        rts

; put_inf: INSTALL.INF as it was read, in home
put_inf:
        jsr inf_name
        lda #<INF               ; to FBUF
        sta cp
        lda #>INF
        sta cp+1
        lda #<FBUF
        sta bp
        lda #>FBUF
        sta bp+1
        ldx #>(INF_END-INF)
        ldy #0
:       lda (cp),y
        and #$7F                ; (without the marks)
        sta (bp),y
        iny
        bne :-
        inc cp+1
        inc bp+1
        dex
        bne :-
        lda iend
        sta fend
        lda iend+1
        clc
        adc #>(FBUF-INF)
        sta fend+1
        jmp f_out
        .assert <INF = 0 && <FBUF = 0, error, "put_inf: pages"

; starters: RUN64 in home, BOOT64, UBENCH, CLI at the root (cmds/home64.s), each over one
; of ours or where there is none; another's file stays (nstart: how many)
starters:
        lda #0
        sta sn
        sta foreign
        jsr cd_home
        bcc @l
        rts
@l:     lda sn
        cmp #1
        bne :+
        cmdt c_root
        jsr command
        bcs @r1
:       lda sn
        asl a
        asl a
        asl a
        tay                     ; its name: 8 bytes each, the length first
        lda st_names,y
        sta l_nlen
        ldx #0
:       lda st_names+1,y
        sta l_name,x
        iny
        inx
        cpx l_nlen
        bcc :-
        lda #'P'
        sta l_type
        lda dst
        jsr there
        bcs @mk
        lda dst                 ; one there: ours?
        jsr f_in
        bcc :+
@r1:    rts
:
        lda fend+1              ; (3 pages at most, with the field)
        cmp #>(FBUF+$300)
        bcs @not
        jsr find_f
        bcs @not
@mk:    ldy #0                  ; the image, the name to run, home
:       lda ho_img,y
        sta FBUF,y
        lda ho_img+$100,y
        sta FBUF+$100,y
        lda ho_img+$200,y
        sta FBUF+$200,y
        iny
        bne :-
        lda #<(FBUF+HO_SIZE)
        sta fend
        lda #>(FBUF+HO_SIZE)
        sta fend+1
        jsr find_f
        jsr field
        lda sn
        asl a
        asl a
        asl a
        tax
        ldy #0
:       lda st_runs,x
        sta FBUF+HO_NLEN,y
        inx
        iny
        cpy #8
        bcc :-
        jsr f_out
        bcs @r
        inc nstart
@next:  inc sn
        lda sn
        cmp #4
        bcs :+
        jmp @l
:       clc
@r:     rts
@not:   lda #1
        sta foreign
        bne @next

; tm_start: the clock from 0:00; tm_tick: the copying page's time, when
; the second is another; tm_get: tmb = the time, "1:02:03", blanks for
; what is 0 before the minutes. X, Y kept
tm_start:
        lda CIA2_CRB
        and #$7F
        sta CIA2_CRB
        lda PALNTS              ; (the mains: 50 Hz with PAL)
        lsr a
        lda CIA2_CRA
        and #$6F                ; (and no timer loaded again)
        bcc :+
        ora #$80
:       sta CIA2_CRA
        lda #0
        sta CIA2_TODH
        sta CIA2_TODM
        sta CIA2_TODS
        sta CIA2_TOD10          ; (it starts)
        lda #$FF
        sta tms
tm_tick:
        lda CIA2_TODS
        cmp tms
        beq tm_r
        jsr tm_get
        txa
        pha
        ldx #6
:       lda tmb,x
        ora #$80
        sta SCREEN+TM_ROW*40+19,x
        dex
        bpl :-
        pla
        tax
tm_r:   rts
tm_get: lda CIA2_TODH
        and #$1F
        jsr tm_lo
        sta tmb
        lda CIA2_TODM
        pha
        jsr tm_hi
        sta tmb+2
        pla
        jsr tm_lo
        sta tmb+3
        lda CIA2_TODS
        sta tms
        jsr tm_hi
        sta tmb+5
        lda tms
        jsr tm_lo
        sta tmb+6
        lda CIA2_TOD10
        lda #':'
        sta tmb+1
        sta tmb+4
        lda tmb                 ; no hours: blank, and the tens of minutes
        cmp #'0'
        bne tm_r
        lda #' '
        sta tmb
        sta tmb+1
        lda tmb+2
        cmp #'0'
        bne tm_r
        lda #' '
        sta tmb+2
        rts
tm_hi:  lsr a
        lsr a
        lsr a
        lsr a
tm_lo:  and #$0F
        ora #'0'
        rts

; tm_say: tmb at dp, without its blanks
tm_say: ldx #0
:       lda tmb,x
        cmp #' '
        beq :+
        stx tx
        jsr putc
        ldx tx
:       inx
        cpx #7
        bcc :--
        rts

; ---------------------------------------------------------------------------
; 4. Finished, or not

p_done: lda #<b_done
        ldx #>b_done
        jsr page
        jsr picture
        lda #11                 ; RUN64 0.86 IS INSTALLED: 23 FILES
        ldx #5
        jsr at
        jsr put_label
        lda #<t_d1
        ldx #>t_d1
        jsr puts
        lda count
        jsr put_files
        say 12, 5, t_took
        jsr tm_say
        jsr u_done
        jsr s_done              ; and how it was read
        say 14, 5, t_d2
        lda flat
        beq :+
        say 15, 7, t_load_r
        jmp @n
:       say 15, 7, t_load_b
@n:     lda dst
        jsr put_dec
        say 16, 7, t_run
        lda nkept
        beq :+
        say 18, 5, t_kept
        lda nkept
        ldx #0
        jsr put_num
        say 19, 5, t_kept2
:       lda flat
        bne :+
        say 20, 5, t_lang
        lda foreign
        beq :+
        say 21, 5, t_foreign
        say 22, 5, t_foreign2
:       lda #<t_ddone
        ldx #>t_ddone
        jsr status
@k:     jsr key
        cmp #KEY_RETURN
        beq @q
        jsr is_quit
        bcc @k
@q:     jmp quit

p_failed:
        lda #<b_fail
        ldx #>b_fail
        jsr page
        jsr picture
        lda err
        cmp #2
        beq @stop
        say 11, 5, t_f1
        jmp :+
@stop:  say 11, 5, t_f0
:       lda #13                 ; the file it was at
        ldx #5
        jsr at
        ldx #0
:       lda l_name,x
        stx tx
        jsr putc
        ldx tx
        inx
        cpx l_nlen
        bcc :-
        say 15, 5, t_fcop       ; FILES COPIED: 12 OF 111
        lda count
        ldx #0
        jsr put_num
        lda #<t_of
        ldx #>t_of
        jsr puts
        lda files
        ldx #0
        jsr put_num
        say 16, 5, t_took
        jsr tm_say
        say 18, 5, t_f2
        say 19, 5, t_f3
        lda err
        beq @d
        cmp #1
        bne :+
        lda #<t_wrong
        ldx #>t_wrong
        jsr status_e
        jmp @k
:       lda #<t_stopd
        ldx #>t_stopd
        jsr status
        jmp @k
@d:     jsr status_st
@k:     jsr key
        cmp #'T'
        beq @t
        cmp #KEY_RETURN
        beq @t
        jsr is_quit
        bcc @k
        jmp quit
@t:     jmp p_where

; ---------------------------------------------------------------------------
; INSTALL.INF

; inf_read: read whole from the source into INF, its first line looked at:
; need, files. Carry set: not there, or not one
inf_read:
        lda #0
        sta inf_ok
        jsr inf_name
        jsr src_on              ; (only the source's command channel)
        lda src
        jsr f_in
        php
        jsr src_off
        plp
        bcs @no
        lda fend+1              ; to INF, its end marked by a 0
        sec
        sbc #>(FBUF-INF)
        cmp #>INF_END
        bcs @no
        sta iend+1
        lda fend
        sta iend
        ldx #>(INF_END-INF)
        lda #>FBUF
        sta bp+1
        lda #>INF
        sta cp+1
        lda #0
        sta bp
        sta cp
        tay
:       lda (bp),y
        sta (cp),y
        iny
        bne :-
        inc bp+1
        inc cp+1
        dex
        bne :-
        lda iend
        sta cp
        lda iend+1
        sta cp+1
        lda #0
        tay
        sta (cp),y
        jmp inf_head
@no:    sec
        rts
; inf_head: need, files from the first line; ip at the second. Carry set:
; not a list
inf_head:
        jsr inf_start
:       jsr inf_get             ; past the label
        beq @no
        cmp #','
        bne :-
        jsr inf_num
        lda num
        sta need
        lda num+1
        sta need+1
        jsr inf_num
        lda num
        sta files
        beq @no
        clc
        rts
@no:    sec
        rts

inf_start:
        lda #<INF
        sta ip
        lda #>INF
        sta ip+1
        rts
; inf_name: l_name, l_type: INSTALL.INF
inf_name:
        ldx #t_inf_n-1
:       lda t_inf,x
        sta l_name,x
        dex
        bpl :-
        lda #t_inf_n
        sta l_nlen
        lda #'S'
        sta l_type
        rts
; inf_first: the place at the first file's line
inf_first:
        jsr inf_start
:       jsr inf_get
        beq :+
        cmp #KEY_RETURN
        bne :-
:       rts
; inf_get: A = the next character, the place on (at the 0: 0, stays)
inf_get:
        ldy #0
        lda (ip),y
        beq :+
        inc ip
        bne :+
        inc ip+1
:       and #$7F                ; (bit 7: instupd.inc's mark)
        rts
; inf_num: num = the decimal number up to a "," or the line's end (eaten)
inf_num:
        lda #0
        sta num
        sta num+1
@l:     jsr inf_get
        sec
        sbc #'0'
        cmp #10
        bcs @r
        pha
        lda num+1               ; num x 10 + it
        sta th
        lda num
        asl a
        rol th
        asl a
        rol th
        adc num
        sta num
        lda th
        adc num+1
        sta num+1
        asl num
        rol num+1
        pla
        clc
        adc num
        sta num
        bcc @l
        inc num+1
        bne @l
@r:     rts

; inf_line: the next file: l_fold (l_flen), l_name (l_nlen), l_type, blk,
; l_sum, l_keep. Carry set: no more
inf_line:
        ldy #0
        lda (ip),y
        and #$80
        sta l_same
        ldx #0
@f:     jsr inf_get
        beq @end
        cmp #','
        beq :+
        sta l_fold,x
        inx
        cpx #FMAX+1             ; ("APPS/DEMOS": 10, the longest)
        bcc @f
        bcs @end
:       stx l_flen
        ldx #0
@n:     jsr inf_get
        beq @end
        cmp #','
        beq :+
        sta l_name,x
        inx
        cpx #17
        bcc @n
        bcs @end
:       stx l_nlen
        lda #0
        sta l_keep
        jsr inf_get
        sta l_type
        cmp #'X'                ; (a name alone)
        beq @e
        jsr inf_get             ; (",")
        jsr inf_num
        lda num
        sta blk
        jsr hex2
        sta l_sum+1
        jsr hex2
        sta l_sum
@e:     jsr inf_get
        beq :+
        cmp #KEY_RETURN
        beq :+
        cmp #'K'
        bne @e
        sta l_keep
        beq @e
        bne @e
:       clc
        rts
@end:   sec
        rts
hex2:   jsr @d
        asl a
        asl a
        asl a
        asl a
        sta th
        jsr @d
        ora th
        rts
@d:     jsr inf_get
        sec
        sbc #'0'
        cmp #10
        bcc :+
        sbc #7
:       rts

; on_home: carry set when INSTALLER runs from a run64 it installed: HOME
; is on this drive
on_home:
        lda src
        cmp HM_DRV
        bne @no
        lda HM_MARK
        cmp #HM_SET
        bne @no
        sec
        rts
@no:    clc
        rts
HM_NOCODE = 1
        .include "home.inc"

; ---------------------------------------------------------------------------
; The disks: every call through the file API's stub (common/fstub.inc)

bus_on: lda #0
        sta VIC_SPENA
        lda s_sel               ; (an image: no drive)
        bne :+
        lda src
        ldx #LF_SRC
        jsr ch_open
:       lda dst
        ldx #LF_DST
        jsr ch_open
        lda s_sel               ; (what they had to say before)
        bne :+
        jsr stat_s
:        jmp status_get
bus_off:
        lda s_sel
        bne :+
        ldx #LF_SRC
        jsr ch_close
:        ldx #LF_DST
        ; (on to ch_close)
ch_close:
        stx fcb+FC_LFN
        ldy #FN_CLOSE
        jmp call
; ch_open: drive A's command channel as file X
ch_open:
        sta fcb+FC_DEV
        stx fcb+FC_LFN
        lda #15
        sta fcb+FC_SA
        lda #0
        sta fcb+FC_NLEN
        ldy #FN_OPEN
call:   lda #<fcb
        ldx #>fcb
        jmp fs_call

; f_open: l_name,T,X (X: R or W) on drive A opened as flf. Carry set:
; the drive's answer (stbuf) says no
f_open: sta fcb+FC_DEV
        stx tx
        ldx #0
:       lda l_name,x
        sta cbuf,x
        inx
        cpx l_nlen
        bcc :-
        lda #','
        sta cbuf,x
        sta cbuf+2,x
        lda l_type
        sta cbuf+1,x
        lda tx
        sta cbuf+3,x
        txa
        clc
        adc #4
f_opn2: sta fcb+FC_NLEN         ; (cbuf as it is, A long, on FC_DEV)
        lda #<cbuf
        sta fcb+FC_NAME
        lda #>cbuf
        sta fcb+FC_NAME+1
        lda flf
        sta fcb+FC_LFN
        sta fcb+FC_SA
        ldy #FN_OPEN
        jsr call
        bcs @r
        lda fcb+FC_DEV
        cmp dst
        beq status_get
        bne stat_s
@r:     rts
f_close:
        ldx flf
        jmp ch_close

; f_rw: Y = FN_READ or FN_WRITE, A/X the length, at bp
f_rw:   sta fcb+FC_LEN
        stx fcb+FC_LEN+1
        lda flf
        sta fcb+FC_LFN
        lda bp
        sta fcb+FC_BUF
        lda bp+1
        sta fcb+FC_BUF+1
        lda #0
        sta fcb+FC_STOP
        beq call

; status_get, stat_s: the destination's, the source's answer into stbuf
; (stn its length); A = its number, carry set when it is an error (20 on)
stat_s: ldx #LF_SRC
        .byte $2C
status_get:
        ldx #LF_DST
        stx fcb+FC_LFN
        lda #<stbuf
        sta fcb+FC_BUF
        lda #>stbuf
        sta fcb+FC_BUF+1
        lda #38
        sta fcb+FC_LEN
        lda #0
        sta fcb+FC_LEN+1
        lda #KEY_RETURN
        sta fcb+FC_STOP
        ldy #FN_READ
        jsr call
        stx stn
        cpx #2                  ; (no answer: an error)
        bcc @no
        lda stbuf
        and #$0F
        sta th
        asl a
        asl a
        adc th
        asl a
        sta th
        lda stbuf+1
        and #$0F
        clc
        adc th
        cmp #73                 ; (73: what it says after a reset)
        bne :+
        lda #0
:       cmp #20
        rts
@no:    lda #0
        sta stn
        lda #99
        sec
        rts

st_keep:
        ldx #39
:       lda stbuf,x
        sta stb2,x
        dex
        bpl :-
        lda stn
        sta stn2
        rts
st_back:
        ldx #39
:       lda stb2,x
        sta stbuf,x
        dex
        bpl :-
        lda stn2
        sta stn
        rts

; command: the text A/X (0 at its end) to the destination's command
; channel; command_f: and home's folder; command_c: and l_fold's part, ss to se;
; command_n: and l_name. A, carry: as status_get
command:
        jsr c_text
c_send: stx fcb+FC_LEN
        lda #0
        sta fcb+FC_LEN+1
        sta fcb+FC_STOP
        lda #<cbuf
        sta fcb+FC_BUF
        lda #>cbuf
        sta fcb+FC_BUF+1
        lda #LF_DST
        sta fcb+FC_LFN
        ldy #FN_WRITE
        jsr call
        jmp status_get
command_f:
        jsr c_text
        ldy #0
:       lda fold,y
        sta cbuf,x
        inx
        iny
        cpy flen
        bcc :-
        bcs c_send
command_c:
        jsr c_text
        ldy ss
:       lda l_fold,y
        cmp #'/'
        beq c_send
        sta cbuf,x
        inx
        iny
        cpy se
        bcc :-
        bcs c_send
command_n:
        jsr c_text
        ldy #0
:       lda l_name,y
        sta cbuf,x
        inx
        iny
        cpy l_nlen
        bcc :-
        bcs c_send
c_text: sta cp
        stx cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta cbuf,y
        iny
        bne :-
:       tya
        tax
        rts

; room: free = the destination's blocks free, by its directory's last line
; ("$:INSTALL.INF", so it is short). Carry set: the drive's error
room:   lda dst
        sta fcb+FC_DEV
        lda #LF_FILE
        sta fcb+FC_LFN
        lda #0
        sta fcb+FC_SA
        lda #t_dir_n
        sta fcb+FC_NLEN
        lda #<t_dir
        sta fcb+FC_NAME
        lda #>t_dir
        sta fcb+FC_NAME+1
        ldy #FN_OPEN
        jsr call
        bcs @x
        lda #<FBUF
        sta bp
        lda #>FBUF
        sta bp+1
        ldy #FN_READ
        lda #0
        ldx #2                  ; (512 bytes: three lines at most)
        jsr f_rw
        stx fend
        tya
        clc
        adc #>FBUF
        sta fend+1
        jsr f_close
        lda fend+1              ; the last line's number: "BLOCKS" is after
        cmp #>FBUF              ;  it, found from the end
        bne :+
        lda fend
        cmp #40
        bcc @x
:       lda #<(FBUF+2)
        sta bp
        lda #>(FBUF+2)
        sta bp+1
@l:     ldy #2                  ; the line's number, then past its text
        lda (bp),y
        sta free
        iny
        lda (bp),y
        sta free+1
:       iny
        lda (bp),y
        bne :-
        iny
        tya
        clc
        adc bp
        sta bp
        bcc :+
        inc bp+1
:       ldy #1                  ; a link of 0: the end
        lda (bp),y
        beq @ok
        lda bp+1
        cmp fend+1
        bcc @l
        bne @ok
        lda bp
        cmp fend
        bcc @l
@ok:    jmp status_get
@x:     jsr f_close
        jsr status_get
        sec
        rts


; ---------------------------------------------------------------------------
; Keys and the mouse

; key: A = a key, or a click's
key:    lda VIC_RASTER          ; once a frame
        cmp #250
        bne key
:       lda VIC_RASTER
        cmp #250
        beq :-
        jsr mouse
        bcs @r
        jsr GETIN
        beq key
@r:     rts

is_quit:                        ; carry set: a key that quits
        cmp #'Q'
        beq @y
        cmp #KEY_CBM_Q
        beq @y
        cmp #KEY_CLOSE
        beq @y
        cmp #KEY_STOP
        beq @y
        clc
        rts
@y:     sec
        rts

; ask: the question A/X on the status line: carry clear Y (or RETURN)
ask:    jsr status_e
ask1:   jsr mouse_back          ; (the question is there)
@k:     jsr key
        cmp #'Y'
        beq @y
        cmp #KEY_RETURN
        beq @y
        cmp #'N'
        beq @n
        jsr is_quit
        bcs @n
        cmp #KEY_LEFT
        bne @k
@n:     sec
        rts
@y:     lda #0
        sta VIC_SPENA
        lda #<t_wait
        ldx #>t_wait
        jsr status
        clc
        rts

; mouse: the pointer follows; a click: carry set, A its key (a button's,
; the close box's, a drive's row)
mouse:  jsr mouse_get
        jsr joy_keys
        lda mdx
        ora mdy
        beq @still
        lda mouse_on
        bne @still
        inc mouse_on
        jsr pointer_on
@still: lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @no
        txa
        beq @no
        lda mouse_on
        beq @no
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       cmp #BAR_ROW
        bne :+
        ldx mc_col
        lda bar_key,x
        beq @no
        sec
        rts
:       ldx where               ; the drives, on their page
        beq @no
        cpx #2                  ; (the disk images', on theirs)
        bne :+
        jmp pk_click
:
        cmp #FLD_ROW
        bne :+
        lda #'F'
        sec
        rts
:       cmp #SRC_ROW
        bne :+
        lda #'S'
        sec
        rts
:       sec
        sbc #DRV_ROW
        bcc @no
        cmp #DRV_N
        bcs @no
        adc #DRV_CLICK
        sec
        rts
@no:    clc
        rts

; ---------------------------------------------------------------------------
; The screen

; page: a new page: paper, the title bar, the button bar A/X
page:   sta bar_p+1
        stx bar_p+2
        ldy #0                  ; where: the drives' page (its clicks)
        cmp #<b_where
        bne :+
        iny
:       sty where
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
        lda #COL_FRAME
        sta VIC_BORDER
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        lda #COL_TITLE_ROM
        sta COLRAM,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #COL_CLOSE
        sta COLRAM
        lda #CH_BLOCK
        sta SCREEN+1
        say 0, 2, t_title
        ; (on to draw_bar)

; draw_bar: ^X: the button after it is the key X's, a space the paper
draw_bar:
        ldx #0                  ; X: the text, Y: the column
        ldy #0
        stx bkey
        stx kcol
@n:     jsr bar_p
        beq @rest
        inx
        cmp #'^'
        bne :+
        jsr bar_p
        sta bkey
        lda #COL_KEY
        sta kcol
        bne @n
:       cmp #' '
        bne :+
        lda #0
        sta bkey
        lda #CH_BLOCK
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        bne @c
:       jsr scr_rev
        sta SCREEN+BAR_ROW*40,y
        lda kcol
        bne @c
        lda #COL_BTN
@c:     sta COLRAM+BAR_ROW*40,y
        lda #0
        sta kcol
        lda bkey
        sta bar_key,y
        iny
        bne @n
@rest:  lda #0
        sta bar_key,y
        iny
        cpy #40
        bcc @rest
        rts
bar_p:  lda $FFFF,x
        rts

; picture: a disk, an arrow, the big drive, rows 3 to 9
picture:
        lda #<pic_c
        ldx #>pic_c
        jsr pic_at
        .word SCREEN+PIC_ROW*40+PIC_COL
        lda #<pic_k
        ldx #>pic_k
        jsr pic_at
        .word COLRAM+PIC_ROW*40+PIC_COL
        rts
; pic_at: the table A/X to the place after the JSR
pic_at: sta cp
        stx cp+1
        pla                     ; (the JSR's last byte: 1 before)
        sta bp
        pla
        sta bp+1
        ldy #1
        lda (bp),y
        sta dp
        iny
        lda (bp),y
        sta dp+1
        lda bp
        clc
        adc #2
        tax
        lda bp+1
        adc #0
        pha
        txa
        pha
        ldx #PIC_H
@r:     ldy #PIC_W-1
:       lda (cp),y
        sta (dp),y
        dey
        bpl :-
        lda cp
        clc
        adc #PIC_W
        sta cp
        bcc :+
        inc cp+1
:       lda dp
        clc
        adc #40
        sta dp
        bcc :+
        inc dp+1
:       dex
        bne @r
        rts

; bar_draw: the progress bar: 34 cells x done / need
bar_draw:
@l:     lda barn                ; the next cell when done x 34 > barn x need:
        cmp #34                 ;  barn's own threshold, bar_t, adds need
        bcs @r                  ;  each cell, against done x 34
        lda #0
        sta acc
        sta acc+1
        sta acc+2
        ldx #34
:       lda acc
        clc
        adc done
        sta acc
        lda acc+1
        adc done+1
        sta acc+1
        bcc :+
        inc acc+2
:       dex
        bne :--
        ldx barn
        inx
:       lda acc
        sec
        sbc need
        sta acc
        lda acc+1
        sbc need+1
        sta acc+1
        bcs :+
        dec acc+2
        bmi @r
:       dex
        bne :--
        ldx barn
        lda #COL_ON
        sta COLRAM+PRG_ROW*40+3,x
        inc barn
        bne @l
@r:     rts

; row_col: row A, columns X to 37: blank, in colour Y
row_col:
        sty tc
        stx tx
        jsr row_at
        ldy #37
:       lda #CH_BLOCK
        sta (dp),y
        lda dp+1
        pha
        clc
        adc #>(COLRAM-SCREEN)
        sta dp+1
        lda tc
        sta (dp),y
        pla
        sta dp+1
        dey
        cpy tx
        bcs :-
        rts

; at: dp at row A, column X
at:     stx tx
        jsr row_at
        lda dp
        clc
        adc tx
        sta dp
        bcc :+
        inc dp+1
:       rts
row_at: sta dp                  ; dp = SCREEN + 40 A
        lda #0
        sta dp+1
        lda dp
        asl a
        asl a
        adc dp                  ; (5 A: 124 at most)
        ldy #3
:       asl a
        rol dp+1
        dey
        bne :-
        sta dp
        lda dp+1
        clc
        adc #>SCREEN
        sta dp+1
        rts

; txt_at: the text A/X at the row and column in the two bytes after the JSR
txt_at: sta cp
        stx cp+1
        pla
        sta ip2
        pla
        sta ip2+1
        ldy #1
        jsr @g
        pha
        iny
        jsr @g
        tax
        lda ip2                 ; on past them
        clc
        adc #2
        tay
        lda ip2+1
        adc #0
        sta ip2+1
        sty ip2
        pla
        jsr at
        lda ip2+1
        pha
        lda ip2
        pha
        jmp puts1
@g:     lda ip2
        sta @a+1
        lda ip2+1
        sta @a+2
@a:     lda $FFFF,y
        rts

; puts: the text A/X (0 at its end) at dp; putc: the character A; dp on
puts:   sta cp
        stx cp+1
puts1:  ldy #0
:       lda (cp),y
        beq :+
        sty ty
        jsr putc
        ldy ty
        iny
        bne :-
:       rts
putc:   pha
        jsr scr_rev
        ldy #0
        sta (dp),y
        inc dp
        bne :+
        inc dp+1
:       pla
        rts
scr_rev:
        and #$7F
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; put_dec: A in decimal; put_num: A/X
put_dec:
        ldx #0
put_num:
        sta num
        stx num+1
        lda #0
        sta th                  ; (a digit written: the 0s after it too)
        ldx #4
@d:     ldy #'0'
:       lda num
        sec
        sbc p10l,x
        pha
        lda num+1
        sbc p10h,x
        bcc :+
        sta num+1
        pla
        sta num
        iny
        bne :-
:       pla
        tya
        cpy #'0'
        bne :+
        cpx #0
        beq :+
        ldy th
        beq @n
:       inc th
        stx tx
        jsr putc
        ldx tx
@n:     dex
        bpl @d
        rts
p10l:   .byte <1, <10, <100, <1000, <10000
p10h:   .byte >1, >10, >100, >1000, >10000

put_need:                       ; 2130 BLOCKS, 111 FILES
        lda need
        ldx need+1
        jsr put_num
        lda #<t_blocks
        ldx #>t_blocks
        jsr puts
        lda files
        ldx #0
        jsr put_num
        lda #<t_files
        ldx #>t_files
        jmp puts
put_label:                      ; INSTALL.INF's first field
        jsr inf_start
put_lab1:
:       jsr inf_get
        beq :+
        cmp #','
        beq :+
        jsr putc
        jmp :-
:       rts

; status: the text A/X on the status line; status_e: in the colour of
; messages and questions; status_st: the drive's answer
status: ldy #COL_BTN
        .byte $2C
status_e:
        ldy #COL_EDIT
        pha
        txa
        pha
        ldx #39
:       tya
        sta COLRAM+STA_ROW*40,x
        lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        dex
        bpl :-
        lda #STA_ROW
        ldx #1
        jsr at
        pla
        tax
        pla
        jmp puts
status_st:
        lda #<t_nil
        ldx #>t_nil
        jsr status_e
        ldx #0
:       cpx stn
        bcs :+
        lda stbuf,x
        cmp #KEY_RETURN
        beq :+
        stx tx
        jsr putc
        ldx tx
        inx
        cpx #38
        bcc :-
:       lda stn
        bne :+
        lda #<t_noans
        ldx #>t_noans
        jsr status_e
:       rts

PORTS_IRQ = 1                   ; the pointer moved by the IRQ
PORTS_IRQ_OWN = 1
PORTS_JOY = 1                   ; the joystick as the cursor keys, fire RETURN
        .include "ports.inc"

        .segment "RODATA"
; the starter (cmds/home64.s) and the place of its first field
ho_img: .incbin "home64.prg"
HO_SIZE = * - ho_img
HO_NLEN = 17                    ; the name's length, the name (12)
        .assert HO_SIZE <= $300, error, "starters: the image, 3 pages at most"
        .res $300 - HO_SIZE, 0  ; (copied by pages)
st_names: .byte 5, "RUN64", 0, 0
          .byte 6, "BOOT64", 0
          .byte 6, "UBENCH", 0
          .byte 3, "CLI", 0, 0, 0, 0
st_runs:  .byte 5, "RUN64", 0, 0
          .byte 5, "RUN64", 0, 0
          .byte 6, "UBENCH", 0
          .byte 3, "CLI", 0, 0, 0, 0
t_home:   .byte "HOME:"
c_sys:  .byte "CD:"
t_sys:  .byte "SYSTEM", 0

c_root: .byte "CD//", 0
c_md:   .byte "MD:", 0
c_rd:   .byte "RD:", 0
c_cd:   .byte "CD:", 0
c_up:   .byte "CD", $5F, 0
c_scr:  .byte "S:", 0
t_inf:  .byte "INSTALL.INF"
t_inf_n = * - t_inf
t_dir:  .byte "$:INSTALL.INF"
t_dir_n = * - t_dir
t_folder: .byte "RUN64"         ; (beside the disk images, /SD/RUN64; SYS64 to 0.86)
t_folder_n = * - t_folder
t_run64: .byte "RUN64"          ; the file whose field HOME: is filled
N_RUN64 = * - t_run64

b_welcome: .byte " ^CONTINUE ^QUIT", 0
b_where:   .byte " ^INSTALL ^SOURCE ^FOLDER ^BACK ^QUIT", 0
b_copy:    .byte 0
b_done:    .byte " ^QUIT", 0
b_fail:    .byte " ^TRY AGAIN ^QUIT", 0

t_title: .byte "INSTALLER  V", INSTALLER_VERSION, " ", 0
t_w1:    .byte "WELCOME. THIS PUTS RUN64 IN A", 0
t_w2:    .byte "FOLDER OF A BIG DRIVE.", 0
t_w3:    .byte "EVERYTHING ON ITS DISK IS COPIED;", 0
t_w4:    .byte "FILES OF YOUR OWN ARE LEFT ALONE.", 0
t_w5:    .byte "THE DISK ITSELF DOES NOT CHANGE.", 0
t_blocks: .byte " BLOCKS, ", 0
t_files: .byte " FILES", 0
t_wait:  .byte "ONE MOMENT", 0
t_ok:    .byte "RETURN GOES ON", 0
t_noinf: .byte "NO INSTALL.INF ON THIS DISK", 0
t_ishome: .byte "AN INSTALLED RUN64, NOT ITS DISK", 0
t_whdrv: .byte "INSTALL ON:", 0
t_look:  .byte "LOOKING FOR DRIVES", 0
t_nodrv: .byte "NO OTHER DRIVE TO INSTALL ON", 0
t_whsrc: .byte "INSTALL FROM:", 0
t_fold:  .byte "FOLDER: ", 0
t_shelp: .byte "RETURN: ANOTHER DRIVE OR DISK", 0
t_whelp: .byte "CRSR CHOOSES, RETURN INSTALLS", 0
t_type:  .byte "TYPE THE FOLDER'S NAME, THEN RETURN", 0
t_qflat: .byte "NO FOLDERS THERE. IN ITS ROOT? (Y/N)", 0
t_qthere: .byte "THAT FOLDER IS THERE. INTO IT? (Y/N)", 0
t_qfull: .byte "NOT ENOUGH ROOM. GO ON? (Y/N)", 0
t_full:  .byte "NOT ENOUGH ROOM. BLOCKS FREE: ", 0
t_copying: .byte "COPYING", 0
t_direct: .byte "WRITING: DIRECT", 0
t_dir2:  .byte ", ALL CHECKED", 0
t_bad:   .byte ", TWICE: ", 0
t_time:  .byte "TIME", 0
t_took:  .byte "TIME: ", 0
t_blank: .byte "                       ", 0
t_of:    .byte " OF ", 0
t_stop:  .byte "HOLD RUN/STOP TO STOP", 0
t_d1:    .byte " IS INSTALLED: ", 0
t_d2:    .byte "TO START RUN64, TYPE", 0
t_load_b: .byte "LOAD", $22, "BOOT64", $22, ",", 0
t_load_r: .byte "LOAD", $22, "RUN64", $22, ",", 0
t_run:   .byte "RUN", 0
t_kept:  .byte "KEPT AS THEY WERE: ", 0
t_kept2: .byte "(-APPS, -DESK, -ICONS, ALARMS)", 0
t_foreign: .byte "BOOT64, UBENCH OR CLI IN THE ROOT", 0
t_foreign2: .byte "IS NOT OURS AND WAS LEFT ALONE.", 0
t_ddone: .byte "RETURN QUITS", 0
t_fimg:  .byte "FAST: ", 0
t_lang:  .byte "FORTRAN, FORTH ...: RUN LANGUAGES", 0
t_f0:    .byte "INSTALLATION WAS STOPPED AT", 0
t_f1:    .byte "INSTALLATION DID NOT FINISH. AT", 0
t_f2:    .byte "TRY AGAIN COPIES EVERYTHING OVER", 0
t_f3:    .byte "WHAT IS THERE ALREADY.", 0
t_fcop:  .byte "FILES COPIED: ", 0
t_wrong: .byte "READ WRONG: NOT AS IT WAS BUILT", 0
t_stopd: .byte "STOPPED: NO HALF FILE IS LEFT", 0
t_noans: .byte "THE DRIVE DOES NOT ANSWER", 0
t_nil:   .byte 0

t_kinds: .word k_0, k_0, k_41, k_71, k_81, k_sd, k_fd, k_hd, k_ult
k_0:     .byte "DRIVE  ", 0
k_41:    .byte "1541   ", 0
k_71:    .byte "1571   ", 0
k_81:    .byte "1581   ", 0
k_sd:    .byte "SD2IEC ", 0
k_fd:    .byte "CMD FD ", 0
k_hd:    .byte "CMD HD ", 0
k_ult:   .byte "U64    ", 0

; the picture: a disk, an arrow, the big drive: the ROM's line characters,
; reversed: their lines black, the cell's colour around them
PIC_W = 30
PIC_H = 7
PIC_ROW = 3
PIC_COL = 5
LED     = COLRAM + (PIC_ROW+5)*40 + PIC_COL+20
pic_c:  ; the characters
        .byte $CF,$F7,$CF,$F7,$F7,$F7,$D0,$F7,$D0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0
        .byte $F4,$A0,$CC,$EF,$EF,$20,$FA,$A0,$EA,$A0,$A0,$A0,$A0,$A0,$5F,$A0,$A0,$A0,$CF,$F7,$F7,$F7,$F7,$F7,$F7,$F7,$F7,$F7,$F7,$D0
        .byte $F4,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$EA,$A0,$A0,$E2,$E2,$E2,$20,$5F,$A0,$A0,$F4,$A0,$C0,$C0,$C0,$C0,$C0,$C0,$C0,$C0,$A0,$EA
        .byte $F4,$CF,$F7,$F7,$F7,$F7,$F7,$D0,$EA,$A0,$A0,$62,$62,$62,$20,$E9,$A0,$A0,$F4,$A0,$C0,$C0,$C0,$C0,$C0,$C0,$C0,$C0,$A0,$EA
        .byte $F4,$F4,$C0,$C0,$C0,$C0,$C0,$EA,$EA,$A0,$A0,$A0,$A0,$A0,$E9,$A0,$A0,$A0,$F4,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$EA
        .byte $F4,$F4,$C0,$C0,$C0,$C0,$C0,$EA,$EA,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$F4,$A0,$A0,$A0,$A0,$92,$95,$8E,$B6,$B4,$A0,$EA
        .byte $CC,$CC,$EF,$EF,$EF,$EF,$EF,$FA,$FA,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$A0,$CC,$EF,$EF,$EF,$EF,$EF,$EF,$EF,$EF,$EF,$EF,$FA
pic_k:  ; the colours
        .byte 14,14,15,15,15,15,15,14,14,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
        .byte 14,14,15,15,15,15,15,14,14,1,1,1,1,1,1,1,1,1,15,15,15,15,15,15,15,15,15,15,15,15
        .byte 14,14,14,14,14,14,14,14,14,1,1,1,1,1,1,1,1,1,15,15,15,15,15,15,15,15,15,15,15,15
        .byte 14,1,1,1,1,1,1,1,14,1,1,1,1,1,1,1,1,1,15,15,15,15,15,15,15,15,15,15,15,15
        .byte 14,1,1,1,1,1,1,1,14,1,1,1,1,1,1,1,1,1,15,15,15,15,15,15,15,15,15,15,15,15
        .byte 14,1,1,1,1,1,1,1,14,1,1,1,1,1,1,1,1,1,15,15,13,15,15,15,15,15,15,15,15,15
        .byte 14,1,1,1,1,1,1,1,14,1,1,1,1,1,1,1,1,1,15,15,15,15,15,15,15,15,15,15,15,15

        .segment "BSS"
fcb:     .res FC_N
flf:     .res 1                 ; LF_FILE or LF_OUT
more:    .res 1                 ; the file goes on past FBUF, open
parts:   .res 1                 ; it is a long one
led:     .res 1                 ; not 0: the copying page; bit 7 the light
cbuf:    .res 40                ; a command, a file's name
stbuf:   .res 40                ; the drive's answer
stb2:    .res 40
stn:     .res 1
stn2:    .res 1
src:     .res 1                 ; the disk's drive, the destination
dst:     .res 1
fold:    .res FMAX+1            ; home's folder
fold0:   .res FMAX+1
flen:    .res 1
flen0:   .res 1
flat:    .res 1                 ; 1: a drive without folders
was:     .res 1                 ; 1: the folder was there
free:    .res 2
need:    .res 2                 ; INSTALL.INF: the blocks, the files
files:   .res 1
inf_ok:  .res 1
iend:    .res 2                 ; INSTALL.INF's end
num:     .res 2
th:      .res 1
l_fold:  .res FMAX+1            ; the line's file
l_flen:  .res 1
l_name:  .res 17
l_nlen:  .res 1
l_type:  .res 1
l_sum:   .res 2
l_keep:  .res 1
blk:     .res 1
cur:     .res 1                 ; the folder now: its mark (go_dir; 0: home)
deep:    .res 1                 ;  how many folders deep
ss:      .res 1                 ; a part of it: from here (go_dir)
se:      .res 1                 ;  to here
sm:      .res 2
fend:    .res 2                 ; the file's end in FBUF
wn:      .res 2
done:    .res 2                 ; blocks, files copied
tmb:     .res 7                 ; the time, H:MM:SS
tms:     .res 1                 ; its second when last shown
count:   .res 1
barn:    .res 1                 ; the bar's cells
acc:     .res 3
nkept:   .res 1
nstart:  .res 1
foreign: .res 1
sn:      .res 1
err:     .res 1
dn:      .res 1
d_kind:  .res DRV_N
d_txt:   .res DRV_N*24
where:   .res 1
foc:     .res 1                 ; 1: the cursor on where from
d_ok:    .res 1                 ; 1: the drives known
d_row:   .res DRV_N             ; the rows' drives
bkey:    .res 1
kcol:    .res 1
bar_key: .res 40
mb_prev: .res 1
tr:      .res 1
tx:      .res 1
ty:      .res 1
tc:      .res 1
ip2:     .res 2
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
