; ===================================================================
; RUN64 APL, part 4: the session, its ) commands, the font, MAKE
; ===================================================================
; a function in braces given a name: NAME<-{...}
mkfnarr: JSR tkat
        JSR tkinfo
        LDA #2
        STA NT
        LDA #1
        STA NR
        LDA TKA
        STA ND0
        LDA #0
        STA ND0+1
        STA ND1
        STA ND1+1
        JSR newarr
        JSR datav
        LDY #0
mfa1:   CPY TKA
        BEQ mfa2
        LDA (XT),Y
        STA (EP),Y
        INY
        BNE mfa1
mfa2:   INC TI
        RTS
; the error channel: closed only when not loading a workspace
errchn: JSR CLRCHN
        LDA LOADING
        BNE ec9
        JSR rt_fclall           ; (closed as they should be: a file written is kept)
ec9:    RTS

; ---------------- the font: the ROM's, APL's symbols put in ----------------
FONT = $3800
fontinit: JSR mksymix
        PHP
        SEI
.ifdef C128
        LDA MMU_CR              ; (C128: the MMU's bit 0, the character
        PHA                     ;  ROM at $D000 instead of the I/O)
        LDA #$0F
        STA MMU_CR
.else
        LDA $01
        PHA
        AND #$FB                ; the character ROM in at $D000
        STA $01
.endif
        LDA #<$D000
        STA MS
        LDA #>$D000
        STA MS+1
        LDA #<FONT
        STA MD
        LDA #>FONT
        STA MD+1
        LDX #4
        LDY #0
fo1:    LDA (MS),Y
        STA (MD),Y
        INY
        BNE fo1
        INC MS+1
        INC MD+1
        DEX
        BNE fo1
        PLA
.ifdef C128
        STA MMU_CR
.else
        STA $01
.endif
        PLP
        LDA #<glyphs            ; the symbols: a code, 8 rows; $FF ends
        STA MS
        LDA #>glyphs
        STA MS+1
fo2:    LDY #0
        LDA (MS),Y
        CMP #$FF
        BEQ fo4
        STA MD
        LDA #0
        STA MD+1
        ASL MD
        ROL MD+1
        ASL MD
        ROL MD+1
        ASL MD
        ROL MD+1
        CLC
        LDA MD+1
        ADC #>FONT
        STA MD+1
fo3:    INY
        LDA (MS),Y
        DEY
        STA (MD),Y
        INY
        CPY #8
        BNE fo3
        CLC
        LDA MS
        ADC #9
        STA MS
        BCC fo2
        INC MS+1
        JMP fo2
fo4:    LDY #0                  ; the reversed half
fo5:    LDA FONT,Y
        EOR #$FF
        STA FONT+$400,Y
        LDA FONT+$100,Y
        EOR #$FF
        STA FONT+$500,Y
        LDA FONT+$200,Y
        EOR #$FF
        STA FONT+$600,Y
        LDA FONT+$300,Y
        EOR #$FF
        STA FONT+$700,Y
        INY
        BNE fo5
.ifdef C128
        BIT qu_80               ; (C128, 0.16: on 80 columns into the VDC's
        BPL fo40                ;  character RAM, both sets)
        JSR vdcfont
fo40:   LDA VM1                 ; (C128: the editor's IRQ sets $D018 from VM1)
        AND #$F1
        ORA #$0E
        STA VM1
.else
        LDA $D018
.endif
        AND #$F1
        ORA #$0E                ; characters from $3800
        STA $D018
        LDA #$80                ; SHIFT + C= does not change the set
        STA MODE
        RTS
.ifdef C128
; vdcfont: the font (FONT, 256 characters of 8 bytes) to the VDC's
; character RAM: its two sets, 16 bytes a character (the 8 rows below
; blank), from the address in register 28
FONTE = FONT+$800
vdcfont: LDX #28
        JSR vdc_get
        AND #%11100000          ; (its bits 7-5)
        STA PTR+1
        LDA #0
        STA PTR
        JSR vdc_at
        LDA #2
        STA MD+1                ; the two sets
vf1:    LDA #<FONT
        STA MS
        LDA #>FONT
        STA MS+1
vf2:    LDY #0
        LDX #31
vf3:    LDA (MS),Y
        JSR vdc_set
        INY
        CPY #8
        BNE vf3
        LDA #0
vf4:    JSR vdc_set
        INY
        CPY #16
        BNE vf4
        CLC
        LDA MS
        ADC #8
        STA MS
        BCC vf2
        INC MS+1
        LDA MS+1
        CMP #>FONTE
        BNE vf2
        DEC MD+1
        BNE vf1
        LDA #$80                ; (sys_quit puts the ROM's back)
        STA qu_font
        RTS
.endif
; BASIC's ROM out, the RAM under it ours (KERNAL and I/O stay in; nothing
; here calls BASIC). sys_quit and a made program's end put R6510 back; so
; does RUN/STOP + RESTORE (the KERNAL's NMI calls IOINIT).
basout:
.ifndef C128                    ; (C128: sys_init chose the MMU's configuration)
        LDA R6510
        AND #$FE
        STA R6510
        RTS
.else
        JMP farinit             ; (C128: bank 1's copy loop in the zero page)
.endif
; the ROM's font back (the screen's text stays)
fontoff:
.ifdef C128
        LDA qu_vm1
        STA VM1
        JSR vdcback             ; (80 columns: the VDC's sets from the ROM)
.endif
        LDA qu_vic+2
        STA $D018
        LDA qu_mode
        STA MODE
        RTS

; ---------------- the session ----------------
cold:   JSR basout
        LDA #<warm
        STA entry+1
        LDA #>warm
        STA entry+2
        LDA FA
        CMP #8
        BCS co1
        LDA #8
co1:    STA DEV
        STA SHSELF
        LDA #<nmrepl            ; (0.15) RUN/STOP + RESTORE: running: the
        STA NMIGO               ;  session; at its prompt: )OFF
        LDA #>nmrepl
        STA NMIGO+1
        LDA #<nmleave
        STA NMIQUIT
        LDA #>nmleave
        STA NMIQUIT+1
        LDA #$80
        STA NMIRUN
        LDA #0
        STA C15
        STA FNLEN
        STA WSNL
        STA WSCH                ; 1: changed since )LOAD or )SAVE (nmleave)
        STA RUNF
        STA LXOFF
        JSR wsclear
        JSR shstart             ; KEEP: back from a program we ran?
        CMP #1
        BNE co2
        JSR shback              ; the workspace kept, if it is whole
        JSR seedrnd
        JSR fontinit
        JSR shend
        JMP mready
co2:    JSR getargs
        JSR seedrnd
        JSR fontinit
        LDA #147
        JSR CHROUT
        JSR rt_prs
.ifdef C128
        .byte 13,"      **** RUN64 APL128 V0.25 ****",13,13,0
.else
        .byte 13,"        **** RUN64 APL V0.25 ****",13,13,0
.endif
        JSR wsfree
        JSR rt_prs
.ifdef C128
        .byte "  A TOY APL FOR THE C128",13
.else
        .byte "  A TOY APL FOR THE C64",13
.endif
        .byte "  TYPE )HELP FOR HELP, )KEYS FOR KEYS",13,0
        JSR keyhelp
        LDA FNLEN
        BEQ mready
        LDA RUNF                ; NAME alone: loaded; /R: its QUAD-LX run too
        EOR #1
        STA LXOFF
        JSR coload
        LDA #0
        STA LXOFF
        JMP mready
