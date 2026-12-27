; CBASIC's own part of its editor (cbbuild.py adds it to ../comp.asm's and
; ../rt.asm's): what differs from FORTRAN, and the way to the core.
CORE   = $C000          ; the core's calls (cbasic.s): compile and run,
CORER  = $C003          ;  put back what a run changes,
CSRCA  = $C006          ;  the source, its end, RUN's line
CSRCE  = $C008
CENTRY = $C00A
SRCTOP = $9D00          ; the core's temporaries above, the line table down
FREETOP = SRCTOP
LDBUF  = SRCTOP         ; LOAD's and SAVE's buffer: the temporaries' room
LDBUFN = $0200
LNBUF  = LDBUF+LDBUFN   ; LOAD's line, up to 250 characters

; the bytes free: source and compiled program share them
pfree:  JSR rt_prs
        .byte " ",0
        JSR srcend
        CLC
        LDA #<FREETOP
        SBC Z2
        PHA
        LDA #>FREETOP
        SBC Z2+1
        TAX
        PLA
        JSR rt_pru
        JSR rt_prs
        .byte " BYTES FREE",13,0
        RTS

; RUN, RUN 100; c_run0: /R
c_run0: LDA #T_EOL
        STA TOK
c_run:  LDA #0
        STA CENTRY
        STA CENTRY+1
        LDA TOK
        BEQ cru1
        CMP #T_NUM
        BNE crusyn
        LDA TOKV
        STA CENTRY
        LDA TOKV+1
        STA CENTRY+1
        JSR next
        LDA TOK
        BNE crusyn
cru1:   JSR srcend
        LDA Z2
        STA CSRCE
        LDA Z2+1
        STA CSRCE+1
        LDA #<SRC
        STA CSRCA
        LDA #>SRC
        STA CSRCA+1
        LDA CSP
        PHA
        JSR CORE
        PLA
        STA CSP
        JSR rt_fclall
        JMP cmdok
crusyn: JMP synerr
lexdot: JMP synerr

c_bye:  JMP shquit

