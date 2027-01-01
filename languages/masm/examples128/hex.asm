; HEX: A COMMAND FOR CLI128. MAKE"HEX", THEN THERE: HEX 53280
; OR HEX $D020: THE NUMBER BOTH WAYS. (RUN CANNOT START IT:
; IT GOES TO $1C01, WHERE MASM128 IS, AND BASIC'S ROM IS OUT)
LINPRT  = $8E32 ; BASIC 7'S: THE NUMBER X (LOW), A (HIGH)
        *= $1C01
; ITS BASIC LINES. 9: NOT ON A C64:
; IF PEEK(65534)<>23 THEN PRINT "C128 MODE ONLY":END
        .WORD L10,9
        .BYTE $8B,$C2,"(65534)",$B3,$B1,"23",$A7,$99,34
        .BYTE "C128 MODE ONLY",34,":",$80,0
; 10 GRAPHIC CLR:SYS START. WITH GRAPHICS ON BASIC LOADED
; US AT $4001: ITS ROM MOVES US BACK TO $1C01 FIRST
L10     .WORD L11,10
        .BYTE $DE,$9C,":",$9E,"7300",0 ; (START'S ADDRESS: SYM START)
; 11 REMX ??...: WHAT IT TAKES, FOR CLI'S HEX ?
L11     .WORD L20,11
        .BYTE $8F,"X ??NUMBER/A",0
; 20 REMX: WHAT IT CAN DO (PAL, NTSC, ... TEXT ONLY)
L20     .WORD L21,20
        .BYTE $8F,"X +PNCEIODART",0
; 21 REMX ?...: ITS TITLE
L21     .WORD LEND,21
        .BYTE $8F,"X ?HEX, A NUMBER IN HEX AND DECIMAL",0
LEND    .WORD 0

NUM     = ZP_FREE ; THE NUMBER, 2 BYTES
BASE    = ZP_FREE+2

START   LDA BUF ; RUN FROM BASIC: NO ARGUMENTS
        BMI USAGE
        LDX COUNT ; WHERE THEY START
        DEX
@SPACE  INX
        LDA BUF,X
        CMP #32
        BEQ @SPACE
        LDY #10
        CMP #"$"
        BNE @FIRST
        LDY #16
        INX
        LDA BUF,X
@FIRST  STY BASE
        CMP #0
        BEQ USAGE
        LDA #0
        STA NUM
        STA NUM+1
@NEXT   LDA BUF,X
        BEQ PRINT
        CMP #32
        BEQ PRINT
        SEC
        SBC #"0"
        CMP #10
        BCC @DIGIT
        SBC #7 ; A IS 10
        CMP #10
        BCC USAGE
@DIGIT  CMP BASE
        BCS USAGE
        JSR TIMES
        INX
        BNE @NEXT
USAGE   LDX #0
@LOOP   LDA @TEXT,X
        BEQ @DONE
        JSR CHROUT
        INX
        BNE @LOOP
@DONE   RTS
@TEXT   .TEXT "HEX 53280 OR HEX $D020",13
        .BYTE 0

; NUM = NUM * BASE + A
TIMES   PHA
        LDA NUM
        PHA
        LDA NUM+1
        PHA
        LDA #0
        STA NUM
        STA NUM+1
        LDY BASE
        PLA
        STA @HIGH
        PLA
        STA @LOW
@ADD    CLC
        LDA NUM
        ADC @LOW
        STA NUM
        LDA NUM+1
        ADC @HIGH
        STA NUM+1
        DEY
        BNE @ADD
        PLA
        CLC
        ADC NUM
        STA NUM
        BCC @OUT
        INC NUM+1
@OUT    RTS
@LOW    .BYTE 0
@HIGH   .BYTE 0

PRINT   LDX NUM
        LDA NUM+1
        JSR LINPRT ; BASIC'S: X LOW, A HIGH
        LDA #32
        JSR CHROUT
        LDA #"$"
        JSR CHROUT
        LDA NUM+1
        JSR BYTE
        LDA NUM
        JSR BYTE
        LDA #13
        JMP CHROUT
BYTE    PHA
        LSR
        LSR
        LSR
        LSR
        JSR @ONE
        PLA
        AND #15
@ONE    CMP #10
        BCC @NUM
        ADC #6 ; (AND THE CARRY: A TO F)
@NUM    ADC #"0"
        JMP CHROUT