coload: TSX                     ; (an error comes back from here: the mark below its
        STX CSP                 ;  return, or APL ended in BASIC when the file was not there)
        JMP wsload
warm:   JSR sys_init
        JSR basout
        JSR fontinit
mready: LDA #0
        STA LOADING
        STA ESP
mloop:  JSR io_fast              ; (0.17) the speed back after a command
        JSR rt_prs
        .byte "      ",0
        LDA #0
        STA NMIRUN
        JSR getline
        LDA #$80
        STA NMIRUN
        LDY #0
ml1:    LDA IBUF,Y
        CMP #32
        BNE ml2
        INY
        BNE ml1
ml2:    CMP #')'
        BNE ml3
        INY
        STY CMDP
        JSR docmd
        JMP mloop
ml3:    JSR barefn              ; (0.18) a function's name alone
        BCS mloop               ;  its definition, as )LIST NAME
        LDA #<IBUF
        STA XT
        LDA #>IBUF
        STA XT+1
        LDA GLEN
        STA XL
        JSR execline
        JSR CLRCHN
        JMP mloop
; barefn: IBUF from Y a function's name alone (spaces after): C set, its
; NAME<-{TEXT} printed (wrsym), a line to edit in place and enter again
; (the user, 0.18: "typing a function name returns syntax error.")
barefn: STY CMDA
        LDX #0
bf1:    LDA IBUF,Y
        BEQ bf2
        CMP #32
        BEQ bf2
        INX
        INY
        BNE bf1
bf2:    LDA IBUF,Y              ; nothing but spaces after it
        BEQ bf3
        CMP #32
        BNE bfno
        INY
        BNE bf2
bf3:    TXA
        BEQ bfno
        JSR lsname
        BCC bfno
        JSR symval
        LDY #0
        LDA (Z0),Y
        CMP #2
        BNE bfno
        JSR wrsym
        SEC
        RTS
bfno:   CLC
        RTS
; lsname: the name of X characters at IBUF+CMDA found: C set, SYMI
lsname: STX NL
        CLC
        LDA #<IBUF
        ADC CMDA
        STA NP
        LDA #>IBUF
        ADC #0
        STA NP+1
        JMP findsym
seedrnd: LDA TIME+2
        ORA #1
        STA SEED
        LDA TIME+1
        STA SEED+1
        RTS
nmrepl: LDX qu_sp
        TXS
        LDA #0
        STA FRM
        STA SPP
        STA SPP+1
        STA DEPTH
        STA LOCBASE
        JSR droplocals
        JSR basout
        JSR fontinit
        JMP mready
getline: JSR edwait             ; (0.80) the line typed (RUN/STOP: the sounds off)
        LDX #0
gl1:    STX GLX
        JSR CHRIN
        LDX GLX
        CMP #13
        BEQ gl2
        CPX #88
        BCS gl1
        STA IBUF,X
        INX
        JMP gl1
gl2:
        LDA #13                 ; the KERNAL does not echo RETURN (BASIC prints it)
        JSR CHROUT
        LDA #0
        STA IBUF,X
        STX GLEN
        RTS
wsclear: LDA #0
        STA SYMN
        STA ESP                 ; (a file loaded at the start: before mready)
        STA DEPTH
        STA LOCBASE
        LDA #<VBASE
        STA VTOP
        LDA #>VBASE
        STA VTOP+1
.ifdef C128
        LDA #<FBASE
        STA FVTOP
        LDA #>FBASE
        STA FVTOP+1
.endif
        RTS

; ) commands: the word, then its name (quoted or not) in FNAME
docmd:  TSX
        STX CSP
        LDY CMDP
        LDX #0
dc1:    LDA IBUF,Y
        CMP #65
        BCC dc2
        CMP #91
        BCS dc2
        CPX #8
        BCS dc1a
        STA CMDW,X
        INX
dc1a:   INY
        BNE dc1
dc2:    LDA #0
        STA CMDW,X
        STY CMDP
        JSR cmdarg
        LDA #<cmdtab
        STA Z0
        LDA #>cmdtab
        STA Z0+1
dc3:    LDY #0
        LDA (Z0),Y
        BEQ dcbad
dc4:    LDA (Z0),Y
        CMP CMDW,Y
        BNE dc5
        CMP #0
        BEQ dc6
        INY
        BNE dc4
dc5:    LDA (Z0),Y              ; the next entry
        BEQ dc5a
        INY
        BNE dc5
dc5a:   TYA
        CLC
        ADC #3
        ADC Z0
        STA Z0
        BCC dc3
        INC Z0+1
        JMP dc3
dc6:    INY
        LDA (Z0),Y
        STA JV
        INY
        LDA (Z0),Y
        STA JV+1
        JMP (JV)
cmdok:  CLC
        RTS
dcbad:  JSR rt_prs
        .byte "INCORRECT COMMAND",13,0
        RTS
cmdtab: .byte "OFF",0
        .word c_off
        .byte "BYE",0
        .word c_off
        .byte "EXIT",0
        .word c_off
        .byte "QUIT",0
        .word c_off
        .byte "RUN",0
        .word c_run
        .byte "CLEAR",0
        .word c_clear
        .byte "WSID",0
        .word c_wsid
        .byte "VARS",0
        .word c_vars
        .byte "FNS",0
        .word c_fns
        .byte "ERASE",0
        .word c_erase
        .byte "SAVE",0
        .word c_save
        .byte "LOAD",0
        .word c_load
        .byte "DIR",0
        .word c_dir
        .byte "DRIVE",0
        .word c_drive
        .byte "HELP",0
        .word c_help
        .byte "KEYS",0
        .word c_keys
        .byte "MAKE",0
        .word c_make
        .byte "LIST",0          ; (0.18, the user: "add a )LIST command
        .word c_list            ;  to APL")
        .byte 0
; the argument: a name, maybe quoted
cmdarg: LDY CMDP
        LDX #0
ca1:    LDA IBUF,Y
        CMP #32
        BNE ca2
        INY
        BNE ca1
ca2:    STY CMDA
        CMP #34
        BNE ca5
        INY
ca3:    LDA IBUF,Y
        BEQ ca8
        CMP #34
        BEQ ca8
        CPX #16
        BCS ca4
        STA FNAME,X
        INX
ca4:    INY
        BNE ca3
ca5:    LDA IBUF,Y
        BEQ ca8
        CMP #32
        BEQ ca8
        CPX #16
        BCS ca6
        STA FNAME,X
        INX
ca6:    INY
        BNE ca5
ca8:    STX FNLEN
        RTS
needname: LDA FNLEN
        BNE nn9
        PLA
        PLA
        JSR rt_prs
        .byte "A NAME, PLEASE",13,0
nn9:    RTS

c_off:  JMP shquit
; )RUN: the workspace's QUAD-LX; )RUN NAME: the program NAME, then back
c_run:  LDA FNLEN
        BEQ crn1
        JMP shrun
crn1:   JSR runlx
        BCC crn9
        JSR rt_prs
        .byte "NO ",C_QUAD,"LX: NOTHING TO RUN",13,0
crn9:   RTS
c_clear: JSR wsclear             ; )CLEAR NAME: also the workspace's name
        LDA #0
        STA WSNL
        STA WSCH
        LDA FNLEN
        BEQ ccl1
        JSR addext
        JSR wsname
ccl1:   JSR rt_prs
        .byte "CLEAR WS",13,0
