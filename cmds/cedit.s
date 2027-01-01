; ===========================================================================
; cedit - CEDIT, BASIC's own screen editor made better (docs/CEDIT.md):
; resident at $C000-$C7FF (EDITOR's first 2 KB; DRIVERS stay free)
;
;   CRSR UP on the top row, CRSR DOWN on the bottom row: the line before
;   or after the ones on the screen is listed there, the screen scrolling
;   (past the last line: an empty row); C= + CRSR DOWN: the bottom row;
;   C= + CRSR RIGHT: the end of the logical line; HOME: back to where
;   this input began; C= + HOME: the top left; C= + RETURN: the line in,
;   an empty row opened below
;   LOAD"NAME"  the name and drive kept; a SEQ or USR file is read as text
;   SAVE        over the file kept (it asks); LOAD alone loads it again
;   MERGE"NAME" a PRG's lines put in by number; a text file's appended
;   RENUM [START[,STEP]]  every line (10,10); BASIC mode: refused if a
;               line uses a number (GOTO 40 ...): the targets are not fixed
;   _T _B _     text mode, BASIC mode, what is kept (_ is the left arrow)
;   SYS 49155   CEDIT off (SYS 64738 too); SYS 49152 what is kept
;
; Text mode: a numbered line is kept as typed (no keywords), LIST shows
; it so, SAVE writes the lines' text back (SEQ or USR, as loaded), RUN is
; refused.
;
; Hooks: BASIC's vectors $0302-$0309 only (IMAIN: the keys before
; RETURN, the merge's lines; ICRNCH: the commands, text mode's lines;
; IQPLOP: text mode's LIST; IGONE: a program with #...E in its letters at
; its first statement turns CEDIT off). RUN/STOP + RESTORE leaves them.
; ===========================================================================

        .include "sys.inc"
        .include "caps.inc"
        .include "resmem.inc"
        .include "proginfo.inc"
        .include "screen.inc"

.define CEDIT_VERSION "0.03"
        .import __OVSCR_LOAD__, __OVFILE_LOAD__, __OVTOOL_LOAD__
OV_KEEP = MEM_UNDERIO           ; the parts' place, OV_SZ each
OV_SZ   = 512
OV_LOAD = __OVSCR_LOAD__
        .assert __OVFILE_LOAD__ = OV_LOAD+OV_SZ && __OVTOOL_LOAD__ = OV_LOAD+2*OV_SZ, error, "the parts: OV_SZ each"
        .import __RESCODE_LOAD__, __RESCODE_RUN__, __RESCODE_SIZE__

TK_RUN  = $8A                   ; BASIC's tokens
TK_LOAD = $93
TK_SAVE = $94
TK_NEW  = $A2
TK_REM  = $8F
TK_TO   = $A4
TK_MINUS = $AB
CHRGOT  = CHRGET+6              ; CHRGET's second entry: the character again

E_NOTFOUND = 4                  ; BASIC's error numbers
E_NONAME = 8
E_ILLQ  = $0E
E_OOM   = $10
E_DATA  = $18                   ; ?FILE DATA

LFN     = $7E                   ; our files
LFN15   = $7F
NAMEMAX = 16
STB     = BUF+48                ; the drive's answer (BUF's free end)

P       = ZP_FREE               ; a line (FREKZP, $FB-$FE)
Q       = ZP_FREE+2             ; MERGE's next line
; BASIC's zero page, free in direct mode (CEDIT runs between BASIC's
; statements; LINPRT writes $07-$08, $0D, $22-$25: none held over it)
SY      = $03                   ; getc's Y
STV     = $04                   ; the I/O status
QT      = $05                   ; cmd15: $80 quiet
TYP     = $06                   ; a text file's type: S or U
WLEN    = $09                   ; the name in hand's length
DEVX    = $0A                   ; the drive to use
VAL     = $0C                   ; a line's number (2)
STEP    = $10                   ; RENUM's (2)
W       = $22                   ; findge's line (INDEX)
FIX     = $2A                   ; RENUM's pass, tload's end: $80
NUM     = LINNUM                ; a number read (2)
; the tape's and RS-232's zero page (no I/O while these are held)
PREV    = $AA                   ; findge: the line before (2)
ROW     = $B0                   ; scroll: 0 or 24
COL     = $B1                   ;  and the cursor's column
SX      = $B6

.macro str s                    ; the last letter with bit 7 set (pmsg)
  .repeat .strlen(s)-1, i
        .byte .strat(s, i)
  .endrep
        .byte .strat(s, .strlen(s)-1) | $80
.endmacro

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEOTKH #T"

; ---------------------------------------------------------------------------
; the loader: CEDIT to $C000, hooked in, then BASIC's NEW

        .segment "CODE"

start:  lda SC_SIG              ; SCREEN FULL or BITMAP: its part in EDITOR
        cmp #'S'
        bne @s1
        lda SC_SIG+1
        cmp #'C'
        bne @s1
        lda SC_PART
        beq @s1
        ldx #l_scr-lmsgs
        jmp @pr
@s1:    ldx #7                  ; there (its first bytes) and hooked: say so
:       lda __RESCODE_RUN__,x
        cmp __RESCODE_LOAD__,x
        bne @s2
        dex
        bpl :-
        lda IMAIN+1
        cmp #>main
        bne @s2
        ldx #l_on-lmsgs
        jmp @pr
@s2:    lda #<__RESCODE_LOAD__
        sta P
        lda #>__RESCODE_LOAD__
        sta P+1
        lda #<__RESCODE_RUN__
        sta Q
        lda #>__RESCODE_RUN__
        sta Q+1
        ldx #>(__RESCODE_SIZE__+255)
        ldy #0
