; ===========================================================================
; sysinfo - what is this machine? INFO's report as an app (docs/SYSINFO.md)
;
;   SYSINFO               from a shell or BASIC; no arguments
;
; Four tabs (the tab bar, docs/GUI.md): MACHINE (the type bits, the
; KERNAL, JiffyDOS, the CPU's speed, the Ultimate, the capabilities),
; SOUND (the SIDs, the video chips), MEMORY (a map of the 64 KB, the TPA,
; the shell kept, what is resident: an editor at $C000, xdos64's core,
; nucleus and library; the REU, its size and partitions), DRIVES (8-11:
; each one's kind, what it says it is, blocks free, what it can do; the
; C64's JiffyDOS; the Ultimate's drives and its files, drive U).
; The tests are INFO's (common/machine.inc, detect.inc, sidfind.inc,
; video.inc, uci.inc); a drive's name as ISHOWSPEED reads it.
;
; Keys: M S Y D (or CRSR left/right, a click) the tabs; R asks again (the
; drives too); Q, RUN/STOP, C= + Q or the close box quit.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md), the gui64 look
        .include "font.inc"     ; (fcode; glyphs.inc)
ULT_XDOS = 1                    ; (ultapi.inc: the core's names; clip.inc)
        .include "ultapi.inc"
APP_DETECT = 1                  ; JiffyDOS, a REU (app.inc, detect.inc)

.define SI_VERSION "0.11"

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
COL_MC     = COL_BUSY           ; MIDIPLAY's cache in the REU (not in the EBR)
        .include "lines.inc"    ; (RS_TOP)
IRQ_LINE   = RS_TOP             ; the top border: from line 251 the IRQ
                                ;  (the pointer, the keys) ran on to line 0
                                ;  on a 262-line NTSC with the mouse moved,
                                ;  and vid_lines never saw 256 and up

KEY_RETURN = $0D
KEY_STOP  = $03
KEY_LEFT  = $9D
KEY_RIGHT = $1D
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CLOSE = $FF                 ; (the close box clicked)

BAR_ROW  = 1                    ; the header: the buttons
W_TOP    = 2                    ; the work area, rows 2-22
W_BOT    = 22
TAB_ROW  = 23                   ; the tab bar
STA_ROW  = 24                   ; the status line
VAL_COL  = 11                   ; a value, after its label
NTABS    = 4
TAB_W    = 9                    ; a tab: 9 cells, then a paper one
DRV_MAX  = 33                   ; a drive's text, at most
LF_CMD   = 15
LF_DIR   = 2                    ; (dir_free)
KND_COL  = 5                    ; DRIVES: a drive's kind, its lines below
DOS_COL  = 16                   ;  what it says it is
C64_ROW  = 15                   ;  the C64's JiffyDOS
ULT_ROW  = 16                   ;  the Ultimate

; drive ROM and RAM (M-R, read only; docs/SYS.md, Drive capabilities)
DOS_NAME71 = $E5B7              ; a 1541's, 1571's DOS: "CBM DOS V2.6 1541"
DOS_SIG    = $E5C5              ;  "54" a 1541, "57" a 1570 or 1571 (as
                                ;  xdos64's built-in driver, imon's #)
DOS_NAME81 = $A6DB              ; a 1581's: "CBM DOS V10 1581"
CMD_SIG    = $FEA4              ; a CMD drive's: "FD" or "HD" (GEOS's way)
DOS_BAMDS  = $0703              ; a 1571: the BAM's buffer, byte 3: bit 7,
                                ;  a double-sided disk
VIA1_PA71  = $180F              ; a 1571's VIA 1, port A (no handshake: a
VIA_2MHZ   = $20                ;  read changes nothing): bit 5, 2 MHz,
                                ;  the 1571 mode (clear: as a 1541)

; a drive's kind (dk_kind; KK_ of caps.inc to DK_UIEC, 0 another)
DK_OTHER  = 0
DK_1541   = 1
DK_1571   = 2
DK_1581   = 3
DK_SD2IEC = 4
DK_CMDFD  = 5
DK_CMDHD  = 6
DK_UIEC   = 7
; a capability: no, yes, not known
CV_NO     = 0
CV_YES    = 1
CV_UNK    = 2
; the capabilities, in k_caps's order (CF_DS not in the row)
CF_REL    = 0
CF_PART   = 1
CF_BURST  = 2
CF_JD     = 3
CF_IMG    = 4
CF_RTC    = 5
NCF       = 6
CF_DS     = 6