; ---------------- the line numbers in .BAS files ----------------
; (GOTO needs them: FORTRAN's files have none.) LOAD: the line in LNBUF by
; its own number; one without: the last one's + 10
lsnum:  LDY TLEN
        LDA #0
        STA LNBUF,Y
        LDA LNBUF
        CMP #48
        BCC lsn1
        CMP #58
        BCS lsn1
        JMP edline
lsn1:   JMP el5
; SAVE: the number and a space before the line Z1's text
svnum:  LDY #2
        LDA (Z1),Y
        TAX
        DEY
        LDA (Z1),Y
        JSR rt_pru
        LDA #32
        JMP CHROUT

; ---------------- RENUM ----------------
; the numbers behind GOTO, GOSUB and THEN first (each line made again in
; RNB; twice: the first time only to see that it fits), then the lines' own
RNB    = LDBUF
c_renum: LDA #0
        STA RNP
        STA RNG
        STA RNG+1
rn0:    LDA #0
        STA LNUM
        STA LNUM+1
rn1:    JSR findline            ; the first line from LNUM on
        LDY #0
        LDA (Z1),Y
        BEQ rn8
        SEC
        SBC #4
        STA RNL
        INY
        LDA (Z1),Y
        STA LNUM
        INY
        LDA (Z1),Y
        STA LNUM+1
        JSR rnline
        LDA RNF
        BEQ rn7
        LDA RNP
        BNE rn5
        LDA RNO                 ; how much longer
        SEC
        SBC RNL
        BCC rn7
        CLC
        ADC RNG
        STA RNG
        BCC rn7
        INC RNG+1
        JMP rn7
rn5:    LDA #<RNB
        STA TP
        LDA #>RNB
        STA TP+1
        LDA RNO
        STA TLEN
        JSR el5
rn7:    INC LNUM
        BNE rn1
        INC LNUM+1
        BNE rn1
rn8:    LDA RNP
        BNE rn9
        JSR srcend
        INC RNG+1               ; (el6 looks at pages)
        CLC
        LDA Z2
        ADC RNG
        LDA Z2+1
        ADC RNG+1
        CMP #>SRCTOP
        BCC rn8a
        JMP oom
rn8a:   INC RNP
        JMP rn0
rn9:    JMP renhdr

; the line Z1 into RNB, the numbers changed: RNO its length, RNF: any
rnline: LDA #0
        STA RNF
        STA RNO
        STA RNQ
        LDA #3
        STA RNI
rl1:    LDY RNI
        LDA (Z1),Y
        BEQ rl9
        CMP #34
        BNE rl2
        LDA RNQ
        EOR #1
        STA RNQ
        JMP rl3
rl2:    LDA RNQ
        BNE rl3
        JSR rnkey
        BCS rl4
rl3:    JSR rncopy
        JMP rl1
rl4:    JSR rncopy              ; the word
        DEC RNK
        BNE rl4
        LDA RNJ
        BNE rl6
rl5:    JSR rncopy              ; REM: the rest as it is
        BNE rl5
        RTS
rl6:    JSR rnspc               ; numbers, commas between them
        SEC
        SBC #48
        BCC rl1
        CMP #10
        BCS rl1
        JSR rnnum
        JSR rnspc
        CMP #','
        BNE rl1
        JSR rncopy
        JMP rl6
rl9:    RTS
rncopy: LDY RNI                 ; a character over (Z: the line's end)
        LDA (Z1),Y
        BEQ rcp9
        INC RNI
rnput:  LDX RNO
        CPX #250
        BCS rnlong              ; (the first time through: nothing changed yet)
        STA RNB,X
        INC RNO
        LDA #1
rcp9:   RTS
rnlong: JMP oom
rnspc:  LDY RNI                 ; spaces over; A the character behind
        LDA (Z1),Y
        CMP #32
        BNE rcp9
        JSR rncopy
        JMP rnspc
; a word of rnwrd at RNI? C, RNK its length, RNJ 0: REM
rnkey:  LDX #0
rk1:    LDA rnwrd,X             ; its length (0: no more)
        BEQ rk9
        STA RNK
        STX RNX
        LDA rnwrd+1,X
        STA RNJ
        LDY RNI
        STY RNY
        LDA RNK
        STA RNC
rk2:    LDY RNY
        LDA (Z1),Y
        CMP rnwrd+2,X
        BNE rk3
        INC RNY
        INX
        DEC RNC
        BNE rk2
        SEC
        RTS
rk3:    LDA RNX
        CLC
        ADC RNK
        ADC #2
        TAX
        JMP rk1
rk9:    CLC
        RTS
rnwrd:  .byte 4,1,"GOTO"
        .byte 5,1,"GO TO"
        .byte 5,1,"GOSUB"
        .byte 4,1,"THEN"
        .byte 3,0,"REM"
        .byte 2,1,$47,$CF       ; (BASIC's short forms)
        .byte 3,1,$47,$4F,$D3
        .byte 2,1,$54,$C8
        .byte 0
; the number at RNI: its line's new one to RNB; no such line: as it is
rnnum:  LDA RNI
        STA RNY
        LDA Z1
        CLC
        ADC RNI
        STA TP
        LDA Z1+1
        ADC #0
        STA TP+1
        JSR lexnum
        LDA TP
        SEC
        SBC Z1
        STA RNX                 ; (behind it)
        LDA #<SRC
        STA Z2
        LDA #>SRC
        STA Z2+1
        LDA #10
        STA M0
        LDA #0
        STA M1
ru1:    LDY #0
        LDA (Z2),Y
        BEQ ru8
        INY
        LDA (Z2),Y
        CMP TOKV
        BNE ru2
        INY
        LDA (Z2),Y
        CMP TOKV+1
        BEQ ru4
ru2:    LDY #0
        LDA (Z2),Y
        CLC
        ADC Z2
        STA Z2
        BCC ru3
        INC Z2+1
ru3:    LDA M0
        CLC
        ADC #10
        STA M0
        BCC ru1
        INC M1
        JMP ru1
ru8:    JSR rncopy              ; no such line
        LDA RNI
        CMP RNX
        BNE ru8
        RTS
ru4:    LDA RNX
        STA RNI
        INC RNF
        LDX #0                  ; M0/M1 in decimal
        STX RNC
ru5:    LDY #48
ru6:    LDA M0
        CMP p10lo,X
        LDA M1
        SBC p10hi,X
        BCC ru7
        LDA M0
        SEC
        SBC p10lo,X
        STA M0
        LDA M1
        SBC p10hi,X
        STA M1
        INY
        JMP ru6
ru7:    CPY #48
        BNE ru7a
        LDA RNC
        BEQ ru7b                ; (no 0 in front)
ru7a:   INC RNC
        STX RNY
        TYA
        JSR rnput
        LDX RNY
ru7b:   INX
        CPX #5
        BNE ru5
        RTS

c_help: JSR rt_prs
        .byte 13,"EDIT: 10 PRINT ",34,"HI",34,"  (10=LINE NUMBER)",13
        .byte "      10 (ALONE) DELETES LINE 10",13
        .byte "CMDS: LIST [A-B] RUN [N] NEW RENUM",13
        .byte "      DIR [*] DRIVE N",13
        .byte "      LOAD",34,"F",34," SAVE[",34,"F",34,"] (TEXT, .BAS)",13
        .byte "      EXIT (QUIT, BYE)",13
        .byte "BASIC: LET IF THEN GOTO GOSUB RETURN",13
        .byte "  FOR TO STEP NEXT DIM PRINT POKE REM",13
        .byte "  END STOP  + - * / ^  AND OR NOT",13
        .byte "FUNCS: ABS INT SGN SQR RND PEEK SIN COS",13
        .byte "  TAN ATN LOG EXP TI ST TAB SPC CHR$",13
        .byte "HEX: POKE $D020,0",13
        .byte "REM ** FI A,B: A AND B ARE INTEGERS",13
        .byte "NOT YET: STRINGS, INPUT, GET, DATA, ON,",13
        .byte "  DEF FN, FILES, SYS, ARRAYS A(X,Y)",13,0
        JSR keyhelp
        JMP cmdok

cmdtab: .byte "LIST",0
        .word c_list
        .byte 0
        .byte "RUN",0
        .word c_run
        .byte 0
        .byte "NEW",0
        .word c_new
        .byte 0
        .byte "SAVE",0
        .word c_save
        .byte 0
        .byte "LOAD",0
        .word c_load
        .byte 0
        .byte "DIR",0
        .word c_dir
        .byte 0
        .byte "BYE",0
        .word c_bye
        .byte 0
        .byte "EXIT",0
        .word c_bye
        .byte 0
        .byte "QUIT",0
        .word c_bye
        .byte 0
        .byte "HELP",0
        .word c_help
        .byte 0
        .byte "DRIVE",0
        .word c_drive
        .byte 0
        .byte "RENUM",0
        .word c_renum
        .byte 0
        .byte 0
