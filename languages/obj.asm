; ===================================================================
; A program in parts, each compiled once (docs/languages/PARTS.md): what
; stays in the compiler. incl.asm's, put in behind it.
; ===================================================================
; The files the program includes behind its END are parts: whole routines,
; compiled on their own to NAME.OBJ and put together by the linker. What
; that takes comes from FORTRAN.LIB (the C128: bank 1) when it is wanted:
; objmake.asm (SEG1: makes the .OBJ files) and objlink.asm (SEG2). Without
; the library all is compiled as one program, as INCLUDE alone does it.
; PMODE: 0 as one program, 1 a part, 2 the main file of a program in parts.
OBMAX  = 12                     ; the parts, at most
OBCM   = 5                      ; COMMON's blocks in them
PVTOP  = $9FFF+1                ; a part's variables while it is compiled; above, COMMON's blocks
PVH    = $A0
LIBLFN = 14
LIBMAX = 24                     ; the folder's name, at most
.ifdef FREAL
PBH    = >CXTOP+255             ; where a part is compiled (its page)
MKTOP  = $9FFF+1                ; a made program's variables end here
.else
PBH    = >OBJ+255
MKTOP  = $C000
.endif
; RUN (A 0) or MAKE (1) begins. C set: an error was said
obgo:   STA OBWHAT
        LDX #0                  ; MAKE "NAME" /A: all anew
        LDA TOK
        CMP #'/'
        BNE obg1
        INX
obg1:   STX OBALL
        LDA #0
        STA PMODE
        STA OBNP
        STA INPART
.ifdef FBANK1
        JSR s1out
.endif
        JSR obfirst
        JSR obnext
        BCC obg9
        LDY #0
        JSR obseg
        BCS obg8                ; (no library)
        JMP SEG1
