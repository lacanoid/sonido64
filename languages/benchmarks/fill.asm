; BENCHMARK: THE SCREEN FILLED WITH BALLS, ONE AT A TIME
ROW    = $02
P      = $FB          ; THE ROW ON THE SCREEN
C      = $FD          ;  AND ITS COLOURS
       JSR CLKON
       LDA #0
       STA P
       STA C
       STA ROW
       LDA #$04
       STA P+1
       LDA #$D8
       STA C+1
@1     LDX ROW        ; X: THE COLOUR, (COLUMN+ROW) MOD 15 + 1
       INX
       CPX #16
       BCC @2
       TXA
       SBC #15
       TAX
@2     LDY #0
@3     LDA #81
       STA (P),Y
       TXA
       STA (C),Y
       INX
       CPX #16
       BNE @4
       LDX #1
@4     INY
       CPY #40
       BNE @3
       CLC
       LDA P
       ADC #40
       STA P
       STA C
       BCC @5
       INC P+1
       INC C+1
@5     INC ROW
       LDA ROW
       CMP #25
       BNE @1
       JSR CLKOFF
       LDX #23
       LDY #0
       CLC
       JSR PLOT
       LDA #<T
       LDX #>T
       JSR PUTS
       JMP PUTT
T      .TEXT "FILL 1000",0
       .INCLUDE "BPRINT"
