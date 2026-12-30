; ===========================================================================
; getinfo - Bench's GET INFO...: what a file is (docs/MINIBENCH.md, The
; file menu). Not INFO, the shell's command that tells about the machine.
;
;   GETINFO "NAME",T [/Dn]   the file NAME (T its type: P, S, U) on drive
;                            n, else on the drive GETINFO was loaded from
;
; Bench runs it from its menu (as it runs txed64 for EDIT) and it comes
; back to Bench. A window in the mac64 skin (chars14_mac): the name, what
; it is (an app, a program, a document), its type and blocks (its
; directory entry, "$:NAME"); for a program its letters in words (what it
; can do, what it needs, the memory it writes: docs/SYS.md, The letters),
; the documents it opens and its resource lines (its REMX lines, read
; from its first blocks; an .APP's lines); for a document the app that
; opens it and the others that would (-APPS from GETINFO's own drive, as
; Bench reads it, with Bench's built-in rules). OPEN (O) opens it as
; that app would or runs the program, through the launcher; OK (RETURN,
; SPACE, RUN/STOP, the back arrow, the close box) back to Bench.
; ===========================================================================

        .include "sys.inc"
        .macpack longbranch
        .import __BSS_RUN__, __BSS_SIZE__
        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__
        .import __FONT_LOAD__, __FONT_RUN__
        .include "proginfo.inc"
ULT_XDOS = 0                    ; (ultapi.inc: xcall)
        .include "ultapi.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md)
        .include "font.inc"

.define GI_VERSION "0.09"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_IRR    = $D019
VIC_IMR    = $D01A
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_PRA   = $DC00
CIA1_ICR   = $DC0D
SPR_DATA   = $3700              ; the pointer's sprite (ports.inc)
VIC_FONT   = $1E                ; the screen at $0400, the font at $3800
CH_BLOCK   = $A0
IRQ_LINE   = 251

FILE_BUF = $4000                ; the file's first bytes (FB_MAX)
        .assert <FILE_BUF = 0, error, "lmap: FILE_BUF's places in a byte"
FB_MAX   = $0800
APPS_BUF = $4800                ; -APPS, LOADed (to $6FFF at most)
APPS_MAX = $6F00
S1_BUF   = $6F00                ; the file's first block (sector1.inc)
S1_NAME  = fname

KEY_RETURN = $0D
KEY_STOP   = $03
KEY_LARR   = $5F
KEY_CBM_Q  = $AB
KEY_CLOSE  = $FF                ; (the close box)
KEY_OPEN   = 'O'
KEY_APPLY  = 'A'
KEY_CRSR_D = $11
KEY_CRSR_U = $91
KEY_CRSR_R = $1D
KEY_CRSR_L = $9D
APPLY_COL  = 17                 ; " APPLY ": columns 17-23
MAXTG      = 40                 ; the letters' toggles at most

BTN_ROW  = 23
STA_ROW  = 24
VCOL     = 10                   ; the values' column
NAME_MAX = 26
MAXRL    = 12                   ; resource lines kept
MAXAP    = 6                    ; apps that claim a document
TOK_SYS  = $9E
TOK_REM  = $8F

        .segment "ZEROPAGE"     ; $22-$29 (text.inc's)
scr:    .res 2
colp:   .res 2
ptr:    .res 2
ptr3:   .res 2
        .segment "ZPX": zeropage ; $57-$5C
lp:     .res 2                  ; a line being read
wp:     .res 2                  ; a word being written
ap:     .res 2

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIDAGKH #T"

        .segment "CODE"

start:  lda #<__BSS_RUN__       ; the variables 0
        sta ptr
        lda #>__BSS_RUN__
        sta ptr+1
        ldx #>__BSS_SIZE__+1
        ldy #0
        tya
:       sta (ptr),y
        iny
        bne :-
        inc ptr+1
        dex
        bne :-
        jsr sys_init
        lda #$FF                ; (no letter at the cursor)
        sta tg_cur
        jsr take_args
        lda FA
        cmp #8
        bcs :+
        lda #8
:       sta mydrv
        sta fdrv
        lda adrive
        beq :+
        sta fdrv
:       ldx #8                  ; the font to $3800, from its end down
        lda #<(__FONT_LOAD__+$700)
        sta ptr
        lda #>(__FONT_LOAD__+$700)
        sta ptr+1
        lda #<(__FONT_RUN__+$700)
        sta ptr3
        lda #>(__FONT_RUN__+$700)
        sta ptr3+1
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
        lda #$80
        sta MODE
        lda #0
        sta NDX
        sta VIC_SPREN
        lda #VIC_FONT
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda #COL_FRAME
        sta VIC_BORDER
        jsr irq_on
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        jsr draw_frame
        lda #<t_reading
        ldx #>t_reading
        jsr status
        lda flen
        beq @none
        jsr gather
        jsr draw_info
        lda #<t_keys
        ldx #>t_keys
        jsr status
        jmp loop
@none:  lda #<t_noarg
        ldx #>t_noarg
        jsr status

loop:   jsr tick
        bcc :+
        jsr click
:       jsr GETIN
        beq loop
        jsr do_key
        jmp loop

do_key: cmp #KEY_OPEN
        bne :+
        jmp k_open
:       cmp #KEY_APPLY
        bne :+
        jmp k_apply
:       cmp #KEY_CRSR_R
        jeq k_next
        cmp #KEY_CRSR_D
        jeq k_next
        cmp #KEY_CRSR_L
        jeq k_prev
        cmp #KEY_CRSR_U
        jeq k_prev
        cmp #' '
        bne :+
        ldx tg_cur              ; SPACE: the toggle at the cursor
        bmi k_ok
        jmp tg_flip
:       cmp #KEY_RETURN
        beq k_ok
        cmp #KEY_STOP
        beq k_ok
        cmp #KEY_LARR
        beq k_ok
        cmp #KEY_CBM_Q
        beq k_ok
        cmp #KEY_CLOSE
        beq k_ok
        rts
; k_ok: back to Bench (READY: the launcher's hook brings it)
k_ok:   jmp sys_quit

; click: a button pressed at mc_row, mc_col (the left one)
click:  lda mc_btn
        cmp #MB_LEFT
        bne @r
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @r
        beq k_ok
:       cmp #BTN_ROW
        beq :+
        jsr tg_hit              ; a letter's toggle
        bcc @r
        stx tg_cur
        jmp tg_flip
:       lda mc_col
        cmp #6
        bcs :+
        jmp k_open              ; " OPEN ": columns 0-5
:       cmp #APPLY_COL
        bcc @r
        cmp #APPLY_COL+7
        bcs :+
        jmp k_apply             ; " APPLY "
:       cmp #36
        bcs k_ok                ; " OK ": columns 36-39
@r:     rts

; ---------------------------------------------------------------------------
; What the file is: read

gather: jsr rd_dir
        jsr rd_apps
        lda ftype
        cmp #'P'
        bne @apps
        jsr rd_file
        lda FILE_BUF            ; machine code (not at a BASIC's start):
        ldx FILE_BUF+1          ;  no lines to read
        jsr la_name
        cmp #<la_ml
        bne :+
        cpx #>la_ml
        beq @apps
:       jsr scan_file
@apps:  jsr scan_apps
        lda kind
        cmp #K_DOC
        bne :+
        jsr builtin             ; (no app in -APPS: Bench's own rules)
:       rts

; rd_dir: the file's directory entry ("$:NAME"): dblk (its blocks),
; dtyp (its type, 3 letters), dlock ("<"), dfound
rd_dir: ldx #0
        lda #'$'
        sta cbuf
        lda #':'
        sta cbuf+1
:       lda fname,x
        sta cbuf+2,x
        inx
        cpx flen
        bne :-
        txa
        clc
        adc #2
        ldx #<cbuf
        ldy #>cbuf
        jsr SETNAM
        jsr open2
        bcs @x
        jsr getb                ; the address
        jsr getb
        lda #0
        sta lnum
@ln:    jsr getb                ; the link: 0 at the end
        sta ptr
        jsr getb
        ora ptr
        beq @x
        lda st
        bne @x
        jsr getb
        sta lblk
        jsr getb
        sta lblk+1
        ldx #0
:       jsr getb
        beq :+
        cpx #60
        bcs :-
        sta cbuf,x
        inx
        ldy st
        beq :-
:       stx clen
        lda lnum
        inc lnum
        cmp #1                  ; the second line: the file (or BLOCKS
        bne @nx                 ;  FREE, when it is not there)
        jsr de_parse
@nx:    lda st
        beq @ln
@x:     jmp close2

; de_parse: the entry in cbuf (clen): the type after the name's quotes
de_parse:
        ldx #0
:       cpx clen
        bcs @r
        lda cbuf,x
        inx
        cmp #'"'
        bne :-
:       cpx clen                ; the closing quote
        bcs @r
        lda cbuf,x
        inx
        cmp #'"'
        bne :-
:       cpx clen                ; spaces, "*"
        bcs @r
        lda cbuf,x
        cmp #' '
        beq @sk
        cmp #'*'
        bne :+
@sk:    inx
        bne :-
:       ldy #0
:       lda cbuf,x
        sta dtyp,y
        inx
        iny
        cpy #3
        bne :-
        lda cbuf,x
        sta dlock
        lda lblk
        sta dblk
        lda lblk+1
        sta dblk+1
        inc dfound
@r:     rts

; rd_apps: -APPS from GETINFO's drive (Bench's home: //:-APPS), LOADed
; at APPS_BUF; apend its end (0: none)
rd_apps:
        lda #t_apps_n
        ldx #<t_apps
        ldy #>t_apps
        jsr hm_name
        jsr SETNAM
        lda #1
        ldx mydrv
        ldy #0
        jsr SETLFS
        lda #0
        ldx #<APPS_BUF
        ldy #>APPS_BUF
        jsr LOAD
        bcs :+
        cpy #>APPS_MAX
        bcs :+
        stx apend
        sty apend+1
:       jmp rd_status

; rd_file: a program's first bytes (up to FB_MAX) at FILE_BUF; fbend
rd_file:
        lda flen
        ldx #<fname
        ldy #>fname
        jsr SETNAM
        jsr open2
        bcs @x
        lda #<FILE_BUF
        sta ptr
        lda #>FILE_BUF
        sta ptr+1
@b:     jsr getb
        ldx st
        cpx #$40                ; (the end: the last byte is one)
        beq :+
        cpx #0
        bne @x
:       ldy #0
        sta (ptr),y
        inc ptr
        bne :+
        inc ptr+1
:       lda ptr+1
        cmp #>(FILE_BUF+FB_MAX)
        bcs @x
        lda st
        beq @b
@x:     lda ptr
        sta fbend
        lda ptr+1
        sta fbend+1
        jmp close2

; open2: file 2 on fdrv, secondary 0 (a program's bytes; a listing)
open2:  jsr CLALL
        lda #2
        ldx fdrv
        ldy #0
        jsr SETLFS
        jsr OPEN
        bcs :+
        ldx #2
        jsr CHKIN
:       rts
close2: jsr CLRCHN
        lda #2
        jsr CLOSE
        lda fdrv
        sta stdrv
        jmp rd_st
rd_status:
        lda mydrv
        sta stdrv
; rd_st: the drive stdrv's answer read (so its LED stops), not shown
rd_st:  lda #0
        jsr SETNAM
        lda #15
        ldx stdrv
        tay
        jsr SETLFS
        jsr OPEN
        bcs :+
        ldx #15
        jsr CHKIN
        bcs :+
@l:     jsr CHRIN
        cmp #KEY_RETURN
        beq :+
        jsr READST
        beq @l
:       jsr CLRCHN
        lda #15
        jmp CLOSE

; getb: A the next byte (Z set when 0); st its status
getb:   jsr CHRIN
        pha
        jsr READST
        sta st
        pla
        rts

; scan_file: a program's lines (FILE_BUF): SYS (a program), its REMX
; lines (an .APP's plain lines) kept as resource lines; the letters from
; them (+ ! #), else from PI after BASIC's end; the kinds it opens (. ,)
K_PRG  = 1                      ; kind: a program
K_APP  = 2                      ;  an app (NAME.R64, or one with lines)
K_APPF = 3                      ;  a program file (NAME.APP)
K_DOC  = 4                      ;  a document
scan_file:
        lda #<(FILE_BUF+2)
        sta lp
        lda #>(FILE_BUF+2)
        sta lp+1
@ln:    jsr lp_end              ; (past what was read: the end)
        bcs @r
        ldy #0
        lda (lp),y
        iny
        ora (lp),y
        beq @pi                 ; BASIC's end: PI and the letters after
        ldy #4                  ; the text
        lda (lp),y
        cmp #TOK_SYS
        bne :+
        inc has_sys
        bne @nx
:       cmp #TOK_REM
        bne @pl
        iny
        lda (lp),y
        cmp #'X'
        beq :+
        cmp #'+'                ; REM+... (the letters before 0.60's REMX)
        beq @rl
        cmp #'!'
        beq @rl
        cmp #'#'
        beq @rl
        bne @nx
:       ldy #7                  ; (REM X and its space)
        bne @rl
@pl:    cmp #$80                ; another token: not a resource line
        bcs @nx
@rl:    jsr rl_add
@nx:    ldy #4                  ; the next line: past this one's 0
:       lda (lp),y
        beq :+
        iny
        bne :-
:       iny
        tya
        clc
        adc lp
        sta lp
        bcc @ln
        inc lp+1
        bne @ln
@pi:    ldy #2                  ; PI and its letters
        lda (lp),y
        cmp #'P'
        bne @r
        iny
        lda (lp),y
        cmp #'I'
        bne @r
        lda lp
        clc
        adc #4
        tax
        lda lp+1
        adc #0
        tay
        txa
        ldx nlet                ; letters from the lines: those (the PI
        bne pi_pair             ;  block switched with them when the same)
        jmp let_add
@r:     rts

; pi_pair: A/Y the PI block's letters; pi_d set when they are the first
; letters line's, both in the file's first block
pi_pair:
        cpy #>FILE_BUF
        bne @r
        sta pi_off
        lda lmap
        cmp #$FF
        beq @r
        sta l1_off
        ldy #0
        ldx l1_off
@c:     cpx #254
        bcs @r
        lda pi_off
        sty gi_t
        clc
        adc gi_t
        bcs @r
        cmp #254
        bcs @r
        sty gi_y
        tay
        lda FILE_BUF,y
        ldy gi_y
        cmp FILE_BUF,x
        bne @r
        cmp #0
        beq @ok
        inx
        iny
        bne @c
@ok:    lda #1
        sta pi_d
@r:     rts

; lp_end: carry set when lp is past the bytes read (fbend - 4)
lp_end: lda lp
        clc
        adc #4
        tax
        lda lp+1
        adc #0
        cmp fbend+1
        bne :+
        cpx fbend
:       rts

; rl_add: a resource line, its text at lp + Y: kept; + ! # its letters,
; . , the kinds it opens
rl_add: tya
        clc
        adc lp
        tax
        lda lp+1
        adc #0
        tay
        txa
        ldx nrl
        cpx #MAXRL
        bcs :+
        sta rl_lo,x
        pha
        tya
        sta rl_hi,x
        pla
        inc nrl
:       sta wp                  ; (A/Y the text)
        sty wp+1
        ldy #0
        lda (wp),y
        cmp #'+'
        beq @let
        cmp #'!'
        beq @let
        cmp #'#'
        beq @let
        cmp #'.'
        beq @op
        cmp #','
        beq @op
        rts
@let:   lda wp
        ldy wp+1
        jmp let_add
@op:    lda wp
        ldy wp+1
        jmp ops_add

; let_add: the letters A/Y (to a 0) after those kept (a space between);
; lmap each one's place in FILE_BUF when in the file's first block
let_add:
        ldx #$FF
        cpy #>FILE_BUF
        bne :+
        cmp #254
        bcs :+
        tax
:       stx lbase
        ldx #<lets
        stx ap
        ldx #>lets
        stx ap+1
        ldx nlet
        stx gi_x
        jsr buf_add
        stx nlet
        ldy gi_x                ; (the space between: no place)
        beq @m
        lda #$FF
        sta lmap,y
        iny
@m:     cpy nlet
        bcs @r
        lda lbase
        cmp #254
        bcc :+
        lda #$FF
        sta lbase
:       sta lmap,y
        cmp #$FF
        beq :+
        inc lbase
:       iny
        bne @m
@r:     rts
; ops_add: the kinds A/Y (".MID .TXT ,S") after those kept
ops_add:
        ldx #<ops
        stx ap
        ldx #>ops
        stx ap+1
        ldx nops
        jsr buf_add
        stx nops
        rts
; buf_add: text A/Y (to a 0) into the buffer ap at X (up to 63), a space
; before it when X is not 0; X its new length
buf_add:
        sta wp
        sty wp+1
        txa
        tay
        beq :+
        lda #' '
        sta (ap),y
        iny
:       ldx #0
@c:     stx gi_t
        ldx #0
        cpy #63
        bcs @e
        sty gi_y
        ldy gi_t
        lda (wp),y
        ldy gi_y
        cmp #0
        beq @e
        sta (ap),y
        iny
        ldx gi_t
        inx
        bne @c
@e:     lda #0
        sta (ap),y
        tya
        tax
        rts

; scan_apps: -APPS's lines. Its own entry (a ^ line naming the file):
; its letters and kinds when the file gave none. A document: the apps
; that claim it (an override "=.EXT spec" first, then its extension, then
; its type when not a PRG), each once, in ap_spec (pointers to their
; specs), the opener first
scan_apps:
        lda ftype               ; what it is
        ldx #K_PRG
        cmp #'P'
        beq :+
        ldx #K_DOC
:       stx kind
        cpx #K_PRG
        bne @k
        lda #<e_r64
        ldx #>e_r64
        jsr ends
        bcc :+
        lda #K_APP
        sta kind
:       lda #<e_app
        ldx #>e_app
        jsr ends
        bcc :+
        lda #K_APPF
        sta kind
:       lda kind
        cmp #K_PRG
        bne @k
        lda nrl                 ; resource lines: an app too
        beq @k
        lda #K_APP
        sta kind
@k:     lda apend+1
        bne :+
        rts
:       lda #<APPS_BUF          ; (LOADed: no address before it)
        sta lp
        lda #>APPS_BUF
        sta lp+1
        lda #0
        sta me
@ln:    ldy #0
        lda (lp),y
        iny
        ora (lp),y
        bne :+
        jmp @end
:       ldy #4
        lda (lp),y
        cmp #TOK_REM
        jne @nx
        lda lp                  ; the text: wp
        clc
        adc #7
        sta wp
        lda lp+1
        adc #0
        sta wp+1
        ldy #0
        lda (wp),y
        cmp #'^'
        bne :+
        jsr ap_hat
        jmp @nx
:       cmp #'='
        bne @own
        iny
        lda (wp),y
        cmp #'.'
        beq @ov
        cmp #','
        jne @nx
@ov:    lda #3                  ; an override: the kind, its app's spec
        sta cls
        lda wp
        clc
        adc #1
        sta ptr3
        lda wp+1
        adc #0
        sta ptr3+1
        jsr kind_fits
        jcc @nx
        ldy #0                  ; the spec after the space
:       iny
        lda (wp),y
        beq @nx
        cmp #' '
        bne :-
        iny
        tya
        clc
        adc wp
        tax
        lda wp+1
        adc #0
        tay
        txa
        jsr ap_claim
        jmp @nx
@own:   ldx me                  ; its own entry: its letters, kinds
        beq @doc
        cmp #'+'
        beq @ml
        cmp #'!'
        beq @ml
        cmp #'#'
        beq @ml
        cmp #'.'
        beq @mo
        cmp #','
        bne @doc
@mo:    lda had_ops
        bne @doc
        lda wp
        ldy wp+1
        jsr ops_add
        jmp @doc
@ml:    lda had_let
        bne @nx
        lda wp
        ldy wp+1
        jsr let_add
        jmp @nx
@doc:   ldy #0                  ; a kind this app claims: the document?
        lda (wp),y
        cmp #'.'
        beq :+
        cmp #','
        bne @nx
:       lda kind
        cmp #K_DOC
        bne @nx
        lda wp
        sta ptr3
        lda wp+1
        sta ptr3+1
        lda #2
        sta cls
        jsr kind_fits
        bcc @nx
        lda cur
        ldy cur+1
        beq @nx                 ; (no ^ line yet)
        jsr ap_claim
@nx:    ldy #4                  ; past the line's 0
:       lda (lp),y
        beq :+
        iny
        bne :-
:       iny
        tya
        clc
        adc lp
        sta lp
        bcc :+
        inc lp+1
:       lda lp+1                ; (inside what was loaded)
        cmp apend+1
        bcc :+
        lda lp
        cmp apend
        bcs @end
:       jmp @ln
@end:   rts

; ap_hat: a ^ line (wp): the app's spec (after the ^) in cur; me when its
; name is the file's
ap_hat: lda wp
        clc
        adc #1
        sta cur
        lda wp+1
        adc #0
        sta cur+1
        lda nlet
        sta had_let
        lda nops
        sta had_ops
        lda cur
        ldy cur+1
        jsr spec_name           ; ptr: its name (after the last ":")
        ldy #0
:       lda (ptr),y
        jsr fold
        sta gi_t
        cpy flen
        beq @e
        lda fname,y
        jsr fold
        cmp gi_t
        bne @no
        iny
        bne :-
@e:     lda gi_t                ; the whole name
        bne @no
        lda #1
        .byte $2C
@no:    lda #0
        sta me
        rts

; kind_fits: carry set when the kind at ptr3 (".TXT" or ",S", to a 0 or
; a space) fits the file: its name's end, or its type (not a PRG's; cls
; then 1)
kind_fits:
        ldy #0
        lda (ptr3),y
        cmp #','
        bne @ext
        lda ftype
        cmp #'P'
        beq @no
        iny
        lda (ptr3),y
        cmp ftype
        bne @no
        dec cls                 ; (a type: below an extension)
        sec
        rts
@ext:   ldy #0                  ; its length
:       iny
        lda (ptr3),y
        beq :+
        cmp #' '
        bne :-
:       sty gi_t
        lda flen
        sec
        sbc gi_t
        bcc @no
        tax
        ldy #0
:       lda (ptr3),y
        jsr fold
        sta gi_y
        lda fname,x
        jsr fold
        cmp gi_y
        bne @no
        inx
        iny
        cpy gi_t
        bne :-
        sec
        rts
@no:    clc
        rts

; ap_claim: the app whose spec is at A/Y claims the document, in class
; cls (3 an override, 2 the extension, 1 the type): kept once, in its
; best class
ap_claim:
        sta wp
        sty wp+1
        ldx #0
@f:     cpx nap
        beq @new
        lda ap_lo,x             ; the same spec?
        sta ptr
        lda ap_hi,x
        sta ptr+1
        ldy #0
:       lda (ptr),y
        cmp (wp),y
        bne @nx
        cmp #0
        beq @same
        cmp #' '
        beq @same
        iny
        bne :-
@same:  lda cls
        cmp ap_cl,x
        bcc :+
        sta ap_cl,x
:       rts
@nx:    inx
        bne @f
@new:   cpx #MAXAP
        bcs :+
        lda wp
        sta ap_lo,x
        lda wp+1
        sta ap_hi,x
        lda cls
        sta ap_cl,x
        inc nap
:       rts

; builtin: a document no app in -APPS claims: Bench's own rules (.MID in
; MIDIPLAY, .SN64 and .SON64 in KLING, SEQ and USR in TXED64)
builtin:
        lda nap
        bne @r
        lda #1
        sta cls
        lda #<e_mid
        ldx #>e_mid
        jsr ends
        bcc :+
        lda #<s_mid
        ldy #>s_mid
        jmp ap_claim
:       lda ftype
        cmp #'P'
        beq @r
        lda #<e_sn64
        ldx #>e_sn64
        jsr ends
        bcs @son
        lda #<e_son64
        ldx #>e_son64
        jsr ends
        bcs @son
        lda #<s_txed
        ldy #>s_txed
        jmp ap_claim
@son:   lda #<s_son
        ldy #>s_son
        jmp ap_claim
@r:     rts

; ends: carry set when the file's name ends in the text A/X (to a 0)
ends:   sta ptr3
        stx ptr3+1
        lda #2
        sta cls
        jsr kind_fits
        php
        lda #1
        sta cls
        plp
        rts

; opener: X the app that opens the document (the best class, the first
; of it); carry clear: none
opener: lda nap
        beq @no
        ldx #0
        ldy #0                  ; (the best so far)
@l:     lda ap_cl,x
        cmp ap_cl,y
        bcc :+
        beq :+
        txa
        tay
:       inx
        cpx nap
        bne @l
        tya
        tax
        sec
        rts
@no:    clc
        rts

; spec_name: A/Y a spec ("*://:READ.R64") -> ptr its name (after its last
; ":" or "/")
spec_name:
        sta ptr
        sty ptr+1
        ldy #0
        sty gi_t
:       lda (ptr),y
        beq :+
        cmp #' '
        beq :+
        iny
        cmp #':'
        beq @c
        cmp #'/'                ; (LANGS/FORTRAN.R64)
        bne :-
@c:     sty gi_t
        bne :-                  ; (always)
:       lda gi_t
        clc
        adc ptr
        sta ptr
        bcc :+
        inc ptr+1
:       rts

; fold: a letter in any PETSCII case as one
fold:   cmp #$40
        bcc :+
        and #$5F
:       rts

; ---------------------------------------------------------------------------
; Drawing

; draw_frame: the paper, the title bar, the buttons
draw_frame:
        lda #COL_PAPER
        sta pcolor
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
        ldx #39                 ; the title bar
:       lda #CH_STRIPES
        sta SCREEN,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        ldx #0
        lda #2
        jsr at
        lda #<t_title
        ldx #>t_title
        jsr pf
        ldx #0                  ; the file's name
:       cpx flen
        beq :+
        cpx #20
        beq :+
        lda fname,x
        jsr pa1
        inx
        bne :-
:       lda #CH_BLOCK
        jsr put_char
        lda #COL_BTN            ; the buttons: " OPEN " and " OK "
        sta pcolor
        ldx #BTN_ROW
        lda #0
        jsr at
        lda #<t_bopen
        ldx #>t_bopen
        jsr pf
        ldx #BTN_ROW
        lda #36
        jsr at
        lda #<t_bok
        ldx #>t_bok
        jsr pf
        lda #COL_KEY            ; O: the key
        sta COLRAM+BTN_ROW*40+1
        lda #COL_PAPER
        sta pcolor
        rts

; draw_info: what was read
draw_info:
        jsr draw_edit
        lda #2
        sta row
        ldx #2                  ; the name, alone
        lda #1
        jsr at
        ldx #0
:       cpx flen
        beq :+
        lda fname,x
        jsr pa1
        inx
        bne :-
:       lda #<l_kind
        ldx #>l_kind
        jsr label
        ldx kind
        lda k_lo-1,x
        pha
        lda k_hi-1,x
        tax
        pla
        jsr pf
        lda #<l_type            ; TYPE: as the directory says
        ldx #>l_type
        jsr label
        lda dfound
        bne :+
        lda #<t_notfound
        ldx #>t_notfound
        jsr pf
        jmp @size
:       ldx #0
:       lda dtyp,x
        jsr pa1
        inx
        cpx #3
        bne :-
        lda dlock
        cmp #'<'
        bne @size
        lda #<t_locked
        ldx #>t_locked
        jsr pf
@size:  lda dfound
        beq @drv
        lda #<l_size
        ldx #>l_size
        jsr label
        lda dblk
        sta num
        lda dblk+1
        sta num+1
        jsr pnum
        lda #<t_blocks
        ldx #>t_blocks
        jsr pf
@drv:   lda ftype               ; a program: its load address, the
        cmp #'P'                ;  machine it is for (loadaddr.inc)
        bne @dr
        lda fbend+1
        cmp #>FILE_BUF
        bne :+
        lda fbend
        cmp #<FILE_BUF+2
        bcc @dr
:       lda #<l_ldat
        ldx #>l_ldat
        jsr label
        lda #'$'
        jsr pa1
        lda FILE_BUF+1
        jsr print_hex
        lda FILE_BUF
        jsr print_hex
        lda wcol
        clc
        adc #4
        sta wcol
        lda #' '
        jsr pa1
        lda FILE_BUF
        ldx FILE_BUF+1
        jsr la_name
        stx gi_t
        ldy gi_t
        jsr aword
@dr:    lda #<l_drive
        ldx #>l_drive
        jsr label
        lda fdrv
        sta num
        lda #0
        sta num+1
        jsr pnum
        lda kind
        cmp #K_DOC
        beq @doc
        lda nops                ; a program: what it opens
        beq :+
        lda #<l_opens
        ldx #>l_opens
        jsr label
        lda #<ops
        ldx #>ops
        jsr pwords
:       jsr letters
        jmp lines
@doc:   lda #<l_openin          ; a document: its app, the others
        ldx #>l_openin
        jsr label
        jsr opener
        bcs :+
        lda #<t_noapp
        ldx #>t_noapp
        jmp pf
:       stx op_i
        jsr ap_name
        lda nap
        cmp #2
        bcc @r
        lda #<l_also
        ldx #>l_also
        jsr label
        ldx #0
@o:     cpx op_i
        beq :+
        stx gi_x
        jsr ap_name
        lda #' '
        jsr pa1
        ldx gi_x
:       inx
        cpx nap
        bne @o
@r:     rts

; ap_name: app X's name (its spec after the last ":", to a ".")
ap_name:
        lda ap_lo,x
        ldy ap_hi,x
        jsr spec_name
        ldy #0
:       lda (ptr),y
        beq @r
        cmp #'.'
        beq @r
        cmp #' '
        beq @r
        sty gi_y
        jsr pa1
        ldy gi_y
        iny
        bne :-
@r:     rts

; letters: the letters (lets) in words: CAN (+), NEEDS (!), WRITES (#),
; whatever their order, each as it is in the file (none, some, unknown
; ones, several words); each letter a toggle: its box lit when on (upper
; case), its word; an unknown one the letter and "?", no toggle
letters:
        lda #0
        sta ntg
        lda nlet
        bne :+
        lda #<l_lets
        ldx #>l_lets
        jsr label
        lda #<t_nolets
        ldx #>t_nolets
        jmp pf
:       lda #0
        sta lt_i
        sta lt_need
@w:     ldx lt_i                ; a word: its sign
        lda lets,x
        bne :+
        jmp @end
:       inc lt_i
        cmp #'+'
        beq @s
        cmp #'!'
        beq @s
        cmp #'#'
        bne @w
@s:     ldx #0
        cmp #'+'
        beq :+
        ldx #2
        cmp #'!'
        bne :+
        inc lt_need
        ldx #1
:       stx lt_k
        lda lk_lo,x
        pha
        lda lk_hi,x
        tax
        pla
        jsr label
@l:     ldx lt_i                ; its letters, on or off
        lda lets,x
        and #$DF
        cmp #'A'
        bcc @w
        cmp #'Z'+1
        bcs @w
        jsr tg_draw
        inc lt_i
        bne @l
@end:   lda lt_need
        bne :+
        lda #<l_needs
        ldx #>l_needs
        jsr label
        lda #<t_nothing
        ldx #>t_nothing
        jsr pf
:       rts

; tg_draw: the letter lets[lt_i] (A: it in upper case) of the kind lt_k as
; a toggle: its box, its word; kept in tg_row/c0/c1/ix
tg_draw:
        jsr let_word            ; wp: its word
        lda wp                  ; an unknown letter: shown, no toggle
        cmp #<cbuf              ;  (kept as it is)
        bne :+
        lda wp+1
        cmp #>cbuf
        bne :+
        lda #<cbuf
        ldy #>cbuf
        jmp aword
:       ldy #0
:       lda (wp),y
        beq :+
        iny
        bne :-
:       iny
        iny
        tya
        jsr fit
        ldx ntg
        cpx #MAXTG
        bcs @r
        lda row
        sta tg_row,x
        lda wcol
        sta tg_c0,x
        lda lt_i
        sta tg_ix,x
        lda #COL_PAPER
        cpx tg_cur
        bne :+
        lda #COL_SEL
:       sta pcolor
        ldy lt_i
        lda lets,y
        ldx #CH_BOX_ON
        and #$20
        beq :+
        ldx #CH_BOX
:       txa
        jsr pc1
        lda #' '
        jsr pa1
        ldy #0
:       lda (wp),y
        beq :+
        sty gi_y
        jsr pa1
        ldy gi_y
        iny
        bne :-
:       ldx ntg
        lda wcol
        sta tg_c1,x
        inc ntg
        lda #COL_PAPER
        sta pcolor
        lda #' '
        jmp pa1
@r:     rts

; let_word: letter A (upper case) of the kind lt_k -> wp its word (an
; unknown letter: "A?")
let_word:
        sta lt_c
        ldx lt_k
        lda lw_lo,x             ; the kind's letters, then its words
        sta ptr3
        lda lw_hi,x
        sta ptr3+1
        ldy #0
:       lda (ptr3),y
        beq @unk
        cmp lt_c
        beq @f
        iny
        bne :-
@f:     sty gi_t                ; the gi_t-th word after the letters' 0
:       iny
        lda (ptr3),y
        bne :-
        iny
@sk:    lda gi_t
        beq @put
        dec gi_t
:       lda (ptr3),y
        iny
        cmp #0
        bne :-
        beq @sk
@put:   tya
        clc
        adc ptr3
        sta wp
        lda ptr3+1
        adc #0
        sta wp+1
        rts
@unk:   lda lt_c
        sta cbuf
        lda #'?'
        sta cbuf+1
        lda #0
        sta cbuf+2
        lda #<cbuf
        sta wp
        lda #>cbuf
        sta wp+1
        rts

; lines: the resource lines, under a heading
lines:  lda nrl
        beq @r
        inc row
        jsr nl
        lda #<t_lines
        ldx #>t_lines
        jsr pf
        lda #0
        sta lt_i
@l:     ldx lt_i
        cpx nrl
        beq @r
        lda row
        cmp #BTN_ROW-2
        bcs @r
        jsr nl
        ldx lt_i
        lda rl_lo,x
        sta wp
        lda rl_hi,x
        sta wp+1
        ldy #0
:       lda (wp),y
        beq :+
        cpy #37
        bcs :+
        sty gi_y
        jsr pa1
        ldy gi_y
        iny
        bne :-
:       inc lt_i
        bne @l
@r:     rts

; label: a new row, the label A/X (font codes, 0) at column 1, then the
; values' column
label:  pha
        txa
        pha
        jsr nl
        pla
        tax
        pla
        jsr pf
        ldx row
        lda #VCOL
        jmp at
; nl: the next row, column 1
nl:     inc row
        ldx row
        lda #1
; at: X a row, A a column
at:     sta wcol
        jmp set_pos

; pwords: the text A/X (ASCII, to a 0) word by word (wrapped)
pwords: sta wp
        stx wp+1
@w:     ldy #0                  ; the next word: its length
:       lda (wp),y
        beq :+
        cmp #' '
        beq :+
        iny
        bne :-
:       tya
        bne :+
        lda (wp),y              ; (none: the end, or a space)
        beq @end
        bne @sp
:       jsr fit
        ldy #0
:       lda (wp),y
        beq @end
        cmp #' '
        beq @sp
        sty gi_y
        jsr pa1
        ldy gi_y
        iny
        bne :-
@sp:    iny                     ; the space: past it
        tya
        clc
        adc wp
        sta wp
        bcc :+
        inc wp+1
:       lda #' '
        jsr pa1
        jmp @w
@end:   rts

; aword: the word A/Y (ASCII, to a 0) and a space, wrapped
aword:  sta wp
        sty wp+1
        ldy #0
:       lda (wp),y
        beq :+
        iny
        bne :-
:       tya
        jsr fit
        ldy #0
:       lda (wp),y
        beq :+
        sty gi_y
        jsr pa1
        ldy gi_y
        iny
        bne :-
:       lda #' '
; pa1: an ASCII character A at the position (wcol + 1)
pa1:    cmp #$C1                ; (a capital as a PC writes it: $C1-$DA)
        bcc :+
        cmp #$DB
        bcs :+
        and #$7F
:       cmp #'a'                ; a letter switched off ($61-$7A): the
        bcc @a                  ;  capital, on grey (the font has no
        cmp #'z'+1              ;  lower case)
        bcs @a
        and #$DF
        jsr ascii_to_font
        ldy pcolor              ; (X kept: put_char's Y is free)
        sty gi_c
        ldy #COL_BTN
        sty pcolor
        jsr pc1
        lda gi_c
        sta pcolor
        rts
@a:     jsr ascii_to_font
pc1:    inc wcol
        jmp put_char

; fit: a word of A characters: on a new row (the values' column) when
; it does not fit on this one
fit:    clc
        adc wcol
        cmp #40
        bcc :+
        lda row
        cmp #BTN_ROW-1
        bcs :+
        inc row
        ldx row
        lda #VCOL
        jmp at
:       rts

; pf: the font text A/X (0 at its end)
pf:     sta ptr3
        stx ptr3+1
        ldy #0
:       lda (ptr3),y
        beq :+
        sty gi_y
        jsr pc1
        ldy gi_y
        iny
        bne :-
:       rts

; pnum: num, without leading spaces
pnum:   jsr u16_digits
        ldx #0
:       lda dbuf,x
        cmp #CH_SPACE
        bne :+
        inx
        cpx #4
        bne :-
:       lda dbuf,x
        jsr pc1
        inx
        cpx #5
        bne :-
        rts

; status: the status line (row 24): the font text A/X
status: pha
        txa
        pha
        ldx #STA_ROW
        lda #0
        jsr at
        lda #40
        jsr put_spaces
        ldx #STA_ROW
        lda #1
        jsr at
        pla
        tax
        pla
        jmp pf

; ---------------------------------------------------------------------------
; The letters switched, in place (docs/SYS.md, The letters: a letter
; switched off is the same letter in lower case, $61-$7A, so the line keeps
; its length and nothing is lost): a click on a letter's box (or CRSR to
; it and SPACE) flips its bit 5 in the letters shown and in the file's
; bytes read (FILE_BUF), in the line it came from and in the PI block when
; that holds the same letters; APPLY writes the file's first block back
; (sector1.inc, in the drive's current directory: a 1581's partition
; too), asked first. Only what is in the file's first block can be
; switched; nothing is added, moved or taken out.

; tg_flip: toggle X (tg_ix's index) switched
tg_flip:
        ldy tg_ix,x
        ldx lmap,y
        cpx #$FF
        bne :+
        lda #<t_far
        ldx #>t_far
        jmp status
:       lda lets,y
        eor #$20
        sta lets,y
        lda FILE_BUF,x
        eor #$20
        sta FILE_BUF,x
        lda pi_d                ; the PI block's copy too
        beq @d
        txa
        sec
        sbc l1_off
        bcc @d
        clc
        adc pi_off
        tax
        lda FILE_BUF,x
        eor #$20
        sta FILE_BUF,x
@d:     lda #1
        sta dirty
        jsr redraw
        lda #<t_keys2
        ldx #>t_keys2
        jmp status

; tg_hit: carry set and X the toggle at mc_row, mc_col
tg_hit: ldx ntg
@n:     dex
        bmi @no
        lda tg_row,x
        cmp mc_row
        bne @n
        lda mc_col
        cmp tg_c0,x
        bcc @n
        cmp tg_c1,x
        bcs @n
        rts                     ; (carry set)
@no:    clc
        rts

; k_crsr: CRSR right/down the next toggle, left/up the one before
k_next: ldx tg_cur
        inx
        cpx ntg
        bcc k_cur
        ldx #0
        beq k_cur
k_prev: ldx tg_cur
        dex
        bpl k_cur
        ldx ntg
        dex
k_cur:  lda ntg
        beq @r
        stx tg_cur
        jsr redraw
@r:     rts

; k_apply: the first block written back, asked first; FILE_BUF's first
; 254 bytes are the file's first block's data, and the block read must be
; them but for the letters switched (else nothing is written)
k_apply:
        lda dirty
        bne :+
        rts
:       lda #<t_ask
        ldx #>t_ask
        jsr status
:       jsr tick
        jsr GETIN
        beq :-
        cmp #'Y'
        beq :+
        lda #<t_keys2
        ldx #>t_keys2
        jmp status
:       lda #<t_writing
        ldx #>t_writing
        jsr status
        lda fdrv
        sta s1_drv
        lda flen
        sta s1_len
        jsr s1_find
        bcs @err
        jsr s1_read
        bcs @err
        ldx #0                  ; the same file? (each byte, or that byte
@c:     lda S1_BUF+2,x          ;  with bit 5 the other way)
        cmp FILE_BUF,x
        beq @n
        eor #$20
        cmp FILE_BUF,x
        bne @chg
@n:     inx
        cpx fbend               ; (as far as read)
        bne :+
        lda fbend+1
        cmp #>FILE_BUF
        beq @cp
:       cpx #254
        bne @c
@cp:    ldx #0
:       lda FILE_BUF,x
        sta S1_BUF+2,x
        inx
        cpx #254
        bne :-
        jsr s1_write
        bcs @err
        lda #0
        sta dirty
        jsr redraw
        lda #<t_saved
        ldx #>t_saved
        jmp status
@chg:   lda #<t_changed
        ldx #>t_changed
        jmp status
@err:   lda s1_err              ; a folder of files: no blocks to write
        cmp #S1_NOBLK
        bne :+
        lda #<t_noblk
        ldx #>t_noblk
        jmp status
:       lda #<t_blkerr          ; "THE DRIVE SAYS nn"
        ldx #>t_blkerr
        jsr status
        lda s1_err
        sta num
        lda #0
        sta num+1
        jmp pnum

; redraw: the window again
redraw: jsr draw_frame
        jmp draw_info

; draw_edit: APPLY, when a letter was switched
draw_edit:
        lda dirty
        beq @r
        lda #COL_BTN
        sta pcolor
        ldx #BTN_ROW
        lda #APPLY_COL
        jsr at
        lda #<t_bapply
        ldx #>t_bapply
        jsr pf
        lda #COL_KEY
        sta COLRAM+BTN_ROW*40+APPLY_COL+1
        lda #COL_PAPER
        sta pcolor
@r:     rts

; ---------------------------------------------------------------------------
; OPEN: the document in its app, or the program run, through the launcher
; (back to Bench, the shell in KEEP, when it ends)

k_open: lda kind
        cmp #K_APPF
        beq @no
        cmp #K_DOC
        beq @doc
        ldy #0                  ; a program: NAME alone, from its drive
:       lda fname,y
        sta BUF,y
        iny
        cpy flen
        bne :-
        sty k_len
        sty COUNT
        lda #0
        sta BUF,y
        lda fdrv
        sta k_dev
        jmp run
@no:    lda #<t_appf
        ldx #>t_appf
        jmp status
@noap:  lda #<t_noapp
        ldx #>t_noapp
        jmp status
@doc:   jsr opener
        bcc @noap
        lda ap_lo,x             ; the spec: "*:" Bench's drive, "10:"
        sta ptr                 ;  another
        lda ap_hi,x
        sta ptr+1
        lda mydrv
        sta k_dev
        ldy #0
        lda (ptr),y
        cmp #'*'
        bne :+
        iny
        bne @col
:       lda #0                  ; a number
        sta k_dev
:       lda (ptr),y
        sec
        sbc #'0'
        cmp #10
        bcs @col
        sta gi_t
        lda k_dev
        asl a
        sta gi_y
        asl a
        asl a
        adc gi_y
        adc gi_t
        sta k_dev
        iny
        bne :-
@col:   lda (ptr),y             ; past the ":"
        cmp #':'
        bne @noap
        iny
        ldx #0
:       lda (ptr),y             ; the program's name ("//:READ.R64")
        beq :+
        cmp #' '
        beq :+
        sta BUF,x
        inx
        iny
        bne :-
:       stx k_len
        stx COUNT
        lda #' '
        sta BUF,x
        inx
        lda #'"'
        sta BUF,x
        inx
        ldy #0
:       lda fname,y
        sta BUF,x
        inx
        iny
        cpy flen
        bne :-
        lda #'"'
        sta BUF,x
        inx
        lda #','
        sta BUF,x
        inx
        lda ftype
        sta BUF,x
        inx
        lda fdrv                ; another drive: /Dn
        cmp k_dev
        beq @end
        lda #' '
        sta BUF,x
        inx
        lda #'/'
        sta BUF,x
        inx
        lda #'D'
        sta BUF,x
        inx
        lda fdrv
        ldy #'0'-1
:       iny
        sec
        sbc #10
        bcs :-
        adc #10+'0'
        cpy #'0'
        beq :+
        pha
        tya
        sta BUF,x
        inx
        pla
:       sta BUF,x
        inx
@end:   lda #0
        sta BUF,x
        lda k_dev               ; (run64 in a folder: home's path)
        jsr hm_line
run:    jsr sys_back            ; the machine as BASIC knows it
        ldx #0                  ; "LOADING NAME"
:       lda t_loading,x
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
; exec: the program in BUF (k_len, k_dev) run by the launcher, which
; then loads the shell in KEEP (as READ's EDIT does): xdos64's nucleus
; when READY is hooked to it, else the tape buffer's (ours copied there,
; the same bytes as every shell's). Not run from a shell: READY not
; hooked either, so the program ends in BASIC
exec:   lda IERROR+1
        cmp #>N_HOOK
        bne :+
        lda IERROR
        cmp #<N_HOOK
        bne :+
        jmp N_RUN
:       ldx #0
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
:       lda IERROR
        sta k_old
        lda IERROR+1
        sta k_old+1
        lda #0
        sta k_shlen
        lda mydrv
        sta k_shdev
@run:   jmp l_run

; ---------------------------------------------------------------------------
; The arguments: GETINFO ["]NAME["] [,T] [/Dn] (as CHECKLIST takes them)

take_args:
        lda #0
        sta flen
        sta adrive
        lda #'P'
        sta ftype
        lda BUF                 ; run from BASIC: none
        bpl :+
        rts
:       ldy COUNT
:       lda BUF,y
        cmp #' '
        bne :+
        iny
        bne :-
:       ldx #0
        cmp #'"'
        bne @plain
        iny
:       lda BUF,y
        beq @got
        cmp #'"'
        beq @got
        jsr @add
        iny
        bne :-
@plain: lda BUF,y
        beq @got
        cmp #' '
        beq @got
        cmp #','
        beq @got
        jsr @add
        iny
        bne @plain
@got:   stx flen
@sl:    lda BUF,y
        beq @r
        iny
        cmp #','
        bne :+
        lda BUF,y
        cmp #'P'
        beq @ty
        cmp #'S'
        beq @ty
        cmp #'U'
        bne @sl
@ty:    sta ftype
        jmp @sl
:       cmp #'/'
        bne @sl
        lda BUF,y
        cmp #'D'
        bne @sl
        iny
        ldx #0
@dig:   lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs @dn
        sta gi_t
        txa
        asl a
        sta gi_y
        asl a
        asl a
        clc
        adc gi_y
        adc gi_t
        tax
        iny
        bne @dig
@dn:    cpx #8
        bcc @r
        cpx #31
        bcs @r
        stx adrive
@r:     rts
@add:   cpx #NAME_MAX
        bcs :+
        sta fname,x
        inx
:       rts

; ---------------------------------------------------------------------------
; The frame: the IRQ, the mouse

irq_on: sei
        lda #$7F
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

irq:    lda #1
        sta VIC_IRR
        inc frame
        jsr mouse_frame         ; the mouse, the pointer (ports.inc)
        jsr UDTIM
        lda #$FF                ; port 1 pressed (the mouse's buttons):
        sta CIA1_PRA            ;  they would read as keys
        lda CIA1_PRB
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F
        sta CIA1_PRA
        lda CIA1_ICR
        pla
        tay
        pla
        tax
        pla
        rti

; tick: the next frame; the pointer follows the mouse. Carry set: a
; button pressed (mc_btn) at mc_row, mc_col
tick:   lda frame
:       cmp frame
        beq :-
        jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:
@still: lda in_p1
        and #MB_LEFT|MB_RIGHT
        tax
        eor mb_prev
        stx mb_prev
        and mb_prev
        beq @no
        ldx mouse_on
        beq @no
        and #MB_LEFT
        bne :+
        lda #MB_RIGHT
:       sta mc_btn
        jsr mouse_cell
        sec
        rts
@no:    clc
        rts

        .include "prefs.inc"
APP_QUITFX = $4000              ; the TV off on quitting: 6 pages lent (FILE_BUF, dead by then)
        .include "app.inc"
LAUNCH_ONLY = 1
        .include "launcher.inc"
        .segment "CODE"
HM_LINE  = 1
HM_FIND  = 1                    ; (0.86: programs in C:, ACC:, APP: too)
FD_THERE = 1
FD_XDHERE = 1
FD_LDEV  = fd_dev
HM_NAMES = 1
HM_DEV   = mydrv
        .include "home.inc"
        .segment "CODE"
        .include "text.inc"
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
        .include "ports.inc"
        .include "loadaddr.inc"
        .include "sector1.inc"

; ---------------------------------------------------------------------------

        .segment "RODATA"

t_title:   fcode "GET INFO  V", GI_VERSION, " "
           .byte 0
t_bopen:   fcode " OPEN "
           .byte 0
t_bok:     fcode " OK "
           .byte 0
t_bapply:  fcode " APPLY "
           .byte 0
t_ask:     fcode "WRITE THE LETTERS TO THE FILE? Y/N"
           .byte 0
t_writing: fcode "WRITING..."
           .byte 0
t_saved:   fcode "WRITTEN"
           .byte 0
t_far:     fcode "PAST THE FILE'S FIRST BLOCK: NOT HERE"
           .byte 0
t_changed: fcode "THE FILE CHANGED: NOT WRITTEN"
           .byte 0
t_noblk:   fcode "THIS DRIVE HAS NO BLOCKS HERE"
           .byte 0
t_blkerr:  fcode "THE DRIVE SAYS "
           .byte 0
t_keys2:   fcode "A APPLY  RETURN OK (NOT WRITTEN)"
           .byte 0
t_reading: fcode "READING..."
           .byte 0
t_keys:    fcode "O OPEN  CRSR SPACE LETTER  RETURN OK"
           .byte 0
t_noarg:   fcode "GETINFO ", $22, "NAME", $22, ",T  (BENCH: GET INFO...)"
           .byte 0
t_notfound: fcode "NOT FOUND"
           .byte 0
t_locked:  fcode ", LOCKED"
           .byte 0
t_blocks:  fcode " BLOCKS"
           .byte 0
t_noapp:   fcode "NO APP OPENS IT"
           .byte 0
t_appf:    fcode "OPEN IT FROM BENCH: ITS PROGRAM RUNS"
           .byte 0
t_nolets:  fcode "NO LETTERS"
           .byte 0
t_nothing: fcode "NOTHING SPECIAL"
           .byte 0
t_lines:   fcode "RESOURCE LINES"
           .byte 0
l_kind:    fcode "KIND"
           .byte 0
l_type:    fcode "TYPE"
           .byte 0
l_size:    fcode "SIZE"
           .byte 0
l_ldat:    fcode "LOAD AT"
           .byte 0
l_drive:   fcode "DRIVE"
           .byte 0
l_opens:   fcode "OPENS"
           .byte 0
l_openin:  fcode "OPENS IN"
           .byte 0
l_also:    fcode "ALSO IN"
           .byte 0
l_lets:    fcode "LETTERS"
           .byte 0
l_can:     fcode "CAN"
           .byte 0
l_needs:   fcode "NEEDS"
           .byte 0
l_writes:  fcode "WRITES"
           .byte 0
k_prg:     fcode "PROGRAM"
           .byte 0
k_app:     fcode "APP"
           .byte 0
k_appf:    fcode "PROGRAM FILE (.APP)"
           .byte 0
k_doc:     fcode "DOCUMENT"
           .byte 0
k_lo:      .byte <k_prg, <k_app, <k_appf, <k_doc
k_hi:      .byte >k_prg, >k_app, >k_appf, >k_doc
lk_lo:     .byte <l_can, <l_needs, <l_writes
lk_hi:     .byte >l_can, >l_needs, >l_writes
lw_lo:     .byte <lw_cap, <lw_need, <lw_mem
lw_hi:     .byte >lw_cap, >lw_need, >lw_mem
; the letters (docs/SYS.md, The letters): each kind's letters, then a
; word for each (ASCII)
lw_cap:    .byte "PNCEIODAXJRTFGKSLHW", 0
           .byte "PAL", 0, "NTSC", 0, "C128", 0, "ENDS-CLEANLY", 0
           .byte "IRQ-SAFE", 0, "I/O-SAFE", 0, "DRIVE-SAFE", 0
           .byte "ARGUMENTS", 0, "XDOS64", 0, "JOYSTICK", 0
           .byte "RELOCATABLE", 0, "TEXT", 0, "FULL-SCREEN", 0
           .byte "GRAPHICAL", 0, "KEYBOARD", 0, "STICK-ONLY", 0
           .byte "LOWER-CASE", 0, "TURBO", 0, "WAITS", 0
lw_need:   .byte "RSVFCUMJPNXB", 0
           .byte "REU", 0, "2ND-SID", 0, "VDC", 0, "JIFFYDOS", 0
           .byte "C128", 0, "ULTIMATE", 0, "MOUSE", 0, "JOYSTICK", 0
           .byte "PADDLES", 0, "NETWORK", 0, "XDOS64", 0, "CLEAN-BOOT", 0
lw_mem:    .byte "TECNKLBHIR", 0
           .byte "TPA", 0, "EDITOR", 0, "CORE", 0, "NUCLEUS", 0
           .byte "KEEP", 0, "LAUNCHER", 0, "UNDER-BASIC", 0
           .byte "UNDER-KERNAL", 0, "UNDER-I/O", 0, "REU", 0
t_apps:    .byte "//:-APPS"
t_apps_n = * - t_apps
e_r64:     .byte ".R64", 0
e_app:     .byte ".APP", 0
e_mid:     .byte ".MID", 0
e_sn64:    .byte ".SN64", 0
e_son64:   .byte ".SON64", 0
s_mid:     .byte "*://:MIDIPLAY.R64", 0
s_son:     .byte "*://:KLING.R64", 0
s_txed:    .byte "*://:TXED64.R64", 0
t_loading: .byte "LOADING ", 0

        .segment "FONT"
        .incbin "chars14_mac.bin"

; ---------------------------------------------------------------------------

        .segment "BSS"
frame:   .res 1
mydrv:   .res 1                 ; GETINFO's drive (Bench's home)
fdrv:    .res 1                 ; the file's
adrive:  .res 1
fname:   .res NAME_MAX
flen:    .res 1
ftype:   .res 1                 ; P, S, U
stdrv:   .res 1
st:      .res 1
lnum:    .res 1
lblk:    .res 2
cbuf:    .res 64
clen:    .res 1
dfound:  .res 1
dblk:    .res 2
dtyp:    .res 3
dlock:   .res 1
apend:   .res 2                 ; -APPS's end (0: none)
fbend:   .res 2                 ; the file's bytes read: their end
has_sys: .res 1
kind:    .res 1
nrl:     .res 1                 ; resource lines
rl_lo:   .res MAXRL
rl_hi:   .res MAXRL
nlet:    .res 1
lets:    .res 64                ; the letters ("+... !... #...")
nops:    .res 1
ops:     .res 64                ; the kinds it opens
had_let: .res 1
had_ops: .res 1
me:      .res 1
cur:     .res 2                 ; the last ^ line's spec
cls:     .res 1
nap:     .res 1                 ; the apps that claim the document
ap_lo:   .res MAXAP
ap_hi:   .res MAXAP
ap_cl:   .res MAXAP
op_i:    .res 1
row:     .res 1
wcol:    .res 1
gi_t:    .res 1
gi_x:    .res 1
gi_c:    .res 1
gi_y:    .res 1
lt_i:    .res 1
lt_s:    .res 1
lt_k:    .res 1
lt_c:    .res 1
lt_need: .res 1
dirty:   .res 1                 ; a letter switched, not written yet
ntg:     .res 1                 ; the letters' toggles drawn
tg_cur:  .res 1                 ; the one at the cursor ($FF none)
tg_row:  .res MAXTG
tg_c0:   .res MAXTG             ; (its box's column)
tg_c1:   .res MAXTG             ; (past its word)
tg_ix:   .res MAXTG             ; (its letter in lets)
lmap:    .res 64                ; each letter's place in FILE_BUF ($FF: past
                                ;  the first block, or a space put between)
lbase:   .res 1
pi_off:  .res 1                 ; the PI block's letters, in FILE_BUF
l1_off:  .res 1                 ; the first letters line's, in FILE_BUF
pi_d:    .res 1                 ; not 0: the PI block holds the same
mb_prev: .res 1
mc_btn:  .res 1
fd_buf:  .res 89                ; (progfind.inc) the command line as it was,
fd_exp:  .res 40
fd_len:  .res 1                 ;  its name's length,
fd_nm:   .res 1                 ;  where the bare name starts,
fd_i:    .res 1                 ;  the place looked in
fd_dev:  .res 1
fd_sht:  .res 1