obg8:   CLC
obg9:   RTS
; the program is compiled: RUN's parts to it. MAKE's: all to the disk (MAKE is
; over then)
oblink: LDA PMODE
        BEQ obg8
        LDA CP+1                ; (the linker's place: free?)
        CMP #SEG2H
        BCC obl2
        JMP oom
obl2:   LDY #2
        JSR obseg
        BCS obl1
        JMP SEG2
obl1:   JSR cerr
        .byte "NO FORTRAN.LIB",0
; the next part from LP on: C set, its name the token, LP its line; obadv: to
; the line behind it. OBU: in a routine (an INCLUDE there is text)
obfirst:
.ifdef FBANK1
        LDA #<SRC1
        LDX #>SRC1
.else
        LDA #<SRC
        LDX #>SRC
.endif
        STA LP
        STX LP+1
        LDA #1
        STA OBU
        RTS
obline:
.ifdef FBANK1
        JSR s1line
        LDA FLBUF+1
        STA CURLINE
        LDA FLBUF+2
        STA CURLINE+1
        LDA #<FLBUF+3
        STA TP
        LDA #>FLBUF+3
        STA TP+1
        LDA FLBUF
        RTS
.else
        JMP lpline
.endif
obadv:
.ifdef FBANK1
        JSR s1line
        CLC
        LDA LP
        ADC FLBUF
        STA LP
        BCC oba9
        INC LP+1
oba9:   RTS
.else
        JMP lpnext
.endif
obnext: JSR obline
        BEQ obg8
        JSR next
        LDA TOK
        CMP #T_NUM
        BNE obn1
        JSR next
obn1:   LDA TOK
        BEQ obn8
        CMP #'*'
        BEQ obn8
        CMP #T_ID
        BNE obn7
        LDA NAME                ; (a comment)
        CMP #'C'
        BNE obn2
        LDA NAME+1
        BEQ obn8
obn2:   LDA #<s_end
        LDX #>s_end
        JSR chkname
        BCC obn3
        JSR next
        LDA TOK                 ; (END IF, END DO)
        BNE obn7
        STA OBU
        BEQ obn8
obn3:   LDA #<s_incl
        LDX #>s_incl
        JSR chkname
        BCC obn7
        LDA OBU
        BNE obn8
        JSR next
        LDA TOK
        CMP #T_STR
        BNE obn8
        SEC
        RTS
obn7:   LDA #1
        STA OBU
obn8:   JSR obadv
        JMP obnext
; ---------------- the library: its piece Y (0 and 1, or 2) to its place; C set: none ----------------
.ifdef FBANK1
obseg:  STY OBS
        TYA
        PHA
        JSR fzinit
        PLA
        TAY
        LDA obsgl,Y             ; (build.py: bank 1, below HELP's text)
        STA FZS+1
        LDA obsgh,Y
        STA FZD+1
        LDA obsgn,Y
        STA FZC+1
        LDA #0
        STA FZS
        STA FZD
        STA FZC
        LDA #$7F                ; (bank 1's RAM, all of it)
        LDX #CR_RAM0
        SEI
        JSR b1copy
        CLI
        LDX OBS                 ; its sum: a BASIC 7 program may have written there
        LDA obsgh,X
        STA Z0+1
        LDY #0
        STY Z0
        LDA obsgn,X
        TAX
        TYA
obs1:   CLC
        ADC (Z0),Y
        ADC #0
        INY
        BNE obs1
        INC Z0+1
        DEX
        BNE obs1
        LDX OBS
        CMP obsgs,X
        BEQ obs2
        SEC
        RTS
obs2:   TXA                     ; (the first: the second with it)
        BNE obs3
        LDY #1
        BNE obseg
obs3:   CLC
        RTS
obsgs:  .byte 0,0,0               ; (build.py)
obsgl:  .byte LIBBH,LIBBH+2,LIBBH+SEG1N+2
obsgh:  .byte OBXH,SEG1H,SEG2H
obsgn:  .byte 2,SEG1N,SEG2N
.else
; in the folder FORTRAN was started from (pcwhere), then there as the drive is
; now, then on the drive in use
obseg:  STY OBS
        LDA #0
        STA OBT
        JSR io_slow
obs1:   LDX LIBDEV
        LDA OBT
        CMP #2
        BCC obs2
        LDX DEV
obs2:   LDA #LIBLFN
        TAY
        JSR SETLFS
        LDA OBT
        BEQ obs3
        LDA LIBLEN
obs3:   PHA
        CLC
        ADC #<LIBNAM
        TAX
        LDA #0
        ADC #>LIBNAM
        TAY
        PLA
        STA ESY
        SEC
        LDA LIBLEN
        SBC ESY
        CLC
        ADC #11
        JSR SETNAM
        LDA #0
        STA STATUS
        JSR OPEN
        BCS obs5
        LDX #LIBLFN
        JSR CHKIN
        BCS obs5
        LDY #0                  ; its mark: FORTRAN's own, of this version
obs4:   STY ESY
        JSR CHRIN
        LDY ESY
        CMP obid,Y
        BNE obs5
        INY
        CPY #4
        BNE obs4
        LDX OBS
        BEQ obs6
        LDX #SEG1N+2            ; past the first two
obs4a:  JSR CHRIN
        INY
        CPY #4
        BNE obs4a
        DEX
        BNE obs4a
        BEQ obs6
obs5:   JSR obscl
        INC OBT
        LDA OBT
        CMP #3
        BCC obs1
        JMP io_fast             ; (C set)
obs6:   LDY OBS
        LDA obsgh,Y
        STA Z0+1
        LDX obsgn,Y
        LDY #0
        STY Z0
obs7:   STY ESY
        JSR CHRIN
        LDY ESY
        STA (Z0),Y
        INY
        BNE obs7
        INC Z0+1
        DEX
        BNE obs7
        LDA OBS                 ; (the first: the second with it)
        BNE obs8
        INC OBS
        BNE obs6
obs8:   JSR obscl
        JSR io_fast
        CLC
        RTS
obscl:  JSR CLRCHN
        LDA #LIBLFN
        JMP CLOSE
obsgh:  .byte OBXH,SEG1H,SEG2H
obsgn:  .byte 2,SEG1N,SEG2N
.endif
obid:   .byte "FL",0,0          ; (the last two: this compiler's sum, build.py)
; FNAME: NAME.FOR -> NAME.OBJ
obname: LDX #0
obm1:   CPX FNLEN
        BEQ obm2
        LDA FNAME,X
        CMP #'.'
        BEQ obm2
        INX
        BNE obm1
obm2:   CPX #13
        BCC obm3
        LDX #12
obm3:   LDY #0
obm4:   LDA obext,Y
        STA FNAME,X
        INX
        INY
        CPY #4
        BNE obm4
        STX FNLEN
        RTS
obext:  .byte ".OBJ"
; SAVE: what was compiled of the file is out of date
obsave: JSR obname
        JSR mkscr
        JMP dstatus
; ---------------- the compiler's hooks ----------------
; COMPILING ...
cmsg:   LDA PMODE
        LSR
        BCS obh1
        JSR rt_prs
        .byte "COMPILING...",0
obh9:   RTS
obh1:   JMP OBXC+15
; the rest of them is in the library (objstay.asm), called in parts only
obbase: LDA PMODE
        BEQ obh9
        JMP OBXC+6
obtail: LDA PMODE
        BNE obh2
        LDA DSZ
        LDX DSZ+1
        JMP ejmp
obh2:   JMP OBXC+9