; the workspace's bytes free, as BASIC shows them: VEND-1 less its top
wsfree: JSR rt_prs
        .byte "  ",0
        JSR wafree
        JSR rt_pru
        JSR rt_prs
        .byte " WORKSPACE BYTES FREE",13,0
        RTS
wafree:
.ifdef C128                     ; (C128: the data's room, in bank 1)
        JSR fcompact
        SEC
        LDA #<FEND
        SBC FVTOP
        PHA
        LDA #>FEND
        SBC FVTOP+1
        TAX
        PLA
        RTS
.else
        CLC                     ; (QUAD-WA too) -> A/X
        LDA #<VEND
        SBC VTOP
        PHA
        LDA #>VEND
        SBC VTOP+1
        TAX
        PLA
        RTS
.endif
c_vars: LDA #0
        BEQ cv0
c_fns:  LDA #2
cv0:    STA CVK
        LDA #0
        STA SYMI
        STA CVN
cv1:    LDA SYMI
        CMP SYMN
        BEQ cv9
        JSR symptr
        JSR symval
        LDY #0
        LDA (Z0),Y
        CMP #2
        BEQ cv2
        LDA #0
cv2:    CMP CVK
        BNE cv4
        JSR prname
        LDA #32
        JSR CHROUT
        INC CVN
cv4:    INC SYMI
        JMP cv1
cv9:    LDA CVN
        BEQ cv9a
        LDA #13
        JSR CHROUT
cv9a:   RTS
symval: LDY #16                 ; SYMP's array -> Z0
        LDA (SYMP),Y
        STA Z0
        INY
        LDA (SYMP),Y
        STA Z0+1
.ifdef C128
        INY                     ; in bank 1: a copy at the arena's start
        LDA (SYMP),Y            ;  (only between lines)
        CMP #2
        BCC svl9
        LDA #<ARENA
        STA TTOP
        LDA #>ARENA
        STA TTOP+1
        LDA Z0
        STA AV
        LDA Z0+1
        STA AV+1
        JSR farget
        LDA AV
        STA Z0
        LDA AV+1
        STA Z0+1
svl9:
.endif
        RTS
prname: LDY #0                  ; SYMP's name
        LDA (SYMP),Y
        STA PNL
pn_1:   CPY PNL
        BEQ pn_9
        INY
        LDA (SYMP),Y
        STY PNY
        JSR CHROUT
        LDY PNY
        JMP pn_1
pn_9:   RTS
; ERASE A B C
; )LIST: every name as NAME<-VALUE lines (as )SAVE writes them, so each
; can be edited in place and entered again); )LIST A B: those names
c_list: LDY CMDA
        LDA IBUF,Y
        BEQ cli1
        LDA #1
        .byte $2C               ; (BIT: past the LDA)
c_erase: LDA #0
        STA LSTF
        LDY CMDA
cer1:    LDA IBUF,Y
        BEQ cer9
        CMP #32
        BNE cer2
        INY
        BNE cer1
cer2:    STY CMDA
        LDX #0
cer3:    LDA IBUF,Y
        BEQ cer4
        CMP #32
        BEQ cer4
        INX
        INY
        BNE cer3
cer4:    STY CMDP
        JSR lsname
        BCC cer5
        LDA LSTF
        BNE cer4a
        JSR erasesym
        LDA #1
        STA WSCH
        JMP cer6
cer4a:   JSR wrsym
        JMP cer6
cer5:    JSR rt_prs
        .byte "NOT FOUND",13,0
cer6:    LDY CMDP
        JMP cer1
cer9:    RTS
cli1:   LDA #0                  ; )LIST alone: all
        STA SYMI
cli2:   LDA SYMI
        CMP SYMN
        BEQ cer9
        JSR wrsym
        INC SYMI
        JMP cli2
c_drive: LDA #0
        STA GAD
        LDX #0
cdr1:   CPX FNLEN
        BEQ cdr2
        LDA FNAME,X
        SEC
        SBC #48
        BCC cdr2
        CMP #10
        BCS cdr2
        PHA
        LDA GAD
        ASL
        STA GAT
        ASL
        ASL
        CLC
        ADC GAT
        STA GAD
        PLA
        CLC
        ADC GAD
        STA GAD
        INX
        JMP cdr1
cdr2:   LDA GAD
        CMP #8
        BCC cdr3
        CMP #31
        BCS cdr3
        STA DEV
cdr3:   JSR rt_prs
        .byte "DRIVE",0
        LDA DEV
        LDX #0
        JSR rt_pri
        LDA #13
        JMP CHROUT

