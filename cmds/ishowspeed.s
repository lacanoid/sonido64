; ===========================================================================
; ishowspeed - how fast is this machine's disk? (docs/ISHOWSPEED.md)
;
;   ISHOWSPEED            from a shell or BASIC; no arguments
;
; The measuring program docs/SPEED.md's "To measure" asked for: on the
; drive chosen (8 9 10 11), the time of a directory (full, a pattern that
; matches nothing, one name), opening the first file and the last, SAVE,
; LOAD and a byte-by-byte read (CHRIN) of a 16 KB program, writing (CHROUT)
; and reading 16 KB as SEQ and as USR, a save with replace (@0:) checked
; afterwards; finding SPEEDTEST.SEQ's first block (in the directory's
; blocks, U1 and B-P; and by OPEN and an M-R of the last block header a
; 1541 or 1571 read), patching 8 bytes of it in place (U1, B-P, PRINT#, U2) and the
; same by reading, scratching and writing the whole file again; and for
; comparison the REU (64 KB each way) and a CPU copy of 16 KB; and (0.14,
; JiffyDOS's slow byte transfers) READ SEQ timed by CIA 1's TOD with CIA
; 2 off, then also blank (no sprites, no badlines), then also with no
; IRQ (BARE), and WRITE SEQ BARE. At the
; start only the tests not yet measured for this setup (the drive's kind,
; JiffyDOS, an Ultimate) are checked: speedknown.inc, made by
; tools/speedknown.py from what docs/SPEED.md has. Timed in CPU cycles with CIA 2's timers A and B chained as a
; 32-bit counter (the KERNAL's IRQ on, as in normal use: CIA 1's timer),
; shown as seconds and bytes a second (PAL 985248 Hz, NTSC 1022727 Hz).
; The test files are SPEEDTEST.PRG, .SEQ and .USR, scratched before and
; after a run; writing on a drive is asked first (Y/N), once a session.
; S appends the results to SPEED.RES (SEQ, PETSCII text) on the drive the
; program was loaded from; tools/speedread.py turns it into a table.
;
; Keys: CRSR up/down a test (the scroll bar with the mouse), SPACE checks it, RETURN or R runs the cursor's
; test alone, A runs the checked ones; 8 9 0 1 the drive (8 9 10 11);
; I run64's folder against its disk image, U the Ultimate's file access, N
; its network (0.20, ishowspeed_x.inc: ULTSPEED and NETSPEED were these);
; T, TEST: all we want to know of the Ultimate's drive, then sent (k_test);
; D the Ultimate's drive past the serial bus (0.21, ishowspeed_d.inc);
; P the drive's next partition (0.17: its RAMDISK; ishowspeed_pt.inc);
; S saves the results; Q, RUN/STOP, C= + Q or the close box quit (asking
; when the results are not saved). RUN/STOP stops a run.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .import __DCODE_LOAD__, __DCODE_RUN__, __DCODE_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md), the gui64 look
        .include "font.inc"     ; (fcode; glyphs.inc)
APP_DETECT = 1                  ; JiffyDOS, a REU (app.inc, detect.inc)
QUIT_HOOK = 1                   ; CIA 2's timers and MSGFLG given back

.define IS_VERSION "0.21"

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
CIA2_TALO  = $DD04              ; CIA 2's timer A: the cycles
CIA2_TAHI  = $DD05
CIA2_TBLO  = $DD06              ;  timer B: timer A's underflows
CIA2_TBHI  = $DD07
CIA2_ICR   = $DD0D              ; (its NMIs)
CIA2_CRA   = $DD0E
CIA2_CRB   = $DD0F
SPR_DATA   = $27C0              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a paper cell
IRQ_LINE   = 251                ; below the text (PAL and NTSC)

KEY_RETURN = $0D
KEY_STOP  = $03
KEY_DOWN  = $11
KEY_UP    = $91
KEY_HOME  = $13
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CLOSE = $FF                 ; (the close box clicked)

BAR_ROW  = 1                    ; the buttons
MACH_ROW = 2                    ; the machine
DRV_ROW  = 3                    ; the drive
HEAD_ROW = 4                    ; the table's head
T_ROW    = 5                    ; the tests: rows 5-20 (VIS, scrolled)

BUILD_ROW = 22                  ; the build
RES_ROW  = 23                   ; where the results go
STA_ROW  = 24
NAME_COL = 3                    ; a test's name: columns 3-16
TIME_END = 25                   ; the time: right-aligned to column 25
RATE_END = 33                   ; bytes a second: to column 33
NOTE_COL = 35                   ; a note: columns 35-38
DRV_MAX = 38                    ; the drive's text, at most
MSG_TIME = 150                  ; frames a message stays
MSG_LONG = 250                  ;  an error

TB      = $5700                ; the test buffer: 16 KB
TB_END  = $9700
TB_PAGES = 64
COPY_SRC = $0800                ; the CPU copy's source (16 KB, read only)
TEST_N   = $4000 + 2              ; the PRG's bytes: its address too

LF_FILE  = 2                    ; logical files
LF_CMD   = 15
NAME_MAX = 16

; the tests, in the order a run makes them
T_DFULL  = 0
T_DNONE  = 1
T_DONE   = 2
T_OFIRST = 3
T_OLAST  = 4
T_SAVE   = 5
T_LOAD   = 6
T_RPRG   = 7
T_WSEQ   = 8
T_RSEQ   = 9
T_WUSR   = 10
T_RUSR   = 11
T_RSEQT  = 12                   ; READ SEQ timed by CIA 1's TOD (CIA 2 off)
T_RSEQB  = 13                   ;  that, sprites off and the screen blank
T_RSEQX  = 14                   ;  that, and no IRQ at all: BARE
T_WSEQX  = 15                   ; WRITE SEQ the same way, BARE
T_REPL   = 16
T_LFOLD  = 17                   ; BALLS loaded from run64's folder,
T_LIMG   = 18                   ;  and through the disk image beside it
T_OFOLD  = 19                   ;  the same opened, a byte read
T_OIMG   = 20
T_FDIR   = 21                   ; SPEEDTEST.SEQ's first block: the directory
T_FOPEN  = 22                   ;  the same: OPEN, then M-R ($18/$19)
T_PATCH  = 23                   ; 8 bytes patched in place (U1, B-P, U2)
T_REWR   = 24                   ;  the same by rewriting the whole file
T_REUF   = 25
T_REUS   = 26
T_CPU    = 27
T_UWR    = 28                   ; the Ultimate's own file access (ishowspeed_x.inc)
T_UOP    = 29
T_URD    = 30
T_URT    = 31
T_URE    = 32
T_DLD    = 33                   ; the drive past the bus (ishowspeed_d.inc)
T_DLD50  = 34
T_DLDT   = 35
T_DSAV   = 36
T_DOVER  = 37
T_DFOLD  = 38
T_DIMG   = 39
T_DPAT   = 40
T_DDIR   = 41
T_DMISS  = 42
T_DAT    = 43
T_DATK   = 44
T_DREAD  = 45
T_DMID   = 46
T_DWR    = 47
T_NCON   = 48
T_NECHO  = 49
T_NSCR   = 50
T_N256   = 51
T_N512   = 52
T_N880   = 53
T_NTUR   = 54
T_NSEND  = 55
NTESTS   = 56
VIS      = 16                   ; the tests shown at once (rows 5-20)
SB_COL   = 39                   ; the scroll bar (rows 5-20)
SB_TRACK = VIS-2
SB_DELAY = 20                   ; frames before a held arrow repeats
SB_REP   = 3                    ;  then a step every 3 frames
LF_BUF   = 5                    ; the buffer channel ("#"), secondary 5 too
K_1541   = 1                    ; the drive's kinds (dkind; speedknown.inc)
K_1571   = 2
K_1581   = 3
K_SD2IEC = 4
K_UDOS   = 5                    ; (the Ultimate's own IEC drive: to check)
SK_JIFFY = 8                    ; a setup: the kind, + JiffyDOS, + an Ultimate
SK_ULT   = 16
HDR_1541 = $0018                ; a 1541's (1571's) last block header read:
                                ;  its track, sector (VICE, 2026-12-12)

; a result's state (res_st)
RS_NONE  = 0
RS_OK    = 1
RS_ERR   = 2                    ; res_x: the drive's error number
RS_SKIP  = 3                    ; (not allowed to write, write protected)
RS_STOP  = 4
RS_NOREU = 5
RS_BAD   = 6                    ; done, but what was read back differs
RS_NA    = 7                    ; not for this drive (FIND OPEN: no M-R)
RS_NOFILE = 8                   ; the file it reads could not be written

; a test's needs (t_need)
N_WRITE  = 1                    ; it writes
N_PRG    = 2                    ; it needs SPEEDTEST.PRG
N_SEQ    = 4
N_USR    = 8

        .segment "ZEROPAGE"     ; $22-$29
cp:     .res 2                  ; a text
dp:     .res 2                  ; the screen
ep:     .res 2                  ;  and its colour RAM
det_p:  .res 2                  ; (detect.inc)

        .segment "ZPX": zeropage ; $57-$5C
vp:     .res 2                  ; the buffer
wp_:    .res 2                  ; (spare)

        .segment "LOADADDR"
        .word $0801

        .include "ishowspeed.r64.inc"      ; (its resource lines: an app, ISHOWSPEED.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDGKJ #TBEI"

        .segment "CODE"

start:  jsr d_init              ; (ishowspeed_d.inc to $C000)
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
        jsr sys_init            ; (app.inc: the machine kept; app_caps)
        lda FA                  ; the drive we came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta ld_drive
        sta drive
        lda MSGFLG              ; no KERNAL messages (LOAD, SAVE)
        sta old_msg
        lda #0
        jsr SETMSG
        lda #1                  ; the KERNAL's cursor does not blink (its
        sta BLNSW               ;  IRQ runs during the tests)
        lda CIA2_CRA            ; CIA 2's timers: kept, their NMIs off
        sta old_cra
        lda CIA2_CRB
        sta old_crb
        lda #$03
        sta CIA2_ICR
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #0
        sta VIC_SPREN
        lda app_caps            ; the clock: PAL or NTSC
        and #CM_PAL
        beq :+
        ldx #2
:       ldy #2
:       lda clk_pal,x
        sta clock,y
        dex
        dey
        bpl :-
        jsr irq_on
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        jsr draw_screen
        lda #<txt_reading
        ldy #>txt_reading
        jsr prompt
        jsr get_build           ; the disk's name: the build
        jsr uci_detect          ; an Ultimate? (for what is known)
        lda uci_kind
        sta is_ult
        jsr drv_idp             ; (and its partitions)
        jsr set_checks          ; what is not known yet: checked
        jsr draw_screen
        jsr kn_msg2

; the main loop, once a frame: the mouse, the keys
loop:   jsr tick
        bcc :+
        jsr click
        jmp loop
:       jsr msg_tick
        jsr GETIN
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

keys:   .byte KEY_DOWN, KEY_UP, KEY_HOME, ' ', KEY_RETURN, 'R', 'A'
        .byte 'S', 'Q', KEY_STOP, KEY_CBM_Q, KEY_CLOSE
        .byte '8', '9', '0', '1', 'E', 'P', 'I', 'U', 'N', 'D', 'T'
NKEYS = * - keys
key_acts:
        .word k_down-1, k_up-1, k_home-1, k_check-1, k_run-1, k_run-1
        .word k_all-1, k_save-1, k_quit-1, k_quit-1, k_quit-1, k_quit-1
        .word k_d8-1, k_d9-1, k_d10-1, k_d11-1, k_send-1, k_part-1
        .word k_img-1, k_ult-1, k_net-1, k_dir-1, k_test-1

k_down: ldx cur
        inx
        cpx #NTESTS
        bcc set_cur
        rts
k_up:   ldx cur
        beq :+
        dex
        jmp set_cur
:       rts
k_home: ldx #0
set_cur:
        lda cur
        stx cur
        pha
        jsr scroll_to           ; (scrolled: every row again)
        pla
        bcc :+
        jmp draw_tests
:       tax
        jsr draw_test           ; the old row, the new
        ldx cur
        jmp draw_test

k_check:
        ldx cur
        lda chk,x
        eor #1
        sta chk,x
        jmp draw_test

; k_run: the cursor's test alone
k_run:  ldx #NTESTS-1
        lda #0
:       sta rmask,x
        dex
        bpl :-
        ldx cur
        lda #1
        sta rmask,x
        jmp run

; k_all: the checked tests
k_all:  ldx #NTESTS-1
        lda #0
        sta ra_n
:       lda chk,x
        sta rmask,x
        beq :+
        inc ra_n
:       dex
        bpl :--
        lda ra_n
        bne :+
        lda #<txt_nocheck
        ldy #>txt_nocheck
        jmp msg_e
:       jmp run

k_d8:   lda #8
        .byte $2C
k_d9:   lda #9
        .byte $2C
k_d10:  lda #10
        .byte $2C
k_d11:  lda #11
k_dsel: cmp drive               ; (k_test: drive A)
        bne :+
        rts
:       sta nd
        jsr drv_there           ; not there: a message, the drive kept
        bcc :+
        jmp no_drive
:       jsr ask_save            ; the results so far belong to the drive
        bcs :+
        rts
:       lda nd
        sta drive
        jsr clear_res
        jsr draw_bar_drv
        lda #<txt_asking
        ldy #>txt_asking
        jsr prompt
        jsr drv_idp             ; (and its partitions)
        jsr draw_drive
        jsr set_checks
        jsr draw_tests
        jsr status_back
        jmp kn_msg2

; k_save: the results appended to SPEED.RES
k_save: lda res_any
        bne :+
        lda #<txt_nores
        ldy #>txt_nores
        jmp msg_e
:       jmp save_res

        .segment "HICODE"
; k_send: E, SEND: the results (as SPEED.RES has them) into the
; Ultimate's own file system (common/usave.inc: /SD/RUN64/RESULTS/
; SPEED-REL-nnn.RES, REL the release); the status line
; says the file's name, or why not
k_send: lda res_any
        bne :+
        lda #<txt_nores
        ldy #>txt_nores
        jmp msg_e
:       lda #<txt_sending
        ldy #>txt_sending
        jsr prompt
        lda #1                  ; the lines made in the buffer
        sta out_mem
        lda #<TB
        sta vp
        lda #>TB
        sta vp+1
        jsr write_res
        lda #0
        sta out_mem
        lda vp
        sta sb_end
        lda vp+1
        sta sb_end+1
        lda #<nm_send
        ldx #>nm_send
        ldy #nm_send_len
        jsr us_send
        php
        pha
        jsr ln_clr
        pla
        plp
        bcc @sent
        cmp #US_E_NOULT
        bne :+
        lda #<txt_noult
        ldy #>txt_noult
        jmp msg_e
:       pha                     ; "NOT SENT: 82,..."
        lda #<txt_notsent
        ldy #>txt_notsent
        jsr ln_str
        pla
        ora #'0'
        jsr ln_chr
        lda #' '
        jsr ln_chr
        ldx #0
:       cpx uci_sn
        bcs :+
        lda uci_st,x
        jsr ln_chr
        inx
        bne :-
:       ldx #COL_EDIT
        jmp msg_ln
@sent:  lda #<txt_sent          ; "SENT: SPEED-0.58-001.RES" (the
        ldy #>txt_sent          ;  file's name only: with the folder, more
        jsr ln_str              ;  than 40 columns)
        ldx #0
:       cpx us_fnl
        bcs :+
        lda us_fn,x
        jsr ln_chr
        inx
        bne :-
:       ldx #COL_BTN
; msg_ln: the line made (ASCII) as a message in the colour X
msg_ln: stx msg_col
        ldx #0
:       cpx ln_len
        beq :+
        cpx #38
        bcs :+
        lda ln,x
        jsr scr_rev
        sta msg_txt,x
        inx
        bne :-
:       lda #0
        sta msg_txt,x
        lda #MSG_LONG
        sta msg_t
        jmp msg_draw

; us_rewind, us_byte: the results' bytes for us_send, from the buffer
us_rewind:
        lda #<TB
        sta vp
        lda #>TB
        sta vp+1
        rts
us_byte:
        lda vp
        cmp sb_end
        lda vp+1
        sbc sb_end+1
        bcs @r                  ; (the end: carry set)
        ldy #0
        lda (vp),y
        inc vp
        bne :+
        inc vp+1
:       clc
@r:     rts

        .segment "CODE"
; k_quit: asking first when the results are not saved
k_quit: jsr ask_save
        bcs :+
        rts
:       jmp quit

; ask_save: carry set when the results may go (none, saved, or N); carry
; clear: stay
ask_save:
        lda res_dirty
        beq @go
        lda #<txt_saveq
        ldy #>txt_saveq
        jsr ask
        cmp #'N'
        beq @go
        cmp #'Y'
        bne @stay
        jsr save_res
        bcc @go
        clc
        rts
@stay:  jsr status_back
        clc
        rts
@go:    sec
        rts

; ask: the question at A/Y on the status line: A = Y, N or RUN/STOP; a
; click is RUN/STOP; the keys let go before going on
ask:    jsr prompt
        lda #0
        sta NDX