:       lda (P),y
        sta (Q),y
        iny
        bne :-
        inc P+1
        inc Q+1
        dex
        bne :-
        lda #0                  ; its variables
        ldx #bss_end-bss
:       sta bss-1,x
        dex
        bne :-
        dec OVN                 ; ($FF)
        lda R6510               ; the parts under the I/O
        pha
        sei
        lda #$34
        sta R6510
        ldx #0
        .repeat 3, n
        stx OVS
        clc
:       lda OV_LOAD+n*OV_SZ,x
        sta OV_KEEP+n*OV_SZ,x
        adc OVS
        sta OVS
        lda OV_LOAD+n*OV_SZ+256,x
        sta OV_KEEP+n*OV_SZ+256,x
        adc OVS
        sta OVS
        inx
        bne :-
        lda OVS
        sta ov_sum+n
        .endrep
        pla
        sta R6510
        cli
        lda FA                  ; the drive loaded from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta DEVC
        ldx #7                  ; the vectors
:       lda IMAIN,x
        sta oldv,x
        lda newv,x
        sta IMAIN,x
        dex
        bpl :-
        lda #0                  ; NEW
        tay
        sta (TXTTAB),y
        iny
        sta (TXTTAB),y
        lda TXTTAB
        sta P
        lda TXTTAB+1
        sta P+1
        jsr setend
        res_there               ; EDITOR taken (resmem.inc)
        bne :+
        lda RES_MEM
        ora #RM_EDITOR | RM_IO
        sta RES_MEM
:       ldx #0
@pr:    lda lmsgs,x
        beq @cr
        jsr CHROUT
        inx
        bne @pr
@cr:    lda #13
        jmp CHROUT
newv:   .word main, crunch, qplop, gone
lmsgs:  .byte "CEDIT ", CEDIT_VERSION, " ON. SYS 49155 OFF", 0
l_on:   .byte "CEDIT IS ON", 0
l_scr:  .byte "CEDIT: SCREEN USES $C000", 0

; ---------------------------------------------------------------------------
; the resident part, at $C000

        .segment "RESBSS"
