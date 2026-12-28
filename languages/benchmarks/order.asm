; BENCHMARK: 100 NUMBERS PUT IN ORDER, AN INSERTION SORT
V      = $FD
N      = $FE
       LDA #0         ; A+1 TO A+100: I * 37 MOD 101
       STA TAB        ; (A+0: 0, WHERE THE SEARCH ENDS)
       LDX #1
@1     CLC
       ADC #37
       CMP #101
       BCC @2
       SBC #101
@2     STA TAB,X
       INX
       CPX #101
       BNE @1
       JSR CLKON
       LDX #2
@3     LDA TAB,X
       STA V
       STX N
@4     LDA TAB-1,X
       CMP V
       BCC @5
       STA TAB,X
       DEX
       BNE @4
@5     LDA V
       STA TAB,X
       LDX N
       INX
       CPX #101
       BNE @3
       JSR CLKOFF
       LDA #0         ; HOW MANY ARE IN THEIR PLACE
       STA N
       LDX #100
@6     TXA
       CMP TAB,X
       BNE @7
       INC N
@7     DEX
       BNE @6
       LDA #<T
       LDX #>T
       JSR PUTS
       LDA N
       LDX #0
       JSR PUTN
       JMP PUTT
T      .TEXT "ORDER ",0
       .INCLUDE "BPRINT"
TAB    *= *+101
