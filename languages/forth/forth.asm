; ===================================================================
; RUN64 FORTH - steps 1 to 3 (docs/languages/FORTH.md): subroutine threaded,
; 16-bit cells. Written for run64 from Forth 2012's word list. Step 2: the
; control words, CREATE DOES>, strings, SEE FORGET, the editor (editor.asm's
; numbered lines: EDIT LIST RUN), LOAD SAVE INCLUDE through the file API.
; Step 3: our words (the screen, keys, sound and SFX, time, the mouse,
; turbo), the FILE words, RUN "NAME", INCLUDE nested, VALUE TO POSTPONE
; ACCEPT MOVE; the source moves (SRCV) to give the dictionary its room.
;
; X is the data stack's pointer, always: the stack in the zero page, split
; lo/hi (SLO,X and SHI,X the top, SLO+1,X the one under it), growing down
; from SP0. The 6502's stack is the return stack: a colon word is a list
; of JSRs ending in RTS (a JSR last becomes a JMP), literals and short
; primitives (flag L) are laid down inline.
;
; A header: the link (2 bytes, the header before), the length and flags
; (bit 7 IMMEDIATE, bit 6 hidden while defined, bit 5 inline; bits 0-4 the
; length), the name as typed, an inline word's code length (1 byte), then
; the code. fthbuild.py makes the kernel's headers from the ";@ NAME
; FLAGS" lines (I immediate, L inline) before each word's code.
; ===================================================================
W      = $02          ; scratch pointers
W2     = $04          ; (find: the word's code, its xt)
DP     = $06          ; HERE
LATEST = $08          ; the newest header
W3     = $0A          ; the name in TIB
BASEV  = $0C          ; BASE, a cell (its address is BASE's value)
STATEV = $0E          ; STATE, a cell: 0 interpreting, -1 compiling
TOIN   = $10          ; >IN: the next character of TIB
WST    = $11          ; the word parsed: its start in TIB, its length
WLEN   = $12
DSP    = $13          ; X while the outer interpreter runs
N0     = $14          ; arithmetic: a double N0-N3 (N0 lowest), a divisor N4/N5
N1     = $15
N2     = $16
N3     = $17
N4     = $18
N5     = $19
N6     = $1A
N7     = $1B
LASTJ  = $1C          ; where the last JSR was compiled (hi 0: none)
HFL    = $1E          ; the flags byte of the word found
INL    = $1F          ; its inline length
CNT    = $20
CBY    = $21          ; (cb: Y kept)
; ($22-$29: rt.asm's T and IA)
XS     = $2A          ; the runtime's: X kept (I, J, LOOP), a pointer, scratch
R0     = $2B
R2     = $2D
; editor.asm's names for its editor's routines, on FORTH's scratch bytes
; (they run between lines, never inside a word)
TP     = $14          ; (N0/N1) the line typed, after its number
Z1     = $16          ; (N2/N3) a line of the source
Z2     = $18          ; (N4/N5)
Z3     = $1A          ; (N6/N7)
MS     = $02          ; (W, W2, W3) deline's and insgap's copy
MD     = $04
MC     = $0A
STKEY  = $91          ; $7F while RUN/STOP is held (the IRQ's keyboard scan)
SLO    = $30          ; the data stack: 48 cells, $30-$5F the low bytes,
SHI    = $60          ;  $60-$8F the high ones
SP0    = 48
TIB    = BUF          ; the line typed ($0200, 88 characters)
SRCTOP = SHKEEP-$F0   ; the source (editor.asm's lines: length, number, text,
                      ;  0) from SRCV (a page) up to $BF00 (SHKEEP the shell's);
                      ;  the dictionary below it, from kernend up to SRCV
SH_ID  = 'H'          ; the shell's letter (KEEP's k_id; docs/SHELL.md)
PALNTS = $02A6        ; the KERNAL's TV standard: 1 PAL, 0 NTSC
TB_EN  = $D030        ; the U64's TurboEnable bit (common/turbo.inc)
VIC_RASTER = $D012
UF_SFX_INIT = 11      ; xdos64's sound driver (common/ultapi.inc): through
UF_SFX_PLAY = 12      ;  XSTUB with XFN
UF_SFX_FRAME = 14
NFCB   = 7            ; FCBs: 0-2 INCLUDE's levels, 3-6 the FILE words' files
ISAVN  = 89           ; (a line typed: 88 characters and its 0)

; BASIC's ROM out, the RAM under it the dictionary's (KERNAL and I/O stay
; in; nothing here calls BASIC); sys_quit puts R6510 back
.ifndef C128
fscrad = rt_scrad
.endif
basout:
.ifndef C128
        LDA R6510               ; (C128: sys_init's MMU configuration, RAM
        AND #$FE                ;  to $BFFF, is that already)
        STA R6510
.endif
        RTS
.ifdef C128
; scols: (128) A = the screen's columns, 40 or 80
scols:  LDA #40
        BIT qu_80
        BPL scl9
        ASL
scl9:   RTS
; fscrad: rt_scrad, X kept (128: 80 columns use X)
fscrad: STX SXK
        JSR rt_scrad
        LDX SXK
        RTS
; sput: (128) A at PTR on either screen (scr_st, col_st with C set; Y
; 0), PTR on one; X kept
sput:   STX SXK
        BCS spu1
        JSR scr_st
        JMP spu2
spu1:   JSR col_st
spu2:   LDX SXK
        INC PTR
        BNE spu9
        INC PTR+1
spu9:   RTS
.endif

; ---------------- step 5: a program MAKE made ----------------
; MAKE's file (docs/languages/FORTH.md, step 5): the head, a JMP mkgo, this part (it
; stays where it was: fthbuild.py puts it first, ;@FIX to ;@FIXEND), the
; pieces kept (the runtime's MAKE chose, then the user's words, each as it
; was in memory: no header), then the table: each piece's address and
; length. mkgo moves the table up to MKDP (HERE), then puts each piece
; back where it was, the last first and each from its end (each goes up,
; past the pieces still to come), on ARG's zero page only (FREKZP: BASIC's
; bytes kept for sys_init), then runs MKXT through mkrest.
;@FIX
MKXT:   .word 0                 ; the word run (MAKE's, TURNKEY's; 0: none)
MKDP:   .word 0                 ; HERE as it was
MKTB:   .word 0                 ; the table in the file (the pieces end there)
MKTL:   .word 0                 ;  its length, 4 a piece (then the bytes left)
MKEA:   .word 0                 ; an entry: the piece's address,
MKMN:   .word 0                 ;  its length (mkmv's count)
mkgo:
.ifdef C128
        LDA MMU_CR              ; RAM to $BFFF while it moves (sys_init's
        PHA                     ;  configuration; it keeps the one before)
        LDA #CR_RAM0
        STA MMU_CR
.else
        LDA R6510               ; (the pieces and the table may be under
        PHA                     ;  BASIC's ROM)
        AND #$FE
        STA R6510
.endif
        LDA MKTB
        STA ARG
        LDA MKTB+1
        STA ARG+1
        LDA MKDP
        STA ARG+2
        LDA MKDP+1
        STA ARG+3
        LDA MKTL
        STA MKMN
        LDA MKTL+1
        STA MKMN+1
        JSR mkmv
zmg1:    LDA MKTL                ; the piece before, from the table's end
        ORA MKTL+1
        BEQ zmg9
        SEC
        LDA MKTL
        SBC #4
        STA MKTL
        BCS zmg2
        DEC MKTL+1
zmg2:    CLC                     ; its entry
        LDA MKDP
        ADC MKTL
        STA ARG+2
        LDA MKDP+1
        ADC MKTL+1
        STA ARG+3
        LDY #3
zmg3:    LDA (ARG+2),Y
        STA MKEA,Y
        DEY
        BPL zmg3
        SEC                     ; its bytes in the file: before the last's
        LDA MKTB
        SBC MKMN
        STA MKTB
        STA ARG
        LDA MKTB+1
        SBC MKMN+1
        STA MKTB+1
        STA ARG+1
        LDA MKEA
        STA ARG+2
        LDA MKEA+1
        STA ARG+3
        JSR mkmv
        JMP zmg1
zmg9:    PLA
.ifdef C128
        STA MMU_CR
.else
        STA R6510
.endif
        JMP mkrest
; mkmv: MKMN bytes from ARG up to ARG+2 (not below ARG), the last first
mkmv:   CLC
        LDA ARG
        ADC MKMN
        STA ARG
        LDA ARG+1
        ADC MKMN+1
        STA ARG+1
        CLC
        LDA ARG+2
        ADC MKMN
        STA ARG+2
        LDA ARG+3
        ADC MKMN+1
        STA ARG+3
        LDY #0
zmv1:    LDA MKMN
        ORA MKMN+1
        BEQ zmv9
        LDA ARG
        BNE zmv2
        DEC ARG+1
zmv2:    DEC ARG
        LDA ARG+2
        BNE zmv3
        DEC ARG+3
zmv3:    DEC ARG+2
        LDA (ARG),Y
        STA (ARG+2),Y
        LDA MKMN
        BNE zmv4
        DEC MKMN+1
zmv4:    DEC MKMN
        JMP zmv1
zmv9:    RTS
;@FIXEND
mkrest: JSR sys_init
        JSR basout
mkrn:   JSR rtini
        LDA MKDP
        STA DP
        LDA MKDP+1
        STA DP+1
; mkrun: (a turnkey too) MKXT run: an error or its end: mkend
mkrun:  LDA #<mkend
        STA ABRTV
        LDA #>mkend
        STA ABRTV+1
        LDA #0
        STA TOOK
        LDX #SP0
        JSR mkjx
; mkend: the files closed; a program that took the screen (CLS, COLOR,
; PLOT, TEXT, sound, the mouse: mktook) ends through sys_quit, one that only
; printed as a text command (its output stays: rt.asm's rt_main)
mkend:  JSR fclall
        BIT TOOK
        BPL mke1
        JMP sys_quit
mke1:   LDX qu_sp
        TXS
        SEI
        LDA qu_nmi
        STA NMINV
        LDA qu_nmi+1
        STA NMINV+1
        LDA qu_r6510
.ifdef C128
        STA MMU_CR
.else
        STA R6510
.endif
        CLI
        JSR io_fast
        JSR zpback
        LDA #0
        STA SID+4
        RTS
mkjx:   JMP (MKXT)
w4:     CLC
        LDA W
        ADC #4
        STA W
        BCC w49
        INC W+1
w49:    RTS
mktook: LDA #$80
        STA TOOK
        RTS
; rtini: the runtime's state (cold's, mkgo's): the drive, no files, BASE
; 10, interpreting, RANDOM's seed (not 0)
rtini:  LDA FA
        CMP #8
        BCS rti1
        LDA #8
rti1:   STA SHSELF
        STA DEV
        LDA #0
        STA C15
        STA STATEV
        STA STATEV+1
        STA SRUN
        STA INCF
        STA FOPN                ; no files open
        STA SNDF                ; xdos64's sound not looked for yet
        STA DSC
        STA BASEV+1
        LDX #NFCB-1
rti2:   STA FFLG,X
        DEX
        BPL rti2
        LDA #10
        STA BASEV
        LDA TIME+2
        ORA #1
        STA RNDS
        STA RNDS+1
        RTS

;@IA
; ---------------- the session ----------------
cold:   LDA COUNT               ; (the arguments' start: on the C128 BASEV's
        STA ARGC0               ;  high byte, rtini's)
        JSR basout
.ifdef C128
        LDA #<warm0             ; (128: below $4000, fthbuild's)
        STA entry+1
        LDA #>warm0
        STA entry+2
.else
        LDA #<warm
        STA entry+1
        LDA #>warm
        STA entry+2
.endif
        JSR rtini
        JSR nmset
        LDA #0
        STA RUNF                ; (getargs': /R)
        STA FNLEN
        STA RMKF                ; no program's mark
        STA EDM                 ; the OK prompt
        STA DEFN
        STA SRCV
        LDA #>SRCTOP-1          ; the source's page at the top (none: co2)
        STA SRCV+1
        JSR dictdef             ; the dictionary as built (or saved)
        LDA MKXT+1              ; (step 4) a turnkey: its word, then out
        BEQ co3
        JMP mkrun
co3:    JSR shstart             ; KEEP: the shell to go back to
        CMP #1
        BNE co2
        JSR shkept              ; back from RUN "NAME": the words, the source
        JMP reset
co2:    LDA #0                  ; no source, no file yet (back from RUN
        JSR src0                ;  "NAME": both kept, in the sum)
        STA CURLEN
        STA CHGD
        LDA ARGC0
        STA COUNT
        JSR getargs             ; BUF and COUNT, before anything uses them
        LDA #147
        JSR CHROUT
        JSR rt_prs
        .byte 13,"      **** RUN64 FORTH V0.01 ****",13,13,0
        JSR pfree
        JSR rt_prs
.ifdef C128
        .byte " A TOY FORTH FOR THE C128",13
.else
        .byte " A TOY FORTH FOR THE C64",13
.endif
        .byte " TYPE HELP FOR HELP",13,0
        JSR keyhelp
        LDA FNLEN               ; FORTH NAME /R: loaded, and run with /R
        BEQ co9
        JSR fk4set
        JSR gsall
        LDA #<lnamed
        LDX #>lnamed
        JSR edcall
        BCS co9
        LDA RUNF
        BEQ co9
        LDA #SP0
        STA DSP
        TAX
        JSR w_run
co9:    JMP reset
; SYS again (the program still in memory): the words kept
warm:   JSR sys_init
        JSR basout
        JSR nmset
        JMP reset
nmset:  LDA #<reset             ; (step 4) an error: the prompt
        STA ABRTV
        LDA #>reset
        STA ABRTV+1
        LDA #<nmrepl            ; RUN/STOP + RESTORE: a line running: OK;
        STA NMIGO               ;  at the prompt: BYE
        LDA #>nmrepl
        STA NMIGO+1
        LDA #<nmleave           ; (0.08) a source not saved: asked first
        STA NMIQUIT
        LDA #>nmleave
        STA NMIQUIT+1
        LDA #$80
        STA NMIRUN
        RTS
dictdef: LDA DICT0               ; the dictionary as built, or as SAVE-SYSTEM
        STA DP                  ;  saved it
        LDA DICT0+1
        STA DP+1
        LDA LAT0
        STA LATEST
        LDA LAT0+1
        STA LATEST+1
        RTS
DICT0:  .word kernend
LAT0:   .word zlast
; the bytes free: the dictionary's and the source's (one room: the source
; moves); freeb: N0/N1 them (Z2, N2/N3 used)
pfree:  LDA #32
        JSR CHROUT
        JSR freeb
        LDA N0
        LDX N1
        JSR rt_pru
        JSR rt_prs
        .byte " BYTES FREE",13,0
        RTS
freeb:  JSR srcend
        SEC
        LDA SRCV
        SBC DP
        STA N0
        LDA SRCV+1
        SBC DP+1
        STA N1
        CLC                     ; (the borrow takes the source's last 0 off)
        LDA #<SRCTOP
        SBC Z2
        STA N2
        LDA #>SRCTOP
        SBC Z2+1
        STA N3
        CLC
        LDA N0
        ADC N2
        STA N0
        LDA N1
        ADC N3
        STA N1
        RTS
; the function keys (fkwait): F1 RUN, F2 DIR, F3 LIST, F4 EDIT (in the
; editor: OK), F5 LOAD ", F7 HELP, F8 SAVE (F6: MAKE, step 4)
keyhelp: JSR rt_prs
        .byte " F1 RUN F3 LIST F4 EDIT F5 LOAD F8 SAVE",13,0
        RTS
fk4set: LDA #<fk4               ; F4 as the prompt is: EDIT at OK, OK in the editor
        LDY #>fk4
        BIT EDM
        BPL fs1
        LDA #<fk4o
        LDY #>fk4o
fs1:    STA fkeys+6
        STY fkeys+7
        RTS

nmrepl: JSR basout
; reset: both stacks empty, a word half made dropped, interpreting, the
; files closed; the prompt
reset:  LDX qu_sp
        TXS
        LDA #SP0
        STA DSP
        LDA #0
        STA STATEV
        STA STATEV+1
        STA SRUN
        STA LDEP
        LDA DEFN
        BEQ rrs1
        LDA OLDDP
        STA DP
        LDA OLDDP+1
        STA DP+1
        LDA OLDLAT
        STA LATEST
        LDA OLDLAT+1
        STA LATEST+1
        LDA #0
        STA DEFN
rrs1:    JSR incall              ; INCLUDE's files closed
        JSR rt_fend             ; LOAD's or SAVE's (an error in them)
        JSR fclall              ; the FILE words'
        LDA C15
        BEQ rrs3
        JSR CLALL
        LDA #0
        STA C15
rrs3:    JSR fk4set
ready:  BIT EDM
        BMI rd1
        JSR rt_prs
        .byte "OK",13,0
        JMP mloop
rd1:    JSR rt_prs
        .byte "EDIT",13,0
mloop:  JSR io_fast
        LDA #0
        STA NMIRUN
        JSR getline
        LDA #$80
        STA NMIRUN
        LDA #0
        STA TOIN
        BIT EDM                 ; the editor: a numbered line stored
        BPL ml1
        JSR edtry
        BCS mloop
ml1:    JSR interp
        LDA STATEV
        BEQ ready
        JMP mloop

getline: JSR edwait             ; the line typed (RUN/STOP: the sounds off)
        LDX #0
gl1:    STX GLX
        JSR CHRIN
        LDX GLX
        CMP #13
        BEQ gl2
        CPX #88
        BCS gl1
        STA TIB,X
        INX
        JMP gl1
gl2:    LDA #13                 ; the KERNAL does not echo RETURN
        JSR CHROUT
        LDA #0
        STA TIB,X
        RTS
; edscrl (edwait's): the listing scrolled with CRSR on the top or bottom
; row, in the editor only (editor.asm's, edscr2)
edscrl: BIT EDM
        BPL esc1
        JMP edscr2
esc1:   SEC
        RTS

; ---------------- the outer interpreter ----------------
interp: JSR parse
        BEQ ip9
        JSR find
        BCC ipnum
        LDA STATEV
        BEQ ipex
        BIT HFL
        BMI ipex                ; IMMEDIATE: run while compiling too
        JSR compw
        JMP interp
ipex:   LDX DSP
        JSR jw2
        STX DSP
        JSR chkst
        JMP interp
ipnum:  JSR number
        BCC ipund
        LDA STATEV
        BEQ ippush
        JSR complit
        JMP interp
ippush: LDX DSP
        DEX
        LDA N0
        STA SLO,X
        LDA N1
        STA SHI,X
        STX DSP
        JSR chkst
        JMP interp
ipund:  JMP e_undef
ip9:    RTS
jw2:    JMP (W2)
; chkst: the stack's pointer in range (?STACK after each word typed)
chkst:  LDA DSP
        CMP #SP0+1
        BCC ck9
        CMP #$A0
        BCS ck1
        JSR errbeg
        JSR rt_prs
        .byte "STACK EMPTY",0
        JMP abort
ck1:    JSR errbeg
        JSR rt_prs
        .byte "STACK FULL",0
        JMP abort
ck9:    RTS

; parse: the next word of TIB from >IN, split by spaces: WST, WLEN (A, Z
; set when the line has no more); Y only (X is the data stack's)
parse:  LDY TOIN
pa1:    LDA TIB,Y
        BEQ pa8
        JSR isspc
        BNE pa2
        INY
        BNE pa1
pa2:    STY WST
pa3:    INY
        LDA TIB,Y
        BEQ pa4
        JSR isspc
        BNE pa3
pa4:    STY TOIN
        TYA
        SEC
        SBC WST
        STA WLEN
        CLC                     ; W3: the word's first character
        LDA #<TIB
        ADC WST
        STA W3
        LDA #>TIB
        ADC #0
        STA W3+1
        LDA WLEN
        RTS
pa8:    STY TOIN
        LDA #0
        STA WLEN
        RTS
isspc:  CMP #33                 ; Z set for a space (or a control code, SHIFT+SPACE)
        BCC is1
        CMP #160
        RTS
is1:    LDA #0
        RTS

; fold: the case folded: a-z and SHIFT A-Z as A-Z (A, nothing else used)
fold:   CMP #$C1
        BCC fo1
        CMP #$DB
        BCS fo9
        AND #$7F
        RTS
fo1:    CMP #$61
        BCC fo9
        CMP #$7B
        BCS fo9
        AND #$DF
fo9:    RTS

; find: the word at W3 (WLEN) in the dictionary, from the newest: C set,
; W its header, W2 its code (xt), HFL its flags, INL its inline length
find:   LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
fd1:    LDA W+1
        BEQ fd8
        LDY #2
        LDA (W),Y
        AND #$40                ; hidden: passed over
        BNE fd7
        LDA (W),Y
        AND #$1F
        CMP WLEN
        BNE fd7
        CLC
        LDA W
        ADC #3
        STA W2
        LDA W+1
        ADC #0
        STA W2+1
        LDY #0
fd2:    CPY WLEN
        BEQ fd5
        LDA (W2),Y
        JSR fold
        STA N7
        LDA (W3),Y
        JSR fold
        CMP N7
        BNE fd7
        INY
        BNE fd2
fd5:    LDY #2
        LDA (W),Y
        STA HFL
        CLC
        LDA W2
        ADC WLEN
        STA W2
        BCC fd6
        INC W2+1
fd6:    LDA HFL
        AND #$20
        BEQ fd9
        LDY #0                  ; inline: its length, then the code
        LDA (W2),Y
        STA INL
        INC W2
        BNE fd9
        INC W2+1
fd9:    SEC
        RTS
fd7:    LDY #0
        LDA (W),Y
        PHA
        INY
        LDA (W),Y
        STA W+1
        PLA
        STA W
        JMP fd1
fd8:    CLC
        RTS

; number: the word at W3 as a number in BASE (2012's $ # % first, then
; -; 'C' a character): C set, N0/N1; Y only
number: LDA BASEV
        STA N6
        LDA #0
        STA N0
        STA N1
        STA N3
        LDY #0
        LDA WLEN
        CMP #3
        BNE nm0
        LDA (W3),Y
        CMP #39
        BNE nm0
        LDY #2
        LDA (W3),Y
        CMP #39
        BNE nm0x
        DEY
        LDA (W3),Y
        STA N0
        SEC
        RTS
nm0x:   LDY #0
nm0:    LDA (W3),Y
        LDX #16
        CMP #'$'
        BEQ nmp
        LDX #10
        CMP #'#'
        BEQ nmp
        LDX #2
        CMP #'%'
        BNE nm1
nmp:    STX N6
        INY
nm1:    CPY WLEN
        BEQ nmbad
        LDA (W3),Y
        CMP #'-'
        BNE nm2
        LDA #$80
        STA N3
        INY
        CPY WLEN
        BEQ nmbad
nm2:    LDA (W3),Y
        JSR fold
        JSR digit
        BCC nmbad
        PHA
        JSR mulb
        PLA
        CLC
        ADC N0
        STA N0
        BCC nm3
        INC N1
nm3:    INY
        CPY WLEN
        BNE nm2
        BIT N3
        BPL nm4
        JSR neg01
nm4:    SEC
        RTS
nmbad:  CLC
        RTS
; digit: A a character, C set and A its value when it is a digit below N6
digit:  SEC
        SBC #'0'
        BCC dg8
        CMP #10
        BCC dg1
        CMP #17
        BCC dg8
        SBC #7
dg1:    CMP N6
        BCS dg8
        SEC
        RTS
dg8:    CLC
        RTS
; mulb: N0/N1 times N6 (N2, N4, N5 used)
mulb:   LDA N0
        STA N4
        LDA N1
        STA N5
        LDA #0
        STA N0
        STA N1
        LDA N6
        STA N2
fmb1:    LSR N2
        BCC fmb2
        CLC
        LDA N0
        ADC N4
        STA N0
        LDA N1
        ADC N5
        STA N1
fmb2:    ASL N4
        ROL N5
        LDA N2
        BNE fmb1
        RTS

; ---------------- the compiler ----------------
; cb: the byte A at HERE (A and Y kept); at the source: it moves up (grow),
; else ?OUT OF MEMORY
cb:     STY CBY
        LDY #0
        STA (DP),Y
        LDY CBY
        INC DP
        BNE cb1
        INC DP+1
cb1:    PHA
        LDA DP+1
        CMP SRCV+1
        BCS cb6
cb5:    PLA
        RTS
cb6:    BNE cb7
        LDA DP
        CMP SRCV
        BCC cb5
cb7:    JSR grow
        BCS cb8
        PLA
        RTS
cb8:    JSR errbeg
        JSR rt_prs
        .byte "OUT OF MEMORY",0
        JMP abort
; compw: the word found compiled: its code inline, or a JSR to it
compw:  LDA HFL
        AND #$20
        BNE cw2
        LDA DP
        STA LASTJ
        LDA DP+1
        STA LASTJ+1
        LDA #$20
        JSR cb
        LDA W2
        JSR cb
        LDA W2+1
        JMP cb
cw2:    LDY #0
cw3:    CPY INL
        BEQ cw9
        LDA (W2),Y
        JSR cb
        INY
        BNE cw3
cw9:    LDA #0
        STA LASTJ+1
        RTS
; complit: N0/N1 as a literal: DEX, LDA #lo, STA SLO,X, LDA #hi, STA SHI,X
complit: LDA #$CA
        JSR cb
        LDA #$A9
        JSR cb
        LDA N0
        JSR cb
        LDA #$95
        JSR cb
        LDA #SLO
        JSR cb
        LDA #$A9
        JSR cb
        LDA N1
        JSR cb
        LDA #$95
        JSR cb
        LDA #SHI
        JSR cb
        LDA #0
        STA LASTJ+1
        RTS
; mkhdr: a header for the next word of the line, flags A; the old HERE
; and LATEST kept (DEFN: an error takes it away again); X kept
mkhdr:  STA N7
        JSR parse
        BNE mh1
        JSR errbeg
        JSR rt_prs
        .byte "NAME MISSING",0
        JMP abort
mh1:    CMP #32
        BCC mh2
        JMP e_undef
mh2:    LDA DP
        STA OLDDP
        LDA DP+1
        STA OLDDP+1
        LDA LATEST
        STA OLDLAT
        LDA LATEST+1
        STA OLDLAT+1
        LDA #1
        STA DEFN
        LDA LATEST
        JSR cb
        LDA LATEST+1
        JSR cb
        LDA WLEN
        ORA N7
        JSR cb
        LDY #0
mh3:    LDA (W3),Y
        JSR cb
        INY
        CPY WLEN
        BNE mh3
        LDA OLDDP
        STA LATEST
        LDA OLDDP+1
        STA LATEST+1
        RTS

;@RT
; ---------------- errors (BASIC's way: ?TEXT) ----------------
; errbeg: a new line when the cursor is not at its start, then "?"
errbeg: SEC
        JSR PLOT
        TYA
        BEQ eb1
        LDA #13
        JSR CHROUT
eb1:    LDA #'?'
        JMP CHROUT
e_undef: JSR errbeg
        JSR rt_prs
        .byte "UNDEFINED WORD ",0
        LDY #0
eu1:    CPY WLEN
        BEQ abort
        LDA (W3),Y
        JSR CHROUT
        INY
        BNE eu1
abort:  BIT SRUN                ; RUN: the source's line
        BPL ab1
        JSR rt_prs
        .byte " IN ",0
        LDA RUNL
        LDX RUNL+1
        JSR rt_pru
ab1:    LDX INCF                ; INCLUDE: the innermost file's name and line
        BEQ ab3
        DEX
        STX R2
        JSR rt_prs
        .byte " IN ",0
        LDA R2
        ASL
        ASL
        ASL
        ASL
        TAX
        LDY R2
        LDA INLEN,Y
        STA R2+1
ab2:    LDA INAME,X
        JSR CHROUT
        INX
        DEC R2+1
        BNE ab2
        LDA #32
        JSR CHROUT
        LDA R2
        ASL
        TAY
        LDA ILINE,Y
        LDX ILINE+1,Y
        JSR rt_pru
ab3:    LDA #13
        JSR CHROUT
        JMP (ABRTV)             ; (reset; a program MAKE made: its end)
e_conly: JSR errbeg
        JSR rt_prs
        .byte "COMPILE ONLY",0
        JMP abort
e_div:  JSR errbeg
        JSR rt_prs
        .byte "DIVISION BY ZERO",0
        JMP abort

; ---------------- numbers out ----------------
; pnum: N0/N1 unsigned in BASE (N0, N1 lost; Y used; X kept); pconv: its
; digits in NBUF, the lowest first (CNT of them), pdig prints them
pnum:   JSR pconv
pdig:   LDY CNT
pdg1:   LDA NBUF-1,Y
        JSR CHROUT
        DEY
        BNE pdg1
        RTS
pconv:  LDA BASEV
        CMP #2
        BCC pn0
        CMP #37
        BCC pn00
pn0:    LDA #10
        STA BASEV
pn00:   LDA #0
        STA CNT
pn1:    LDA #0
        LDY #16
pn2:    ASL N0
        ROL N1
        ROL A
        CMP BASEV
        BCC pn3
        SBC BASEV
        INC N0
pn3:    DEY
        BNE pn2
        CMP #10
        BCC pn5
        ADC #6
pn5:    ADC #'0'
        LDY CNT
        STA NBUF,Y
        INC CNT
        LDA N0
        ORA N1
        BNE pn1
        RTS
; sprint: N0/N1 signed, then a space; snum: without it
sprint: JSR snum
        LDA #32
        JMP CHROUT
snum:   LDA N1
        BPL sn1
        LDA #'-'
        JSR CHROUT
        JSR neg01
sn1:    JMP pnum

; ---------------- arithmetic's helpers (on N0-N5) ----------------
neg01:  SEC
        LDA #0
        SBC N0
        STA N0
        LDA #0
        SBC N1
        STA N1
        RTS
neg23:  SEC
        LDA #0
        SBC N2
        STA N2
        LDA #0
        SBC N3
        STA N3
        RTS
neg45:  SEC
        LDA #0
        SBC N4
        STA N4
        LDA #0
        SBC N5
        STA N5
        RTS
dneg:   JSR neg01               ; N0-N3 negated: the low cell, then the
        LDA N0                  ;  high one less the borrow
        ORA N1
        BEQ dn1
        LDA N2
        EOR #$FF
        STA N2
        LDA N3
        EOR #$FF
        STA N3
        RTS
dn1:    JMP neg23
; umul: N0/N1 times N4/N5, unsigned, the product in N0-N3
umul:   LDA #0
        STA N2
        STA N3
        LDY #16
um1:    LDA N0
        LSR A
        BCC um2
        CLC
        LDA N2
        ADC N4
        STA N2
        LDA N3
        ADC N5
        STA N3
um2:    ROR N3
        ROR N2
        ROR N1
        ROR N0
        DEY
        BNE um1
        RTS
; smul: the same signed
smul:   LDA N1
        EOR N5
        STA SGN
        BIT N1
        BPL sm1
        JSR neg01
sm1:    BIT N5
        BPL sm2
        JSR neg45
sm2:    JSR umul
        BIT SGN
        BPL sm3
        JSR dneg
sm3:    RTS
; udiv: N0-N3 by N4/N5, unsigned: the quotient N0/N1, the remainder N2/N3
udiv:   LDA N4
        ORA N5
        BNE ud0
        JMP e_div
ud0:    LDY #16
ud1:    ASL N0
        ROL N1
        ROL N2
        ROL N3
        BCS ud2
        LDA N2
        CMP N4
        LDA N3
        SBC N5
        BCC ud3
ud2:    LDA N2
        SBC N4
        STA N2
        LDA N3
        SBC N5
        STA N3
        INC N0
ud3:    DEY
        BNE ud1
        RTS
; smrem: N0-N3 by N4/N5, symmetric (the quotient towards 0, the
; remainder the dividend's sign): as udiv; SGN the quotient's sign,
; SGN2 the dividend's, N6/N7 the divisor as it was
smrem:  LDA N4
        STA N6
        LDA N5
        STA N7
        EOR N3
        STA SGN
        LDA N3
        STA SGN2
        BPL sr1
        JSR dneg
sr1:    BIT N5
        BPL sr2
        JSR neg45
sr2:    JSR udiv
        BIT SGN
        BPL sr3
        JSR neg01
sr3:    BIT SGN2
        BPL sr4
        JSR neg23
sr4:    RTS
; fmmod: floored (towards minus infinity): from smrem, one less and the
; divisor added when the remainder is not 0 and the signs differ
fmmod:  JSR smrem
        BIT SGN
        BPL fm9
        LDA N2
        ORA N3
        BEQ fm9
        LDA N0
        BNE fm1
        DEC N1
fm1:    DEC N0
        CLC
        LDA N2
        ADC N6
        STA N2
        LDA N3
        ADC N7
        STA N3
fm9:    RTS
; ld2: N0/N1 = the second cell (SLO+1,X), N4/N5 = the top; the double's
; high cell N2/N3 its sign
ld2:    LDA SLO,X
        STA N4
        LDA SHI,X
        STA N5
        LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
sx23:   LDA #0
        BIT N1
        BPL sx1
        LDA #$FF
sx1:    STA N2
        STA N3
        RTS
; ld3: a double (SLO+2,X low, SLO+1,X high) in N0-N3, the top in N4/N5
ld3:    LDA SLO,X
        STA N4
        LDA SHI,X
        STA N5
        LDA SLO+2,X
        STA N0
        LDA SHI+2,X
        STA N1
        LDA SLO+1,X
        STA N2
        LDA SHI+1,X
        STA N3
        RTS
; st2: the remainder N2/N3 as the second cell, the quotient N0/N1 the top
st2:    LDA N2
        STA SLO+1,X
        LDA N3
        STA SHI+1,X
st1:    LDA N0
        STA SLO,X
        LDA N1
        STA SHI,X
        RTS
; flags: true or false as the top (2: the two cells become one)
pt2:    INX
ptrue:  LDA #$FF
        STA SLO,X
        STA SHI,X
        RTS
pf2:    INX
pfalse: LDA #0
        STA SLO,X
        STA SHI,X
        RTS
; scmp: N set when the second is less than the top (signed)
scmp:   LDA SLO+1,X
        CMP SLO,X
        LDA SHI+1,X
        SBC SHI,X
        BVC sc1
        EOR #$80
sc1:    RTS
;@IA
; cinl: the inline code after the JSR laid down (compile only): its length
; first; the caller's caller gets the RTS
cinl:   LDA STATEV
        BNE ci1
        JMP e_conly
ci1:    PLA
        STA W
        PLA
        STA W+1
        LDY #1                  ; (W),1 the length, the code after it
        LDA (W),Y
        CLC
        ADC #2
        STA INL
        INY
ci2:    LDA (W),Y
        JSR cb
        INY
        CPY INL
        BNE ci2
        LDA #0
        STA LASTJ+1
        RTS

;@RT
; ---------------- step 2: the runtime of the control words ----------------
; DO ... LOOP: the limit and the index on the return stack (TSX: the index
; at $101,X, the limit at $103,X inside the loop's word; in ploop and
; pploop, called, 2 more). LOOP: JSR ploop, BCS +3, JMP start, then 4 PLAs
; (LEAVE's place: JMPs to them); ?DO: JSR pqdo, BCC +3, JMP there
pdo:    PLA                     ; ( limit index -- )
        STA R0
        PLA
        STA R0+1
        LDA SHI+1,X
        PHA
        LDA SLO+1,X
        PHA
        LDA SHI,X
        PHA
        LDA SLO,X
        PHA
        INX
        INX
        LDA R0+1
        PHA
        LDA R0
        PHA
        RTS
pqdo:   LDA SLO,X               ; C set: the index is the limit (none run)
        CMP SLO+1,X
        BNE pqd1
        LDA SHI,X
        CMP SHI+1,X
        BEQ pdo
pqd1:   CLC
        BCC pdo
; ploop: the index one more; C set when it is the limit (the loop ends)
ploop:  STX XS
        TSX
        INC $0103,X
        BNE plp1
        INC $0104,X
plp1:   LDA $0103,X
        CMP $0105,X
        BNE plp2
        LDA $0104,X
        CMP $0106,X
        BNE plp2
        LDX XS
        SEC
        RTS
plp2:   LDX XS
        BIT STKEY               ; RUN/STOP: ?BREAK
        BPL ubrk
        CLC
        RTS
; pploop: ( n -- ) the index n more; C set when it passed from the limit
; less one to the limit, either way (the index less the limit, its top bit
; flipped, plus n: an overflow)
pploop: LDA SLO,X
        STA R2
        LDA SHI,X
        STA R2+1
        INX
        STX XS
        TSX
        SEC
        LDA $0103,X
        SBC $0105,X
        STA R0
        LDA $0104,X
        SBC $0106,X
        EOR #$80
        STA R0+1
        CLC
        LDA R0
        ADC R2
        LDA R0+1
        ADC R2+1
        PHP
        CLC
        LDA $0103,X
        ADC R2
        STA $0103,X
        LDA $0104,X
        ADC R2+1
        STA $0104,X
        PLP
        LDX XS
        BVS ppl9
        BIT STKEY
        BPL ubrk
        CLC
        RTS
ppl9:   SEC
        RTS
; ubrk: RUN/STOP in a loop (the backward branches test STKEY: BIT, BMI +3,
; JSR ubrk)
ubrk:   JSR errbeg
        JSR rt_prs
        .byte "BREAK",0
        JMP abort
; rsck: before RECURSE's JSR: RUN/STOP, and room on the return stack
rsck:   BIT STKEY
        BPL ubrk
        STX XS
        TSX
        CPX #$30
        LDX XS
        BCS rsck9
        JSR errbeg
        JSR rt_prs
        .byte "RETURN STACK FULL",0
        JMP abort
rsck9:  RTS
; the strings after a JSR: their length, the text; R0 the JSR's last byte
; (its return address); sret goes on after the text
pdotq:  PLA                     ; ." TEXT"
        STA R0
        PLA
        STA R0+1
        JSR r0type
        JMP sret
psq:    PLA                     ; S" TEXT" ( -- addr len )
        STA R0
        PLA
        STA R0+1
        DEX
        CLC
        LDA R0
        ADC #2
        STA SLO,X
        LDA R0+1
        ADC #0
        STA SHI,X
        DEX
        LDY #1
        LDA (R0),Y
        STA SLO,X
        LDA #0
        STA SHI,X
        JMP sret
pabq:   PLA                     ; ABORT" TEXT" ( f -- )
        STA R0
        PLA
        STA R0+1
        INX
        LDA SLO-1,X
        ORA SHI-1,X
        BNE pab1
sret:   LDY #1
        LDA (R0),Y
        SEC
        ADC R0
        TAY
        LDA R0+1
        ADC #0
        PHA
        TYA
        PHA
        RTS
pab1:   JSR errbeg
        JSR r0type
        JMP abort
r0type: LDY #1
        LDA (R0),Y
        STA R2
        INC R2                  ; (the text's last byte: 1 + its length)
r0t1:   CPY R2
        BEQ r0t9
        INY
        LDA (R0),Y
        JSR CHROUT
        JMP r0t1
r0t9:   RTS
;@IA
; pdoes: DOES> in the word being run: the word CREATE made last goes on
; at the code after the JSR (its RTS at 9 a JMP there); the word running
; ends here
pdoes:  PLA
        CLC
        ADC #1
        STA R0
        PLA
        ADC #0
        STA R0+1
        JSR lxt
        LDY #2
        LDA (W),Y
        AND #$20
        BNE pdbad
        LDY #9
        LDA (W2),Y
        CMP #$60
        BEQ pd1
        CMP #$4C
        BNE pdbad
pd1:    LDA #$4C
        STA (W2),Y
        INY
        LDA R0
        STA (W2),Y
        INY
        LDA R0+1
        STA (W2),Y
        RTS
pdbad:  JSR errbeg
        JSR rt_prs
        .byte "NOT CREATED",0
        JMP abort
; lxt: W the newest header, W2 its code (xt); hxt: W2 the code of header W
lxt:    LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
hxt:    LDY #2
        LDA (W),Y
        AND #$20
        CMP #$20                ; inline: its length byte too
        LDA (W),Y
        AND #$1F
        ADC #3
        ADC W
        STA W2
        LDA W+1
        ADC #0
        STA W2+1
        RTS

; ---------------- step 2: compiling the control words ----------------
; the control stack is the data stack: an address and a tag (1 IF's JMP
; to fill in, 2 BEGIN's place, 3 DO's start, 4 the LEAVEs before it)
conly:  LDA STATEV
        BNE cpu9
        JMP e_conly
cpush:  INC CDEP                ; N0/N1 and the tag A
        PHA
        DEX
        LDA N0
        STA SLO,X
        LDA N1
        STA SHI,X
        DEX
        PLA
        STA SLO,X
        LDA #0
        STA SHI,X
cpu9:   RTS
cpop:   CPX #SP0-1              ; the tag A on top: N0/N1 the address
        BCS cpbad
        CMP SLO,X
        BNE cpbad
        LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
        INX
        INX
        DEC CDEP
        RTS
cpbad:  JSR errbeg
        JSR rt_prs
        .byte "UNBALANCED",0
        JMP abort
; c0br: the flag dropped and tested, a JMP to N0/N1 taken when it is 0
c0br:   LDY #0
cz1:    LDA t0br,Y
        JSR cb
        INY
        CPY #8
        BNE cz1
cbn01:  LDA N0
        JSR cb
        LDA N1
        JMP cb
t0br:   .byte $E8,$B5,SLO-1,$15,SHI-1,$D0,$03,$4C
; cbrk: RUN/STOP looked at (before a backward branch)
cbrk:   LDY #0
cbk1:   LDA tbrk,Y
        JSR cb
        INY
        CPY #7
        BNE cbk1
        RTS
tbrk:   .byte $24,STKEY,$30,$03,$20,<ubrk,>ubrk
; cjsr: JSR A/Y laid down (a helper's: no tail JMP)
cjsr:   PHA
        LDA #$20
        JSR cb
        PLA
        JSR cb
        TYA
        JMP cb
; origp: N0/N1 the JMP's address just laid down (HERE less 2), tag 1
origp:  SEC
        LDA DP
        SBC #2
        STA N0
        LDA DP+1
        SBC #0
        STA N1
        LDA #1
        JMP cpush
; resolve: the JMP's address at N0/N1 is HERE; no tail JMP from here
resolve: LDY #0
        LDA DP
        STA (N0),Y
        INY
        LDA DP+1
        STA (N0),Y
        LDA #0
        STA LASTJ+1
        RTS
; dobeg: the JSR A/Y, then the LEAVEs before kept (tag 4), none now
dobeg:  JSR cjsr
        LDA LVCH
        STA N0
        LDA LVCH+1
        STA N1
        LDA #4
        JSR cpush
        LDA #0
        STA LVCH
        STA LVCH+1
        INC LDEP
        RTS
dostart: LDA DP
        STA N0
        LDA DP+1
        STA N1
        LDA #3
        JMP cpush
; cleave: a JMP to the loop's end, chained (LVCH: the last one's address)
cleave: LDA #$4C
        JSR cb
        LDA DP+1
        PHA
        LDA DP
        PHA
        LDA LVCH
        JSR cb
        LDA LVCH+1
        JSR cb
        PLA
        STA LVCH
        PLA
        STA LVCH+1
        RTS
; lpend: LOOP's and +LOOP's end: JSR A/Y, BCS +3, JMP start; the LEAVEs to
; here; the index and limit dropped (4 PLAs)
lpend:  PHA
        JSR conly
        PLA
        JSR cjsr
        LDA #3
        JSR cpop
        LDA #$B0
        JSR cb
        LDA #3
        JSR cb
        LDA #$4C
        JSR cb
        JSR cbn01
lp1:    LDA LVCH+1
        BEQ lp2
        STA N1
        LDA LVCH
        STA N0
        LDY #0
        LDA (N0),Y
        STA LVCH
        INY
        LDA (N0),Y
        STA LVCH+1
        LDA DP+1
        STA (N0),Y
        DEY
        LDA DP
        STA (N0),Y
        JMP lp1
lp2:    LDA #$68
        JSR cb
        JSR cb
        JSR cb
        JSR cb
        LDA #0
        STA LASTJ+1
        LDA #4
        JSR cpop
        LDA N0
        STA LVCH
        LDA N1
        STA LVCH+1
        DEC LDEP
        RTS

; ---------------- step 2: strings ----------------
; parsec: TIB from >IN up to the character A (the space after the word
; skipped first): W3 and WLEN; >IN after the character
parsec: STA R2
        LDY TOIN
        LDA TIB,Y
        BEQ pc1
        INY
pc1:    STY WST
pc2:    LDA TIB,Y
        BEQ pc3
        CMP R2
        BEQ pc3
        INY
        BNE pc2
pc3:    PHA
        TYA
        SEC
        SBC WST
        STA WLEN
        PLA
        BEQ pc4
        INY
pc4:    STY TOIN
        CLC
        LDA #<TIB
        ADC WST
        STA W3
        LDA #>TIB
        ADC #0
        STA W3+1
        RTS
; ptyw: the text at W3 (WLEN) printed
ptyw:   LDY #0
pw1:    CPY WLEN
        BEQ pw9
        LDA (W3),Y
        JSR CHROUT
        INY
        BNE pw1
pw9:    RTS
; cstr: JSR A/Y, the length and the text at W3
cstr:   JSR cjsr
        LDA WLEN
        JSR cb
        LDY #0
cs1:    CPY WLEN
        BEQ pw9
        LDA (W3),Y
        JSR cb
        INY
        BNE cs1

; ---------------- step 2: the editor and the files ----------------
; edcall: editor.asm's command at A/X, run as its docmd runs one: CSP the
; stack here, so an error (derr) comes back from here with C set
edcall: STA R0
        STX R0+1
        TSX
        STX CSP
        JMP (R0)
cmdok:  CLC
        LDA #1
        RTS
oom     = cb8                   ; (editor.asm's ?OUT OF MEMORY: the line or LOAD)
; rdnum: decimal digits at TIB,Y: R2, C set when there was one; Y after
rdnum:  LDA #0
        STA R2
        STA R2+1
        STA R0
rdn1:   LDA TIB,Y
        SEC
        SBC #'0'
        CMP #10
        BCS rdn9
        PHA
        LDA R2                  ; R2 * 10 + the digit
        ASL
        STA R0+1
        LDA R2+1
        ROL
        PHA
        ASL R2
        ROL R2+1
        ASL R2
        ROL R2+1
        ASL R2
        ROL R2+1
        CLC
        LDA R2
        ADC R0+1
        STA R2
        PLA
        ADC R2+1
        STA R2+1
        PLA
        CLC
        ADC R2
        STA R2
        BCC rdn2
        INC R2+1
rdn2:   INC R0
        INY
        BNE rdn1
rdn9:   LDA R0
        CMP #1
        RTS
; edtry: a line typed in the editor beginning with a number: stored
; (editor.asm's el1: the number alone deletes it), C set; else C clear
edtry:  JSR gsrc                ; (a page at least for the source)
        LDY #0
et1:    LDA TIB,Y
        CMP #32
        BNE et2
        INY
        BNE et1
et2:    JSR rdnum
        BCC et9
        LDA R2
        STA LNUM
        LDA R2+1
        STA LNUM+1
        LDA TIB,Y
        CMP #32
        BNE et3
        INY
et3:    CLC
        TYA
        ADC #<TIB
        STA TP
        LDA #>TIB
        ADC #0
        STA TP+1
        JSR el1
        SEC
et9:    RTS
; getname: NAME or "NAME" from >IN: FNAME, FNLEN (Z set: none); X used
getname: LDY TOIN
gn1:    LDA TIB,Y
        CMP #32
        BNE gn2
        INY
        BNE gn1
gn2:    LDX #0
        CMP #34
        BNE gn4
        INY
gn3:    LDA TIB,Y
        BEQ gn8
        INY
        CMP #34
        BEQ gn8
        CPX #16
        BCS gn3
        STA FNAME,X
        INX
        BNE gn3
gn4:    LDA TIB,Y
        BEQ gn8
        CMP #32
        BEQ gn8
        INY
        CPX #16
        BCS gn4
        STA FNAME,X
        INX
        BNE gn4
gn8:    STY TOIN
        STX FNLEN
        TXA
        RTS
; svnamed: SAVE "NAME": asked first when it is there and is not the file
; worked on (editor.asm's csv2 then writes it)
svnamed: JSR addext
        LDA DEV
        CMP CURDEV
        BNE vsn1
        LDX FNLEN
        CPX CURLEN
        BNE vsn1
vsn0:    LDA FNAME-1,X
        CMP CURNM-1,X
        BNE vsn1
        DEX
        BNE vsn0
        JMP csv2
vsn1:    JSR ropen               ; there?
        PHP
        BCS vsn2
        LDA #2
        JSR rt_fclose
vsn2:    JSR close15
        PLP
        BCS vsn4
        JSR rt_prs
        .byte "REPLACE ",34,0
        LDY #0
vsn3:    LDA FNAME,Y
        JSR CHROUT
        INY
        CPY FNLEN
        BNE vsn3
        JSR rt_prs
        .byte 34,"? Y/N ",0
vsnk:    JSR GETIN
        CMP #0
        BEQ vsnk
        PHA
        JSR CHROUT
        LDA #13
        JSR CHROUT
        PLA
        CMP #'Y'
        BEQ vsn4
        JSR rt_prs
        .byte "NOT SAVED",13,0
        JMP cmdok
vsn4:    JMP csv2
svcur:  LDX CURLEN              ; SAVE alone: the file worked on
        BEQ svc1
        JMP csv3
svc1:   JSR errbeg
        JSR rt_prs
        .byte "NO NAME",0
        JMP abort
; incopen: INCLUDE's file (FNAME, .FTH added) open with level INCF's FCB
; (file 3 + the level), the line typed kept (ISAV), its lines read one an
; f_read (up to RETURN) into TIB and interpreted; incend: the innermost
; closed, the line it came from back; incall: all of them
incopen: JSR addext
        LDA INCF
        JSR ropenx
        BCC io1
        LDA EXTF
        BEQ io9
        LDA DSC
        CMP #62
        BNE io9
        JSR dropext
        LDA INCF
        JSR ropenx
        BCC io1
io9:    JMP derr
io1:    LDX INCF                ; the line typed, its name, line 0
        LDA TOIN
        STA ITOIN,X
        LDA FNLEN
        STA INLEN,X
        LDA #0
        STA FFLG,X
        TXA
        ASL
        TAY
        LDA #0
        STA ILINE,Y
        STA ILINE+1,Y
        JSR isavp
        LDY #ISAVN-1
isv1:    LDA TIB,Y
        STA (R2),Y
        DEY
        BPL isv1
        TXA
        ASL
        ASL
        ASL
        ASL
        TAX
        LDY #0
isv2:    LDA FNAME,Y
        STA INAME,X
        INX
        INY
        CPY FNLEN
        BNE isv2
        INC INCF
        JSR io_fast
incrun: JSR incline
        BCS incdone
        LDA INCF
        ASL
        TAY
        LDA ILINE-2,Y
        CLC
        ADC #1
        STA ILINE-2,Y
        BCC ir1
        LDA ILINE-1,Y
        ADC #0
        STA ILINE-1,Y
ir1:    LDA #0
        STA TOIN
        JSR interp
        JMP incrun
incdone: JSR incend
        JMP cmdok
; isavp: R2 the level X's ISAV (X kept)
isavp:  LDA isavlo,X
        STA R2
        LDA isavhi,X
        STA R2+1
        RTS
isavlo: .byte <ISAV,<ISAV+ISAVN,<ISAV+ISAVN+ISAVN
isavhi: .byte >ISAV,>ISAV+ISAVN,>ISAV+ISAVN+ISAVN
; incline: the innermost file's next line in TIB (its RETURN off, a 0
; after it): C clear; its end: C set
incline: LDX INCF
        DEX
        LDA FFLG,X              ; (bit 6: its end seen)
        AND #$40
        BNE il9
        TXA
        JSR fcbad
        LDA #ISAVN-1
        STA N0
        LDA #0
        STA N1
        LDA #13
        STA FSTP
        LDA #<TIB
        LDX #>TIB
        JSR fsetb
        LDY #FN_READ
        JSR fdo
        BCC il2
        CMP #FE_EOF
        BNE il8
        LDY INCF
        LDA #$40
        STA FFLG-1,Y
        TXA
        BEQ il9
il2:    JSR cutcr
        CLC
        RTS
il8:    JSR incall              ; (the drive's error)
        JSR dstat0
        JMP derr
il9:    SEC
        RTS
; cutcr: TIB's X bytes (as f_read gave them) a line: its RETURN off, a 0
cutcr:  TXA
        BEQ cc1
        LDA TIB-1,X
        CMP #13
        BNE cc1
        DEX
cc1:    LDA #0
        STA TIB,X
        RTS
incend: LDX INCF
        BEQ ie9
        DEX
        STX INCF
        TXA
        JSR fcbad
        LDY #FN_CLOSE
        JSR fdo
        LDX INCF
        LDA ITOIN,X
        STA TOIN
        JSR isavp
        LDY #ISAVN-1
ie1:    LDA (R2),Y
        STA TIB,Y
        DEY
        BPL ie1
        JMP cl15q
ie9:    RTS
incall: LDA INCF
        BEQ ie9
        JSR incend
        JMP incall
; edfind: the source's line where ": NAME" is (W3, WLEN): C set, Z1 it
edfind: LDY #0
ef0:    LDA (W3),Y
        JSR fold
        STA NAMEB,Y
        INY
        CPY WLEN
        BNE ef0
        LDA SRCV
        STA Z1
        LDA SRCV+1
        STA Z1+1
ef1:    LDY #0
        LDA (Z1),Y
        BEQ ef9
        LDY #3
ef2:    LDA (Z1),Y
        BEQ ef8
        INY
        CMP #':'
        BNE ef2
        LDA (Z1),Y
        CMP #32
        BNE ef2
ef3:    INY
        LDA (Z1),Y
        CMP #32
        BEQ ef3
        STY R2
        LDX #0
ef4:    LDA (Z1),Y
        JSR fold
        CMP NAMEB,X
        BNE ef5
        INY
        INX
        CPX WLEN
        BNE ef4
        LDA (Z1),Y
        BEQ ef6
        CMP #32
        BEQ ef6
ef5:    LDY R2
        JMP ef2
ef6:    SEC
        RTS
ef8:    LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC ef1
        INC Z1+1
        BNE ef1
ef9:    CLC
        RTS

; ---------------- step 2: SEE, the code read back ----------------
; A colon word: the JSRs' names, literals, the inline words matched (the
; longest), the control words from their branches (a forward one: IF and
; THEN at its target; a JMP forward: ELSE, or LEAVE to the 4 PLAs; a
; backward one: UNTIL or AGAIN, BEGIN at its target, found in a first
; pass), the helpers' JSRs (DO LOOP ." ...). WHILE ... REPEAT reads back
; as IF ... AGAIN THEN, the same code. CONSTANT, VARIABLE, CREATE and the
; kernel's own words (CODE) are named for what they are.
see:    STX DSP
        JSR parse
        BNE see1
        JMP mh1n
see1:   JSR find
        BCS see2
        JMP e_undef
see2:   LDA W
        STA SEEH
        LDA W+1
        STA SEEH+1
        LDA W2
        STA SEEX
        STA R0
        LDA W2+1
        STA SEEX+1
        STA R0+1
        LDA HFL
        STA SEEF
        LDA DP                  ; its end: the header after it, else HERE
        STA SEEE
        LDA DP+1
        STA SEEE+1
        LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
sea1:   LDA W
        CMP SEEH
        BNE sea2
        LDA W+1
        CMP SEEH+1
        BEQ sea3
sea2:   LDA W
        STA SEEE
        LDA W+1
        STA SEEE+1
        JSR wlink
        BNE sea1
sea3:   LDA SEEX
        CMP #<kernend
        LDA SEEX+1
        SBC #>kernend
        BCS sea4
        JSR rt_prs
        .byte "CODE",0
        JMP seenm
sea4:   JSR islit
        BCS sea4a
        JMP sea6
sea4a:
        LDA SEEF
        AND #$20
        BEQ sea5
        CLC                     ; inline: a VARIABLE's value is its body
        LDA SEEX
        ADC #10
        TAY
        LDA SEEX+1
        ADC #0
        CPY N0
        BNE sea4c
        CMP N1
        BNE sea4c
        JSR rt_prs
        .byte "VARIABLE",0
        JMP seenm
sea4c:  JSR snum
        JSR rt_prs
        .byte " CONSTANT",0
        JMP seenm
sea5:   CLC                     ; CREATE's: the literal, RTS 0 or JMP,
        LDA SEEX                ;  then its body (a colon word's: 10 bytes)
        ADC #10
        TAY
        LDA SEEX+1
        ADC #0
        CPY SEEE
        BNE sea5a
        CMP SEEE+1
        BEQ sea6
sea5a:  LDY #9
        LDA (R0),Y
        CMP #$4C
        BNE sea5b
        LDY #10                 ; a JMP to a word: a colon word's last
        LDA (R0),Y
        STA Z2
        INY
        LDA (R0),Y
        STA Z2+1
        JSR xtfind
        BCC sea5d
        JMP sea6
sea5b:
        CMP #$60
        BNE sea6
        INY
        LDA (R0),Y
        BNE sea6
        JSR rt_prs
        .byte "CREATE",0
        JMP seenm
sea5d:  JSR rt_prs
        .byte "CREATE",0
        JSR seenm0
        JSR rt_prs
        .byte " ( DOES> OF ",0
        JSR xtin
        JSR wname
        JSR rt_prs
        .byte " )",0
        JMP seecr
sea6:   LDA #0                  ; a colon word: the BEGINs, then shown
        STA SEEPR
        STA NBT
        JSR seepass
        JSR rt_prs
        .byte ":",0
        JSR seenm0
        LDA #$80
        STA SEEPR
        JSR seepass
        BIT SEEF
        BPL seecr
        JSR rt_prs
        .byte " IMMEDIATE",0
        JMP seecr
seenm:  JSR seenm0
seecr:  LDA #13
        JSR CHROUT
        LDX DSP
        RTS
seenm0: LDA SEEH                ; " NAME"
        STA W
        LDA SEEH+1
        STA W+1
        LDA #32
        JSR CHROUT
wname:  LDY #2                  ; header W's name
        LDA (W),Y
        AND #$1F
        STA CNT
        LDY #3
wn1:    LDA (W),Y
        JSR CHROUT
        INY
        DEC CNT
        BNE wn1
        RTS
wlink:  LDY #0                  ; W the header before (Z clear: one)
        LDA (W),Y
        PHA
        INY
        LDA (W),Y
        STA W+1
        PLA
        STA W
        LDA W+1
        RTS
; xtin: W the header the address Z2 is in (the newest below it)
xtin:   LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
xi1:    LDA W
        CMP Z2
        LDA W+1
        SBC Z2+1
        BCC xi9
        JSR wlink
        BNE xi1
xi9:    RTS
; xtfind: C set when Z2 is a word's code: W its header
xtfind: LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
xf1:    LDA W+1
        BEQ xf9
        JSR hxt
        LDA W2
        CMP Z2
        BNE xf2
        LDA W2+1
        CMP Z2+1
        BNE xf2
        SEC
        RTS
xf2:    JSR wlink
        JMP xf1
xf9:    CLC
        RTS
; islit: C set when a literal is at R0: N0/N1 its value
islit:  LDY #8
isl1:   CPY #2
        BEQ isl2
        CPY #6
        BEQ isl2
        LDA (R0),Y
        CMP tlit,Y
        BNE isl9
isl2:   DEY
        BPL isl1
        LDY #2
        LDA (R0),Y
        STA N0
        LDY #6
        LDA (R0),Y
        STA N1
        SEC
        RTS
isl9:   CLC
        RTS
tlit:   .byte $CA,$A9,0,$95,SLO,$A9,0,$95,SHI
; seepass: the items from SEEX to SEEE (shown when SEEPR is $80)
seepass: LDA SEEX
        STA R0
        LDA SEEX+1
        STA R0+1
        LDA #0
        STA NFT
sp1:    LDA R0
        CMP SEEE
        LDA R0+1
        SBC SEEE+1
        BCC sp2
        RTS
sp2:    BIT SEEPR
        BPL sp3
        JSR seetb
sp3:    JSR seeitem
        CLC
        ADC R0
        STA R0
        BCC sp1
        INC R0+1
        JMP sp1
; seesp: (shown) a space, or a new line past column 30
seesp:  BIT SEEPR
        BPL ss9
        SEC
        JSR PLOT
        CPY #30
        BCC ss1
        LDA #13
        JSR CHROUT
        LDA #32
        JSR CHROUT
ss1:    LDA #32
        JMP CHROUT
ss9:    RTS
; sprs: a space, then the text after the JSR (shown when SEEPR is $80)
sprs:   PLA
        STA Z3
        PLA
        STA Z3+1
        STX SEEXS
        JSR seesp
spr1:   INC Z3
        BNE spr2
        INC Z3+1
spr2:   LDY #0
        LDA (Z3),Y
        BEQ spr3
        BIT SEEPR
        BPL spr1
        JSR CHROUT
        JMP spr1
spr3:   LDX SEEXS
        LDA Z3+1
        PHA
        LDA Z3
        PHA
        RTS
; seetb: THEN for the forward branches to here, BEGIN for a backward one
seetb:  LDA NFT
        ASL
        STA SEEN
        LDX #0
bst1:    CPX SEEN
        BCS bst3
        LDA FT,X
        CMP R0
        BNE bst2
        LDA FT+1,X
        CMP R0+1
        BNE bst2
        LDA #0
        STA FT+1,X
        JSR sprs
        .byte "THEN",0
bst2:    INX
        INX
        JMP bst1
bst3:    LDA NBT
        ASL
        STA SEEN
        LDX #0
bst4:    CPX SEEN
        BCS bst6
        LDA BT,X
        CMP R0
        BNE bst5
        LDA BT+1,X
        CMP R0+1
        BNE bst5
        JSR sprs
        .byte "BEGIN",0
        RTS
bst5:    INX
        INX
        JMP bst4
bst6:    RTS
addft:  LDA NFT                 ; Z2 a forward target
        CMP #8
        BCS af9
        ASL
        TAX
        LDA Z2
        STA FT,X
        LDA Z2+1
        STA FT+1,X
        INC NFT
af9:    RTS
addbt:  BIT SEEPR               ; (the first pass) Z2 a backward target
        BMI af9
        LDA NBT
        CMP #8
        BCS af9
        ASL
        TAX
        LDA Z2
        STA BT,X
        LDA Z2+1
        STA BT+1,X
        INC NBT
        RTS
; elseft: ELSE's JMP (to Z2) takes the place of the IF's target after it
elseft: CLC
        LDA R0
        ADC #3
        STA Z3
        LDA R0+1
        ADC #0
        STA Z3+1
        LDA NFT
        ASL
        STA SEEN
        LDX #0
ee1:    CPX SEEN
        BCS addft
        LDA FT,X
        CMP Z3
        BNE ee2
        LDA FT+1,X
        CMP Z3+1
        BNE ee2
        LDA Z2
        STA FT,X
        LDA Z2+1
        STA FT+1,X
        RTS
ee2:    INX
        INX
        JMP ee1
tgt:    LDY #1                  ; Z2 the JMP's or JSR's address
        LDA (R0),Y
        STA Z2
        INY
        LDA (R0),Y
        STA Z2+1
        RTS
; atend3: " ;" when the JMP at R0 is the word's last
atend3: CLC
        LDA R0
        ADC #3
        TAY
        LDA R0+1
        ADC #0
        CPY SEEE
        BNE ae9
        CMP SEEE+1
        BNE ae9
        JSR sprs
        .byte ";",0
ae9:    LDA #3
        RTS
; callnm: the name of the word at Z2 (else $ and the address)
callnm: STX SEEXS
        JSR seesp
        JSR xtfind
        BCC cn8
        BIT SEEPR
        BPL cn9
        JMP wname
cn8:    LDA Z2
        STA N0
        LDA Z2+1
        STA N1
phex:   BIT SEEPR               ; $ and N0/N1 in hex
        BPL cn9
        LDA #'$'
        JSR CHROUT
        LDA BASEV
        PHA
        LDA #16
        STA BASEV
        JSR pnum
        PLA
        STA BASEV
cn9:    RTS
; seeitem: the item at R0 (shown when SEEPR is $80): A its length
seeitem: LDA BRKF               ; (the item before: the RUN/STOP test)
        STA PBRK
        LDA #0
        STA BRKF
        JSR islit
        BCC fsi1
        BIT SEEPR
        BPL si0
        JSR seesp
        JSR snum
si0:    LDA #9
        RTS
fsi1:    LDY #0
        LDA (R0),Y
        CMP #$E8
        BNE si3
        LDY #7                  ; IF (UNTIL): the flag, BNE +3, JMP
fsi2:    LDA (R0),Y
        CMP t0br,Y
        BNE si8j
        DEY
        BPL fsi2
        LDY #8
        LDA (R0),Y
        STA Z2
        INY
        LDA (R0),Y
        STA Z2+1
        LDA R0
        CMP Z2
        LDA R0+1
        SBC Z2+1
        BCS si2b
        JSR addft
        JSR sprs
        .byte "IF",0
        LDA #10
        RTS
si2b:   JSR addbt
        JSR sprs
        .byte "UNTIL",0
        LDA #10
        RTS
si3:    CMP #$24
        BNE si4
        LDY #6                  ; the RUN/STOP test: not shown
si3a:   LDA (R0),Y
        CMP tbrk,Y
        BNE si8j
        DEY
        BPL si3a
        INC BRKF
        LDA #7
        RTS
si8j:   JMP si8
si4:    CMP #$4C
        BNE si5
        JSR tgt
        LDA PBRK                ; (a loop to the word's start: not RECURSE)
        BNE si4a
        LDA Z2
        CMP SEEX
        BNE si4a
        LDA Z2+1
        CMP SEEX+1
        BNE si4a
        JSR sprs
        .byte "RECURSE",0
        JMP atend3
si4a:   LDA Z2                  ; out of the word: a word called last
        CMP SEEX
        LDA Z2+1
        SBC SEEX+1
        BCC si4b
        LDA Z2
        CMP SEEE
        LDA Z2+1
        SBC SEEE+1
        BCC si4c
si4b:   JSR callnm
        JMP atend3
si4c:   LDA R0
        CMP Z2
        LDA R0+1
        SBC Z2+1
        BCC si4d
        JSR addbt
        JSR sprs
        .byte "AGAIN",0
        LDA #3
        RTS
si4d:   LDY #0                  ; forward: LEAVE (to the PLAs) or ELSE
        LDA (Z2),Y
        CMP #$68
        BNE si4e
        JSR sprs
        .byte "LEAVE",0
        LDA #3
        RTS
si4e:   JSR elseft
        JSR sprs
        .byte "ELSE",0
        LDA #3
        RTS
si5:    CMP #$20
        BEQ si5a
        JMP si6
si5a:
        JSR tgt
        LDX #0
sh1:    LDA thelp+1,X           ; the helpers: DO LOOP ." ...
        BEQ sh8
        CMP Z2+1
        BNE sh5
        LDA thelp,X
        CMP Z2
        BNE sh5
        LDA thelp+2,X
        STA BESTL
        STX SEEXS
        JSR seesp
        LDX SEEXS
sh2:    LDA thelp+3,X
        BEQ sh3
        BIT SEEPR
        BPL sh2a
        JSR CHROUT
sh2a:   INX
        BNE sh2
sh3:    LDA BESTL
        BNE sh4
        LDY #3                  ; a string: its text, then "
        LDA (R0),Y
        CLC
        ADC #3
        STA CNT
        BIT SEEPR
        BPL sh3c
        LDA #32
        JSR CHROUT
sh3a:   CPY CNT
        BEQ sh3b
        INY
        LDA (R0),Y
        JSR CHROUT
        JMP sh3a
sh3b:   LDA #34
        JSR CHROUT
sh3c:   LDA CNT
        CLC
        ADC #1
sh4:    RTS
sh5:    INX                     ; the next entry
        INX
        INX
sh6:    INX
        LDA thelp-1,X
        BNE sh6
        BEQ sh1
sh8:    LDA Z2                  ; (RECURSE's check: not shown)
        CMP #<rsck
        BNE sh8a
        LDA Z2+1
        CMP #>rsck
        BNE sh8a
        LDA #3
        RTS
sh8a:   LDA Z2
        CMP SEEX
        BNE sh9
        LDA Z2+1
        CMP SEEX+1
        BNE sh9
        JSR sprs
        .byte "RECURSE",0
        LDA #3
        RTS
sh9:    JSR callnm
        LDA #3
        RTS
si6:    CMP #$60
        BNE si8
        CLC                     ; RTS: ; last, else EXIT
        LDA R0
        ADC #1
        TAY
        LDA R0+1
        ADC #0
        CPY SEEE
        BNE si6a
        CMP SEEE+1
        BNE si6a
        JSR sprs
        .byte ";",0
        LDA #1
        RTS
si6a:   JSR sprs
        .byte "EXIT",0
        LDA #1
        RTS
si8:    LDA #0                  ; the longest inline word that matches
        STA BESTL
        LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
im1:    LDA W+1
        BEQ im8
        JSR hxt
        LDY #2
        LDA (W),Y
        AND #$20
        BEQ im2
        LDA (W),Y               ; inline: its length before the code
        AND #$1F
        CLC
        ADC #3
        TAY
        LDA (W),Y
        JMP im3
im2:    LDY #0                  ; >R R> R@: JSR cinl, the length, the code
        LDA (W2),Y
        CMP #$20
        BNE im5
        INY
        LDA (W2),Y
        CMP #<cinl
        BNE im5
        INY
        LDA (W2),Y
        CMP #>cinl
        BNE im5
        INY
        LDA (W2),Y
        PHA
        CLC
        LDA W2
        ADC #4
        STA W2
        BCC im2a
        INC W2+1
im2a:   PLA
im3:    STA INL
        BEQ im5
        CMP BESTL
        BCC im5
        BEQ im5
        LDY #0
im4:    LDA (R0),Y
        CMP (W2),Y
        BNE im5
        INY
        CPY INL
        BNE im4
        LDA INL
        STA BESTL
        LDA W
        STA BESTH
        LDA W+1
        STA BESTH+1
im5:    JSR wlink
        JMP im1
im8:    LDA BESTL
        BEQ raw
        BIT SEEPR
        BPL im9
        JSR seesp
        LDA BESTH
        STA W
        LDA BESTH+1
        STA W+1
        JSR wname
im9:    LDA BESTL
        RTS
raw:    JSR seesp               ; a byte no word explains: $ and its value
        LDY #0
        LDA (R0),Y
        STA N0
        STY N1
        JSR phex
        LDA #1
        RTS
thelp:  .word pdo
        .byte 3,"DO",0
        .word pqdo
        .byte 8,"?DO",0
        .word ploop
        .byte 12,"LOOP",0
        .word pploop
        .byte 12,"+LOOP",0
        .word pdoes
        .byte 3,"DOES>",0
        .word pdotq
        .byte 0,".",34,0
        .word psq
        .byte 0,"S",34,0
        .word pabq
        .byte 0,"ABORT",34,0
        .byte 0,0

;@RT
; ---------------- step 3: the files (the FILE words, INCLUDE) ----------------
; An FCB each (FCBS, 16 bytes; docs/FILEAPI.md): 0-2 INCLUDE's levels, 3-6
; the FILE words' (a fileid is its FCB's address); FFLG: bit 7 open, bit 6
; its end read. Each is file 3 + its number on DEV, the command channel
; (15) open while any is (cl15q closes it after the last one).
; fcbad: R0 the FCB A; fdo: f_call Y with it; fsetb: its buffer A/X, the
; length N0/N1, the stop byte FSTP
fcbad:  ASL
        ASL
        ASL
        ASL
        CLC
        ADC #<FCBS
        STA R0
        LDA #>FCBS
        ADC #0
        STA R0+1
        RTS
fdo:    LDA R0
        LDX R0+1
        JMP f_call
fsetb:  LDY #FC_BUF
        STA (R0),Y
        INY
        TXA
        STA (R0),Y
        LDY #FC_LEN
        LDA N0
        STA (R0),Y
        INY
        LDA N1
        STA (R0),Y
        INY
        LDA FSTP
        STA (R0),Y
        RTS
; ropenx: FNAME opened for reading with FCB A: as editor.asm's ropen, then
; with ,U when the drive answers 64 (FILE TYPE MISMATCH); C clear: open
ropenx: STA FIX
        JSR open15
        LDA #0
        STA FSUF
rx1:    LDA FSUF
        JSR mkname
        JSR fopen
        BCC rx9
        LDA DSC
        CMP #64
        BNE rx8
        LDA FSUF
        BNE rx8
        LDA #6
        STA FSUF
        BNE rx1
rx8:    SEC
rx9:    RTS
; mkname: OPNBUF = FNAME and the suffix A (sfxt's), FONL its length
mkname: ASL
        ASL
        TAX
        LDY #0
snm1:    CPY FNLEN
        BEQ snm2
        LDA FNAME,Y
        STA OPNBUF,Y
        INY
        BNE snm1
snm2:    LDA #4
        STA CNT
snm3:    LDA sfxt,X
        BEQ snm4
        STA OPNBUF,Y
        INY
        INX
        DEC CNT
        BNE snm3
snm4:    STY FONL
        RTS
; R/O, R/O BIN, W/O, W/O BIN, R/W (append), R/W BIN, then ,U (a USR file)
sfxt:   .byte 0,0,0,0, ",P",0,0, ",S,W", ",P,W", ",S,A", ",P,A", ",U",0,0
; fopen: FCB FIX opened (R0 it): file FIX+3 on DEV, the name OPNBUF (FONL);
; the drive's answer read (15 open): C clear when it is 0
fopen:  LDA FIX
        JSR fcbad
        LDA FIX
        CLC
        ADC #3
        LDY #FC_LFN
        STA (R0),Y
        INY
        STA (R0),Y              ; (FC_SA)
        INY
        LDA DEV
        STA (R0),Y              ; (FC_DEV)
        LDY #FC_NLEN
        LDA FONL
        STA (R0),Y
        LDY #FC_NAME
        LDA #<OPNBUF
        STA (R0),Y
        INY
        LDA #>OPNBUF
        STA (R0),Y
        LDY #FC_SRC
        LDA #0
        STA (R0),Y
        LDY #FN_OPEN
        JSR fdo
        JSR dstat0
        LDA DSC
        BEQ fop9
        LDA FIX
        JSR fcbad
        LDY #FN_CLOSE
        JSR fdo
        SEC
        RTS
fop9:   CLC
        RTS
; cl15q: the command channel closed when no file is open (else only the
; speed back)
cl15q:  LDA INCF
        ORA FOPN
        BNE cq9
        JMP close15
cq9:    JMP io_fast
; fclall: the FILE words' files closed (reset)
fclall: LDX #3
fca1:   LDA FFLG,X
        BPL fca2
        TXA
        PHA
        JSR fcbad
        LDY #FN_CLOSE
        JSR fdo
        PLA
        TAX
        LDA #0
        STA FFLG,X
fca2:   INX
        CPX #NFCB
        BNE fca1
        LDA #0
        STA FOPN
        RTS
; dcmd: the command at OPNBUF (FONL bytes) to the drive through 15 (open
; while files are), its answer in DSC and STBUF
dcmd:   JSR open15
        LDX #15
        JSR CHKOUT
        LDY #0
dcm1:   CPY FONL
        BEQ dcm2
        LDA OPNBUF,Y
        STY DCY
        JSR CHROUT
        LDY DCY
        INY
        BNE dcm1
dcm2:   LDA #13
        JSR CHROUT
        JSR CLRCHN
        JMP dsread
; fnget: the name at W (A bytes, 16 at most) to FNAME, FNLEN
fnget:  CMP #17
        BCC fng1
        LDA #16
fng1:   STA FNLEN
        LDY #0
fng2:   CPY FNLEN
        BEQ fng9
        LDA (W),Y
        STA FNAME,Y
        INY
        BNE fng2
fng9:   RTS
; fidchk: the fileid on top one of FCBS 3-6, open: R0 it, FIX its number,
; C clear; else C set
fidchk: SEC
        LDA SLO,X
        SBC #<FCBS
        STA R2
        LDA SHI,X
        SBC #>FCBS
        BNE fidx
        LDA R2
        AND #15
        BNE fidx
        LDA R2
        LSR
        LSR
        LSR
        LSR
        CMP #3
        BCC fidx
        CMP #NFCB
        BCS fidx
        STA FIX
        TAY
        LDA FFLG,Y
        BPL fidx
        LDA SLO,X
        STA R0
        LDA SHI,X
        STA R0+1
        CLC
        RTS
fidx:    SEC
        RTS
; frout: READ-FILE's ( a u fid -- u2 ior ) or READ-LINE's ( -- u2 flag
; ior ) results: FU, FFL, FIOR
frout:  LDX DSP
        LDA FSTP
        BEQ fro1
        LDA FU
        STA SLO+2,X
        LDA FU+1
        STA SHI+2,X
        LDA FFL
        STA SLO+1,X
        STA SHI+1,X
        JMP fro2
fro1:   INX
        LDA FU
        STA SLO+1,X
        LDA FU+1
        STA SHI+1,X
fro2:   LDA FIOR
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
fwrite: JSR fsetb
        LDY #FN_WRITE
        JMP fdo
crb:    .byte 13
; dosw: the command at W3 (WLEN) sent (DOS"), X kept
dosw:   STX XSD
        LDY WLEN
        CPY #24
        BCC dw1
        LDY #23
dw1:    STY FONL
dw2:    DEY
        BMI dw3
        LDA (W3),Y
        STA OPNBUF,Y
        JMP dw2
dw3:    JSR dcmd
        JSR cl15q
        LDX XSD
        RTS
pdosq:  PLA                     ; DOS" TEXT" compiled
        STA R0
        PLA
        STA R0+1
        LDY #1
        LDA (R0),Y
        STA WLEN
        CLC
        LDA R0
        ADC #2
        STA W3
        LDA R0+1
        ADC #0
        STA W3+1
        JSR dosw
        JMP sret

; ---------------- step 3: the IRQ's part: the mouse, xdos64's sound ----------------
; fwon puts fw_irq in front of the IRQ (CINV; sys_back and rt_nmi put it
; back, qu_cinv): the mouse (rt.asm's ms_irq, MS_OLD here) when MOUSE was
; asked (FWM), then sfx_frame (FWS) 50 times a second: the KERNAL's IRQ
; is 60, so on PAL every sixth is left out (on NTSC the driver does that)
fwon:   LDA CINV+1
        CMP #>fw_irq
        BNE fwo1
        LDA CINV
        CMP #<fw_irq
        BEQ fwo9
fwo1:   PHP
        SEI
        LDA CINV
        STA FW_OLD
        LDA CINV+1
        STA FW_OLD+1
        LDA #<fw_irq
        STA CINV
        LDA #>fw_irq
        STA CINV+1
        LDA #<fw_snd
        STA MS_OLD
        LDA #>fw_snd
        STA MS_OLD+1
        LDA #0
        STA FWM
        STA FWS
        LDA #6
        STA FWC
        PLP
fwo9:   RTS
fw_irq: BIT FWM
        BPL fw_snd
        JMP ms_irq
fw_snd: BIT FWS
        BPL fw9
        LDA PALNTS
        BEQ fws1
        DEC FWC
        BNE fws1
        LDA #6
        STA FWC
        BNE fw9
fws1:   LDA XFN                 ; (the main program may be setting it)
        PHA
        LDA #UF_SFX_FRAME
        STA XFN
        JSR XSTUB
        PLA
        STA XFN
fw9:    JMP (FW_OLD)
; sfxq: xdos64's sound driver there (looked for once: sfx_init with its
; own table): C clear, the IRQ's part on; else C set
.ifdef C128
XSIG   = $CDFE        ; (no xdos64 on the C128: SFX quiet, these never run)
XSTUB  = $CE00
XFN    = $CC0E
sfxq:   SEC
        RTS
.else
sfxq:   LDA SNDF
        BMI sq8
        BNE sq7
        LDA XSIG
        CMP #'X'
        BNE sqno
        LDA XSIG+1
        CMP #'U'
        BNE sqno
        STX XSD
        LDX #0
        LDA #UF_SFX_INIT
        STA XFN
        JSR XSTUB
        LDX XSD
        BCS sqno
        LDA #1
        STA SNDF
sq7:    JSR fwon
        LDA #$80
        STA FWS
        CLC
        RTS
sqno:   LDA #$FF
        STA SNDF
sq8:    SEC
        RTS
.endif

;@IA
; ---------------- step 3: the source moves ----------------
; The dictionary grows up from kernend, the source (editor.asm's lines) sits
; above it from SRCV up to SRCTOP. grow: the source moved up against
; SRCTOP, room for the dictionary (C clear when it moved); gsrc: moved
; down to 1 KB above HERE (or half way) when it has less than 256 bytes
; left, room for lines (gsall: always: LOAD's buffer is below it). RUN's
; place in it (RUNP) moves too. N0-N7, W, W2, X and Y kept (cb calls grow).
grow:   JSR msave
        JSR srcend              ; Z2: its last byte (the 0)
        CLC                     ; how far: SRCTOP-1 - Z2
        LDA #<SRCTOP-1
        SBC Z2
        STA GD
        LDA #>SRCTOP-1
        SBC Z2+1
        STA GD+1
        BCC gr8
        ORA GD
        BEQ gr8
        INC GD                  ; (SBC with C clear took one off)
        BNE gr1
        INC GD+1
gr1:    JSR glen                ; from SRCV, Z2+1 - SRCV bytes, GD up
        CLC
        LDA SRCV
        STA W
        ADC GD
        STA W2
        STA SRCV
        LDA SRCV+1
        STA W+1
        ADC GD+1
        STA W2+1
        STA SRCV+1
        JSR moveb
        BIT SRUN
        BPL gr3
        CLC
        LDA RUNP
        ADC GD
        STA RUNP
        LDA RUNP+1
        ADC GD+1
        STA RUNP+1
gr3:    JSR mrest
        CLC
        RTS
gr8:    JSR mrest
        SEC
        RTS
; glen: N0/N1 the source's length (Z2 its 0) with the 0
glen:   SEC
        LDA Z2
        SBC SRCV
        STA N0
        LDA Z2+1
        SBC SRCV+1
        STA N1
        INC N0
        BNE glz1
        INC N1
glz1:    RTS
gsrc:   JSR msave
        JSR srcend
        SEC                     ; 256 bytes left: as it is
        LDA #<SRCTOP
        SBC Z2
        LDA #>SRCTOP
        SBC Z2+1
        BEQ gs1
        JMP mrest
gsall:  JSR msave
        JSR srcend
gs1:    SEC                     ; the room between: GD
        LDA SRCV
        SBC DP
        STA GD
        LDA SRCV+1
        SBC DP+1
        STA GD+1
        CMP #4                  ; 1 KB or more: to HERE + 1 KB; else to
        BCC gs2                 ;  half way
        LDA #0
        STA GD
        LDA #4
        STA GD+1
        BNE gs3
gs2:    LSR GD+1
        ROR GD
gs3:    CLC
        LDA DP
        ADC GD
        STA W2
        LDA DP+1
        ADC GD+1
        STA W2+1
        LDA W2
        CMP SRCV
        LDA W2+1
        SBC SRCV+1
        BCS gs9
        SEC
        LDA SRCV
        STA W
        SBC W2
        STA GD
        LDA SRCV+1
        STA W+1
        SBC W2+1
        STA GD+1
        JSR glen
        JSR moveb
        LDA W2
        STA SRCV
        LDA W2+1
        STA SRCV+1
        BIT SRUN
        BPL gs9
        SEC
        LDA RUNP
        SBC GD
        STA RUNP
        LDA RUNP+1
        SBC GD+1
        STA RUNP+1
gs9:    JMP mrest
; msave, mrest: N0-N7, W, W2, X, Y kept
msave:  STX GRX
        STY GRY
        LDY #7
msv1:   LDA N0,Y
        STA GRSV,Y
        DEY
        BPL msv1
        LDA W
        STA GRSV+8
        LDA W+1
        STA GRSV+9
        LDA W2
        STA GRSV+10
        LDA W2+1
        STA GRSV+11
        RTS
mrest:  LDY #7
mrs1:   LDA GRSV,Y
        STA N0,Y
        DEY
        BPL mrs1
        LDA GRSV+8
        STA W
        LDA GRSV+9
        STA W+1
        LDA GRSV+10
        STA W2
        LDA GRSV+11
        STA W2+1
        LDX GRX
        LDY GRY
        RTS
; src0: A (0) at the source's start (none); A and X kept
src0:   LDY SRCV+1
        STY R0+1
        LDY SRCV
        STY R0
        LDY #0
        STA (R0),Y
        RTS

; ---------------- step 3: RUN "NAME" ----------------
; The program runs through editor.asm's shrun (the launcher, KEEP; the
; source's sum); the dictionary's state and its sum kept in SHKEEP+6..15
; (in that sum too): HERE, LATEST, the source's start (+10 high, +15
; low), the dictionary's sum, RUN's mark (0: none). Back (shkept), the words are there again when the sum
; says nothing overwrote them, else ?WORDS LOST.
rnname: JSR getname
        LDA DP
        STA SHKEEP+6
        LDA DP+1
        STA SHKEEP+7
        LDA LATEST
        STA SHKEEP+8
        LDA LATEST+1
        STA SHKEEP+9
        LDA SRCV+1
        STA SHKEEP+10
        LDA SRCV
        STA SHKEEP+15
        LDA #0                  ; RUN's mark (0: none)
        STA SHKEEP+13
        STA SHKEEP+14
        LDA RMKF
        BEQ rnn1
        LDA RMDP
        STA SHKEEP+13
        LDA RMDP+1
        STA SHKEEP+14
rnn1:   JSR dsum
        LDA SHS1
        STA SHKEEP+11
        LDA SHS2
        STA SHKEEP+12
        LDA #<shrun
        LDX #>shrun
        JMP fcall
; dsum: the dictionary's sum (SHS1, SHS2): kernend up to SHKEEP+6's HERE
dsum:   LDA #0
        STA SHS1
        STA SHS2
        LDA #<kernend
        STA PTR
        LDA #>kernend
        STA PTR+1
        LDA SHKEEP+6
        STA ARG
        LDA SHKEEP+7
        STA ARG+1
        JMP shadd
shkept: LDA SHKEEP+10           ; the source's start, if it can be one
        CMP #>kernend
        BCC skx
        BEQ skx
        CMP #>SRCTOP
        BCS skx
        STA SRCV+1
        LDA SHKEEP+15
        STA SRCV
skx:    JSR shback              ; (?SOURCE LOST when its sum differs)
        LDA SHKEEP+7            ; HERE: below the source
        CMP #>kernend
        BCC sklost
        CMP SRCV+1
        BCS sklost
        JSR dsum
        LDA SHS1
        CMP SHKEEP+11
        BNE sklost
        LDA SHS2
        CMP SHKEEP+12
        BNE sklost
        LDA SHKEEP+6
        STA DP
        LDA SHKEEP+7
        STA DP+1
        LDA SHKEEP+8
        STA LATEST
        LDA SHKEEP+9
        STA LATEST+1
        LDA SHKEEP+13           ; RUN's mark: the newest word below it
        STA RMDP
        LDA SHKEEP+14
        STA RMDP+1
        ORA RMDP
        BEQ sk9
        LDA #1
        STA RMKF
        LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
sk1:    LDA W
        CMP RMDP
        LDA W+1
        SBC RMDP+1
        BCC sk2
        JSR wlink
        BNE sk1
sk2:    LDA W
        STA RMLAT
        LDA W+1
        STA RMLAT+1
sk9:    JMP shend
sklost: JSR rt_prs
        .byte "?WORDS LOST",13,0
        JMP shend

;@IA
; ---------------- step 4: SAVE-SYSTEM, TURNKEY, MAKE ----------------
; mkfnm: the file's name, FNAME (FNLEN): the next word (in quotes or not),
; else the file worked on's without .FTH; none: ?NAME MISSING
mkfnm:  JSR getname
        BNE mn9
        LDX CURLEN
        BEQ mn8
qmn1:    LDA CURNM-1,X
        STA FNAME-1,X
        DEX
        BNE qmn1
        LDX CURLEN
        CPX #5
        BCC mn7
        LDA FNAME-4,X
        CMP #'.'
        BNE mn7
        LDA FNAME-3,X
        CMP #'F'
        BNE mn7
        DEX
        DEX
        DEX
        DEX
mn7:    STX FNLEN
mn9:    RTS
mn8:    JMP mh1n
; mkword: MKXT the next word's code, else the newest word's (a word of
; the user's); one that needs the interpreter: ?NEEDS THE INTERPRETER
mkword: JSR parse
        BEQ mw2
        JSR find
        BCS mw3
        JMP e_undef
mw2:    JSR lxt
        LDA W
        CMP #<kernend
        LDA W+1
        SBC #>kernend
        BCS mw3
        JMP mh1n
mw3:    LDA W2
        STA MKXT
        STA Z2
        LDA W2+1
        STA MKXT+1
        STA Z2+1
        JSR mkia
        BCC mw9
        LDA #0
        STA W+1
        JSR mkneed
        JMP abort
mw9:    RTS
; mkia: C set when Z2 is in the rest (after rtend: the interpreter's)
mkia:   LDA Z2
        CMP #<rtend
        LDA Z2+1
        SBC #>rtend
        BCC mi9
        LDA Z2
        CMP #<iaend
        LDA Z2+1
        SBC #>iaend
        BCS mi8
        SEC
        RTS
mi8:    CLC
mi9:    RTS
; mkneed: "?NEEDS THE INTERPRETER: NAME" (Z2), " IN WORD" (header W)
mkneed: LDA W
        PHA
        LDA W+1
        PHA
        JSR errbeg
        JSR rt_prs
        .byte "NEEDS THE INTERPRETER: ",0
        JSR xtfind
        BCC mnd0
        JSR wname
        JMP mnd1
mnd0:   LDA #'$'                ; (no word's: its address)
        JSR CHROUT
        LDA Z2
        STA N0
        LDA Z2+1
        STA N1
        LDA BASEV
        PHA
        LDA #16
        STA BASEV
        JSR pnum
        PLA
        STA BASEV
mnd1:   PLA
        STA W+1
        PLA
        STA W
        LDA W+1
        BEQ mnd2
        JSR rt_prs
        .byte " IN ",0
        JSR wname
mnd2:   LDA #13
        JSR CHROUT
        INC MKBAD
        RTS
; mkarr: the user's words (their headers, kernend up) in a table at HERE,
; the newest first, 3 bytes each: the header's address, the flags ($80
; kept, $40 looked through, $20 called: reached at its code)
mkarr:  LDA DP
        STA R2
        LDA DP+1
        STA R2+1
        LDA #0
        STA MKN
        STA MKN+1
        STA MKBAD
        LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
ma1:    LDA W
        CMP #<kernend
        LDA W+1
        SBC #>kernend
        BCC ma9
        CLC                     ; the room (the source above HERE)
        LDA R2
        ADC #4
        TAY
        LDA R2+1
        ADC #0
        CMP SRCV+1
        BCC ma2
        BNE ma8
        CPY SRCV
        BCC ma2
ma8:    JMP cb8
ma2:    LDY #0
        LDA W
        STA (R2),Y
        INY
        LDA W+1
        STA (R2),Y
        INY
        LDA #0
        STA (R2),Y
        JSR r2nx
        INC MKN
        BNE ma3
        INC MKN+1
ma3:    JSR wlink
        JMP ma1
ma9:    RTS
r2nx:   CLC
        LDA R2
        ADC #3
        STA R2
        BCC r2n9
        INC R2+1
r2n9:   RTS
; mkfind: C set when the address N0/N1 is in a word of the table: W3 its
; entry, N6/N7 its header
mkfind: LDA N0
        CMP DP
        LDA N1
        SBC DP+1
        BCS qmf8
        LDA DP
        STA W3
        LDA DP+1
        STA W3+1
        LDA MKN
        STA N4
        LDA MKN+1
        STA N5
qmf1:    LDA N4
        ORA N5
        BEQ qmf8
        LDY #0
        LDA (W3),Y
        STA N6
        INY
        LDA (W3),Y
        STA N7
        LDA N0
        CMP N6
        LDA N1
        SBC N7
        BCS qmf9
        CLC
        LDA W3
        ADC #3
        STA W3
        BCC qmf2
        INC W3+1
qmf2:    LDA N4
        BNE qmf3
        DEC N5
qmf3:    DEC N4
        JMP qmf1
qmf8:    CLC
        RTS
qmf9:    SEC
        RTS
; mkmark: the word the address N0/N1 is in, kept (MKCH counts the new
; ones); called when N0/N1 is its code
mkmark: JSR mkfind
        BCC qmk9
        LDY #2
        LDA (W3),Y
        BMI qmk1
        ORA #$80
        STA (W3),Y
        INC MKCH
qmk1:    LDA (N6),Y
        PHA
        AND #$1F
        STA N4
        PLA
        AND #$20
        CMP #$20                ; (inline: its length byte)
        LDA N4
        ADC #3
        ADC N6
        STA N4
        LDA N7
        ADC #0
        CMP N1
        BNE qmk9
        LDA N4
        CMP N0
        BNE qmk9
        LDA (W3),Y
        ORA #$20
        STA (W3),Y
qmk9:    RTS
; mkent: the entry R2: W its header, W2 its code
mkent:  LDY #0
        LDA (R2),Y
        STA W
        INY
        LDA (R2),Y
        STA W+1
        JMP hxt
; mkbeg, mknxt: the table's entries from the newest (R2), MKE the end of
; each word (the header after it, HERE for the newest), MKC the ones left;
; Z set at the end
mkbeg:  LDA DP
        STA R2
        STA MKE
        LDA DP+1
        STA R2+1
        STA MKE+1
        LDA MKN
        STA MKC
        LDA MKN+1
        STA MKC+1
        ORA MKC
        RTS
mknxt:  LDY #0
        LDA (R2),Y
        STA MKE
        INY
        LDA (R2),Y
        STA MKE+1
        JSR r2nx
        LDA MKC
        BNE mx1
        DEC MKC+1
mx1:    DEC MKC
        LDA MKC
        ORA MKC+1
        RTS
; mkph1: every word kept looked through: a colon word read as code (each
; instruction's address, each literal's value), the others' bytes (CREATE's
; body, a VALUE) each pair an address; those in the user's words keep
; their words; again until no more are kept (a number taken for an address
; only keeps a word more: nothing is moved)
mkph1:  LDA #0
        STA MKCH
        JSR mkbeg
        BNE kp1a
        RTS
kp1a:    LDY #2
        LDA (R2),Y
        AND #$C0
        CMP #$80
        BNE kp1n
        LDA (R2),Y
        ORA #$40
        STA (R2),Y
        JSR mkent
        JSR mkkind
        BCS kp1k
        LDA W2
        STA W
        LDA W2+1
        STA W+1
kp1b:    CLC
        LDA W
        ADC #1
        TAY
        LDA W+1
        ADC #0
        CMP MKE+1
        BCC kp1c
        BNE kp1n
        CPY MKE
        BCS kp1n
kp1c:    LDY #0
        LDA (W),Y
        STA N0
        INY
        LDA (W),Y
        STA N1
        JSR mkmark
        INC W
        BNE kp1b
        INC W+1
        JMP kp1b
kp1k:    JSR mkend0
        BCS kp1n
        JSR islit
        BCC kp1l
        JSR mkmark
        LDA #9
        STA MKLN
        BNE kp1m
kp1l:    JSR mkop
        LDA MKLN
        CMP #3
        BCC kp1m
        LDA Z2
        STA N0
        LDA Z2+1
        STA N1
        JSR mkmark
kp1m:    JSR mkadv
        JMP kp1k
kp1n:   JSR mknxt
        BEQ kp1z
        JMP kp1a
kp1z:   LDA MKCH
        BEQ kp1y
        JMP mkph1
kp1y:   RTS
; mkph2: each colon word kept read again: a JSR or JMP to the
; interpreter's part is refused; a word reached only inside (DOES>'s
; code) from its DOES> on
mkph2:  JSR mkbeg
        BNE kp2a
        RTS
kp2a:    LDY #2
        LDA (R2),Y
        BPL kp2n
        AND #$20
        STA MKAR
        JSR mkent
        JSR mkkind
        BCC kp2n
kp2b:    JSR mkend0
        BCS kp2n
        JSR islit
        BCC kp2c
        LDA #9
        STA MKLN
        BNE kp2s
kp2c:    JSR mkop
        LDA MKOP
        CMP #$20
        BEQ kp2d
        CMP #$4C
        BNE kp2s
kp2d:    LDA MKAR
        BEQ kp2e
        JSR mkia
        BCC kp2e
        JSR mkneed
        JSR mkent
kp2e:    JSR mkhl
        BCC kp2s
        TXA
        BNE kp2s
        LDA #1                  ; pdoes: from here on
        STA MKAR
kp2s:    JSR mkadv
        JMP kp2b
kp2n:    JSR mknxt
        BNE kp2a
        RTS
; mkkind: C set when the word (W, W2) is code to read (not inline: not a
; VARIABLE, CONSTANT, VALUE; not CREATE's: its literal the body at 12); R0
; its code
mkkind: LDA W2
        STA R0
        LDA W2+1
        STA R0+1
        LDY #2
        LDA (W),Y
        AND #$20
        BNE kk8
        JSR islit
        BCC kk9
        CLC
        LDA W2
        ADC #12
        STA N2
        LDA W2+1
        ADC #0
        CMP N1
        BNE kk9
        LDA N2
        CMP N0
        BNE kk9
kk8:    CLC
        RTS
kk9:    SEC
        RTS
; mkend0: C set when R0 is at the word's end (MKE)
mkend0: LDA R0
        CMP MKE
        LDA R0+1
        SBC MKE+1
        RTS
; mkop: the instruction at R0: MKOP, its length MKLN (a string after a
; JSR to ." S" ABORT" DOS"'s helper: with it), Z2 a 3-byte one's operand
mkop:   LDY #0
        LDA (R0),Y
        STA MKOP
        JSR oplen
        STA MKLN
        CMP #3
        BNE ko9
        LDY #1
        LDA (R0),Y
        STA Z2
        INY
        LDA (R0),Y
        STA Z2+1
        LDA MKOP
        CMP #$20
        BNE ko9
        JSR mkhl
        BCC ko9
        TXA
        BEQ ko9
        LDY #3
        LDA (R0),Y
        CLC
        ADC #4
        STA MKLN
ko9:    RTS
mkadv:  CLC
        LDA R0
        ADC MKLN
        STA R0
        BCC ka9
        INC R0+1
ka9:    RTS
; mkhl: C set when Z2 is a helper of mkhlp: X 0 DOES>'s, 2-8 a string's
mkhl:   LDX #8
kh1:    LDA Z2
        CMP mkhlp,X
        BNE kh2
        LDA Z2+1
        CMP mkhlp+1,X
        BEQ kh9
kh2:    DEX
        DEX
        BPL kh1
        CLC
kh9:    RTS
mkhlp:  .word pdoes,pdotq,psq,pabq,pdosq
; mkpcs: (A 0) the table: each word kept, the oldest first, its code's
; address and length; (A $80) their bytes
mkpcs:  STA MKAR
        LDA MKN
        ORA MKN+1
        BNE mp0
        RTS
mp0:
        LDA MKN                 ; R2: the oldest's entry, HERE + 3n - 3
        STA N0
        LDA MKN+1
        STA N1
        ASL N0
        ROL N1
        CLC
        LDA N0
        ADC MKN
        STA N0
        LDA N1
        ADC MKN+1
        STA N1
        SEC
        LDA N0
        SBC #3
        STA N0
        LDA N1
        SBC #0
        STA N1
        CLC
        LDA DP
        ADC N0
        STA R2
        LDA DP+1
        ADC N1
        STA R2+1
mp1:    LDY #2
        LDA (R2),Y
        BPL mp5
        JSR mkent
        LDA R2                  ; its end: the newer one's header, or HERE
        CMP DP
        BNE mp2
        LDA R2+1
        CMP DP+1
        BNE mp2
        LDA DP
        STA N2
        LDA DP+1
        STA N3
        JMP mp3
mp2:    SEC
        LDA R2
        SBC #3
        STA W3
        LDA R2+1
        SBC #0
        STA W3+1
        LDY #0
        LDA (W3),Y
        STA N2
        INY
        LDA (W3),Y
        STA N3
mp3:    SEC
        LDA N2
        SBC W2
        STA N0
        LDA N3
        SBC W2+1
        STA N1
        LDA R2
        PHA
        LDA R2+1
        PHA
        BIT MKAR
        BMI mp4
        LDA W2
        STA MKTE
        LDA W2+1
        STA MKTE+1
        LDA N0
        STA MKTE+2
        LDA N1
        STA MKTE+3
        LDA #4
        STA N0
        LDA #0
        STA N1
        LDA #<MKTE
        LDY #>MKTE
        JSR mkw
        JMP mp4a
mp4:    LDA W2
        LDY W2+1
        JSR mkw
mp4a:   PLA
        STA R2+1
        PLA
        STA R2
mp5:    LDA R2
        CMP DP
        BNE mp6
        LDA R2+1
        CMP DP+1
        BEQ mp9
mp6:    SEC
        LDA R2
        SBC #3
        STA R2
        BCS mp6a
        DEC R2+1
mp6a:   JMP mp1
mp9:    RTS
; mkfile: FNAME made (W/O BIN: a PRG, the old one scratched first): its
; load address, the head MKHD, a JMP to A/Y, the memory from entry+3 up to
; MKTO; mkw: N0/N1 bytes from A/Y written (MKTOT counts them)
mkfile: STA mkjmp+1
        STY mkjmp+2
        LDA #0
        STA MKTOT
        STA MKTOT+1
        JSR rt_prs
        .byte "SAVING ",34,0
        LDX #0
mkf1:   CPX FNLEN
        BEQ mkf2
        LDA FNAME,X
        JSR CHROUT
        INX
        BNE mkf1
mkf2:   JSR rt_prs
        .byte 34," ON",0
        LDA DEV
        LDX #0
        JSR rt_pri
        LDA #13
        JSR CHROUT
        LDX DSP
        DEX
        LDA #<FNAME
        STA SLO,X
        LDA #>FNAME
        STA SHI,X
        DEX
        LDA FNLEN
        STA SLO,X
        LDA #0
        STA SHI,X
        DEX
        LDA #5                  ; W/O BIN
        STA SLO,X
        LDA #0
        STA SHI,X
        JSR w_creatf
        LDA SLO,X
        BEQ mkf3
        JMP mkerr
mkf3:   INX
        JSR fidchk
        LDA FIX
        STA MKFIX
        LDA SLO,X
        STA MKFID
        LDA SHI,X
        STA MKFID+1
        INX
        STX DSP
        LDA #2
        STA N0
        LDA #0
        STA N1
        LDA #<prgld
        LDY #>prgld
        JSR mkw
        LDA #HDRLEN
        STA N0
        LDA MKHD
        LDY MKHD+1
        JSR mkw
        LDA #3
        STA N0
        LDA #<mkjmp
        LDY #>mkjmp
        JSR mkw
        SEC
        LDA MKTO
        SBC #<entry+3
        STA N0
        LDA MKTO+1
        SBC #>entry+3
        STA N1
        LDA #<entry+3
        LDY #>entry+3
mkw:    PHA
        CLC
        LDA MKTOT
        ADC N0
        STA MKTOT
        LDA MKTOT+1
        ADC N1
        STA MKTOT+1
        BIT MKCNT               ; (counting only)
        BPL mkw1
        PLA
        LDX DSP
        LDA #0
        STA N1
        RTS
mkw1:   LDA MKFID
        STA R0
        LDA MKFID+1
        STA R0+1
        LDA MKFIX
        STA FIX
        TYA
        TAX
        PLA
        JSR fwrite
        LDX DSP
        BCS mkerr
        LDA #0
        STA N1
        RTS
mkerr:  JSR errbeg
        JSR rt_prs
        .byte "NOT SAVED ",0
        LDY #0
mke2:   LDA STBUF,Y
        BEQ mke3
        JSR CHROUT
        INY
        CPY #40
        BNE mke2
mke3:   JMP abort
mkclose: LDX DSP
        DEX
        LDA MKFID
        STA SLO,X
        LDA MKFID+1
        STA SHI,X
        JSR w_closef
        LDA SLO,X
        INX
        STX DSP
        CMP #0
        BNE mkerr
        RTS
; ---------------- step 5: MAKE shakes the runtime too
; fthbuild.py cuts the runtime after mkgo's part (fixend to rtend) into
; MKNG groups: mkgsz their sizes, mkgfl their flags (bit 7 it falls into
; the next, bit 6 a header: never kept, bits 0-5 how many of mkgdp's group
; numbers it needs), mkpix the group at each page's start, mkrts those
; mkgo's part needs. MAKE: each group's start at MKGS (above the words'
; table at HERE), a mark each at MKMK (1 kept, 2 its needs marked too);
; every byte pair of a word kept (its strings' text left out) that falls
; in the runtime keeps its group; then the groups they need, again until none is added.
mkall:  STA MKAR2               ; A 0: the table's entries, $80: the bytes
        JSR mkruns
        LDA MKAR2
        JMP mkpcs
mkrtg:  LDA MKN                 ; MKGS: HERE + 3 a word
        STA N0
        LDA MKN+1
        STA N1
        ASL N0
        ROL N1
        CLC
        LDA N0
        ADC MKN
        STA N0
        LDA N1
        ADC MKN+1
        STA N1
        CLC
        LDA DP
        ADC N0
        STA MKGS
        STA W
        LDA DP+1
        ADC N1
        STA MKGS+1
        STA W+1
        CLC
        LDA W
        ADC #<MKNG2
        STA MKMK
        LDA W+1
        ADC #>MKNG2
        STA MKMK+1
        LDA #0
        STA MKDC
zrgr:   CLC                     ; the room: below the source (moved up once)
        LDA MKMK
        ADC #<MKNG
        TAY
        LDA MKMK+1
        ADC #>MKNG
        CMP SRCV+1
        BCC zrg1
        BNE zrg0
        CPY SRCV
        BCC zrg1
zrg0:   LDA MKDC
        BNE zrg0a
        INC MKDC
        JSR grow
        JMP zrgr
zrg0a:
.ifdef C128
        JMP cb8
.else
varmk   = varend+MKNG2
        LDA #<varend            ; no room there: behind our variables, in EDITOR
        STA MKGS                ;  ($C000-$CBFF; the letter E)
        STA W
        LDA #>varend
        STA MKGS+1
        STA W+1
        LDA #<varmk
        STA MKMK
        LDA #>varmk
        STA MKMK+1
.endif
zrg1:    LDA #<fixend            ; the starts (and rtend after the last)
        STA N0
        LDA #>fixend
        STA N1
        LDA #<mkgsz
        STA W2
        LDA #>mkgsz
        STA W2+1
        LDA #<MKNG
        STA N2
        LDA #>MKNG
        STA N3
zrg2:    LDY #0
        LDA N0
        STA (W),Y
        INY
        LDA N1
        STA (W),Y
        LDA W
        CLC
        ADC #2
        STA W
        BCC zrg3
        INC W+1
zrg3:    LDA N2
        ORA N3
        BEQ zrg5
        LDY #0
        CLC
        LDA N0
        ADC (W2),Y
        STA N0
        BCC zrg4
        INC N1
zrg4:    INC W2
        BNE zrg4a
        INC W2+1
zrg4a:   LDA N2
        BNE zrg4b
        DEC N3
zrg4b:   DEC N2
        JMP zrg2
zrg5:    LDA #<MKNG              ; no marks (W is MKMK now)
        STA N2
        LDA #>MKNG
        STA N3
        LDY #0
zrg6:    LDA N2
        ORA N3
        BEQ zrg7
        TYA
        STA (W),Y
        INC W
        BNE zrg6a
        INC W+1
zrg6a:   LDA N2
        BNE zrg6b
        DEC N3
zrg6b:   DEC N2
        JMP zrg6
zrg7:    LDX #0                  ; mkgo's part's needs
zrg8:    LDA mkrts,X
        STA MKG
        LDA mkrts+1,X
        STA MKG+1
        AND MKG
        CMP #$FF
        BEQ zrg9
        STX N2
        JSR mkgm
        LDX N2
        INX
        INX
        BNE zrg8
zrg9:    JSR mkbeg               ; the words kept: their byte pairs
        BEQ zrgc
zrga:    LDY #2
        LDA (R2),Y
        BPL zrgb
        JSR mkent
        LDA W2
        STA R0
        LDA W2+1
        STA R0+1
zrga1:   CLC
        LDA R0
        ADC #1
        TAY
        LDA R0+1
        ADC #0
        CMP MKE+1
        BCC zrga2
        BNE zrgb
        CPY MKE
        BCS zrgb
zrga2:   LDY #0
        LDA (R0),Y
        STA N0
        INY
        LDA (R0),Y
        STA N1
        JSR mkgof
        BCC zrga3
        JSR mkgm
        JSR mkstr
        BCS zrga1
zrga3:   INC R0
        BNE zrga1
        INC R0+1
        JMP zrga1
zrgb:    JSR mknxt
        BNE zrga
zrgc:    LDA #0                  ; what the groups kept need, until no more
        STA MKCH
        STA MKG2
        STA MKG2+1
        LDA #<mkgfl
        STA W
        LDA #>mkgfl
        STA W+1
        LDA #<mkgdp
        STA W2
        LDA #>mkgdp
        STA W2+1
        LDA MKMK
        STA R0
        LDA MKMK+1
        STA R0+1
zrgd:    LDA MKG2
        CMP #<MKNG
        BNE zrge
        LDA MKG2+1
        CMP #>MKNG
        BEQ zrgk
zrge:    LDY #0
        LDA (W),Y
        AND #$3F
        STA MKDC
        LDA (R0),Y
        CMP #1
        BNE zrgj
        LDA #2
        STA (R0),Y
        LDA (W),Y
        BPL zrgf
        CLC                     ; it falls into the next
        LDA MKG2
        ADC #1
        STA MKG
        LDA MKG2+1
        ADC #0
        STA MKG+1
        JSR mkgm
zrgf:    LDA #0
        STA MKDY
zrgg:    LDA MKDY
        CMP MKDC
        BEQ zrgj
        ASL
        TAY
        LDA (W2),Y
        STA MKG
        INY
        LDA (W2),Y
        STA MKG+1
        JSR mkgm
        INC MKDY
        JMP zrgg
zrgj:    LDA MKDC                ; the next group
        ASL
        CLC
        ADC W2
        STA W2
        BCC zrgj1
        INC W2+1
zrgj1:   INC W
        BNE zrgj2
        INC W+1
zrgj2:   INC R0
        BNE zrgj3
        INC R0+1
zrgj3:   INC MKG2
        BNE zrgd
        INC MKG2+1
        JMP zrgd
zrgk:    LDA MKCH
        BEQ zrgz
        JMP zrgc
zrgz:    RTS
; mkstr: R0 at the address of a JSR pdotq, psq or pabq: past its text (two
; letters can read as an address), C set; else C clear
mkstr:  LDY #0
        LDA (R0),Y
        LDX #2
zrgs1:  CMP zrgsl,X
        BEQ zrgs2
        DEX
        BPL zrgs1
        BMI zrgs5
zrgs2:  INY
        LDA (R0),Y
        CMP zrgsh,X
        BNE zrgs5
        LDA R0                  ; (a JSR before it?)
        STA W3
        LDX R0+1
        DEX
        STX W3+1
        LDY #$FF
        LDA (W3),Y
        CMP #$20
        BNE zrgs5
        LDY #2
        LDA (R0),Y              ; its length: on by 3 and that
        CLC
        ADC #3
        BCC zrgs3
        INC R0+1
        CLC
zrgs3:  ADC R0
        STA R0
        BCC zrgs4
        INC R0+1
zrgs4:  SEC
        RTS
zrgs5:  CLC
        RTS
zrgsl:  .byte <pdotq,<psq,<pabq
zrgsh:  .byte >pdotq,>psq,>pabq
; mkgof: C set when N0/N1 is in the runtime after mkgo's part: MKG its group
mkgof:  LDA N0
        CMP #<fixend
        LDA N1
        SBC #>fixend
        BCC zgf8
        LDA N0
        CMP #<rtend
        LDA N1
        SBC #>rtend
        BCS zgf8
        SEC
        LDA N1
        SBC #>fixend
        ASL
        TAY
        LDA mkpix,Y
        STA MKG
        LDA mkpix+1,Y
        STA MKG+1
        STA W3+1                ; W3: MKGS + 2 MKG (Y 2: the next one's start)
        LDA MKG
        ASL
        ROL W3+1
        CLC
        ADC MKGS
        STA W3
        LDA W3+1
        ADC MKGS+1
        STA W3+1
zgf1:    LDY #2
        LDA N0
        CMP (W3),Y
        INY
        LDA N1
        SBC (W3),Y
        BCC zgf9
        INC MKG
        BNE zgf2
        INC MKG+1
zgf2:    CLC
        LDA W3
        ADC #2
        STA W3
        BCC zgf1
        INC W3+1
        JMP zgf1
zgf9:   SEC
        RTS
zgf8:   CLC
        RTS
; mkgm: the group MKG kept (MKCH set when new), unless a header
mkgm:   CLC
        LDA #<mkgfl
        ADC MKG
        STA W3
        LDA #>mkgfl
        ADC MKG+1
        STA W3+1
        LDY #0
        LDA (W3),Y
        AND #$40
        BNE zgm9
        CLC
        LDA MKMK
        ADC MKG
        STA W3
        LDA MKMK+1
        ADC MKG+1
        STA W3+1
        LDA (W3),Y
        BNE zgm9
        LDA #1
        STA (W3),Y
        STA MKCH
zgm9:    RTS
; mkruns: (MKAR2 0) a table entry for each run of groups kept, ($80)
; their bytes
mkruns: LDA #0
        STA MKG2
        STA MKG2+1
        STA MKRN                ; (bit 7: in a run, from MKRS)
        LDA MKGS
        STA R0
        LDA MKGS+1
        STA R0+1
        LDA MKMK
        STA W
        LDA MKMK+1
        STA W+1
zmr1:    LDA MKG2
        CMP #<MKNG
        BNE zmr2
        LDA MKG2+1
        CMP #>MKNG
        BEQ zmr5
zmr2:    LDY #0
        LDA (W),Y
        BEQ zmr3
        BIT MKRN                ; kept: a run starts, or goes on
        BMI zmr4
        LDA (R0),Y
        STA MKRS
        INY
        LDA (R0),Y
        STA MKRS+1
        LDA #$80
        STA MKRN
        BNE zmr4
zmr3:    BIT MKRN                ; not: a run ends here
        BPL zmr4
        JSR mrout
zmr4:    INC W
        BNE zmr4a
        INC W+1
zmr4a:   CLC
        LDA R0
        ADC #2
        STA R0
        BCC zmr4b
        INC R0+1
zmr4b:   INC MKG2
        BNE zmr1
        INC MKG2+1
        JMP zmr1
zmr5:    BIT MKRN
        BPL zmr9
        LDY #0
; mrout: the run from MKRS to the start at R0
mrout:  LDY #0
        LDA #0
        STA MKRN
        SEC
        LDA (R0),Y
        SBC MKRS
        STA N0
        INY
        LDA (R0),Y
        SBC MKRS+1
        STA N1
        LDA R0
        PHA
        LDA R0+1
        PHA
        LDA W
        PHA
        LDA W+1
        PHA
        BIT MKAR2
        BMI zmro1
        LDA MKRS
        STA MKTE
        LDA MKRS+1
        STA MKTE+1
        LDA N0
        STA MKTE+2
        LDA N1
        STA MKTE+3
        LDA #4
        STA N0
        LDA #0
        STA N1
        LDA #<MKTE
        LDY #>MKTE
        JSR mkw
        JMP zmro2
zmro1:   LDA MKRS
        LDY MKRS+1
        JSR mkw
zmro2:   PLA
        STA W+1
        PLA
        STA W
        PLA
        STA R0+1
        PLA
        STA R0
zmr9:    RTS
; oplen: the length of the 6502 instruction A (1, 2 or 3; N4 used)
oplen:  STA N4
        CMP #$20
        BEQ ol3
        AND #$9F
        BEQ ol1
        LDA N4
        AND #$1F
        CMP #$19
        BEQ ol3
        AND #$0F
        CMP #$0C
        BCS ol3
        CMP #$08
        BEQ ol1
        CMP #$0A
        BEQ ol1
        CMP #$02
        BNE ol2
        LDA N4
        CMP #$A2
        BEQ ol2
ol1:    LDA #1
        RTS
ol2:    LDA #2
        RTS
ol3:    LDA #3
        RTS
prgld:  .word PRGSTART
mkjmp:  .byte $4C,0,0

;@RT
; ---------------- step 3: the words' helpers ----------------
pusha:  DEX                     ; A as a cell
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
; jwait: N0/N1 jiffies (RUN/STOP: ?BREAK)
jwait:  LDA N0
        ORA N1
        BEQ jx9
        LDA TIME+2
jx1:    CMP TIME+2
        BEQ jx1
        BIT STKEY
        BMI jx2
        JMP ubrk
jx2:    LDA N0
        BNE jx3
        DEC N1
jx3:    DEC N0
        JMP jwait
jx9:    RTS
; ntgo: N0/N1 Hz on SOUND's voice (the register: Hz * 17), its gate on;
; ntoff: its gate off (the release)
ntgo:   LDA N0
        STA N2
        LDA N1
        STA N3
        LDY #4
nt1:    ASL N2
        ROL N3
        DEY
        BNE nt1
        LDY SVOF
        CLC
        LDA N2
        ADC N0
        STA SID,Y
        LDA N3
        ADC N1
        STA SID+1,Y
        LDA SVOL
        STA SID+24
        LDA #0
        STA SID+5,Y
        LDA #$F4
        STA SID+6,Y
        LDA SWAV
        ORA #1
        STA SID+4,Y
        RTS
ntoff:  LDY SVOF
        LDA SWAV
        STA SID+4,Y
        RTS
; tbnow: A = $FF when the CPU is faster than 1 MHz (the loops a raster
; line takes, turbo.inc's way), else 0 (also when the line never changes)
tbnow:  PHP
        SEI
        LDA VIC_RASTER
        LDX #0
        LDY #0
tn1:    CMP VIC_RASTER
        BNE tn2
        DEX
        BNE tn1
        DEY
        BNE tn1
        BEQ tn8
tn2:    LDA VIC_RASTER
        LDX #0
tn3:    INX
        BEQ tn7
        CMP VIC_RASTER
        BEQ tn3
        CPX #16
        BCS tn7
tn8:    PLP
        LDA #0
        RTS
tn7:    PLP
        LDA #$FF
        RTS
; p2s: a PETSCII character as a screen code (TEXT); a control code: a space
p2s:    CMP #$20
        BCC p2x
        CMP #$40
        BCC p2r
        CMP #$60
        BCC p2a
        CMP #$80
        BCC p2b
        CMP #$A0
        BCC p2x
        CMP #$C0
        BCC p2a
        CMP #$FF
        BEQ p2p
        SBC #$80
        RTS
p2a:    SEC
        SBC #$40
        RTS
p2b:    SEC
        SBC #$20
p2r:    RTS
p2x:    LDA #32
        RTS
p2p:    LDA #$5E
        RTS
;@IA
; ppost: (POSTPONE's) the word of header ( hdr -- ) compiled
ppost:  LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        INX
        JSR hxt
        LDY #2
        LDA (W),Y
        STA HFL
        AND #$1F
        CLC
        ADC #3
        TAY
        LDA (W),Y               ; (an inline word's length)
        STA INL
        JMP compw

; ===================================================================
; the words (the newest last: WORDS shows them from the end)
; ===================================================================
;@ DUP L
w_dup:  DEX
        LDA SLO+1,X
        STA SLO,X
        LDA SHI+1,X
        STA SHI,X
        RTS
;@ DROP L
w_drop: INX
        RTS
;@ SWAP L
w_swap: LDA SLO,X
        LDY SLO+1,X
        STA SLO+1,X
        STY SLO,X
        LDA SHI,X
        LDY SHI+1,X
        STA SHI+1,X
        STY SHI,X
        RTS
;@ OVER L
w_over: DEX
        LDA SLO+2,X
        STA SLO,X
        LDA SHI+2,X
        STA SHI,X
        RTS
;@ NIP L
w_nip:  LDA SLO,X
        STA SLO+1,X
        LDA SHI,X
        STA SHI+1,X
        INX
        RTS
;@ ROT
w_rot:  LDY SLO+2,X
        LDA SLO+1,X
        STA SLO+2,X
        LDA SLO,X
        STA SLO+1,X
        STY SLO,X
        LDY SHI+2,X
        LDA SHI+1,X
        STA SHI+2,X
        LDA SHI,X
        STA SHI+1,X
        STY SHI,X
        RTS
;@ -ROT
w_mrot: LDY SLO,X
        LDA SLO+1,X
        STA SLO,X
        LDA SLO+2,X
        STA SLO+1,X
        STY SLO+2,X
        LDY SHI,X
        LDA SHI+1,X
        STA SHI,X
        LDA SHI+2,X
        STA SHI+1,X
        STY SHI+2,X
        RTS
;@ TUCK
w_tuck: JSR w_swap
        JMP w_over
;@ ?DUP
w_qdup: LDA SLO,X
        ORA SHI,X
        BEQ qd9
        JMP w_dup
qd9:    RTS
;@ 2DUP
w_2dup: JSR w_over
        JMP w_over
;@ 2DROP L
w_2drop: INX
        INX
        RTS
;@ 2SWAP
w_2swap: LDA SLO,X
        LDY SLO+2,X
        STA SLO+2,X
        STY SLO,X
        LDA SHI,X
        LDY SHI+2,X
        STA SHI+2,X
        STY SHI,X
        LDA SLO+1,X
        LDY SLO+3,X
        STA SLO+3,X
        STY SLO+1,X
        LDA SHI+1,X
        LDY SHI+3,X
        STA SHI+3,X
        STY SHI+1,X
        RTS
;@ 2OVER
w_2over: DEX
        DEX
        LDA SLO+5,X
        STA SLO+1,X
        LDA SHI+5,X
        STA SHI+1,X
        LDA SLO+4,X
        STA SLO,X
        LDA SHI+4,X
        STA SHI,X
        RTS
;@ PICK
w_pick: TXA
        SEC
        ADC SLO,X
        TAY
        LDA SLO,Y
        STA SLO,X
        LDA SHI,Y
        STA SHI,X
        RTS
;@ DEPTH
w_depth: STX N0
        LDA #SP0
        SEC
        SBC N0
        DEX
        STA SLO,X
        LDA #0
        SBC #0
        STA SHI,X
        RTS
;@ >R I
w_tor:  JSR cinl
        .byte ztr1-ztr0
ztr0:   LDA SHI,X
        PHA
        LDA SLO,X
        PHA
        INX
ztr1:
;@ R> I
w_rfrom: JSR cinl
        .byte zrf1-zrf0
zrf0:   DEX
        PLA
        STA SLO,X
        PLA
        STA SHI,X
zrf1:
;@ R@ I
w_rfetch: JSR cinl
        .byte zrr1-zrr0
zrr0:   DEX
        PLA
        STA SLO,X
        PLA
        STA SHI,X
        PHA
        LDA SLO,X
        PHA
zrr1:
;@ + L
w_plus: CLC
        LDA SLO,X
        ADC SLO+1,X
        STA SLO+1,X
        LDA SHI,X
        ADC SHI+1,X
        STA SHI+1,X
        INX
        RTS
;@ - L
w_minus: SEC
        LDA SLO+1,X
        SBC SLO,X
        STA SLO+1,X
        LDA SHI+1,X
        SBC SHI,X
        STA SHI+1,X
        INX
        RTS
;@ 1+ L
w_1plus: INC SLO,X
        BNE i1p
        INC SHI,X
i1p:    RTS
;@ 1- L
w_1minus: LDA SLO,X
        BNE i1m
        DEC SHI,X
i1m:    DEC SLO,X
        RTS
;@ 2* L
w_2star: ASL SLO,X
        ROL SHI,X
        RTS
;@ 2/ L
w_2slash: LDA SHI,X
        CMP #$80
        ROR SHI,X
        ROR SLO,X
        RTS
;@ NEGATE L
w_negate: SEC
        LDA #0
        SBC SLO,X
        STA SLO,X
        LDA #0
        SBC SHI,X
        STA SHI,X
        RTS
;@ ABS
w_abs:  LDA SHI,X
        BPL ab9
        JMP w_negate
ab9:    RTS
;@ AND L
w_and:  LDA SLO,X
        AND SLO+1,X
        STA SLO+1,X
        LDA SHI,X
        AND SHI+1,X
        STA SHI+1,X
        INX
        RTS
;@ OR L
w_or:   LDA SLO,X
        ORA SLO+1,X
        STA SLO+1,X
        LDA SHI,X
        ORA SHI+1,X
        STA SHI+1,X
        INX
        RTS
;@ XOR L
w_xor:  LDA SLO,X
        EOR SLO+1,X
        STA SLO+1,X
        LDA SHI,X
        EOR SHI+1,X
        STA SHI+1,X
        INX
        RTS
;@ INVERT L
w_invert: LDA SLO,X
        EOR #$FF
        STA SLO,X
        LDA SHI,X
        EOR #$FF
        STA SHI,X
        RTS
;@ LSHIFT
w_lshift: LDA SHI,X
        BNE shz
        LDA SLO,X
        CMP #16
        BCS shz
        TAY
        INX
ls1:    DEY
        BMI ls9
        ASL SLO,X
        ROL SHI,X
        JMP ls1
ls9:    RTS
shz:    JMP pf2
;@ RSHIFT
w_rshift: LDA SHI,X
        BNE shz
        LDA SLO,X
        CMP #16
        BCS shz
        TAY
        INX
rs2:    DEY
        BMI ls9
        LSR SHI,X
        ROR SLO,X
        JMP rs2
;@ *
w_star: JSR ld2
        JSR umul
        INX
        JMP st1
;@ UM*
w_umstar: JSR ld2
        JSR umul
        LDA N0
        STA SLO+1,X
        LDA N1
        STA SHI+1,X
        LDA N2
        STA SLO,X
        LDA N3
        STA SHI,X
        RTS
;@ M*
w_mstar: JSR ld2
        JSR smul
        LDA N0
        STA SLO+1,X
        LDA N1
        STA SHI+1,X
        LDA N2
        STA SLO,X
        LDA N3
        STA SHI,X
        RTS
;@ UM/MOD
w_ummod: JSR ld3
        JSR udiv
        INX
        JMP st2
;@ SM/REM
w_smrem: JSR ld3
        JSR smrem
        INX
        JMP st2
;@ FM/MOD
w_fmmod: JSR ld3
        JSR fmmod
        INX
        JMP st2
;@ /MOD
w_slmod: JSR ld2
        JSR smrem
        JMP st2
;@ /
w_slash: JSR w_slmod
        JMP w_nip
;@ MOD
w_mod:  JSR w_slmod
        INX
        RTS
;@ */MOD
w_ssmod: LDA SLO+1,X            ; n1 n2 n3: n1 times n2, a double, by n3
        STA N4
        LDA SHI+1,X
        STA N5
        LDA SLO+2,X
        STA N0
        LDA SHI+2,X
        STA N1
        JSR smul
        LDA SLO,X
        STA N4
        LDA SHI,X
        STA N5
        JSR smrem
        INX
        JMP st2
;@ */
w_ssl:  JSR w_ssmod
        JMP w_nip
;@ S>D
w_stod: DEX
        LDA #0
        LDY SHI+1,X
        BPL sd1
        LDA #$FF
sd1:    STA SLO,X
        STA SHI,X
        RTS
;@ MIN
w_min:  JSR scmp
        BMI mn1
        JMP w_nip
mn1:    INX
        RTS
;@ MAX
w_max:  JSR scmp
        BPL mn1
        JMP w_nip
;@ =
w_eq:   LDA SLO,X
        CMP SLO+1,X
        BNE eq8
        LDA SHI,X
        CMP SHI+1,X
        BNE eq8
        JMP pt2
eq8:    JMP pf2
;@ <>
w_ne:   LDA SLO,X
        CMP SLO+1,X
        BNE ne8
        LDA SHI,X
        CMP SHI+1,X
        BNE ne8
        JMP pf2
ne8:    JMP pt2
;@ <
w_lt:   JSR scmp
        BPL lt8
        JMP pt2
lt8:    JMP pf2
;@ >
w_gt:   LDA SLO,X
        CMP SLO+1,X
        LDA SHI,X
        SBC SHI+1,X
        BVC gt1
        EOR #$80
gt1:    BPL lt8
        JMP pt2
;@ U<
w_ult:  LDA SLO+1,X
        CMP SLO,X
        LDA SHI+1,X
        SBC SHI,X
        BCS lt8
        JMP pt2
;@ U>
w_ugt:  LDA SLO,X
        CMP SLO+1,X
        LDA SHI,X
        SBC SHI+1,X
        BCS lt8
        JMP pt2
;@ 0=
w_0eq:  LDA SLO,X
        ORA SHI,X
        BEQ z1
        JMP pfalse
z1:     JMP ptrue
;@ 0<>
w_0ne:  LDA SLO,X
        ORA SHI,X
        BEQ z2
        JMP ptrue
z2:     JMP pfalse
;@ 0<
w_0lt:  LDA SHI,X
        BMI z1
        JMP pfalse
;@ 0>
w_0gt:  LDA SHI,X
        BMI z2
        ORA SLO,X
        BEQ z2
        JMP ptrue
;@ TRUE L
w_true: DEX
        LDA #$FF
        STA SLO,X
        STA SHI,X
        RTS
;@ FALSE L
w_false: DEX
        LDA #0
        STA SLO,X
        STA SHI,X
        RTS
;@ BL L
w_bl:   DEX
        LDA #32
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ @ L
w_fetch: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        LDA (W),Y
        STA SLO,X
        INY
        LDA (W),Y
        STA SHI,X
        RTS
;@ ! L
w_store: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        LDA SLO+1,X
        STA (W),Y
        INY
        LDA SHI+1,X
        STA (W),Y
        INX
        INX
        RTS
;@ C@ L
w_cfetch: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        LDA (W),Y
        STA SLO,X
        STY SHI,X
        RTS
;@ C! L
w_cstore: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        LDA SLO+1,X
        STA (W),Y
        INX
        INX
        RTS
;@ +!
w_pstore: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        LDY #0
        CLC
        LDA (W),Y
        ADC SLO+1,X
        STA (W),Y
        INY
        LDA (W),Y
        ADC SHI+1,X
        STA (W),Y
        INX
        INX
        RTS
;@ CELLS L
w_cells: ASL SLO,X
        ROL SHI,X
        RTS
;@ CELL+ L
w_cellp: CLC
        LDA SLO,X
        ADC #2
        STA SLO,X
        BCC cp1
        INC SHI,X
cp1:    RTS
;@ CHARS L
w_chars: RTS
;@ CHAR+ L
w_charp: INC SLO,X
        BNE chp1
        INC SHI,X
chp1:   RTS
;@ HERE
w_here: DEX
        LDA DP
        STA SLO,X
        LDA DP+1
        STA SHI,X
        RTS
; alchk: C clear when N0/N1 is below the source (SRCV)
alchk:  LDA N0
        CMP SRCV
        LDA N1
        SBC SRCV+1
        RTS
;@ ALLOT
w_allot: CLC
        LDA DP
        ADC SLO,X
        STA N0
        LDA DP+1
        ADC SHI,X
        STA N1
        JSR alchk
        BCC al0
        JSR grow                ; (N0, N1 kept)
        JSR alchk
        BCC al0
        JMP cb8
al0:    LDA N1
al1:    STA DP+1
        LDA N0
        STA DP
        INX
        RTS
;@ ,
w_comma: LDA SLO,X
        JSR cb
        LDA SHI,X
        JSR cb
        INX
        RTS
;@ C,
w_ccomma: LDA SLO,X
        JSR cb
        INX
        RTS
;@ BASE L
w_base: DEX
        LDA #BASEV
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ STATE L
w_state: DEX
        LDA #STATEV
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ HEX
w_hex:  LDA #16
        STA BASEV
        LDA #0
        STA BASEV+1
        RTS
;@ DECIMAL
w_decimal: LDA #10
        STA BASEV
        LDA #0
        STA BASEV+1
        RTS
;@ EMIT
w_emit: LDA SLO,X
        INX
        JMP CHROUT
;@ CR
w_cr:   LDA #13
        JMP CHROUT
;@ SPACE
w_space: LDA #32
        JMP CHROUT
;@ SPACES
w_spaces: LDA SHI,X
        BMI spc9
        LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
spc1:   LDA N0
        ORA N1
        BEQ spc9
        LDA #32
        JSR CHROUT
        LDA N0
        BNE spc2
        DEC N1
spc2:   DEC N0
        JMP spc1
spc9:   INX
        RTS
;@ TYPE
w_type: LDA SLO+1,X
        STA W
        LDA SHI+1,X
        STA W+1
        LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        INX
        LDY #0
ty1:    LDA N0
        ORA N1
        BEQ ty9
        LDA (W),Y
        JSR CHROUT
        INC W
        BNE ty2
        INC W+1
ty2:    LDA N0
        BNE ty3
        DEC N1
ty3:    DEC N0
        JMP ty1
ty9:    RTS
;@ .
w_dot:  LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        JMP sprint
;@ U.
w_udot: LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        JSR pnum
        LDA #32
        JMP CHROUT
;@ .S
w_dots: STX N2                  ; <depth> then the cells, the oldest first
        LDA #'<'
        JSR CHROUT
        SEC
        LDA #SP0
        SBC N2
        STA N0
        LDA #0
        SBC #0
        STA N1
        BPL fds0
        JSR neg01
        LDA #'-'
        JSR CHROUT
fds0:    JSR pnum
        LDA #'>'
        JSR CHROUT
        LDA #32
        JSR CHROUT
        LDY #SP0
fds1:    DEY
        CPY N2
        BCC ds9
        BMI ds9
        LDA SLO,Y
        STA N0
        LDA SHI,Y
        STA N1
        TYA
        PHA
        LDA N2
        PHA
        JSR sprint
        PLA
        STA N2
        PLA
        TAY
        JMP fds1
ds9:    RTS
;@ KEY
w_key:  STX CNT
ky1:    JSR GETIN
        CMP #0
        BEQ ky1
        LDX CNT
        DEX
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ EXECUTE
w_execute: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        INX
        JMP (W)
;@ '
w_tick: JSR parse
        BNE tk1
        JMP mh1n
tk1:    JSR find
        BCS tk2
        JMP e_undef
tk2:    DEX
        LDA W2
        STA SLO,X
        LDA W2+1
        STA SHI,X
        RTS
mh1n:   JSR errbeg
        JSR rt_prs
        .byte "NAME MISSING",0
        JMP abort
;@ FIND
w_find: CLC                     ; ( addr -- addr 0 | xt 1 | xt -1 ) a counted
        LDA SLO,X               ;  string (WORD's) in the dictionary: 1
        STA W                   ;  IMMEDIATE, -1 not
        ADC #1
        STA W3
        LDA SHI,X
        STA W+1
        ADC #0
        STA W3+1
        LDY #0
        LDA (W),Y
        STA WLEN
        JSR find
        DEX
        LDY #0
        BCC fnd9
        LDA W2
        STA SLO+1,X
        LDA W2+1
        STA SHI+1,X
        INY
        BIT HFL
        BMI fnd9
        LDY #$FF
        STY SLO,X
        STY SHI,X
        RTS
fnd9:   STY SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ REFILL
w_refill: STX DSP               ; ( -- true ) a line typed, the next one for
        JSR getline             ;  WORD and ' (at a file's line too: the
        LDA #0                  ;  keyboard's; what is left of the old
        STA TOIN                ;  line is gone)
        LDX DSP
        DEX
        LDA #$FF
        STA SLO,X
        STA SHI,X
        RTS
;@ :
w_colon: LDA #$40               ; hidden until ;
        JSR mkhdr
        LDA DP                  ; (RECURSE's)
        STA CURXT
        LDA DP+1
        STA CURXT+1
        LDA #0                  ; (; checks the control words are closed)
        STA CDEP
        STA LDEP
        LDA #$FF
        STA STATEV
        STA STATEV+1
        LDA #0
        STA LASTJ+1
        RTS
;@ ; I
w_semi: LDA STATEV
        BNE wsm0
        JMP e_conly
wsm0:   LDA CDEP                ; an IF without THEN, a DO without LOOP ...
        BEQ wsm1
        JMP cpbad
wsm1:    LDA LASTJ+1             ; a JSR last: a JMP instead (its RTS ends us)
        BEQ wsm3
        CLC
        LDA LASTJ
        ADC #3
        TAY
        LDA LASTJ+1
        ADC #0
        CPY DP
        BNE wsm3
        CMP DP+1
        BNE wsm3
        LDY #0
        LDA #$4C
        STA (LASTJ),Y
        JMP wsm4
wsm3:    LDA #$60
        JSR cb
wsm4:    LDY #2
        LDA (LATEST),Y
        AND #$BF
        STA (LATEST),Y
        LDA #0
        STA STATEV
        STA STATEV+1
        STA DEFN
        STA LASTJ+1
        RTS
;@ CONSTANT
w_constant: CPX #SP0
        BCC cn1
        JMP ck0
cn1:    LDA #$20                ; inline: its literal laid down where used
        JSR mkhdr
        LDA #9
        JSR cb
        LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        JSR complit
        LDA #$60
        JSR cb
        LDA #0
        STA DEFN
        RTS
ck0:    JSR errbeg
        JSR rt_prs
        .byte "STACK EMPTY",0
        JMP abort
;@ VARIABLE
w_variable: LDA #$20            ; inline: its address a literal, the cell after the RTS
        JSR mkhdr
        LDA #9
        JSR cb
        CLC
        LDA DP
        ADC #10
        STA N0
        LDA DP+1
        ADC #0
        STA N1
        JSR complit
        LDA #$60
        JSR cb
        LDA #0
        JSR cb
        JSR cb
        STA DEFN
        RTS
;@ IMMEDIATE
w_immediate: LDY #2
        LDA (LATEST),Y
        ORA #$80
        STA (LATEST),Y
        RTS
;@ [ I
w_lbrack: LDA #0
        STA STATEV
        STA STATEV+1
        RTS
;@ ]
w_rbrack: LDA #$FF
        STA STATEV
        STA STATEV+1
        RTS
;@ LITERAL I
w_literal: LDA STATEV
        BNE li1
        JMP e_conly
li1:    LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        JMP complit
;@ ( I
w_paren: LDY TOIN
pr1:    LDA TIB,Y
        BEQ pr9
        INY
        CMP #')'
        BNE pr1
pr9:    STY TOIN
        RTS
;@ \ I
w_bslash: LDY TOIN
bs1:    LDA TIB,Y
        BEQ bs9
        INY
        BNE bs1
bs9:    STY TOIN
        RTS
;@ EXIT I
w_exit: LDA STATEV              ; in a definition: its end here; at the
        BEQ w_bye               ;  prompt: BYE
        LDA #$60
        JSR cb
        LDA #0
        STA LASTJ+1
        RTS
;@ QUIT I
w_quit: LDA STATEV              ; in a definition: back to OK, the data
        BEQ w_bye               ;  stack kept; at the prompt: BYE
        LDA #<quitrt
        STA W2
        LDA #>quitrt
        STA W2+1
        LDA #0
        STA HFL
        JMP compw
quitrt: STX DSP
        LDX qu_sp
        TXS
        LDA #0
        STA STATEV
        STA STATEV+1
        JMP ready
;@ BYE
w_bye:  JMP shquit
;@ VLIST
w_vlist: JMP w_words          ; (fig-FORTH's name for it, 0.08)
;@ WORDS
w_words: STX DSP
        LDA LATEST
        STA W
        LDA LATEST+1
        STA W+1
wd1:    LDA W+1
        BEQ wd9
        LDY #2
        LDA (W),Y
        AND #$40
        BNE wd5
        LDA (W),Y
        AND #$1F
        STA CNT
        SEC                     ; a new line when the name would not fit
        JSR PLOT
        TYA
        BEQ wd2
        SEC
        ADC CNT
.ifdef C128
        PHA
        JSR scols
        STA SXK
        PLA
        CMP SXK
.else
        CMP #40
.endif
        BCC wd2
        LDA #13
        JSR CHROUT
        JSR more
        BEQ wd9
wd2:    LDY #3
wd3:    LDA (W),Y
        JSR CHROUT
        INY
        DEC CNT
        BNE wd3
        LDA #32
        JSR CHROUT
wd5:    LDY #0
        LDA (W),Y
        PHA
        INY
        LDA (W),Y
        STA W+1
        PLA
        STA W
        JMP wd1
wd9:    LDA #13
        JSR CHROUT
        LDX DSP
        RTS
;@ IF I
w_if:   JSR conly
        JSR c0br
        JMP origp
;@ THEN I
w_then: JSR conly
        LDA #1
        JSR cpop
        JMP resolve
;@ ELSE I
w_else: JSR conly
        LDA #1
        JSR cpop
        LDA N0
        PHA
        LDA N1
        PHA
        LDA #$4C
        JSR cb
        JSR cb
        JSR cb
        JSR origp
        PLA
        STA N1
        PLA
        STA N0
        JMP resolve
;@ BEGIN I
w_begin: JSR conly
        LDA #0
        STA LASTJ+1
        LDA DP
        STA N0
        LDA DP+1
        STA N1
        LDA #2
        JMP cpush
;@ UNTIL I
w_until: JSR conly
        LDA #2
        JSR cpop
        JSR cbrk
        JMP c0br
;@ AGAIN I
w_again: JSR conly
        LDA #2
        JSR cpop
        JSR cbrk
        LDA #$4C
        JSR cb
        JMP cbn01
;@ WHILE I
w_while: JSR conly
        LDA #2
        JSR cpop
        LDA N0
        PHA
        LDA N1
        PHA
        JSR c0br
        JSR origp
        PLA
        STA N1
        PLA
        STA N0
        LDA #2
        JMP cpush
;@ REPEAT I
w_repeat: JSR w_again
        LDA #1
        JSR cpop
        JMP resolve
;@ DO I
w_do:   JSR conly
        LDA #<pdo
        LDY #>pdo
        JSR dobeg
        JMP dostart
;@ ?DO I
w_qdo:  JSR conly
        LDA #<pqdo
        LDY #>pqdo
        JSR dobeg
        LDA #$90                ; BCC +3
        JSR cb
        LDA #3
        JSR cb
        JSR cleave
        JMP dostart
;@ LOOP I
w_loop: LDA #<ploop
        LDY #>ploop
        JMP lpend
;@ +LOOP I
w_plloop: LDA #<pploop
        LDY #>pploop
        JMP lpend
;@ LEAVE I
w_leave: JSR conly
        LDA LDEP
        BNE lv1
        JMP cpbad
lv1:    JMP cleave
;@ UNLOOP L
w_unloop: PLA
        PLA
        PLA
        PLA
        RTS
;@ I L
w_i:    STX XS
        TSX
        LDA $0101,X
        LDY $0102,X
        LDX XS
        DEX
        STA SLO,X
        STY SHI,X
        RTS
;@ J L
w_j:    STX XS
        TSX
        LDA $0105,X
        LDY $0106,X
        LDX XS
        DEX
        STA SLO,X
        STY SHI,X
        RTS
;@ RECURSE I
w_recurse: JSR conly
        LDA #0
        STA HFL
        LDA #<rsck
        STA W2
        LDA #>rsck
        STA W2+1
        JSR compw
        LDA CURXT
        STA W2
        LDA CURXT+1
        STA W2+1
        LDA #0
        STA HFL
        JMP compw
;@ CREATE
w_create: LDA #0                ; a literal, its body's address (code + 12),
        JSR mkhdr               ;  RTS and 2 bytes: DOES> puts a JMP at 9
        CLC
        LDA DP
        ADC #12
        STA N0
        LDA DP+1
        ADC #0
        STA N1
        JSR complit
        LDA #$60
        JSR cb
        LDA #0
        JSR cb
        JSR cb
        STA DEFN
        RTS
;@ DOES> I
w_does: JSR conly
        LDA #<pdoes
        LDY #>pdoes
        JMP cjsr
;@ >BODY
w_tobody: CLC
        LDA SLO,X
        ADC #12
        STA SLO,X
        BCC tb1
        INC SHI,X
tb1:    RTS
;@ ." I
w_dotq: LDA #34
        JSR parsec
        LDA STATEV
        BNE dq1
        JMP ptyw
dq1:    LDA #<pdotq
        LDY #>pdotq
        JMP cstr
;@ S" I
w_sq:   LDA #34
        JSR parsec
        LDA STATEV
        BNE fsq2
        LDY #0                  ; at the prompt: in PAD
fsq1:    LDA (W3),Y
        STA PAD,Y
        INY
        CPY WLEN
        BCC fsq1
        DEX
        LDA #<PAD
        STA SLO,X
        LDA #>PAD
        STA SHI,X
        DEX
        LDA WLEN
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
fsq2:    LDA #<psq
        LDY #>psq
        JMP cstr
;@ ABORT" I
w_abq:  LDA #34
        JSR parsec
        LDA STATEV
        BNE aq2
        INX
        LDA SLO-1,X
        ORA SHI-1,X
        BNE aq1
        RTS
aq1:    JSR errbeg
        JSR ptyw
        JMP abort
aq2:    LDA #<pabq
        LDY #>pabq
        JMP cstr
;@ ABORT
w_abort: JMP (ABRTV)
;@ .( I
w_dotp: LDA #')'
        JSR parsec
        JMP ptyw
;@ COUNT
w_count: LDA SLO,X
        STA W
        LDA SHI,X
        STA W+1
        INC SLO,X
        BNE ct1
        INC SHI,X
ct1:    DEX
        LDY #0
        LDA (W),Y
        STA SLO,X
        STY SHI,X
        RTS
;@ WORD
w_word: LDA SLO,X               ; ( c -- addr ) a counted string in PAD
        STA R2
        STX XS
        LDY TOIN
wo1:    LDA TIB,Y
        BEQ wo2
        CMP R2
        BNE wo2
        INY
        BNE wo1
wo2:    LDX #0
wo3:    LDA TIB,Y
        BEQ wo5
        CMP R2
        BEQ wo4
        INX
        STA PAD,X
        INY
        BNE wo3
wo4:    INY
wo5:    STY TOIN
        STX PAD
        LDX XS
        LDA #<PAD
        STA SLO,X
        LDA #>PAD
        STA SHI,X
        RTS
;@ CHAR
w_char: JSR parse
        BNE chr1
        JMP mh1n
chr1:   LDY #0
        LDA (W3),Y
        DEX
        STA SLO,X
        STY SHI,X
        RTS
;@ [CHAR] I
w_bchar: JSR conly
        JSR w_char
        JMP w_literal
;@ ['] I
w_btick: JSR conly
        JSR w_tick
        JMP w_literal
;@ .R
w_dotr: LDA SLO,X               ; ( n width -- )
        STA R2
        LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
        INX
        INX
        LDA #0
        STA R2+1
        BIT N1
        BPL fdr1
        INC R2+1
        JSR neg01
fdr1:    JSR pconv
        SEC
        LDA R2
        SBC CNT
        BCC fdr3
        SBC R2+1
        BCC fdr3
        BEQ fdr3
        STA R0
fdr2:    LDA #32
        JSR CHROUT
        DEC R0
        BNE fdr2
fdr3:    LDA R2+1
        BEQ dr4
        LDA #'-'
        JSR CHROUT
dr4:    JMP pdig
;@ FILL
w_fill: LDA SLO+2,X             ; ( addr n c -- )
        STA R0
        LDA SHI+2,X
        STA R0+1
        LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
        LDA SLO,X
        STA R2
        INX
        INX
        INX
        LDY #0
fl1:    LDA N0
        ORA N1
        BEQ fl9
        LDA R2
        STA (R0),Y
        INC R0
        BNE fl2
        INC R0+1
fl2:    LDA N0
        BNE fl3
        DEC N1
fl3:    DEC N0
        JMP fl1
fl9:    RTS
;@ TICKS
w_ticks: DEX                    ; ( -- n ) the jiffy clock's low 16 bits
        PHP
        SEI
        LDA TIME+2
        STA SLO,X
        LDA TIME+1
        STA SHI,X
        PLP
        RTS
;@ FORGET
w_forget: JSR parse
        BNE fg1
        JMP mh1n
fg1:    JSR find
        BCS fg2
        JMP e_undef
fg2:    LDA W                   ; the kernel's words stay
        CMP #<kernend
        LDA W+1
        SBC #>kernend
        BCS fg3
        JSR errbeg
        JSR rt_prs
        .byte "PROTECTED",0
        JMP abort
fg3:    LDA W
        STA DP
        LDA W+1
        STA DP+1
        LDY #0
        LDA (W),Y
        STA LATEST
        INY
        LDA (W),Y
        STA LATEST+1
        LDA DP                  ; RUN's mark above HERE now: gone
        CMP RMDP
        LDA DP+1
        SBC RMDP+1
        BCS fg9
        LDA #0
        STA RMKF
fg9:    RTS
;@ SEE
w_see:  JMP see
;@ EDIT
w_edit: STX DSP                 ; EDIT NAME: from the line with : NAME on
        JSR parse
        BEQ ed2
        JSR edfind
        BCS ed1
        JSR errbeg
        JSR rt_prs
        .byte "NOT IN THE SOURCE",0
        JMP abort
ed1:    LDY #1
        LDA (Z1),Y
        STA LISTLO
        INY
        LDA (Z1),Y
        STA LISTLO+1
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
        LDX #22                 ; a screenful
ed3:    LDY #0
        LDA (Z1),Y
        BEQ ed4
        INY
        LDA (Z1),Y
        STA LISTHI
        INY
        LDA (Z1),Y
        STA LISTHI+1
        LDY #0
        CLC
        LDA Z1
        ADC (Z1),Y
        STA Z1
        BCC ed5
        INC Z1+1
ed5:    DEX
        BNE ed3
ed4:    LDA #147
        JSR CHROUT
        JSR ll3                 ; (editor.asm's LIST)
ed2:    LDA #$80
        STA EDM
        JSR fk4set
        LDX DSP
        RTS
;@ OK
w_ok:   LDA #0                  ; the editor left: the OK prompt
        STA EDM
        JMP fk4set
;@ LIST
w_list: STX DSP                 ; LIST, LIST 10, LIST 10-50, LIST -50
        LDA #0
        STA LISTLO
        STA LISTLO+1
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
        LDY TOIN
li2:    LDA TIB,Y
        CMP #32
        BNE li3
        INY
        BNE li2
li3:    JSR rdnum
        BCC li4
        LDA R2
        STA LISTLO
        STA LISTHI
        LDA R2+1
        STA LISTLO+1
        STA LISTHI+1
li4:    LDA TIB,Y
        CMP #'-'
        BNE li5
        INY
        LDA #$FF
        STA LISTHI
        STA LISTHI+1
        JSR rdnum
        BCC li5
        LDA R2
        STA LISTHI
        LDA R2+1
        STA LISTHI+1
li5:    STY TOIN
        JSR ll3
        JMP ed2
;@ RUN
w_run:  STX DSP                 ; the source interpreted, from RUN's mark;
        LDY TOIN                ;  RUN "NAME": a program, and back
wr0:    LDA TIB,Y
        CMP #32
        BNE wr1
        INY
        BNE wr0
wr1:    CMP #34
        BNE wr2
        JMP rnname
wr2:    LDA RMKF
        BEQ rn1
        LDA RMDP
        STA DP
        LDA RMDP+1
        STA DP+1
        LDA RMLAT
        STA LATEST
        LDA RMLAT+1
        STA LATEST+1
        JMP rn2
rn1:    LDA DP
        STA RMDP
        LDA DP+1
        STA RMDP+1
        LDA LATEST
        STA RMLAT
        LDA LATEST+1
        STA RMLAT+1
        LDA #1
        STA RMKF
rn2:    LDA #0                  ; (an error: to OK)
        STA EDM
        JSR fk4set
        LDA SRCV
        STA RUNP
        LDA SRCV+1
        STA RUNP+1
rn3:    LDA RUNP
        STA Z1
        LDA RUNP+1
        STA Z1+1
        LDY #0
        LDA (Z1),Y
        BEQ rn9
        CLC
        ADC RUNP
        STA RUNP
        BCC rn4
        INC RUNP+1
rn4:    INY
        LDA (Z1),Y
        STA RUNL
        INY
        LDA (Z1),Y
        STA RUNL+1
        LDA #$80
        STA SRUN
        LDX #0
        LDY #3
rn5:    LDA (Z1),Y
        STA TIB,X
        BEQ rn6
        INY
        INX
        CPX #88
        BCC rn5
        LDA #0
        STA TIB,X
rn6:    LDA #0
        STA TOIN
        JSR interp
        JMP rn3
rn9:    LDA STATEV              ; a definition not ended
        BEQ rn10
        JSR errbeg
        JSR rt_prs
        .byte "MISSING ;",0
        JMP abort
rn10:   STA SRUN
        STA TIB                 ; (the line typed: done)
        STA TOIN
        LDX DSP
        RTS
;@ LOAD
w_load: STX DSP                 ; LOAD NAME, LOAD "NAME": the source
        JSR getname
        BNE flo1
        JMP mh1n
flo1:    JSR gsall               ; (all the room the source can have)
        LDA #<lnamed
        LDX #>lnamed
fcall:  JSR fcall0
        LDA #0                  ; (TIB was the file's buffer: the line ends)
        STA TIB
        STA TOIN
        RTS
; fcall0: editor.asm's command at A/X (edcall), CSP as it was after it (an
; INCLUDE inside an INCLUDE); an error: reset
fcall0: STA R2
        LDA CSP
        PHA
        LDA R2
        JSR edcall
        PLA
        STA CSP
        LDX DSP
        BCC fc9
        JMP reset
fc9:    RTS
;@ SAVE
w_save: STX DSP                 ; SAVE NAME (asks before writing over
        LDA DEV                 ;  another file), SAVE: the file worked on
        STA SVDEV
        JSR getname
        BEQ sa1
        LDA #<svnamed
        LDX #>svnamed
        JMP fcall
sa1:    LDA #<svcur
        LDX #>svcur
        JMP fcall
;@ INCLUDE
w_include: STX DSP              ; INCLUDE NAME: its lines interpreted (in an
        LDA INCF                ;  INCLUDE too: 3 deep)
        CMP #3
        BCC inc1
        JSR errbeg
        JSR rt_prs
        .byte "INCLUDES TOO DEEP",0
        JMP abort
inc1:   JSR getname
        BNE inc2
        JMP mh1n
inc2:   LDA #<incopen
        LDX #>incopen
        JMP fcall0
;@ DIR
w_dir:  STX DSP                 ; DIR: the .FTH files; DIR *: all of them
        LDY TOIN
wdr1:   LDA TIB,Y
        INY
        CMP #32
        BEQ wdr1
        SEC
        SBC #'*'
        STA EXTF
        LDA #<c_dir1
        LDX #>c_dir1
        JMP fcall
;@ DRIVE
w_drive: STX DSP                ; DRIVE 9
        JSR parse
        BNE dv1
        JMP mh1n
dv1:    JSR number
        BCC dv8
        LDA N1
        BNE dv8
        LDA N0
        CMP #8
        BCC dv8
        CMP #31
        BCS dv8
        STA DEV
        LDX DSP
        RTS
dv8:    JMP e_undef
;@ NEW
w_new:  LDA #0                  ; the source gone, and the file's name
        JSR src0
        STA CURLEN
        STA CHGD
        STX DSP
        JSR pfree
        LDX DSP
        RTS
;@ RENUM
w_renum: STX DSP
        JSR c_renum
        LDX DSP
        RTS
; ---------------- step 3: memory, input, VALUE TO POSTPONE ----------------
;@ MOVE
w_move: LDA SLO+2,X             ; ( from to n -- ) overlapping too
        STA W
        LDA SHI+2,X
        STA W+1
        LDA SLO+1,X
        STA W2
        LDA SHI+1,X
        STA W2+1
        LDA SLO,X
        STA N0
        LDA SHI,X
        STA N1
        INX
        INX
        INX
; moveb: N0/N1 bytes from W to W2 (overlapping too)
moveb:  LDY #0
        LDA W2
        CMP W
        LDA W2+1
        SBC W+1
        BCS mvb
mvf:    LDA N0
        ORA N1
        BEQ mv9
        LDA (W),Y
        STA (W2),Y
        INY
        BNE mvf2
        INC W+1
        INC W2+1
mvf2:   LDA N0
        BNE mvf3
        DEC N1
mvf3:   DEC N0
        JMP mvf
mvb:    CLC                     ; (to above from: from the end down)
        LDA W
        ADC N0
        STA W
        LDA W+1
        ADC N1
        STA W+1
        CLC
        LDA W2
        ADC N0
        STA W2
        LDA W2+1
        ADC N1
        STA W2+1
mvb1:   LDA N0
        ORA N1
        BEQ mv9
        LDA W
        BNE mvb2
        DEC W+1
mvb2:   DEC W
        LDA W2
        BNE mvb3
        DEC W2+1
mvb3:   DEC W2
        LDA (W),Y
        STA (W2),Y
        LDA N0
        BNE mvb4
        DEC N1
mvb4:   DEC N0
        JMP mvb1
mv9:    RTS
;@ ACCEPT
w_accept: LDA SLO+1,X           ; ( addr n -- n2 ) a line typed (the
        STA W                   ;  KERNAL's editor: from where the cursor
        LDA SHI+1,X             ;  was), n characters of it kept
        STA W+1
        LDA SLO,X
        LDY SHI,X
        BEQ ac1
        LDA #255
ac1:    STA ACM
        LDA #0
        STA ACN
        INX
ac2:    STX ACX
        JSR CHRIN
        LDX ACX
        CMP #13
        BEQ ac4
        LDY ACN
        CPY ACM
        BCS ac2
        STA (W),Y
        INC ACN
        JMP ac2
ac4:    JSR CHROUT
        LDX ACX
        LDA ACN
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ VALUE
w_value: CPX #SP0               ; ( x "name" -- ) inline: DEX, LDA its cell,
        BCC va1                 ;  STA SLO,X, LDA, STA SHI,X; TO stores it
        JMP ck0
va1:    LDA #$20
        JSR mkhdr
        LDA #11
        JSR cb
        CLC
        LDA DP
        ADC #12
        STA N0
        LDA DP+1
        ADC #0
        STA N1
        LDA #$CA
        JSR cb
        LDA #$AD
        JSR cb
        JSR cbn01
        LDA #$95
        JSR cb
        LDA #SLO
        JSR cb
        LDA #$AD
        JSR cb
        INC N0
        BNE va2
        INC N1
va2:    JSR cbn01
        LDA #$95
        JSR cb
        LDA #SHI
        JSR cb
        LDA #$60
        JSR cb
        LDA SLO,X
        JSR cb
        LDA SHI,X
        JSR cb
        INX
        LDA #0
        STA DEFN
        RTS
;@ TO I
w_to:   JSR parse               ; TO NAME: a VALUE's cell set (compiled:
        BNE to1                 ;  LDA, STA its cell, LDA, STA, INX)
        JMP mh1n
to1:    JSR find
        BCS to2
        JMP e_undef
to2:    LDY #0
        LDA (W2),Y
        CMP #$CA
        BNE tobad
        INY
        LDA (W2),Y
        CMP #$AD
        BNE tobad
        INY
        LDA (W2),Y
        STA N0
        INY
        LDA (W2),Y
        STA N1
        LDA STATEV
        BNE to3
        LDY #0
        LDA SLO,X
        STA (N0),Y
        INY
        LDA SHI,X
        STA (N0),Y
        INX
        RTS
to3:    LDA #$B5
        JSR cb
        LDA #SLO
        JSR cb
        LDA #$8D
        JSR cb
        JSR cbn01
        LDA #$B5
        JSR cb
        LDA #SHI
        JSR cb
        LDA #$8D
        JSR cb
        INC N0
        BNE to4
        INC N1
to4:    JSR cbn01
        LDA #$E8
        JSR cb
        LDA #0
        STA LASTJ+1
        RTS
tobad:  JSR errbeg
        JSR rt_prs
        .byte "NOT A VALUE",0
        JMP abort
;@ POSTPONE I
w_postpone: JSR conly           ; POSTPONE NAME: an IMMEDIATE word compiled
        JSR parse               ;  as a call; another: the code that
        BNE po1                 ;  compiles it (its header, JSR ppost)
        JMP mh1n
po1:    JSR find
        BCS po2
        JMP e_undef
po2:    BIT HFL
        BPL po3
        JMP compw
po3:    LDA W
        STA N0
        LDA W+1
        STA N1
        JSR complit
        LDA #<ppost
        LDY #>ppost
        JMP cjsr
; ---------------- step 3: the screen ----------------
;@ CLS
w_cls:  JSR mktook
        LDA #147
        JMP CHROUT
;@ PAGE
w_page: JMP w_cls
;@ AT-XY
w_atxy: STX XS                  ; ( col row -- ) the cursor
        LDA SLO+1,X
        TAY
        LDA SLO,X
        TAX
        CLC
        JSR PLOT
        LDX XS
        INX
        INX
        RTS
;@ COLOR
w_color: JSR mktook
        LDA SLO+1,X            ; ( border paper -- )
        STA PF_BORDER
        LDA SLO,X
        STA PF_BG
.ifdef C128
        BIT qu_80               ; (step 5) 80 columns: the VDC's background
        BPL wco9
        STX SXK
        AND #15
        TAY
        LDX #26
        JSR vdc_get
        AND #$F0
        ORA vdctab,Y
        JSR vdc_set
        LDX SXK
wco9:
.endif
        INX
        INX
        RTS
;@ COLOR?
w_colorq: DEX                   ; ( -- border paper ) (step 5) read back
        DEX
        LDA PF_BORDER
        AND #15
        STA SLO+1,X
.ifdef C128
        STX SXK
        JSR pap_get
        LDX SXK
.else
        LDA PF_BG
        AND #15
.endif
        STA SLO,X
        LDA #0
        STA SHI,X
        STA SHI+1,X
        RTS
;@ INK?
w_inkq: DEX                     ; ( -- c ) the text's colour (step 5)
.ifdef C128
        STX SXK
        JSR ink_get
        LDX SXK
.else
        LDA COLOR
        AND #15
.endif
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ AT-XY?
w_atxyq: DEX                    ; ( -- col row ) where the cursor is (step 5)
        DEX
        STX XS
        SEC
        JSR PLOT
        TXA
        LDX XS
        STA SLO,X
        TYA
        STA SLO+1,X
        LDA #0
        STA SHI,X
        STA SHI+1,X
        RTS
;@ INK
w_ink:  LDA SLO,X               ; ( c -- ) the text's colour
.ifdef C128
        STX SXK                 ; (128: the VDC's on 80 columns)
        JSR ink_set
        LDX SXK
.else
        STA COLOR
.endif
        INX
        RTS
;@ REVERS
w_revers: LDA SLO,X             ; ( f -- ) reverse text (to the line's end)
        ORA SHI,X
        BEQ rv1
        LDA #1
rv1:    STA RVS
        INX
        RTS
;@ PLOT
w_plot: JSR mktook
        LDA SHI+3,X             ; ( x y char colour -- ) a screen code and
        ORA SHI+2,X             ;  its colour straight into the screen RAM
        BNE pt9
        LDA SLO+2,X
        LDY SLO+3,X
        JSR fscrad
        BCS pt9
        LDA SLO+1,X
.ifdef C128
        CLC
        JSR sput
        JSR plpt
        JSR rt_coladr
        LDA SLO,X
        SEC
        JSR sput
.else
        STA (PTR),Y
        JSR rt_coladr
        LDA SLO,X
        STA (PTR),Y
.endif
pt9:    INX
        INX
        INX
        INX
        RTS
.ifdef C128
plpt:   LDA SLO+2,X
        LDY SLO+3,X
        JMP fscrad
.endif
;@ TEXT
w_text: JSR mktook
        LDA SHI+4,X             ; ( x y addr len colour -- ) PETSCII text
        ORA SHI+3,X             ;  straight into the screen RAM, to the
        BNE tx9                 ;  line's end at most
        LDA SLO+3,X
        LDY SLO+4,X
        JSR fscrad
        BCS tx9
        SEC
.ifdef C128
        JSR scols
        SBC SLO+4,X
.else
        LDA #40
        SBC SLO+4,X
.endif
        LDY SHI+1,X
        BNE tx1
        CMP SLO+1,X
        BCC tx1
        LDA SLO+1,X
tx1:    STA CNT
        BEQ tx9
        LDA SLO+2,X
        STA W
        LDA SHI+2,X
        STA W+1
        LDY #0
.ifdef C128
tx2:    STY CBY
        LDA (W),Y
        JSR p2s
        LDY #0
        CLC
        JSR sput
        LDY CBY
        INY
        CPY CNT
        BNE tx2
        LDA SLO+3,X
        LDY SLO+4,X
        JSR fscrad
        JSR rt_coladr
tx3:    STY CBY
        LDY #0
        LDA SLO,X
        SEC
        JSR sput
        LDY CBY
        INY
        CPY CNT
        BNE tx3
.else
tx2:    LDA (W),Y
        JSR p2s
        STA (PTR),Y
        INY
        CPY CNT
        BNE tx2
        JSR rt_coladr
        LDY #0
        LDA SLO,X
tx3:    STA (PTR),Y
        INY
        CPY CNT
        BNE tx3
.endif
tx9:    INX
        INX
        INX
        INX
        INX
        RTS
;@ SCREEN@
w_scrat: LDA SHI+1,X            ; ( x y -- char colour ) 0 0 off the screen
        ORA SHI,X
        BNE sc8
        LDA SLO,X
        LDY SLO+1,X
        JSR fscrad
        BCS sc8
.ifdef C128
        STX SXK
        JSR scr_ld
        LDX SXK
.else
        LDA (PTR),Y
.endif
        STA SLO+1,X
        LDA #0
        STA SHI+1,X
        STA SHI,X
        JSR rt_coladr
.ifdef C128
        JSR col_ld
        LDX SXK
.else
        LDA (PTR),Y
.endif
        AND #15
        STA SLO,X
        RTS
sc8:    LDA #0
        STA SLO,X
        STA SHI,X
        STA SLO+1,X
        STA SHI+1,X
        RTS
; ---------------- step 3: keys, the mouse ----------------
;@ KEY?
w_keyq: LDA NDX                 ; ( -- f ) a key waiting
        BEQ kq1
        JMP w_true
kq1:    JMP w_false
;@ GETKEY?
w_getkq: STX XS                 ; ( -- c ) the key pressed, 0 for none
        JSR GETIN
        LDX XS
        JMP pusha
;@ JOY
w_joy:  LDA SLO,X               ; ( port -- bits ) 1 up 2 down 4 left 8
        STX XS                  ;  right 16 fire
        JSR rt_joy
        LDX XS
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ MOUSE
w_mouse: JSR mktook
        STX XS                 ; ( n -- v ) as FORTRAN's MOUSE(N): 1, 2 X,
        JSR mk_on               ; (a button is no key)
        JSR fwon                ;  Y moved since, 3 the buttons (1 left, 2
        BIT FWM                 ;  right), 0 seen; a 1351 in port 1 (the
        BMI wm1                 ;  first call turns it on)
        PHP
        SEI
        LDA #2
        STA MS_SKIP
        LDA #0
        STA MS_AX
        STA MS_AY
        STA MS_LAT
        STA MS_HELD
        STA MS_SEEN
        LDA #$80
        STA FWM
        PLP
wm1:    LDX XS
        LDA SHI,X
        BNE wmz
        LDY SLO,X
        BEQ wm0
        PHP
        SEI
        DEY
        BEQ wmx
        DEY
        BEQ wmy
        DEY
        BEQ wmb
        PLP
wmz:    LDA #0
        BEQ wms
wm0:    LDA MS_SEEN
        JMP wms
wmx:    LDA MS_AX
        STY MS_AX
        JMP wmv
wmy:    LDA MS_AY
        STY MS_AY
wmv:    PLP
        STA SLO,X
        CMP #$80
        LDA #0
        BCC wmv1
        LDA #$FF
wmv1:   STA SHI,X
        RTS
wmb:    LDA MS_LAT              ; $10 left (fire), $01 right
        LSR
        STA M0
        LDA MS_HELD
        STA MS_LAT
        LDA #0
        ROL
        ASL
        LDY M0
        CPY #8
        BCC wmb1
        ORA #1
wmb1:   PLP
wms:    STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ K-F1 L
w_kf1:  DEX
        LDA #$85
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ K-F2 L
w_kf2:  DEX
        LDA #$89
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ K-F3 L
w_kf3:  DEX
        LDA #$86
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ K-F4 L
w_kf4:  DEX
        LDA #$8A
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ K-F5 L
w_kf5:  DEX
        LDA #$87
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ K-F6 L
w_kf6:  DEX
        LDA #$8B
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ K-F7 L
w_kf7:  DEX
        LDA #$88
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ K-F8 L
w_kf8:  DEX
        LDA #$8C
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
; ---------------- step 3: sound ----------------
;@ NOTE
w_note: JSR mktook
        LDA SLO,X               ; ( hz -- ) a note that does not wait; 0: its
        STA N0                  ;  gate off (the release)
        LDA SHI,X
        STA N1
        INX
        ORA N0
        BEQ no0
        JMP ntgo
no0:    JMP ntoff
;@ SOUND
w_sound: JSR mktook
        LDA SLO+1,X            ; ( hz jiffies -- ) a note, waited for
        STA N0
        LDA SHI+1,X
        STA N1
        LDA SLO,X
        PHA
        LDA SHI,X
        PHA
        INX
        INX
        JSR ntgo
        PLA
        STA N1
        PLA
        STA N0
        JSR jwait
        JMP ntoff
;@ QUIET
w_quiet: LDA SWAV               ; the three voices' gates off
        STA SID+4
        STA SID+11
        STA SID+18
        RTS
;@ VOLUME
w_volume: LDA SLO,X             ; ( 0-15 -- )
        AND #15
        STA SVOL
        STA SID+24
        INX
        RTS
;@ VOICE
w_voice: LDY SLO,X              ; ( 1-3 -- ) NOTE's and SOUND's
        INX
        DEY
        CPY #3
        BCS vo9
        LDA vofs,Y
        STA SVOF
vo9:    RTS
vofs:   .byte 0,7,14
;@ WAVE
w_wave: LDA SLO,X               ; ( w -- ) 16 triangle, 32 saw, 64 pulse
        INX                     ;  (half), 128 noise
        AND #$F0
        STA SWAV
        LDY SVOF
        LDA #8
        STA SID+3,Y
        RTS
;@ SFX
w_sfx:  JSR mktook
        JSR sfxq                ; ( n -- ) a KLING effect (xdos64's sfx_play;
        BCS sx9                 ;  quiet without it)
        LDA SLO,X
        STX XSD
        PHA
        LDA #UF_SFX_PLAY
        STA XFN
        PLA
        JSR XSTUB
        LDX XSD
sx9:    INX
        RTS
;@ SFX-TABLE
w_sfxt: JSR sfxq                ; ( addr -- ) the effects' rows (12 bytes
        BCS sx9                 ;  each, a .SN64's); 0: xdos64's own
        STX XSD
        LDA SHI,X
        PHA
        LDA SLO,X
        TAY
        PLA
        TAX
        LDA #UF_SFX_INIT
        STA XFN
        TYA
        JSR XSTUB
        LDX XSD
        INX
        RTS
; ---------------- step 3: time, the system ----------------
;@ MS
w_ms:   LDA SLO,X               ; ( n -- ) n thousandths of a second, in
        STA N0                  ;  jiffies ((n * 3 + 25) / 50)
        LDA SHI,X
        STA N1
        INX
        LDA #3
        STA N4
        LDA #0
        STA N5
        JSR umul
        CLC
        LDA N0
        ADC #25
        STA N0
        BCC mz1
        INC N1
        BNE mz1
        INC N2
mz1:    LDA #50
        STA N4
        LDA #0
        STA N5
        JSR udiv
        JMP jwait
;@ TIME&DATE
w_timed: STX XS                 ; ( -- sec min hour day month year ) the
        JSR rt_clk              ;  clock as BASIC's TI$; the date 0 0 0
        LDX XS
        LDA CLKS
        JSR pusha
        LDA CLKM
        JSR pusha
        LDA CLKH
        JSR pusha
        LDA #0
        JSR pusha
        LDA #0
        JSR pusha
        LDA #0
        JMP pusha
;@ TURBO
w_turbo: LDA SLO,X              ; ( f -- ) the U64's turbo on or off (its
        ORA SHI,X               ;  turbo registers; the drives at 1 MHz
        BEQ tu1                 ;  anyway: the file API)
        LDA #15
tu1:    INX
        LDY TB_REG
        CPY #$FF
        BEQ tu9
        BIT IOSF
        BPL tu2
        STA IOSV
        RTS
tu2:    STA TB_REG
        CMP #0
        BEQ tu9
        STX XS
        JSR tbnow
        LDX XS
        CMP #0
        BNE tu9
        LDA #1                  ; (the TurboEnable bit's mode)
        STA TB_EN
tu9:    RTS
;@ TURBO?
w_turboq: STX XS                ; ( -- f ) faster than 1 MHz now
        JSR tbnow
        LDX XS
        DEX
        STA SLO,X
        STA SHI,X
        RTS
;@ DOS" I
w_dosq: LDA #34                 ; DOS" S0:OLD" a drive command
        JSR parsec
        LDA STATEV
        BNE dq3
        JMP dosw
dq3:    LDA #<pdosq
        LDY #>pdosq
        JMP cstr
;@ DS
w_ds:   LDA DSC                 ; ( -- n ) the drive's last answer (DOS",
        JMP pusha               ;  the files, LOAD, SAVE)
;@ FREE
w_free: JSR freeb               ; ( -- u ) the bytes free
        DEX
        LDA N0
        STA SLO,X
        LDA N1
        STA SHI,X
        RTS
;@ RANDOM
w_random: LDA RNDS+1            ; ( n -- 0..n-1 ) a 16-bit xorshift, times
        LSR                     ;  n, its high cell
        LDA RNDS
        ROR
        EOR RNDS+1
        STA RNDS+1
        ROR
        EOR RNDS
        STA RNDS
        EOR RNDS+1
        STA RNDS+1
        LDA RNDS
        STA N0
        LDA RNDS+1
        STA N1
        LDA SLO,X
        STA N4
        LDA SHI,X
        STA N5
        JSR umul
        LDA N2
        STA SLO,X
        LDA N3
        STA SHI,X
        RTS
;@ SYS
w_sys:  LDA SLO,X               ; ( a x y addr -- a x y p )
        STA SYSAD
        LDA SHI,X
        STA SYSAD+1
        LDA SLO+3,X
        STA SYSR
        LDA SLO+2,X
        STA SYSR+1
        LDA SLO+1,X
        STA SYSR+2
        STX XSD
        JSR rt_sys
        LDX XSD
        LDA SYSR
        STA SLO+3,X
        LDA SYSR+1
        STA SLO+2,X
        LDA SYSR+2
        STA SLO+1,X
        LDA SYSR+3
        STA SLO,X
        LDA #0
        STA SHI+3,X
        STA SHI+2,X
        STA SHI+1,X
        STA SHI,X
        RTS
; ---------------- step 3: the FILE words (Forth 2012's FILE, a few) ----------------
;@ R/O L
w_ro:   DEX
        LDA #0
        STA SLO,X
        STA SHI,X
        RTS
;@ W/O L
w_wo:   DEX
        LDA #1
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ R/W L
w_rw:   DEX
        LDA #2
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ BIN L
w_bin:  LDA SLO,X
        ORA #4
        STA SLO,X
        RTS
;@ OPEN-FILE
w_openf: LDA #0                 ; ( c-addr u fam -- fileid ior ): R/O (a USR
        BEQ ffopen              ;  file too), W/O (as CREATE-FILE), R/W
;@ CREATE-FILE
w_creatf: LDA #$80              ;  (to append); BIN: a PRG
ffopen: STA FMOD
        STX DSP
        LDY #3                  ; a free FCB
fq1:    LDA FFLG,Y
        BPL fq2
        INY
        CPY #NFCB
        BNE fq1
        LDA #70                 ; (the drive's NO CHANNEL)
        BNE foerr
fq2:    STY FIX
        LDA SLO+2,X
        STA W
        LDA SHI+2,X
        STA W+1
        LDA SLO+1,X
        LDY SHI+1,X
        BEQ fq3
        LDA #16
fq3:    JSR fnget
        LDX DSP
        LDA SLO,X               ; the suffix: the mode twice, +1 BIN
        AND #3
        CMP #3
        BNE fq4
        LDA #2
fq4:    BIT FMOD                ; (CREATE-FILE: written)
        BPL fq5
        LDA #1
fq5:    ASL
        STA FSUF
        LDA SLO,X
        AND #4
        BEQ fq6
        INC FSUF
fq6:    LDA FSUF
        AND #$FE
        CMP #2
        BNE fq7
        JSR mkscr               ; W/O: the old one scratched first
        STA FONL
        JSR dcmd
fq7:    JSR open15
        LDA FSUF
        JSR mkname
        JSR fopen
        BCC fook
        LDA FSUF
        BNE foe
        LDA DSC
        CMP #64
        BNE foe
        LDA #6                  ; (R/O: then ,U)
        JSR mkname
        JSR fopen
        BCC fook
foe:    LDA DSC
foerr:  PHA
        JSR cl15q
        PLA
        LDX DSP
        INX
        STA SLO,X
        LDA #0
        STA SHI,X
        STA SLO+1,X
        STA SHI+1,X
        RTS
fook:   LDY FIX
        LDA #$80
        STA FFLG,Y
        INC FOPN
        JSR io_fast
        LDX DSP
        INX
        LDA R0
        STA SLO+1,X
        LDA R0+1
        STA SHI+1,X
        LDA #0
        STA SLO,X
        STA SHI,X
        RTS
;@ CLOSE-FILE
w_closef: JSR fidchk            ; ( fileid -- ior )
        BCS cfbad
        STX DSP
        LDY #FN_CLOSE
        JSR fdo
        LDY FIX
        LDA #0
        STA FFLG,Y
        DEC FOPN
        JSR cl15q
        LDX DSP
        LDA #0
        .byte $2C
cfbad:  LDA #61                 ; (the drive's FILE NOT OPEN)
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ READ-FILE
w_readf: LDA #0                 ; ( addr u fileid -- u2 ior )
        BEQ frd
;@ READ-LINE
w_readl: LDA #13                ; ( addr u fileid -- u2 flag ior ) its
frd:    STA FSTP                ;  RETURN not counted; flag 0 at the end
        LDA #0
        STA FU
        STA FU+1
        STA FFL
        STX DSP
        JSR fidchk
        BCC frd1
        LDA #61
        STA FIOR
        JMP frout
frd1:   LDA #0
        STA FIOR
        LDY FIX
        LDA FFLG,Y
        AND #$40
        BEQ frd0
        JMP frout
frd0:   LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
        LDA SLO+2,X
        PHA
        LDA SHI+2,X
        TAX
        PLA
        JSR fsetb
        LDY #FN_READ
        JSR fdo
        STX FU
        STY FU+1
        BCC frd2
        CMP #FE_EOF
        BEQ frd3
        STA FIOR
        JMP frout
frd3:   LDA #$C0                ; (its end: open, ended)
        LDY FIX
        STA FFLG,Y
frd2:   LDA FSTP
        BEQ frx
        LDA FU                  ; READ-LINE: nothing at the end: false
        ORA FU+1
        BNE frd4
        LDY FIX
        LDA FFLG,Y
        AND #$40
        BNE frx
frd4:   LDA FU
        ORA FU+1
        BEQ frd6
        LDX DSP                 ; the RETURN off
        SEC
        LDA SLO+2,X
        SBC #1
        STA W
        LDA SHI+2,X
        SBC #0
        STA W+1
        CLC
        LDA W
        ADC FU
        STA W
        LDA W+1
        ADC FU+1
        STA W+1
        LDY #0
        LDA (W),Y
        CMP #13
        BNE frd6
        LDA FU
        BNE frd5
        DEC FU+1
frd5:   DEC FU
frd6:   LDA #$FF
        STA FFL
frx:    JMP frout
;@ WRITE-FILE
w_writef: LDA #0                ; ( addr u fileid -- ior )
        BEQ fwr
;@ WRITE-LINE
w_writel: LDA #13               ; ( addr u fileid -- ior ) a RETURN after
fwr:    STA FSTP
        JSR fidchk
        BCS fwbad
        STX DSP
        LDA SLO+1,X
        STA N0
        LDA SHI+1,X
        STA N1
        LDA SLO+2,X
        PHA
        LDA SHI+2,X
        TAX
        PLA
        JSR fwrite
        BCS fwer
        LDA FSTP
        BEQ wrx9
        LDA #1
        STA N0
        LDA #0
        STA N1
        LDA #<crb
        LDX #>crb
        JSR fwrite
        BCS fwer
wrx9:    LDA #0
fwer:   LDX DSP
        .byte $2C
fwbad:  LDA #61
        INX
        INX
        STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ DELETE-FILE
w_delf: STX DSP                 ; ( c-addr u -- ior ) the drive's answer
        LDA SLO+1,X             ;  when 20 or more, else 0
        STA W
        LDA SHI+1,X
        STA W+1
        LDA SLO,X
        LDY SHI,X
        BEQ df1
        LDA #16
df1:    JSR fnget
        JSR mkscr
        STA FONL
        JSR dcmd
        JSR cl15q
        LDX DSP
        INX
        LDA DSC
        CMP #20
        BCS df2
        LDA #0
df2:    STA SLO,X
        LDA #0
        STA SHI,X
        RTS
;@ SAVE-SYSTEM
w_savsys: STX DSP               ; SAVE-SYSTEM NAME: $0801 up to HERE, a PRG
        JSR mkfnm               ;  that comes back to OK with the words
        LDA #0
        STA MKXT
        STA MKXT+1
        LDA #<syshd
        LDY #>syshd
        JMP ssys
;@ TURNKEY
w_turnk: STX DSP                ; TURNKEY NAME WORD: the same, WORD run at
        JSR mkfnm               ;  the start, then out (no OK)
        JSR mkword
        LDA #<prghd
        LDY #>prghd
ssys:   STA MKHD
        STY MKHD+1
        LDA DP
        STA DICT0
        STA MKTO
        LDA DP+1
        STA DICT0+1
        STA MKTO+1
        LDA LATEST
        STA LAT0
        LDA LATEST+1
        STA LAT0+1
        LDA #<boot
        LDY #>boot
        JSR mkfile
        JMP mkdone
;@ MAKE
w_make: STX DSP                 ; MAKE NAME WORD: the runtime and the words
        JSR mkfnm               ;  WORD reaches, a program (docs/languages/FORTH.md)
        JSR mkword
        LDA DP
        STA MKDP
        LDA DP+1
        STA MKDP+1
        JSR mkarr
        LDA MKXT                ; WORD: kept and called
        STA N0
        LDA MKXT+1
        STA N1
        JSR mkmark
        JSR mkph1
        JSR mkph2
        LDA MKBAD
        BEQ wmk1
        JMP abort
wmk1:   JSR mkrtg               ; (step 5) the runtime's groups it needs
        LDA #$80                ; counted first: the table's length, the
        STA MKCNT               ;  pieces' (MKTB: where the table will be)
        LDA #0
        STA MKTOT
        STA MKTOT+1
        JSR mkall
        LDA MKTOT
        STA MKTL
        LDA MKTOT+1
        STA MKTL+1
        LDA #0
        STA MKTOT
        STA MKTOT+1
        LDA #$80
        JSR mkall
        CLC
        LDA MKTOT
        ADC #<fixend
        STA MKTB
        LDA MKTOT+1
        ADC #>fixend
        STA MKTB+1
        LDA #0
        STA MKCNT
        LDA #<prghd
        STA MKHD
        LDA #>prghd
        STA MKHD+1
        LDA #<fixend
        STA MKTO
        LDA #>fixend
        STA MKTO+1
        LDA #<mkgo
        LDY #>mkgo
        JSR mkfile              ; the head, mkgo's part
        LDA #$80                ; the pieces, then the table
        JSR mkall
        LDA #0
        JSR mkall
mkdone: JSR mkclose
        LDA MKTOT
        LDX MKTOT+1
        JSR rt_pru
        JSR rt_prs
        .byte " BYTES",13,0
        LDX DSP
        RTS
;@ HELP
w_help: JSR rt_prs
        .byte " 2 3 + .  PRINTS 5   .S SHOWS THE STACK",13
        .byte " : SQ DUP * ;  SEE SQ  FORGET SQ  WORDS",13
        .byte " IF ELSE THEN  BEGIN UNTIL WHILE REPEAT",13
        .byte " 9 0 DO I . LOOP  ",46,34," HI",34,"  CREATE DOES>",13
        .byte " 5 CONSTANT FIVE  VARIABLE V  3 V ! V @",13
        .byte " HEX DECIMAL $FF %101  ( NOTE ) \ NOTE",13
        .byte " EDIT: 10 : SQ DUP * ;  (10: LINE NO.)",13
        .byte "  10 ALONE DELETES IT  LIST [A-B] RENUM",13
        .byte "  NEW  OK: BACK TO THE OK PROMPT",13
        .byte " RUN: THE SOURCE  DIR [*]  DRIVE 9",13
        .byte " LOAD ",34,"F",34,"  SAVE [",34,"F",34,"]  INCLUDE F (.FTH)",13
        .byte " BYE: BACK TO THE SHELL  RUN ",34,"PROGRAM",34,13
        .byte " CLS AT-XY COLOR INK PLOT TEXT SCREEN@",13
        .byte " AT-XY? COLOR? INK?: READ BACK",13
        .byte " KEY? GETKEY? JOY MOUSE K-F1 ... K-F8",13
        .byte " NOTE SOUND QUIET VOLUME VOICE WAVE SFX",13
        .byte " MS TIME&DATE TURBO RANDOM FREE DOS",34," DS",13
        .byte " R/O OPEN-FILE READ-LINE WRITE-LINE ...",13
        .byte " SAVE-SYSTEM F  TURNKEY F W  MAKE F W",13,0
        JMP keyhelp
;@END
;@IA

; the F keys (fkwait; fk4set: F4 EDIT, in the editor OK; F6 MAKE: step 4)
fkeys:  .word fk1,fk2,fk3,fk4,fk5,fk6,fk7,fk8
fk0:    .byte 0
fk1:    .byte "RUN",13,0
fk2:    .byte "DIR",13,0
fk3:    .byte "LIST",13,0
fk4:    .byte "EDIT",13,0
fk4o:   .byte "OK",13,0
fk5:    .byte "LOAD ",34,0
fk6:    .byte "MAKE",13,0
fk7:    .byte "HELP",13,0
fk8:    .byte "SAVE",13,0
.ifdef C128
shname: .byte "FORTH128"
.else
shname: .byte "FORTH.R64"
.endif
shname_end:
SHNLEN = shname_end-shname
iaend:
; variables (not in the zero page; not in the file)
        .bss
.ifndef C128
        .org $C000              ; (0.08: the editor's region, letter E; they
.endif                          ;  were below the dictionary: CAVE's room)
GLX:    .res 1
MKHD:   .res 2                ; (step 4) SAVE-SYSTEM's, TURNKEY's, MAKE's: the head,
MKTO:   .res 2                ;  the memory's end, the words (MKN), the entry's
MKN:    .res 2                ;  count, its word's end, kept ones new, called,
MKC:    .res 2                ;  an instruction's length, words refused, the
MKE:    .res 2                ;  file and its FCB, the bytes written, a
MKCH:   .res 1                ;  table entry
MKAR:   .res 1
MKLN:   .res 1
MKOP:   .res 1
ARGC0:  .res 1                  ; COUNT at the start
SXK:    .res 1                  ; (128) X kept: sput, SCREEN@, WORDS
MKBAD:  .res 1
MKFID:  .res 2
MKFIX:  .res 1
MKTOT:  .res 2
MKTE:   .res 4
MKCNT:  .res 1                ; (step 5) $80: mkw counts only
MKAR2:  .res 1
MKGS:   .res 2                ;  the groups' starts, their marks
MKMK:   .res 2
MKG:    .res 2                ;  a group, a counter
MKG2:   .res 2
MKDC:   .res 1                ;  its needs' count, the one at
MKDY:   .res 1
MKRN:   .res 1                ;  in a run, from
MKRS:   .res 2
ABRTV:  .res 2                ; (step 4) after an error: reset, or a made program's end
DEFN:   .res 1                ; 1: a word being defined (OLDDP, OLDLAT: before it)
OLDDP:  .res 2
OLDLAT: .res 2
SGN:    .res 1
SGN2:   .res 1
CURXT:  .res 2                ; (step 2) the word being defined: its code (RECURSE)
CDEP:   .res 1                ;  the control words open in it
LDEP:   .res 1                ;  DOs open in it
LVCH:   .res 2                ;  the innermost loop's LEAVEs (their JMPs chained)
EDM:    .res 1                ; $80: the editor's prompt (EDIT), 0: OK
SRUN:   .res 1                ; $80: RUN interprets the source (RUNL its line)
RUNL:   .res 2
RUNP:   .res 2                ;  the next line
RMKF:   .res 1                ; 1: RUN's mark: the dictionary before the source
RMDP:   .res 2
RMLAT:  .res 2
INCF:   .res 1                ; INCLUDE's files open (0-3), each level's:
ITOIN:  .res 3                ;  the line it came from (its >IN, its text),
ISAV:   .res 267
ILINE:  .res 6                ;  the line read, the name
INLEN:  .res 3
FCBS:   .res 112          ; (step 3) the FCBs: INCLUDE's, the FILE words'
FFLG:   .res NFCB             ;  bit 7 open, bit 6 the end read
FOPN:   .res 1                ;  the FILE words' files open
FIX:    .res 1                ;  the FCB worked on
FSUF:   .res 1                ;  the name's suffix (sfxt)
FONL:   .res 1                ;  OPNBUF's length
FSTP:   .res 1                ;  the stop byte: READ-LINE 13, READ-FILE 0
FMOD:   .res 1                ;  : CREATE-FILE
FU:     .res 2                ;  READ-FILE's and READ-LINE's results
FFL:    .res 1
FIOR:   .res 1
DCY:    .res 1
XSD:    .res 1                ; X kept (the sound, the drive's commands, SYS)
SRCV:   .res 2                ; the source's start (a page: SRCV is 0)
GRSV:   .res 12               ; grow's and gsrc's: N0-N7 kept, X, Y
GRX:    .res 1
GRY:    .res 1
GD:     .res 2                ;  the pages moved, the page copied, the new start
GP:     .res 1
GTMP:   .res 1
; (FW_OLD, FWM, FWS, FWC, the IRQ's: in the runtime's, fthbuild.py)
SNDF:   .res 1                ; xdos64's sound: 0 not looked for, 1 there,  not
RNDS:   .res 2                ; RANDOM's
ACM:    .res 1                ; ACCEPT's: the most, how many, X
ACN:    .res 1
ACX:    .res 1
SEEH:   .res 2                ; SEE: the header, the code, its end, flags
SEEX:   .res 2
SEEE:   .res 2
SEEF:   .res 1
SEEPR:  .res 1                ;  $80: shown (the second pass)
SEEN:   .res 1
SEEXS:  .res 1
NFT:    .res 1                ;  forward targets (THEN), backward (BEGIN)
NBT:    .res 1
FT:     .res 16
BT:     .res 16
BESTL:  .res 1
BRKF:   .res 1
PBRK:   .res 1
BESTH:  .res 2
; editor.asm's (its editor's routines)
CSP:    .res 1
LNUM:   .res 2
TLEN:   .res 1
MVN:    .res 1
LISTLO: .res 2
LISTHI: .res 2
LLY:    .res 1
FNLEN:  .res 1
FNAME:  .res 20
CURLEN: .res 1                ; the file worked on (setcur)
CURDEV: .res 1
CURNM:  .res 16
CHGD:   .res 1                ; 1: the source changed since LOAD or SAVE
CUREND:
SVDEV:  .res 1
DEV:    .res 1
RUNF:   .res 1
GAD:    .res 1
GAT:    .res 1
EXTF:   .res 1
MKL:    .res 1
MKX:    .res 1
UTRY:   .res 1
DSC:    .res 1
C15:    .res 1
DSY:    .res 1
DSCH:   .res 1
DSST:   .res 1
LCH:    .res 1
LST:    .res 1
CUTN:   .res 1
PGN:    .res 2                  ; pgstep (comp.asm)
PGX:    .res 1
PGY:    .res 1
CUTF:   .res 1
ZERN:   .res 1
STBUF:  .res 42
.ifdef C128
PAD:    .res 90               ; S" and WORD's
kernend:
.else
varend:
        .org iaend
PAD:    .res 90               ; S" and WORD's: below the dictionary (what FIND
kernend:                      ;  gives back for no word is under every word)
.endif
; ... and in the page above the source, up to SHKEEP (0.08: room for programs)
        .org SRCTOP
INAME:  .res 48
NBUF:   .res 17               ; a number's digits (pconv)
NAMEB:  .res 32               ; EDIT NAME's name
OPNBUF: .res 24
topend:
