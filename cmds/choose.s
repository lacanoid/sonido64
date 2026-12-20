; ===========================================================================
; choose - choose a file, then print its path (the file chooser,
; common/chooser.inc; docs/GUI.md, Choosing a file), or give it back to
; the program that ran it through xdos64's swap (common/chooseswap.inc)
;
;   CHOOSE [DRIVE] [/S] [/X] [/T"TITLE"] [/M"MASK"]
;
; Prints the chosen file as it can be loaded, "/GAMES/:FOO",8 (the path
; from the directory it started in), or nothing when RUN/STOP cancels.
; /T the title (29 characters at most), /M a mask: types and endings,
; "S,U,.MD" (folders and disk images always shown). /S: the drive left
; in the chosen file's directory, the answer its name alone. /X: started by a
; program's choose_swap (sw_run), the answer in the exchange area (CS_ANS)
; instead of printed, no TV-off effect; and CHOOSE kept in the REU as the
; block "^" + its name, so xdos64 0.20's launcher brings it from there
; the next time, no disk (docs/XDOS.md, Programs loaded from the REU).
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"
ULT_XDOS = 1                    ; (xcall: rx_put, to stay in the REU)
        .include "ultapi.inc"
CS_NOCODE = 1                   ; (the answer's place, CS_ANS)
        .include "chooseswap.inc"
        .import __RODATA_RUN__, __RODATA_SIZE__
FILE_END = __RODATA_RUN__ + __RODATA_SIZE__     ; (the file's end)

SCREEN   = $0400
SPR_DATA = $3E00                ; the pointer (block $F8)
CIA1_PRA = $DC00                ; keyboard columns, joystick 2

.define CHOOSE_VERSION "0.29"

        .segment "ZEROPAGE"
ch_p:   .res 2
ch_q:   .res 2
ch_t:   .res 2
ch_c:   .res 2

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        prog_info "+PNCEIDAFKH #T"

        .segment "CODE"

VIC_MEMSETUP = $D018           ; the screen and character set's places

start:  lda #0
        sta xmode
        sta stay
        sta mask
        lda FA                  ; the current drive
        cmp #8
        bcs :+
        lda #8
:       sta ch_drive
        ldx #ch_tdef_end-ch_tdef ; the title: CHOOSE's
:       lda ch_tdef,x
        sta ch_t_title,x
        dex
        bpl :-
        lda BUF                 ; arguments? (a token: run from BASIC)
        bmi @go
        jsr args
        lda xmode               ; from choose_swap: kept in the REU
        beq @go
        jsr pin
@go:    jsr sys_init            ; what quit gives back (app.inc)
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set:
                                ;  the glyphs are drawn in it (in the
        and #$F1                ;  lower case set the close box's cross
        ora #$04                ;  is a V)
        sta VIC_MEMSETUP
        jsr chooser
        php
        lda xmode
        beq :+
        plp
        jsr answer              ; (the exchange area: no screen, no TV)
        jsr sys_back
        jmp @end
:       jsr sys_tvoff           ; the TV switched off (xdos64's fx_quit)
        jsr sys_back            ; the machine as it was (app.inc), a
        plp                     ;  clear screen for the answer
        bcc @ok
        lda ch_nodrv
        beq @end
        lda #<txt_nodrv
        ldy #>txt_nodrv
        jsr puts
        jmp @end
@ok:    lda #$22                ; "PATH",DRIVE
        jsr CHROUT
        ldy #0
:       cpy ch_olen
        beq :+
        lda ch_out,y
        jsr CHROUT
        iny
        bne :-
:       lda #$22
        jsr CHROUT
        lda #','
        jsr CHROUT
        ldx ch_drive
        lda #0
        jsr LINPRT
        lda #$0D
        jsr CHROUT
@end:   ldx qu_sp            ; (from any depth)
        txs
        rts

; args: the drive, /X, /T"TITLE", /M"MASK" from BUF + COUNT
args:   ldy COUNT
@sp:    lda BUF,y               ; skip spaces
        bne :+
        rts
:        cmp #' '
        bne :+
        iny
        bne @sp
:       cmp #'/'
        beq @opt
        lda #0                  ; a drive number
        sta num
@dig:   lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs @nd
        sta digit
        lda num                 ; num * 10 + digit
        asl a
        asl a
        adc num
        asl a
        adc digit
        sta num
        iny
        bne @dig
@nd:    lda num
        cmp #8
        bcc @skip
        cmp #31
        bcs @skip
        sta ch_drive
@skip:  lda BUF,y               ; the rest of the word
        beq @r
        cmp #' '
        beq @sp
        iny
        bne @skip
@opt:   iny
        lda BUF,y
        beq @r
        iny
        cmp #'X'
        bne :+
        inc xmode
        bne @skip
:       cmp #'S'
        bne :+
        inc stay
        bne @skip
:       cmp #'T'
        beq @tit
        cmp #'M'
        bne @skip
        jsr getval              ; the mask, a $00 after it
        ldx #0
:       cpx vl
        beq :+
        lda val,x
        sta mask,x
        inx
        bne :-
:       lda #0
        sta mask,x
        jmp @sp
@tit:   jsr getval              ; the title, padded to column 29
        ldx #0
:       lda #' '
        cpx vl
        bcs :+
        lda val,x
:       sta ch_t_title,x
        inx
        cpx #30
        bcc :--
        jmp @sp
@r:     rts

; getval: a value at BUF + Y, in quotes or to a space, to val (vl long, at
; most MASK_MAX); Y after it
getval: ldx #0
        lda BUF,y
        cmp #'"'
        bne @pl
        iny
@q:     lda BUF,y
        beq @e
        iny
        cmp #'"'
        beq @e
        jsr @st
        bcc @q
@pl:    lda BUF,y
        beq @e
        cmp #' '
        beq @e
        iny
        jsr @st
        bcc @pl
@e:     stx vl
        rts
@st:    cpx #MASK_MAX
        bcs :+
        sta val,x
        inx
:       clc
        rts

; pin: CHOOSE kept in the REU, as it was loaded ($0801 to its end), as the
; block "^" + its name (BUF up to COUNT): xdos64 0.20's xc_get finds it
; there (no xdos64, an older one, no REU, no room: not kept, no harm)
pin:    lda XSIG
        cmp #'X'
        bne @r
        lda XSIG+1
        cmp #'U'
        bne @r
        ldx COUNT
        beq @r
        cpx #16
        bcs @r
        lda #'^'
        sta rx_name
:       lda BUF-1,x
        sta rx_name,x
        dex
        bne :-
        ldx COUNT
        inx
        stx rx_nlen
        lda #<MEM_TPA
        sta rx_start
        lda #>MEM_TPA
        sta rx_start+1
        lda #<FILE_END
        sta rx_end
        lda #>FILE_END
        sta rx_end+1
        xcall "rx_put"
@r:     rts

; answer: the choice to the exchange area (chooseswap.inc's CS_ANS):
; carry set (cancelled, no drive), or too long: CS_LEN 0
answer: lda #0
        bcs @len
        lda ch_olen
        cmp #CS_MAX+1
        bcc :+
        lda #0
:       tax
        beq @len
:       lda ch_out-1,x
        sta CS_NAME-1,x
        dex
        bne :-
        ldx ch_sel
        lda ch_t1,x
        sta CS_TYPE
        lda ch_drive
        sta CS_DRV
        lda ch_olen
@len:   sta CS_LEN
        rts

; ch_mask: the entry just read (ch_n; chooser.inc, CH_MASK): carry set
; when the mask hides it. Folders, partitions and disk images are always
; kept; else a file whose type is a letter of the mask, or whose name
; ends as one of its ".XXX" items
ch_mask:
        lda mask
        beq @keep
        lda ch_sel              ; (ch_enterable looks at ch_sel)
        pha
        lda ch_n
        sta ch_sel
        jsr ch_enterable        ; (and ch_p, ch_len: its name)
        pla
        sta ch_sel
        bcc @keep
        ldy #0
@item:  sty mi
        lda mask,y
        cmp #'.'
        beq @ext
        ldx ch_n                ; a type: one letter
        cmp ch_t1,x
        bne @next
        lda mask+1,y
        beq @keep
        cmp #','
        beq @keep
@next:  lda mask,y              ; past the next comma
        beq @drop
        iny
        cmp #','
        bne @next
        beq @item
@ext:   iny                     ; the item's end
        lda mask,y
        beq :+
        cmp #','
        bne @ext
:       tya                     ; its length
        sec
        sbc mi
        sta ml
        lda ch_len              ; the name's last ml characters
        sec
        sbc ml
        bcc @nx
        sta mn
        ldx mi
@cmp:   ldy mn
        lda (ch_p),y
        cmp mask,x
        bne @nx
        inc mn
        inx
        lda mask,x
        beq @keep
        cmp #','
        bne @cmp
@keep:  clc
        rts
@nx:    ldy mi                  ; the next item
        jmp @next
@drop:  sec
        rts

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_TVOFF  = 1
APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent (past the BSS and the pointer)
        .include "app.inc"

; puts: print the text at A/Y ($00 at the end)
puts:   sta ch_t
        sty ch_t+1
        ldy #0
:       lda (ch_t),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       rts

txt_nodrv: .byte "?NO DRIVE", $0D, 0
ch_tdef: .byte "CHOOSE V", CHOOSE_VERSION, "                  DRIVE", 0
ch_tdef_end = * - 1
        .assert ch_tdef_end - ch_tdef = 35, error, "ch_tdef: DRIVE not at 35"

PORTS_WHEEL = 1                 ; the wheel scrolls the list
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (the chooser's)
PORTS_KEYS = 1                  ; its clicks, the wheel: events in KEYD
PORTS_BUSY = 1                  ; the busy cloud while it reads
        .include "ports.inc"
CH_MASK = 1                     ; (ch_mask, above)
CH_STAYV = stay                 ; (/S)
; (0.29) the directory through the file API (docs/FILEAPI.md): xdos64's
; files library, else the stub; fdir.inc's records
FS_FNLEN = FNLEN
FS_DIR  = 1
        .include "fstub.inc"
FC_NONE = fs_call
FC_DIR  = 1
        .include "fcall.inc"
FDR_NOTYPE = 1
FDR_BSS = 1
        .include "fdir.inc"
CH_FDIR = 1
CH_FFIND = 1
        .include "chooser.inc"

        .segment "BSS"
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
num:     .res 1
digit:   .res 1
xmode:   .res 1                 ; 1: /X, from choose_swap
stay:    .res 1                 ; 1: /S, the drive left in the file's directory
MASK_MAX = 40
vl:      .res 1                 ; (getval)
val:     .res MASK_MAX
mask:    .res MASK_MAX+1
mi:      .res 1                 ; (ch_mask)
ml:      .res 1
mn:      .res 1
ch_t_title: .res 36             ; the title bar's text ("DRIVE" at 30-34)
        .segment "CODE"
        .import __BSS_RUN__, __BSS_SIZE__
        .assert __BSS_RUN__ + __BSS_SIZE__ <= $4000 && SPR_DATA + 64 <= $4000, lderror, "CHOOSE /X: its memory past $3FFF (chooseswap.inc's callers keep only what is below)"