; xdos64 (docs/XDOS.md): the nucleus ("XD" at $CF00, launcher.inc: N_SIG,
; N_VER); the library ("XU" at $CDFE, then "XU" and its API's version at
; $E000, under the KERNAL: ultapi.inc's XSIG, ULT_LIB)
XN_SIG  = $CF00
XN_VER  = $CF02
XU_SIG  = $CDFE
XU_LIB  = $E000
; KEEP (launcher.inc): "SH", ..., the shell to return to: its drive, its
; name's length (0: ":*"), the name
K_SIG    = KEEP
K_SHDEV  = KEEP+10
K_SHLEN  = KEEP+11
K_SHNAME = KEEP+12

; a SID's state (sd_st)
SD_NONE   = 0
SD_MIRROR = 1
SD_6581   = 2
SD_8580   = 3

        .segment "ZEROPAGE"     ; $22-$29
cp:     .res 2                  ; a text
dp:     .res 2                  ; the screen
ep:     .res 2                  ;  and its colour RAM
det_p:  .res 2                  ; (detect.inc; sidfind.inc's sid_at_z)
sid_at_z = det_p

        .segment "ZPX": zeropage ; $57-$5C
ptr:    .res 2                  ; (uci.inc)
vp:     .res 2

        .segment "LOADADDR"
        .word $0801

        .include "sysinfo.r64.inc"      ; (its resource lines: an app, SYSINFO.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDGKJ #TE"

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
        jsr sys_init            ; (app.inc: the machine kept; app_caps)
        lda FA                  ; the drive we came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta ld_drive
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        sta tab
        sta VIC_SPREN
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        lda #40                 ; (putc: no clipping)
        sta clip
        jsr irq_on
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        jsr draw_screen
        jsr refresh

; the main loop, once a frame: the mouse, the keys
loop:   jsr tick
        bcc :+
        jsr click
        jmp loop
:       jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
        jsr do_key
        jmp loop

; do_key: the key A, if it is one of ours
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

keys:   .byte 'M', 'S', 'Y', 'D', KEY_LEFT, KEY_RIGHT, 'R'
        .byte 'Q', KEY_STOP, KEY_CBM_Q, KEY_CLOSE
NKEYS = * - keys
key_acts:
        .word k_tab0-1, k_tab1-1, k_tab2-1, k_tab3-1, k_left-1, k_right-1
        .word refresh-1, quit-1, quit-1, quit-1, quit-1

k_tab0: ldx #0
        .byte $2C
k_tab1: ldx #1
        .byte $2C
k_tab2: ldx #2
        .byte $2C
k_tab3: ldx #3
go_tab: stx tab
        jsr draw_tabs
        jmp draw_page
k_left: ldx tab
        dex
        bpl go_tab
        ldx #NTABS-1
        bne go_tab
k_right:
        ldx tab
        inx
        cpx #NTABS
        bcc go_tab
        ldx #0
        beq go_tab

; refresh: everything found again, the page drawn
refresh:
        lda #<txt_asking
        ldy #>txt_asking
        jsr msg
        jsr detect
        jsr draw_page
        jmp status_back

; ---------------------------------------------------------------------------
; The mouse: once a frame (after the IRQ's), the pointer moved; carry set
; when the left button was pressed: mc_row, mc_col

tick:   lda frame
:       cmp frame
        beq :-
        jsr mouse_get
        jsr joy_keys
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:
@still: lda in_p1               ; the left button: pressed now, not before
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        and mb_prev
        beq @no
        ldx mouse_on
        beq @no
        jsr mouse_cell
        sec
        rts
@no:    clc
        rts

; click: the left button at mc_row, mc_col: the close box, a button, a tab
click:  lda mc_row
        bne @rows
        lda mc_col              ; the close box
        beq :+
        rts
:       lda #KEY_CLOSE
        jmp do_key
@rows:  cmp #BAR_ROW
        bne @tabs
        ldx mc_col
        lda bar_key,x           ; a button (0: none)
        beq @r
        jmp do_key
@tabs:  cmp #TAB_ROW
        bne @r
        lda mc_col              ; tab i at 1 + 10 i, 9 wide
        beq @r
        sec
        sbc #1
        ldx #0
:       cmp #10
        bcc :+
        sbc #10
        inx
        bne :-
:       cmp #TAB_W
        bcs @r
        cpx #NTABS
        bcs @r
        jmp go_tab
@r:     rts

; ---------------------------------------------------------------------------
; The IRQ: once a frame, at IRQ_LINE (as ISHOWSPEED's)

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
        jsr mouse_frame         ; the mouse, the pointer (ports.inc)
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

quit:   jmp sys_quit

APP_QUITFX = $5000              ; the TV off on quitting: 6 pages lent (past HIGH)
        .include "app.inc"
        .include "machine.inc"  ; (det_type, det_speed)
        .include "video.inc"    ; (vid_lines, vdc_find)
        .include "sidfind.inc"  ; (sid_lo, sid_hi, sid_model, sid_mirror)
RF_EBR = ebr
        .include "reufree.inc"  ; (reu_free: the REU's free pages)

; ---------------------------------------------------------------------------
; Finding out: everything into the variables, nothing drawn

detect: jsr uci_detect          ; (an Ultimate 64 says so)
        lda #0                  ; TURBO (0.06): a U64's turbo registers
        ldx uci_kind            ;  (turbo.inc): 1 off in its menu, 2 on
        cpx #MK_U64             ;  and slow now, 3 on and fast
        bne @tb
        jsr tb_find
        lda #1
        bcc @tb
        cmp #1                  ; (15: fast)
        lda #2
        adc #0
@tb:    sta tb_st
        ldx uci_kind
        jsr det_type            ; A the CT_ bits, Y CM_C128
        sta m_type
        tya
        ora m_type
        sta m_type
        lda det_c               ; the speed: loops of 102 cycles a frame
        sta spd
        lda det_c+1
        sta spd+1
        lda #0                  ; JiffyDOS: where its name is
        sta jf_ok
        jsr det_jiffy
        bcs :+
        inc jf_ok
        lda det_p
        sta jf_at
        lda det_p+1
        sta jf_at+1
:       jsr vid_lines           ; the video
        lda #0
        sta vdc_ok
        jsr vdc_find
        bcs :+
        sta vdc_ver
        inc vdc_ok
:       jsr find_sids
        jsr find_reu
        jsr find_xdos
        jsr find_clip
        jsr find_ult
        jsr find_mem
        jsr find_caps
        jsr draw_page           ; (shown while the drives are asked)
        lda #<txt_asking_d      ; the drives last: they take a while
        ldy #>txt_asking_d
        jsr msg
        jmp find_drives

; find_sids: sd_st, sd_osc for $D400, $D420, $D500, $DE00 (as INFO); sd_n
; the SIDs found (not mirrors), sd_2nd the second's index (0: none)
find_sids:
        lda #0
        sta sd_n
        sta sd_2nd
        ldx #0
@one:   stx si
        lda sid_hi,x
        sta sid_at+1
        lda sid_lo,x
        sta sid_at
        txa
        beq @test               ; ($D400: there)
        jsr sid_mirror
        bcc @test
        ldx si
        lda #SD_MIRROR
        sta sd_st,x
        bne @next
@test:  jsr sid_model
        ldx si
        sta sd_osc,x
        ldy #SD_6581
        cmp #$0B
        beq @found
        ldy #SD_8580
        cmp #$0A
        beq @found
        lda #SD_NONE
        sta sd_st,x
        beq @next
@found: tya
        sta sd_st,x
        inc sd_n
        txa
        beq @next
        lda sd_2nd
        bne @next
        stx sd_2nd
@next:  ldx si
        inx
        cpx #4
        bne @one
        rts

; find_reu: reu_ok, rlast (the last bank); the EBR (xdos64's: the REU's
; last page) read: ebr_ok when it is one
find_reu:
        lda #0
        sta reu_ok
        sta ebr_ok
        jsr det_reu             ; (detect.inc: A = the last bank)
        bcc :+
        rts
:       sta rlast
        inc reu_ok
        ldx #0
        stx REU_ADDR
        stx REU_LEN
        stx REU_ACR
        lda #<ebr
        sta REU_C64
        lda #>ebr
        sta REU_C64+1
        lda #$FF
        sta REU_ADDR+1
        lda rlast
        sta REU_BANK
        lda #1
        sta REU_LEN+1
        lda #$91                ; REU -> C64
        sta REU_CMD
        lda ebr+4               ; "XEBR", version 2 or later
        cmp #2
        bcc @r
        ldx #3
:       lda ebr,x
        cmp txt_ebr,x
        bne @r
        dex
        bpl :-
        inc ebr_ok
@r:     lda rlast               ; the free space (reufree.inc)
        jmp reu_free

; find_xdos: xd_ok (the nucleus), xd_lnch (its launcher), xd_vok and
; xd_ver (its version, from 0.12), xd_stub (the library's stub at $CDFE),
; xd_lib and xd_api (the library under the KERNAL) (as INFO)
find_xdos:
        lda #0
        sta xd_ok
        sta xd_vok
        sta xd_bld
        sta xd_stub
        sta xd_lib
        lda XN_SIG
        cmp #'X'
        bne @stub
        lda XN_SIG+1
        cmp #'D'
        bne @stub
        inc xd_ok
        lda XN_VER
        sta xd_lnch
        cmp #2                  ; launcher 1: xdos64 0.03 or older
        bcc @stub
        lda XD_VER+1            ; 4 characters ("0.12")
        cmp #'.'
        bne @stub
        inc xd_vok
        lda XD_BLD              ; the build's letter (0.28; A-Z only: an
        cmp #'A'                ;  older one did not write it)
        bcc :+
        cmp #'Z'+1
        bcs :+
        sta xd_bld
:       ldx #3
:       lda XD_VER,x
        sta xd_ver,x
        dex
        bpl :-
@stub:  lda XU_SIG
        cmp #'X'
        bne @r
        lda XU_SIG+1
        cmp #'U'
        bne @r
        inc xd_stub
        php                     ; its API: under the KERNAL
        sei
        lda R6510
        pha
        lda #$35
        sta R6510
        ldx XU_LIB
        ldy XU_LIB+1
        lda XU_LIB+2
        sta xd_api
        pla
        sta R6510
        plp
        cpx #'X'
        bne @r
        cpy #'U'
        bne @r
        inc xd_lib
@r:     rts

; find_clip: the clipboard (clip.inc, the get alone): cl_ok when there
; (its header in cb_hdr; its text's start in cb_txt, cb_len, when cb_type
; is 'T'), cl_reu when xdos64's cb_ask answers (API 12, RXLIB in the REU)
CB_SHOW = 20
CLIP_PUT = 0
        .include "clip.inc"
        .segment "HICODE"
find_clip:
        lda #0
        sta cl_ok
        sta cl_reu
        lda #CB_SHOW            ; the text: valid and there
        ldx #'T'
        jsr cl_get
        bcc @ok
        lda cb_hdr+CH_N         ; else the first flavour's (none: empty)
        beq @r
        cmp #4
        bcs @r
        lda #0
        ldx cb_hdr+CH_TAB
        jsr cl_get
        bcs @r
@ok:    inc cl_ok
        lda xd_lib
        beq @r
        lda xd_api
        cmp #12
        bcc @r
        lda rxc_ok
        cmp #1
        bne @r
        inc cl_reu
@r:     rts
; cl_get: the flavour X, A bytes at most, from its start, to cb_txt
cl_get: sta cb_max
        lda #0
        sta cb_max+1
        sta cb_off
        sta cb_off+1
        txa
        ldx #<cb_txt
        ldy #>cb_txt
        jmp clip_get
        .segment "CODE"

; find_ult: u_ok (the command interface), u_iec (the software IEC drive),
; u_fw (0 unknown, 1 before 3.15, 2 3.15 or later), the drives A and B
; (ua_*: type, number, on), u_path (the DOS target's folder: drive U)
find_ult:
        lda #0
        sta u_ok
        sta u_fw
        sta ua_on
        sta ua_on+1
        sta u_plen
        lda UCI_ID
        cmp #UCI_IDENT
        beq :+
        rts
:       inc u_ok
        lda UCI_IEC_ID
        sta u_iec
        lda #<uc_fat            ; the firmware, by GET_FATNAME (INFO's
        ldx #>uc_fat            ;  firmware: 3.15 has it)
        ldy #4
        jsr uci_cmd
        bcs @drv
        lda #2
        sta u_fw
        lda uci_sn              ; $01 alone: no such command (older)
        cmp #1
        bne @drv
        lda uci_st
        cmp #5                  ; $05: the IEC drive is off: can't tell
        bne :+
        lda #0
        sta u_fw
:       cmp #1
        bne @drv
        lda #1
        sta u_fw
@drv:   lda #<uc_drv            ; GET_DRVINFO: a count, then type,
        ldx #>uc_drv            ;  number, on for A, B, ...
        ldy #2
        jsr uci_cmd
        bcs @path
        ldy #0                  ; (A, B: bytes 1-3, 4-6)
        ldx #1
@d:     cpx uci_n
        bcs @path
        lda uci_buf,x
        sta ua_type,y
        lda uci_buf+1,x
        sta ua_num,y
        lda uci_buf+2,x
        sta ua_on,y
        inx
        inx
        inx
        iny
        cpy #2
        bne @d
@path:  lda #<uc_path           ; DOS 1: GET_PATH
        ldx #>uc_path
        ldy #2
        jsr uci_cmd
        bcs @r
        ldx #0
:       cpx uci_n
        beq :+
        cpx #DRV_MAX
        beq :+
        lda uci_buf,x
        sta u_path,x
        inx
        bne :-
:       stx u_plen
@r:     rts

; find_mem: the top of BASIC's memory, the TPA's size, the shell kept,
; the editor's area used
find_mem:
        lda MEMSIZ
        sta m_top
        sec
        sbc TXTTAB
        sta m_free
        lda MEMSIZ+1
        sta m_top+1
        sbc TXTTAB+1
        sta m_free+1
        lda #0                  ; KEEP: "SH", the shell to return to
        sta k_ok
        lda K_SIG
        cmp #'S'
        bne :+
        lda K_SIG+1
        cmp #'H'
        bne :+
        inc k_ok
:       lda #0                  ; EDITOR ($C000-$CBFF): 256 bytes or more
        sta ed_used             ;  other than $00 and $FF (RAM at power
        sta ed_n                ;  on: mostly those, a few bits astray)
        lda #<MEM_EDITOR
        sta vp
        lda #>MEM_EDITOR
        sta vp+1
        ldy #0
@e:     lda (vp),y
        beq @n
        cmp #$FF
        beq @n
        inc ed_n
        bne @n
        inc ed_used
        rts
@n:     iny
        bne @e
        inc vp+1
        lda vp+1
        cmp #>(MEM_EDITOR_END+1)
        bne @e
        rts

; find_caps: f_mach: what was found now, in CAP_MACH's layout
find_caps:
        lda #CM_NTSC
        ldx lmax
        cpx #<312
        bne :+
        lda #CM_PAL
:       sta f_mach
        lda m_type
        and #CM_C128
        jsr @or
        lda reu_ok
        beq :+
        lda #CM_REU
        jsr @or
:       lda sd_2nd
        beq :+
        lda #CM_SID2
        jsr @or
:       lda vdc_ok
        beq :+
        lda #CM_VDC
        jsr @or
:       lda jf_ok
        beq :+
        lda #CM_JIFFY
        jsr @or
:       lda u_ok
        beq :+
        lda #CM_ULT
@or:    ora f_mach
        sta f_mach
:       rts

; find_drives: 8-11: dr_ok (there), their texts (drive_id), their kinds
; and what they can do (dk_...; docs/SYS.md, Drive capabilities)
find_drives:
        ldx #0
@d:     stx di
        txa
        clc
        adc #8
        sta drive
        lda #DK_OTHER
        sta dk_kind,x
        lda #0
        sta dk_ult,x
        sta dk_fok,x
        sta dk_m41,x
        lda #CV_UNK
        sta dk_rtc,x
        sta dk_jd,x
        sta dk_ds,x
        jsr drv_there
        ldx di
        lda #0
        rol a
        eor #1
        sta dr_ok,x
        beq @next
        lda u_ok                ; the Ultimate's drive A or B: its kind
        beq @id                 ;  from GET_DRVINFO
        ldy #0
:       lda ua_on,y
        beq :+
        lda ua_num,y
        cmp drive
        bne :+
        lda ua_type,y
        cmp #3
        bcs :+
        adc #1                  ; (0-2: DK_1541 ... DK_1581)
        sta dk_kind,x
        tya
        adc #'A'
        sta dk_ult,x
:       iny
        cpy #2
        bne :--
@id:    jsr drive_id
        ldx di                  ; drv_txt to its place
        lda dr_off,x
        tay
        ldx #0
:       cpx drv_len
        beq :+
        lda drv_txt,x
        sta dr_txt,y
        iny
        inx
        bne :-
:       ldy di
        txa
        sta dr_len,y
@next:  ldx di
        inx
        cpx #4
        beq :+
        jmp @d
:       rts

        .segment "HICODE"
; ---------------------------------------------------------------------------
; A drive's name (ISHOWSPEED's drive_id) and its kind: what the drive
; says it is, into drv_txt, drv_len, in this order: the command channel's
; first answer when it is the power-on message (73); CBM DOS's or
; JiffyDOS's name read with M-R where CBM DOS keeps it (DOS_NAME71,
; DOS_NAME81); the answer to UI (a soft reset; sd2iec only sets its 73)
; when it is a 73, sent only when nothing else told the kind; a printable
; text at those places (6 characters or more); else the answer to UI as it
; came. The kind: the Ultimate (find_drives, GET_DRVINFO; UCI_IEC_ID), the
; two bytes at DOS_SIG ("54" a 1541, "57" a 1571), the text ("1581",
; "SD2IEC" or "UIEC", "CMD FD", "CMD HD"), the two at CMD_SIG ("FD",
; "HD"). Then the disk (dir_free), and T-RA (the clock) for sd2iec and CMD.
; Nothing written, no drive code

drive_id:
        lda #0
        sta drv_len
        sta dn_ok
        sta kb
        lda #1
        sta mr_ok
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcc :+
        jmp @none
:       jsr read_status
        cmp #73
        bne :+
        jsr take73
:       ldx #mr_kind-mr_1541    ; DOS_SIG: "54", "57"
        jsr mread
        bcs :+
        lda mrbuf
        sta kb
        lda mrbuf+1
        sta kb+1
:       lda dn_ok
        bne @cls
        ldx #0                  ; M-R in a 1541, 1571
        jsr mr_name
        bcs @take
        ldx #mr_1581-mr_1541    ; in a 1581
        jsr mr_name
        bcc @cls
@take:  ldx mr_n                ; drv_txt made by mr_name
        cpx #DRV_MAX
        bcc :+
        ldx #DRV_MAX
:       stx drv_len
        inc dn_ok
@cls:   jsr classify
        beq :+
        jmp @known
:       ldx #mr_cmd-mr_1541     ; CMD_SIG: "FD", "HD"
        jsr mread
        bcs :+
        lda mrbuf
        cmp #'F'
        beq @cmd
        cmp #'H'
        bne :+
@cmd:   lda mrbuf+1
        cmp #'D'
        bne :+
        lda #DK_CMDFD
        ldx mrbuf
        cpx #'F'
        beq @setk
        lda #DK_CMDHD
@setk:  ldx di
        sta dk_kind,x
        jmp @known
:       lda dn_ok               ; a name already: no UI
        beq :+
        jmp @known
:
        lda #<txt_ui            ; UI, its answer after half a second
        ldy #>txt_ui
        ldx #2
        jsr send_ui
        cmp #73
        bne :+
        jsr take73
        jsr classify
        jmp @known
:       lda #0                  ; a printable text at either place
        sta mr_ok
        ldx #0
        jsr mr_name
        bcs @take2
        ldx #mr_1581-mr_1541
        jsr mr_name
        bcs @take2
        ldx #0                  ; the answer as it came
:       cpx stlen
        bcs :+
        lda stbuf,x
        sta drv_txt,x
        inx
        cpx #DRV_MAX
        bcc :-
:       stx drv_len
        jmp @known
@take2: ldx mr_n
        cpx #DRV_MAX
        bcc :+
        ldx #DRV_MAX
:       stx drv_len
        jsr classify
@known: jsr extras
        jmp cmd_close
@none:  ldx #txt_nodrive_len
        stx drv_len
:       lda txt_nodrive-1,x
        sta drv_txt-1,x
        dex
        bne :-
        rts

; take73: "73,TEXT,00,00" in stbuf: the text into drv_txt; dn_ok
take73: ldy #0
:       iny
        cpy stlen
        bcs @r
        lda stbuf,y
        cmp #','
        bne :-
        ldx #0
:       iny
        cpy stlen
        bcs :+
        lda stbuf,y
        cmp #','
        beq :+
        sta drv_txt,x
        inx
        cpx #DRV_MAX
        bcc :-
:       stx drv_len
        inc dn_ok
@r:     rts

; classify: drive di's kind (dk_kind) and JiffyDOS (dk_jd) from kb and
; drv_txt; Z set when it is still DK_OTHER
classify:
        ldx di
        lda #CV_YES             ; JiffyDOS: "JIFFY" in its name, none in
        ldy #S_JIFFY            ;  "CBM DOS"'s
        jsr has
        bcs :+
        lda #CV_NO
        ldy #S_CBMDOS
        jsr has
        bcc :++
:       sta dk_jd,x
:       lda dk_ult,x            ; (the Ultimate's A or B: known)
        bne @r
        lda u_ok                ; the Ultimate's software IEC drive
        beq :+
        lda UCI_IEC_ID
        cmp drive
        bne :+
        lda #DK_UIEC
        bne @set
:       lda kb                  ; DOS_SIG
        cmp #'5'
        bne @txt
        lda kb+1
        ldy #DK_1541
        cmp #'4'
        beq @sety
        ldy #DK_1571
        cmp #'7'
        beq @sety
@txt:   ldy #NSTR-1             ; the texts, in order
:       tya
        pha
        jsr has
        pla
        tay
        bcs :+
        dey
        cpy #S_KINDS
        bcs :-
        bcc @r
:       lda s_kind-S_KINDS,y
        bne @set
@sety:  tya
@set:   sta dk_kind,x
@r:     lda dk_kind,x
        rts

; has: carry set when drv_txt has string Y (s_lo, s_hi, s_len) in it (A,
; X kept)
has:    sta hs_a
        stx hs_x
        lda s_lo,y
        sta cp
        lda s_hi,y
        sta cp+1
        lda s_len,y
        sta hs_n
        lda #0
        sta hs_i
@at:    lda hs_i
        clc
        adc hs_n
        bcs @no
        cmp drv_len
        beq :+
        bcs @no
:       ldx hs_i
        ldy #0
:       lda drv_txt,x
        and #$7F
        cmp (cp),y
        bne @nx
        inx
        iny
        cpy hs_n
        bcc :-
        sec
        bcs @out
@nx:    inc hs_i
        bne @at
@no:    clc
@out:   lda hs_a
        ldx hs_x
        rts

; extras: the disk (blocks free; a 1571's sides from its BAM), the clock
; of sd2iec and CMD drives (T-RA, read only); channel 15 open
extras: jsr dir_free
        ldx di
        lda dk_kind,x
        cmp #DK_1571
        bne @rtc
        ldx #mr_via-mr_1541     ; VIA1_PA71: 2 MHz, the 1571's own mode
        jsr mread
        bcs @rtc
        ldx di
        lda mrbuf
        and #VIA_2MHZ
        bne :+
        inc dk_m41,x            ; as a 1541 (a C64's 1571 starts so): one
        lda #CV_NO              ;  side
        sta dk_ds,x
        bpl @rtc
:       ldx #mr_bam-mr_1541     ; DOS_BAMDS: bit 7, a double-sided disk
        jsr mread
        bcs @rtc
        ldx di
        lda #CV_NO
        bit mrbuf
        bpl :+
        lda #CV_YES
:       sta dk_ds,x
@rtc:   ldx di
        lda dk_kind,x
        cmp #DK_SD2IEC
        bcc @r
        cmp #DK_UIEC
        bcs @r
        lda #<txt_tra           ; T-RA: "SUN. 01/20/08 01:23:45 PM", or
        ldy #>txt_tra           ;  30 (no clock), 31 (one not set)
        ldx #4
        jsr send_only
        bcs @r
        jsr read_status
        ldx di
        ldy #CV_YES
        lda stbuf
        cmp #'0'
        bcc @y
        cmp #'9'+1
        bcs @y
        ldy #CV_NO
        lda stbuf+1
        cmp #'0'                ; "30": none
        bne @y
        ldy #CV_YES             ; "31": one, not set
@y:     tya
        sta dk_rtc,x
@r:     rts

; dir_free: the directory's last line ("BLOCKS FREE.") read, of a
; directory of no files ("$0:" and a name no file has): dk_free, dk_fok
dir_free:
        lda #0
        sta dl_n
        sta dl_end
        lda #txt_dir_len
        ldx #<txt_dir
        ldy #>txt_dir
        jsr SETNAM
        lda #LF_DIR
        ldx drive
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
        sta num
        jsr dbyte
        bcs @end
        ora num
        beq @done
        jsr dbyte               ; the line's number
        sta dl_v
        jsr dbyte
        bcs @end
        sta dl_v+1
        inc dl_n
:       jsr dbyte               ; its text, to a 0
        bcs @end
        cmp #0
        bne :-
        lda dl_n
        cmp #40                 ; (a drive that does not filter: enough)
        bcc @line
        bcs @end
@done:  inc dl_end
@end:   jsr CLRCHN
        lda #LF_DIR
        jsr CLOSE
        jsr read_status         ; (its answer: the LED stops flashing)
        ldx di
        lda dl_end              ; to its end: a header and a last line
        beq @r
        lda dl_n
        cmp #2
        bcc @r
        lda dl_v
        sta dk_free,x
        lda dl_v+1
        sta dk_freeh,x
        inc dk_fok,x
@r:     rts

; dbyte: a byte of the directory; carry set at its end (or no answer)
dbyte:  jsr READST
        bne @e
        jsr CHRIN
        clc
        rts
@e:     lda #0
        sec
        rts

; send_ui: the command at A/Y (X long) sent, then about half a second
; (the drive resets) before its answer is read (read_status)
send_ui:
        jsr send_only
        bcc :+
        jmp nodev
:       lda frame
        clc
        adc #25
:       cmp frame
        bne :-
        jmp read_status

; send_only: the command at A/Y (X long) sent, not its answer read; carry
; set: no drive
send_only:
        sta cp
        sty cp+1
        stx sc_n
        ldx #LF_CMD
        jsr CHKOUT
        bcs @no
        ldy #0
:       cpy sc_n
        beq :+
        lda (cp),y
        sty sc_y
        jsr CHROUT
        ldy sc_y
        iny
        bne :-
:       jsr CLRCHN
        clc
        rts
@no:    jsr CLRCHN
        sec
        rts

; mr_name: the M-R at mr_1541 + X read; carry set when its bytes are a
; name: "CBM DOS..." (as it is), "JIFFY" in it ("1541 JIFFYDOS" or "1581
; JIFFYDOS"), or, when mr_ok is 0, a printable text of 6 characters or
; more; drv_txt and mr_n then hold it
mr_name:
        stx mr_x
        jsr mread
        bcc :+
        jmp @no
:       ldx #0                  ; the top bits off, printable ones counted
        stx mr_p
:       lda mrbuf,x
        and #$7F
        sta mrbuf,x
        sta drv_txt,x
        cmp #$20
        bcc :+
        cmp #$60
        bcs :+
        cpx mr_p
        bne :+
        inc mr_p
:       inx
        cpx mr_n
        bcc :--
        ldx #6                  ; "CBM DOS"
:       lda mrbuf,x
        cmp txt_cbmdos,x
        bne @jf
        dex
        bpl :-
        sec
        rts
@jf:    lda #0                  ; "JIFFY" anywhere
        sta mr_q
@j1:    ldx mr_q
        ldy #0
:       lda mrbuf,x
        cmp txt_jiffy,y
        bne @j2
        inx
        iny
        cpy #5
        bcc :-
        ldx #txt_jdos_len-1     ; "1541 JIFFYDOS"
:       lda txt_jdos,x
        sta drv_txt,x
        dex
        bpl :-
        ldx mr_x
        beq :+
        lda #'8'
        sta drv_txt+1
:       lda #txt_jdos_len
        sta mr_n
        sec
        rts
@j2:    inc mr_q
        lda mr_q
        cmp mr_n
        bcc @j1
        lda mr_ok               ; any printable text
        bne @no
        lda mr_p
        cmp #6
        bcc @no
        sta mr_n
        rts                     ; (carry set)
@no:    clc
        rts

; mread: the M-R command at mr_1541 + X sent, its bytes read into mrbuf
; (mr_n of them); carry set: no answer
mread:  lda mr_1541+5,x
        sta mr_n
        txa
        clc
        adc #<mr_1541
        ldy #>mr_1541
        bcc :+
        iny
:       sta cp
        sty cp+1
        ldx #LF_CMD
        jsr CHKOUT
        bcs @no
        ldy #0
:       lda (cp),y
        sty sc_y
        jsr CHROUT
        ldy sc_y
        iny
        cpy #6
        bne :-
        jsr CLRCHN
        ldx #LF_CMD
        jsr CHKIN
        bcs @no
        ldy #0
:       sty sc_y
        jsr CHRIN
        ldy sc_y
        sta mrbuf,y
        iny
        cpy mr_n
        bcc :-
        jsr CLRCHN
        clc
        rts
@no:    jsr CLRCHN
        sec
        rts

; drv_there: carry set when drive `drive` does not answer (the KERNAL
; would wait for it for ever when talked to; as the chooser's ch_there)
drv_there:
        lda #0
        sta STATUS
        lda drive
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a
        rts

; cmd_open: channel 15 opened (the name set before); carry set: no drive
cmd_open:
        lda #LF_CMD
        ldx drive
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs nodev
        jsr READST
        bmi nodev
        clc
        rts

cmd_close:
        jsr CLRCHN
        lda #LF_CMD
        jmp CLOSE

; read_status: the drive's status line into stbuf; A = its number,
; carry set when it is an error (20 or more; 99: no drive)
read_status:
        ldx #LF_CMD
        jsr CHKIN
        bcs nodev
        ldy #0
@rd:    sty st_y
        jsr CHRIN
        ldy st_y
        cmp #$0D
        beq @end
        cpy #38
        bcs :+
        sta stbuf,y
        iny
:       sty st_y
        jsr READST
        ldy st_y
        and #$80                ; no drive
        bne nodev
        jsr READST
        ldy st_y
        and #$40                ; the end of the line
        beq @rd
@end:   sty stlen
        jsr CLRCHN
        lda stbuf               ; "nn,..." -> nn
        and #$0F
        asl a
        sta st_y
        asl a
        asl a
        adc st_y
        sta st_y
        lda stbuf+1
        and #$0F
        adc st_y
        cmp #20
        rts
nodev:  jsr cmd_close
        ldx #txt_nodrive_len-1
:       lda txt_nodrive,x
        sta stbuf,x
        dex
        bpl :-
        lda #txt_nodrive_len
        sta stlen
        lda #99
        sec
        rts

        .segment "CODE"
; ---------------------------------------------------------------------------
; The screen: the window

; draw_screen: the paper, the title bar, the header, the tab bar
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
        lda #COL_PAPER
        sta pcol
        lda #<txt_title
        ldy #>txt_title
        jsr puts
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        lda #<bar
        ldy #>bar
        jsr draw_bar
        jmp draw_tabs

; draw_bar: the text at A/Y (ASCII) as buttons on row 1: {K the key K
; (the next letter in the key's colour); a space the paper, no key. The
; keys by column in bar_key (as ISHOWSPEED)
draw_bar:
        sta cp
        sty cp+1
        ldx #BAR_ROW
        ldy #0
        jsr at
        lda #0
        sta bi
        sta bcol
        sta key
        sta kcol
@n:     ldy bi
        lda (cp),y
        beq @rest
        inc bi
        cmp #'{'
        bne :+
        lda #COL_KEY
        sta kcol
        ldy bi
        lda (cp),y
        sta key
        inc bi
        jmp @n
:       cmp #' '
        bne :+
        ldy bcol
        lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        lda #0
        sta key
        jsr @k
        jmp @n
:       jsr scr_rev
        ldy bcol
        sta (dp),y
        lda kcol
        bne :+
        lda #COL_BTN
:       sta (ep),y
        lda #0
        sta kcol
        jsr @k
        jmp @n
@rest:  rts
@k:     ldx bcol
        lda key
        sta bar_key,x
        inc bcol
        rts

; draw_tabs: the tab bar (row 23): MACHINE SOUND MEMORY DRIVES, the one
; shown lit (COL_SEL), the others COL_BTN, each one's key letter COL_KEY
draw_tabs:
        ldx #0
@t:     stx ti
        txa
        asl a
        asl a
        asl a                   ; (8 x)
        sta tt
        txa
        asl a
        clc
        adc tt
        adc #1                  ; the column: 1 + 10 x
        tay
        ldx #TAB_ROW
        jsr at
        ldx ti
        lda #COL_BTN
        cpx tab
        bne :+
        lda #COL_SEL
:       sta tc
        txa                     ; the name: 9 characters at tab_txt + 9 x
        asl a
        asl a
        asl a
        adc ti
        sta tt
        ldy #0
@c:     sty ty
        tya
        clc
        adc tt
        tax
        lda tab_txt,x
        pha
        ldx ti
        lda tab_kpos,x
        sta tk
        lda tc
        cpy tk
        bne :+
        lda #COL_KEY
:       sta pcol
        pla
        jsr putch
        ldy ty
        iny
        cpy #TAB_W
        bne @c
        ldx ti
        inx
        cpx #NTABS
        bne @t
        rts

; draw_page: the tab shown, in the work area
draw_page:
        jsr clear_work
        lda #VAL_COL
        sta vcol
        lda tab
        asl a
        tax
        lda page_acts+1,x
        pha
        lda page_acts,x
        pha
        rts
page_acts:
        .word pg_machine-1, pg_sound-1, pg_memory-1, pg_drives-1

; clear_work: rows 2-22 paper
clear_work:
        ldx #W_TOP
:       stx cw
        ldy #0
        jsr at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        ldx cw
        inx
        cpx #W_BOT+1
        bne :--
        rts

; ---------------------------------------------------------------------------
; The pages' pieces

; heading: the text at A/Y as a strip on row X, columns 1-38, in COL_BTN
heading:
        pha
        tya
        pha
        ldy #1
        jsr at
        lda #COL_BTN
        sta pcol
        lda #' '
        jsr putch
        pla
        tay
        pla
        jsr pr
:       lda cx
        cmp #38
        bcs :+
        lda #' '
        jsr putch
        jmp :-
:       jmp paper

; label: the text at A/Y on row X from column 1; the next goes at
; vcol (a value: VAL_COL, 9 on MEMORY)
label:  pha
        tya
        pha
        ldy #1
        jsr at
        jsr paper
        pla
        tay
        pla
        jsr pr
        ldx vcol                ; (cx: from column 1)
        dex
        stx cx
        rts

; badge: the text at A/Y with a space on each side in colour X, then a
; paper cell
badge:  stx pcol
        pha
        lda #' '
        jsr putch
        pla
        jsr pr
        lda #' '
        jsr putch
        jsr paper
        inc cx
        rts

; onoff: badge A/Y, lit (COL_ON) when X is not 0, else on the paper
; (grey would look like a button)
onoff:  cpx #0
        beq :+
        ldx #COL_ON
        jmp badge
:       ldx #COL_PAPER
        jmp badge

paper:  lda #COL_PAPER
        sta pcol
        rts

; mark: the letter A in one cell, lit (COL_ON) when X is not 0, then a
; paper cell
mark:   pha
        lda #COL_PAPER
        cpx #0
        beq :+
        lda #COL_ON
:       sta pcol
        pla
        jsr putch
        jsr paper
        inc cx
        rts

; ---------------------------------------------------------------------------
; MACHINE: the type, the KERNAL, JiffyDOS, the CPU, the Ultimate, the
; capabilities

pg_machine:
        ldx #3
        lda #<txt_h_mach
        ldy #>txt_h_mach
        jsr heading
        ldx #4                  ; the type: each bit a badge, lit when set
        lda #<txt_l_type
        ldy #>txt_l_type
        jsr label
        ldx #0
@b:     stx bi
        lda mt_row,x            ; a new row?
        cmp cx_row
        beq :+
        sta cx_row
        tax
        ldy #VAL_COL
        jsr at
        ldx bi
:       lda mt_bit,x            ; (0: C64, lit when no machine bit is)
        bne :+
        lda m_type
        and #(CT_MACHS | CM_C128)
        beq @lit
        bne @dim
:       and m_type
        beq @dim
@lit:   ldy #1
        bne @draw
@dim:   ldy #0
@draw:  tya
        pha
        ldx bi
        lda mt_lo,x
        ldy mt_hi,x
        sta tt
        pla
        tax
        lda tt
        jsr onoff
        ldx bi
        inx
        cpx #NMT
        bne @b
        lda #0
        sta cx_row
        ldx #8                  ; the KERNAL
        lda #<txt_l_kernal
        ldy #>txt_l_kernal
        jsr label
        lda KERNAL_REV
        jsr phex8
        ldx #NKREV-1
:       lda krev_b,x
        cmp KERNAL_REV
        beq :+
        dex
        bpl :-
        bmi @jiffy
:       lda #' '
        jsr putch
        lda krev_lo,x
        ldy krev_hi,x
        jsr pr
@jiffy: ldx #9                  ; JiffyDOS
        lda #<txt_l_jiffy
        ldy #>txt_l_jiffy
        jsr label
        lda jf_ok
        bne :+
        lda #<txt_no
        ldy #>txt_no
        jsr pr
        jmp @cpu
:       ldx #COL_ON
        lda #<txt_yes
        ldy #>txt_yes
        jsr badge
        lda #<txt_at
        ldy #>txt_at
        jsr pr
        lda jf_at+1
        ldx jf_at
        jsr phex16
@cpu:   ldx #10                 ; the CPU: x.y times a C64
        lda #<txt_l_cpu
        ldy #>txt_l_cpu
        jsr label
        jsr cpu_speed
        ldx #11                 ; the Ultimate
        lda #<txt_l_ult
        ldy #>txt_l_ult
        jsr label
        lda u_ok
        bne :+
        lda #<txt_nouci
        ldy #>txt_nouci
        jsr pr
        jmp @caps
:       ldx uci_kind
        lda uk_lo,x
        ldy uk_hi,x
        ldx #COL_ON
        jsr badge
        lda #<txt_iec
        ldy #>txt_iec
        jsr pr
        lda u_iec
        jsr pdec8
        ldx #12
        ldy #VAL_COL
        jsr at
        jsr pr_fw
@caps:  ldx tb_st               ; TURBO (a U64)
        beq @caps2
        lda tbs_lo-1,x
        pha
        lda tbs_hi-1,x
        pha
        ldx #13
        lda #<txt_l_turbo
        ldy #>txt_l_turbo
        jsr label
        pla
        tay
        pla
        jsr pr
@caps2: ldx #14                 ; the capabilities
        lda #<txt_h_caps
        ldy #>txt_h_caps
        jsr heading
        ldx #15
        lda #<txt_l_xdcaps
        ldy #>txt_l_xdcaps
        jsr label
        lda xd_ok
        beq @noxd
        lda CAP_KNOWN
        and #CK_MACH
        beq @noxd
        lda #<txt_known
        ldy #>txt_known
        jsr pr
        lda CAP_KNOWN
        jsr phex8
        lda #<txt_mach
        ldy #>txt_mach
        jsr pr
        lda CAP_MACH
        jsr phex8
        lda #<txt_type
        ldy #>txt_type
        jsr pr
        lda CAP_TYPE
        jsr phex8
        ldx #16
        ldy #VAL_COL
        jsr at
        lda CAP_MACH
        jsr letters
        jmp @found
@noxd:  lda #<txt_noxdcaps
        ldy #>txt_noxdcaps
        jsr pr
@found: ldx #17
        lda #<txt_l_found
        ldy #>txt_l_found
        jsr label
        lda f_mach
        jsr letters
        ldx #19
        ldy #2
        jsr at
        lda #<txt_legend1
        ldy #>txt_legend1
        jsr pr
        ldx #20
        ldy #2
        jsr at
        lda #<txt_legend2
        ldy #>txt_legend2
        jsr pr
; the clipboard (0.10): its flavours and lengths lit, CUT, the store that
; answers; below, its text's first line (20 at most)
        ldx #21
        lda #<txt_l_clip
        ldy #>txt_l_clip
        jsr label
        lda cl_ok
        bne :+
        lda #<txt_empty
        ldy #>txt_empty
        jmp pr
:       ldx #0
        ldy #CH_TAB
@cf:    stx bi
        sty cl_y
        jsr paper
        lda #COL_ON
        sta pcol
        lda #' '
        jsr putch
        lda cb_hdr,y            ; the type, its length
        jsr putch
        lda #' '
        jsr putch
        lda cb_hdr+1,y
        sta num
        lda cb_hdr+2,y
        sta num+1
        jsr pdec
        lda #' '
        jsr putch
        jsr paper
        inc cx
        ldy cl_y
        iny
        iny
        iny
        ldx bi
        inx
        cpx cb_hdr+CH_N
        bne @cf
        lda cb_hdr+CH_FLAG
        and #CHF_CUT
        beq :+
        lda #<txt_cut
        ldy #>txt_cut
        jsr pr
:       lda #<txt_inram
        ldy #>txt_inram
        ldx cl_reu
        beq :+
        lda #<txt_inreu
        ldy #>txt_inreu
:       jsr pr
        lda cb_type             ; the text, when it was T
        cmp #'T'
        bne @cr
        lda cb_len
        beq @cr
        ldx #22
        ldy #VAL_COL
        jsr at
        lda #$22
        jsr putch
        ldx #0
:       lda cb_txt,x
        cmp #$0D                ; its first line
        beq :+
        cmp #$C0                ; a shifted letter: as the letter
        bcc @c
        and #$7F
@c:     cmp #$20                ; control characters: a dot
        bcc @dot
        cmp #$80
        bcc @p
        cmp #$A0
        bcs @p
@dot:   lda #'.'
@p:     jsr putch
        inx
        cpx cb_len
        bne :-
:       lda #$22
        jmp putch
@cr:    rts

; letters: CAP_MACH's letters (P N C R S V F U), those of A's bits lit
letters:
        sta lt
        ldx #0
:       stx li
        ldy #0
        asl lt
        bcc :+
        iny
:       tya
        tax
        ldy li
        lda cm_letters,y
        jsr mark
        ldx li
        inx
        cpx #8
        bne :--
        rts

; pr_fw: the Ultimate's firmware, as told by GET_FATNAME
pr_fw:  ldx u_fw
        lda fw_lo,x
        ldy fw_hi,x
        jmp pr

; cpu_speed: "1.0 TIMES A C64 (179 LOOPS)": the loops det_speed counted in
; a frame, against a stock C64's in VICE (179 PAL, 154 NTSC)
cpu_speed:
        lda #179
        ldx lmax
        cpx #<312
        beq :+
        lda #154
:       sta dv8
        lda spd
        sta num
        lda spd+1
        sta num+1
        jsr div8                ; num = the times, A the remainder
        pha
        lda num
        sta q16
        lda num+1
        sta q16+1
        pla                     ; the tenths: (remainder * 10 + base / 2)
        sta num                 ;  / base, rounded
        lda #0
        sta num+1
        ldx #3                  ; * 8 + * 2
:       asl num
        rol num+1
        dex
        bne :-
        lda num
        sta tt
        lda num+1
        sta ty
        lsr ty
        ror tt
        lsr ty
        ror tt
        lda num
        clc
        adc tt
        sta num
        lda num+1
        adc ty
        sta num+1
        lda dv8
        lsr a
        clc
        adc num
        sta num
        bcc :+
        inc num+1
:       jsr div8
        lda num
        cmp #10                 ; 10 tenths: one more
        bcc :+
        inc q16
        bne :+
        inc q16+1
:       lda num
        cmp #10
        bcc :+
        lda #0
:       pha
        lda q16
        sta num
        lda q16+1
        sta num+1
        jsr pdec
        lda #'.'
        jsr putch
        pla
        ora #'0'
        jsr putch
        lda #<txt_times
        ldy #>txt_times
        jsr pr
        lda spd
        sta num
        lda spd+1
        sta num+1
        jsr pdec
        lda #<txt_loops
        ldy #>txt_loops
        jmp pr

; div8: num = num / dv8, A the remainder
div8:   lda #0
        ldx #16
:       asl num
        rol num+1
        rol a
        bcs @sub
        cmp dv8
        bcc @n
@sub:   sbc dv8
        inc num
@n:     dex
        bne :-
        rts

; ---------------------------------------------------------------------------
; SOUND: the SIDs, the video chips

pg_sound:
        ldx #3
        lda #<txt_h_sids
        ldy #>txt_h_sids
        jsr heading
        ldx #0
@s:     stx si
        txa
        clc
        adc #4
        tax
        ldy #2
        jsr at
        jsr paper
        ldx si
        lda sid_hi,x
        pha
        lda sid_lo,x
        tax
        pla
        jsr phex16
        lda #VAL_COL-1-2
        sta cx
        ldx si                  ; its model, lit when it is a SID
        lda sd_st,x
        tax
        lda sdn_lo,x
        ldy sdn_hi,x
        pha
        lda sd_col,x
        tax
        pla
        jsr badge
        ldx si
        lda sd_st,x
        cmp #SD_6581
        bcc @nt
        lda #'('
        jsr putch
        ldx si
        lda sd_osc,x
        jsr phex8
        lda #')'
        jsr putch
        inc cx
        ldx si
        beq @first
        cpx sd_2nd
        bne @nt
        lda #<txt_second
        ldy #>txt_second
        jsr pr
        jmp @nt
@first: lda #<txt_first
        ldy #>txt_first
        jsr pr
@nt:    ldx si
        inx
        cpx #4
        bne @s
        ldx #9                  ; how many
        lda #<txt_l_found2
        ldy #>txt_l_found2
        jsr label
        lda sd_n
        jsr pdec8
        lda #<txt_sids
        ldy #>txt_sids
        jsr pr
        lda sd_n                ; 3 voices each
        asl a
        adc sd_n
        jsr pdec8
        lda #<txt_voices
        ldy #>txt_voices
        jsr pr
        ldx #12                 ; the video
        lda #<txt_h_video
        ldy #>txt_h_video
        jsr heading
        ldx #13
        lda #<txt_l_vic
        ldy #>txt_l_vic
        jsr label
        jsr pr_std
        lda #<txt_comma
        ldy #>txt_comma
        jsr pr
        lda lmax
        sta num
        lda lmax+1
        sta num+1
        jsr pdec
        lda #<txt_lines
        ldy #>txt_lines
        jsr pr
        ldx #14
        lda #<txt_l_kntsc
        ldy #>txt_l_kntsc
        jsr label
        lda #<txt_ksays
        ldy #>txt_ksays
        jsr pr
        lda PALNTS
        jsr phex8
        ldx #15
        lda #<txt_l_vdc
        ldy #>txt_l_vdc
        jsr label
        lda vdc_ok
        bne :+
        lda #<txt_novdc
        ldy #>txt_novdc
        jmp pr
:       ldx #COL_ON
        lda #<txt_vdc
        ldy #>txt_vdc
        jsr badge
        lda #<txt_version
        ldy #>txt_version
        jsr pr
        lda vdc_ver
        jsr phex8
        ldx #16
        ldy #VAL_COL
        jsr at
        lda #<txt_80col
        ldy #>txt_80col
        jmp pr

; pr_std: PAL or NTSC, by the lines counted
pr_std: lda #<txt_ntsc
        ldy #>txt_ntsc
        ldx lmax
        cpx #<312
        bne :+
        lda #<txt_pal
        ldy #>txt_pal
:       jmp pr

        .segment "HICODE"
; ---------------------------------------------------------------------------
; MEMORY: the map, the TPA, the shell, what is resident, the REU

pg_memory:
        lda #9                  ; (the values: from column 9)
        sta vcol
        ldx #3
        lda #<txt_h_map
        ldy #>txt_h_map
        jsr heading
        lda #0                  ; the map: 64 cells of 1 KB, two rows
        sta mk
@row:   lda mk
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a                   ; (0, 1)
        tax
        pha
        txa
        clc
        adc #4
        tax
        ldy #1
        jsr at
        jsr paper
        pla
        beq :+
        lda #$80
:       ldx #0
        jsr phex16
        lda #6
        sta cx
@cell:  jsr kb_col
        sta pcol
        lda #CH_EDGE_R
        jsr putc
        inc mk
        lda mk
        and #$1F
        bne @cell
        lda mk
        cmp #64
        bne @row
        ldx #6                  ; the legend
        ldy #7
        jsr at
        ldx #COL_SEL
        lda #<txt_g_tpa
        ldy #>txt_g_tpa
        jsr badge
        ldx #COL_ON
        lda #<txt_g_used
        ldy #>txt_g_used
        jsr badge
        lda #CH_EDGE_R
        jsr putc
        lda #<txt_g_free
        ldy #>txt_g_free
        jsr pr
        inc cx
        ldx #COL_BTN
        lda #<txt_g_rom
        ldy #>txt_g_rom
        jsr badge
        ldx #8                  ; the TPA
        lda #<txt_l_tpa
        ldy #>txt_l_tpa
        jsr label
        lda TXTTAB+1
        ldx TXTTAB
        jsr phex16
        lda #'-'
        jsr putch
        lda m_top               ; (the last byte: MEMSIZ - 1)
        sec
        sbc #1
        tax
        lda m_top+1
        sbc #0
        jsr phex16
        inc cx
        lda m_free
        sta num
        lda m_free+1
        sta num+1
        jsr pdec
        lda #<txt_bytes
        ldy #>txt_bytes
        jsr pr
        ldx #9                  ; the shell
        lda #<txt_l_shell
        ldy #>txt_l_shell
        jsr label
        lda k_ok
        bne :+
        lda #<txt_noshell
        ldy #>txt_noshell
        jsr pr
        jmp @ed
:       ldx K_SHLEN
        bne :+
        lda #':'
        jsr putch
        lda #'*'
        jsr putch
        jmp @on
:       ldx #0
:       cpx K_SHLEN
        beq @on
        cpx #12                 ; (KEEP: 12 at most, no "//:")
        beq @on
        lda K_SHNAME,x
        jsr putch
        inx
        bne :-
@on:    lda #<txt_ondrive
        ldy #>txt_ondrive
        jsr pr
        lda K_SHDEV
        jsr pdec8
@ed:    ldx #10                 ; EDITOR
        lda #<txt_l_editor
        ldy #>txt_l_editor
        jsr label
        lda #>MEM_EDITOR
        ldx #<MEM_EDITOR
        jsr phex16
        inc cx
        lda ed_used
        bne :+
        ldx #COL_PAPER
        lda #<txt_free
        ldy #>txt_free
        jsr badge
        jmp @core
:       ldx #COL_ON
        lda #<txt_inuse
        ldy #>txt_inuse
        jsr badge
@core:  ldx #11                 ; CORE: the library's stub
        lda #<txt_l_core
        ldy #>txt_l_core
        jsr label
        lda #>MEM_CORE
        ldx #<MEM_CORE
        jsr phex16
        inc cx
        lda xd_stub
        bne :+
        ldx #COL_PAPER
        lda #<txt_free
        ldy #>txt_free
        jsr badge
        jmp @nuc
:       ldx #COL_ON
        lda #<txt_stub
        ldy #>txt_stub
        jsr badge
@nuc:   ldx #12                 ; NUCLEUS: xdos64
        lda #<txt_l_nucleus
        ldy #>txt_l_nucleus
        jsr label
        lda #>MEM_NUCLEUS
        ldx #<MEM_NUCLEUS
        jsr phex16
        inc cx
        lda xd_ok
        bne :+
        ldx #COL_PAPER
        lda #<txt_free
        ldy #>txt_free
        jsr badge
        jmp @lib
:       jsr paper
        lda #COL_ON
        sta pcol
        lda #' '
        jsr putch
        lda #<txt_xdos
        ldy #>txt_xdos
        jsr pr
        lda xd_vok              ; XDOS64O 0.28: the build's name, its
        beq @nov                ;  letter (xd_bld) and its version
        lda xd_bld
        beq :+
        jsr putch
:       lda #' '
        jsr putch
        ldx #0
:       lda xd_ver,x
        jsr putch
        inx
        cpx #4
        bne :-
@nov:   lda #' '
        jsr putch
        jsr paper
        inc cx
        lda #<txt_lnch
        ldy #>txt_lnch
        jsr pr
        lda xd_lnch
        jsr pdec8
@lib:   ldx #13                 ; the library under the KERNAL
        lda #<txt_l_lib
        ldy #>txt_l_lib
        jsr label
        lda #>MEM_UNDERKERNAL
        ldx #<MEM_UNDERKERNAL
        jsr phex16
        inc cx
        lda xd_lib
        bne :+
        ldx #COL_PAPER
        lda #<txt_none
        ldy #>txt_none
        jsr badge
        jmp @reu
:       ldx #COL_ON
        lda #<txt_lib
        ldy #>txt_lib
        jsr badge
        lda #<txt_api
        ldy #>txt_api
        jsr pr
        lda xd_api
        jsr pdec8
        ldx #0                  ; RXLIB, the library's REU part: lit when
        lda xd_api              ;  it is in the REU (API 5 on)
        cmp #5
        bcc :+
        lda rxc_ok
        cmp #1
        bne :+
        inx
:       lda #<txt_rxlib
        ldy #>txt_rxlib
        jsr onoff
@reu:   ldx #15
        lda #<txt_h_reu
        ldy #>txt_h_reu
        jsr heading
        ldx #16
        lda #<txt_l_size
        ldy #>txt_l_size
        jsr label
        lda reu_ok
        bne :+
        lda #<txt_noreu
        ldy #>txt_noreu
        jmp pr
:       lda rlast               ; KB = (banks) * 64
        clc
        adc #1
        sta num
        lda #0
        rol a
        sta num+1
        ldy #6
:       asl num
        rol num+1
        dey
        bne :-
        jsr paper
        lda #COL_ON
        sta pcol
        lda #' '
        jsr putch
        jsr pdec
        lda #<txt_kb
        ldy #>txt_kb
        jsr pr
        jsr paper
        inc cx
        lda rlast
        clc
        adc #1
        sta num
        lda #0
        rol a
        sta num+1
        jsr pdec
        lda #<txt_banks
        ldy #>txt_banks
        jsr pr
        jmp reu_parts

; kb_col: the colour of the map's cell mk (1 KB): the system, the TPA,
; something resident or free, the ROMs and I/O
kb_col: lda mk
        cmp #2                  ; $0000-$07FF: the system's
        bcc @rom
        cmp #(>MEM_UNDERBASIC)/4
        bcs @hi
        lda m_top+1             ; the TPA up to MEMSIZ; above it,
        clc                     ;  something resident (MEMSIZ lowered)
        adc #3
        lsr a
        lsr a
        cmp mk
        beq @used
        bcc @used
        lda #COL_SEL
        rts
@hi:    cmp #(>MEM_EDITOR)/4
        bcc @rom                ; BASIC's ROM
        cmp #(>MEM_CORE)/4
        bcs :+
        lda ed_used             ; EDITOR
        bne @used
        beq @free
:       cmp #(>MEM_CORE)/4+1
        bcs :+
        lda xd_ok               ; CORE and NUCLEUS
        ora xd_stub
        bne @used
        beq @free
:       cmp #(>MEM_UNDERKERNAL)/4
        bcc @rom                ; I/O
        lda xd_lib              ; the KERNAL; under it the library
        bne @used
@rom:   lda #COL_BTN
        rts
@used:  lda #COL_ON
        rts
@free:  lda #COL_PAPER
        rts

; reu_parts: the REU as a bar of 32 cells, each partition of the EBR in
; a colour of its own, then the partitions listed (as INFO)
reu_parts:
        ldx #17
        ldy #1
        jsr at
        jsr paper
        lda #<txt_bank0
        ldy #>txt_bank0
        jsr pr
        lda #6
        sta cx
        lda rlast               ; a cell: (banks) * 8 pages
        clc
        adc #1
        sta cpg
        lda #0
        rol a
        sta cpg+1
        ldx #3
:       asl cpg
        rol cpg+1
        dex
        bne :-
        lda #0
        sta pg
        sta pg+1
        sta mk
@cell:  lda #COL_PAPER          ; the partition the page pg is in
        sta tc
        lda ebr_ok
        beq @put
        ldx #16
        ldy #0
@p:     lda ebr,x
        beq @np
        lda pg+1                ; start <= pg
        cmp ebr+13,x
        bcc @np
        bne :+
        lda pg
        cmp ebr+12,x
        bcc @np
:       lda ebr+15,x            ; pg <= end
        cmp pg+1
        bcc @np
        bne :+
        lda ebr+14,x
        cmp pg
        bcc @np
:       lda part_col,y
        sta tc
@np:    txa
        clc
        adc #16
        tax
        iny
        cpy #4
        bne @p
@put:   bit rf_flags            ; MIDIPLAY's cache (reufree.inc): bank 0
        bvc :+
        lda pg+1
        bne :+
        lda pg
        cmp #RF_MC_PAGES
        bcs :+
        lda #COL_MC
        sta tc
:       lda tc
        sta pcol
        lda #CH_EDGE_R
        jsr putc
        lda pg
        clc
        adc cpg
        sta pg
        lda pg+1
        adc cpg+1
        sta pg+1
        inc mk
        lda mk
        cmp #32
        beq :+
        jmp @cell
:       lda ebr_ok              ; the partitions
        bne :+
        ldx #18
        ldy #2
        jsr at
        jsr paper
        lda #<txt_noebr
        ldy #>txt_noebr
        jsr pr
        jmp reu_freeln
:       ldx #16
        ldy #0
@l:     stx px_
        sty py_
        lda ebr,x
        bne :+
        jmp @nl
:       tya
        clc
        adc #18
        tax
        ldy #2
        jsr at
        ldy py_
        lda part_col,y
        sta pcol
        lda #CH_BLOCK
        jsr putc
        jsr putc
        jsr paper
        inc cx
        ldx px_                 ; the name (12 at most)
        ldy #12
:       lda ebr,x
        beq :+
        jsr putch
        inx
        dey
        bne :-
:       lda #18
        sta cx
        ldx px_
        lda #'$'
        jsr putch
        lda ebr+13,x
        jsr phex2
        lda ebr+12,x
        jsr phex2
        lda #0
        jsr phex2
        lda #'-'
        jsr putch
        lda #'$'
        jsr putch
        lda ebr+15,x
        jsr phex2
        lda ebr+14,x
        jsr phex2
        lda #$FF
        jsr phex2
        lda #' '                ; its size: last - first + 1 pages
        jsr putch
        ldx px_
        sec
        lda ebr+14,x
        sbc ebr+12,x
        sta num
        lda ebr+15,x
        sbc ebr+13,x
        sta num+1
        inc num
        bne :+
        inc num+1
:       jsr pkb
@nl:    lda px_
        clc
        adc #16
        tax
        ldy py_
        iny
        cpy #4
        beq :+
        jmp @l
:       bit rf_flags            ; MIDIPLAY's cache, on the first free row
        bvc reu_freeln
        ldx #16
        ldy #18
:       lda ebr,x
        beq :+
        iny
        txa
        adc #16                 ; (carry clear)
        tax
        cmp #80
        bcc :-
        bcs reu_freeln
:       tya
        tax
        ldy #2
        jsr at
        lda #COL_MC
        sta pcol
        lda #CH_BLOCK
        jsr putc
        jsr putc
        jsr paper
        inc cx
        lda #<txt_mc
        ldy #>txt_mc
        jsr pr
        lda #18
        sta cx
        lda #<txt_mcat
        ldy #>txt_mcat
        jsr pr
        lda #<RF_MC_PAGES
        sta num
        lda #0
        sta num+1
        jsr pkb
        ; (on to the free space)

; reu_freeln: the REU's free space (reufree.inc), counted from the EBR;
; without one, not recorded
reu_freeln:
        ldx #22
        lda #<txt_l_free
        ldy #>txt_l_free
        jsr label
        bit rf_flags
        bmi :+
        lda #<txt_rfnone
        ldy #>txt_rfnone
        jmp pr
:       lda #COL_ON
        sta pcol
        lda #' '
        jsr putch
        lda rf_free
        sta num
        lda rf_free+1
        sta num+1
        jsr pkb
        lda #' '
        jsr putch
        jsr paper
        lda rf_xp
        beq @r
        inc cx
        lda #<txt_rfx
        ldy #>txt_rfx
        jsr pr
        lda rf_xused
        sta num
        lda rf_xused+1
        sta num+1
        jsr pkb
        lda #<txt_rfused
        ldy #>txt_rfused
        jmp pr
@r:     rts

; pkb: num pages as KB (num / 4, rounded down), then "K"
pkb:    lsr num+1
        ror num
        lsr num+1
        ror num
        jsr pdec
        lda #'K'
        jmp putch

; ---------------------------------------------------------------------------
; DRIVES: 8-11, the Ultimate

pg_drives:
        ldx #W_TOP
        lda #<txt_h_drives
        ldy #>txt_h_drives
        jsr heading
        ldx #0
@d:     stx di
        stx tt
        txa                     ; three rows a drive, from row 3
        asl a
        adc tt
        adc #W_TOP+1
        sta dr_row
        tax
        ldy #1
        jsr at
        ldx di                  ; its number, lit when it is there
        txa
        clc
        adc #8
        sta drive
        lda dr_ok,x
        tax
        lda #COL_PAPER
        cpx #0
        beq :+
        lda #COL_ON
:       sta pcol
        lda drive
        cmp #10
        bcs :+
        lda #' '
        jsr putch
        lda drive
:       jsr pdec8
        lda #' '
        jsr putch
        jsr paper
        ldx dr_row
        ldy #KND_COL
        jsr at
        ldx di
        lda dr_ok,x
        bne :+
        lda #<txt_nodrive0
        ldy #>txt_nodrive0
        jsr pr
        jmp @next
:       lda dk_ult,x            ; the kind: "ULT A 1541", "1581", ...
        beq :+
        pha
        lda #<txt_ult
        ldy #>txt_ult
        jsr pr
        pla
        jsr putch
        lda #' '
        jsr putch
:       ldx di
        lda dk_m41,x
        beq :+
        lda #<txt_m41
        ldy #>txt_m41
        bne @pk
:       lda dk_kind,x
        tax
        lda kn_lo,x
        ldy kn_hi,x
@pk:    jsr pr
        ldx dr_row              ; what it says it is
        ldy #DOS_COL
        jsr at
        ldx di
        lda dr_off,x
        tay
        lda dr_len,x
        sta tt
        ldx #0
:       cpx tt
        beq :+
        lda dr_txt,y
        jsr putch
        iny
        inx
        bne :-
:       ldx dr_row              ; the disk: free / total, sides, RAM, P
        inx
        ldy #KND_COL
        jsr at
        lda #<txt_free
        ldy #>txt_free
        jsr pr
        lda #' '
        jsr putch
        ldx di
        lda dk_fok,x
        beq :+
        lda dk_free,x
        sta num
        lda dk_freeh,x
        sta num+1
        jsr pdec
        jmp @tot
:       jsr pq
@tot:   lda #'/'
        jsr putch
        ldx di
        lda dk_kind,x
        tay
        lda k_tot,y
        cpy #DK_1571            ; a 1571: 1328 with a double-sided disk
        bne :+                  ;  (and in its own mode)
        ldy dk_ds,x
        cpy #CV_YES
        bne :+
        lda #2
:       tay
        bne :+
        jsr pq
        jmp @ds
:       lda tot_lo-1,y
        sta num
        lda tot_hi-1,y
        sta num+1
        jsr pdec
@ds:    lda #' '
        jsr putch
        ldx di                  ; the sides
        ldy #CF_DS
        jsr cval
        tax
        lda sd_lo,x
        ldy sd_hi,x
        jsr pr
        lda #<txt_ram
        ldy #>txt_ram
        jsr pr
        ldx di
        lda dk_kind,x
        tax
        lda k_ram,x
        tax
        lda ram_lo,x
        ldy ram_hi,x
        jsr pr
        lda #' '
        jsr putch
        ldx di
        lda dk_kind,x
        tax
        lda k_p,x
        tax
        lda p_lo,x
        ldy p_hi,x
        jsr pr
        ldx dr_row              ; what it can do: lit, plain, or "?"
        inx
        inx
        ldy #KND_COL
        jsr at
        ldy #0
@c:     sty ti
        ldx di
        jsr cval
        sta tk
        tax
        lda #COL_PAPER
        cpx #CV_YES
        bne :+
        lda #COL_ON
:       sta pcol
        ldx ti
        lda cf_lo,x
        ldy cf_hi,x
        jsr pr
        jsr paper
        lda #' '
        ldx tk
        cpx #CV_UNK
        bne :+
        lda #'?'
:       jsr putch
        ldy ti
        iny
        cpy #NCF
        bne @c
@next:  ldx di
        inx
        cpx #4
        beq @c64
        jmp @d
@c64:   ldx #C64_ROW            ; the C64: JiffyDOS in its KERNAL
        lda #<txt_l_c64
        ldy #>txt_l_c64
        jsr label
        lda #<txt_kjiffy
        ldy #>txt_kjiffy
        ldx jf_ok
        jsr onoff
@u:     ldx #ULT_ROW            ; the Ultimate: drive U, its drives
        lda #<txt_h_ult
        ldy #>txt_h_ult
        jsr heading
        ldx #ULT_ROW+1
        ldy #1
        jsr at
        ldx u_ok
        lda #'U'
        jsr ubadge
        lda u_ok
        bne :+
        lda #<txt_nouci
        ldy #>txt_nouci
        jmp pr
:       lda #<txt_ufiles
        ldy #>txt_ufiles
        jsr pr
        ldx #0
:       cpx u_plen
        beq :+
        lda u_path,x
        jsr putch
        inx
        bne :-
:       ldx #ULT_ROW+2
        ldy #6
        jsr at
        lda #<txt_iecdrv
        ldy #>txt_iecdrv
        jsr pr
        lda u_iec
        jsr pdec8
        ldx #0                  ; drives A and B
@ub:    stx ty
        txa
        clc
        adc #ULT_ROW+3
        tax
        ldy #6
        jsr at
        lda #<txt_drvab
        ldy #>txt_drvab
        jsr pr
        lda ty
        clc
        adc #'A'
        jsr putch
        lda #' '
        jsr putch
        ldx ty                  ; its number right-aligned, as 8-11 above
        lda ua_num,x            ;  (the user, 2026-12-20: "align device
        cmp #10                 ;  numbers 8,9,10,11 on the right side")
        bcs :+
        inc cx
:       jsr pdec8
        inc cx
        ldx ty
        lda ua_type,x           ; 0-2: a 1541, 1571, 1581
        cmp #3
        bcs :+
        asl a
        asl a
        tay
        ldx #0
@ty:    lda txt_dtypes,y
        jsr putch
        iny
        inx
        cpx #4
        bne @ty
        inc cx
:       ldy ty
        ldx ua_on,y
        lda #<txt_on
        ldy #>txt_on
        cpx #0
        bne :+
        lda #<txt_off
        ldy #>txt_off
:       jsr onoff
        ldx ty
        inx
        cpx #2
        bne @ub
        ldx #ULT_ROW+5
        ldy #6
        jsr at
        jmp pr_fw

; cval: drive X's capability Y (CF_): CV_NO, CV_YES or CV_UNK (A; X, Y
; kept): what was found (dk_jd, dk_rtc, dk_ds; the Ultimate's drives
; take disk images), else what its kind can do (k_caps)
cval:   stx cv_x
        sty cv_y
        cpy #CF_IMG
        bne :+
        lda dk_ult,x
        beq @tab
        lda #CV_YES
        rts
:       cpy #CF_JD
        bne :+
        lda dk_jd,x
        jmp @f
:       cpy #CF_RTC
        bne :+
        lda dk_rtc,x
        jmp @f
:       cpy #CF_DS
        bne @tab
        lda dk_ds,x
@f:     cmp #CV_UNK
        bne @r
@tab:   tya
        asl a
        asl a
        asl a
        adc dk_kind,x
        tax
        lda k_caps,x
        ldx cv_x
@r:     rts

        .segment "CODE"         ; (in CODE: HICODE and RODATA are full)
; pq: a "?"
pq:     lda #'?'
        jmp putch
        .segment "HICODE"

; ubadge: the letter A as a drive's badge (" U "), lit when X is not 0
ubadge: pha
        lda #COL_PAPER
        cpx #0
        beq :+
        lda #COL_ON
:       sta pcol
        lda #' '
        jsr putch
        pla
        jsr putch
        lda #' '
        jsr putch
        lda #' '
        jsr putch
        jsr paper
        inc cx
        rts

        .segment "CODE"
; ---------------------------------------------------------------------------
; The status line: messages; else what the machine is, and PAL or NTSC

status_back:
        jsr clear_status
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #33                 ; (the names: up to column 34)
        sta clip
        jsr pr_names
        lda #40
        sta clip
        lda #35
        sta cx
        jsr pr_std
        rts

; msg: the text at A/Y (ASCII) on the status line, in COL_EDIT
msg:    pha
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

clear_status:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda #COL_PAPER
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        jmp paper

; pr_names: the names of the type's bits set (as INFO's MACHINE line)
pr_names:
        lda #0
        sta tt                  ; (names so far)
        lda m_type
        and #(CT_MACHS | CM_C128)
        bne :+
        lda #<txt_c64
        ldy #>txt_c64
        jsr pr
        inc tt
:       ldx #NNM-1
@bit:   lda nm_bit,x
        and m_type
        beq @nb
        stx ti
        lda tt
        beq :+
        lda #<txt_comma
        ldy #>txt_comma
        jsr pr
:       inc tt
        ldx ti
        lda nm_lo,x
        ldy nm_hi,x
        jsr pr
        ldx ti
@nb:    dex
        bpl @bit
        rts

; ---------------------------------------------------------------------------
; Text

; at: dp = the screen at row X, column Y; ep its colour RAM; cx 0, acol Y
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

; putch: the ASCII character A (lower case as upper, others as "?")
putch:  cmp #$61
        bcc :+
        cmp #$7B
        bcs @bad
        and #$DF
:       cmp #$20
        bcc @bad
        cmp #$60
        bcc :+
@bad:   lda #'?'
:       jsr scr_rev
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

; scr_rev: ASCII (PETSCII, the upper case set) to its code in the font
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; phex16: A (high) X (low) as $XXXX; phex8: A as $XX; phex2: A as XX
phex16: pha
        lda #'$'
        jsr putch
        pla
        jsr phex2
        txa
        jmp phex2
phex8:  pha
        lda #'$'
        jsr putch
        pla
phex2:  pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr :+
        pla
        and #$0F
:       cmp #10
        bcc :+
        adc #6
:       adc #'0'
        jmp putch

; pdec8: A in decimal; pdec: num (16 bits) in decimal (X Y kept)
pdec8:  sta num
        lda #0
        sta num+1
pdec:   txa
        pha
        tya
        pha
        lda #0
        sta dz                  ; (a digit printed)
        ldx #3
@p:     ldy #0                  ; how many times 10^(x+1)
@s:     lda num
        sec
        sbc p10_lo,x
        sta tt
        lda num+1
        sbc p10_hi,x
        bcc @d
        sta num+1
        lda tt
        sta num
        iny
        bne @s
@d:     tya
        bne :+
        lda dz
        beq @z
:       tya
        ora #'0'
        jsr putch
        inc dz
@z:     dex
        bpl @p
        lda num
        ora #'0'
        jsr putch
        pla
        tay
        pla
        tax
        rts
p10_lo: .byte <10, <100, <1000, <10000
p10_hi: .byte >10, >100, >1000, >10000

        .segment "HICODE"
        .include "uci.inc"
        .include "turbo.inc"    ; (tb_find: TURBO, on a U64)
        .segment "CODE"
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
        .include "ports.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "SYSINFO V", SI_VERSION
        .segment "HICODE"
        .include "feedback.inc"
        .segment "CODE"
.endif

; ---------------------------------------------------------------------------
; Texts

        .segment "RODATA"

txt_title:   fcode "SYSINFO  V", SI_VERSION, " "
             .byte 0
bar:         .byte " {RREFRESH  {QQUIT", 0
; the tabs: 9 characters each, the key's place
tab_txt:     .byte " MACHINE ", "  SOUND  ", " MEMORY  ", " DRIVES  "
tab_kpos:    .byte 1, 2, 6, 1
txt_asking:  .byte "LOOKING AT THE MACHINE", 0
txt_asking_d: .byte "ASKING THE DRIVES", 0

; MACHINE
txt_h_mach:  .byte "THE MACHINE", 0
txt_l_type:  .byte "TYPE", 0
txt_l_kernal: .byte "KERNAL", 0
txt_l_jiffy: .byte "JIFFYDOS", 0
txt_l_cpu:   .byte "CPU", 0
txt_l_ult:   .byte "ULTIMATE", 0
txt_l_turbo: .byte "TURBO", 0
txt_tb1:     .byte "ENABLE REGISTERS IN U64 MENU", 0
txt_tb2:     .byte "ON, 1 MHZ NOW", 0
txt_tb3:     .byte "ON, FAST NOW", 0
tbs_lo:      .byte <txt_tb1, <txt_tb2, <txt_tb3
tbs_hi:      .byte >txt_tb1, >txt_tb2, >txt_tb3
txt_h_caps:  .byte "CAPABILITIES", 0
txt_l_xdcaps: .byte "XDOS64'S", 0
txt_l_found: .byte "FOUND NOW", 0
txt_known:   .byte "KNOWN ", 0
txt_mach:    .byte " MACH ", 0
txt_type:    .byte " TYPE ", 0
txt_noxdcaps: .byte "NONE (XDOS64 NOT LOADED)", 0
txt_legend1: .byte "P PAL  N NTSC  C C128  R REU  S SID 2", 0
txt_legend2: .byte "V VDC  F JIFFYDOS  U ULTIMATE (UCI)", 0
cm_letters:  .byte "PNCRSVFU"
txt_yes:     .byte "YES", 0
txt_no:      .byte "NO", 0
txt_at:      .byte "AT ", 0
txt_times:   .byte " X A C64 (", 0
txt_loops:   .byte " LOOPS)", 0
txt_nouci:   .byte "NO COMMAND INTERFACE", 0
txt_iec:     .byte "IEC DRIVE ", 0
uk_lo:       .byte <txt_none, <txt_uk1, <txt_uk2, <txt_uk3
uk_hi:       .byte >txt_none, >txt_uk1, >txt_uk2, >txt_uk3
txt_uk1:     .byte "U64", 0
txt_uk2:     .byte "ULTIMATE II", 0
txt_uk3:     .byte "ULTIMATE", 0
fw_lo:       .byte <txt_fw0, <txt_fw1, <txt_fw2
fw_hi:       .byte >txt_fw0, >txt_fw1, >txt_fw2
txt_fw0:     .byte "FIRMWARE UNKNOWN", 0
txt_fw1:     .byte "FIRMWARE BEFORE 3.15", 0
txt_fw2:     .byte "FIRMWARE 3.15 OR LATER", 0
; the type's badges: the bit (0: C64), the row, the name
mt_bit:      .byte 0, CM_C128, CT_SX64, CT_U64, CT_ULTC, CT_C65, CT_TC64, CT_FAST
NMT = * - mt_bit
mt_row:      .byte 4, 4, 4, 4, 5, 5, 6, 6
mt_lo:       .byte <txt_c64, <txt_b128, <txt_sx64, <txt_uk1, <txt_uk2, <txt_bm65, <txt_btc, <txt_fast
mt_hi:       .byte >txt_c64, >txt_b128, >txt_sx64, >txt_uk1, >txt_uk2, >txt_bm65, >txt_btc, >txt_fast
txt_b128:    .byte "C128", 0
txt_bm65:    .byte "MEGA65", 0
txt_btc:     .byte "CHAMELEON", 0
; the names (the status line, as INFO's): from the last to the first
nm_bit:      .byte CT_FAST, CT_TC64, CT_ULTC, CT_SX64, CM_C128, CT_U64, CT_C65
NNM = * - nm_bit
nm_lo:       .byte <txt_fast, <txt_tc64, <txt_uk2, <txt_sx64, <txt_c128, <txt_u64, <txt_m65
nm_hi:       .byte >txt_fast, >txt_tc64, >txt_uk2, >txt_sx64, >txt_c128, >txt_u64, >txt_m65
txt_c64:     .byte "C64", 0
txt_comma:   .byte ", ", 0
txt_c128:    .byte "C128 IN C64 MODE", 0
txt_sx64:    .byte "SX-64", 0
txt_u64:     .byte "ULTIMATE 64", 0
txt_m65:     .byte "MEGA65", 0
txt_tc64:    .byte "CHAMELEON", 0
txt_fast:    .byte "FAST", 0
krev_b:      .byte $AA, $00, $03, $43, $64
NKREV = 5
krev_lo:     .byte <txt_r1, <txt_r2, <txt_r3, <txt_sx64, <txt_4064
krev_hi:     .byte >txt_r1, >txt_r2, >txt_r3, >txt_sx64, >txt_4064
txt_r1:      .byte "REV 1", 0
txt_r2:      .byte "REV 2", 0
txt_r3:      .byte "REV 3", 0
txt_4064:    .byte "4064", 0

; SOUND
txt_h_sids:  .byte "SID CHIPS", 0
sdn_lo:      .byte <txt_none, <txt_mirror, <txt_6581, <txt_8580
sdn_hi:      .byte >txt_none, >txt_mirror, >txt_6581, >txt_8580
sd_col:      .byte COL_PAPER, COL_PAPER, COL_ON, COL_ON
txt_none:    .byte "NONE", 0
txt_mirror:  .byte "A MIRROR", 0
txt_6581:    .byte "6581", 0
txt_8580:    .byte "8580", 0
txt_first:   .byte "THE SID", 0
txt_second:  .byte "A SECOND SID", 0
txt_l_found2: .byte "FOUND", 0
txt_sids:    .byte " SID(S), ", 0
txt_voices:  .byte " VOICES", 0
txt_h_video: .byte "VIDEO", 0
txt_l_vic:   .byte "VIC-II", 0
txt_l_kntsc: .byte "KERNAL", 0
txt_ksays:   .byte "PALNTS ", 0
txt_l_vdc:   .byte "VDC", 0
txt_novdc:   .byte "NONE (A C128 HAS ONE)", 0
txt_vdc:     .byte "8563/8568", 0
txt_version: .byte "VERSION ", 0
txt_80col:   .byte "80 COLUMNS, A C128'S", 0
txt_pal:     .byte "PAL", 0
txt_ntsc:    .byte "NTSC", 0
txt_lines:   .byte " LINES", 0

; MEMORY
txt_h_map:   .byte "MEMORY  1 KB A CELL", 0
txt_g_tpa:   .byte "TPA", 0
txt_g_used:  .byte "RESIDENT", 0
txt_g_free:  .byte "FREE", 0
txt_g_rom:   .byte "ROM, I/O", 0
txt_l_tpa:   .byte "TPA", 0
txt_bytes:   .byte " BYTES", 0
txt_l_shell: .byte "SHELL", 0
txt_noshell: .byte "NONE KEPT", 0
txt_ondrive: .byte " ON DRIVE ", 0
txt_l_editor: .byte "EDITOR", 0
txt_l_core:  .byte "CORE", 0
txt_l_nucleus: .byte "NUCLEUS", 0
txt_l_lib:   .byte "LIBRARY", 0
txt_free:    .byte "FREE", 0
txt_inuse:   .byte "IN USE", 0
txt_stub:    .byte "XDOS64'S STUB", 0
txt_xdos:    .byte "XDOS64", 0
txt_lnch:    .byte "LAUNCHER ", 0
txt_lib:     .byte "XDOS64'S", 0
txt_api:     .byte "API ", 0
txt_rxlib:   .byte "RXLIB", 0
txt_l_clip:  .byte "CLIPBOARD", 0
txt_empty:   .byte "EMPTY", 0
txt_cut:     .byte "CUT ", 0
txt_inreu:   .byte "(REU)", 0
txt_inram:   .byte "(RAM)", 0
txt_h_reu:   .byte "REU", 0
txt_l_size:  .byte "SIZE", 0
txt_noreu:   .byte "NONE", 0
txt_kb:      .byte " KB ", 0
txt_banks:   .byte " BANKS OF 64 KB", 0
txt_bank0:   .byte "$00", 0
txt_noebr:   .byte "NO PARTITIONS (NO XDOS64 EBR)", 0
txt_l_free:  .byte "FREE", 0
txt_rfnone:  .byte " ?  NO EBR: NOT RECORDED", 0
txt_rfx:     .byte "XDOS ", 0
txt_rfused:  .byte " USED", 0
txt_mc:      .byte "MIDI CACHE", 0
txt_mcat:    .byte "$000000-$00ABFF ", 0
txt_ebr:     .byte "XEBR"
part_col:    .byte COL_ON, COL_SEL, COL_KEY, COL_BTN

; DRIVES
txt_h_drives: .byte "#  KIND       WHAT IT SAYS IT IS", 0
txt_nodrive0: .byte "NOT THERE", 0
txt_h_ult:   .byte "THE ULTIMATE", 0
txt_ufiles:  .byte "FILES ", 0
txt_iecdrv:  .byte "SOFTWARE IEC DRIVE ", 0
txt_drvab:   .byte "DRIVE ", 0
txt_dtypes:  .byte "1541", "1571", "1581"
txt_dtypes0: .byte "1541", 0
txt_dtypes1: .byte "1571", 0
txt_dtypes2: .byte "1581", 0
txt_on:      .byte "ON", 0
txt_off:     .byte "OFF", 0
dr_off:      .byte 0, DRV_MAX, DRV_MAX*2, DRV_MAX*3

; the drives' names (ISHOWSPEED's)
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
txt_cbmdos:  .byte "CBM DOS"
txt_jiffy:   .byte "JIFFY"
txt_jdos:    .byte "1541 JIFFYDOS"
txt_jdos_len = * - txt_jdos
txt_ui:      .byte "UI"
; M-R: where CBM DOS keeps its name ("CBM DOS V2.6 1541"), 17 and 16 bytes
mr_1541: .byte "M-R", <DOS_NAME71, >DOS_NAME71, 17
mr_1581: .byte "M-R", <DOS_NAME81, >DOS_NAME81, 16
mr_kind: .byte "M-R", <DOS_SIG, >DOS_SIG, 2
mr_cmd:  .byte "M-R", <CMD_SIG, >CMD_SIG, 2
mr_bam:  .byte "M-R", <DOS_BAMDS, >DOS_BAMDS, 1
mr_via:  .byte "M-R", <VIA1_PA71, >VIA1_PA71, 1
txt_tra: .byte "T-RA"
txt_dir: .byte "$0:", $01                ; (no file has this name)
txt_dir_len = * - txt_dir

; the texts looked for in a drive's name (has): JIFFY, CBM DOS, then the
; kinds' (checked from the last: sd2iec's, CMD's before the numbers)
S_JIFFY  = 0
S_CBMDOS = 1
S_KINDS  = 2
s_lo:    .byte <txt_jiffy, <txt_cbmdos, <sk0, <sk1, <sk2, <sk3, <sk4, <sk5, <sk6
s_hi:    .byte >txt_jiffy, >txt_cbmdos, >sk0, >sk1, >sk2, >sk3, >sk4, >sk5, >sk6
s_len:   .byte 5, 7, 4, 4, 4, 6, 4, 6, 6
NSTR = * - s_len
s_kind:  .byte DK_1541, DK_1571, DK_1581, DK_SD2IEC, DK_SD2IEC, DK_CMDFD, DK_CMDHD
sk0:     .byte "1541"
sk1:     .byte "1571"
sk2:     .byte "1581"
sk3:     .byte "SD2IEC"
sk4:     .byte "UIEC"
sk5:     .byte "CMD FD"
sk6:     .byte "CMD HD"

; the kinds: their names, what each can do (CV_; a row a CF_, a column a
; DK_: OTHER 1541 1571 1581 SD2IEC CMD-FD CMD-HD ULT-IEC)
kn_lo:   .byte <kn0, <txt_dtypes0, <txt_dtypes1, <txt_dtypes2, <sk3, <sk5, <sk6, <kn7
kn_hi:   .byte >kn0, >txt_dtypes0, >txt_dtypes1, >txt_dtypes2, >sk3, >sk5, >sk6, >kn7
k_caps:  .byte 2, 1, 1, 1, 1, 1, 1, 2   ; REL files
         .byte 2, 0, 0, 1, 1, 1, 1, 2   ; partitions, subdirectories
         .byte 2, 0, 1, 1, 2, 2, 2, 2   ; burst (a C128's fast serial)
         .byte 2, 2, 2, 2, 1, 1, 1, 2   ; JiffyDOS (else as its name says)
         .byte 2, 0, 0, 0, 1, 0, 0, 2   ; disk images
         .byte 2, 0, 0, 0, 2, 2, 2, 2   ; a clock (else T-RA's answer)
         .byte 2, 0, 2, 1, 2, 1, 2, 2   ; double-sided (a 1571: its BAM)
k_ram:   .byte 0, 1, 1, 2, 0, 0, 0, 0   ; ram_lo: ?, 2K, 8K
k_tot:   .byte 0, 1, 1, 3, 0, 0, 0, 0   ; tot_lo: ?, 664, 1328, 3160
k_p:     .byte 0, 1, 1, 1, 2, 1, 1, 0   ; p_lo: P:?, P:REL, P:FAT
tot_lo:  .byte <664, <1328, <3160
tot_hi:  .byte >664, >1328, >3160
ram_lo:  .byte <txt_q, <txt_2k, <txt_8k
ram_hi:  .byte >txt_q, >txt_2k, >txt_8k
p_lo:    .byte <txt_pq, <txt_prel, <txt_pfat
p_hi:    .byte >txt_pq, >txt_prel, >txt_pfat
sd_lo:   .byte <txt_1side, <txt_2sides, <txt_qsides
sd_hi:   .byte >txt_1side, >txt_2sides, >txt_qsides
cf_lo:   .byte <txt_crel, <txt_cpart, <txt_cburst, <txt_cjd, <txt_cimg, <txt_crtc
cf_hi:   .byte >txt_crel, >txt_cpart, >txt_cburst, >txt_cjd, >txt_cimg, >txt_crtc
kn0:     .byte "OTHER", 0
kn7:     .byte "ULT IEC", 0
txt_m41: .byte "1571 (41)", 0
txt_ult: .byte "ULT ", 0
txt_q:   .byte "?", 0
txt_2k:  .byte "2K", 0
txt_8k:  .byte "8K", 0
txt_pq:  .byte "P:?", 0
txt_prel: .byte "P:REL", 0
txt_pfat: .byte "P:FAT", 0
txt_1side: .byte "1 SIDE ", 0
txt_2sides: .byte "2 SIDES", 0
txt_qsides: .byte "? SIDES", 0
txt_ram: .byte " RAM ", 0
txt_crel: .byte "REL", 0
txt_cpart: .byte "PARTS", 0
txt_cburst: .byte "BURST", 0
txt_cjd: .byte "JIFFY", 0
txt_cimg: .byte "IMAGES", 0
txt_crtc: .byte "RTC", 0
txt_l_c64: .byte "C64", 0
txt_kjiffy: .byte "JIFFYDOS IN THE KERNAL", 0


; the Ultimate's commands
uc_fat:  .byte $05, $22, $02, "X"       ; software IEC: GET_FATNAME, "X"
uc_drv:  .byte $04, $29                 ; control: GET_DRVINFO
uc_path: .byte $01, $12                 ; DOS 1: GET_PATH

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

; ---------------------------------------------------------------------------
; The font: chars14_mac at $2000 (sysinfo.cfg), where the VIC sees RAM
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $7C0
        .assert font = $2000, error, "the font must be at $2000"
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font
        .segment "CODE"

        .segment "BSS"
ld_drive:  .res 1               ; the drive we came from
drive:     .res 1               ; the drive being asked
frame:     .res 1               ; frames (the IRQ counts)
tab:       .res 1               ; the tab shown
; what was found
m_type:    .res 1               ; CT_ bits | CM_C128
spd:       .res 2               ; det_speed's loops in a frame
jf_ok:     .res 1
jf_at:     .res 2
lmax:      .res 2               ; (video.inc) the raster lines
sm_v:      .res 1               ; (video.inc, sidfind.inc)
vdc_ok:    .res 1
vdc_ver:   .res 1
sid_at:    .res 2               ; (sidfind.inc)
si:        .res 1
sd_st:     .res 4               ; SD_...
sd_osc:    .res 4
sd_n:      .res 1
sd_2nd:    .res 1
reu_ok:    .res 1
rlast:     .res 1
ebr_ok:    .res 1
ebr:       .res 256             ; the REU's last page (xdos64's EBR)
xd_ok:     .res 1
xd_lnch:   .res 1
xd_vok:    .res 1
xd_bld:    .res 1               ; the build's letter, 0: XDOS64
xd_ver:    .res 4
xd_stub:   .res 1
xd_lib:    .res 1
xd_api:    .res 1
cl_ok:     .res 1               ; (find_clip) the clipboard there
cl_reu:    .res 1               ;  xdos64's cb_ask answers (the REU's)
cl_y:      .res 1
cb_txt:    .res CB_SHOW         ;  its text's start
u_ok:      .res 1
tb_st:     .res 1               ; TURBO: 0 none, 1 off in the menu, 2 slow, 3 fast
u_iec:     .res 1
u_fw:      .res 1
ua_type:   .res 2               ; the Ultimate's drives A and B
ua_num:    .res 2
ua_on:     .res 2
u_path:    .res DRV_MAX
u_plen:    .res 1
m_top:     .res 2               ; MEMSIZ
m_free:    .res 2               ; MEMSIZ - TXTTAB
k_ok:      .res 1
ed_used:   .res 1
ed_n:      .res 1
f_mach:    .res 1
dr_ok:     .res 4
dr_len:    .res 4
dr_txt:    .res DRV_MAX*4
di:        .res 1
dr_row:    .res 1
dk_kind:   .res 4               ; DK_
dk_ult:    .res 4               ; the Ultimate's drive "A" or "B", else 0
dk_fok:    .res 4               ; blocks free known
dk_free:   .res 4
dk_freeh:  .res 4
dk_jd:     .res 4               ; CV_: JiffyDOS, by its name
dk_rtc:    .res 4               ;  a clock, by T-RA
dk_ds:     .res 4               ;  double-sided, by the BAM (a 1571)
dk_m41:    .res 4               ; a 1571 as a 1541
dn_ok:     .res 1               ; a name found
kb:        .res 2               ; DOS_SIG's bytes
hs_a:      .res 1
hs_x:      .res 1
hs_n:      .res 1
hs_i:      .res 1
dl_n:      .res 1
dl_v:      .res 2
dl_end:    .res 1
cv_x:      .res 1
cv_y:      .res 1
; a drive's name, as it is read
drv_txt:   .res DRV_MAX+24
drv_len:   .res 1
mr_ok:     .res 1
mr_p:      .res 1
mr_q:      .res 1
mr_x:      .res 1
mrbuf:     .res 24
mr_n:      .res 1
stbuf:     .res 40
stlen:     .res 1
st_y:      .res 1
sc_n:      .res 1
sc_y:      .res 1
; numbers
num:       .res 2
dv8:       .res 1
q16:       .res 2
dz:        .res 1
cpg:       .res 2
pg:        .res 2
mk:        .res 1
lt:        .res 1
li:        .res 1
px_:       .res 1
py_:       .res 1
; the screen
cx:        .res 1
acol:      .res 1
clip:      .res 1
pcol:      .res 1
pc_y:      .res 1
cw:        .res 1
cx_row:    .res 1
vcol:      .res 1
ti:        .res 1
tt:        .res 1
ty:        .res 1
tc:        .res 1
tk:        .res 1
bi:        .res 1
bcol:      .res 1
key:       .res 1
kcol:      .res 1
bar_key:   .res 40
mb_prev:   .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
        .segment "CODE"
