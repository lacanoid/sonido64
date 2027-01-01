; CBASIC's core (docs/languages/CBASIC.md): the compiler, in the RAM under the BASIC
; ROM ($A000), and the runtime at $C000 (to $CBFF: xdos64 is above) and
; below $9D00 (rt2.inc). The editor (fe.asm, the languages' own) calls it with the ROM
; out. The source is the editor's lines (length, number, text, 0), each
; tokenized (rom_cru) when it is read. Behind the source:
; the code, the constants, the variables, the arrays; the table of the lines
; (number, address) from BASTOP down. Twice through the source: the first
; pass only counts (the lines' addresses, the names), the second writes.
.ifdef C128                     ; (-DC128: CBASIC128, docs/languages/CBASIC.md)
        .include "c128.inc"
.else
        .include "rom.inc"
.endif
.macro  BASIN                   ; the BASIC ROM in, out (C128: c128.inc's
.ifndef C128                    ; ways into it do that)
        inc R6510
.endif
.endmacro
.macro  BASOUT
.ifndef C128
        dec R6510
.endif
.endmacro

; the tokens
T_END = $80
T_FOR = $81
T_NEXT = $82
T_DATA = $83
T_INPUTN = $84
T_INPUT = $85
T_DIM = $86
T_READ = $87
T_LET = $88
T_GOTO = $89
T_RUN = $8A
T_IF = $8B
T_RESTORE = $8C
T_GOSUB = $8D
T_RETURN = $8E
T_REM = $8F
T_STOP = $90
T_ON = $91
T_DEF = $96
T_WAIT = $92
T_LOAD = $93
T_POKE = $97
T_PRINTN = $98
T_PRINT = $99
T_CLR = $9C
T_CMD = $9D
T_SYS = $9E
T_OPEN = $9F
T_CLOSE = $A0
T_GET = $A1
T_TAB = $A3
T_TO = $A4
T_FN = $A5
T_SPC = $A6
T_THEN = $A7
T_NOT = $A8
T_STEP = $A9
T_PLUS = $AA
T_MINUS = $AB
T_GT = $B1
T_EQ = $B2
T_LT = $B3
T_SGN = $B4
T_PEEK = $C2
T_LEN = $C3
T_STR = $C4
T_VAL = $C5
T_ASC = $C6
T_CHR = $C7
T_LEFT = $C8
T_RIGHT = $C9
T_MID = $CA
T_GO = $CB
T_PI = $FF

NTEMP   = 12
NFI     = 32                    ; REM ** FI: names
NKF     = 10                    ; REM ** KF: 8, the table, the code
.ifndef C128
VX      = $44
WP      = $42                   ; (the compiler's zero page, below)
.endif
LNK     = $FD                   ; the source's line
LNP     = $FB                   ; this line's entry in the table
.ifndef C128
PC      = $3B                   ; where the code goes (at the address it runs at)
.endif

; ======================================================================
.ifdef C128
        .segment "RVEC"
.else
        .segment "RSEG"
.endif
        jmp start               ; $C000: compile and run (the editor's calls:
        jmp restore             ; $C003: put back what a run changes
srca:   .word 0                 ; $C006: the source, its end (the last 0),
srce:   .word 0                 ; $C008
entry:  .word 0                 ; $C00A: RUN 100's line (0: the first)
        jmp makec               ; $C00C: MAKE: compile only, for the address
        jmp mstart              ; $C00F: a made program starts
morg:   .word 0                 ; $C012: morg
mkend:  .word 0                 ; $C014: its end (0: an error)
ltab:   .word 0                 ; $C016: the lines' table, here
        jmp make2               ; $C018: MAKE: the program written (CHROUT)
        jmp rnmi                ; $C01B: RUN/STOP + RESTORE while the editor is
nmiv:   .word 0                 ; $C01E: in the REU: from here on in it
ltop:   .word BASTOP            ; $C020: the lines' table's end when it runs
kplace: .word 0                 ; $C022: where keep.inc waits
kfini:  .word 0                 ; $C024: fini.inc
ct0:    .word 0                 ; $C026: the time when it started
chain:  .byte 0                 ; $C028: LOAD in a made program: the drive of the
made:   .byte 0                 ;  next one (mk_main sets made)
htop0:  .word 0                 ; the strings' room ends
.ifdef C128
gfx:    .byte 0                 ; $C02C: MAKE for $4001: the pages higher ($24)
.endif
NTST    = 10                    ; the strings' temporaries,
NSS     = 16                    ; strings, numbers waiting (rt2.inc)
        .pushseg
        .segment "RBSS"
SR:     .res 3
tst:    .res 3*NTST
        .assert >tst = >(*-1) && <tst >= 3, error, "tst: a page boundary"
ss_l:   .res NSS
ss_h:   .res NSS
ix_l:   .res NSS
ix_h:   .res NSS
tf2:    .res 5
        .popseg
.ifdef C128
        .segment "GATES"
        .include "gates.inc"
        .segment "RSEG"
USRPOK  = USR7
.endif
        .include "rt.inc"
        .include "rt1.inc"
        .pushseg
        .segment "RSEG2"
        .include "rt2.inc"
.ifdef C128
        .segment "RSEG2"
        .include "rt7.inc"
.endif
        .popseg
        .pushseg
        .segment "OVER"
        .include "keep.inc"
        .segment "OVER2"
        .include "fini.inc"
        .popseg
        .pushseg
        .segment "RBSS"         ; the top of the memory (LOAD's buffer, too)
temps:  .res 5 * NTEMP
ilsp:   .res 1                  ; ilin.inc's: the stack,
ilfsp:  .res 1                  ;  FSP,
ildir:  .res 1                  ;  0 the variables to BASIC's, 1 back,
ilt:    .res 1                  ;  one's type + 1, its address,
ilv:    .res 2
ile:    .res 2                  ;  the line's end
        .popseg
.ifdef C128
BASTOP  = $9700                 ; (the compiler: from $9A00)
TOKB    = $9700
.else
BASTOP  = $9000                 ; (rt2.inc above it)
TOKB    = $9D00                 ; the line compiled (256 bytes; the tables here
                                ; are the running program's)
.endif
LINEB   = TOKB+$100             ; the source's line from the REU (256 bytes)
.ifdef C128
NKW     = 37+9+126               ; (v7.inc; its tables are low)
.else
KW1     = $9F00                 ; BASIC's words: their first letters,
KWL     = KW1+NKW               ;  where they are (kwinit)
KWH     = KWL+NKW
NKW     = T_GO - $80 + 1
.endif
; what one pass alone uses (keep.inc comes over it between the two)
.ifdef C128
NAM     = TOKB+$200
.else
NAM     = KWH+NKW
.endif
UV      = NAM+2
UVF     = UV+2
AC      = UVF+1
digits  = AC+2
cprec   = digits+1
opi     = cprec+1
mask    = opi+1
sep     = mask+1
TYP     = sep+1  ; the expression: 0 a number, 1 a string
DIMN    = TYP+1
LVA     = DIMN+1
LVT     = LVA+2
LVX     = LVT+1
VOP     = LVX+1
FW      = VOP+1
FWA     = FW+2
passp   = FWA+2  ; MAKE's errors: the stack,
nerr    = passp+1  ;  how many
        .assert nerr+1 <= TOKB+$300, error, "the pass's variables"

makec:  lda #1
        sta making
start:  jsr hook
.ifdef C128
        lda #0
        sta gfx
        sta draws
.endif
        lda making
        bne @src
        jsr rout                ; RUN: all of the memory, if the REU has room
        bcs @src
        lda morg
        ldx morg+1
        bne @at
@src:   lda srce                ; the code goes behind the source
        ldx srce+1
        clc
        adc #1
        bcc @at
        inx
@at:    sta VARTAB
        stx VARTAB+1
        jsr clr
        jmp compile
make2:  jsr hook
        inc making
        jsr mk2
        jmp finish
; a program MAKE made: as go, when all has been put in its place
mstart: jsr hook
        lda code
        sta R
        lda code+1
        sta R+1
        jsr rt_clr
        jmp go1

hook:   tsx                     ; (the stack as our caller's caller has it)
        inx
        inx
        stx spsave
        ldx #1                  ; BASIC's errors come to us
@v:     lda IERROR,x
        sta olderr,x
        dex
        bpl @v
.ifdef C128
        ldx #5                  ; (BASIC may come with bank 1 in)
@j:     lda errj,x
        sta ERRJMP,x
        dex
        bpl @j
        lda #<ERRJMP
        sta IERROR
        lda #>ERRJMP
        sta IERROR+1
.else
        lda #<herr
        sta IERROR
        lda #>herr
        sta IERROR+1
.endif
        inc hooked
        lda #<BASTOP
        sta MEMSIZ
        lda #>BASTOP
        sta MEMSIZ+1
.ifdef C128
        ldx #cgend-cgcode-1
@g:     lda cgcode,x
        sta CHRGOT,x
        dex
        bpl @g
.endif
        rts

; back to the editor: IERROR its own again, the BASIC ROM out
finish: ldx spsave
        txs
        jsr CLRCHN              ; (CMD)
restore:
.ifdef C128
        jsr b7end
.endif
        jsr rback
        lda hooked
        beq @x
        lda olderr
        sta IERROR
        lda olderr+1
        sta IERROR+1
@x:     lda #0
        sta hooked
        sta running
        sta making
.ifdef C128
        bit MODE80              ; (FAST: nothing to be seen on 40 columns)
        bmi romoff
        jsr rt_slow
.endif
romoff:
.ifndef C128
        lda R6510
        and #$FE
        sta R6510
.endif
        rts
romon:
.ifndef C128
        lda R6510
        ora #$01
        sta R6510
.endif
        rts
rt_end  = finish

; the compiler is done: the program's address in R
go:     ldx #1
@h:     lda heap0,x
        sta heap,x
        lda htop0,x
        sta htop,x
        dex
        bpl @h
go1:    jsr romon
        jsr rt_init
        ldx spsave
        txs
        inc running
        jmp (R)

; PTRGET, called from here: it looks at who calls (the address's low byte)
.ifndef C128
ilptr:  jsr PTRGET
        .assert <(* - 1) <> $2A, error, "PTRGET would not make the variable"
        rts
.endif

; RETURN: not without a GOSUB
rt_ret: tsx
        inx
        inx
        cpx spsave
        beq @no
        pla
        pla
        rts
@no:    ldx #12
        jmp (IERROR)

.ifdef C128
errj:   sta MMU_LCRC
        jmp herr0
.endif
; an error: the compiled program's has its line looked up
herr:                           ; (C128: from gates.inc's herr0)
        cpx #$80
        bcs @old
        lda running
        bne @ours
        jmp c_err               ; (a number too big, when compiling)
.ifndef C128
@old:   lda running             ; READY: 2, a :: line's END, STOP: the end
        lsr a
        bne finish
.else
@old:   lda running             ; READY: 2, the ROM's: its line is done (Y 2),
        lsr a                   ;  or an END, STOP
        beq @of
        cpy #2
        beq @ol
        jsr b7zp
@of:    jmp finish
@ol:    rts
.endif
        jmp (olderr)
@ours:
.ifdef C128
        lsr a                   ; (in a line of the ROM's)
        beq *+5
        jsr b7zp
.endif
        stx errx
        lda #$FF
        sta CURLIN+1
        tsx                     ; the innermost return address in the code
@s:     inx
        cpx #$FE
        bcs @no
        lda $0101,x
        sta R+1
        lda $0100,x
        sta R
        cmp code
        lda R+1
        sbc code+1
        bcc @s
        lda R
        cmp codend
        lda R+1
        sbc codend+1
        bcs @s
        lda R                   ; behind a JSR? (C clear: 2 less)
        sbc #1
        sta P
        lda R+1
        sbc #0
        sta P+1
        ldy #0
        lda (P),y
        cmp #$20
        bne @s
        lda ltop                ; the last line that starts at or before it
        sta P
        lda ltop+1
        sta P+1
@l:     sec
        lda P
        sbc #4
        sta P
        bcs @1
        dec P+1
@1:     ldy #1
        lda (P),y
        cmp #$FF
        beq @no
        iny
        lda R
        cmp (P),y
        iny
        lda R+1
        sbc (P),y
        bcc @no
        ldy #0
        lda (P),y
        sta CURLIN
        iny
        lda (P),y
        sta CURLIN+1
        jmp @l
@no:    ldx errx
c_err:  stx errx                ; the error X in the line CURLIN
        lda #0
        sta mkend+1
        jsr romon
        jsr CLRCHN
        lda #13
        jsr CHROUT
        lda errx
        cmp #30
        beq @brk
        cmp #31
        beq @cant
.ifdef C128
        lda #<B7_ERRTXT         ; one text behind the other
        sta P
        lda #>B7_ERRTXT
        sta P+1
        ldx errx
@m:     dex
        beq @m1
@m2:    jsr rdp
        bpl @m2
        bmi @m
@m1:    lda #'?'
        jsr CHROUT
@l2:    jsr rdp
        pha
        and #$7F
        jsr CHROUT
        pla
        bpl @l2
.else
        asl a
        tax
        lda ERRPTRS-2,x
        sta P
        lda ERRPTRS-1,x
        sta P+1
        lda #'?'
        jsr CHROUT
        ldy #0
@l2:    lda (P),y
        pha
        and #$7F
        jsr CHROUT              ; (it keeps Y)
        iny
        pla
        bpl @l2
.endif
        jsr rt_ptxt
        .byte " ERROR", 0
        jmp inline
@cant:  jsr rt_ptxt
        .byte "?CBASIC CANNOT DO THIS", 0
        jmp inline
@brk:   jsr rt_ptxt
        .byte "BREAK", 0
inline: ldx CURLIN+1            ; ($FF: no line)
        inx
        beq @x
        jsr rt_ptxt
        .byte " IN ", 0
        ldx CURLIN
        lda CURLIN+1
        jsr LINPRT
@x:     lda #13
        jsr CHROUT
        lda making
        beq @f
        jsr romoff
        jmp moreerr             ; (MAKE: the other lines too)
@f:     jmp finish
; what this step does not know
c_cant: ldx #31                 ; (our own number; herr finds the line)
        jmp (IERROR)

; the line LNK tokenized into TOKB, as the ROM's CRUNCH does it (which works
; in BUF only, 88 characters; a listed line may be longer); TXTPTR for
; CHRGET. The keywords are the ROM's (RESLST)
.ifndef C128                    ; (C128: v7.inc)
rom_cru:
        BASIN
        ldy #3
        ldx #0
        stx datafl
@l:     lda (LNK),y
        bne *+5
        jmp @end
        bpl @1
        cmp #T_PI               ; (other shifted characters: passed over)
        beq @put0
        iny
        bne @l
@put0:  jmp @put
@1:     cmp #' '
        beq @put0
        cmp #'"'
        bne *+5
        jmp @q
        bit datafl
        bvs @put0
        cmp #'?'
        bne @2
        lda #T_PRINT
        bne @put
@2:     cmp #'0'
        bcc @kw
        cmp #'<'
        bcc @put0
@kw:    sty si                  ; a word of BASIC's here?
        stx di
        ldx #0
@w:     cmp KW1,x
        beq @t
@nx:    inx
        cpx #NKW
        bne @w
        ldx di
        ldy si
        lda (LNK),y
        bne @put
@t:     stx tokn
        lda KWL,x
        sta WP
        lda KWH,x
        sta WP+1
        sty sj
@c:     ldy sj
        lda (LNK),y
        ldy #0
        sec
        sbc (WP),y
        beq @same
        cmp #$80                ; its last letter, or a short form
        beq @match
        ldx tokn
        ldy si
        lda (LNK),y
        bne @nx
@same:  jsr incwp
        inc sj
        bne @c
@match: ldx di
        ldy sj
        lda tokn
        ora #$80
@put:   sta TOKB,x
        inx
        iny
        cmp #':'
        bne @3
        lda #0
        sta datafl
        jmp @l
@3:     cmp #T_DATA
        bne @4
        lda #$40
        sta datafl
        jmp @l
@4:     cmp #T_REM
        beq @r
        jmp @l
@r:     lda (LNK),y
        beq @end
        sta TOKB,x
        inx
        iny
        bne @r
@q:     sta TOKB,x
        inx
        iny
        lda (LNK),y
        beq @end
        cmp #'"'
        bne @q
        beq @put
@end:   sta TOKB,x
        lda #<(TOKB-1)
        sta TXTPTR
        lda #>(TOKB-1)
        sta TXTPTR+1
        BASOUT
        rts
incwp:  inc WP
        bne @1
        inc WP+1
@1:     rts
; the words' first letters and places, for it
kwinit: BASIN
        lda #<RESLST
        sta WP
        lda #>RESLST
        sta WP+1
        ldx #0
        ldy #0
@l:     lda WP
        sta KWL,x
        lda WP+1
        sta KWH,x
        lda (WP),y
        and #$7F
        sta KW1,x
@s:     lda (WP),y
        php
        jsr incwp
        plp
        bpl @s
        inx
        cpx #NKW
        bne @l
        BASOUT
        rts
datafl: .byte 0
si:     .byte 0
sj:     .byte 0
di:     .byte 0
tokn:   .byte 0

.endif

rom_lin: BASIN
        jsr LINPRT
        BASOUT
        rts
; the compiler's way to BASIC's number reader: the number at TXTPTR to KV
rom_fin:
        BASIN
        lda #0
        sta BITS
        jsr CHRGOT
        jsr FIN
        ldx #<KV
        ldy #>KV
        jsr MOVMF
        BASOUT
        rts

olderr: .word 0
running: .byte 0
making: .byte 0
spsave: .byte 0
errx:   .byte 0
hooked: .byte 0
nvar:   .byte 0
code:   .word 0
codend: .word 0
vbase:  .word 0
KV:     .res 5                  ; the constant just read
.ifndef C128
        .assert * <= $CC00, error, "the runtime runs into xdos64"
.endif

; ======================================================================
        .segment "CSEG"
; the compiler's zero page (the runtime's, which is not running yet, and
; none of what FIN writes)
.ifndef C128
OPA     = $3D                   ; the operand's address, not loaded yet
OPK     = $3F                   ; 0: in the accumulator, 1: a variable at
                                ; OPA, 2: a constant (KV too)
PASS    = $40                   ; 0, 1
TMPN    = $41                   ; temporaries in use
QP      = $49                   ; where it is written: PC + delta (MAKE)
.endif

.ifdef C128
        .import RUNB
.endif
.macro  JSRTO adr               ; write JSR adr
        lda #<(adr)
        ldx #>(adr)
        jsr ejsr
.endmacro
.macro  EXPECT c
        lda #c
        jsr expect
.endmacro

compile:
        lda #0
        sta compact
        lda PNTR
        sta pcol
        jsr kwinit
; from the start; once more, with stubs, if the program does not fit
again:  lda VARTAB
        ldx VARTAB+1
        ldy making
        beq @run
        lda morg
        ldx morg+1
@run:   sta code
        stx code+1
again2: ldx #>$1000             ; (the first pass: only different places)
        lda #0
        sta kbase
        sta kbase+1
        sta vbase
        stx vbase+1
        sta abase
        ldx #>$2000
        stx abase+1
        lda #0
        sta nvar
        sta nk
        sta na
        sta PASS
        sta dfirst
        sta dfirst+1
        sta delta
        sta delta+1
        sta mkend+1
        sta maxl
        sta maxl+1
        lda srce                ; no program
        cmp srca
        bne @prog
        lda srce+1
        cmp srca+1
        bne @prog
        jmp finish
.ifndef C128
@prog:  jsr pass
.else
@prog:  jsr pass
        lda draws               ; it draws: once more, for $4001
        beq @nd
        eor gfx
        beq @nd
        sta gfx
        ldx making
        beq @up
        clc
        adc morg+1
        sta morg+1
        jmp again
@up:    clc                     ; (RUN: morg stays, the source is put aside from it)
        adc VARTAB+1
        sta VARTAB+1
        jmp again
@nd:
.endif
        lda kplace              ; keep.inc: where all goes
        sta WP
        lda kplace+1
        sta WP+1
        ldy #0
@kc:    lda (WP),y
@kd1:   sta TOKB,y
        iny
        bne @kc
        inc WP+1
        inc @kd1+2
        lda @kd1+2
        cmp #>(TOKB+$300)
        bne @kc
        lda #>TOKB
        sta @kd1+2
        jsr places
        pha
        php
        jsr kwinit              ; (it was there)
        plp
        pla
        bcs @big1
        tay
        beq @kd
        jmp again2
@kd:    lda making
        beq @fit
        jmp finish
@big1:  lda compact
        bne @err
        lda #4
        sta compact
        jmp again
@err:   jsr toobig
        ldx #16
        jmp c_err
@fit:   jsr comp2
@z:     lda PC                  ; the variables and the pointers: 0
        cmp heap
        bne @z1
        lda PC+1
        cmp heap+1
        beq @zd
@z1:    lda #0
        jsr emit
        jmp @z
@zd:    lda #0                  ; fini.inc
        tax
        jsr ovget
        jmp LINEB

; fini.inc is done: off; a program that draws first moves the runtime up
; (grun.asm: the page behind it; it takes the program's address, R)
.ifdef C128
off:    lda gfx
        bne *+5
        jmp go
        lda R
        pha
        lda R+1
        pha
        lda #0
        ldx #1
        jsr ovget
        jmp LINEB
.endif

; 256 bytes to LINEB, from fini.inc's place + A/X: the REU, or the editor
ovget:  clc
        adc kfini
        sta WP
        txa
        adc kfini+1
        sta WP+1
        lda reuout
        beq @cp
        lda WP
        sta LNK
        lda WP+1
        sta LNK+1
        jmp rline               ; (LNK = LINEB, as it was)
@cp:    tay
@l:     lda (WP),y
        sta LINEB,y
        iny
        bne @l
        rts

mk2:
        lda morg                ; (KF: 0s to where the code starts)
        sta WP
        lda morg+1
        sta WP+1
@p:     lda WP
        cmp code
        lda WP+1
        sbc code+1
        bcs comp2
        lda #0
        jsr CHROUT
        inc WP
        bne @p
        inc WP+1
        bne @p
; the second pass, the constants
comp2:  lda #1
        sta PASS
        jsr pass
        ldy #0                  ; the stubs: LDA #, LDY #, JMP
@s:     cpy nstub
        beq @k0
        sty VX
        jsr stget
        lda AYL
        ldx AYH
        jsr eay
        lda RL
        ldx RH
        jsr ejmp
        jsr flush
        ldy VX
        iny
        bne @s
@k0:    ldx #0
        stx VX
@k:     ldx VX
        cpx nk
        beq @x
        jsr kptr
        ldy #0
@kc:    lda (WP),y
        sty sep
        jsr emit
        ldy sep
        iny
        cpy #5
        bne @kc
        jsr flush
        inc VX
        bne @k
@x:     rts

; a line is compiled. The first pass: how long its code is, at most (maxl).
; MAKE's second: from the buffer behind the source (obuf) to the file
lineend:
        lda making
        beq @x
        lda PASS
        bne flush
        sec
        lda PC
        sbc lpc
        tax
        lda PC+1
        sbc lpc+1
        cpx maxl
        tay
        sbc maxl+1
        bcc setd
        stx maxl
        sty maxl+1
        bcs setd
@x:     rts
flush:  lda making
        beq @x
        lda obuf
        sta QP
        lda obuf+1
        sta QP+1
@l:     lda lpc
        cmp PC
        bne @o
        lda lpc+1
        cmp PC+1
        beq setd
@o:     ldy #0
        lda (QP),y
        jsr CHROUT
        inc QP
        bne @1
        inc QP+1
@1:     inc lpc
        bne @l
        inc lpc+1
        bne @l
@x:     rts
setd:   ldx PC                  ; (the next goes to obuf again)
        ldy PC+1
        stx lpc
        sty lpc+1
        lda making
        beq @x
        sec
        lda obuf
        sbc lpc
        sta delta
        lda obuf+1
        sbc lpc+1
        sta delta+1
@x:     rts

; X/Y = X/Y + 5 * A
add5:   sta WP
        lda #0
        sta WP+1
        lda WP
        asl a
        rol WP+1
        asl a
        rol WP+1
        clc
        adc WP
        bcc @1
        inc WP+1
@1:     sta WP
        txa
        clc
        adc WP
        tax
        tya
        adc WP+1
        tay
        rts

; ---- once through the source ----------------------------------------
pass:   tsx                     ; (moreerr's)
        stx passp
        lda #0
        sta nerr
.ifdef C128
        jsr v7init
.endif
        lda code
        sta PC
        lda code+1
        sta PC+1
        jsr setd
        lda MEMSIZ
        sta LNP
        lda MEMSIZ+1
        sta LNP+1
        lda srca
        sta SRP
        lda srca+1
        sta SRP+1
        lda VARTAB
        sta FP
        lda VARTAB+1
        sta stb+1
        clc
        adc compact
        sta FP+1
        lda VARTAB
        sta stb
        lda PASS
        beq @st
        lda making
        bne @st
        lda htop                ; (the code is where it was)
        sta stb
        lda htop+1
        sec
        sbc #4
        sta stb+1
@st:    lda #0
        sta nstub
        sta aypc+1
        sta ilused
        sta nfi
        sta dlon
        sta dotn
        sta dotn+1
        ldx PASS
        bne *+5
        sta nkf
        lda #<dfirst            ; the first DATA's address goes there
        sta DLK
        lda #>dfirst
        sta DLK+1
        lda #0
        sta lastdiv
        sta lastdiv+1
        sta lastrel
        sta lastrel+1
line:   lda SRP
        sta LNK
        lda SRP+1
        sta LNK+1
        lda reuout
        beq @here
        jsr rline               ; (LNK = LINEB)
@here:  jsr prog
        lda #0
        sta TMPN
        tay
        lda (LNK),y
        bne @l
.ifdef C128
        jsr v7end
.endif
        lda #$FF                ; the end: a last entry, and END
        sta CURLIN
        sta CURLIN+1
        jsr entryln
        lda #<rt_end
        ldx #>rt_end
        jsr ejmp
.ifndef C128
        lda ilused              ; what :: needs behind it, if one is there
        beq @ne
        lda #<ILO5
        ldx #>ILO5
        jsr ovget
        jsr LINEB
.endif
@ne:    lda nerr
        beq *+5
        jmp errend
        jmp lineend
@l:     iny
        lda (LNK),y
        sta CURLIN
        iny
        lda (LNK),y
        sta CURLIN+1
        jsr entryln
        jsr rom_cru
next:   jsr CHRGET
stmt:   cmp #0
        beq endln
        cmp #':'
        beq colon
        ldx #0
        stx OPK
        jsr dispatch
        jsr CHRGOT
        cmp #0
        beq endln
        cmp #':'
        beq colon
syntax: ldx #11
        jmp c_err
colon:  ldy #1                  ; :: the rest of the line is BASIC's own
        lda (TXTPTR),y
        cmp #':'
        bne next
.ifdef C128
        jsr CHRGET
        jsr vline
.else
        jsr CHRGET
        lda LINEB               ; (the line's length, with the REU)
        pha
        lda #<ILO3
        ldx #>ILO3
        jsr ovget
        jsr LINEB
        pla
        sta LINEB
.endif
endln:
.ifdef C128
        jsr v7line
.endif
        ldy #0
        lda (LNK),y
        clc
        adc SRP
        sta SRP
        bcc @1
        inc SRP+1
@1:     jsr lineend
        jmp line
; MAKE, the first pass: an error is told, then on with the next line (10 at
; most); no file
moreerr:
        lda PASS
        bne errend
        inc nerr
        lda nerr
        cmp #10
        bcs errend
        ldx CURLIN+1            ; (the end's own, no line: enough)
        inx
        beq errend
        ldx passp
        txs
        lda PNTR
        sta pcol
        jmp endln
errend: lda #0
        sta mkend+1
        jmp finish

clr:    lda VARTAB              ; no variables
        sta ARYTAB
        sta STREND
        lda VARTAB+1
        sta ARYTAB+1
        sta STREND+1
        lda MEMSIZ
        sta FRETOP
        lda MEMSIZ+1
        sta FRETOP+1
        rts

; one line more: a block that fills in 8 steps, the number (MAKE's second pass:
; the output is the file)
prog:   inc dotn
        bne @1
        inc dotn+1
@1:     lda making
        and PASS
        bne @x
        lda dotn
        and #7
        tax
        lda #0
        cpx #4                  ; the fuller four are others, reversed
        rol a
        sta RVS
        lda blocks,x
        jsr CHROUT
        lda #0
        sta RVS
        lda #' '
        jsr CHROUT
        ldx dotn
        lda dotn+1
        jsr rom_lin
        lda #' '                ; (over the first pass's)
        jsr CHROUT
        jsr CHROUT
        lda pcol
        sta PNTR
@x:     rts
blocks: .byte $A4, $AF, $B9, $A2, $B8, $B7, $A3, $20
; the line CURLIN starts at PC
entryln:
        sec
        lda LNP
        sbc #4
        sta LNP
        bcs @1
        dec LNP+1
@1:     lda FP
        cmp LNP
        lda FP+1
        sbc LNP+1
        bcs @m
        ldy #0
        lda CURLIN
        sta (LNP),y
        iny
        lda CURLIN+1
        sta (LNP),y
        iny
        lda PC
        sta (LNP),y
        iny
        lda PC+1
        sta (LNP),y
        rts
@m:     ldx #16
        jmp c_err

dispatch:
        ldx #NSTM-1
@s:     cmp stmtok,x
        beq @f
        dex
        bpl @s
        jsr letter
        bcs @name
        cmp #T_END              ; another of BASIC's words?
        bcc @sy
.ifdef C128
        cmp #$CB                ; (TO, NOT, OR ...: a name with one in it)
        bcs :+
        cmp #$A3
        bcs @sy
:
        jmp romst
.else
        cmp #$A3                ; (TO, NOT, OR ...: a name with one in it)
        bcs @sy
        jmp c_cant
.endif
@sy:    jmp syntax
@name:  jsr isplot
        bne @let
        jmp s_plot
@let:   jmp s_let
@f:     lda stmhi,x
        pha
        lda stmlo,x
        pha
        rts
.define STMS s_end-1, s_for-1, s_next-1, s_dim-1, s_letw-1, s_goto-1, s_if-1, s_gosub-1, s_ret-1, s_rem-1, s_stop-1, s_poke-1, s_print-1, s_go-1, s_input-1, s_read-1, s_rest1-1, s_on-1, s_clr-1, s_sys-1, s_get-1, s_data-1, s_def-1, s_run-1, s_open-1, s_close-1, s_cmd-1, s_printn-1, s_inputn-1, s_wait-1, s_load-1
.ifdef C128
.define STM7 s_else-1, s_do-1, s_loop-1, s_exit-1, s_scnclr-1, s_x2-1
.endif
stmtok: .byte T_END, T_FOR, T_NEXT, T_DIM, T_LET, T_GOTO, T_IF, T_GOSUB, T_RETURN, T_REM, T_STOP, T_POKE, T_PRINT, T_GO
        .byte T_INPUT, T_READ, T_RESTORE, T_ON, T_CLR, T_SYS, T_GET, T_DATA, T_DEF, T_RUN
        .byte T_OPEN, T_CLOSE, T_CMD, T_PRINTN, T_INPUTN, T_WAIT, T_LOAD
.ifdef C128
        .byte T_ELSE, T_DO, T_LOOP, T_EXIT, T_SCNCLR, T_X2
.endif
NSTM    = * - stmtok
stmlo:  .lobytes STMS
.ifdef C128
        .lobytes STM7
.endif
stmhi:  .hibytes STMS
.ifdef C128
        .hibytes STM7
.endif

; ---- what is written --------------------------------------------------
emit:   ldy PASS
        beq @1
        pha
        lda PC
        clc
        adc delta
        sta QP
        lda PC+1
        adc delta+1
        sta QP+1
        pla
        ldy #0
        sta (QP),y
@1:     inc PC
        bne @x
        inc PC+1
@x:     rts
ejsr:   pha                     ; JSR A/X
        lda #0
        sta stubd
        lda compact
        beq @n
        lda PC                  ; behind LDA #, LDY #: a stub for the three
        cmp aypc
        bne @n
        lda PC+1
        cmp aypc+1
        bne @n
        lda #0                  ; (once: PC goes back)
        sta aypc+1
        pla
        jsr stub
        pha
@n:     lda #$20
        bne ej
ejmp:   pha
        lda #$4C
ej:     jsr emit
.ifdef C128
        cpx #>RUNB+$20          ; the runtime: higher in a program that draws
        bcs @r
        lda gfx
        beq @r
        pla
        pha
        cmp #<gates9
        txa
        sbc #>gates9
        txa
        bcs @u
        adc #$EA                ; (a gate: lower, below the ROM)
        bne @t                  ; (always)
@u:     clc
        adc gfx
@t:     tax
@r:
.endif
        pla
        jsr emit
        txa
        jmp emit
eay:    sta AYL
        stx AYH
        pha                     ; LDA #A, LDY #X
        lda #$A9
        jsr emit
        pla
        jsr emit
        lda #$A0
        jsr emit
        txa
        jsr emit
        lda PC
        sta aypc
        lda PC+1
        sta aypc+1
        rts
; stubs, when memory is short: LDA #AYL, LDY #AYH, JSR A/X (7 bytes) once
; behind the code, a JSR to it (3) here. Four columns of 256 at stb; both
; passes meet them in the same order. Back: A/X where to; none left: as it was
stub:   sta RL
        stx RH
        ldy #0
@w:     lda stb
        sta WP
        lda stb+1
        sta WP+1
@s:     cpy nstub
        beq @new
        lda (WP),y
        cmp AYL
        bne @nx
        inc WP+1
        lda (WP),y
        cmp AYH
        bne @nw
        inc WP+1
        lda (WP),y
        cmp RL
        bne @nw
        inc WP+1
        lda (WP),y
        cmp RH
        beq @f
@nw:    iny
        bne @w
@nx:    iny
        bne @s
@new:   cpy #255
        bne @room
        lda RL                  ; (no more)
        ldx RH
        rts
@room:  inc nstub
        ldx #0
@p:     lda AYL,x
        sta (WP),y
        inc WP+1
        inx
        cpx #4
        bne @p
@f:     inc stubd
        sec
        lda PC
        sbc #4
        sta PC
        bcs staddr
        dec PC+1
staddr: sty WP                  ; codend + 7 * Y
        lda #0
        sta WP+1
        tya
        ldx #3
@a:     asl a
        rol WP+1
        dex
        bne @a
        sec
        sbc WP
        bcs @b
        dec WP+1
        sec
@b:     clc
        adc codend
        pha
        lda WP+1
        adc codend+1
        tax
        pla
        rts
; the stub Y: AYL, AYH, RL, RH
stget:  lda stb
        sta WP
        lda stb+1
        sta WP+1
        ldx #0
@l:     lda (WP),y
        sta AYL,x
        inc WP+1
        inx
        cpx #4
        bne @l
        rts
eopa:   jsr realk
        lda OPA                 ; LDA/LDY the operand's address
        ldx OPA+1
        jmp eay

; the operand into the accumulator, if it is not there
force:  lda TYP
        bne mism
        lda OPK
        beq @x
        cmp #2
        bne @v
        lda KV
        bne @v
        lda KV+1                ; a whole number: at once
        ldx KV+2
        jsr eay
        JSRTO rt_ldi
        jmp @d
@v:     jsr eopa
        JSRTO rt_ld
@d:     lda #0
        sta OPK
@x:     rts

mism:   ldx #22                 ; ?TYPE MISMATCH
        jmp c_err
; JMP to a place not known yet; land: it is here
fwd:    lda #$4C
        jsr emit
fwdw:   lda PC
        sta FWA
        lda PC+1
        sta FWA+1
        jsr fslot
        lda SLP
        sta FW
        lda SLP+1
        sta FW+1
        rts
; two bytes for an address not known yet; SLP: where putpc puts it. MAKE's
; code is gone by then: a table behind the source (at FP), from the first pass
fslot:   lda making
        bne @m
        lda PC
        sta SLP
        lda PC+1
        sta SLP+1
        lda #0
        jsr emit
        lda #0
        jmp emit
@m:     lda FP
        sta SLP
        sta WP
        clc
        adc #2
        sta FP
        lda FP+1
        sta SLP+1
        sta WP+1
        adc #0
        sta FP+1
        ldy #0
        lda PASS
        bne @r
        tya                     ; (0: DATA's last)
        sta (WP),y
        iny
        sta (WP),y
@r:     ldy #0
        lda (WP),y
        pha
        iny
        lda (WP),y
        tax
        pla
        jsr emit
        txa
        jmp emit
land:   lda FW
        sta WP
        lda FW+1
        sta WP+1
; the address PC written to WP
putpc:  lda making
        ora PASS
        beq @x
        ldy #0
        lda PC
        sta (WP),y
        iny
        lda PC+1
        sta (WP),y
@x:     rts

; ---- reading ----------------------------------------------------------
expect: sta VX
        jsr CHRGOT
        cmp VX
        bne synt1
        jmp CHRGET
synt1:  jmp syntax

letter: cmp #'A'                ; C: A is a letter
        bcc @n
        cmp #'Z'+1
        bcs @n
        sec
        rts
@n:     clc
        rts

; a name at TXTPTR to NAM; A = the character behind it
getname:
        jsr CHRGOT
        jsr letter
        bcc synt1
        sta NAM
        lda #0
        sta NAM+1
@l:     jsr CHRGET
        bcc @a                  ; a digit
        jsr letter
        bcc @end
@a:     ldx NAM+1
        bne @l
        jsr CHRGOT
        sta NAM+1
        bne @l
@end:   jsr CHRGOT
        cmp #'$'
        beq @s
        cmp #'%'
        bne @x
        lda NAM
        ora #$80
        sta NAM
@s:     lda NAM+1
        ora #$80
        sta NAM+1
        jmp CHRGET
@x:     rts
; NAM's type: A = 0 a number, 1 a string, 2 an integer (and Z)
nty:    lda NAM+1
        bpl @0
        lda #1
        bit NAM
        bpl @x
        asl a
        rts
@0:     lda #0
@x:     rts

; the type of the variable X, just found: nty, or 2: REM ** FI
vtyp:   txa
        ldy nfi
@l:     dey
        bmi nty
        cmp fil,y
        bne @l
        lda #2
        rts
; the variable NAM: its address to OPA, its number to X
findvar:
        ldx #0
@s:     cpx nvar
        beq @new
        lda vtab0,x
        cmp NAM
        bne @n
        lda vtab1,x
        cmp NAM+1
        beq @f
@n:     inx
        bne @s
@new:   inc nvar
        beq toomany
        lda NAM
        sta vtab0,x
        lda NAM+1
        sta vtab1,x
@f:     stx VX
        txa
        ldx vbase
        ldy vbase+1
        jsr add5
        stx OPA
        sty OPA+1
        ldx VX
        rts
toomany:
        ldx #16
        jmp c_err

; the array NAM with DIMN indices: its pointer's address to OPA
findarr:
        ldx #0
@s:     cpx na
        beq @new
        lda atab0,x
        cmp NAM
        bne @n
        lda atab1,x
        cmp NAM+1
        beq @f
@n:     inx
        cpx #64
        bne @s
        beq toomany
@new:   cpx #64
        beq toomany
        inc na
        lda NAM
        sta atab0,x
        lda NAM+1
        sta atab1,x
        lda DIMN
        sta atabn,x
@f:     lda atabn,x
        cmp DIMN
        beq *+7
        ldx #18                 ; ?BAD SUBSCRIPT
        jmp c_err
        txa
        asl a
        clc
        adc abase
        sta OPA
        lda abase+1
        adc #0
        sta OPA+1
        rts

kptr:   txa                     ; WP = the constant X in the table
        pha
        ldx #<ktab
        ldy #>ktab
        jsr add5
        stx WP
        sty WP+1
        pla
        tax
        rts

; the constant KV: its address to OPA
findk:  lda #2                  ; (an entry only when it is used: realk)
        sta OPK
        rts
realk:  lda OPK
        cmp #2
        bne rkx
        ldx #0
@s:     cpx nk
        beq @new
        jsr kptr
        ldy #4
@c:     lda (WP),y
        cmp KV,y
        bne @n
        dey
        bpl @c
        bmi @f
@n:     inx
        bne @s
@new:   cpx #NK
        bne *+5
        jmp toomany
        inc nk
        jsr kptr
        ldy #4
@w:     lda KV,y
        sta (WP),y
        dey
        bpl @w
@f:     txa
        ldx kbase
        ldy kbase+1
        jsr add5
        stx OPA
        sty OPA+1
        lda #1
        sta OPK
rkx:    rts

; a number: $hex or decimal. KV, OPA, OPK; UVF: 1 if it is a whole one of
; 0 to 65535, UV
number: jsr CHRGOT
        cmp #'$'
        bne dec1
        lda #0
        sta UV
        sta UV+1
        sta digits
@h:     jsr CHRGET
        bcs @a
        and #$0F
        bpl @d
@a:     cmp #T_DEF              ; BASIC made a word of it
        beq @def
.ifdef C128
        cmp #T_DEC
        beq @dec
.endif
        cmp #'A'
        bcc @end
        cmp #'G'
        bcs @end
        sbc #'A'-10-1
@d:     jsr hexdig
        jmp @h
.ifdef C128
@dec:   lda #13
        jsr hexdig
        lda #14
        jsr hexdig
        lda #12
        bne @d
.endif
@def:   lda #13
        jsr hexdig
        lda #14
        jsr hexdig
        lda #15
        jmp @d
@end:   lda digits
        beq synt2
        cmp #5
        bcs synt2
        lda #2                  ; (UVF 2: hex)
        bne uvs
synt2:  jmp syntax
hexdig: ldx #4
@s:     asl UV
        rol UV+1
        dex
        bne @s
        ora UV
        sta UV
        inc digits
        rts
; decimal
dec1:   lda TXTPTR
        pha
        lda TXTPTR+1
        pha
        lda #0
        sta UV
        sta UV+1
        jsr CHRGOT
@l:     bcs @end
        and #$0F
        sta digits
        jsr times10
        bcs decfin
        jsr CHRGET
        jmp @l
@end:   cmp #'.'
        beq decfin
        cmp #'E'
        beq decfin
        pla
        pla
uvk:    lda #1                  ; UV to KV
uvs:    sta UVF
        lda #0
        sta KV+3
        sta KV+4
        lda UV+1
        bmi @big
        sta KV+2
        lda UV
        sta KV+1
        lda #0
        sta KV
        jmp findk
@big:   and #$7F                ; 32768 to 65535: floating
        sta KV+1
        lda UV
        sta KV+2
        lda #$90
        sta KV
        jmp findk
decfin:   pla                     ; a fraction, an exponent, a big one
        sta TXTPTR+1
        pla
        sta TXTPTR
        jsr rom_fin
        lda #0
        sta UVF
        lda KV
        bne @k
        sta KV+1
        sta KV+2
        sta KV+3
        sta KV+4
@k:     jmp findk

; UV = UV * 10 + digits; C: over 65535
times10:
        lda UV
        sta WP
        lda UV+1
        sta WP+1
        asl UV
        rol UV+1
        bcs @x
        asl UV
        rol UV+1
        bcs @x
        lda UV
        adc WP
        sta UV
        lda UV+1
        adc WP+1
        sta UV+1
        bcs @x
        asl UV
        rol UV+1
        bcs @x
        lda UV
        adc digits
        sta UV
        bcc @x
        inc UV+1
        bne @ok
        sec
        rts
@ok:    clc
@x:     rts

; a line number to LINNUM
linenum:
        lda #0
        sta UV
        sta UV+1
        jsr CHRGOT
        bcs synt3
@l:     and #$0F
        sta digits
        jsr times10
        bcs synt3
        jsr CHRGET
        bcc @l
        lda UV
        sta LINNUM
        lda UV+1
        sta LINNUM+1
        rts
synt3:  jmp syntax

; the address of the line LINNUM to WP
findln: lda MEMSIZ
        sta VX
        lda MEMSIZ+1
        sta VX+1
@l:     sec
        lda VX
        sbc #4
        sta VX
        bcs @1
        dec VX+1
@1:     ldy #1
        lda (VX),y
        cmp LINNUM+1
        bne @n
        dey
        lda (VX),y
        cmp LINNUM
        beq @f
        iny
        lda (VX),y
@n:     cmp #$FF
        bne @l
        ldx #17                 ; ?UNDEF'D STATEMENT
        jmp c_err
@f:     ldy #2
        lda (VX),y
        sta WP
        iny
        lda (VX),y
        sta WP+1
        rts

; ---- expressions ------------------------------------------------------
; The left number is in the accumulator; a right one that is only a name or
; a constant is used where it is, a longer one goes through temporaries.

; the operator at TXTPTR: X its number, A how strong it is; C: none
opinfo: jsr CHRGOT
        ldx #9
@s:     cmp optok,x
        beq @f
        dex
        bpl @s
        sec
        rts
@f:     lda opprec,x
        clc
        rts
optok:  .byte T_PLUS, T_MINUS, T_MINUS+1, T_MINUS+2, T_MINUS+3, T_MINUS+4, T_MINUS+5, T_GT, T_EQ, T_LT
opprec: .byte 60, 60, 70, 70, 90, 30, 20, 50, 50, 50
optlo:  .byte <rt_add, <rt_sub, <rt_mul, <rt_div, <rt_pow, <rt_and, <rt_or, <rt_cmp
opthi:  .byte >rt_add, >rt_sub, >rt_mul, >rt_div, >rt_pow, >rt_and, >rt_or, >rt_cmp
rello:  .byte 0, <rt_gt, <rt_eq, <rt_ge, <rt_lt, <rt_ne, <rt_le
relhi:  .byte 0, >rt_gt, >rt_eq, >rt_ge, >rt_lt, >rt_ne, >rt_le
P_NOT   = 40
P_NEG   = 80
P_REL   = 50

; an expression in the accumulator
exprf:  lda #0
exprp:  jsr expr
        jmp force
; an expression of operators stronger than A: in the accumulator or, OPK,
; where it is
expr:   pha
        tsx
        cpx #$50                ; (KEEP is below)
        bcs @ok
        ldx #25                 ; ?FORMULA TOO COMPLEX
        jmp c_err
@ok:    jsr primary
exl:    lda TYP
        beq *+5
        jmp sexl
        jsr opinfo
        bcs @done
        sta cprec
        pla
        pha
        cmp cprec
        bcc @op
@done:  pla
        rts
@op:    stx opi
        jsr force
        lda #0
        sta mask
        lda cprec
        cmp #P_REL
        bne @one
        jsr rels
        lda #7
        sta opi
        bne @right
@one:   jsr CHRGET
@right: jsr simple
        bcs @long
        jsr writeop
        jmp exl
@long:  lda TMPN
        jsr tempst
        lda opi
        pha
        lda mask
        pha
        lda TMPN
        pha
        inc TMPN
        lda cprec
        jsr expr
        lda TYP
        beq *+5
        jmp mism
        lda OPK
        bne @p
        lda TMPN
        jsr tempst              ; (OPA = it)
@p:     jsr realk
        lda #0
        sta OPK
        pla
        sta TMPN
        lda OPA
        pha
        lda OPA+1
        pha
        lda TMPN
        jsr tempad
        jsr eopa
        JSRTO rt_ld
        pla
        sta OPA+1
        pla
        sta OPA
        pla
        sta mask
        pla
        sta opi
        jsr writeop
        jmp exl
bits:   .byte 1, 2, 4
rels:   lda #0                  ; > = < in any order: mask
        sta mask
@l:     jsr CHRGOT
        sec
        sbc #T_GT
        cmp #3
        bcs @x
        tax
        lda bits,x
        ora mask
        sta mask
        jsr CHRGET
        jmp @l
@x:     lda mask
        cmp #7
        beq *+3
        rts
        jmp synt3

; a string is SD: + and the comparisons; the left one waits (rt_spu)
sexl:   jsr opinfo
        bcs @done
        sta cprec
        pla
        pha
        cmp cprec
        bcc @op
@done:  pla
        rts
@op:    lda cprec
        cmp #P_REL
        beq @rel
        cpx #0                  ; (+)
        beq *+5
        jmp mism
        JSRTO rt_spu
        jsr CHRGET
        lda #60
        jsr exprs
        JSRTO rt_cat
        jmp exl
@rel:   jsr rels
        lda mask
        pha
        JSRTO rt_spu
        lda #P_REL
        jsr exprs
        JSRTO rt_scmp
        pla
        sta mask
        lda #0
        sta TYP
        sta OPK
        jsr erel
        jmp exl
; a string's expression, of operators stronger than A
exprs0: lda #0
exprs:  jsr expr
        lda TYP
        beq *+3
        rts
        jmp mism

; the operator opi with the operand at OPA
writeop:
        jsr eopa
        ldy opi
        lda optlo,y
        ldx opthi,y
        jsr ejsr
        lda #0
        sta OPK
        ldy opi
        cpy #3
        bne @1
        lda PC
        sta lastdiv
        lda PC+1
        sta lastdiv+1
        rts
@1:     ldy mask
        beq erelx
erel:   ldy mask
        lda rello,y
        ldx relhi,y
        jsr ejsr
        lda PC
        sta lastrel
        lda PC+1
        sta lastrel+1
erelx:  rts

tempad: cmp #NTEMP              ; the temporary A: its address to OPA
        bcs @m
        ldx #<temps
        ldy #>temps
        jsr add5
        stx OPA
        ldx #0                  ; (not a constant to be looked up)
        stx OPK
        sty OPA+1
        rts
@m:     ldx #25
        jmp c_err
tempst: jsr tempad
        jsr eopa
        JSRTO rt_st
        rts

; only a name or a constant, and no stronger operator behind it? C clear:
; OPA, OPK
simple: lda TXTPTR
        pha
        lda TXTPTR+1
        pha
        jsr CHRGOT
        bcc @num
        cmp #'$'
        beq @num
        cmp #'.'
        beq @num
        jsr letter
        bcc @no
        jsr getname
        cmp #'('
        beq @no
        jsr special
        bcs @no
        jsr nty
        cmp #1
        beq @no
        jsr findvar
        lda #1
        sta OPK
        bne @op
@num:   jsr number
@op:    jsr opinfo
        bcs @yes
        cmp cprec
        beq @yes
        bcs @no
@yes:   pla
        pla
        clc
        rts
@no:    pla
        sta TXTPTR+1
        pla
        sta TXTPTR
        sec
        rts

; NAM is TI (A = 1), ST (2), TI$ (3)? C
special:
        ldx #1
        lda NAM
        cmp #'T'
        bne @s
        lda NAM+1
        cmp #'I'
        beq @y
        ldx #3
        cmp #'I'+$80
        beq @y
@n:     clc
        rts
@s:
.ifdef C128
        cmp #'D'                ; DS (4), DS$ (5)
        bne @s1
        lda NAM+1
        ldx #4
        cmp #'S'
        beq @y
        inx
        cmp #'S'+$80
        beq @y
        bne @n
@s1:    cmp #'E'                ; ER, EL: TRAP's, and TRAP we do not have
        bne @s2
        lda NAM+1
        cmp #'R'
        beq @s3
        cmp #'L'
        bne @n
@s3:    jmp c_cant
@s2:
.endif
        cmp #'S'
        bne @n
        lda NAM+1
        cmp #'T'
        bne @n
        inx
@y:     txa
        sec
        rts

primary:
        lda #0
        sta TYP
        sta OPK
        jsr CHRGOT
        bcs @1
@num:   jmp number
@1:     cmp #'$'
        beq @num
        cmp #'.'
        beq @num
        cmp #'"'
        bne *+5
        jmp strlit
        cmp #'('
        bne @2
        jsr CHRGET
        lda #0
        jsr expr
        EXPECT ')'
        rts
@2:     cmp #T_PLUS
        bne @3
        jsr CHRGET
        jmp primary
@3:     cmp #T_MINUS
        bne @4
        jsr CHRGET
        lda #P_NEG
        jsr expr
        lda OPK
        cmp #2
        beq negk
        jsr force
        JSRTO rt_neg
        rts
@4:     cmp #T_NOT
        bne @5
        jsr CHRGET
        lda #P_NOT
        jsr exprp
        JSRTO rt_not
        rts
@5:     cmp #T_PI
        bne @6
        jsr CHRGET
        ldx #4
@pi:    lda pi,x
        sta KV,x
        dex
        bpl @pi
        lda #0
        sta UVF
        jmp findk
@6:     jsr letter
        bcs name
        jmp func
pi:     .byte $82, $49, $0F, $DA, $A1

negk:   lda KV                  ; the constant's sign turned
        bne @f
        sec
        sbc KV+1
        sta KV+1
        lda #0
        sbc KV+2
        sta KV+2
        jmp @x
@f:     lda KV+1
        eor #$80
        sta KV+1
@x:     lda #0
        sta UVF
        jmp findk

name:   jsr getname
        cmp #'('
        beq namarr
        jsr special
        bcs @sp
        jsr findvar
        jsr vtyp
        cmp #1
        beq @str
        lda #1
        sta OPK
        rts
@str:   jsr eopa
        JSRTO rt_sl
        jmp instr
@sp:
.ifdef C128
        ldx #0
        cmp #4
        bcc @s2
        beq *+3
        inx
        jmp romds
@s2:
.endif
        cmp #2
        beq nst
        bcs @tis
        JSRTO rt_ti
        jmp inacc
@tis:   JSRTO rt_tis
instr:  lda #1                  ; a string is SD
        sta TYP
        bne inac1
nst:     JSRTO rt_status
inacc:  lda #0                  ; a number is in the accumulator
        sta TYP
inac1:  lda #0
        sta OPK
        rts
namarr: jsr index
        jsr nty
        pha
        ldy #0
        cmp #1
        bne *+4
        ldy #2
        jsr elem
        pla
        cmp #1
        beq instr
        bne inacc

; what is done with the element of OPA's array, DIMN indices: Y 0 a number
; read, 1 its address kept (AP), 2 a string read
elem:   tya
        pha
        jsr eopa
        lda DIMN
        cmp #1
        beq @1
        pha
        lda #$A2                ; LDX #
        jsr emit
        pla
        jsr emit
        JSRTO rt_eln
        pla
        tay
        lda elnlo,y
        ldx elnhi,y
        jmp ejsr
@1:     pla
        tay
        lda el1lo,y
        ldx el1hi,y
        jmp ejsr
elnlo:  .byte <rt_ldp, <rt_ap, <rt_sdp
elnhi:  .byte >rt_ldp, >rt_ap, >rt_sdp
el1lo:  .byte <rt_ell, <rt_els, <rt_ells
el1hi:  .byte >rt_ell, >rt_els, >rt_ells

; the indices of the array NAM (at its bracket): one in the accumulator,
; more waiting; DIMN how many; OPA the array's pointer
index:  lda #0                  ; (DIM: all wait)
indexw: sta VX
        lda NAM
        pha
        lda NAM+1
        pha
        lda VX
        pha
        lda #0
@l:     pha                     ; how many so far
        jsr CHRGET
        jsr exprf
        pla
        clc
        adc #1
        sta DIMN
        jsr CHRGOT
        cmp #','
        beq @w
        ldx DIMN
        dex
        bne @w1                 ; (the last of several, too)
        pla
        pha
        beq @end
@w1:    lda DIMN
        pha
        JSRTO rt_ixp
        pla
        sta DIMN
@end:   EXPECT ')'
        pla
        pla
        sta NAM+1
        pla
        sta NAM
        jmp findarr
@w:     lda DIMN
        cmp #12
        bcs cant1
        pha
        JSRTO rt_ixp
        pla
        jmp @l
cant1:  jmp c_cant

; "a text": behind the call, its length first
strlit: JSRTO rt_slit
        ldy #0                  ; its length
@n:     iny
        lda (TXTPTR),y
        beq @e
        cmp #'"'
        bne @n
@e:     dey
        tya
        jsr emit
@l:     inc TXTPTR
        bne @1
        inc TXTPTR+1
@1:     ldy #0
        lda (TXTPTR),y
        beq @x
        cmp #'"'
        beq @q
        jsr emit
        jmp @l
@q:     jsr CHRGET
@x:     jmp instr

; the functions of strings, and FN
sfunc:  sec
        sbc #T_LEN
        pha
        jsr CHRGET
        EXPECT '('
        pla
        pha
        tax
        lda sfarg,x
        beq @num
        jsr exprs0
        pla
        pha
        cmp #T_LEFT-T_LEN
        bcc @one
        JSRTO rt_spu            ; LEFT$, RIGHT$, MID$
        EXPECT ','
        jsr exprf
        pla
        pha
        cmp #T_MID-T_LEN
        bne @one
        JSRTO rt_ixb
        jsr CHRGOT
        cmp #','
        beq @len
        pla
        lda #T_MID-T_LEN+1
        pha
        bne @one
@len:   jsr CHRGET
@num:   jsr exprf
@one:   EXPECT ')'
        pla
        tay
        cpy #T_VAL-T_LEN
        beq @n
        cpy #T_ASC-T_LEN
        beq @n
        cpy #0
        beq @n
        jsr @call
        jmp instr
@n:     jsr @call
        jmp inacc
@call:  lda sflo,y
        ldx sfhi,y
        jmp ejsr
sfarg:  .byte 1, 0, 1, 1, 0, 1, 1, 1
sflo:   .byte <rt_len, <rt_str, <rt_val, <rt_asc, <rt_chrs, <rt_left, <rt_right, <rt_mid, <rt_mid2
sfhi:   .byte >rt_len, >rt_str, >rt_val, >rt_asc, >rt_chrs, >rt_left, >rt_right, >rt_mid, >rt_mid2
; FN A(X)
fnname: jsr CHRGET              ; its name, as BASIC has it: the first
        jsr getname             ; character's top bit
        jsr nty
        beq *+5
        jmp mism
        lda NAM
        ora #$80
        sta NAM
        rts
fncall: jsr fnname
        lda NAM
        pha
        lda NAM+1
        pha
        EXPECT '('
        jsr exprf
        EXPECT ')'
        pla
        sta NAM+1
        pla
        sta NAM
        jsr findvar
        lda #$A2                ; LDX # the temporaries in use
        jsr emit
        lda TMPN
        jsr emit
        jsr eopa
        JSRTO rt_fn
        jmp inacc

; a function
func:   cmp #T_FN
        beq fncall
.ifdef C128
        cmp #T_PI
        bcs @f7
        cmp #T_GO+1
        bcc @f7
        jmp func7
@f7:
.endif
        cmp #T_SGN
        bcs *+5
        jmp synt4
        cmp #T_PEEK
        bne *+5
        jmp @peek
        bcc *+5
        jmp @str
        sbc #T_SGN-1            ; (C clear)
        pha
        jsr CHRGET
        cmp #'('
        beq *+5
        jmp synt4
        jsr CHRGET
        jsr exprf
        EXPECT ')'
        pla
        tax
        cpx #1
        bne @f
        lda lastdiv             ; INT(A/B): divided as integers
        cmp PC
        bne @f
        lda lastdiv+1
        cmp PC+1
        bne @f
        sec                     ; its JSR taken back
        lda PC
        sbc #3
        sta PC
        bcs @i
        dec PC+1
@i:     lda stubd
        beq @go
        lda AYL                 ; (it was a stub's)
        ldx AYH
        jsr eay
@go:    JSRTO rt_idiv
        rts
@f:     lda fnlo,x
        ldy fnhi,x
        bne *+5
        jmp cant1
        pha
        tya
        pha
        cpx #3                  ; (USR)
        beq @fac
        cpx #6
        bcc @own                ; SGN, INT, ABS know both kinds
@fac:   JSRTO tofac
@own:   pla
        tax
        pla
        jmp ejsr
@str:   cmp #T_MID+1
        bcs synt4
        jmp sfunc
@peek:  jsr CHRGET
        cmp #'('
        bne synt4
        jsr CHRGET
        jsr addr
        php
        lda AC
        pha
        lda AC+1
        pha
        EXPECT ')'
        pla
        sta AC+1
        pla
        sta AC
        plp
        bcc @run
        lda #$AD                ; LDA the address
        jsr emit
        lda AC
        jsr emit
        lda AC+1
        jsr emit
        JSRTO rt_lda
        jmp inacc
@run:   JSRTO rt_peek
        jmp inacc
synt4:  jmp syntax
fnlo:   .byte <rt_sgn, <rt_int, <rt_abs, <USRPOK, <rt_fre, <rt_pos, <SQR, <RND, <LOG, <EXP, <COS, <SIN, <TAN, <ATN
fnhi:   .byte >rt_sgn, >rt_int, >rt_abs, >USRPOK, >rt_fre, >rt_pos, >SQR, >RND, >LOG, >EXP, >COS, >SIN, >TAN, >ATN

; an address, for PEEK and POKE. C: it is the constant AC; else it is in
; AD when the program gets there. k + a sum: added as 16 bits
addr:   jsr CHRGOT
        bcc @k
        cmp #'$'
        bne @gen
@k:     lda TXTPTR
        pha
        lda TXTPTR+1
        pha
        lda PC
        pha
        lda PC+1
        pha
        jsr number
        lda UVF
        beq @no
        lda UV
        sta AC
        lda UV+1
        sta AC+1
        jsr CHRGOT
        cmp #','
        beq @const
        cmp #')'
        beq @const
        cmp #T_PLUS
        bne @no
        jsr CHRGET
        lda AC
        pha
        lda AC+1
        pha
        lda #P_REL
        jsr exprp
        pla
        sta AC+1
        pla
        sta AC
        jsr CHRGOT
        cmp #','
        beq @sum
        cmp #')'
        bne @no
@sum:   lda AC
        ldx AC+1
        jsr eay
        JSRTO rt_adrk
        jsr drop4
        clc
        rts
@const: jsr drop4
        sec
        rts
@no:    pla
        sta PC+1
        pla
        sta PC
        pla
        sta TXTPTR+1
        pla
        sta TXTPTR
@gen:   jsr exprf
        JSRTO rt_adr
        lda #0
        sta OPK
        clc
        rts
drop4:  pla                     ; four bytes under the return address
        tax
        pla
        tay
        pla
        pla
        pla
        pla
        tya
        pha
        txa
        pha
        lda #0
        sta OPK
        rts

; ---- the statements ---------------------------------------------------
s_letw: jsr CHRGET
s_let:  jsr lval
        EXPECT T_EQ
        lda LVT
        cmp #1
        bne @n
        jsr exprs0
        jmp lset
@n:     lda #0
        jsr expr
        ldx LVT
        beq @f
        lda OPK                 ; A% = $D020: the 16 bits
        cmp #2
        bne @f
        lda UVF
        cmp #2
        bne @f
        bit UV+1
        bpl @f
        lda UV
        ldx UV+1
        jsr eay
        JSRTO rt_ldi
        lda #0
        sta OPK
@f:     jsr force
; the accumulator or SD to the variable lval has read
lset:   lda LVX
        cmp #2
        beq @ti
        bcs @v
        lda LVT                 ; an element
        clc
        adc #3
        tay
        bne @e
@ti:    JSRTO rt_stis
        rts
@v:     lda LVA
        ldx LVA+1
        jsr eay
        ldy LVT
@e:     lda stlo,y
        ldx sthi,y
        jmp ejsr
stlo:   .byte <rt_st, <rt_sst, <rt_sti, <rt_sta, <rt_ssa, <rt_stai
sthi:   .byte >rt_st, >rt_sst, >rt_sti, >rt_sta, >rt_ssa, >rt_stai
; a variable to be set: LVX 1 an element (its address will be in AP), 2 TI$,
; 3 a simple one, LVA; LVT its type
lval:   jsr getname
        cmp #'('
        bne @v
        jsr index
        jsr nty
        sta LVT
        ldy #1
        sty LVX
        jmp elem
@v:     jsr special
        bcc @1
        cmp #3
        bne synt5
        lda #1
        sta LVT
        asl a
        sta LVX
        rts
@1:     jsr findvar
        jsr vtyp
        sta LVT
        lda OPA
        sta LVA
        lda OPA+1
        sta LVA+1
        lda #3
        sta LVX
        rts
synt5:  jmp syntax

s_end:  jsr CHRGET
        lda #<rt_end
        ldx #>rt_end
        jmp ejmp
s_stop: jsr CHRGET
        JSRTO nx_stop
        rts
s_ret:  jsr CHRGET
        JSRTO rt_ret
        rts
s_go:   jsr CHRGET              ; GO TO
        cmp #T_TO
        bne synt5
s_goto: jsr CHRGET
togo:   jsr linenum
        jsr backw
        lda #$4C
        jmp toline
s_gosub:
        jsr CHRGET
        jsr linenum
        jsr backw
        JSRTO rt_mark
        lda #$20
        jsr toline
        JSRTO rt_unmark
        rts
; a jump back looks at RUN/STOP
backw:  lda CURLIN
        cmp LINNUM
        lda CURLIN+1
        sbc LINNUM+1
        bcc @x
        JSRTO rt_brk
@x:     rts
toline: jsr emit
        lda PASS
        beq @1
        jsr findln
@1:     lda WP
        jsr emit
        lda WP+1
        jmp emit

.ifndef C128                    ; (C128: v7.inc)
s_if:   jsr CHRGET
        jsr exprf
        lda PC                  ; a comparison leaves the flag
        cmp lastrel
        bne @t
        lda PC+1
        cmp lastrel+1
        beq @c
@t:     JSRTO rt_tst
@c:     lda #$D0                ; false: to the next line
        jsr emit
        lda #3
        jsr emit
        lda PASS
        beq @1
        sec                     ; the entry below this line's
        lda LNP
        sbc #2
        sta WP
        lda LNP+1
        sbc #0
        sta WP+1
        ldy #1
        lda (WP),y
        tax
        dey
        lda (WP),y
@1:     jsr ejmp
        jsr CHRGOT
        cmp #T_GOTO
        beq ifstm
        cmp #T_THEN
        beq *+5
        jmp synt5
        jsr CHRGET
        bcs ifstm
        jsr togo                ; what is behind THEN 100 is never reached
.endif
s_rest: ldy #0
@s:     lda (TXTPTR),y
        beq @x
        inc TXTPTR
        bne @s
        inc TXTPTR+1
        bne @s
@x:     rts
ifstm:   cmp #0
        beq @e
        cmp #':'
        beq @e
        jmp dispatch
@e:     rts

s_for:  jsr CHRGET
.ifdef C128
        inc forc
.endif
        jsr lval
        lda LVX
        cmp #3
        bne synt6
        lda LVT
        cmp #1
        bne *+5
        jmp mism
        EXPECT T_EQ
        jsr exprf
        jsr lset
        EXPECT T_TO
        jsr exprf
        lda #<f_lim
        ldx #>f_lim
        jsr eay
        JSRTO rt_st
        jsr CHRGOT
        cmp #T_STEP
        bne @one
        jsr CHRGET
        jsr exprf
        lda LVT
        beq @go
        JSRTO rt_toi
        jmp @go
@one:   lda #1
        ldx #0
        jsr eay
        JSRTO rt_ldi
@go:    lda LVA
        ldx LVA+1
        jsr eay
        JSRTO rt_for
        lda PC
        sta forpc
        lda PC+1
        sta forpc+1
        rts
synt6:  jmp syntax

s_next: jsr CHRGET
        php
        lda dlon                ; an empty loop: it waits, too
        beq @nd
        lda PC
        cmp forpc
        bne @nd
        lda PC+1
        cmp forpc+1
        bne @nd
        lda #<rt_dlv
        ldx #>rt_dlv
        plp
        php
        bne @dv
        lda #<rt_dl
        ldx #>rt_dl
@dv:    jsr ejsr
@nd:    plp
        php
        jsr CHRGOT
        plp
        beq @top
        jsr letter
        bcc synt6
@l:     jsr getname
        jsr findvar
        jsr eopa
        JSRTO rt_nextv
        jsr CHRGOT
        cmp #','
        bne @x
        jsr CHRGET
        jmp @l
@x:     rts
@top:   JSRTO rt_next
        rts

s_dim:  jsr CHRGET
        jsr getname
        cmp #'('
        bne @v
        lda #1
        jsr indexw
        jsr eopa
        lda #$A2
        jsr emit
        lda DIMN
        jsr emit
        JSRTO rt_dim
@m:     jsr CHRGOT
        cmp #','
        beq s_dim
        rts
@v:     jsr findvar
        jmp @m

s_poke: jsr CHRGET
        jsr addr
        php
        lda AC
        pha
        lda AC+1
        pha
        EXPECT ','
        pla
        sta AC+1
        pla
        sta AC
        plp
        bcc @run
        lda AC
        pha
        lda AC+1
        pha
        lda #0
        jsr expr
        jsr byte
        lda #$8D                ; STA the address
        jsr emit
        pla
        tax
        pla
        jsr emit
        txa
        jmp emit
@run:   lda #0
        sta cprec
        jsr simple
        bcs @long
        jsr byte
        lda #$A0                ; LDY #0, STA (AD),Y
        jsr emit
        lda #0
        jsr emit
        lda #$91
        jsr emit
        lda #AD
        jmp emit
@long:  JSRTO rt_ada
        jsr exprf
        JSRTO rt_pok
        rts
; the value as a byte in A
byte:   lda OPK
        cmp #2
        bne @v
        lda KV
        ora KV+2
        bne @v
        sta OPK
        lda #$A9
        jsr emit
        lda KV+1
        jmp emit
@v:     jsr force
        JSRTO rt_byte
        rts

s_print:
        lda #0
        sta sep
        jsr CHRGET
item:   jsr CHRGOT
.ifdef C128
        cmp #T_USING
        bne @nu
        jsr rominit
        lda #T_PRINT
        jsr lbput
        jsr amode
        jmp emit0
@nu:
.endif
        cmp #0
        beq @end
        cmp #':'
        bne @1
@end:   lda sep
        bne @x
        JSRTO rt_cr
@x:     rts
@1:     cmp #$3B                ; a semicolon
        bne @2
        jsr CHRGET
@sep:   lda #1
        sta sep
        bne item
@2:     cmp #','
        bne @3
        JSRTO rt_comma
        jsr CHRGET
        jmp @sep
@3:     cmp #T_TAB
        bne @5
        jsr paren
        JSRTO rt_tab
        jmp @sep
@5:     cmp #T_SPC
        bne @6
        jsr paren
        JSRTO rt_spc
        jmp @sep
@6:     cmp #'@'                ; @X,Y
        bne @7
        jsr CHRGET
        jsr exprf
        JSRTO rt_ixb
        EXPECT ','
        jsr exprf
        JSRTO rt_at
        jmp @sep
@7:     lda TXTPTR              ; "A" and CHR$( alone: at once
        pha
        lda TXTPTR+1
        pha
        lda PC
        pha
        lda PC+1
        pha
        jsr CHRGOT
        cmp #'"'
        bne @8
        jsr text
        jmp @see
@8:     cmp #T_CHR
        bne @gen
        jsr CHRGET
        cmp #'('
        bne synt7
        jsr paren
        JSRTO rt_chr
@see:   jsr opinfo              ; "A"+..., "A"=...: a string's
        bcs @drop
@gen:   pla
        sta PC+1
        pla
        sta PC
        pla
        sta TXTPTR+1
        pla
        sta TXTPTR
        lda #0
        jsr expr
        lda TYP
        beq @n
        JSRTO rt_sprt
        jmp @nos
@n:     jsr force
        JSRTO rt_prn
        jmp @nos
@drop:  jsr drop4
@nos:   lda #0
        sta sep
        jmp item
synt7:  jmp syntax
paren:  jsr CHRGET
        jsr exprf
        EXPECT ')'
        rts
text:   JSRTO rt_ptxt
@l:     inc TXTPTR
        bne @1
        inc TXTPTR+1
@1:     ldy #0
        lda (TXTPTR),y
        beq @x
        cmp #'"'
        beq @q
        jsr emit
        jmp @l
@q:     jsr CHRGET
@x:     lda #0
        jmp emit

adv:    tya                     ; TXTPTR + Y
        clc
        adc TXTPTR
        sta TXTPTR
        bcc isy
        inc TXTPTR+1
isy:    lda #0
isx:    rts
; PLOT, not a variable's name before =, (, $ or %? Z; TXTPTR at its last letter
isplot: ldy #3
@l:     lda (TXTPTR),y
        cmp plott,y
        bne @x
        dey
        bpl @l
        ldy #4
@s:     lda (TXTPTR),y
        iny
        cmp #' '
        beq @s
        cmp #'0'                ; a letter, a digit, a dot, a minus
        bcs @1
        cmp #'.'
        bne @x
@1:     cmp #T_EQ
        beq @no
        ldy #3
        bne adv
@no:    lda #1
@x:     rts
plott:  .byte "PLOT"
; PLOT X,Y,CH[,C]
s_plot: jsr CHRGET
        lda #0
@l:     pha
        jsr exprf
        JSRTO rt_ixb
        pla
        clc
        adc #1
        cmp #4
        beq @4
        pha
        jsr CHRGOT
        cmp #','
        bne @3
        jsr CHRGET
        pla
        jmp @l
@3:     pla
        cmp #3
        bne synt8
        JSRTO rt_plo3
        rts
@4:     JSRTO rt_plot
        rts
synt8:  jmp syntax

; GET, READ, INPUT: a list of variables; VOP which
s_get:  lda #0
        .byte $2C
s_read: lda #1
        sta VOP
        jsr CHRGET
.ifdef C128
        ldx #0                  ; GETKEY
        cmp #T_KEY
        bne @nk
        jsr CHRGET
        ldx #1
@nk:    stx gkey
.endif
        cmp #'#'
        bne varlst
        jsr CHRGET              ; GET#
        jsr filein
        jsr varlst
unch:   JSRTO rt_unch
        rts
filein: jsr exprf
        JSRTO rt_fin
        EXPECT ','
        rts
varlst:
@l:     jsr lval
.ifdef C128
        lda VOP
        bne @ng
        lda gkey
        beq @ng
        JSRTO rt_key
@ng:
.endif
        lda LVT
        lsr a                   ; (C: a string)
        lda VOP
        rol a
        tay
        lda vlo,y
        ldx vhi,y
        jsr ejsr
        jsr lset
        jsr CHRGOT
        cmp #','
        bne @x
        jsr CHRGET
        jmp @l
@x:     rts
vlo:    .byte <rt_getn, <rt_gets, <rt_rdn, <rt_rds, <rt_iin, <rt_iis
vhi:    .byte >rt_getn, >rt_gets, >rt_rdn, >rt_rds, >rt_iin, >rt_iis
s_input:
        lda #2
        sta VOP
        jsr CHRGET
        cmp #'"'
        bne @1
        jsr text
        EXPECT $3B
@1:     jsr inplst
        jmp land
s_inputn:
        jsr CHRGET
        jsr filein
        lda #2
        sta VOP
        jsr inplst
        jsr land
        jmp unch
inplst: JSRTO rt_inp
        jsr fwdw                ; (an empty line: behind the statement)
        jsr CHRGOT
        jsr varlst
        JSRTO rt_ine
        rts

; OPEN, CLOSE: numbers wait, up to three, then a name; X how many
s_open: ldy #0
        .byte $2C
s_close:
        ldy #1
        sty VOP
        jsr CHRGET
        lda #0
@l:     pha
        jsr exprf
        JSRTO rt_ixb
        pla
        clc
        adc #1
        pha
        jsr CHRGOT
        cmp #','
        bne @e
        jsr CHRGET
        pla
        cmp #3
        bne @l
        jsr exprs0
        lda #4
        pha
@e:     pla
        ldy VOP
        beq @o
        jsr eldx
        JSRTO rt_close
        rts
@o:     jsr eldx
        JSRTO rt_open
        rts
eldx:   pha
        lda #$A2
        jsr emit
        pla
        jmp emit
; LOAD "NAME",D,S
s_load: jsr CHRGET
        jsr exprs0
        JSRTO rt_spu
        lda #0
@l:     pha
        jsr CHRGOT
        cmp #','
        bne @e
        jsr CHRGET
        jsr exprf
        JSRTO rt_ixb
        pla
        clc
        adc #1
        bne @l
@e:     pla
        jsr eldx
        JSRTO rt_load
        rts
; CMD, PRINT#
s_printn:
        jsr s_cmd
        jmp unch
s_cmd:  jsr CHRGET
        jsr exprf
        JSRTO rt_cmd
        lda #0
        sta sep
        jsr CHRGOT
        cmp #','
        bne @1
        jsr CHRGET
@1:     jmp item
; WAIT A,M[,X]
s_wait: jsr CHRGET
        jsr addr
        jsr adconst
        JSRTO rt_ada
        EXPECT ','
        jsr exprf
        JSRTO rt_ixb
        jsr CHRGOT
        cmp #','
        bne @2
        jsr CHRGET
        jsr exprf
        JSRTO rt_wai3
        rts
@2:     JSRTO rt_wai2
        rts
adconst:                        ; behind addr: a constant's address to AD
        bcc @x
        lda AC
        ldx AC+1
        jsr eay
        JSRTO rt_adk
@x:     rts
.ifndef C128                    ; (C128: v7.inc)
s_rest1:
        jsr CHRGET
        JSRTO rt_rset
        rts
.endif
s_clr:  jsr CHRGET
        JSRTO rt_clr
        rts
s_run:  jsr CHRGET
        beq *+5
        jmp c_cant
        JSRTO rt_brk
        lda #<rt_run
        ldx #>rt_run
        jmp ejmp
s_sys:  jsr CHRGET
        jsr addr
        jsr adconst
        jsr CHRGOT
        cmp #','
        bne *+5
.ifdef C128
        jmp sysarg
.else
        jmp c_cant
.endif
        JSRTO rt_sys
        rts

; DATA: a block of its own in the code, the one before points to it
s_data: jsr fwd
        lda DLK
        sta WP
        lda DLK+1
        sta WP+1
        jsr putpc
        jsr fslot
        lda SLP
        sta DLK
        lda SLP+1
        sta DLK+1
        lda CURLIN
        jsr emit
        lda CURLIN+1
        jsr emit
        lda #','
        jsr emit
        lda #0
        sta sep                 ; (in quotes)
@l:     inc TXTPTR
        bne @1
        inc TXTPTR+1
@1:     ldy #0
        lda (TXTPTR),y
        beq @x
        cmp #'"'
        bne @2
        lda sep
        eor #1
        sta sep
        lda #'"'
@2:     cmp #':'
        bne @3
        ldx sep
        beq @x
@3:     jsr emit
        jmp @l
@x:     lda #0
        jsr emit
        jmp land

; ON X GOTO, GOSUB
s_on:   jsr CHRGET
        jsr exprf
        JSRTO rt_byte
        jsr CHRGOT
        sta VOP
        cmp #T_GOTO
        beq @l
        cmp #T_GOSUB
        beq *+5
        jmp syntax
        lda PC                  ; JMP over the way out
        clc
        adc #6
        pha
        lda PC+1
        adc #0
        tax
        pla
        jsr ejmp
        jsr fwd
@l:     jsr CHRGET
        jsr linenum
        lda #$38                ; SEC, SBC #1, BNE to the next
        jsr emit
        lda #$E9
        jsr emit
        lda #1
        jsr emit
        lda #$D0
        jsr emit
        lda VOP
        cmp #T_GOTO
        bne @sub
        lda #6
        jsr emit
        JSRTO rt_brk
        lda #$4C
        jsr toline
        jmp @n
@sub:   lda #15
        jsr emit
        JSRTO rt_brk
        JSRTO rt_mark
        lda #$20
        jsr toline
        JSRTO rt_unmark
        lda FWA                 ; to the way out
        sec
        sbc #1
        pha
        lda FWA+1
        sbc #0
        tax
        pla
        jsr ejmp
@n:     jsr CHRGOT
        cmp #','
        beq @l
        lda VOP
        cmp #T_GOTO
        beq @x
        jmp land
@x:     rts

; DEF FN A(X)=
s_def:  jsr CHRGET
        cmp #T_FN
        beq *+5
        jmp syntax
        jsr fnname
        jsr findvar
        lda OPA
        pha
        lda OPA+1
        pha
        EXPECT '('
        jsr getname
        jsr nty
        beq *+5
        jmp mism
        jsr findvar
        EXPECT ')'
        EXPECT T_EQ
        JSRTO rt_def
        pla
        tax
        pla
        jsr eword
        jsr fwd
        lda OPA
        ldx OPA+1
        jsr eword
        jsr exprf
        lda #$60
        jsr emit
        jmp land
eword:  jsr emit
        txa
        jmp emit

; REM ** FI A,B     these are integer variables, from here on
; REM ** KF $3000-$3FFF,12288   this memory is not ours (keep.inc)
; REM ** DL         empty FOR loops take BASIC's time, from here on
s_rem:  ldx #0
@c:     jsr CHRGET
        beq @no
        sta KV,x
        inx
        cpx #4
        bne @c
        lda #'*'
        cmp KV
        bne @no
        cmp KV+1
        bne @no
        lda KV+2
        ldx KV+3
        cmp #'F'
        bne @1
        cpx #'I'
        beq @fi
@1:     cmp #'K'
        bne @2
        cpx #'F'
        beq @kf
@2:     cmp #'D'
        bne @no
        cpx #'L'
        bne @no
        sta dlon
@no:    jmp s_rest
@fi:    jsr CHRGET
        jsr letter
        bcc @no
        jsr getname
        jsr nty
        cmp #1
        beq @no
        jsr findvar
        txa
        ldx nfi
        cpx #NFI
        beq @many
        sta fil,x
        inc nfi
        jsr CHRGOT
        cmp #','
        beq @fi
        bne @no
@many:  jmp toomany
@kf:    lda PASS
        bne @no
        lda CURLIN
        sta kfln
        lda CURLIN+1
        sta kfln+1
@k:     jsr kfnum
        cpx #NKF-2
        beq @many
        sta kfa,x
        sta kfe,x
        inc nkf
        jsr CHRGOT
        cmp #'-'
        bne @k1
        jsr kfnum
        sta kfe-1,x
        cmp kfa-1,x
        bcs @k1
        jmp syntax
@k1:    jsr CHRGOT
        cmp #','
        beq @k
        bne @no
kfnum:  jsr CHRGET              ; an address's page, X = nkf
        jsr number
        lda UVF
        beq @bad
        lda UV+1
        ldx nkf
        rts
@bad:   jmp syntax

.ifndef C128
        .include "ilin.inc"
.else
        .include "v7.inc"
        .include "rom7.inc"
.endif
; ---- its variables and tables (RAM under the ROM) ---------------------
.ifdef C128
        .assert * <= $BFF0, error, "the compiler runs into SHKEEP"
        .segment "LOWB"               ; (the tables: low)
.else
        .segment "CBSS"
.endif
nk:     .res 1
delta:  .res 2
na:     .res 1
kbase:  .res 2
abase:  .res 2
nkf:    .res 1
kfln:   .res 2
ilused: .res 1                  ; ::, 0 or the pages for BASIC's variables
ilad:   .res 2                  ;  where ilin.inc's part for the program is
FP:     .res 2
SLP:    .res 2
SRP:    .res 2
lpc:    .res 2
maxl:   .res 2
obuf:   .res 2
dotn:   .res 2                  ; the lines done
pcol:   .res 1                  ; the column they are shown in
DLK:    .res 2
lastdiv: .res 2
lastrel: .res 2
vtab0:  .res 256
vtab1:  .res 256
nfi:    .res 1
dlon:   .res 1
forpc:  .res 2
atab0:  .res 64
atab1:  .res 64
atabn:  .res 64
compact: .res 1                 ; 0, 4 (pages): stubs
nstub:    .res 1
stb:    .res 2
aypc:   .res 2
stubd:  .res 1                  ; the last JSR written: 1 a stub's
AYL:    .res 1                  ; (these four together)
AYH:    .res 1
RL:     .res 1
RH:     .res 1
NK      = 170
ktab:   .res NK*5
        .assert * <= $BFF0, error, "the compiler's tables run into SHKEEP"
; (BUF is free while a pass runs)
fil     = BUF                   ; REM ** FI's variables
kfa     = fil + NFI             ; REM ** KF's areas
kfe     = kfa + NKF
        .assert kfe + NKF <= BUF + 88, error