; ---------------- the listing scrolled (0.20, 0.21) ----------------
; edscrl: editor.asm's edwait gives it a key (A; C clear: done with). The
; user: "some c64 programs, especially monitors have a feature where one
; can "scroll" the listing by using CRSR up/down when on the top or bottom
; screen line." APL has no line numbers: a line is a name's, as )LIST
; prints it, and a row is ours when a line begins there with a name and
; its arrow (NAME<-...). CRSR up on the top row brings in the name before
; the first one on the screen, down on the bottom row the one after the
; last; none there: the last name, the first. (0.21, as FORTRAN's 0.23;
; the user on a long line's lost row: "Fix it") a name's rows are counted
; first (acount), made, then its lines printed in them (C64: AUTODN off);
; the screen kept full (lines after it fill the room) and whole (a line's
; first row left at the bottom: the name before brought in too); past the
; last name CRSR down scrolls empty rows in; C= + CRSR down: the bottom
; row, C= + CRSR right: the line's end (editor.asm's edend)
SKEY = $2B                      ; (zero page $2B-$2F: BASIC's, unused here)
SCOL = $2C
SROW = $2D
SPEND = $2E
SDIR = $2F                      ; +1 down, -1 up: the next name's step
EDK = SKEY                      ; (edend's: the key, a row, its rows, a width)
EDR = SROW
EDN = SPEND
EDG = SDIR
qxno:   LDA SKEY                ; (C set: not ours, A kept for the echo)
        SEC
        RTS
edscrl: STA SKEY
        SEC
        SBC #$89                ; C= + F1, F3, F5, F7 (fkwait's: $89-$8C)
        CMP #4
        BCS qxpl
        JSR edpage
        JMP inmark              ; (C= + HOME: editor.asm)
qxpl:   SEC
        JSR PLOT                ; X the row, Y the column
        STY SCOL
        LDA QTSW
        ORA INSRT
        BNE qxno
qxc:    LDA SHFLAG              ; (0.21) C= held: the user's "a key
        AND #2                  ;  combination to quickly go to the bottom
        BEQ qx0                 ;  line, perhaps C=DOWN? C=RIGHT could mean
        LDA SKEY                ;  end of line." (the KERNAL's C= + CRSR
        AND #$7F                ;  keys are SHIFT's: $91, $9D)
        CMP #29
        BNE qxc1
        JMP edend
qxc1:   CMP #17
        BNE qx0
        LDX #24                 ; C= + CRSR down: the bottom row, column 0
        LDY #0
        JMP qs8a
qx0:    LDY #1
        LDA SKEY
        CMP #17                 ; CRSR down: on the bottom row
        BNE qx1
        CPX #24
        BEQ qx2
qx1:    LDY #$FF
        CMP #145                ; CRSR up: on the top row
        BNE qxno
        TXA
        BNE qxno
qx2:    STY SDIR
qx3:    JSR aprow               ; the name of the row nearest the edge
        BCS qx5
        TXA                     ;  (rows towards the other edge)
        SEC
        SBC SDIR
        TAX
        CPX #25
        BCC qx3
        LDA SYMN                ; none: the last (up), the first (down)
        BIT SDIR
        BMI qx4
        LDA #$FF
qx4:    STA SYMI
qx5:    CLC
        LDA SYMI
        ADC SDIR
        STA SYMI
        BIT SDIR
        BPL qd0
        JMP qu0
qd0:    LDA #25                 ; down: no free row at the bottom yet
        STA SFREE
        STA SCUR
        LDA SYMI
        CMP SYMN
        BCC qd1
        LDA #1                  ; (0.21) past the last, the user: "it should
        STA SN                  ;  continue scrolling up empty lines": a row
        BNE qd2                 ;  made, empty, the cursor on it
qd1:    JSR acount
qd2:    LDA SFREE               ; room for its rows?
        CLC
        ADC SN
        CMP #26
        BCC qd5
        LDA SFREE               ; (none left: a name taller than the
        BEQ qd5                 ;  screen, printed as it comes)
qd3:
.ifdef C128
        LDX #1                  ; (128: its scroll takes a row: a top line's
        JSR edcont              ;  second row goes after it)
        PHP
.endif
        LDX #24                 ; no: the screen up, a RETURN on the bottom
        LDY #0                  ;  row (the C64's: the top line's rows all)
        CLC
        JSR PLOT
        LDA #13
        JSR CHROUT
        SEC
        JSR PLOT                ; X: 25 - the rows gone
qd4:    DEC INROW               ; (the input's row, C= + HOME's)
        DEC SCUR
        DEC SFREE
        BPL qd4a
        INC SFREE
qd4a:   INX
        CPX #25
        BCC qd4
.ifdef C128
        PLP
        BCS qd3
.endif
        JMP qd2
qd5:    LDA SYMI
        CMP SYMN
        BCS qd8
        LDX SFREE
        JSR aplist
        LDA SFREE
        CLC
        ADC SN
        STA SFREE
        CMP #25
        BCS qd6
        INC SYMI                ; rows left: the next name in them
        LDA SYMI
        CMP SYMN
        BCC qd1
qd6:    LDX SCUR                ; the cursor: the first new name's row
        BPL qx7
        LDX #0
        BEQ qx7
qd8:    LDX #24                 ; (past the last: the bottom row)
        BNE qx7
qu0:    LDA SYMI                ; up (the first on the screen: none before)
        CMP SYMN
        BCS qx9
        LDA #0                  ; the rows put in at the top
        STA SFREE
qu1:    JSR acount
        LDA SFREE
        CLC
        ADC SN
        STA SFREE
        LDA #25                 ; the rows that go at the bottom: a line's
        SEC                     ;  first row left there?
        SBC SN
        BCS qu2
        LDA #0
qu2:    TAX
        LDA #0
        STA SCUT
        JSR edcont
        ROR SCUT
.ifndef C128
        LDA SN                  ; (C64) the screen down its rows (128: the
        CMP #25                 ;  editor's ESC I, a row as each line is
        BCC qu3                 ;  printed, its second row its own)
        LDA #25
qu3:    STA SCC
qu4:    JSR sdown
        DEC SCC
        BNE qu4
.endif
        LDX #0
        JSR aplist
        BIT SCUT
        BPL qu8
        DEC SYMI                ; a line cut: the name before too
        LDA SYMI
        CMP SYMN
        BCC qu1
.ifdef C128
        LDX #24                 ; none: the row blank (128: ESC Q)
        LDY #0
        CLC
        JSR PLOT
        LDA #27
        JSR CHROUT
        LDA #'Q'
        JSR CHROUT
.else
        LDA #24                 ; none: the row blank
        JSR blrow
.endif
qu8:    CLC                     ; the input's row went down with the rest
        LDA INROW
        ADC SFREE
        STA INROW
        LDX SFREE               ; the cursor: the row above the old top one
        DEX
        CPX #25
        BCC qx7
        LDX #24
qx7:
.ifndef C128
        LDA SCOL                ; (a line's second row: its column there)
        CMP #40
        BCC qx8
        SBC #40
        STA SCOL
.endif
qx8:    LDY SCOL                ; the cursor back on its column
qs8a:   CLC
        JSR PLOT
qx9:    CLC
        RTS
; the names as common/edpage.inc wants them (SYMI the one in hand). A
; name's rows are counted going back, and 24 are enough
EPK = SCUR
EPN = SFREE
        .include "edpage.inc"
ed_first: LDA #0
        STA SYMI
edat:   LDA SYMI                ; C set: past the last
        CMP SYMN
        RTS
ed_end: LDA SYMN
        STA SYMI
        RTS
ed_next: INC SYMI
        JMP edat
ed_prev: LDA SYMI
        BEQ edno
        DEC SYMI
        JSR acount
        LDA EPN                 ; (the first: from none)
        BNE edp1
        STA SCUT
edp1:   LDA SCUT
        CLC
        ADC SN
        BCC edp2
        LDA #$FF
edp2:   STA SCUT
        CLC
        RTS
ed_full: LDA SCUT
        CMP #24
        RTS
ed_top: LDX #0                  ; the first name on the screen, the last
        LDA #1
        BNE edsk
ed_bot: LDX #24
        LDA #$FF
edsk:   STA SDIR
eds1:   JSR aprow
        BCS edyes
        TXA
        CLC
        ADC SDIR
        TAX
        CPX #25
        BCC eds1
edno:   SEC
        RTS
edyes:  CLC
        RTS
ed_show: SEC
        JSR PLOT
        JMP aplist
; acount: (0.21) SN the rows SYMI's lines take as they are printed: a row
; each 40 characters (the 128's 80 columns: 80), a line two rows at most,
; then another; a RETURN the next row (C64: after a line of 40 or 80 too;
; 128: not, it stays on the row the editor opened for it)
acount: LDA #0
        STA SN
        STA SCC
        LDA #<acnt
        LDX #>acnt
        JMP awr
acnt:   PHA
        CMP #13
        BEQ qc2
.ifdef C128
        LDA #0
        STA SWR
        INC SCC
        LDA SCC
        BIT qu_80               ; (80 columns: in twos)
        BPL qc1
        LSR
        BCS qc9
qc1:    CMP #40
        BEQ qc3
        CMP #80
        BNE qc9
        LDA #0                  ; (its two rows full: another line)
        STA SCC
qc3:    INC SN
        INC SWR
        BNE qc9
qc2:    LDA SWR                 ; (RETURN right after a row filled: none)
        BNE qc8
        INC SN
qc8:    LDA #0
        STA SCC
        STA SWR
.else
        INC SCC
        LDA SCC
        CMP #40
        BEQ qc3
        CMP #80
        BNE qc9
qc2:    LDA #0
        STA SCC
qc3:    INC SN
.endif
qc9:    PLA
        CLC
        RTS
; aplist: SYMI's lines (wrsym) from row X's start through afilt, the last
; RETURN left out (C64: AUTODN off, the rows made for them)
aplist: LDY #0
        CLC
        JSR PLOT
        LDA #0
        STA SPEND
.ifdef C128
        LDA #$FF                ; (128: no row before; up: a row put in)
        STA SROW
        JSR inrow
.else
        STA AUTODN
.endif
        LDA #<afilt
        LDX #>afilt
        JSR awr
.ifndef C128
        LDA #1                  ; (as curoff's)
        STA AUTODN
.endif
        LDA #0                  ; (quotes and reverse off)
        STA QTSW
        STA RVS
        RTS
; awr: SYMI's lines (wrsym) through the filter at A (low), X (high)
awr:    LDY IBSOUT
        STY SOUT
        LDY IBSOUT+1
        STY SOUT+1
        STA IBSOUT
        STX IBSOUT+1
        JSR wrsym
        LDA SOUT
        STA IBSOUT
        LDA SOUT+1
        STA IBSOUT+1
        RTS
; afilt: CHROUT's RETURN kept back until the next character (128, up: a
; row put in for it, so that the rows under it are kept)
afilt:  CMP #13
        BNE qf1
        STA SPEND
        RTS
qf1:    PHA
        LDA SPEND
        BEQ qf2
.ifdef C128
        JSR qfpos               ; (the row before the RETURN)
        STA SROW
.endif
        LDA #13
        JSR afout
.ifdef C128
        JSR inrow
.endif
qf2:    LDA #0
        STA SPEND
        PLA
afout:  JMP (SOUT)
.ifdef C128
; inrow: (128, up only) the editor's ESC I: a blank row put in at the
; cursor's, the rows under it down one (the bottom one lost)
inrow:  BIT SDIR
        BPL qi9
        JSR qfpos               ; (a RETURN right after a line of 40 stays
        CMP SROW                ;  on the row the editor opened for it:
        BEQ qi9                 ;  that row is new already)
        LDA #27
        JSR afout
        LDA #'I'
        JMP afout
qi9:    RTS
qfpos:  TXA                     ; A: the cursor's row; X and Y kept
        PHA
        TYA
        PHA
        SEC
        JSR PLOT
        STX SPEND
        PLA
        TAY
        PLA
        TAX
        LDA SPEND
        RTS
.else
; sdown: (C64) the screen and its colours a row down from the top (the
; bottom row lost), the top row blank; the line links (LDTB1) with them
sdown:  LDX #23
qi1:    TXA
        PHA
        LDY #0
        JSR rt_scrad
        JSR qirow
        JSR rt_coladr
        JSR qirow
        PLA
        TAX
        DEX
        BPL qi1
        LDA #0
        JSR blrow
        LDX #24
qi3:    LDA LDTB1-1,X           ; bit 7 from the row above
        EOR LDTB1,X
        AND #$80
        EOR LDTB1,X
        STA LDTB1,X
        DEX
        BNE qi3
        LDA LDTB1               ; (a line begins on the top row)
        ORA #$80
        STA LDTB1
        RTS
; blrow: row A blank, in the ink's colour
blrow:  LDY #0
        JSR rt_scrad
        LDA #32
        JSR qifill
        JSR rt_coladr
        LDA COLOR
qifill: LDY #39
qif1:   STA (PTR),Y
        DEY
        BPL qif1
        RTS
qirow:  CLC                     ; the row at PTR copied to the one under it
        LDA PTR
        ADC #40
        STA ARG
        LDA PTR+1
        ADC #0
        STA ARG+1
        LDY #39
qir1:   LDA (PTR),Y
        STA (ARG),Y
        DEY
        BPL qir1
        RTS
.endif
; aprow: row X begins a line with a name and its arrow: C set, SYMI the
; name's number; X kept
aprow:  STX SROW
.ifdef C128
        TXA                     ; (128) a row that goes on from the one
        AND #7                  ;  above: not
        TAY
        LDA #$80
qa0:    DEY
        BMI qa1
        LSR
        BNE qa0
qa1:    PHA
        TXA
        LSR
        LSR
        LSR
        TAY
        PLA
        AND BITABL,Y
        BNE qano
.else
        LDA LDTB1,X             ; (a row that goes on from the one above: not)
        BPL qano
.endif
        TXA
        LDY #0
        JSR rt_scrad
.ifdef C128
        STY NL
qa2:    JSR scr_ld              ; (80 columns: the VDC's; Y 0, PTR on)
.else
qa2:    LDA (PTR),Y
.endif
        CMP #$1F                ; the arrow
        BEQ qa4
        CMP #$4C                ; QUAD's screen code (QUAD-LX)
        BNE qa2b
        LDA #C_QUAD
        BNE qa3
qa2b:   CMP #64                 ; screen codes 0-63 (no other name has more)
        BCS qano
        CMP #32
        BCS qa3
        ORA #64                 ; 0-31: @, the letters
qa3:
.ifdef C128
        LDX NL
        STA IBUF,X
        INC NL
        INC PTR
        BNE qa3a
        INC PTR+1
qa3a:   CPX #39
.else
        STA IBUF,Y
        INY
        CPY #40
.endif
        BCC qa2
        BCS qano
qa4:
.ifndef C128
        STY NL
.endif
        LDA NL
        BEQ qano
        LDA #<IBUF
        STA NP
        LDA #>IBUF
        STA NP+1
        JSR findsym
        .byte $24               ; (BIT: past the CLC)
qano:   CLC
        LDX SROW
        RTS

; ---------------- the workspace's name (0.16) ----------------
; the file last loaded or saved (or named by )CLEAR / )WSID NAME), so
; that )SAVE alone saves there again
; )WSID: it shown; )WSID NAME: set
c_wsid: LDA FNLEN
        BEQ cws1
        JSR addext
        JSR wsname