@w:     jsr tick
        bcs @stop
        jsr GETIN
        cmp #'Y'
        beq @a
        cmp #'N'
        beq @a
        cmp #KEY_STOP
        bne @w
@stop:  lda #KEY_STOP
@a:     pha
        jsr keys_up
        pla
        rts

; keys_up: wait until no key is held (at most about a second)
keys_up:
        ldx #0
        ldy #0
@k:     lda #0
        sta CIA1_PRA
        lda CIA1_PRB
        cmp #$FF
        beq @up
        dex
        bne @k
        dey
        bne @k
@up:    lda #$7F
        sta CIA1_PRA
        lda #0
        sta NDX
        rts

clear_res:
        ldx #NTESTS-1
        lda #RS_NONE
:       sta res_st,x
        dex
        bpl :-
        sta res_any
        sta res_dirty
        rts

; ---------------------------------------------------------------------------
; The mouse, once a frame (as CHECKLIST's)

; tick: wait for the next frame; the pointer follows the mouse. Carry set:
; the left button pressed at mc_row, mc_col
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
        bne :+
        jmp sb_held             ; (held on the scroll bar: carry clear)
:       ldx mouse_on
        beq @no
        jsr mouse_cell
        sec
        rts
@no:    clc
        rts

; click: the left button at mc_row, mc_col
click:  lda mc_row
        bne @rows
        lda mc_col              ; the close box
        beq :+
        rts
:       lda #KEY_CLOSE
        jmp do_key
@rows:  cmp #BAR_ROW
        bne :+
        ldx mc_col
        lda bar_key,x           ; a button (0: none)
        beq @r
        jmp do_key
:       cmp #DRV_ROW            ; the drive's row: the next partition
        bne :+
        jmp k_part
:       cmp #T_ROW
        bcc @r
        cmp #T_ROW+VIS
        bcs @r
        ldx mc_col              ; the scroll bar
        cpx #SB_COL
        bne :+
        jmp sb_click
:       sbc #T_ROW-1            ; (carry clear: -1 more)
        adc top                 ; (carry clear) the test shown there
        tax
        lda mc_col
        cmp #3                  ; the box: checked or not
        bcs :+
        stx cur
        jmp k_check
:       jmp set_cur
@r:     rts

; ---------------------------------------------------------------------------
; The IRQ: once a frame, at IRQ_LINE (the screen's); during a run the
; KERNAL's own, from CIA 1's timer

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

; irq_off: the KERNAL's IRQ from CIA 1's timer again
irq_off:
        sei
        lda #0
        sta VIC_IMR
        lda #$0F
        sta VIC_IRR
        lda qu_cinv
        sta CINV
        lda qu_cinv+1
        sta CINV+1
        lda #$81
        sta CIA1_ICR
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

; quit_hook: CIA 2's timers stopped and as they were; the KERNAL's
; messages as they were (sys_back calls it)
quit_hook:
        lda old_cra
        and #$EE                ; (stopped, no force load)
        sta CIA2_CRA
        lda old_crb
        and #$EE
        sta CIA2_CRB
        lda old_msg
        sta MSGFLG
        rts

quit:   jmp sys_quit

        .pushseg                ; the tiny preferences (prefs.inc) past
        .segment "HICODE"       ;  the font: CODE is full (the quit's TV)
        .include "prefs.inc"
        .popseg
APP_QUITFX = $5700              ; the TV off on quitting: 6 pages lent (past HIGH)
        .include "app.inc"

; ---------------------------------------------------------------------------
; The clock: CIA 2's timers A (the CPU's cycles) and B (A's underflows) as
; one 32-bit counter, down from $FFFFFFFF

; t_start: counting from now (A, X, Y kept)
t_start:
        pha
        lda bmode               ; (BARE: CIA 1's TOD, CIA 2 left off)
        beq :+
        pla
        jmp tod_start
:       lda #0
        sta CIA2_CRA
        sta CIA2_CRB
        lda #$FF
        sta CIA2_TALO
        sta CIA2_TAHI
        sta CIA2_TBLO
        sta CIA2_TBHI
        lda #$51                ; B: loaded, counting A's underflows, on
        sta CIA2_CRB
        lda old_cra
        and #$80                ; (the TOD's 50/60 Hz as it was)
        ora #$11                ; A: loaded, counting cycles, on
        sta CIA2_CRA
        pla
        rts

; t_stop: the cycles since t_start in cyc (4 bytes)
t_stop: lda bmode
        beq :+
        jmp tod_stop
:       lda old_cra
        and #$80
        sta CIA2_CRA            ; A stopped: B no longer counts
        lda CIA2_TALO
        eor #$FF
        sta cyc
        lda CIA2_TAHI
        eor #$FF
        sta cyc+1
        lda CIA2_TBLO
        eor #$FF
        sta cyc+2
        lda CIA2_TBHI
        eor #$FF
        sta cyc+3
        lda #0
        sta CIA2_CRB
        rts

; ---------------------------------------------------------------------------
; A run: the tests in rmask, in their order

run:    jsr x_ask               ; the network: which computer?
        bcc :+
        jmp status_back
:       lda #0                  ; does it write?
        sta need
        ldx #NTESTS-1
:       lda rmask,x
        beq :+
        lda need
        ora t_need,x
        sta need
:       dex
        bpl :--
        lda need
        beq @go
        ldx drive               ; may we? (asked once a drive)
        lda perm,x
        bne @go
        lda drive               ; "WRITE SPEEDTEST.* ON DRIVE n? Y/N"
        jsr drv_digits
        jsr scr_rev
        sta wq_d
        txa
        jsr scr_rev
        sta wq_d+1
        lda #<txt_wq
        ldy #>txt_wq
        jsr msg_cp
        ldy #txt_wq_d-txt_wq
        lda wq_d
        sta msg_txt,y
        lda wq_d+1
        sta msg_txt+1,y
        lda #<msg_txt
        ldy #>msg_txt
        jsr ask
        cmp #KEY_STOP
        bne :+
        jmp status_back
:       ldx drive
        ldy #1
        cmp #'Y'
        beq :+
        iny
:       tya
        sta perm,x
@go:    lda #0
        sta wprot
        sta made
        sta stopped
        sta wrote
        sta errlen
        sta have_last
        sta nf_bad
        sta fd_have
        sta fd_fmt
        lda #<txt_running
        ldy #>txt_running
        jsr prompt
        jsr irq_off             ; the KERNAL's IRQ, as in normal use
        lda #0
        jsr SETNAM
        jsr cmd_open            ; the command channel, open for the run
        bcc :+
        jsr irq_on
        lda #<txt_nodrv
        ldy #>txt_nodrv
        jmp msg_drv
:       jsr read_status
        jsr pt_rgo              ; the partition picked (CP n)
        bcc :+
        rts
:       lda need                ; the test files, if any, gone first
        beq @tests
        ldx drive
        lda perm,x
        cmp #1
        bne @tests
        jsr scratch
        bcc :+
        cmp #26                 ; 26: write protected, no writing. Another
        bne :+                  ;  answer (62 from a DOS when nothing
        sta wprot               ;  matched, 0.14) does not stop the writes:
        jsr keep_err            ;  each test meets its own error, if any
        jmp @tests
:       inc wrote
@tests: lda #0
        sta ti
@t:     ldx ti
        lda rmask,x
        beq @next
        jsr row_running
        jsr run_one
        ldx ti
        jsr draw_test
        lda stopped
        bne @end
@next:  inc ti
        lda ti
        cmp #NTESTS
        bcc @t
@end:   lda wrote               ; the test files gone again
        beq :+
        jsr scratch
:       jsr x_end               ; the Ultimate's file, the network
        jsr pt_back             ; the drive's own partition again
        jsr cmd_close
        jsr irq_on
        lda #0
        sta NDX
        lda #1
        sta res_dirty
        sta res_any
        jsr draw_res_row
        lda stopped             ; what happened
        beq :+
        lda #<txt_stopped
        ldy #>txt_stopped
        jmp msg_e
:       lda wprot
        beq :+
        lda #<txt_wprot
        ldy #>txt_wprot
        jmp err_msg
:       lda errlen
        beq :+
        lda #<txt_error
        ldy #>txt_error
        jmp err_msg
:       lda #<txt_done
        ldy #>txt_done
        jmp msg

; row_running: test ti's row lit while it runs, its name on the status line
row_running:
        ldx ti                  ; shown (scrolled to it)
        jsr scroll_to
        bcc :+
        jsr draw_tests
:       ldx ti
        lda #1
        sta running
        jsr draw_test
        lda #0
        sta running
        rts

; run_one: test ti; its result kept
run_one:
        lda #0
        sta t_x
        sta t_x+1
        sta t_n
        sta t_n+1
        sta t_n+2
        sta t_cyc
        sta t_cyc+1
        sta t_cyc+2
        sta t_cyc+3
        lda #RS_OK
        sta t_st
        ldx ti                  ; files to write: allowed?
        lda t_need,x
        beq @do
        ldy drive
        lda perm,y
        cmp #1
        bne @skip
        lda wprot
        bne @skip
@do:    jsr @call               ; (the test, by the table)
        jmp @keep
@call:  lda ti
        asl a
        tax
        lda t_acts+1,x
        pha
        lda t_acts,x
        pha
        rts
@skip:  lda #RS_SKIP
        sta t_st
@keep:  ldx ti
        lda t_st
        sta res_st,x
        lda t_x
        sta res_xl,x
        lda t_x+1
        sta res_xh,x
        txa
        asl a
        asl a
        tay
        ldx #0
:       lda t_cyc,x
        sta res_cyc,y
        iny
        inx
        cpx #4
        bne :-
        lda ti
        sta ti3
        asl a
        adc ti3
        tay
        ldx #0
:       lda t_n,x
        sta res_n,y
        iny
        inx
        cpx #3
        bne :-
        lda STKEY               ; RUN/STOP held: the run ends
        cmp #$7F
        bne @rts
        lda #1
        sta stopped
@rts:   rts

; test_err: the test failed: the drive's answer (stbuf) kept, its number
; the result's
test_err:
        sta t_x
        lda #0
        sta t_x+1
        lda #RS_ERR
        sta t_st
        lda t_x
        cmp #26                 ; write protected: no more writing
        bne :+
        sta wprot
:       cmp #99                 ; no drive: the run ends
        bne keep_err
        lda #1
        sta stopped
; keep_err: the first error's text kept for the end
keep_err:
        lda errlen
        bne @r
        ldx #0
:       cpx stlen
        bcs :+
        lda stbuf,x
        sta errbuf,x
        inx
        bne :-
:       stx errlen
@r:     rts

; take_cyc: the cycles counted are the test's
take_cyc:
        ldx #3
:       lda cyc,x
        sta t_cyc,x
        dex
        bpl :-
        rts

; set_n: the bytes moved: A/Y (low, high); X the top byte
set_n:  sta t_n
        sty t_n+1
        stx t_n+2
        rts

; ---------------------------------------------------------------------------
; The tests

t_dfull:
        lda #<nm_dfull
        ldy #>nm_dfull
        ldx #nm_dfull_len
        jmp dir_test

t_dnone:
        lda #<nm_dnone
        ldy #>nm_dnone
        ldx #nm_dnone_len
        jmp dir_test

; t_done: "$:NAME", the last file's (else SPEEDTEST.PRG)
t_done: jsr need_last
        lda #'$'
        sta cmdbuf
        lda #':'
        sta cmdbuf+1
        ldx #2
        jsr add_last
        lda #<cmdbuf
        ldy #>cmdbuf
        jmp dir_test

; t_olast: the last file in the directory opened, a byte read
t_olast:
        jsr need_last
        lda have_last
        cmp #1
        beq :+
        lda #RS_SKIP            ; (an empty directory)
        sta t_st
        rts
:       lda #'0'
        sta cmdbuf
        lda #':'
        sta cmdbuf+1
        ldx #2
        jsr add_last
        lda #','                ; with its own type (",S": a SEQ file
        sta cmdbuf,x            ;  opened without it as a PRG, with the
        inx                     ;  stock KERNAL's secondary address 0, is
        lda last_ty             ;  64 FILE TYPE MISMATCH)
        sta cmdbuf,x
        inx
        lda #LF_FILE            ; (not 0: 0 is a LOAD, PRG only)
        sta os_sa
        lda #<cmdbuf
        ldy #>cmdbuf
        jmp open_t2

; t_save: SAVE 16 KB as SPEEDTEST.PRG
t_save: lda #0
        jsr fill
        lda #<nm_prg
        ldy #>nm_prg
        ldx #nm_prg_len
        jsr save_buf
        lda #N_PRG
        bcs made_bad
        ora made
        sta made
        rts

; made_bad: the test file A could not be written (nf_bad: not again)
made_bad:
        ora nf_bad
        sta nf_bad
        rts

; t_load: LOAD it whole, then compared with what was saved
t_load: jsr need_prg
        bcs @r
        jsr clear_buf
        lda #<nm_prg
        ldy #>nm_prg
        ldx #nm_prg_len
        jsr load_buf
        bcs @r
        lda #0
        jsr verify
@r:     rts

; t_rprg: read it byte by byte (CHRIN)
t_rprg: jsr need_prg
        bcs :+
        lda #<nm_rprg
        ldy #>nm_rprg
        ldx #nm_rprg_len
        jmp read_test
:       rts

t_wseq: lda #<nm_wseq
        ldy #>nm_wseq
        ldx #nm_wseq_len
        jsr write_test
        lda #N_SEQ
        bcs made_bad
        ora made
        sta made
        rts

t_rseq: lda #N_SEQ
        jsr need_file
        bcs :+
        lda #<nm_rseq
        ldy #>nm_rseq
        ldx #nm_rseq_len
        jmp read_test
:       rts

t_wusr: lda #<nm_wusr
        ldy #>nm_wusr
        ldx #nm_wusr_len
        jsr write_test
        lda #N_USR
        bcs made_bad
        ora made
        sta made
        rts

t_rusr: lda #N_USR
        jsr need_file
        bcs :+
        lda #<nm_rusr
        ldy #>nm_rusr
        ldx #nm_rusr_len
        jmp read_test
:       rts

; t_repl: SAVE "@0:SPEEDTEST.PRG" over it (a new pattern), timed; then
; checked: the drive's answer, the file loaded back and compared, one
; SPEEDTEST.PRG in the directory, the blocks free as before
t_repl: jsr need_prg
        bcc :+
        rts
:       lda #<nm_dprg           ; the blocks free before
        ldy #>nm_dprg
        ldx #nm_dprg_len
        jsr dir_read
        bcc :+
        rts
:       lda ds_free
        sta rp_free
        lda ds_free+1
        sta rp_free+1
        lda #1
        jsr fill
        lda #<nm_repl
        ldy #>nm_repl
        ldx #nm_repl_len
        jsr save_buf
        bcs @r
        ldx #3                  ; (the next steps use the clock too)
:       lda t_cyc,x
        sta rp_cyc,x
        dex
        bpl :-
        jsr clear_buf
        lda #<nm_prg
        ldy #>nm_prg
        ldx #nm_prg_len
        jsr load_buf
        bcs @r
        lda #1
        jsr verify
        lda #<nm_dprg           ; one file, the same blocks free
        ldy #>nm_dprg
        ldx #nm_dprg_len
        jsr dir_read
        bcs @r
        lda ds_lines
        cmp #3
        bne @bad
        lda ds_lines+1
        bne @bad
        lda ds_free
        cmp rp_free
        bne @bad
        lda ds_free+1
        cmp rp_free+1
        beq :+
@bad:   lda #RS_BAD
        sta t_st
:       ldx #3
:       lda rp_cyc,x
        sta t_cyc,x
        dex
        bpl :-
        lda #<TEST_N
        ldy #>TEST_N
        ldx #0
        jsr set_n
        lda #0
        sta t_x
        sta t_x+1
@r:     rts

; t_reuf, t_reus: 64 KB from the REU, to it: four times 16 KB with the
; buffer, the REU's bank 0. Stashing puts back what was fetched just
; before, so what the REU holds (xdos64's) stays.
t_reuf: lda #$91                ; REU -> C64, now
        .byte $2C
t_reus: lda #$90                ; C64 -> REU
        sta reu_cmd
        lda app_caps
        and #CM_REU
        bne :+
        lda #RS_NOREU
        sta t_st
        rts
:       lda #0
        sta reu_i
@chunk: lda reu_cmd
        cmp #$90
        bne :+
        lda #$91                ; (stash: fetched first)
        jsr reu_go
:       jsr t_start
        lda reu_cmd
        jsr reu_go
        jsr t_stop
        clc                     ; added up
        ldx #0
        ldy #4
:       lda t_cyc,x
        adc cyc,x
        sta t_cyc,x
        inx
        dey
        bne :-
        inc reu_i
        lda reu_i
        cmp #4
        bcc @chunk
        lda #0
        tay
        ldx #1
        jmp set_n               ; 65536

; reu_go: the REU command A, 16 KB between the buffer and the REU's bank 0
; at reu_i x 16 KB
reu_go: ldx #<TB
        stx REU_C64
        ldx #>TB
        stx REU_C64+1
        ldx #0
        stx REU_ADDR
        stx REU_BANK
        stx REU_LEN
        stx REU_ACR
        ldx reu_i
        ldy reu_page,x
        sty REU_ADDR+1
        ldx #$40
        stx REU_LEN+1
        sta REU_CMD             ; (runs now)
        rts

; t_cpu: 16 KB copied by a simple loop (lda abs,x / sta abs,x / inx /
; bne), interrupts on
t_cpu:  lda #>COPY_SRC
        sta @src+2
        lda #>TB
        sta @dst+2
        ldy #TB_PAGES
        ldx #0
        jsr t_start
@src:   lda COPY_SRC,x
@dst:   sta TB,x
        inx
        bne @src
        inc @src+2
        inc @dst+2
        dey
        bne @src
        jsr t_stop
        jsr take_cyc
        lda #0
        tay
        ldx #0
        lda #<$4000
        ldy #>$4000
        jmp set_n

; ---------------------------------------------------------------------------
; What the tests share

; need_last: the first and the last file's names known (a directory
; read, not timed, each line looked at as it comes: kl_line); have_last:
; 1 known, 2 none; have_first the same
need_last:
        lda have_last
        bne @r
        lda #2
        sta have_last
        sta have_first
        lda #1
        sta ds_keep
        lda #<nm_dfull
        ldy #>nm_dfull
        ldx #nm_dfull_len
        jsr dir_read
        lda #0
        sta ds_keep
@r:     rts

        .pushseg                ; (CODE is full: the icon, 0.86)
        .segment "HICODE"
; add_last: the last name (else SPEEDTEST.PRG) into cmdbuf from X; X the
; length
add_last:
        lda have_last
        cmp #1
        bne @prg
        ldy #0
:       cpy last_len
        beq @r
        lda last_nm,y
        sta cmdbuf,x
        inx
        iny
        bne :-
@prg:   ldy #0
:       lda nm_prg+2,y
        sta cmdbuf,x
        inx
        iny
        cpy #nm_prg_len-2
        bne :-
@r:     rts

; kl_line: (dir_read, ds_keep) the line just read, slot A: when it is a
; file to open (PRG, SEQ, USR; not the header, a DEL separator, a REL
; file, a folder), the last one so far, and the first if none was yet
; (0.14: any line, not only the last two: an sd2iec's or the Ultimate's
; folder may end with folders)
kl_line:
        jsr kl_try
        bcs @r
        ldx #NAME_MAX
:       lda kl_nm,x             ; (and kl_len, kl_ty after it)
        sta last_nm,x
        dex
        bpl :-
        lda kl_ty
        sta last_ty
        lda #1
        sta have_last
        cmp have_first
        beq @r
        sta have_first
        ldx #NAME_MAX+2
:       lda kl_nm,x
        sta first_nm,x
        dex
        bpl :-
@r:     rts
        .popseg

; kl_try: slot A's line: its name (between the quotes) into kl_nm, kl_len,
; its type kl_ty; carry clear: a file to open (PRG, SEQ, USR)
kl_try: tax
        lda ds_tlen,x
        sta kl_e
        lda slot_base,x
        tay                     ; Y: in ds_txt
        clc
        adc kl_e
        sta kl_e
:       cpy kl_e                ; the first quote
        bcs @no
        lda ds_txt,y
        iny
        cmp #'"'
        bne :-
        ldx #0
:       cpy kl_e
        bcs @no
        lda ds_txt,y
        iny
        cmp #'"'
        beq @q
        cpx #NAME_MAX
        bcs :-
        sta kl_nm,x
        inx
        bne :-
@q:     stx kl_len
        txa
        beq @no
:       cpy kl_e                ; the type: past the spaces (and a "*":
        bcs @no                 ;  not closed)
        lda ds_txt,y
        iny
        cmp #' '
        beq :-
        cmp #'*'
        beq :-
        cmp #'P'
        beq @ok
        cmp #'S'
        beq @ok
        cmp #'U'
        bne @no
@ok:    sta kl_ty
        clc
        rts
@no:    sec
        rts

; need_prg, need_file: the test file (A: N_PRG, N_SEQ, N_USR) there,
; written now (not timed) if this run has not; carry set: it could not be
need_prg:
        lda #N_PRG
need_file:
        sta nf_f
        and made
        bne @ok
        lda nf_f                ; failed before in this run: not again
        and nf_bad
        bne @nof
        lda nf_f
        cmp #N_PRG
        bne :+
        jsr t_save
        jmp @chk
:       cmp #N_SEQ
        bne :+
        jsr t_wseq
        jmp @chk
:       jsr t_wusr
@chk:   lda t_st
        cmp #RS_OK
        beq :+
        cmp #RS_ERR             ; an error: "NO FILE" (the writing's error
        bne @no                 ;  number kept); STOP, SKIP as they are
        lda nf_f
        ora nf_bad
        sta nf_bad
@nof:   lda #RS_NOFILE
        sta t_st
        bne @no
:       lda #0                  ; (the writing's figures are not the test's)
        ldx #3
:       sta t_cyc,x
        dex
        bpl :-
@ok:    clc
        rts
@no:    sec
        rts

; fill: the buffer with the pattern A (0 or 1): byte i of page p is
; i + p * 13 + A * 101
fill:   jsr pat_start
@p:     ldy #0
:       tya
        clc
        adc pat
        sta (vp),y
        iny
        bne :-
        jsr pat_next
        bne @p
        rts

; verify: the buffer against pattern A: RS_BAD when it differs
verify: jsr pat_start
@p:     ldy #0
:       tya
        clc
        adc pat
        cmp (vp),y
        bne @bad
        iny
        bne :-
        jsr pat_next
        bne @p
        rts
@bad:   lda #RS_BAD
        sta t_st
        rts

pat_start:
        tax
        lda pat_seed,x
        sta pat
        lda #<TB
        sta vp
        lda #>TB
        sta vp+1
        rts
; pat_next: the next page; Z set after the last
pat_next:
        lda pat
        clc
        adc #13
        sta pat
        inc vp+1
        lda vp+1
        cmp #>TB_END
        rts

clear_buf:
        lda #<TB
        sta vp
        lda #>TB
        sta vp+1
        ldx #TB_PAGES
        lda #0
        tay
:       sta (vp),y
        iny
        bne :-
        inc vp+1
        dex
        bne :-
        rts

; scratch: "S0:SPEEDTEST.*"; carry set: the drive said no (26: write
; protected)
scratch:
        lda #<nm_scratch
        ldy #>nm_scratch
        ldx #nm_scratch_len
; send_cmd: the command at A/Y (X long) on the command channel, its answer
; read; carry set: an error
send_cmd:
        jsr send_only
        bcc :+
        jmp nodev
:       jmp read_status
; send_only: the command at A/Y (X long) sent, not its answer read; carry
; set: no drive (the channel not closed)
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

; save_buf: SAVE the buffer under the name A/Y (X long), timed; carry set:
; an error (the result's)
save_buf:
        jsr set_nam
        lda #1
        ldx drive
        ldy #0
        jsr SETLFS
        lda #<TB
        sta cp
        lda #>TB
        sta cp+1
        jsr t_start
        lda #cp
        ldx #<TB_END
        ldy #>TB_END
        jsr SAVE
        php
        jsr t_stop
        plp
        jsr take_cyc
        jsr read_status
        bcs @err
        lda #<TEST_N
        ldy #>TEST_N
        ldx #0
        jsr set_n
        clc
        rts
@err:   jsr test_err
        sec
        rts

; load_buf: LOAD the file A/Y (X long) to the buffer, timed; carry set: an
; error
load_buf:
        jsr set_nam
        lda #1
        ldx drive
        ldy #0                  ; (secondary 0: to the address given)
        jsr SETLFS
        jsr t_start
        lda #0
        ldx #<TB
        ldy #>TB
        jsr LOAD
        stx ld_end              ; (t_lfold: how much)
        sty ld_end+1
        php
        jsr t_stop
        plp
        jsr take_cyc
        jsr read_status         ; (also after a failed load)
        bcs @err
        lda #<TEST_N
        ldy #>TEST_N
        ldx #0
        jsr set_n
        clc
        rts
@err:   jsr test_err
        sec
        rts

; set_nam: SETNAM for the name at A/Y, X long
set_nam:
        sta sn_t
        txa
        ldx sn_t
        jmp SETNAM

; open_r: the file A/Y (X long) opened on LF_FILE with secondary address
; os_sa, as the input; carry set: the KERNAL said no
open_r: jsr set_nam
        lda #LF_FILE
        ldx drive
        ldy os_sa
        jsr SETLFS
        jsr OPEN
        bcs :+
        ldx #LF_FILE
        jsr CHKIN
:       rts

; close_f: the file closed
close_f:
        jsr CLRCHN
        lda #LF_FILE
        jmp CLOSE

; read_test: the file A/Y (X long) read byte by byte to its end, timed
; from OPEN to CLOSE; the bytes counted
read_test:
        pha
        lda #LF_FILE
        sta os_sa
        pla
        jsr t_start
        jsr open_r
        bcs @kerr
        lda #0
        sta t_n
        sta t_n+1
        sta t_n+2
@b:     jsr CHRIN
        inc t_n
        bne :+
        inc t_n+1
        bne :+
        inc t_n+2
:       lda STATUS
        bne @st
        lda t_n                 ; RUN/STOP, every 256 bytes
        bne @b
        lda STKEY
        cmp #$7F
        bne @b
        jsr close_f
        lda #1
        sta stopped
        lda #RS_STOP
        sta t_st
        rts
@st:    sta rt_st
        jsr close_f
        jsr t_stop
        jsr take_cyc
        jsr read_status
        bcs @err
        lda rt_st               ; anything but the end: an error
        and #$BF
        beq @r
        lda #RS_ERR
        sta t_st
@r:     rts
@kerr:  jsr close_f
        jsr t_stop
        jsr read_status
@err:   jmp test_err

; write_test: 16 KB written byte by byte (CHROUT) as the file A/Y (X
; long), timed from OPEN to CLOSE; carry set: an error
write_test:
        sta wt_a
        sty wt_y
        stx wt_x
        lda #0
        jsr fill
        lda wt_a
        ldy wt_y
        ldx wt_x
        jsr t_start
        jsr write_tb
        bcs @bad
        jsr t_stop
        jsr take_cyc
        jsr read_status
        bcs @err
        lda #<$4000
        ldy #>$4000
        ldx #0
        jsr set_n
        clc
        rts
@bad:   lda stopped
        bne @stop
        jsr t_stop              ; (the KERNAL said no)
        jsr read_status
@err:   jsr test_err
@stop:  sec
        rts

; write_tb: the buffer (16 KB) written byte by byte (CHROUT) as the file
; A/Y (X long), OPEN to CLOSE; carry set: the KERNAL said no, or RUN/STOP
; (stopped 1, t_st RS_STOP)
write_tb:
        jsr set_nam
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @kerr
        ldx #LF_FILE
        jsr CHKOUT
        bcs @kerr
        lda #<TB
        sta vp
        lda #>TB
        sta vp+1
        ldx #TB_PAGES
        ldy #0
@b:     lda (vp),y
        sty wt_y
        jsr CHROUT
        ldy wt_y
        iny
        bne @b
        inc vp+1
        lda STKEY               ; RUN/STOP, every page
        cmp #$7F
        beq @stop
        dex
        bne @b
        jsr close_f
        clc
        rts
@stop:  lda #1
        sta stopped
        lda #RS_STOP
        sta t_st
@kerr:  jsr close_f
        sec
        rts


; open_test: the file A/Y (X long) opened (secondary 0: any type) and its
; first byte read, timed; then closed
open_test:
        pha
        lda #0
        sta os_sa
        pla
open_t2:                        ; (os_sa set)
        jsr t_start
        jsr open_r
        bcs @kerr
        jsr CHRIN
        lda STATUS
        sta rt_st
        jsr CLRCHN
        jsr t_stop
        jsr take_cyc
        lda #LF_FILE
        jsr CLOSE
        jsr read_status
        bcs @err
        lda rt_st
        and #$BF
        beq @r
        lda #RS_ERR
        sta t_st
@r:     rts
@kerr:  jsr close_f
        jsr t_stop
        jsr read_status
@err:   jmp test_err

; dir_test: the directory A/Y (X long: "$", "$:PATTERN") read, timed; its
; bytes, its entries (t_x); carry set: an error
dir_test:
        jsr dir_read
        bcs @r
        jsr take_cyc
        lda ds_bytes
        ldy ds_bytes+1
        ldx ds_bytes+2
        jsr set_n
        lda ds_lines            ; the entries: the lines but the header
        sec                     ;  and BLOCKS FREE
        sbc #2
        sta t_x
        lda ds_lines+1
        sbc #0
        sta t_x+1
        bcs :+
        lda #0
        sta t_x
        sta t_x+1
:       clc
@r:     rts

; dir_read: the directory A/Y (X long) as a file on secondary address 0
; (the drive sends it as a BASIC listing), read byte by byte and taken
; apart as it comes: its lines (ds_lines), bytes (ds_bytes), the header
; (hdr_txt), the blocks free (ds_free: the last line's number) and the
; last three lines' texts (ds_txt, three slots in turn); timed into cyc;
; carry set: an error (the result's)
dir_read:
        pha
        lda #0
        sta os_sa
        sta ds_state
        sta ds_lines
        sta ds_lines+1
        sta ds_bytes
        sta ds_bytes+1
        sta ds_bytes+2
        sta ds_slot
        sta ds_free
        sta ds_free+1
        pla
        jsr t_start
        jsr open_r
        bcc @b
        jmp @kerr
@b:     jsr CHRIN
        ldx STATUS
        stx rt_st
        inc ds_bytes
        bne :+
        inc ds_bytes+1
        bne :+
        inc ds_bytes+2
:       jmp @disp
@i:     jmp @inc
@nx:    jmp @next
@disp:  ldx ds_state
        beq @i                  ; 0, 1: the load address
        dex
        beq @i
        dex
        bne :+
        sta ds_link             ; 2: the link
        beq @i
:       dex
        bne :+
        ora ds_link             ; 3: 0 0, the end
        bne @i
        lda #7
        sta ds_state
        bne @nx
:       dex
        bne :+
        ldx ds_slot             ; 4, 5: the line's number
        sta ds_nlo,x
        jmp @inc
:       dex
        bne :+
        ldx ds_slot
        sta ds_nhi,x
        lda #0
        sta ds_tlen,x
        beq @i
:       dex
        bne @nx                 ; (7: the rest ignored)
        tay                     ; 6: the text, to its 0
        beq @eol
        ldx ds_slot
        lda ds_tlen,x
        cmp #40
        bcs @next
        inc ds_tlen,x
        adc slot_base,x
        tax
        tya
        sta ds_txt,x
        jmp @next
@eol:   lda ds_lines            ; the header: the first line
        ora ds_lines+1
        bne :+
        jsr keep_hdr
        jmp :++
:       lda ds_keep             ; (need_last: the first and last files)
        beq :+
        lda ds_slot
        jsr ds_line             ; (kl_line, or a partition: pt_line)
:       inc ds_lines
        bne :+
        inc ds_lines+1
:       ldx ds_slot
        lda ds_nlo,x
        sta ds_free
        lda ds_nhi,x
        sta ds_free+1
        lda slot_nx,x
        sta ds_slot
        lda #2
        sta ds_state
        lda STKEY               ; RUN/STOP, every line
        cmp #$7F
        bne @next
        lda #1
        sta stopped
        lda #$40
        sta rt_st
        bne @next
@inc:   inc ds_state
@next:  lda rt_st
        bne :+
        jmp @b
:       jsr close_f
        jsr t_stop
        jsr read_status
        bcs @err
        lda rt_st
        and #$BF
        bne @serr
        clc
        rts
@serr:  lda #RS_ERR
        sta t_st
        sec
        rts
@kerr:  jsr close_f
        jsr t_stop
        jsr read_status
@err:   jsr test_err
        sec
        rts

; keep_hdr: the first line's text (the disk's name and id) kept
keep_hdr:
        ldx ds_slot
        lda ds_tlen,x
        sta hdr_len
        lda slot_base,x
        tax
        ldy #0
:       cpy hdr_len
        beq :+
        lda ds_txt,x
        sta hdr_txt,y
        inx
        iny
        bne :-
:       rts

; get_build: the name of the disk the program was loaded from (the build:
; run64 and the time it was made) into bname, blen
get_build:
        lda #0
        sta blen
        lda drive
        pha
        lda ld_drive
        sta drive
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcs @r
        jsr read_status
        lda #<nm_dnone
        ldy #>nm_dnone
        ldx #nm_dnone_len
        jsr dir_read
        php
        jsr cmd_close
        plp
        bcs @r
        ldy #0                  ; between the quotes
:       cpy hdr_len
        bcs @r
        lda hdr_txt,y
        iny
        cmp #'"'
        bne :-
        ldx #0
:       cpy hdr_len
        bcs @trim
        lda hdr_txt,y
        iny
        cmp #'"'
        beq @trim
        sta bname,x
        inx
        cpx #NAME_MAX
        bcc :-
@trim:  dex                     ; no spaces at the end
        bmi :+
        lda bname,x
        cmp #' '
        beq @trim
:       inx
        stx blen
@r:     pla
        sta drive
        rts

        .segment "HICODE"
; drive_id: what the drive says it is, into drv_txt, drv_len, in this
; order: the command channel's first answer when it is the power-on
; message (73); CBM DOS's or JiffyDOS's name read with M-R where CBM DOS
; keeps it ($E5B7 in a 1541 or 1571, $A6DB in a 1581); the answer to UI
; (a soft reset) when it is a 73; a printable text at those places (6
; characters or more); else the answer to UI as it came ("30,SYNTAX
; ERROR,00,00"), for the results to tell us. No drive code
drive_id:
        lda #0
        sta drv_len
        lda #1
        sta mr_ok
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcc :+
        jmp @none
:       jsr read_status
        cmp #73
        beq @t73
        ldx #0                  ; M-R in a 1541, 1571
        jsr mr_name
        bcs @take
        ldx #mr_1581-mr_1541    ; in a 1581
        jsr mr_name
        bcs @take
        lda #<txt_ui            ; UI, its answer after half a second
        ldy #>txt_ui
        ldx #2
        jsr send_ui
        cmp #73
        beq @t73
        lda #0                  ; a printable text at either place
        sta mr_ok
        ldx #0
        jsr mr_name
        bcs @take
        ldx #mr_1581-mr_1541
        jsr mr_name
        bcs @take
        ldx #0                  ; the answer as it came
:       cpx stlen
        bcs :+
        lda stbuf,x
        sta drv_txt,x
        inx
        cpx #DRV_MAX
        bcc :-
:       stx drv_len
        jmp @close
@t73:   ldy #0                  ; "73,TEXT,00,00": the text
:       iny
        cpy stlen
        bcs @close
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
        jmp @close
@take:  ldx mr_n                ; drv_txt made by mr_name
        stx drv_len
@close: jmp cmd_close
@none:  ldx #txt_nodrive_len
        stx drv_len
:       lda txt_nodrive-1,x
        sta drv_txt-1,x
        dex
        bne :-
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
        cmp txt_jiffy+2,y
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

        .segment "CODE"

; drv_digits: the drive number A (8-30) as two characters: A the first
; (a space below 10), X the second
drv_digits:
        ldx #' '
        cmp #10
        bcc :+
        ldx #'1'
        sbc #10
        cmp #10
        bcc :+
        ldx #'2'
        sbc #10
        cmp #10
        bcc :+
        ldx #'3'
        sbc #10
:       ora #'0'
        pha
        txa
        tay
        pla
        tax                     ; X: the units
        tya                     ; A: the tens (or a space)
        rts

        .segment "HICODE"       ; (past the font: ishowspeed.cfg)
; ---------------------------------------------------------------------------
; Numbers: 64 bits by 32, for the time and the speed

; calc_ms: test X's time in milliseconds (cycles x 1000 / the clock) in
; d_n
calc_ms:
        jsr cyc_of
        lda #<1000
        sta m_b
        lda #>1000
        sta m_b+1
        lda #0
        sta m_b+2
        jsr mul
        ldx #2
:       lda clock,x
        sta d_d,x
        dex
        bpl :-
        lda #0
        sta d_d+3
        jmp div

; calc_rate: test X's bytes a second (bytes x the clock / cycles) in d_n;
; carry set: none (no cycles)
calc_rate:
        stx cr_x
        jsr cyc_of              ; m_a: the cycles, the divisor
        ldx #3
:       lda m_a,x
        sta d_d,x
        dex
        bpl :-
        lda m_a
        ora m_a+1
        ora m_a+2
        ora m_a+3
        bne :+
        sec                     ; (none)
        rts
:       lda cr_x                ; m_a: the bytes
        sta ti3
        asl a
        adc ti3
        tax
        lda res_n,x
        sta m_a
        lda res_n+1,x
        sta m_a+1
        lda res_n+2,x
        sta m_a+2
        lda #0
        sta m_a+3
        ldx #2
:       lda clock,x
        sta m_b,x
        dex
        bpl :-
        jsr mul
        jsr div
        clc
        rts

; cyc_of: test X's cycles in m_a
cyc_of: txa
        asl a
        asl a
        tay
        ldx #0
:       lda res_cyc,y
        sta m_a,x
        iny
        inx
        cpx #4
        bne :-
        rts

; mul: d_n (8 bytes) = m_a (4) x m_b (3)
mul:    ldx #7
        lda #0
:       sta d_n,x
        sta ma8,x
        dex
        bpl :-
        ldx #3
:       lda m_a,x
        sta ma8,x
        dex
        bpl :-
        ldy #24
@l:     lsr m_b+2
        ror m_b+1
        ror m_b
        bcc @n
        clc
        ldx #0
:       lda d_n,x
        adc ma8,x
        sta d_n,x
        inx
        txa
        eor #8
        bne :-
@n:     asl ma8
        ldx #1
:       rol ma8,x
        inx
        txa
        eor #8
        bne :-
        dey
        bne @l
        rts

; div: d_n (8 bytes) / d_d (4): the quotient in d_n, the remainder in d_r
div:    lda #0
        ldx #4
:       sta d_r,x
        dex
        bpl :-
        ldy #64
@l:     asl d_n
        ldx #1
:       rol d_n,x
        inx
        txa
        eor #8
        bne :-
        ldx #0
:       rol d_r,x
        inx
        txa
        eor #5
        bne :-
        sec                     ; the remainder - the divisor
        ldx #0
:       lda d_r,x
        sbc d_d,x
        sta dv_t,x
        inx
        txa
        eor #4
        bne :-
        lda d_r+4
        sbc #0
        sta dv_t+4
        bcc @n
        ldx #4
:       lda dv_t,x
        sta d_r,x
        dex
        bpl :-
        inc d_n
@n:     dey
        bne @l
        rts

; dec_out: d_n in decimal (ASCII) into nb, nlen; d_n is used up
dec_out:
        lda #0
        sta nlen
@d:     lda #0                  ; d_n / 10, the remainder in A (0.14:
        ldx #7                  ;  in place, a byte at a time, some ten
@by:    ldy #8                  ;  times faster than div)
@bit:   asl d_n,x
        rol a
        cmp #10
        bcc :+
        sbc #10
        inc d_n,x
:       dey
        bne @bit
        dex
        bpl @by
        ora #'0'
        ldx nlen
        sta dg,x
        inc nlen
        ldx #7
        lda #0
:       ora d_n,x
        dex
        bpl :-
        tax
        bne @d
        ldx nlen                ; the digits the right way round
        ldy #0
:       lda dg-1,x
        sta nb,y
        iny
        dex
        bne :-
        rts

; fmt_time: test X's time as seconds with three decimals ("12.345") in
; nb, nlen
fmt_time:
        jsr calc_ms
        jsr dec_out
:       lda nlen                ; at least 4 digits: "0.123"
        cmp #4
        bcs :+
        ldx nlen
        jsr nb_shift
        lda #'0'
        sta nb
        jmp :-
:       ldx nlen                ; the point before the last three
        lda nb-1,x
        sta nb,x
        lda nb-2,x
        sta nb-1,x
        lda nb-3,x
        sta nb-2,x
        lda #'.'
        sta nb-3,x
        inc nlen
        rts
; nb_shift: nb moved one on (X: its length)
nb_shift:
        lda nb-1,x
        sta nb,x
        dex
        bne nb_shift
        inc nlen
        rts

; fmt_rate: test X's bytes a second in nb, nlen; carry set: none
fmt_rate:
        jsr calc_rate
        bcs :+
        jsr dec_out
        clc
:       rts

; fmt_u16: A/Y (low, high) in decimal in nb, nlen
fmt_u16:
        sta d_n
        sty d_n+1
        ldx #6
        lda #0
:       sta d_n+2,x
        dex
        bpl :-
        jmp dec_out

; ---------------------------------------------------------------------------
; The results to SPEED.RES (SEQ), appended: PETSCII text lines (letters
; as the lower and upper case set shows them in capitals)

; save_res: carry clear: saved; else the drive's answer shown
save_res:
        lda #<txt_saving
        ldy #>txt_saving
        jsr prompt
        lda drive
        sta sr_drv
        lda ld_drive
        sta drive
        lda #0
        jsr SETNAM
        jsr cmd_open
        bcc :+
        jmp @nodrv
:       jsr read_status
        lda #<nm_resa           ; appended; not there (62): written new
        ldy #>nm_resa
        ldx #nm_resa_len
        jsr open_w
        bcc @write
        cmp #62
        bne @bad
        lda #<nm_resw
        ldy #>nm_resw
        ldx #nm_resw_len
        jsr open_w
        bcs @bad
@write: lda sr_drv
        sta drive
        jsr write_res
        jsr close_f
        jsr read_status
        bcs @err
        jsr cmd_close
        lda #0
        sta res_dirty
        jsr draw_res_row
        lda #<txt_saved
        ldy #>txt_saved
        jsr msg
        clc
        rts
@err:   jsr close_f
@bad:   jsr cmd_close
@nodrv: lda sr_drv
        sta drive
        lda #<txt_notsaved
        ldy #>txt_notsaved
        jsr msg_drv
        sec
        rts

; open_w: the file A/Y (X long) opened for writing, as the output; carry
; set: an error, A its number
open_w: jsr set_nam
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs :+
        jsr read_status
        bcs :++
        ldx #LF_FILE
        jsr CHKOUT
        bcs :+
        lda #0
        rts
:       jsr read_status
:       pha                     ; (closed again: carry set, A the number)
        jsr close_f
        pla
        sec
        rts

; write_res: the run's lines to the output
write_res:
        jsr ln_clr              ; ISHOWSPEED V0.01  BUILD <the disk's name>
        lda #<txt_hdr
        ldy #>txt_hdr
        jsr ln_str
        ldx #0
:       cpx blen
        beq :+
        lda bname,x
        jsr ln_chr
        inx
        bne :-
:       jsr ln_out
        jsr ln_clr              ; MACHINE PAL  JIFFYDOS NO  REU YES
        lda #<txt_mach
        ldy #>txt_mach
        jsr ln_str
        jsr mach_line
        jsr ln_out
        jsr ln_clr              ; DRIVE 9  CBM DOS V2.6 1541
        jsr drv_head            ; (and the partition: ishowspeed_pt.inc)
        jsr ln_out
        lda #0
        sta wr_i
@t:     ldx wr_i
        lda res_st,x
        beq @n
        jsr test_line
        jsr ln_out
        jsr d_line
@n:     inc wr_i
        lda wr_i
        cmp #NTESTS
        bcc @t
        jsr ln_clr
        lda #<txt_end
        ldy #>txt_end
        jsr ln_str
        jmp ln_out

; test_line: test wr_i's result as a line:
;   NAME  16386 B  41.234 S  397 B/S  40625342 CYC  [12 FILES | OK | BAD]
;   NAME  ERROR 62 | SKIPPED | STOPPED | NO REU
test_line:
        jsr ln_clr
        ldx wr_i
        jsr name_of
        ldy #0
:       lda (cp),y
        beq :+
        jsr ln_chr
        iny
        bne :-
:       lda #' '                ; to column 16
        jsr ln_chr
        lda ln_len
        cmp #16
        bcc :-
        ldx wr_i
        lda res_st,x
        cmp #RS_OK
        beq @fig
        cmp #RS_BAD
        beq @fig
        cmp #RS_ERR
        bne :+
        lda #<txt_lerr
        ldy #>txt_lerr
        jsr ln_str
        ldx wr_i
        lda res_xl,x
        ldy #0
        jsr fmt_u16
        jsr ln_nb
        ldx wr_i                ; the network: the Ultimate's words too
        cpx #T_NCON
        bcc @lr
        lda #' '
        jsr ln_chr
        jsr ln_chr
        lda #<n_txt
        ldy #>n_txt
        jmp ln_str
@lr:    rts
:       tax
        lda st_lo,x
        ldy st_hi,x
        jmp ln_str
@fig:   ldx wr_i                ; the bytes (when there are)
        jsr n_of
        bcs :+
        jsr ln_nb
        lda #<txt_lb
        ldy #>txt_lb
        jsr ln_str
:       ldx wr_i                ; the time
        jsr fmt_time
        jsr ln_nb
        lda #<txt_ls
        ldy #>txt_ls
        jsr ln_str
        ldx wr_i                ; bytes a second
        jsr n_of
        bcs :+
        ldx wr_i
        jsr fmt_rate
        bcs :+
        jsr ln_nb
        lda #<txt_lbs
        ldy #>txt_lbs
        jsr ln_str
:       ldx wr_i                ; the cycles
        jsr cyc_of
        ldx #3
:       lda m_a,x
        sta d_n,x
        lda #0
        sta d_n+4,x
        dex
        bpl :-
        jsr dec_out
        jsr ln_nb
        lda #<txt_lcyc
        ldy #>txt_lcyc
        jsr ln_str
        ldx wr_i                ; the note
        cpx #T_FDIR             ; (FIND, PATCH, REWRITE: their own)
        bcc :+
        cpx #T_REUF
        bcs :+
        jmp ln_new
:       lda res_st,x
        cmp #RS_BAD
        bne :++
        lda #<txt_lbad
        ldy #>txt_lbad
        cpx #T_REPL
        bne :+
        lda #<txt_lrbad
        ldy #>txt_lrbad
:       jmp ln_str
:       cpx #T_REPL
        bne :+
        lda #<txt_lok
        ldy #>txt_lok
        jmp ln_str
:       cpx #T_OFIRST
        bcc :+
        jmp ln_ofn
:       lda res_xl,x            ; a directory's files
        ldy res_xh,x
        jsr fmt_u16
        lda #' '
        jsr ln_chr
        jsr ln_chr
        jsr ln_nb
        lda #<txt_lfiles
        ldy #>txt_lfiles
        jmp ln_str

; n_of: test X's bytes into d_n as a number; carry set: none (0)
n_of:   stx ti3
        txa
        asl a
        adc ti3
        tax
        lda res_n,x
        sta d_n
        ora res_n+1,x
        ora res_n+2,x
        bne :+
        sec
        rts
:       lda res_n+1,x
        sta d_n+1
        lda res_n+2,x
        sta d_n+2
        ldx #4
        lda #0
:       sta d_n+3,x
        dex
        bpl :-
        jsr dec_out
        clc
        rts

; mach_line: "PAL  JIFFYDOS NO  REU YES" (and "  C128") into the line
mach_line:
        lda #<txt_pal
        ldy #>txt_pal
        lda app_caps
        and #CM_PAL
        bne :+
        lda #<txt_ntsc
        ldy #>txt_ntsc
        jmp :++
:       lda #<txt_pal
        ldy #>txt_pal
:       jsr ln_str
        lda #<txt_jiffy
        ldy #>txt_jiffy
        jsr ln_str
        lda app_caps
        and #CM_JIFFY
        jsr @yn
        lda #<txt_reu
        ldy #>txt_reu
        jsr ln_str
        lda app_caps
        and #CM_REU
        jsr @yn
        lda app_caps
        and #CM_C128
        beq :+
        lda #<txt_c128
        ldy #>txt_c128
        jmp ln_str
:       rts
@yn:    beq :+
        lda #<txt_yes
        ldy #>txt_yes
        jmp ln_str
:       lda #<txt_no
        ldy #>txt_no
        jmp ln_str

; the line being made (ASCII): ln, ln_len
ln_clr: lda #0
        sta ln_len
        rts
ln_chr: sty lc_y
        ldy ln_len
        cpy #79
        bcs :+
        sta ln,y
        inc ln_len
:       ldy lc_y
        rts
; ln_str: the text at A/Y (ASCII, 0 at the end)
ln_str: sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr ln_chr
        iny
        bne :-
:       rts
; ln_nb: the number in nb
ln_nb:  ldx #0
:       cpx nlen
        beq :+
        lda nb,x
        jsr ln_chr
        inx
        bne :-
:       rts
; ln_out: the line written (letters as PETSCII's capitals), then RETURN
ln_out: ldx #0
:       cpx ln_len
        beq :++
        lda ln,x
        cmp #'A'
        bcc :+
        cmp #'Z'+1
        bcs :+
        ora #$80
:       stx lc_y
        jsr out_b
        ldx lc_y
        inx
        bne :--
:       lda #$0D
; out_b: the byte A to the file (CHROUT), or to the buffer (out_mem: SEND)
out_b:  ldy out_mem
        bne :+
        jmp CHROUT
:       ldy #0
        sta (vp),y
        inc vp
        bne :+
        inc vp+1
:       rts

        .segment "CODE"
; ---------------------------------------------------------------------------
; The screen

; draw_screen: the paper, the title bar, the buttons, the machine, the
; drive, the tests, the build, the status line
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
        lda #COL_FRAME
        sta VIC_BORDER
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
        jsr draw_bar_drv
        jsr draw_mach
        jsr draw_drive
        ldx #HEAD_ROW
        ldy #NAME_COL
        jsr at
        lda #COL_BTN
        sta pcol
        lda #<txt_head
        ldy #>txt_head
        jsr puts
        jsr draw_tests
        jsr draw_build
        jsr draw_res_row
        jmp status_back

; draw_bar_drv: the buttons, the drive's lit
draw_bar_drv:
        lda #<bar
        ldy #>bar
        jsr draw_bar
        ldx #39
@c:     lda bar_key,x
        ldy #3
:       cmp drv_keys,y
        beq :+
        dey
        bpl :-
        bmi @n
:       tya
        clc
        adc #8
        ldy #COL_BTN
        cmp drive
        bne :+
        ldy #COL_ON
:       tya
        sta COLRAM+BAR_ROW*40,x
@n:     dex
        bpl @c
        rts

; draw_bar: the text at A/Y (ASCII) as buttons on row 1: {K the key K
; (the next letter in the key's colour), ~K the key K (not shown); a
; space the paper, no key. The keys by column in bar_key (as CHECKLIST)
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
        bne @kb
:       cmp #'~'
        bne :+
@kb:    ldy bi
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

; draw_mach: "PAL  JIFFYDOS NO  REU YES" on its row
draw_mach:
        jsr ln_clr
        jsr mach_line
        ldx #MACH_ROW
        jmp ln_row

; draw_drive: "DRIVE 9  CBM DOS V2.6 1541" on its row
draw_drive:
        jsr ln_clr
        jsr drv_head            ; (and the partition: ishowspeed_pt.inc)
        ldx #DRV_ROW
        jmp ln_row

; draw_build: "BUILD RUN64 2612121530" (the disk's name)
draw_build:
        jsr ln_clr
        lda #<txt_build
        ldy #>txt_build
        jsr ln_str
        ldx #0
:       cpx blen
        beq :+
        lda bname,x
        jsr ln_chr
        inx
        bne :-
:       ldx #BUILD_ROW
        jmp ln_row

; draw_res_row: "S: RESULTS TO SPEED.RES ON DRIVE 8" (* when not saved)
draw_res_row:
        jsr ln_clr
        lda #<txt_resrow
        ldy #>txt_resrow
        jsr ln_str
        lda ld_drive
        jsr drv_digits
        cmp #' '
        beq :+
        jsr ln_chr
:       txa
        jsr ln_chr
        lda res_dirty
        beq :+
        lda #<txt_unsaved
        ldy #>txt_unsaved
        jsr ln_str
:       ldx #RES_ROW
; ln_row: the line (ASCII) on row X from column 1, the rest of it paper
ln_row: ldy #0
        jsr at
        lda #COL_PAPER
        sta pcol
        lda #CH_BLOCK
        jsr putc
        ldx #0
:       cpx ln_len
        beq :+
        cpx #38
        bcs :+
        lda ln,x
        jsr scr_rev
        jsr putc
        inx
        bne :-
:       lda cx
        cmp #40
        bcs :+
        lda #CH_BLOCK
        jsr putc
        jmp :-
:       rts

; draw_tests: every test's row (those shown), and what is above or below
draw_tests:
        ldx #NTESTS-1
:       stx dt_i
        jsr draw_test
        ldx dt_i
        dex
        bpl :-
        jmp sb_draw

; draw_test: test X's row: its box, its name, its results; lit when it is
; the cursor's (or running)
draw_test:
        stx dr_i
        jsr t_scr               ; not shown: nothing
        bcc :+
        rts
:       ldy #0
        jsr at
        ldx dr_i                ; the row's colour
        lda #COL_PAPER
        cpx cur
        bne :+
        lda #COL_SEL
:       ldy running
        beq :+
        lda #COL_EDIT
:       sta pcol
        lda #CH_BLOCK
        jsr putc
        ldx dr_i
        lda #CH_BOX
        ldy chk,x
        beq :+
        lda #CH_BOX_ON
:       jsr putc
        lda #CH_BLOCK
        jsr putc
        ldx dr_i
        jsr name_of
        ldy #0
:       lda (cp),y
        beq :+
        jsr scr_rev
        jsr putc
        iny
        bne :-
:       lda #CH_BLOCK           ; the rest: paper
        jsr putc
        lda cx
        cmp #SB_COL             ; (column 39: the scroll bar's)
        bcc :-
        ldx dr_i
        lda res_st,x
        bne :+
        jmp dt_known            ; (no result: the known figure, if any)
:       cmp #RS_OK
        beq @fig
        cmp #RS_BAD
        beq @fig
        cmp #RS_ERR
        bne @word
        lda #'E'                ; "E62": the drive's error
        sta nb
        lda res_xl,x
        ldy #0
        sta d_n
        sty d_n+1
        ldx #6
        lda #0
:       sta d_n+2,x
        dex
        bpl :-
        jsr dec_out
        ldx nlen
        jsr nb_shift
        lda #'E'
        sta nb
        jmp dt_note
@word:  tax                     ; SKIP, STOP, -: words
        lda nt_lo,x
        sta cp
        lda nt_hi,x
        sta cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta nb,y
        iny
        bne :-
:       sty nlen
        jmp dt_note
@fig:   ldx dr_i                ; the time
        jsr fmt_time
        lda #TIME_END
        jsr put_right
        ldx dr_i                ; bytes a second
        jsr n_of
        bcs :+
        ldx dr_i
        jsr fmt_rate
        bcs :+
        lda #RATE_END
        jsr put_right
:       ldx dr_i                ; the note: OK, BAD, files
        cpx #T_FDIR             ; (FIND, PATCH, REWRITE: their own)
        bcc :+
        cpx #T_REUF
        bcs :+
        jmp dt_new
:       lda res_st,x
        cmp #RS_BAD
        bne :+
        lda #<txt_bad
        ldy #>txt_bad
        jmp dt_txt
:       cpx #T_REPL
        bne :+
        lda #<txt_ok
        ldy #>txt_ok
        jmp dt_txt
:       cpx #T_OFIRST
        bcc :+
        jmp dt_ofn
:       lda res_xl,x
        ldy res_xh,x
        jsr fmt_u16
        jmp dt_note
dt_txt: sta cp                  ; (the text at A/Y as the note)
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta nb,y
        iny
        bne :-
:       sty nlen
dt_note:
        ldx dr_i                ; (the note in nb)
        jsr t_scr
        ldy #NOTE_COL
        jsr at
        ldx #0
:       cpx nlen
        beq @r
        cpx #4
        bcs @r
        lda nb,x
        jsr scr_rev
        jsr putc
        inx
        bne :-
@r:
dt_r:   rts

; put_right: nb (nlen) on test dr_i's row, its end at column A
put_right:
        sec
        sbc nlen
        tay
        iny
        ldx dr_i
        jsr t_scr
        jsr at

        ldx #0
:       cpx nlen
        beq :+
        lda nb,x
        jsr scr_rev
        jsr putc
        inx
        bne :-
:       rts

; name_of: test X's name (ASCII, 0 at the end) at cp
name_of:
        lda tn_lo,x
        sta cp
        lda tn_hi,x
        sta cp+1
        rts

; ---------------------------------------------------------------------------
; The status line: help, messages, questions

; status_back: no message: the keys
status_back:
        lda #0
        sta msg_t
        lda #COL_BTN
        sta msg_col
        lda #<txt_help
        ldy #>txt_help
        jsr msg_cp
        jmp msg_draw

; msg: the text at A/Y (fcode, 0 at the end) on the status line for a
; while (msg_e: as an error, in COL_EDIT)
msg:    ldx #COL_BTN
        .byte $2C
msg_e:  ldx #COL_EDIT
        stx msg_col
        jsr msg_cp
        lda #MSG_TIME
        sta msg_t
msg_draw:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda msg_col
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ldx #STA_ROW
        ldy #1
        jsr at
        lda msg_col
        sta pcol
        lda #<msg_txt
        ldy #>msg_txt
        jmp puts
msg_cp: sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        sta msg_txt,y
        beq :+
        iny
        cpy #38
        bcc :-
        lda #0
        sta msg_txt,y
:       rts

; prompt: the text at A/Y on the status line until it is replaced
prompt: jsr msg_e
        lda #0
        sta msg_t
        rts

; msg_tick: once a frame: a message's time; at its end the help again
msg_tick:
        lda msg_t
        beq :+
        dec msg_t
        bne :+
        jmp status_back
:       rts

; msg_drv: the text at A/Y (fcode), then the drive's answer (stbuf), as
; an error
msg_drv:
        ldx #<stbuf
        stx md_p
        ldx #>stbuf
        stx md_p+1
        ldx stlen
        jmp md_go
; err_msg: the same with the first error kept (errbuf)
err_msg:
        ldx #<errbuf
        stx md_p
        ldx #>errbuf
        stx md_p+1
        ldx errlen
md_go:  stx md_n
        sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta msg_txt,y
        iny
        bne :-
:       lda md_p
        sta cp
        lda md_p+1
        sta cp+1
        sty md_y
        ldy #0
:       cpy md_n
        bcs :+
        lda (cp),y
        jsr scr_rev
        sty md_i
        ldy md_y
        cpy #38
        bcs :+
        sta msg_txt,y
        inc md_y
        ldy md_i
        iny
        bne :-
:       ldy md_y
        lda #0
        sta msg_txt,y
        lda #COL_EDIT
        sta msg_col
        lda #MSG_LONG
        sta msg_t
        jmp msg_draw

        .segment "HICODE"
; ---------------------------------------------------------------------------
; The drive: the command channel, its answers (as CHECKLIST's)

; drv_there: carry set when drive A does not answer (the KERNAL would
; wait for it for ever when talked to; as common/chooser.inc's ch_there)
drv_there:
        ldx #0
        stx STATUS
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a
        rts

; no_drive: "NO DRIVE 9" (nd) on the status line
no_drive:
        jsr ln_clr
        ldx #0
:       lda txt_nodrive,x
        jsr ln_chr
        inx
        cpx #txt_nodrive_len
        bcc :-
        lda #' '
        jsr ln_chr
        lda nd
        jsr drv_digits
        cmp #' '
        beq :+
        jsr ln_chr
:       txa
        jsr ln_chr
        ldx #COL_EDIT
        jmp msg_ln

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
; Text

; at: dp = the screen at row X, column Y; ep its colour RAM; cx 0
at:     tya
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

; putc: the font code A at dp + cx, in pcol; cx moves on (A, X, Y kept)
putc:   sty pc_y
        ldy cx
        sta (dp),y
        pha
        lda pcol
        sta (ep),y
        pla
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

; ---------------------------------------------------------------------------
; Texts

        .segment "RODATA"

txt_title:   fcode "ISHOWSPEED  V", IS_VERSION, " "
             .byte 0
bar:         .byte " {TTEST {RRUN {AALL {SSAVE ~ES{EEND {QQUIT ~88 ~99 ~010 ~111", 0
drv_keys:    .byte "8901"
txt_head:    fcode "TEST            TIME S  BYTES/S NOTE"
             .byte 0
txt_help:    fcode "RET ONE  I IMAGE  U ULT  D DRV  N NET"
             .byte 0
txt_reading: fcode "ASKING THE DRIVES"
             .byte 0
txt_asking:  fcode "ASKING THE DRIVE"
             .byte 0
txt_running: fcode "RUNNING  (RUN/STOP STOPS)"
             .byte 0
txt_done:    fcode "DONE  (S SAVES THE RESULTS)"
             .byte 0
txt_stopped: fcode "STOPPED"
             .byte 0
txt_wprot:   fcode "NOT WRITTEN: "
             .byte 0
txt_error:   fcode "ERROR: "
             .byte 0
txt_nodrv:   fcode "DRIVE: "
             .byte 0
txt_nocheck: fcode "NO TEST CHECKED"
             .byte 0
txt_nores:   fcode "NO RESULTS YET"
             .byte 0
txt_saving:  fcode "SAVING"
             .byte 0
txt_saved:   fcode "SAVED TO SPEED.RES"
             .byte 0
txt_notsaved: fcode "NOT SAVED: "
             .byte 0
txt_sending: fcode "SENDING TO THE ULTIMATE"
             .byte 0
txt_noult:   fcode "NO ULTIMATE: S SAVES TO THE DISK"
             .byte 0
txt_saveq:   fcode "SAVE THE RESULTS? Y/N  (STOP: STAY)"
             .byte 0
txt_wq:      fcode "WRITE SPEEDTEST.* ON DRIVE "
txt_wq_d:    fcode "  ? Y/N"
             .byte 0
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
txt_cbmdos:  .byte "CBM DOS"
txt_jdos:    .byte "1541 JIFFYDOS"
txt_jdos_len = * - txt_jdos
txt_ui:      .byte "UI"
; the results (ASCII: ln_str)
txt_hdr:     .byte "ISHOWSPEED V", IS_VERSION, "  BUILD ", 0
txt_mach:    .byte "MACHINE ", 0
txt_drive:   .byte "DRIVE ", 0
txt_build:   .byte "BUILD ", 0
txt_resrow:  .byte "RESULTS: SPEED.RES ON DRIVE ", 0
txt_unsaved: .byte " UNSAVED", 0
txt_end:     .byte "END", 0
txt_sent:    .byte "SENT: ", 0
txt_notsent: .byte "NOT SENT: ", 0
txt_pal:     .byte "PAL", 0
txt_ntsc:    .byte "NTSC", 0
txt_jiffy:   .byte "  JIFFYDOS ", 0
txt_reu:     .byte "  REU ", 0
txt_c128:    .byte "  C128", 0
txt_yes:     .byte "YES", 0
txt_no:      .byte "NO", 0
txt_lb:      .byte " B  ", 0
txt_ls:      .byte " S  ", 0
txt_lbs:     .byte " B/S  ", 0
txt_lcyc:    .byte " CYC", 0
txt_lfiles:  .byte " FILES", 0
txt_lbad:    .byte "  BAD", 0
txt_lrbad:   .byte "  @0: BAD", 0
txt_lok:     .byte "  @0: SAFE", 0
txt_lerr:    .byte "ERROR ", 0
txt_lskip:   .byte "SKIPPED", 0
txt_lstop:   .byte "STOPPED", 0
txt_lnoreu:  .byte "NO REU", 0
txt_ok:      .byte "SAFE", 0
txt_bad:     .byte "BAD", 0
txt_skip:    .byte "SKIP", 0
txt_stop:    .byte "STOP", 0
txt_dash:    .byte "-", 0
; the words for a result's state (RS_...): on the screen, in the file
txt_na:      .byte "N/A", 0
txt_nofl:    .byte "NOFL", 0
txt_lnofl:   .byte "NO FILE", 0
nt_lo:  .byte 0, 0, 0, <txt_skip, <txt_stop, <txt_dash, 0, <txt_na, <txt_nofl
nt_hi:  .byte 0, 0, 0, >txt_skip, >txt_stop, >txt_dash, 0, >txt_na, >txt_nofl
st_lo:  .byte 0, 0, 0, <txt_lskip, <txt_lstop, <txt_lnoreu, 0, <txt_na, <txt_lnofl
st_hi:  .byte 0, 0, 0, >txt_lskip, >txt_lstop, >txt_lnoreu, 0, >txt_na, >txt_lnofl

; the files' names
.macro fname lbl, str
lbl:    .byte str
.ident(.concat(.string(lbl), "_len")) = .strlen(str)
.endmacro
        fname nm_dfull, "$"
        fname nm_dnone, "$:Q#Q"
        fname nm_dprg, "$:SPEEDTEST.PRG"
        fname nm_first, "0:*"
        fname nm_prg, "0:SPEEDTEST.PRG"
        fname nm_repl, "@0:SPEEDTEST.PRG"
        fname nm_rprg, "0:SPEEDTEST.PRG,P,R"
        fname nm_wseq, "0:SPEEDTEST.SEQ,S,W"
        fname nm_rseq, "0:SPEEDTEST.SEQ,S,R"
        fname nm_wsqx, "0:SPEEDTEST.WSB,S,W"
        fname nm_wusr, "0:SPEEDTEST.USR,U,W"
        fname nm_rusr, "0:SPEEDTEST.USR,U,R"
        fname nm_scratch, "S0:SPEEDTEST.*"
        fname nm_sseq, "S0:SPEEDTEST.SEQ"
        fname nm_hash, "#"
        fname nm_resa, "0:SPEED.RES,S,A"
        fname nm_resw, "0:SPEED.RES,S,W"
        fname nm_send, "SPEED.RES"

; M-R: where CBM DOS keeps its name ("CBM DOS V2.6 1541"), 17 and 16 bytes
mr_1541: .byte "M-R", $B7, $E5, 17
mr_1581: .byte "M-R", $DB, $A6, 16
; M-R: the track and sector of the last block a 1541 or 1571 read, right
; after an OPEN its first (VICE, true drives, 2026-12-12; FILTRK and
; FILSEC, $0280/$0285, $0297/$029C in a 1581, hold it after the OPEN
; too, but the next command, the M-R itself, clears them)
mr_hdr:  .byte "M-R", <HDR_1541, >HDR_1541, 2

; the tests: their names (ASCII), what they need, their routines
tn_0:   .byte "DIR FULL $", 0
tn_1:   .byte "DIR NONE $:Q#Q", 0
tn_2:   .byte "DIR ONE $:NAME", 0
tn_3:   .byte "OPEN FIRST *", 0
tn_4:   .byte "OPEN LAST", 0
tn_5:   .byte "SAVE PRG", 0
tn_6:   .byte "LOAD PRG", 0
tn_7:   .byte "READ PRG CHRIN", 0
tn_8:   .byte "WRITE SEQ", 0
tn_9:   .byte "READ SEQ", 0
tn_10:  .byte "WRITE USR", 0
tn_11:  .byte "READ USR", 0
tn_12:  .byte "SAVE @0: PRG", 0
tn_13:  .byte "REU FETCH 64K", 0
tn_14:  .byte "REU STASH 64K", 0
tn_15:  .byte "CPU COPY 16K", 0
        .segment "DCODE"            ; (no room here)
tn_f1:  .byte "FIND DIR", 0
tn_f2:  .byte "FIND OPEN M-R", 0
tn_f3:  .byte "PATCH 8 BYTES", 0
tn_f4:  .byte "REWRITE SEQ", 0
tn_b1:  .byte "READ SEQ TOD", 0
tn_b2:  .byte "READ SEQ BLANK", 0
tn_b3:  .byte "READ SEQ BARE", 0
tn_b4:  .byte "WRITE SEQ BARE", 0
tn_x0:  .byte "ULT WRITE", 0
tn_x1:  .byte "ULT OPEN", 0
tn_x2:  .byte "ULT READ", 0
tn_x3:  .byte "ULT READ TURBO", 0
tn_x4:  .byte "ULT TO REU", 0
tn_x5:  .byte "NET CONNECT", 0
tn_x6:  .byte "NET THERE+BACK", 0
tn_x7:  .byte "NET 1 KB", 0
tn_x8:  .byte "NET READ 256", 0
tn_x9:  .byte "NET READ 512", 0
tn_x10:  .byte "NET READ 880", 0
tn_x11:  .byte "NET READ TURBO", 0
tn_x12:  .byte "NET SEND", 0
tn_i1:  .byte "LOAD FOLDER", 0
tn_i2:  .byte "LOAD IMAGE", 0
tn_i3:  .byte "OPEN FOLDER", 0
tn_i4:  .byte "OPEN IMAGE", 0
tn_d0:  .byte "DIRECT LOAD", 0
tn_d1:  .byte "DIRECT LOAD*50", 0
tn_d2:  .byte "LOAD*50 TURBO", 0
tn_d3:  .byte "DIRECT SAVE", 0
tn_d4:  .byte "SAVE OVER IT", 0
tn_d5:  .byte "DIRECT FOLDER", 0
tn_d6:  .byte "DIRECT IMAGE", 0
tn_d7:  .byte "DIRECT P*", 0
tn_d8:  .byte "DIRECT $", 0
tn_d9:  .byte "DIRECT NO FILE", 0
tn_d10:  .byte "DIRECT TO D800", 0
tn_d11:  .byte "DIRECT TO F100", 0
tn_d12:  .byte "DIRECT READ", 0
tn_d13:  .byte "READ ON FROM", 0
tn_d14:  .byte "DIRECT WRITE", 0
        .segment "RODATA"
tn_lo:  .byte <tn_0, <tn_1, <tn_2, <tn_3, <tn_4, <tn_5, <tn_6, <tn_7
        .byte <tn_8, <tn_9, <tn_10, <tn_11, <tn_b1, <tn_b2, <tn_b3, <tn_b4
        .byte <tn_12, <tn_i1, <tn_i2, <tn_i3, <tn_i4, <tn_f1, <tn_f2, <tn_f3, <tn_f4, <tn_13, <tn_14, <tn_15
        .byte <tn_x0, <tn_x1, <tn_x2, <tn_x3, <tn_x4
        .byte <tn_d0, <tn_d1, <tn_d2, <tn_d3, <tn_d4, <tn_d5, <tn_d6, <tn_d7, <tn_d8, <tn_d9, <tn_d10, <tn_d11, <tn_d12, <tn_d13, <tn_d14
        .byte <tn_x5, <tn_x6, <tn_x7, <tn_x8, <tn_x9, <tn_x10, <tn_x11, <tn_x12
tn_hi:  .byte >tn_0, >tn_1, >tn_2, >tn_3, >tn_4, >tn_5, >tn_6, >tn_7
        .byte >tn_8, >tn_9, >tn_10, >tn_11, >tn_b1, >tn_b2, >tn_b3, >tn_b4
        .byte >tn_12, >tn_i1, >tn_i2, >tn_i3, >tn_i4, >tn_f1, >tn_f2, >tn_f3, >tn_f4, >tn_13, >tn_14, >tn_15
        .byte >tn_x0, >tn_x1, >tn_x2, >tn_x3, >tn_x4
        .byte >tn_d0, >tn_d1, >tn_d2, >tn_d3, >tn_d4, >tn_d5, >tn_d6, >tn_d7, >tn_d8, >tn_d9, >tn_d10, >tn_d11, >tn_d12, >tn_d13, >tn_d14
        .byte >tn_x5, >tn_x6, >tn_x7, >tn_x8, >tn_x9, >tn_x10, >tn_x11, >tn_x12
t_need: .byte 0, 0, 0, 0, 0
        .byte N_WRITE, N_PRG, N_PRG, N_WRITE, N_SEQ, N_WRITE, N_USR
        .byte N_SEQ, N_SEQ, N_SEQ, N_WRITE
        .byte N_PRG, 0, 0, 0, 0, N_SEQ, N_SEQ, N_SEQ, N_SEQ, 0, 0, 0
        .res 5, 0
        .byte N_PRG, N_PRG, N_PRG, N_WRITE, N_WRITE, 0, 0, N_PRG, N_PRG, 0
        .byte N_WRITE, N_WRITE, N_PRG, N_PRG, N_WRITE
        .res 8, 0
        .assert * - t_need = NTESTS, error, "t_need"
t_acts: .word t_dfull-1, t_dnone-1, t_done-1, t_ofirst-1, t_olast-1
        .word t_save-1, t_load-1, t_rprg-1, t_wseq-1, t_rseq-1
        .word t_wusr-1, t_rusr-1
        .word t_rseqt-1, t_rseqb-1, t_rseqx-1, t_wseqx-1, t_repl-1
        .word t_lfold-1, t_limg-1, t_ofold-1, t_oimg-1
        .word t_fdir-1, t_fopen-1, t_patch-1, t_rewr-1
        .word t_reuf-1, t_reus-1, t_cpu-1
        .word t_uwr-1, t_uop-1, t_urd-1, t_urt-1, d_run-1
        .repeat T_NCON-T_DLD
        .word d_run-1
        .endrepeat
        .word t_ncon-1, t_necho-1
        .word t_nscr-1, t_n256-1, t_n512-1, t_n880-1, t_ntur-1, t_nsend-1


clk_pal:  .byte <985248, >985248, ^985248          ; PAL's cycles a second
clk_ntsc: .byte <1022727, >1022727, ^1022727      ; NTSC's
        .assert clk_ntsc = clk_pal + 3, error, "the clocks"
pat_seed: .byte 0, 101
reu_page: .byte $00, $40, $80, $C0
slot_base: .byte 0, 40, 80
slot_nx:  .byte 1, 2, 0

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

        .segment "HICODE"
; ---------------------------------------------------------------------------
; Patching in place (docs/SPEED.md, Patching in place): SPEEDTEST.SEQ's
; first block found (in the directory's blocks; by OPEN and an M-R), 8
; bytes of it changed (U1, B-P, PRINT#, U2), and the same change made by
; reading, scratching and writing the whole file

; t_fdir: the first block found in the directory's blocks (fd_find)
t_fdir: lda #N_SEQ
        jsr need_file
        bcs @r
        jsr fd_find
        bcs @r
        lda fd_t
        sta rs_fdt
        lda fd_s
        sta rs_fds
        lda fd_n
        sta t_x
@r:     rts

; need_fd: the first block known (fd_find, not counted, if not)
need_fd:
        lda fd_have
        beq fd_find
        clc
        rts

; fd_find: SPEEDTEST.SEQ's entry looked for in the directory's blocks,
; timed: the buffer channel opened, a block read (U1), each entry's type,
; track, sector and name read (19 bytes from +2: B-P to it, the first
; right after the link), the link (+0, +1) followed. fd_t, fd_s; fd_n the
; entries looked at; fd_have 1. Carry set: an error (62: not there; N/A:
; no block access)
fd_find:
        jsr fd_hdr              ; where the directory starts (not timed)
        bcc :+
        rts
:       jsr t_start
        jsr buf_open
        bcc @blk0
        jmp @err
@blk0:
        lda fd_dt
        sta bk_t
        lda fd_ds
        sta bk_s
        lda #0
        sta fd_n
@blk:   lda #'1'
        jsr blk_cmd
        bcc :+
        jmp @err
:       jsr buf_in
        jsr CHRIN               ; the link: the next block
        sta fd_lt
        jsr CHRIN
        sta fd_ls
        lda #2
        sta fd_o
@ent:   jsr fd_entry
        inc fd_n
        lda fe                  ; a SEQ file, closed, of our name?
        and #$87
        cmp #$81
        bne @nx
        ldx #15
:       lda fe+3,x
        cmp nm_dseq,x
        bne @nx
        dex
        bpl :-
        lda fe+1
        sta fd_t
        lda fe+2
        sta fd_s
        jsr buf_close
        jsr t_stop
        jsr take_cyc
        lda #1
        sta fd_have
        clc
@r:     rts
@nx:    lda fd_o                ; the next entry
        clc
        adc #32
        sta fd_o
        bcc @ent                ; (past the block's end: 258 is 2)
        jsr CLRCHN
        lda fd_lt
        beq @none
        sta bk_t
        lda fd_ls
        sta bk_s
        jmp @blk
@none:  jsr buf_close           ; not there: 62
        jsr t_stop
        lda #62
        sta t_x
        lda #RS_ERR
        sta t_st
        sec
        rts
@err:   pha
        jsr buf_close
        jsr t_stop
        pla
        jsr test_err
        sec
        rts

; fd_entry: the entry at fd_o (B-P to it, unless it is the first) read:
; 19 bytes into fe (the type, the track and sector, the name)
fd_entry:
        lda fd_o
        cmp #2
        beq :+
        jsr CLRCHN
        lda fd_o
        jsr bp_send
        jsr buf_in
:       ldy #0
:       sty fe_y
        jsr CHRIN
        ldy fe_y
        sta fe,y
        iny
        cpy #19
        bcc :-
        rts

; fd_hdr: where the directory starts, from the disk's header (once a run,
; not timed): 40/0 with "D" at +2 (a 1581's, its link 40/3), else 18/0
; with "A" (a 1541's or 1571's: 18/1). Carry set: neither (no block
; access, as an sd2iec's FAT folder): N/A
fd_hdr: lda fd_fmt
        bne @have
        jsr buf_open
        bcs @na
        lda #40
        ldx #'D'
        jsr fh_try
        bcc @ok
        lda #18
        ldx #'A'
        jsr fh_try
        bcc @ok
        jsr buf_close
@na:    lda #RS_NA
        sta t_st
        sec
        rts
@ok:    jsr buf_close
        inc fd_fmt
@have:  clc
        rts

; fh_try: track A's sector 0 read; carry clear when its byte 2 is X and
; its link on the same track: fd_dt, fd_ds the link
fh_try: sta bk_t
        stx fh_c
        lda #0
        sta bk_s
        lda #'1'
        jsr blk_cmd
        bcs @r
        jsr buf_in
        jsr CHRIN
        sta fd_dt
        jsr CHRIN
        sta fd_ds
        jsr CHRIN
        sta fh_b
        jsr CLRCHN
        lda fh_b
        cmp fh_c
        bne @no
        lda fd_dt
        cmp bk_t
        bne @no
        clc
        rts
@no:    sec
@r:     rts

; buf_open: the buffer channel opened (OPEN 5,drive,5,"#"), its answer
; read; carry set: an error, A its number
buf_open:
        lda #<nm_hash
        ldy #>nm_hash
        ldx #nm_hash_len
        jsr set_nam
        lda #LF_BUF
        ldx drive
        ldy #LF_BUF
        jsr SETLFS
        jsr OPEN
        bcs :+
        jmp read_status
:       jsr read_status
        sec
        rts
buf_in: ldx #LF_BUF
        jmp CHKIN
buf_close:
        jsr CLRCHN
        lda #LF_BUF
        jmp CLOSE

; blk_cmd: "U1:5 0 T S" (A: "1" a read, "2" a write; bk_t, bk_s) sent,
; its answer read; carry set: an error, A its number
blk_cmd:
        pha
        ldx #txt_u1_len-1
:       lda txt_u1,x
        sta cmdbuf,x
        dex
        bpl :-
        pla
        sta cmdbuf+1
        ldx #txt_u1_len
        lda bk_t
        jsr cb_num
        lda #' '
        sta cmdbuf,x
        inx
        lda bk_s
        jsr cb_num
        lda #<cmdbuf
        ldy #>cmdbuf
        jmp send_cmd

; bp_send: "B-P:5 N" (N: A) sent; its answer not read (FIND DIR: a B-P
; within the block cannot fail); carry set: no drive
bp_send:
        pha
        ldx #txt_bp_len-1
:       lda txt_bp,x
        sta cmdbuf,x
        dex
        bpl :-
        pla
        ldx #txt_bp_len
        jsr cb_num
        lda #<cmdbuf
        ldy #>cmdbuf
        jmp send_only

; cb_num: A as three digits into cmdbuf from X (X moves on)
cb_num: ldy #'0'-1
        sec
:       iny
        sbc #100
        bcs :-
        adc #100
        jsr @put
        ldy #'0'-1
        sec
:       iny
        sbc #10
        bcs :-
        adc #10
        jsr @put
        ora #'0'
        tay
@put:   pha
        tya
        sta cmdbuf,x
        inx
        pla
        rts

; t_fopen: SPEEDTEST.SEQ opened, then the drive's last block header read
; with M-R ($18/$19 in a 1541 or 1571: the file's first block, read by
; the OPEN); timed OPEN (and its answer) to the M-R's bytes; compared with
; FIND DIR's. Other drives (a 1581: no such place found; sd2iec, the
; Ultimate's DOS): N/A
t_fopen:
        lda #N_SEQ
        jsr need_file
        bcs @r
        lda dkind
        ldx #mr_hdr-mr_1541
        cmp #K_1541
        beq @go
        cmp #K_1571
        beq @go
@na:    lda #RS_NA
        sta t_st
@r:     rts
@go:    stx fo_x
        jsr need_fd
        bcs @r
        lda #LF_FILE
        sta os_sa
        jsr t_start
        lda #<nm_rseq
        ldy #>nm_rseq
        ldx #nm_rseq_len
        jsr open_r
        bcs @kerr
        jsr CLRCHN
        jsr read_status         ; the OPEN's answer
        bcs @err
        ldx fo_x
        jsr mread
        php
        jsr t_stop
        jsr take_cyc
        jsr close_f
        plp
        bcs @na                 ; (no answer)
        lda mrbuf
        sta rs_fot
        lda mrbuf+1
        sta rs_fos

        cmp fd_s
        bne @bad
        lda mrbuf
        cmp fd_t
        beq @r
@bad:   lda #RS_BAD             ; not the same
        sta t_st
        rts
@kerr:  jsr close_f
        jsr t_stop
        jsr read_status
        jmp test_err
@err:   pha
        jsr close_f
        jsr t_stop
        pla
        jmp test_err

; t_patch: 8 bytes ("PATCHED!") written over the file's first 8, in
; place: the buffer channel, U1 of its first block, B-P to +2, PRINT#,
; U2; then (not timed) the file read back: 16384 bytes, the 8 changed,
; the rest as written
t_patch:
        lda #N_SEQ
        jsr need_file
        bcs @r
        jsr need_fd
        bcs @r
        jsr t_start
        jsr buf_open
        bcs @err
        lda fd_t
        sta bk_t
        lda fd_s
        sta bk_s
        lda #'1'                ; the block in
        jsr blk_cmd
        bcs @err
        lda #2                  ; to the file's first byte
        jsr bp_send
        bcs @nod
        jsr read_status
        bcs @err
        ldx #LF_BUF
        jsr CHKOUT
        ldx #0
:       lda txt_patch,x
        stx pt_x
        jsr CHROUT
        ldx pt_x
        inx
        cpx #8
        bcc :-
        jsr CLRCHN
        lda #'2'                ; the block out
        jsr blk_cmd
        bcs @err
        jsr buf_close
        jsr t_stop
        jsr take_cyc
        lda #<txt_patch
        ldy #>txt_patch
        jmp check_file
@nod:   lda #99
@err:   pha
        jsr buf_close
        jsr t_stop
        pla
        jmp test_err
@r:     rts

; t_rewr: the same change ("REWRITE!") the usual way, timed: the file
; read whole (CHRIN), the 8 bytes changed, scratched, written again
; (CHROUT); then read back (not timed)
t_rewr: lda #N_SEQ
        jsr need_file
        bcs @r
        jsr t_start
        jsr read_tb
        bcs @r
        ldx #7
:       lda txt_rewr,x
        sta TB,x
        dex
        bpl :-
        lda #<nm_sseq
        ldy #>nm_sseq
        ldx #nm_sseq_len
        jsr send_cmd
        bcs @err
        lda #0                  ; (its blocks will move)
        sta fd_have
        lda #<nm_wseq
        ldy #>nm_wseq
        ldx #nm_wseq_len
        jsr write_tb
        bcs @kerr
        jsr t_stop
        jsr take_cyc
        jsr read_status
        bcs @err
        lda #<$4000
        ldy #>$4000
        ldx #0
        jsr set_n
        lda #<txt_rewr
        ldy #>txt_rewr
        jmp check_file
@kerr:  lda stopped
        bne @r
        jsr read_status
@err:   jmp test_err
@r:     rts

; read_tb: SPEEDTEST.SEQ read byte by byte into the buffer, to its end
; (at most 16 KB); rb_n the bytes. Carry set: an error (the result's) or
; RUN/STOP
read_tb:
        lda #LF_FILE
        sta os_sa
        lda #<nm_rseq
        ldy #>nm_rseq
        ldx #nm_rseq_len
        jsr open_r
        bcs @kerr
        lda #<TB
        sta vp
        lda #>TB
        sta vp+1
        lda #0
        sta rb_n
        sta rb_n+1
@b:     jsr CHRIN
        ldy #0
        sta (vp),y
        inc vp
        bne :+
        inc vp+1
:       inc rb_n
        bne :+
        inc rb_n+1
        lda STKEY               ; RUN/STOP, every page
        cmp #$7F
        beq @stop
:       lda STATUS
        bne @end
        lda vp+1
        cmp #>TB_END
        bcc @b
@end:   sta rt_st
        jsr close_f
        jsr read_status
        bcs @err
        lda rt_st
        and #$BF
        bne @serr
        clc
        rts
@stop:  jsr close_f
        lda #1
        sta stopped
        lda #RS_STOP
        sta t_st
        sec
        rts
@kerr:  jsr close_f
        jsr read_status
@err:   jsr test_err
        sec
        rts
@serr:  lda #RS_ERR
        sta t_st
        sec
        rts

; check_file: SPEEDTEST.SEQ read back (not timed): 16384 bytes, the
; first 8 those at A/Y, the rest pattern 0's; else RS_BAD
check_file:
        sta cf_p
        sty cf_p+1
        jsr read_tb
        bcs @r
        lda rb_n
        bne @bad
        lda rb_n+1
        cmp #>$4000
        bne @bad
        lda cf_p
        sta cp
        lda cf_p+1
        sta cp+1
        ldy #7
:       lda (cp),y
        cmp TB,y
        bne @bad
        tya                     ; (pattern 0's: byte i of page 0 is i)
        sta TB,y
        dey
        bpl :-
        lda #0
        jmp verify
@bad:   lda #RS_BAD
        sta t_st
@r:     rts

; ---------------------------------------------------------------------------
; What is known already (speedknown.inc, from docs/SPEED.md by
; tools/speedknown.py): the setup is the drive's kind, JiffyDOS, an
; Ultimate; a test known there starts unchecked, its figure shown grey

; set_kind: the drive's kind (dkind, K_...) from what it says (drv_txt)
set_kind:
        ldx #NKIND-1
@k:     stx sk_x
        lda kd_lo,x
        sta cp
        lda kd_hi,x
        sta cp+1
        jsr drv_has
        ldx sk_x
        bcs @f
        dex
        bpl @k
@f:     inx                     ; (none: 0)
        stx dkind
        rts

; drv_has: carry set when the text at cp (0 at its end) is in drv_txt
drv_has:
        ldx #0
@s:     stx dh_x
        ldy #0
@c:     lda (cp),y
        beq @yes
        cpx drv_len
        bcs @no
        cmp drv_txt,x
        bne @nx
        inx
        iny
        bne @c
@nx:    ldx dh_x
        inx
        cpx drv_len
        bcc @s
@no:    clc
        rts
@yes:   sec
        rts

; set_checks: the tests not known for this setup checked (not @0:, as
; before: it is asked for by hand); ck_n how many
set_checks:
        jsr set_kind
        lda app_caps
        and #CM_JIFFY
        beq :+
        lda #SK_JIFFY
:       ora dkind
        ldx is_ult
        beq :+
        ora #SK_ULT
:       ldx #SK_N-1
:       cmp sk_key,x
        beq :+
        dex
        bpl :-
:       stx sk_i                ; ($FF: none known)
        bmi :+
        lda sk_lo,x
        sta kn_ld+1
        lda sk_hi,x
        sta kn_ld+2
:       lda #0
        sta ck_n
        ldx #NTESTS-1
@t:     jsr known_of
        bne @kn
        jsr x_off
        bcs @kn
        inc ck_n
        lda #1
        .byte $2C
@kn:    lda #0
        sta chk,x
        dex
        bpl @t
        jmp pt_chk              ; (another partition: all checked)

; known_of: test X's known figure: A its place in sk_pool, 0 none (X kept)
known_of:
        ldy sk_i
        bmi kn_no
        txa                     ; (its column: SK_A to SK_B have none)
        cmp #SK_C
        bcs kn_no
        cpy #SK_F               ; (a short row: LOAD, SAVE ... alone)
        bcc @f
        cmp #SK_5
        bcc kn_no
        cmp #SK_5+5
        bcs kn_no
        sbc #SK_5-1             ; (carry clear: -1 more)
        bcs :+
@f:     cmp #SK_A
        bcc :+
        sbc #SK_B-SK_A
        cmp #SK_A
        bcc kn_no
:       tay
kn_ld:  lda $FFFF,y             ; (the setup's row: set_checks)
        rts
kn_no:  lda #0
        rts

; known_msg: all known here: said
known_msg:
        lda ck_n
        bne :+
        lda #<txt_allknown
        ldy #>txt_allknown
        jmp msg
:       rts

; dt_known: test dr_i's known figure on its row, grey (a time, "T", or
; bytes a second, "R")
dt_known:
        ldx dr_i
        jsr known_of
        beq @r
        tax
        lda sk_pool,x
        sta kn_c
        ldy #0
:       inx
        lda sk_pool,x
        beq :+
        sta nb,y
        iny
        bne :-
:       sty nlen
        lda #COL_BTN
        sta pcol
        lda #TIME_END
        ldx kn_c
        cpx #'T'
        beq :+
        lda #RATE_END
:       jmp put_right
@r:     rts

; dt_new: the notes of FIND DIR (the block found, the entries looked at),
; FIND OPEN (its block, SAME or DIFF), PATCH and REWRITE (OK or BAD)
dt_new: cpx #T_PATCH
        bcs @ok
        lda rs_fdt
        ldy rs_fds
        cpx #T_FDIR
        beq :+
        lda rs_fot
        ldy rs_fos
:       jsr ts_nb               ; "17/1" where bytes a second go
        lda #RATE_END
        jsr put_right
        ldx dr_i
        cpx #T_FDIR
        bne @ok
        lda res_xl,x
        ldy #0
        jsr fmt_u16
        jmp dt_note
@ok:    lda res_st,x
        cmp #RS_BAD
        beq @bad
        lda #<txt_same
        ldy #>txt_same
        cpx #T_FOPEN
        beq :+
        lda #<txt_ok2
        ldy #>txt_ok2
:       jmp dt_txt
@bad:   lda #<txt_diff
        ldy #>txt_diff
        cpx #T_FOPEN
        beq :+
        lda #<txt_bad
        ldy #>txt_bad
:       jmp dt_txt

; ln_new: the same in the results' line
ln_new: cpx #T_PATCH
        bcs @pr
        lda #<txt_lts
        ldy #>txt_lts
        jsr ln_str
        ldx wr_i
        lda rs_fdt
        ldy rs_fds
        cpx #T_FDIR
        beq :+
        lda rs_fot
        ldy rs_fos
:       jsr ts_nb
        jsr ln_nb
        ldx wr_i
        cpx #T_FDIR
        bne @fo
        lda res_xl,x
        ldy #0
        jsr fmt_u16
        lda #' '
        jsr ln_chr
        jsr ln_chr
        jsr ln_nb
        lda #<txt_lent
        ldy #>txt_lent
        jmp ln_str
@fo:    lda res_st,x
        cmp #RS_BAD
        beq :+
        lda #<txt_lsame
        ldy #>txt_lsame
        jmp ln_str
:       lda #<txt_ldiff
        ldy #>txt_ldiff
        jmp ln_str
@pr:    lda #<txt_l8
        ldy #>txt_l8
        jsr ln_str
        ldx wr_i
        lda res_st,x
        cmp #RS_BAD
        beq :+
        lda #<txt_lok2
        ldy #>txt_lok2
        jmp ln_str
:       lda #<txt_lbad
        ldy #>txt_lbad
        jmp ln_str

; ts_nb: track A, sector Y as "17/1" in nb, nlen
ts_nb:  sty tn_s
        ldx #0
        stx nlen
        jsr nb_dec
        lda #'/'
        ldx nlen
        sta nb,x
        inc nlen
        lda tn_s
; nb_dec: A in decimal (no leading zeros) added to nb
nb_dec: sta nd_v
        lda #0
        sta nd_f
        ldy #2
@d:     ldx #'0'
        lda nd_v
@l:     cmp p10,y
        bcc @o
        sbc p10,y
        inx
        bne @l
@o:     sta nd_v
        cpy #0
        beq @put                ; (the units: always)
        cpx #'0'
        bne @put
        lda nd_f
        beq @n                  ; (a leading zero)
@put:   txa
        ldx nlen
        sta nb,x
        inc nlen
        inc nd_f
@n:     dey
        bpl @d
        rts

; ---------------------------------------------------------------------------
; The list scrolled: VIS tests shown from top

; t_scr: test X's row on the screen in X; carry set: not shown
t_scr:  txa
        sec
        sbc top
        bcc @no
        cmp #VIS
        bcs @r
        adc #T_ROW              ; (carry clear)
        tax
        clc
@r:     rts
@no:    sec
        rts

; scroll_to: top moved so that test X is shown; carry set: it moved
scroll_to:
        cpx top
        bcs :+
        stx top                 ; above: the first shown
        sec
        rts
:       txa
        sec
        sbc #VIS-1
        bcc @in
        cmp top
        beq @in
        bcc @in
        sta top                 ; below: the last shown
        sec
        rts
@in:    clc
        rts

        .segment "RODATA"
txt_u1:      .byte "U1:5 0 "
txt_u1_len = * - txt_u1
txt_bp:      .byte "B-P:5 "
txt_bp_len = * - txt_bp
nm_dseq:     .byte "SPEEDTEST.SEQ", $A0, $A0, $A0   ; as in the directory
txt_patch:   .byte "PATCHED!"
txt_rewr:    .byte "REWRITE!"
p10:         .byte 1, 10, 100
txt_same:    .byte "SAME", 0
txt_diff:    .byte "DIFF", 0
txt_ok2:     .byte "OK", 0
txt_lts:     .byte "  T/S ", 0
txt_lent:    .byte " ENTRIES", 0
txt_lsame:   .byte "  SAME", 0
txt_ldiff:   .byte "  DIFF", 0
txt_l8:      .byte "  8 BYTES", 0
txt_lok2:    .byte "  OK", 0
txt_name:    .byte "NAME", 0
txt_lname:   .byte "  BY NAME", 0
txt_allknown: fcode "ALL KNOWN HERE"
             .byte 0
; the drives' kinds (K_...: 1 on), by what they say they are
kd_1541:     .byte "1541", 0
kd_1571:     .byte "1571", 0
kd_1581:     .byte "1581", 0
kd_sd2iec:   .byte "SD2IEC", 0
kd_udos:     .byte "ULTIMATE", 0
kd_lo:  .byte <kd_1541, <kd_1571, <kd_1581, <kd_sd2iec, <kd_udos
kd_hi:  .byte >kd_1541, >kd_1571, >kd_1581, >kd_sd2iec, >kd_udos
NKIND = 5
        .include "speedknown.inc"
        .assert SK_NTESTS = NTESTS, error, "speedknown.inc: run make (tools/speedknown.py)"

        .segment "HICODE"
        .include "ishowspeed_pt.inc"    ; the partitions (RAMDISK, SD)
; SEND: a file into the Ultimate's file system (the library built in)
uci_ptr = wp_
        .include "usave.inc"
        .include "ishowspeed_x.inc"
        .include "ishowspeed_d.inc"     ; image, the Ultimate's files, the network

        .segment "CODE"
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_HI = 2                ;  (its code in HICODE: CODE is full)
        .include "ports.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "ISHOWSPEED V", IS_VERSION
        .segment "HICODE"
        .include "feedback.inc"
        .segment "CODE"
.endif

; ---------------------------------------------------------------------------
        .segment "HICODE"
; t_ofirst: "*" opened, a byte read. A DOS that answers 62 to "*" while
; the directory has files (the Ultimate's own: its first entry a folder,
; 2026-12-12) gets the first file opened by its name instead (0.14),
; noted BY NAME (t_x 1)
t_ofirst:
        lda errlen
        sta of_el
        lda #<nm_first
        ldy #>nm_first
        ldx #nm_first_len
        jsr open_test
        lda t_st
        cmp #RS_ERR
        bne @r
        lda t_x
        cmp #62
        bne @r
        jsr need_last
        lda have_first
        cmp #1
        bne @r
        lda of_el               ; (the 62 not the run's error)
        sta errlen
        lda #RS_OK
        sta t_st
        lda #'0'
        sta cmdbuf
        lda #':'
        sta cmdbuf+1
        ldx #2
        ldy #0
:       cpy first_len
        beq :+
        lda first_nm,y
        sta cmdbuf,x
        inx
        iny
        bne :-
:       lda #','
        sta cmdbuf,x
        inx
        lda first_ty
        sta cmdbuf,x
        inx
        lda #LF_FILE
        sta os_sa
        lda #<cmdbuf
        ldy #>cmdbuf
        jsr open_t2
        lda t_st
        cmp #RS_OK
        bne @r
        lda #1
        sta t_x
@r:     rts

; dt_ofn, ln_ofn: OPEN FIRST's note: NAME (opened by its name), on the
; screen and in the results
dt_ofn: cpx #T_OFIRST
        bne @d
        lda res_xl,x
        beq @r
        lda #<txt_name
        ldy #>txt_name
        jmp dt_txt
@d:     jmp d_note
@r:     rts
ln_ofn: cpx #T_OFIRST
        bne @r
        lda res_xl,x
        beq @r
        lda #<txt_lname
        ldy #>txt_lname
        jmp ln_str
@r:     rts

; ---------------------------------------------------------------------------
; BARE (0.14): READ SEQ (and WRITE SEQ) again with less around them, to
; find out why byte-by-byte transfers with JiffyDOS are so slow
; (docs/SPEED.md, JiffyDOS and bytes): timed by CIA 1's TOD clock, CIA 2's
; timers not running (BM_TOD); also the sprites off and the screen blank
; (BM_BLANK: no badlines, no sprite DMA); also no IRQ at all (BM_NOIRQ:
; CIA 1's timer IRQ off, so the KERNAL's IRQ does not run; RUN/STOP is
; not seen then). The TOD is calibrated against CIA 2's cycles first
; (not timed): its tenths become cycles as every test's are.
CIA1_TOD10 = $DC08
CIA1_TODS  = $DC09
CIA1_TODM  = $DC0A
CIA1_TODH  = $DC0B
CIA1_CRB   = $DC0F              ; (bit 7 clear: the clock written, not the alarm)
BM_TOD   = 1
BM_BLANK = 2
BM_NOIRQ = 4

t_rseqt: lda #BM_TOD
        .byte $2C
t_rseqb: lda #BM_TOD | BM_BLANK
        .byte $2C
t_rseqx: lda #BM_TOD | BM_BLANK | BM_NOIRQ
        sta bm_want
        lda #N_SEQ
        jsr need_file
        bcs @r
        jsr bare_on
        bcs @r
        lda #<nm_rseq
        ldy #>nm_rseq
        ldx #nm_rseq_len
        jsr read_test
        jmp bare_off
@r:     rts

t_wseqx: lda #BM_TOD | BM_BLANK | BM_NOIRQ
        sta bm_want
        jsr bare_on
        bcs @r
        lda #<nm_wsqx
        ldy #>nm_wsqx
        ldx #nm_wsqx_len
        jsr write_test
        jmp bare_off
@r:     rts

; bare_on: the TOD calibrated, then bm_want's conditions; carry set: no
; TOD (N/A)
bare_on:
        jsr tod_cal
        bcc :+
        lda #RS_NA
        sta t_st
        rts
:       lda bm_want
        and #BM_BLANK
        beq :+
        lda VIC_SPREN
        sta bm_spr
        lda #0
        sta VIC_SPREN
        lda VIC_CTRL1           ; (the raster IRQ is off during a run)
        and #$6F
        sta VIC_CTRL1
:       lda bm_want
        and #BM_NOIRQ
        beq :+
        lda #$7F
        sta CIA1_ICR
        lda CIA1_ICR
:       lda bm_want
        sta bmode
        clc
        rts

; bare_off: everything as before bare_on (t_st and the figures kept)
bare_off:
        lda #0
        sta bmode
        lda bm_want
        and #BM_NOIRQ
        beq :+
        lda #$81
        sta CIA1_ICR
:       lda bm_want
        and #BM_BLANK
        beq :+
        lda bm_spr
        sta VIC_SPREN
        lda VIC_CTRL1
        and #$7F
        ora #$10
        sta VIC_CTRL1
:       rts

; tod_cal: bm_cps = CIA 2's cycles in ten of the TOD's tenths; the TOD
; started when it does not run; carry set: it does not
tod_cal:
        jsr tod_tick
        bcc @go
        lda CIA1_CRB            ; not running: set (and so started)
        and #$7F
        sta CIA1_CRB
        lda #$01
        sta CIA1_TODH
        lda #0
        sta CIA1_TODM
        sta CIA1_TODS
        sta CIA1_TOD10
        jsr tod_tick
        bcs @r
@go:    jsr t_start
        lda #10
        sta bm_i
:       jsr tod_tick
        bcs @no
        dec bm_i
        bne :-
        jsr t_stop
        ldx #3
:       lda cyc,x
        sta bm_cps,x
        dex
        bpl :-
        clc
@r:     rts
@no:    jsr t_stop
        sec
        rts

; tod_tick: wait for the TOD's tenths to change (about a second at most);
; carry set: they did not
tod_tick:
        lda CIA1_TOD10
        sta bm_x
        ldx #0
        ldy #0
:       lda CIA1_TOD10
        cmp bm_x
        bne @y
        dex
        bne :-
        dey
        bne :-
        sec
        rts
@y:     clc
        rts

; tod_start: (t_start in BARE) from the next tenth: bm_t0 the time then
; (A, X, Y kept)
tod_start:
        sta bm_a
        stx bm_sx
        sty bm_y
        jsr tod_tick
        jsr tod_now
        lda bm_t
        sta bm_t0
        lda bm_t+1
        sta bm_t0+1
        lda bm_a
        ldx bm_sx
        ldy bm_y
        rts

; tod_stop: (t_stop in BARE) the tenths since tod_start as cycles in cyc:
; (tenths x 2 + 1) x bm_cps / 20 (the start on a tenth's edge, the end
; anywhere in one: half a tenth more)
tod_stop:
        jsr tod_now
        lda bm_t
        sec
        sbc bm_t0
        sta m_b
        lda bm_t+1
        sbc bm_t0+1
        sta m_b+1
        bcs :+
        lda m_b                 ; (past the hour: + 36000)
        adc #<36000
        sta m_b
        lda m_b+1
        adc #>36000
        sta m_b+1
:       lda #0
        sta m_b+2
        sec
        rol m_b
        rol m_b+1
        rol m_b+2
        ldx #3
:       lda bm_cps,x
        sta m_a,x
        lda #0
        sta d_d,x
        dex
        bpl :-
        lda #20
        sta d_d
        jsr mul
        jsr div
        ldx #3
:       lda d_n,x
        sta cyc,x
        dex
        bpl :-
        rts

; tod_now: the TOD's minutes, seconds and tenths as tenths in bm_t
; (reading the hours holds the others until the tenths are read)
tod_now:
        lda CIA1_TODH
        lda CIA1_TODM
        jsr bcd_bin
        sta bm_x
        lda CIA1_TODS
        jsr bcd_bin
        sta bm_xx
        lda CIA1_TOD10
        and #$0F
        sta bm_t
        lda #0
        sta bm_t+1
        ldx bm_x                ; + minutes x 600
        beq @s
:       lda bm_t
        clc
        adc #<600
        sta bm_t
        lda bm_t+1
        adc #>600
        sta bm_t+1
        dex
        bne :-
@s:     ldx bm_xx               ; + seconds x 10
        beq @r
:       lda bm_t
        clc
        adc #10
        sta bm_t
        bcc :+
        inc bm_t+1
:       dex
        bne :--
@r:     rts

; bcd_bin: A (BCD, 0-59) as binary
bcd_bin:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        tax
        pla
        and #$0F
        clc
:       dex
        bmi :+
        adc #10
        bne :-
:       rts

; ---------------------------------------------------------------------------
; The scroll bar (column 39, rows 5-20, as CHECKLIST's, KLANG's and
; Minibench's: docs/GUI.md, 0.14): the arrows scroll a line, the track a
; page, both repeating while held; the thumb is dragged. Scrolling does not
; move the cursor (the keys bring it back into view).

; sb_geom: sb_max (the highest top), sb_size, sb_room, sb_pos
sb_geom:
        lda #NTESTS-VIS
        sta sb_max
        lda #<(SB_TRACK*VIS)    ; the size: the track x the screen's
        sta dv                  ;  share of the list (at least 1)
        lda #>(SB_TRACK*VIS)
        sta dv+1
        lda #NTESTS
        jsr sb_div
        bne :+
        lda #1
:       sta sb_size
        lda #SB_TRACK
        sec
        sbc sb_size
        sta sb_room
        lda #0                  ; the place: room x top / max
        sta dv
        sta dv+1
        ldx sb_room
        beq @div
:       lda dv
        clc
        adc top
        sta dv
        bcc :+
        inc dv+1
:       dex
        bne :--
@div:   lda sb_max
        jsr sb_div
        cmp sb_room
        bcc :+
        lda sb_room
:       sta sb_pos
        rts

; sb_div: A = dv / A (the answer under 256)
sb_div: sta dvd2
        ldx #0
:       lda dv
        sec
        sbc dvd2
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

; sb_draw: the bar
sb_draw:
        jsr sb_geom
        ldx #0                  ; X: the row in the list
@row:   stx sb_li
        txa
        clc
        adc #T_ROW
        tax
        ldy #SB_COL
        jsr at
        ldx sb_li
        lda #CH_UP
        cpx #0
        beq @put
        lda #CH_DOWN
        cpx #VIS-1
        beq @put
        txa                     ; the track: the thumb where it is
        sec
        sbc #1
        sec
        sbc sb_pos
        cmp sb_size
        lda #CH_SB_TRACK
        bcs @put
        lda #CH_SB_THUMB
@put:   ldy #0
        sta (dp),y
        lda #COL_BTN
        sta (ep),y
        ldx sb_li
        inx
        cpx #VIS
        bne @row
        rts

; sb_click: (click) the button down on the bar's row A
sb_click:
        sec
        sbc #T_ROW
        tay
; sb_press: the button down on the bar, Y its row in the list
sb_press:
        lda #SB_DELAY
        sta sb_r
        tya
        bne :+
        lda #1                  ; the up arrow
        bne @go
:       cpy #VIS-1
        bne :+
        lda #2                  ; the down arrow
        bne @go
:       dey                     ; the track: above the thumb, below it,
        tya                     ;  on it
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
        sta sb_m
        rts
@go:    sta sb_m
        jmp sb_step

; sb_held: (tick) the button not newly pressed: held on the bar, it
; scrolls; let go, it stops. Carry clear
sb_held:
        lda sb_m
        beq @no
        lda mb_prev
        and #MB_LEFT
        bne :+
        sta sb_m                ; let go
        beq @no
:       jsr mouse_cell
        jsr sb_hold
@no:    clc
        rts

; sb_hold: each frame while the button is held after sb_press
sb_hold:
        lda sb_m
        cmp #5
        bne :+
        jmp sb_drag
:       dec sb_r
        bne @r
        lda #SB_REP
        sta sb_r
        lda sb_m                ; the track: until the thumb is there
        cmp #3
        bcc sb_step
        jsr sb_ptr
        bcc @r
        sec
        sbc sb_pos
        ldx sb_m
        cpx #4
        beq :+
        bcs @r                  ; (3: the pointer above the thumb)
        bcc sb_step
:       bcc @r                  ; (4: below it)
        cmp sb_size
        bcs sb_step
@r:     rts

; sb_step: a step of sb_m: 1 a line up, 2 down, 3 a page up, 4 down
sb_step:
        lda top
        ldx sb_m
        cpx #3
        bcs @page
        cpx #1
        bne @dn
        cmp #0
        beq @r
        sec
        sbc #1
        jmp sb_set
@dn:    cmp sb_max
        bcs @r
        clc
        adc #1
        jmp sb_set
@page:  bne @pdn
        sec
        sbc #VIS-1
        bcs sb_set
        lda #0
        beq sb_set
@pdn:   clc
        adc #VIS-1
        bcs :+
        cmp sb_max
        bcc sb_set
:       lda sb_max
        jmp sb_set
@r:     rts

; sb_set: the list's top = A (drawn again when it moved)
sb_set: cmp top
        beq :+
        sta top
        jmp draw_tests
:       rts

; sb_ptr: A = the pointer's cell in the track (carry set), or carry
; clear when it is not on it
sb_ptr: lda mc_row
        sec
        sbc #T_ROW+1
        bcc @no
        cmp #SB_TRACK
        bcs @no
        sec
        rts
@no:    clc
        rts

; sb_drag: the thumb follows the pointer (as far as it goes), the list
; with it
sb_drag:
        lda mc_row              ; the thumb's first cell: the pointer's
        sec                     ;  row less where it was taken
        sbc #T_ROW+1
        bcs :+
        lda #0
:       sec
        sbc sb_grab
        bcs :+
        lda #0
:       cmp sb_room
        bcc :+
        lda sb_room
:       sta sb_tt               ; top: the cell x max / room, the nearest
        lda #0
        sta dv
        sta dv+1
        ldx sb_tt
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
        beq :+
        lsr a
        clc
        adc dv
        sta dv
        bcc :+
        inc dv+1
:       lda sb_room
        beq :+
        jsr sb_div
        cmp sb_max
        bcc :++
:       lda sb_max
:       jmp sb_set

        .segment "CODE"

; ---------------------------------------------------------------------------
; The font: chars14_mac at $2000 (ishowspeed.cfg), where the VIC sees RAM
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $7C0
        .assert font = $2000, error, "the font must be at $2000"
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font
        .segment "CODE"

        .segment "BSS"
drive:     .res 1               ; the drive tested
ld_drive:  .res 1               ; the drive we came from (SPEED.RES)
nd:        .res 1
old_msg:   .res 1               ; MSGFLG as it was
old_cra:   .res 1               ; CIA 2's control registers as they were
old_crb:   .res 1
frame:     .res 1               ; frames (the IRQ counts)
clock:     .res 3               ; the CPU's cycles a second
perm:      .res 32              ; a drive's answer: 1 may write, 2 not
chk:       .res NTESTS          ; 1: checked
rmask:     .res NTESTS          ; 1: in this run
ra_n:      .res 1
cur:       .res 1               ; the cursor's test
running:   .res 1               ; (draw_test: the running row)
need:      .res 1               ; (run: N_ bits of the tests run)
made:      .res 1               ; the test files written in this run
wprot:     .res 1               ; 1: the drive will not write
wrote:     .res 1               ; 1: the test files to scratch
stopped:   .res 1               ; 1: RUN/STOP, or no drive
ti:        .res 1               ; the test running
ti3:       .res 1
nf_f:      .res 1
nf_bad:    .res 1               ; N_ bits: the test files that failed (run)
; a test's result while it runs
t_st:      .res 1
t_cyc:     .res 4
t_n:       .res 3               ; the bytes moved
t_x:       .res 2               ; files (a directory), the error's number
cyc:       .res 4               ; (t_stop)
; the results
res_st:    .res NTESTS
res_cyc:   .res NTESTS*4
res_n:     .res NTESTS*3
res_xl:    .res NTESTS
res_xh:    .res NTESTS
res_any:   .res 1               ; 1: something to save
res_dirty: .res 1               ; 1: not saved
; the drive and the disk
drv_txt:   .res DRV_MAX+2
drv_len:   .res 1
mr_ok:     .res 1               ; 0: any printable text a name
mr_p:      .res 1               ; printable characters at the start
mr_q:      .res 1
mr_x:      .res 1
bname:     .res NAME_MAX        ; the build (the disk's name)
blen:      .res 1
mrbuf:     .res 24
mr_n:      .res 1
stbuf:     .res 40
stlen:     .res 1
st_y:      .res 1
errbuf:    .res 40
errlen:    .res 1
cmdbuf:    .res 24
sc_n:      .res 1
sc_y:      .res 1
os_sa:     .res 1
rt_st:     .res 1
wt_a:      .res 1
wt_y:      .res 1
wt_x:      .res 1
reu_cmd:   .res 1
reu_i:     .res 1
pat:       .res 1
rp_free:   .res 2
rp_cyc:    .res 4
; the directory as it is read
ds_state:  .res 1
ds_link:   .res 1
ds_lines:  .res 2
ds_bytes:  .res 3
ds_free:   .res 2
ds_slot:   .res 1
ds_nlo:    .res 3
ds_nhi:    .res 3
ds_tlen:   .res 3
ds_txt:    .res 120
hdr_txt:   .res 40
hdr_len:   .res 1
last_nm:   .res NAME_MAX
last_len:  .res 1               ; (kl_line: last_nm, last_len together)
last_ty:   .res 1               ; its type: P, S, U
have_last: .res 1
first_nm:  .res NAME_MAX        ; the first file (OPEN FIRST by its name)
first_len: .res 1
first_ty:  .res 1
have_first: .res 1
kl_nm:     .res NAME_MAX        ; (kl_try: kl_nm, kl_len, kl_ty together)
kl_len:    .res 1
kl_ty:     .res 1
ds_keep:   .res 1               ; 1: dir_read looks at each line (kl_line)
kl_e:      .res 1
; numbers
m_a:       .res 4
m_b:       .res 3
ma8:       .res 8
d_n:       .res 8
d_d:       .res 4
d_r:       .res 5
dv_t:      .res 5
cr_x:      .res 1
dg:        .res 20
nb:        .res 24
nlen:      .res 1
; the results' lines
ln:        .res 80
ln_len:    .res 1
lc_y:      .res 1
wr_i:      .res 1
sr_drv:    .res 1
sn_t:      .res 1
wq_d:      .res 2
out_mem:   .res 1               ; 1: ln_out to the buffer (SEND)
sb_end:    .res 2
; the screen
cx:        .res 1
pcol:      .res 1
pc_y:      .res 1
dt_i:      .res 1
dr_i:      .res 1
bi:        .res 1
bcol:      .res 1
key:       .res 1
kcol:      .res 1
bar_key:   .res 40
mb_prev:   .res 1
msg_col:   .res 1
msg_t:     .res 1
msg_txt:   .res 40
md_p:      .res 2
md_n:      .res 1
md_y:      .res 1
md_i:      .res 1
; FIND, PATCH, REWRITE; what is known
top:       .res 1               ; the first test shown
is_ult:    .res 1               ; an Ultimate (uci_kind)
dkind:     .res 1               ; the drive's kind (K_...)
sk_i:      .res 1               ; the setup's row in speedknown.inc, $FF none
sk_x:      .res 1
ck_n:      .res 1               ; the tests checked by set_checks
kn_c:      .res 1
dh_x:      .res 1
fd_fmt:    .res 1               ; 1: fd_dt, fd_ds known (this run)
fd_have:   .res 1               ; 1: fd_t, fd_s known (this run)
fd_dt:     .res 1               ; the directory's first block
fd_ds:     .res 1
fd_t:      .res 1               ; SPEEDTEST.SEQ's first block
fd_s:      .res 1
fd_n:      .res 1               ; the entries looked at
fd_o:      .res 1               ; the entry's place in the block
fd_lt:     .res 1               ; the block's link
fd_ls:     .res 1
fe:        .res 19              ; an entry: type, track, sector, name
fe_y:      .res 1
fh_c:      .res 1
fh_b:      .res 1
bk_t:      .res 1               ; U1, U2's block
bk_s:      .res 1
fo_x:      .res 1
pt_x:      .res 1
cf_p:      .res 2
rb_n:      .res 2
rs_fdt:    .res 1               ; FIND DIR's answer, FIND OPEN's (shown)
rs_fds:    .res 1
rs_fot:    .res 1
rs_fos:    .res 1
nd_v:      .res 1
nd_f:      .res 1
tn_s:      .res 1
of_el:     .res 1               ; (t_ofirst: errlen before)
bmode:     .res 1               ; BM_ bits: t_start, t_stop by the TOD
bm_want:   .res 1               ; the BARE test's conditions
bm_spr:    .res 1               ; the sprites as they were
bm_cps:    .res 4               ; CIA 2's cycles in ten TOD tenths
bm_t0:     .res 2               ; the TOD at the start, tenths
bm_t:      .res 2
bm_i:      .res 1
bm_x:      .res 1
bm_xx:     .res 1
bm_a:      .res 1               ; (tod_start: A, X, Y kept)
bm_sx:     .res 1
bm_y:      .res 1
sb_max:    .res 1               ; the scroll bar: the highest top
sb_size:   .res 1               ;  the thumb's cells
sb_room:   .res 1               ;  the cells it can move
sb_pos:    .res 1               ;  its first cell in the track
sb_m:      .res 1               ;  held: 1-4 a step, 5 the thumb
sb_r:      .res 1               ;  frames to the next step
sb_grab:   .res 1
sb_tt:     .res 1
sb_li:     .res 1
dv:        .res 2
dvd2:      .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
        .segment "CODE"
        .assert __BSS_RUN__ >= TB_END && __BSS_RUN__ + (>__BSS_SIZE__+1)*256 <= $9F00, lderror, "the variables (cleared by the page): past TB, below $9F00 (Bench's place)"
