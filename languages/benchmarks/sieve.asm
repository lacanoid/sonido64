; BENCHMARK: THE PRIMES UP TO 250, ERATOSTHENES' WAY
N      = $FD
STEP   = $FE
       JSR CLKON
       LDA #0
       STA N
       LDA #1
       LDX #250
@1     STA F,X
       DEX
       BNE @1
       LDX #2
@2     LDA F,X
       BEQ @5
       INC N
       STX STEP
       TXA
       LDY #0
@3     CLC
       ADC STEP
       BCS @5
       CMP #251
       BCS @5
       STX @X+1       ; X KEPT IN THE CODE
       TAX
       TYA
       STA F,X
       TXA
@X     LDX #0
       JMP @3
@5     INX
       CPX #251
       BNE @2
       JSR CLKOFF
       LDA #<T
       LDX #>T
       JSR PUTS
       LDA N
       LDX #0
       JSR PUTN
       LDA #<T2
       LDX #>T2
       JSR PUTS
       JMP PUTT
T      .TEXT "SIEVE ",0
T2     .TEXT " PRIMES",0
       .INCLUDE "BPRINT"
F      *= *+251