cws1:   LDA WSNL
        BNE cws2
        JSR rt_prs
        .byte "CLEAR WS",13,0
        RTS
cws2:   JSR wsback
        JSR prfname
        JSR rt_prs
        .byte " ON",0
        LDA WSD
        LDX #0
        JSR rt_pri
        LDA #13
        JMP CHROUT
; FNAME and DEV kept as the workspace's name
wsname: LDX FNLEN
        STX WSNL
wsn1:   LDA FNAME,X
        STA WSN,X
        DEX
        BPL wsn1
        LDA DEV
        STA WSD
        RTS
; the name back into FNAME (DEV: as it was, in WSDV)
wsback: LDX WSNL
        STX FNLEN
wsb1:   LDA WSN,X
        STA FNAME,X
        DEX
        BPL wsb1
        RTS

; ---------------- )SAVE: a text file of NAME<-VALUE lines ----------------
c_save: LDA DEV                 ; )SAVE alone: the workspace's own file
        STA WSDV
        LDA FNLEN
        BNE asv1
        LDA WSNL
        BEQ asv2
        JSR wsback
        LDA WSD
        STA DEV
        JSR asv3
        LDA WSDV
        STA DEV
        RTS
asv2:   JSR rt_prs
        .byte "NO NAME: )SAVE NAME",13,0
        RTS
asv1:   JSR addext
asv3:   JSR mkscr
        JSR dstatus
        LDA DSC
        CMP #20
        BCC sv1
        JMP derr
sv1:    JSR open15
        LDA #4
        LDX #0
        JSR mkopn
        LDA #2
        LDX DEV
        LDY #2
        JSR SETLFS
        JSR OPEN
        JSR dstat0
        LDA DSC
        BEQ sv2
        LDA #2
        JSR CLOSE
        JMP derr
sv2:
.ifndef C128
        JSR compact
.endif
        LDX #2
        JSR CHKOUT
        LDA #0
        STA SYMI
sv3:    LDA SYMI
        CMP SYMN
        BEQ sv4
        JSR wrsym
        INC SYMI
        JMP sv3
