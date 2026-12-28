; BENCHMARK: COUNT TO 10000 IN A LOOP
S      = $FD
       JSR CLKON
       LDA #0
       STA S
       STA S+1
       LDX #<10000
       LDY #>10000
@1     INC S
       BNE @2
       INC S+1
@2     DEX
       CPX #$FF
       BNE @3
       DEY
@3     TXA
       BNE @1
       TYA
       BNE @1
       JSR CLKOFF
       LDA #<T
       LDX #>T
       JSR PUTS
       LDA S
       LDX S+1
       JSR PUTN
       JMP PUTT
T      .TEXT "LOOP ",0
       .INCLUDE "BPRINT"
