; ===========================================================================
; languages - the programming languages in a list, each started from where it
; is (docs/INSTALL.md, One folder; docs/languages/LANGUAGES.md)
;
;   LANGUAGES       the list until Q
;
; CRSR up and down (or a click) choose, a letter the next name with it;
; RETURN (or S, a second click) starts the chosen one. It is looked for in:
;   1. home (run64's folder on a big drive): NAME.R64 there, else in its
;      folder APPS (make u64-install; the drive then goes into its examples,
;      SOURCES/NAME), else in the
;      disk image beside it, RUN64-LANG1.D81 or RUN64-LANG2.D81: gone into
;      with CD, as Bench does (the Ultimate's IEC drive, sd2iec)
;   2. drives 8-11, this program's own first: NAME.R64 in the directory they
;      are in
; Nowhere: the status line says which file or disk is needed. The language
; ends in the shell that ran LANGUAGES (its KEEP is left as it is).
; Q, C= + Q, RUN/STOP or the close box quits.
; ===========================================================================

        .include "sys.inc"
        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

        .macpack longbranch
.define LANGS_VERSION "0.01"

SCREEN  = $0400
COLRAM  = $D800
VIC_SP0X   = $D000              ; (ports.inc)
VIC_SP0Y   = $D001
VIC_SPXMSB = $D010
VIC_RASTER = $D012
VIC_SPYEXP = $D017
VIC_MEMSETUP = $D018
VIC_SPPRI  = $D01B
VIC_SPENA  = $D015
VIC_SPMC   = $D01C
VIC_SPXEXP = $D01D
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_SP0COL = $D027
CH_BLOCK = $A0                  ; a reversed space: the cell all colour
CIA1_PRA = $DC00                ; (ports.inc)
SPR_DATA = $3000                ; the pointer's sprite (ports.inc)
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_RETURN = $0D
KEY_DOWN = $11
KEY_UP   = $91
KEY_STOP = $03
BAR_ROW  = 1
LIST_ROW = 4                    ; the list's first row
STA_ROW  = 24
NAME_COL = 2
WHAT_COL = 13
N_LANG   = 10
LANG1_N  = 4                    ; the first four on the first disk
LF_CMD   = 15
SH_LF    = 14                   ; (there.inc)
CD_NO    = 13                   ; the disk's number in t_cd, t_ins, t_copy
INS_NO   = 17
COPY_NO  = 15

        .segment "ZEROPAGE"
cp:     .res 2
dp:     .res 2

        .segment "LOADADDR"
        .word $0801
        .include "languages.r64.inc"
        .segment "EXEHDR"
        prog_info "+PNCEIDGKHA #T"

        .segment "CODE"
start:  jsr sys_init            ; what quit gives back (app.inc)
        lda FA                  ; the drive it came from
        cmp #8
        bcs :+
        lda #8
:       sta mydrv
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #COL_INK            ; (the glyphs in reversed cells)
        sta VIC_BG0
        lda #0
        sta mb_prev
        sta NDX
        sta sel
        jsr mouse_init
        jsr mouse_irq_on        ; its IRQ: the pointer once a frame
        jsr draw_screen
        jsr draw_list
        ldx #t_help-t_msg
        jsr status

loop:   lda VIC_RASTER          ; once a frame
        cmp #250
        bne loop
:       lda VIC_RASTER
        cmp #250
        beq :-
        jsr GETIN
        bne :+
        jsr mouse               ; a click: as its key
        bcc loop
:       cmp #'Q'
        beq quit
        cmp #KEY_CBM_Q
        beq quit
        cmp #KEY_CLOSE
        beq quit
        cmp #KEY_STOP
        beq quit
        ldx sel
        cmp #KEY_DOWN
        bne :+
        inx
        cpx #N_LANG
        bcc @sel
        ldx #0                  ; (round)
        beq @sel
:       cmp #KEY_UP
        bne :+
        dex
        bpl @sel
        ldx #N_LANG-1
@sel:   stx sel
        jsr draw_list
        jmp loop
:       cmp #KEY_RETURN
        beq @go
        cmp #'S'                ; the button; SNOBOL by CRSR
        beq @go
        cmp #'A'
        bcc loop
        cmp #'Z'+1
        bcs loop
        sta tmp                 ; a letter: the next name with it
        ldy #N_LANG
@l:     inx
        cpx #N_LANG
        bcc :+
        ldx #0
:       lda l_name,x
        stx row
        tax
        lda t_names,x
        ldx row
        cmp tmp
        beq @sel
        dey
        bne @l
        jmp loop
@go:    jsr go                  ; (back: not found, said)
        jmp loop
quit:   jmp sys_quit

        .include "app.inc"

; ---------------------------------------------------------------------------
; Starting

; go: the chosen language looked for and started; back with the status line
; saying what is missing
go:     ldx #t_look-t_msg
        jsr status
        jsr pointer_wait
        jsr mk_name
        lda #0
        sta at_home
        lda HM_MARK             ; 1. home
        cmp #HM_SET
        bne @drv
        lda HM_DRV
        sta k_dev
        jsr cd_home
        bcs @drv
        inc at_home
        jsr sh_there            ; put there as a file
        jeq run
        jsr in_apps             ; in APPS: started from its examples' folder
        jeq run
        jsr mk_name
        jsr cd_home
        lda #<t_cd              ; CD:RUN64-LANG1.D81
        sta cp
        lda #>t_cd
        sta cp+1
        ldx #0
        ldy #0
:       lda (cp),y
        sta cbuf,x
        beq :+
        inx
        iny
        bne :-
:       jsr disk_no
        sta cbuf+CD_NO
        jsr command
        bcs @drv
        jsr sh_there
        jeq run
        jsr cd_home             ; (not in it: back)
@drv:   lda mydrv               ; 2. the drives
        jsr try
        jeq run
        lda #8
        sta dn
@d:     lda dn
        cmp mydrv
        beq :+
        jsr try
        jeq run
:       inc dn
        lda dn
        cmp #12
        bcc @d
        ldx #t_ins-t_msg        ; not found: what is needed
        lda at_home
        beq :+
        ldx #t_copy-t_msg
:       stx row
        jsr status
        jsr disk_no
        ora #$80
        ldx row
        cpx #t_ins-t_msg
        beq :+
        sta SCREEN+STA_ROW*40+1+COPY_NO
        rts
:       sta SCREEN+STA_ROW*40+1+INS_NO
        rts

; in_apps: "//RUN64/APPS/LANGS/:NAME.R64" in BUF: Z set when it is there, the
; drive then in SOURCES/NAME (or as near as there is), so DIR and LOAD show
; its examples
in_apps:
        ldy #0
@p:     lda BUF,y               ; (NAME.R64, set aside)
        sta nbuf,y
        iny
        cpy k_len
        bcc @p
        ldx #0
        lda #'/'
        sta BUF
        sta BUF+1
:       lda HM_PATH,x
        sta BUF+2,x
        inx
        cpx HM_LEN
        bcc :-
        ldy #0
:       lda t_apps,y
        beq :+
        sta BUF+2,x
        inx
        iny
        bne :-
:       ldy #0
:       lda nbuf,y
        sta BUF+2,x
        inx
        iny
        cpy k_len
        bcc :-
        inx
        inx
        stx k_len
        stx COUNT
        lda #0
        sta BUF,x
        jsr sh_there
        bne @r
        lda #<t_src
        ldx #>t_src
        jsr cd_in
        bcs @ok
        ldx sel
        lda l_file,x
        clc
        adc #<t_names
        ldx #>t_names
        bcc :+
        inx
:       jsr cd_in
@ok:    lda #0
@r:     rts

; try: NAME.R64 on drive A: Z set when it is there. A drive that does not
; answer is not opened
try:    sta k_dev
        lda #0
        sta STATUS
        lda k_dev
        jsr LISTEN
        lda #$FF
        jsr SECOND
        jsr UNLSN
        lda STATUS
        bmi @no
        jmp sh_there
@no:    lda #1
        rts

; mk_name: BUF = the chosen one's file, NAME.R64, k_len
mk_name:
        ldx sel
        lda l_file,x
        tax
        ldy #0
:       lda t_names,x
        beq :+
        sta BUF,y
        inx
        iny
        bne :-
:       ldx #0
:       lda t_r64,x
        sta BUF,y
        beq :+
        inx
        iny
        bne :-
:       sty k_len
        sty COUNT
        rts

; disk_no: A = "1" or "2", the disk with the chosen one
disk_no:
        lda sel
        cmp #LANG1_N
        lda #'1'
        bcc :+
        lda #'2'
:       rts

        .include "homecd.inc"        ; cd_home, cd_in

; command: cbuf (0 at its end) to k_dev's command channel, its answer read.
; Carry set: an error (20 on), or no drive
command:
        ldx #0
:       lda cbuf,x
        beq :+
        inx
        bne :-
:       txa
        ldx #<cbuf
        ldy #>cbuf
        jsr SETNAM
        lda #LF_CMD
        ldx k_dev
        tay
        jsr SETLFS
        jsr OPEN
        bcs @no
        ldx #LF_CMD
        jsr CHKIN
        bcs @no
        jsr CHRIN
        sta tmp
:       jsr CHRIN
        cmp #KEY_RETURN
        beq :+
        jsr READST
        beq :-
:       jsr CLRCHN
        lda #LF_CMD
        jsr CLOSE
        lda tmp
        cmp #'2'                ; (carry: 20 or more)
        rts
@no:    jsr CLRCHN
        lda #LF_CMD
        jsr CLOSE
        sec
        rts

; run: BUF (k_len, k_dev) started; its end is the shell's (as GETINFO's
; exec: docs/SHELL.md)
run:    jsr sys_back            ; the machine as BASIC knows it
        ldx #0                  ; "LOADING NAME"
:       lda t_load,x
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
        lda IERROR+1            ; xdos64's launcher, when READY is hooked
        cmp #>N_HOOK            ;  to it
        bne :+
        lda IERROR
        cmp #<N_HOOK
        bne :+
        jmp N_RUN
:       ldx #0                  ; else the tape buffer's
:       lda __LAUNCH_LOAD__,x
        sta __LAUNCH_RUN__,x
        inx
        cpx #<__LAUNCH_SIZE__
        bne :-
        lda IERROR+1
        cmp #>l_hook
        bne :+
        lda IERROR
        cmp #<l_hook
        beq @run
:       lda IERROR              ; (from BASIC: no shell; the drive's first
        sta k_old               ;  file after it)
        lda IERROR+1
        sta k_old+1
        lda #0
        sta k_shlen
        lda mydrv
        sta k_shdev
@run:   jmp l_run

; pointer_wait: no sprite over the bus; the next move shows it again
pointer_wait:
        lda #0
        sta mouse_on
        sta VIC_SPENA           ; (the IRQ goes on)
        rts

; ---------------------------------------------------------------------------
; The mouse and the screen

; mouse: a click on a row chooses it, on the chosen one starts it; on a
; button: its key; carry set, A the key
mouse:  jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @still
        inc mouse_on
        jsr pointer_on
@still: lda in_p1               ; pressed now, not before
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        sta tmp
        txa
        and tmp
        beq @no
        lda mouse_on
        beq @no
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       cmp #BAR_ROW
        bne @row
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        beq @no
        sec
        rts
@row:   sec                     ; a row of the list
        sbc #LIST_ROW
        bcc @no
        cmp #N_LANG
        bcs @no
        cmp sel
        beq @go
        sta sel
        jsr draw_list
@no:    clc
        rts
@go:    lda #KEY_RETURN
        sec
        rts

; draw_screen: paper; the title bar (the close box, the title, stripes),
; the button bar and the status line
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
        lda #COL_TITLE_ROM
        sta COLRAM,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #COL_CLOSE          ; the close box's own colour
        sta COLRAM
        lda #CH_BLOCK
        sta SCREEN+1
        lda #<(SCREEN+2)
        sta dp
        lda #>(SCREEN+2)
        sta dp+1
        ldx #t_title-t_msg
        jsr putm
        ldx #39
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ; (on to draw_bar)

; draw_bar: the button bar: ^ the next letter a key's, a space the paper
draw_bar:
        ldx #0                  ; X: the text, Y: the column
        ldy #0
        stx key
@n:     lda bar,x
        beq @rest
        inx
        cmp #'^'
        bne :+
        lda bar,x               ; ^X: the button's key is X
        sta key
        lda #COL_KEY
        sta kcol
        bne @n
:       cmp #' '
        bne :+
        lda #CH_BLOCK           ; between buttons: the paper, no key
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta key
        sta bar_key,y
        iny
        bne @n
:       jsr scr_rev
        sta SCREEN+BAR_ROW*40,y
        lda kcol                ; a key's letter, or the button
        bne :+
        lda #COL_BTN
:       sta COLRAM+BAR_ROW*40,y
        lda #0
        sta kcol
        lda key
        sta bar_key,y
        iny
        bne @n
@rest:  lda #CH_BLOCK           ; the rest of the row: paper
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta bar_key,y
        iny
        cpy #40
        bcc @rest
        rts

; draw_list: a row each: the name, what it is; the chosen one in COL_SEL
draw_list:
        ldx #0
@row:   stx row
        txa
        clc
        adc #LIST_ROW
        jsr row_at
        lda dp+1                ; its colour
        pha
        clc
        adc #>(COLRAM-SCREEN)
        sta dp+1
        lda #COL_PAPER
        ldx row
        cpx sel
        bne :+
        lda #COL_SEL
:       ldy #39
:       sta (dp),y
        dey
        bpl :-
        pla
        sta dp+1
        lda l_name,x
        ldy #NAME_COL
        jsr put_n
        ldx row
        lda w_lo,x
        sta cp
        lda w_hi,x
        sta cp+1
        lda dp
        clc
        adc #WHAT_COL
        sta dp
        bcc :+
        inc dp+1
:       ldy #0
:       lda (cp),y
        beq :+
        jsr scr_rev
        sta (dp),y
        iny
        bne :-
:       ldx row
        inx
        cpx #N_LANG
        bcc @row
        rts

; put_n: the text at t_names + A at dp + Y
put_n:  tax
:       lda t_names,x
        beq :+
        jsr scr_rev
        sta (dp),y
        inx
        iny
        bne :-
:       rts

; row_at: dp = the screen's row A
row_at: sta dp
        asl a
        asl a
        adc dp                  ; x 5
        asl a
        asl a                   ; x 20 (24 at most: 480)
        sta dp
        lda #0
        rol a
        asl dp
        rol a
        clc
        adc #>SCREEN
        sta dp+1
        rts

; status: the text at t_msg + X on the status line
status: ldy #39
        lda #CH_BLOCK
:       sta SCREEN+STA_ROW*40,y
        dey
        bpl :-
        lda #<(SCREEN+STA_ROW*40+1)
        sta dp
        lda #>(SCREEN+STA_ROW*40+1)
        sta dp+1
        ; (on to putm)

; putm: the text at t_msg + X ($00 at its end) on the screen at dp,
; reversed (the cell the colour RAM's)
putm:   ldy #0
:       lda t_msg,x
        beq :+
        jsr scr_rev
        sta (dp),y
        inx
        iny
        bne :-
:       rts

; scr_rev: ASCII to a reversed screen code
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_OWN = 1               ;  (mouse_irq_on: its raster IRQ)
        .include "ports.inc"
        .include "there.inc"
HM_NOCODE = 1
        .include "home.inc"
LAUNCH_ONLY = 1
        .include "launcher.inc"

        .segment "RODATA"
bar:    .byte " ^START ^QUIT", 0
t_msg:
t_title: .byte "LANGUAGES  V", LANGS_VERSION, " ", 0
t_help:  .byte "CRSR CHOOSES, RETURN STARTS", 0
t_look:  .byte "LOOKING FOR IT", 0
t_ins:   .byte "PUT THE DISK LANG1 IN A DRIVE", 0
t_copy:  .byte "COPY RUN64-LANG1.D81 BESIDE RUN64", 0
        .assert * - t_msg <= 256, error, "putm: the texts in 256 bytes"

t_cd:   .byte "CD:RUN64-LANG1.D81", 0
t_r64:  .byte ".R64", 0
t_apps: .byte "APPS/LANGS/:", 0
t_src:  .byte "SOURCES", 0
t_load: .byte "LOADING ", 0

; the languages: the name, the file's (.R64), what it is
.macro name l, s
l:      .byte s, 0
.endmacro
t_names:
        name n0, "FORTRAN"
        name n1, "COBOL"
        name n2, "XBASE"
        name n3, "CBASIC"
        name n4, "APL"
        name n5, "ALJABR"
        name n6, "FORTH"
        name n7, "SNOBOL"
        name n8, "PROLOG"
        name n9, "MASM64"
        .assert * - t_names <= 256, error, "the names in 256 bytes"
l_name:
l_file: .byte n0-t_names, n1-t_names, n2-t_names, n3-t_names, n4-t_names
        .byte n5-t_names, n6-t_names, n7-t_names, n8-t_names, n9-t_names
w_lo:   .byte <w0, <w1, <w2, <w3, <w4, <w5, <w6, <w7, <w8, <w9
w_hi:   .byte >w0, >w1, >w2, >w3, >w4, >w5, >w6, >w7, >w8, >w9
w0:     .byte "NUMBERS AND FORMULAS", 0
w1:     .byte "RECORDS AND REPORTS", 0
w2:     .byte "DATABASES", 0
w3:     .byte "BASIC, COMPILED: FAST", 0
w4:     .byte "TABLES, IN FEW SIGNS", 0
w5:     .byte "ALGEBRA, A WORKSHEET", 0
w6:     .byte "SMALL AND CLOSE; LOGO", 0
w7:     .byte "TEXTS AND PATTERNS", 0
w8:     .byte "FACTS AND RULES", 0
w9:     .byte "MACHINE CODE", 0

        .segment "BSS"
mydrv:   .res 1                 ; the drive LANGUAGES came from
sel:     .res 1                 ; the chosen one
row:     .res 1
dn:      .res 1
nbuf:    .res 16                ; (in_apps)
at_home: .res 1                 ; 1: home is there
hm_y:    .res 1
sh_t:    .res 1                 ; (there.inc)
cbuf:    .res 32
tmp:     .res 2
key:     .res 1
kcol:    .res 1
mb_prev: .res 1                 ; the button, as last seen
bar_key: .res 40                ; the key of the button in each column
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