sv4:    JSR CLRCHN
        LDA #2
        JSR CLOSE
        JSR dstat0
        JSR close15
        LDA DSC
        CMP #20
        BCC sv5
        JMP derr
sv5:    JSR wsname
        LDA #0
        STA WSCH
        JSR prfname
        JSR rt_prs
        .byte " SAVED",13,0
        RTS
prfname: LDX #0
pf_1:   CPX FNLEN
        BEQ pf_9
        LDA FNAME,X
        JSR CHROUT
        INX
        BNE pf_1
pf_9:   RTS
; one name's lines (the array in chunks, so that each line stays short)
wrsym:  LDA #<ARENA             ; (the arena: for a copy as numbers)
        STA TTOP
        LDA #>ARENA
        STA TTOP+1
        LDA SYMI
        JSR symptr
        JSR symval
        LDA Z0                  ; small numbers written as numbers
        STA AV
        LDA Z0+1
        STA AV+1
        JSR widenav
        LDA AV
        STA Z0
        LDA AV+1
        STA Z0+1
        LDA Z0
        STA WA
        LDA Z0+1
        STA WA+1
        LDY #0
        LDA (WA),Y
        CMP #2
        BNE wr1
        JSR wrhead              ; NAME<-{TEXT}
        LDA #C_LBRACE
        JSR CHROUT
        LDY #6
        LDA (WA),Y
        STA WCNT
        LDY #8
wr0:    LDA WCNT
        BEQ wr0a
        LDA (WA),Y
        STY WY
        JSR CHROUT
        LDY WY
        INY
        DEC WCNT
        JMP wr0
wr0a:   LDA #C_RBRACE
        JSR CHROUT
        LDA #13
        JMP CHROUT
wr1:    LDY #1                  ; a scalar: NAME<-VALUE
        LDA (WA),Y
        BNE wr2
        JSR wrhead
        LDA #1
        STA WCHK
        JSR wrdata0
        LDA #13
        JMP CHROUT
wr2:    LDY #6                  ; the elements, a chunk a line
        LDA (WA),Y
        STA WLEFT
        INY
        LDA (WA),Y
        STA WLEFT+1
        CLC
        LDA WA
        ADC #8
        STA WE
        LDA WA+1
        ADC #0
        STA WE+1
        LDA #0
        STA WFIRST
        LDA WLEFT
        ORA WLEFT+1
        BNE wr3
        JSR wrhead              ; empty
        LDY #0
        LDA (WA),Y
        BEQ wr2a
        LDA #39
        JSR CHROUT
        LDA #39
        JSR CHROUT
        JMP wr6
wr2a:   LDA #C_ZILDE
        JSR CHROUT
        JMP wr6
wr3:    LDA WLEFT
        ORA WLEFT+1
        BEQ wr7
        JSR wrhead
        LDA WFIRST
        BEQ wr4
        JSR prname              ; NAME<-NAME,
        LDA #44
        JSR CHROUT
wr4:    INC WFIRST
        LDY #0                  ; a chunk: 16 numbers or 80 characters
        LDA (WA),Y
        TAX
        LDA chunkn,X
        STA WCHK
        LDA WLEFT+1
        BNE wr5
        LDA WLEFT
        CMP WCHK
        BCS wr5
        STA WCHK
wr5:    LDA WCHK                ; one element alone needs a comma first
        CMP #1
        BNE wr5a
        LDA #44
        JSR CHROUT
wr5a:   SEC
        LDA WLEFT
        SBC WCHK
        STA WLEFT
        LDA WLEFT+1
        SBC #0
        STA WLEFT+1
        JSR wrdata
wr6:    LDA #13
        JSR CHROUT
        JMP wr3
wr7:    LDY #1                  ; a matrix: its shape last
        LDA (WA),Y
        CMP #2
        BNE wr9
        JSR wrhead
        LDY #2
        JSR wrdim
        LDA #32
        JSR CHROUT
        LDY #4
        JSR wrdim
        LDA #C_RHO
        JSR CHROUT
        JSR prname
        LDA #13
        JSR CHROUT
wr9:    RTS
chunkn: .byte 16,80
C_ZILDE = $DA
C_RHO = $D2
wrhead: JSR prname
        LDA #$5F
        JMP CHROUT
wrdim:  LDA (WA),Y
        PHA
        INY
        LDA (WA),Y
        TAX
        PLA
        JSR ldint
        JSR fmtnum
        JMP prbuf
; WCHK elements from WE: numbers with spaces, characters in quotes
wrdata0: CLC
        LDA WA
        ADC #8
        STA WE
        LDA WA+1
        ADC #0
        STA WE+1
wrdata: LDY #0
        LDA (WA),Y
        BNE wd5
wd1:    LDY #4
wd2:    LDA (WE),Y
        STA RA,Y
        DEY
        BPL wd2
        JSR fmtnum
        LDX #0
wd3:    CPX NUMLEN
        BEQ wd4
        LDA NUMBUF,X
        JSR CHROUT
        INX
        BNE wd3
wd4:    CLC
        LDA WE
        ADC #5
        STA WE
        BCC wd4a
        INC WE+1
wd4a:   DEC WCHK
        BEQ wd9
        LDA #32
        JSR CHROUT
        JMP wd1
wd5:    LDA #39
        JSR CHROUT
wd6:    LDY #0
        LDA (WE),Y
        CMP #39
        BNE wd7
        JSR CHROUT
        LDA #39
wd7:    JSR CHROUT
        INC WE
        BNE wd8
        INC WE+1
wd8:    DEC WCHK
        BNE wd6
        LDA #39
        JMP CHROUT
wd9:    RTS