oldv:   .res 8                  ; the vectors found: IMAIN ICRNCH IQPLOP IGONE
omain   = oldv
ocrnch  = oldv+2
oqplop  = oldv+4
ogone   = oldv+6
bss:
OVN:    .res 1                  ; the part in SLOT ($FF: none)
OVS:    .res 1                  ; its sum
TXMODE: .res 1                  ; $80 text mode
DEVC:   .res 1                  ; the drive last used
MFLAG:  .res 1                  ; not 0: MERGE of a PRG going on
REMLEN: .res 1                  ; the file kept: its name's length,
REMDEV: .res 1                  ;  drive,
REMTYPE: .res 1                 ;  type (a text's: S or U)
REM:    .res NAMEMAX            ;  and name
INROW:  .res 1                  ; where the input in hand began
INCOL:  .res 1
OPENF:  .res 1                  ; C= + RETURN: the next input on a row put in
bss_end:
        .assert <omain <> $FF && <ocrnch <> $FF && <oqplop <> $FF && <ogone <> $FF, error, "JMP () at a page's end"
WORK    = BUF                   ; the name in hand: "S:" NAME ",S,W", at
                                ;  BUF+2 (pname copies it there, behind
                                ;  where it reads: BASIC's LOAD and SAVE
                                ;  find it in place)
        .assert NAMEMAX+6 < STB-BUF, error, "WORK and STB"
        .assert bss_end <= MEM_DRIVERS, error, "CEDIT past $C7FF"

        .segment "RESCODE"
rs_on:  jmp status               ; $C000: what is kept
off:    lda IMAIN+1             ; $C003: CEDIT off (if still ours: the
        cmp #>main              ;  vectors as found)
        bne @f2
        ldx #7
:       lda oldv,x
        sta IMAIN,x
        dex
        bpl :-
        res_there               ; its memory free again (resmem.inc)
        bne @f2
        lda RES_MEM
        and #<~(RM_EDITOR | RM_IO)
        sta RES_MEM
@f2:    rts

; gone: IGONE. At a program's first statement (TXTPTR at TXTTAB+3): a
; space, # and letters with an E among them (it writes EDITOR: the
; program's letters, docs/SYS.md) in its first 255 bytes: CEDIT off
gone:   lda TXTTAB              ; (the low byte only: elsewhere, rarely,
        clc                     ;  the same look again)
        adc #3
        cmp TXTPTR
        bne @gx
        ldy #0
@g1:    iny
        beq @gx
        lda (TXTTAB),y
        cmp #'#'
        bne @g1
        dey
        lda (TXTTAB),y
        iny
        cmp #' '
        bne @g1
@g2:    iny
        lda (TXTTAB),y
        cmp #'E'
        beq @off
        sbc #'A'                ; (C set)
        cmp #26
        bcc @g2
        bcs @g1
@off:   jsr off
@gx:    jmp (ogone)

; qplop: IQPLOP. Text mode: every byte as it is
qplop:  bit TXMODE
        bmi :+
        tax                     ; (QPLOP's BPL: N from A again)
        jmp (oqplop)
:       jmp LISTCH

; ---------------------------------------------------------------------------
; main: IMAIN, BASIC's direct mode: the keys till RETURN taken as the
; KERNAL's input loop takes them, the scrolling keys ours; RETURN left in
; the buffer for BASIC's INLIN. While a PRG is merged: its next line

main:   lda MFLAG
        beq :+
        jmp mstep
:       lda DFLTN               ; (the keyboard's)
        beq :+
        jmp (omain)
:       lda OPENF
        beq :+
        jsr fkeys               ; (A 13)
:       jsr mark                ; where this input begins
@ml:    lda NDX                 ; wait, the cursor blinking
        sta BLNSW
        sta AUTODN
        beq @ml
        sei
        lda BLNON               ; the character under it back
        beq @w1
        ldy PNTR
        lda GDBLN
        sta (PNT),y
        lda GDCOL
        sta (USER),y
        lda #0
        sta BLNON
@w1:    lda KEYD
        cmp #$8D                ; C= + RETURN: RETURN, and a row opened then
        bne @w2
        ldy SHFLAG
        cpy #2
        bne @w2
        eor #$80
        sta KEYD
        sta OPENF
@w2:    cmp #13
        beq @ret
        cmp #$83                ; SHIFT + RUN/STOP: the KERNAL's
        beq @pass
        lda #>(@ml-1)           ; each key's handler returns to the loop
        pha
        lda #<(@ml-1)
        pha
        jsr LP2                 ; the key out of the buffer
        ldx QTSW                ; (quote mode: the key a character)
        bne @prt
        cmp #$13                ; HOME
        beq @home
        ldy SHFLAG              ; C= alone (C= + SHIFT: the case switch)
        cpy #2
        bne @k
        cmp #$89                ; C= + F1, F3, F5, F7 (SHIFT's codes)
        bcc @k
        cmp #$8D
        bcs @c
        sbc #$88                ; (C clear: $89)
        jmp page
@c:     cmp #$93                ; C= + HOME (the C= table's CLR): the top left
        beq @top
        cmp #$9D                ; C= + CRSR RIGHT (the C= table's $9D)
        beq @fk
        cmp #$91                ; C= + CRSR DOWN ($91)
        bne @k
@fk:    jmp fkeys
@top:   ldx #0
        .byte $2C
@bot:   ldx #24
        ldy #0
@plot:  clc
        jmp PLOT
@home:  ldx INROW               ; (off the screen: the bottom row)
        ldy INCOL
        cpx #25
        bcc @plot
        bcs @bot
@k:     cmp #$93
        beq clr
        ldx TBLX
        ldy #0
        cmp #$91                ; CRSR UP on the top row
        beq @up
        ldy #24
        cmp #$11                ; CRSR DOWN on the bottom row
        bne @prt
@up:    sty ROW
        sta TYP                 ; (the key: scroll's when no line)
        cpx ROW
        bne @prt
        jmp scroll
@prt:   jmp chr
@ret:   lda #0                  ; the line read from its start
        sta PNTR
@pass:  cli
        jmp (omain)

; mark: the input begins at the cursor (clr: after CLR, at the top)
clr:    jsr CHROUT
mark:   ldx TBLX
        stx INROW
        ldx PNTR
        stx INCOL
        rts
; chr: CHROUT; INROW follows the screen when it scrolls (the KERNAL counts
; LXSP down a row then, and halves it at each new line: so from 0). A, X
; lost
chr:    ldx #0
        stx LXSP
        jsr CHROUT
        clc
        lda LXSP
        adc INROW
        sta INROW
        rts

; prline: the line at P, as LIST prints it (text mode: as it is)
prline: ldy #2
        lda (P),y
        tax
        iny
        lda (P),y
        jsr LINPRT
        ldy #3                  ; (QTSW 0 here; CHROUT turns it at a quote)
        lda #' '
@p1:    jsr chr
@p2:    iny
        lda (P),y
        beq @end
        bpl @p1
        bit TXMODE
        bmi @p1
        ldx QTSW
        bne @p1
        cmp #$FF
        beq @p1
        sty SX                  ; a keyword, from BASIC's table
        sbc #$7E                ; (C clear, from the CMP: $7F)
        tax
        ldy #$FF
@k1:    dex
        beq @k3
:       iny
        lda RESLST,y
        bpl :-
        bmi @k1
@k3:    iny
        lda RESLST,y
        pha
        and #$7F
        jsr chr
        pla
        bpl @k3
        ldy SX
        jmp @p2
@end:   sta QTSW
        sta RVS
        sta INSRT
        rts

; ---------------------------------------------------------------------------
; crunch: ICRNCH. A numbered line: text mode keeps it as typed, after the
; number's space; else BASIC's. A direct line: tokenized, then ours

crunch: ldx TXTPTR
:       dex
        bmi @dir
        lda BUF,x
        cmp #' '
        beq :-
        bit TXMODE              ; (X the number's last digit)
        bmi raw
@ocr:   jmp (ocrnch)
@dir:   jsr @ocr
        lda BUF
        ldx #ncmd-1
:       cmp cmdtk,x
        beq @go
        dex
        bpl :-
        ldx #9                  ; MERGE, RENUM: as typed (no keywords in
@w0:    ldy #4                  ;  them), from their last letter
@w1:    lda BUF,y
        cmp words,x
        bne @w2
        dex
        dey
        bpl @w1
        inx                     ; MERGE: 5 (ncmd)
        bne @go
        ldx #ncmd+1             ; RENUM
        bne @go
@w2:    cpx #5                  ; not MERGE: RENUM, else none
        bcc @r
        ldx #4
        bne @w0
@go:    lda cmdhi,x
        pha
        lda cmdlo,x
        pha
        ldx #1                  ; (the name's place: pname)
@r:     rts
ncmd    = 5
cmdtk:  .byte TK_LOAD, TK_SAVE, TK_NEW, TK_RUN, '_'
cmdlo:  .byte <(c_load-1), <(c_save-1), <(c_new-1), <(c_run-1), <(c_arrow-1), <(c_merge-1), <(c_renum-1)
cmdhi:  .byte >(c_load-1), >(c_save-1), >(c_new-1), >(c_run-1), >(c_arrow-1), >(c_merge-1), >(c_renum-1)
words:  .byte "RENUMMERGE"

raw:    inx                     ; one space after the number dropped
        lda BUF,x
        cmp #' '
        bne :+
        inx
:       ldy #5                  ; the rest to BUF, as CRUNCH leaves it
:       lda BUF,x
        sta BUF-5,y
        beq :+
        inx
        iny
        bne :-
:       sta BUF-3,y
bufend: lda #$FF                ; TXTPTR after the line (as BASIC's)
        sta TXTPTR
        dec TXTPTR+1
        rts

; ---------------------------------------------------------------------------
; the commands

c_new:  lsr TXMODE
        rts
c_run:  bit TXMODE
        bpl swret
        ldx #m_qtext-msgs
        jsr pmsg
crsw:   jsr prcr
swal:   lda #0                  ; the line done: nothing for BASIC to run
        sta BUF                 ;  (NEWSTT reads the 0 at TXTPTR, then 2
        sta BUF+2               ;  on: a link's high byte, 0 the end)
swret:  rts

; SAVE alone: over the file kept, asked; a name typed is kept
c_save: jsr pname
        bcs swret
        bne @s5
        jsr getrem
        ldx #m_save-msgs
        jsr pmsg
        jsr prname
        ldx #m_yn-msgs
        jsr pmsg
:       jsr GETIN
        beq :-
        jsr CHROUT
        tax
        jsr prcr
        cpx #'Y'
        bne swal
        lda #1                  ; scratched first, as the languages do
        jsr nam
        clc
        jsr cmd15
        lda #TK_SAVE            ; (the "S:" over it)
        sta BUF
        bne @s6
@s5:    jsr plain
        bcs mkdev
        jsr commit
@s6:    bit TXMODE
        bpl mkdev
        jsr tsave
        jmp swal

; LOAD: a name typed is kept (not $, * or ?); a SEQ or USR file is text
c_load: jsr pname
        bcs swret
        bne :+
        jsr getrem
:       jsr plain
        bcs mkdev
        jsr commit
        jsr qtop0               ; a text, from the start, 10, 20 ...
        jsr tload
        bcs @nt
        lda TYP
        sta REMTYPE
        sec
        ror TXMODE
        jmp stsw
@nt:    lda STB+1               ; 64 FILE TYPE MISMATCH (twice): a program
        cmp #'4'
        bne mkdev
        lsr TXMODE
; mkdev: BUF = its token, "NAME",DRIVE (BASIC's LOAD or SAVE; the name
; is in place, the drive the one typed or the default)
mkdev:
        lda #'"'
        sta BUF+1
        ldx WLEN
        sta BUF+2,x
        lda #','
        sta BUF+3,x
        lda DEVX                ; two digits (08 is 8)
        ldy #'0'-1
        sec
:       iny
        sbc #10
        bcs :-
        adc #'0'+10             ; (C clear)
        sta BUF+5,x
        tya
        sta BUF+4,x
        lda #0                  ; (as swal)
        sta BUF+6,x
        sta BUF+8,x
        rts

rnum:   sta LINNUM              ; a number at BUF,X (A/Y), else A (0-255)
        lda #0
        sta LINNUM+1
        dex
        stx TXTPTR
        lda #>BUF
        sta TXTPTR+1
        jsr CHRGET
        bcs :+
        jsr LINGET
:       ldx TXTPTR
        jsr bufend
        lda LINNUM
        ldy LINNUM+1
        rts
qtop0:  lda #0                  ; (tload's: VAL 0, FIX 0)
        sta VAL
        sta VAL+1
        sta FIX
qtop:   lda TXTTAB              ; P the first line, or the next (Y 1)
        sta P
        lda TXTTAB+1
        bne qn1
qnext:  ldy #0                  ; (Z clear)
        lda (P),y
        tax
        iny
        lda (P),y
        stx P
qn1:    sta P+1
        ldy #1
        rts

; _T text mode, _B BASIC mode, _ alone: what is kept
c_arrow: lda BUF+1
        cmp #'T'
        beq :+
        cmp #'B'
        bne @s
        clc
:       ror TXMODE
@s:
stsw:   jsr status
        jmp swal
status: ldx #m_basic-msgs
        bit TXMODE
        bpl :+
        ldx #m_text-msgs
:       jsr pmsg
        lda REMLEN
        beq prcr
        jsr grcopy
        jsr prname
prcr:   lda #13
        jmp CHROUT

; prname: "NAME" ON n (WORK's, DEVX)
prname: ldx #m_q-msgs
        jsr pmsg
        ldy #0
:       cpy WLEN
        beq :+
        lda WORK+2,y
        jsr CHROUT
        iny
        bne :-
:       ldx #m_on-msgs
        jsr pmsg
        ldx DEVX
        lda #0
        jmp LINPRT

; pmsg: the message at msgs,X (its last letter with bit 7 set)
pmsg:   lda msgs,x
        pha
        and #$7F
        jsr CHROUT
        inx
        pla
        bpl pmsg
        rts
msgs:
m_basic: str "BASIC"
m_qtext: .byte '?'
m_text: str "TEXT"
m_save: str "SAVE"
m_q:    .byte ' ', '"'|$80
m_yn:   str "? Y/N "
m_on:   .byte '"', " ON", ' '|$80
m_goto: str "?GOTO IN "

; ---------------------------------------------------------------------------
; the parts swapped in (SLOT, docs/CEDIT.md): X the part, and on to it

OV_SCR  = 0                     ; the listing scrolled, the pages
OV_FILE = 1                     ; text files
OV_TOOL = 2                     ; RENUM, a program merged

scroll: ldx #OV_SCR
        jsr ovl
        jmp o_scroll
page:   ldx #OV_SCR             ; (A: C= + F's number)
        jsr ovl
        jsr edpage
        jmp mark                ; (the input's old place is gone)
fkeys:  ldx #OV_FILE             ; A the key
        jsr ovl
        jmp o_keys
tload:  ldx #OV_FILE
        jsr ovl
        jmp o_tload
tsave:  ldx #OV_FILE
        jsr ovl
        jmp o_tsave
c_merge: ldx #5
        jsr pname
        bcs @r                  ; (no name: the drive's, the KERNAL's error)
        bit TXMODE
        bpl @p
        ldx #OV_FILE
        jsr ovl
        jmp mtext
@p:     ldx #OV_TOOL
        jsr ovl
        jmp mprg
@r:     rts
mstep:  ldx #OV_TOOL
        jsr ovl
        jmp o_mstep
c_renum: ldx #OV_TOOL
        jsr ovl
        jmp o_renum
ierr:   jmp (IERROR)

; ovl: part X in SLOT, from the RAM under the I/O (OV_SZ each), unless it is
; there. A, Y kept. One written over: ?FILE DATA ERROR
ovl:    cpx OVN
        beq @r
        stx OVN
        pha
        tya
        pha
        lda ov_hi,x
        sta @a+2
        sta @b+2
        inc @b+2
        lda R6510
        pha
        sei
        lda #$34
        sta R6510
        ldx #0
        stx OVS
        clc                     ; (summed as the loader did)
@a:     lda OV_KEEP,x
        sta SLOT,x
        adc OVS
        sta OVS
@b:     lda OV_KEEP+256,x
        sta SLOT+256,x
        adc OVS
        sta OVS
        inx
        bne @a
        pla
        sta R6510
        cli
        ldx OVN
        lda OVS
        cmp ov_sum,x
        beq @k
        ldx #$FF                ; a program wrote over it: an error, no crash
        stx OVN
        ldx #E_DATA
        jmp (IERROR)
@k:
        pla
        tay
        pla
@r:     rts
ov_hi:  .byte >OV_KEEP, >OV_KEEP+2, >OV_KEEP+4
ov_sum: .res 3                  ; the parts' sums (the loader)

; ---------------------------------------------------------------------------
; names, drives, files

bskip:  lda BUF,x               ; (Z: the end)
        cmp #' '
        bne :+
        inx
        bne bskip
:       tay
        rts

; pname: from BUF,X: nothing, or "NAME" and maybe ,DRIVE (digits) to
; WORK, WLEN (Z: none), DEVX. C set: something else (BASIC's)
pname:  lda #0
        sta WLEN
        lda DEVC
        sta DEVX
        jsr bskip
        beq @ok
        cmp #'"'
        bne @no
        ldy #0
@n1:    inx
        lda BUF,x
        beq @n3
        cmp #'"'
        beq @n2
        sta WORK+2,y
        iny
        cpy #NAMEMAX+1
        bcc @n1
@no:    sec
        rts
@n2:    inx
@n3:    sty WLEN
        jsr bskip
        beq @ok
        cmp #','
        bne @no
        inx
        lda #0
        jsr rnum
        tay
        beq @no
        sta DEVX
@ok:    clc
        lda WLEN
        rts

; plain: C set for $, * or ? (a directory, a pattern: never kept)
plain:  ldy WLEN                ; (anywhere in the name)
:       dey
        bmi @n
        lda WORK+2,y
        cmp #'$'
        beq @y
        cmp #'*'
        beq @y
        cmp #'?'
        bne :-
@y:     sec
        rts
@n:     clc
        rts

; commit: WORK's name kept, its drive the default
commit: lda DEVX
        sta REMDEV
        sta DEVC
        ldy WLEN
        sty REMLEN
:       lda WORK+1,y
        sta REM-1,y
        dey
        bne :-
        lda #'S'
        sta REMTYPE
        rts

; nam: SETNAM: A 0 "NAME", 1 "S:NAME", 'R' or 'W'
; "NAME,T,R" ("NAME,T,W"; T: TYP, S or U)
nam:    ldy WLEN
        ldx #<(WORK+2)
        cmp #2
        bcs @m
        lsr a
        bcc @n
        lda #'S'
        sta WORK
        lda #':'
        sta WORK+1
        ldx #<WORK
        iny
        iny
        bne @n
@m:     sta WORK+5,y
        lda TYP
        sta WORK+3,y
        lda #','
        sta WORK+2,y
        sta WORK+4,y
        iny
        iny
        iny
        iny
@n:     tya
        ldy #>WORK
        jmp SETNAM

lfs:    lda #LFN                ; Y the secondary address
lfsa:   ldx DEVX
        jmp SETLFS
open2:  jsr nam                 ; WORK opened, secondary address 2
        ldy #2
        jsr lfs
        jmp OPEN
close:  jsr CLRCHN
        lda #LFN
        jmp CLOSE

getc:   sty SY                  ; a byte; X the status (Z: 0)
        jsr CHRIN
        ldy SY
        ldx STATUS
        rts
; cmd15: the command channel opened with the name set (a command, or
; none), its answer read to STB (0: none) and printed unless it starts
; with 0 or C was set
nonam:  clc                     ; the drive's answer (C set: quiet)
nonamc: lda #0
        jsr SETNAM
cmd15:  ror QT
        lda #LFN15
        ldy #15
        jsr lfsa
        jsr OPEN
        bcs @y
        ldx #LFN15
        jsr CHKIN
        bcs @x
        ldy #0
@c0:    jsr getc
        sta STB,y
        cpy #0                  ; it starts with 0: quiet
        bne :+
        cmp #'0'
        bne :+
        sec
        ror QT
:       bit QT                  ; printed as read (CHKIN leaves the output
        bmi :+                  ;  alone; CHROUT keeps A, X, Y)
        jsr CHROUT
:       iny
        cmp #13                 ; (the drive's line: 40 at most)
        beq @x
        txa
        beq @c0
@x:     jsr CLRCHN
        dec LDTND               ; 15 out of the KERNAL's table, not closed
@y:     rts                     ;  (the drive would close every file)

; getrem: the file kept to WORK (none: MISSING FILE NAME)
getrem: ldx #E_NONAME
        lda REMLEN
        bne grcopy
        jmp ierr
grcopy: lda REMDEV
        sta DEVX
        ldy REMLEN
        sty WLEN
:       lda REM-1,y
        sta WORK+1,y
        dey
        bne :-
        rts


; setend: VARTAB, ARYTAB, STREND = P + 2 (P the end's 0 0), FRETOP =
; MEMSIZ (as CLR)
setend: lda P
        clc
        adc #2
        ldx P+1
        bcc :+
        inx
:       sta VARTAB
        stx VARTAB+1
        sta ARYTAB
        stx ARYTAB+1
        sta STREND
        stx STREND+1
        lda MEMSIZ
        sta FRETOP
        lda MEMSIZ+1
        sta FRETOP+1
        rts

; ---------------------------------------------------------------------------
; the parts, run at SLOT (kept under the I/O, $D000 up, by the loader)

        .segment "OVSCR"
SLOT:
; scroll: ROW 0: the line before the first on the screen, put at the top
; (the screen down a row); ROW 24: the one after the last, at the bottom;
; none after it: the key as it is (an empty row comes in)
o_scroll: lda PNTR
        cmp #40
        bcc :+
        sbc #40
:       sta COL
        ldx ROW
@s1:    jsr rownum
        bcc @s2
        lda ROW
        bne @bk
        inx                     ; down from the top
        cpx #25
        bne @s1
        beq @s0
@bk:    dex                     ; up from the bottom
        bpl @s1
@s0:    lda TYP                 ; none: the key as it is
        jmp chr
@s2:    lda ROW
        beq @s3
        inc NUM                 ; after it: NUM + 1 or more
        bne @s3
        inc NUM+1
@s3:    jsr findge
        ldx ROW
        bne @dn
        lda PREV+1              ; none before the first: nothing
        bne :+
        rts
:       sta P+1
        lda PREV
        sta P
        jsr shdn
        lda #1                  ; (a second row pushes the rest down)
        bne @pr
@dn:    bcs @s0
        lda #13
        jsr chr
        lda #0
@pr:    sta AUTODN
        ldx TBLX
        ldy #0
        clc
        jsr PLOT
        jsr prline
        ldx ROW
        bne :+
        sec                     ; the input's row came down with the rest,
        lda INROW               ;  by one or two rows
        adc TBLX
        sta INROW
:                               ; the cursor to the row it was on
        ldy COL
        clc
        jmp PLOT

; rownum: X a row. C clear: a logical line starts there with a number and
; a space (LINGET reads it, from the screen: TXTPTR is free here), NUM the
; number. X kept
rownum: stx SX
        lda LDTB1,x
        bpl @no
        and #3
        ora HIBASE
        sta TXTPTR+1
        lda LDTB2,x
        sta TXTPTR
        jsr CHRGOT              ; a digit first (as LIST prints it;
        bcs @no                 ;  CHRGOT: spaces before it too)
        jsr LINGET
        dec TXTPTR+1            ; a space before what follows (TXTPTR - 1:
        ldy #$FF                ;  256 back, 255 on)
        lda (TXTPTR),y
        cmp #' '
        bne @no
        clc
        .byte $24
@no:    sec
        ldx SX
        rts

; findge: P the first line numbered NUM or more (C clear; C set: none,
; W the program's end), PREV the one before (high byte 0: none)
findge: lda TXTTAB
        ldx TXTTAB+1
        ldy #0
        sty PREV+1
@f1:    sta W
        stx W+1
        ldy #1
        lda (W),y
        beq @no
        ldy #3
        lda (W),y
        cmp NUM+1
        bne @f2
        dey
        lda (W),y
        cmp NUM
@f2:    bcs @yes
        lda W
        sta PREV
        stx PREV+1
        ldy #1
        lda (W),y
        tax
        dey
        lda (W),y
        bcc @f1
@yes:   lda W
        sta P
        stx P+1
        clc
        rts
@no:    sec
        rts

; shdn: the screen's rows 0-23 down a row (the KERNAL's line copy, as its
; insert does), row 0 cleared and a line's start
shdn:   ldx #24
:       jsr SETPNT              ; PNT row X
        lda LDTB2-1,x           ; the row above it
        sta SAL
        lda LDTB1-1,x
        jsr MOVLIN
        lda LDTB1-1,x           ; its link bit too
        eor LDTB1,x
        and #$80
        eor LDTB1,x
        sta LDTB1,x
        dex
        bne :-
        lda LDTB1
        ora #$80
        sta LDTB1
        jmp CLRLN               ; (X 0)


; the lines as edpage.inc wants them (P the one in hand)
EPK     = SY
EPN     = STV
        .include "edpage.inc"
ed_first: jsr qtop
edat:   ldy #1                  ; C set: the end
        lda (P),y
        eor #$FF
        cmp #$FF
        rts
ed_next: jsr qnext
        jmp edat
ed_end: lda #$FF
        sta NUM
        sta NUM+1
        jsr findge
        lda W
        sta P
        lda W+1
        sta P+1
        rts
ed_prev: lda TXTTAB             ; the line whose link is P
        ldx TXTTAB+1
        cmp P
        bne @l
        cpx P+1
        beq edno
@l:     sta W
        stx W+1
        ldy #1
        lda (W),y
        tax
        dey
        lda (W),y
        cmp P
        bne @l
        cpx P+1
        bne @l
        lda W
        sta P
        lda W+1
        sta P+1
        clc
        rts
ed_top: ldx #0                  ; a line on the screen, from the top
@s:     jsr rownum
        bcc edf
        inx
        cpx #25
        bne @s
edno:   sec
        rts
ed_bot: ldx #24                 ;  or from the bottom
@s:     jsr rownum
        bcc edf
        dex
        bpl @s
        sec
        rts
edf:    jmp findge
ed_full: lda EPN
        cmp #24
        rts
ed_show = prline

        .res OV_SZ - (* - SLOT)
        .segment "OVFILE"
SLOT1:
; o_keys: A the key: C= + CRSR RIGHT lnend, C= + CRSR DOWN o_bot, else (C= +
; RETURN was it) an empty row put in at the cursor's, the ones below down
o_keys: cmp #$9D
        beq lnend
        cmp #$91
        beq o_bot
        ldx #24
@l:     cpx TBLX
        beq @e
        jsr SETPNT              ; (as shdn)
        lda LDTB2-1,x
        sta SAL
        lda LDTB1-1,x
        jsr MOVLIN
        lda LDTB1-1,x
        eor LDTB1,x
        and #$80
        eor LDTB1,x
        sta LDTB1,x
        dex
        bpl @l
@e:     lda LDTB1,x
        ora #$80
        sta LDTB1,x
        jsr CLRLN
        ldx TBLX
        ldy #0
        sty OPENF
        beq plotx

; o_bot: an empty row below all there is on the screen; none free: the
; screen up. The input begins there
o_bot:  ldx #24
@b:     jsr SETPNT
        ldy #39
@c:     lda (PNT),y
        cmp #' '
        bne @f
        dey
        bpl @c
        dex
        bpl @b
        inx                     ; (an empty screen: the top)
        iny
        jsr plotx
        jmp mark
@f:     ldy #0
        jsr plotx
        lda #13
        jsr CHROUT
        jmp mark
plotx:  clc
        jmp PLOT

; lnend: the cursor after the last non-blank of its logical line (its
; last column if full)
lnend:  ldy LNMX
:       lda (PNT),y
        cmp #' '
        bne :+
        dey
        bpl :-
:       iny
        cpy LNMX
        bcc :+
        ldy LNMX
:       ldx #39                 ; TBLX: the line's first row, + 1 past 39
        cpx PNTR
        lda TBLX
        sbc #0
        cpy #40
        adc #0
        sta TBLX
        sty PNTR
        rts

; mtext: MERGE in text mode: a text appended after the last line, numbered
; on from it, P to
mtext:  jsr qtop0
@m0:    lda (P),y
        beq @t
        iny
        lda (P),y
        sta VAL
        iny
        lda (P),y
        sta VAL+1
        jsr qnext
        bne @m0
@t:     jsr tload
        ldx #E_NOTFOUND
        bcc :+
        jmp ierr
:       jmp swal

; tload: the text file WORK ("NAME,S,R") read into lines from P on,
; numbered from VAL + 10 by 10: CR ends a line, LF dropped, 250 bytes at most
; a line. C set: not opened (the drive's answer in STB, not printed)
o_tload: lda #'S'                ; a SEQ, else a USR (VAL, FIX: qtop0)
@ty:    sta TYP
        lda #'R'
        jsr open2
        bcs @bad
        sec
        jsr nonamc
        lda STB
        cmp #'0'
        beq @ok
        jsr close
        lda STB+1               ; 64 FILE TYPE MISMATCH: the other type
        cmp #'4'
        bne @bd2
        lda #'U'
        cmp TYP
        bne @ty
        beq @bd2
@ok:    ldx #LFN
        jsr CHKIN
        lda #0                  ; (the answer's end left in STATUS)
        sta STATUS
        bcc @l0
@bad:   jsr close
@bd2:   sec
        rts
@l0:    ldy #1                  ; a link (LNKPRG's later), not 0
        tya
        sta (P),y
        iny
        lda VAL                 ; the number: the last + 10
        clc
        adc #10
        sta VAL
        sta (P),y
        iny
        lda VAL+1
        adc #0
        sta VAL+1
        sta (P),y
        iny
        cmp #$FA                ; 63999 at most
        bcs @full
@l1:    jsr getc
        stx STV
        cmp #10
        beq @l4
        cmp #13
        beq @l3
        sta (P),y
        iny
        cpy #254                ; (4 + 250)
        beq @l3
@l4:    lda STV
        beq @l1
        cpy #4                  ; the end: a last line without its CR
        beq @end
@l3:    cpy #4
        bne :+
        lda #$A0                ; an empty line: a shifted space (LNKPRG
        sta (P),y               ;  needs a byte; tsave writes none)
        iny
:       lda #0
        sta (P),y
        iny
        tya
        clc
        adc P
        sta P
        bcc :+
        inc P+1
:       lda P+1                 ; room for a line more
        adc #2
        cmp MEMSIZ+1
        bcs @full
        lda STV
        beq @l0
        bne @end
@full:  sec
        ror FIX
@end:   lda #0
        tay
        sta (P),y
        iny
        sta (P),y
        jsr close
        jsr setend
        jsr LNKPRG
        jsr nonam
        ldx #E_OOM
        bit FIX
        bpl :+
        jmp (IERROR)
:       clc
        rts

; tsave: the lines' text to WORK as REMTYPE (SEQ, USR), CR after each
o_tsave: lda REMTYPE
        sta TYP
        lda #'W'
        jsr open2
        bcs @x
        ldx #LFN
        jsr CHKOUT
        bcs @x
        jsr qtop
@t1:    lda (P),y
        beq @x
        ldy #4
        lda (P),y
        iny
        eor #$A0                ; $A0 alone: an empty line
        ora (P),y
        beq @cr
        ldy #3
:       iny
        lda (P),y
        beq @cr
        sty SY
        jsr CHROUT
        ldy SY
        bne :-
@cr:    lda #13
        jsr CHROUT
        jsr qnext
        bne @t1
@x:     jsr close
        jmp nonam


        .res OV_SZ - (* - SLOT1)
        .segment "OVTOOL"
SLOT2:
; mprg: MERGE "NAME" in BASIC mode, a PRG's lines put in by number (BASIC's own line insert, a line
; at a time from IMAIN: mstep)
mprg:   lda #0                  ; loaded after the program: each line is
        jsr nam                 ;  taken before the program grows into it
        ldy #0
        jsr lfs
        lda #0
        ldx VARTAB
        ldy VARTAB+1
        stx Q
        sty Q+1
        jsr LOAD
        bcc :+
        tax
        jmp (IERROR)
:       inc MFLAG
o_mstep: ldy #1                  ; the next line, or the end
        lda (Q),y
        bne @m1
        sta MFLAG
        jmp READY
@m1:    iny
        lda (Q),y
        sta LINNUM
        iny
        lda (Q),y
        sta LINNUM+1
        ldx #0
@m2:    iny
        lda (Q),y
        beq @m3
        cpx #88                 ; (BUF's size)
        bcs @m2
        sta BUF,x
        inx
        bne @m2
@m3:    sta BUF,x
        tya
        sec
        adc Q
        sta Q
        bcc :+
        inc Q+1
:       txa
        clc
        adc #5
        tay
        jmp INSLIN

; RENUM [START[,STEP]]: every line, 10,10. BASIC mode: refused (nothing
; changed, the line shown) if a line uses a line's number (GOTO, GOSUB,
; THEN, RUN, LIST, GO TO with a digit after it, not in quotes or a REM):
; the numbers in the program are not changed (no room in 2 KB)
o_renum: ldx #5
        lda #10
        jsr rnum                ; START
        sta VAL
        sty VAL+1
        jsr bskip
        beq :+
        cmp #','
        bne @syn
        inx
:       lda #10                 ; STEP (at the end: 10)
        jsr rnum
        sta STEP
        sty STEP+1
        ora STEP+1
        beq @syn
        jsr bskip
        bne @syn
        sta FIX                 ; (0) checked first, then changed
@ps:    jsr qtop
        lda VAL
        sta NUM
        lda VAL+1
        sta NUM+1
@r1:    lda (P),y
        bne @r4
        bit FIX                 ; the end: checked, then changed, done
        bmi @r2
        sec
        ror FIX
        bmi @ps
@r2:    jmp swal
@syn:   ldx #E_ILLQ
        jmp (IERROR)
@r4:    lda NUM+1               ; 63999 at most
        cmp #$FA
        bcs @syn
        bit FIX
        bmi @wr
        bit TXMODE
        bmi @add
        ldy #3                  ; BASIC mode, the check: a line's numbers
@b:     iny
@b1:    lda (P),y
        beq @add
        cmp #'"'
        bne @t
@q:     iny                     ; quotes skipped
        lda (P),y
        beq @add
        cmp #'"'
        bne @q
        beq @b
@t:     cmp #TK_REM
        beq @add
        ldx #njt-1
:       cmp jtk,x
        beq @j
        dex
        bpl :-
        bmi @b
@j:     iny                     ; spaces, TO, - after it
        lda (P),y
        cmp #' '
        beq @j
        cmp #TK_TO
        beq @j
        cmp #TK_MINUS
        beq @j
        eor #'0'                ; a digit: refused
        cmp #10
        bcs @b1
        ldx #m_goto-msgs
        jsr pmsg
        jsr prline
        jmp crsw
@wr:    iny
        lda NUM
        sta (P),y
        iny
        lda NUM+1
        sta (P),y
@add:   clc
        lda NUM
        adc STEP
        sta NUM
        lda NUM+1
        adc STEP+1
        sta NUM+1
        bcs @syn                ; (past 65535)
        jsr qnext
        jmp @r1
jtk:    .byte $89, $8D, $A7, TK_RUN, $9B, $CB   ; GOTO GOSUB THEN RUN LIST GO
njt     = * - jtk
        .res OV_SZ - (* - SLOT2)
        .assert SLOT1 = SLOT && SLOT2 = SLOT, error, "the slot"
