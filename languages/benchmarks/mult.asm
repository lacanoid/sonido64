; BENCHMARK: THE TIMES TABLE 30 BY 30, EACH MOD 7, ADDED UP
I      = $02
J      = $03
M      = $04          ; WHAT IS LEFT OF ONE NUMBER
PL     = $05          ; THE PRODUCT, LOW
S      = $FD
       JSR CLKON
       LDA #0
       STA S
       STA S+1
       LDA #1
       STA I
@1     LDA #1
       STA J
@2     LDA I          ; I * J: A, PL
       STA M
       LDA #0
       LDX #8
       LSR M
@3     BCC @4
       CLC
       ADC J
@4     ROR A
       ROR PL
       LSR M
       DEX
       BNE @3
       LDX #8         ; MOD 7: A THE REST
@5     ASL PL
       ROL A
       CMP #7
       BCC @6
       SBC #7
@6     DEX
       BNE @5
       CLC
       ADC S
       STA S
       BCC @7
       INC S+1
@7     INC J
       LDA J
       CMP #31
       BNE @2
       INC I
       LDA I
       CMP #31
       BNE @1
       JSR CLKOFF
       LDA #<T
       LDX #>T
       JSR PUTS
       LDA S
       LDX S+1
       JSR PUTN
       JMP PUTT
T      .TEXT "MULT ",0
       .INCLUDE "BPRINT"