; ---------------- )LOAD: each line run as typed, then QUAD-LX ----------------
c_load: JSR needname
wsload: JSR rt_prs              ; (0.18; the user: "APL takes a bit to
        .byte "LOADING...",0    ;  start the program on c64 as well so it
        JSR addext              ;  should display a message...")
        JSR ropen
        BCC lo_ok
        LDA EXTF
        BEQ lo_er
        LDA DSC
        CMP #62
        BNE lo_er
        JSR dropext
        JSR ropen
        BCC lo_ok
lo_er:  JMP derr
lo_ok:  JSR wsclear
        JSR wsname              ; the workspace's name: this file
        LDA #1
        STA LOADING
        LDA #0
        STA LEOF
        STA CUTN
        STA PGN
lo1:    LDA LEOF
        BEQ lo1a
        JMP lo9
lo1a:
        LDX #2
        JSR CHKIN
        LDA #0
        STA LLEN
lo2:    JSR CHRIN
        STA LCH
        JSR READST
        STA LST
        AND #$BF
        BNE lo_ie
        LDA LST
        AND #$40
        BEQ lo3
        INC LEOF
lo3:    LDA LCH
        CMP #13
        BEQ lo5
        CMP #0
        BEQ lo4
        LDX LLEN
        CPX #250
        BCS lo3a
        STA LBUF,X
        INC LLEN
        JMP lo4
lo3a:   LDA #1
        STA CUTN
lo4:    LDA LEOF
        BEQ lo2
lo5:    JSR CLRCHN
        LDA LLEN
        BEQ lo1
        LDA #<LBUF
        STA XT
        LDA #>LBUF
        STA XT+1
        LDA LLEN
        STA XL
        JSR execline
        JSR CLRCHN
        JSR pgstep              ; (0.24) how far: some lines take seconds
        JMP lo1
lo_ie:  JSR CLRCHN
        LDA #2
        JSR CLOSE
        LDA #0
        STA LOADING
        JSR dstat0
        JMP derr
lo9:    LDA #2
        JSR CLOSE
        JSR close15
        LDA #0
        STA LOADING
        STA WSCH
        JSR pgnum               ; LOADING... 57 LINES
        JSR rt_prs
        .byte " LINES",13,0
        LDA CUTN
        BEQ lo9a
        JSR rt_prs
        .byte "LINES CUT TO 250",13,0
lo9a:   JSR prfname
        JSR rt_prs
        .byte " LOADED",13,0
        LDA LXOFF               ; (opened from the shell without /R)
        BNE lo9b
        JMP runlx
lo9b:   RTS
; a line more: a step of a block that fills in 8, and the lines so far
; (editor.asm's pgstep; our font has another character for one of the 8)
pgstep: INC PGN
        SEC
        JSR PLOT                ; (X the row, Y the column)
        STX PGX
        STY PGY
        LDA #32
        JSR CHROUT
        LDA PGN
        AND #7
        TAX
        LDA #146
        CPX #4                  ; (the fuller four: others, reversed)
        BCC pgs2
        LDA #18
pgs2:   JSR CHROUT
        LDA pgblk,X
        JSR CHROUT
        LDA #146
        JSR CHROUT
        JSR pgnum
        LDX PGX
        LDY PGY
        CLC
        JMP PLOT
pgnum:  LDA PGN
        LDX #0
        JMP rt_pri
pgblk:  .byte 164,175,185,162,183,183,163,32
; QUAD-LX, when the workspace has it: its text run as a line
nm_lx:  .byte C_QUAD,"LX"
runlx:  LDA #<nm_lx
        STA NP
        LDA #>nm_lx
        STA NP+1
        LDA #3
        STA NL
        JSR findsym
        BCC arl9
        JSR symval
        LDY #0
        LDA (Z0),Y
        CMP #1
        BNE arl9
        LDY #7
        LDA (Z0),Y
        BNE arl9
        DEY
        LDA (Z0),Y
        STA XL
        LDY #0
        LDA (Z0),Y
arl1:    CPY XL
        BEQ arl2
        TYA
        PHA
        CLC
        ADC #8
        TAY
        LDA (Z0),Y
        STA Z1
        PLA
        TAY
        LDA Z1
        STA LBUF,Y
        INY
        BNE arl1
arl2:    LDA #<LBUF
        STA XT
        LDA #>LBUF
        STA XT+1
        LDA WSCH                ; (what it sets is no change of the user's)
        PHA
        JSR execline
        PLA
        STA WSCH
        JSR CLRCHN
        CLC
        RTS
arl9:    SEC
        RTS

; ---------------- )MAKE: a program that runs QUAD-LX ----------------
c_make: JSR needname
        LDA #<nm_lx
        STA NP
        LDA #>nm_lx
        STA NP+1
        LDA #3
        STA NL
        JSR findsym
        BCS mk_1
        JSR rt_prs
        .byte "NO ",C_QUAD,"LX: NOTHING TO RUN",13,0
        RTS
mk_1:
.ifndef C128
        JSR compact
.endif
        JSR mkscr
        JSR dstatus
        LDA DSC
        CMP #20
        BCC mk_2
        JMP derr
mk_2:   LDA SYMN
        STA MKSYMN
        LDA VTOP
        STA MKVTOP
        LDA VTOP+1
        STA MKVTOP+1
.ifdef C128
        JSR mkfar               ; bank 1's data after the workspace
.endif
        JSR hswap
        LDA #<rt_main
        STA entry+1
        LDA #>rt_main
        STA entry+2
        LDA #0
        LDX #0
        JSR mkopn
        LDA #1
        LDX DEV
        LDY #0
        JSR SETLFS
        LDA #<PRGSTART
        STA MS
        LDA #>PRGSTART
        STA MS+1
        LDA #MS
.ifdef C128
        LDX MKEND
        LDY MKEND+1
.else
        LDX VTOP
        LDY VTOP+1
.endif
        JSR SAVE
        JSR hswap
        LDA #<warm
        STA entry+1
        LDA #>warm
        STA entry+2
        JSR dstat0
        LDA DSC
        BEQ mk_3
        JMP derr
mk_3:   JSR prfname
        JSR rt_prs
        .byte " MADE",13,0
        RTS
; a made program starts here (from rt_main)
autorun: JSR basout             ; the arena and the tables are under BASIC's ROM
        LDA MKSYMN
        STA SYMN
        LDA MKVTOP
        STA VTOP
        LDA MKVTOP+1
        STA VTOP+1
.ifdef C128
        JSR mkback              ; its data to bank 1
.endif
        LDA #0
        STA ESP
        STA DEPTH
        STA LOCBASE
        STA LOADING
        JSR seedrnd
        JSR fontinit
        TSX
        STX CSP
        JSR runlx
        JSR CLRCHN
        JMP fontoff
MKSYMN: .byte 0
MKVTOP: .word 0
.ifdef C128
MKFVTOP: .word 0
MKEND:  .word 0
; )MAKE: bank 1's blocks copied after the workspace (the arena's place),
; so that they are saved with it -> MKEND, the save's end
mkfar:  JSR fcompact
        LDA FVTOP
        STA MKFVTOP
        LDA FVTOP+1
        STA MKFVTOP+1
        SEC
        LDA FVTOP
        SBC #<FBASE
        STA MC
        LDA FVTOP+1
        SBC #>FBASE
        STA MC+1
        CLC
        LDA VTOP
        ADC MC
        STA MKEND
        LDA VTOP+1
        ADC MC+1
        STA MKEND+1
        CMP #>ARENAEND
        BCC mkf1
        JMP wsfull
mkf1:   LDA #<FBASE
        STA MS
        LDA #>FBASE
        STA MS+1
        LDA VTOP
        STA MD
        LDA VTOP+1
        STA MD+1
        LDA #CR_RAM1
        LDX #CR_RAM0
        JMP fcopy
; a made program's start: its data back to bank 1
mkback: LDA MKVTOP
        STA MS
        LDA MKVTOP+1
        STA MS+1
        LDA #<FBASE
        STA MD
        LDA #>FBASE
        STA MD+1
        SEC
        LDA MKFVTOP
        STA FVTOP
        SBC #<FBASE
        STA MC
        LDA MKFVTOP+1
        STA FVTOP+1
        SBC #>FBASE
        STA MC+1
        LDA #CR_RAM0
        LDX #CR_RAM1
        JMP fcopy
.endif

