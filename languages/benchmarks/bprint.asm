; BPRINT: PARTS OF THE BENCHMARKS, .INCLUDE "BPRINT" AT THE END
CLKON  JSR RDTIM      ; THE CLOCK: A LOW, X MIDDLE
       STA T0
       STX T0+1
       RTS
CLKOFF JSR RDTIM      ; T0: THE JIFFIES SINCE CLKON
       SEC
       SBC T0
       STA T0
       TXA
       SBC T0+1
       STA T0+1
       RTS
PUTS   STA $FB        ; THE TEXT AT A, X, TO A 0
       STX $FC
       LDY #0
@1     LDA ($FB),Y
       BEQ @2
       JSR CHROUT
       INY
       BNE @1
@2     RTS
PUTT   LDA #<TIN      ; " IN N JIFFIES"
       LDX #>TIN
       JSR PUTS
       LDA T0
       LDX T0+1
       JSR PUTN
       LDA #<TJIF
       LDX #>TJIF
       JMP PUTS
PUTN   STA NUM        ; THE NUMBER A, X
       STX NUM+1
       LDY #0         ; Y: 0 WHILE ONLY ZEROES
       LDX #8
@1     LDA #"0"
       STA DIG
@2     LDA NUM
       SEC
       SBC TENS,X
       PHA
       LDA NUM+1
       SBC TENS+1,X
       BCC @3
       STA NUM+1
       PLA
       STA NUM
       INC DIG
       INY
       BNE @2
@3     PLA
       CPX #0
       BEQ @4
       TYA
       BEQ @5
@4     LDA DIG
       JSR CHROUT
       INY
@5     DEX
       DEX
       BPL @1
       RTS
TENS   .WORD 1,10,100,1000,10000
TIN    .TEXT " IN ",0
TJIF   .TEXT " JIFFIES",13,0
NUM    .WORD 0
DIG    .BYTE 0
T0     .WORD 0