; ---------------- help ----------------
c_help: JSR rt_prs
        .byte "TYPE AN EXPRESSION: 2+3",C_TIMES,"4",13
        .byte "NAMES: X",$5F,C_IOTA,"10   F",$5F,C_LBRACE,C_OMEGA,C_TIMES,"2",C_RBRACE,13
        .byte "COMMANDS:",13
        .byte " )VARS )FNS )LIST [X] )ERASE X )CLEAR",13
        .byte " )SAVE [NAME] )LOAD NAME )WSID [NAME]",13
        .byte " )MAKE NAME (A PROGRAM: RUNS ",C_QUAD,"LX)",13
        .byte " )RUN (",C_QUAD,"LX) )RUN NAME (A PROGRAM)",13
        .byte " )DIR )DRIVE N )KEYS )OFF (EXIT, QUIT)",13
        .byte "C64: ",C_QUAD,"CLS ",C_QUAD,"KEY ",C_QUAD,"SOUND ",C_QUAD,"COLOR",13
        .byte " ",C_QUAD,"INK ",C_QUAD,"LOCATE ",C_QUAD,"PLOT ",C_QUAD,"WAIT",13
        .byte " ",C_QUAD,"POKE ",C_QUAD,"PEEK ",C_QUAD,"JOY ",C_QUAD,"TI ",C_QUAD,"VOICE",13
        .byte " ",C_QUAD,"SYS ",C_QUAD,"SCREEN ",C_QUAD,"POS ",C_QUAD,"GETKEY ",C_QUAD,"COLORS",13
        .byte " ",C_QUAD,"TS ",C_QUAD,"CLOCK ",C_QUAD,"WA ",C_QUAD,"RVS ",C_QUAD,"VOLUME ",C_QUAD,"WAVE",13
        .byte "FILES: ",C_QUAD,"FREAD ",C_QUAD,"FWRITE ",C_QUAD,"DOS ",C_QUAD,"DS ",C_QUAD,"DM ",C_QUAD,"ST",13,0
        JMP keyhelp

; ---------------- the function keys and the shell (0.14) ----------------
; as FORTRAN's and COBOL's (editor.asm): F1 )RUN, F3 )FNS, F5 )LOAD, F7 )HELP, F8 )SAVE
keyhelp: JSR rt_prs
        .byte "  F1 RUN F3 FNS F5 LOAD F7 HELP F8 SAVE",13,0
        RTS
fkeys:  .word fk1,fk2,fk3,fk4,fk5,fk6,fk7,fk8
fk1:    .byte ")RUN",13,0
fk2:    .byte ")DIR",13,0
fk3:    .byte ")FNS",13,0
fk4:    .byte ")VARS",13,0
fk5:    .byte ")LOAD ",0
fk6:    .byte ")MAKE ",0
fk7:    .byte ")HELP",13,0
fk8:    .byte ")SAVE",13,0         ; (0.23) the workspace's own file
shname: .byte "APL.R64"
shname_end:
SHNLEN = shname_end-shname
SH_ID = 'L'
SYMSAVE = ARENAEND-1280         ; the names kept while a program runs (the arena's top)
; shsave: before a program runs: the names to the arena's top, the
; workspace's sum and SHKEEP's state (SYMN, VTOP)
shsave: LDA SHUP
        STA SHKEEP+5
        LDA SYMN
        STA SHKEEP+6
        LDA VTOP
        STA SHKEEP+7
        LDA VTOP+1
        STA SHKEEP+8
        LDA WSCH
        STA SHKEEP+11
.ifdef C128
        LDA FVTOP               ; and bank 1's top
        STA SHKEEP+9
        LDA FVTOP+1
        STA SHKEEP+10
.endif
        LDA #<SYMSAVE
        STA MD
        LDA #<SYMS
        LDX #>SYMS
        LDY #>SYMSAVE
        JSR shcopy
        JSR shsum
        STA SHKEEP
        STX SHKEEP+1
        RTS
; shsum: the names kept, the workspace and SHKEEP's state, summed (A/X)
shsum:  LDA #0
        STA SHS1
        STA SHS2
        LDA #<SYMSAVE
        STA PTR
        LDA #>SYMSAVE
        STA PTR+1
        LDA #<ARENAEND
        STA ARG
        LDA #>ARENAEND
        STA ARG+1
        JSR shadd
        LDA #<VBASE
        STA PTR
        LDA #>VBASE
        STA PTR+1
        LDA SHKEEP+7
        STA ARG
        LDA SHKEEP+8
        STA ARG+1
        JSR shadd
.ifdef C128
        JSR fsum
.endif
        JMP shtrail
; shback: back from a program: the workspace kept when its sum is the one
; shsave left; else a clear one
shback: LDA SHKEEP+8
        CMP #>VBASE
        BCC sbk9
        CMP #>VEND
        BCS sbk9
        LDA SHKEEP+6
        CMP #MAXSYM+1
        BCS sbk9
.ifdef C128
        LDA SHKEEP+10
        CMP #>FBASE
        BCC sbk9
        CMP #>FEND
        BCS sbk9
.endif
        JSR shsum
        CMP SHKEEP
        BNE sbk9
        CPX SHKEEP+1
        BNE sbk9
        LDA #<SYMS
        STA MD
        LDA #<SYMSAVE
        LDX #>SYMSAVE
        LDY #>SYMS
        JSR shcopy
        LDA SHKEEP+6
        STA SYMN
        LDA SHKEEP+7
        STA VTOP
        LDA SHKEEP+8
        STA VTOP+1
        LDA SHKEEP+5
        STA SHUP
        LDA SHKEEP+11
        STA WSCH
.ifdef C128
        LDA SHKEEP+9
        STA FVTOP
        LDA SHKEEP+10
        STA FVTOP+1
.endif
        RTS
; shcopy: the names' 1280 bytes from A/X to Y and MD (the names need not
; start a page)
shcopy: STA MS
        STX MS+1
        STY MD+1
        LDA #0
        STA MC
        LDA #5
        STA MC+1
        JMP bmove
sbk9:   JSR rt_prs
        .byte "?WORKSPACE LOST",13,0
        RTS
.ifdef C128
; fsum: bank 1's blocks up to SHKEEP's top added to the sum, a page at a
; time through the arena's start
fsum:   LDA #<FBASE
        STA FCS
        LDA #>FBASE
        STA FCS+1
fsm1:   SEC
        LDA SHKEEP+9
        SBC FCS
        STA FSZ
        LDA SHKEEP+10
        SBC FCS+1
        BCC fsm9
        BEQ fsm3
        LDA #0                  ; a whole page
        STA FSZ
        LDA #1
        BNE fsm4
fsm3:   LDA FSZ                 ; the last bytes
        BEQ fsm9
        LDA #0
fsm4:   STA FSZ+1
        STA MC+1
        LDA FSZ
        STA MC
        LDA FCS
        STA MS
        LDA FCS+1
        STA MS+1
        LDA #<ARENA
        STA MD
        STA PTR
        LDA #>ARENA
        STA MD+1
        STA PTR+1
        LDA #CR_RAM1
        LDX #CR_RAM0
        JSR fcopy
        CLC
        LDA #<ARENA
        ADC FSZ
        STA ARG
        LDA #>ARENA
        ADC FSZ+1
        STA ARG+1
        JSR shadd
        CLC
        LDA FCS
        ADC FSZ
        STA FCS
        LDA FCS+1
        ADC FSZ+1
        STA FCS+1
        JMP fsm1
fsm9:   RTS
.endif
C_TIMES = $D8
C_IOTA = $C9
c_keys: JSR rt_prs
        .byte "SHIFT+:",13
        .byte " A",$C1," B",$C2," C",$C3," D",$C4," E",$C5," F",$C6," G",$C7," H",$C8," I",$C9,13
        .byte " J",$CA," K",$CB," L",$CC," M",$CD," N",$CE," O",$CF," P",$D0," Q",$D1," R",$D2,13
        .byte " S",$D3," T",$D4," U",$D5," V",$D6," W",$D7," X",$D8," Y",$D9," Z",$DA,13
        .byte "C=+:",13
        .byte " A",$B0," R",$B2," L",$B6," G",$A5," U",$B8," D",$AC," E",$B1," B",$BF," N",$AA,13
        .byte "OTHERS: ",$5F," ASSIGN  ",$5C," SCAN  ",$5E," TAKE",13,0
        RTS
