; BENCHMARK: THE WORDS OF A TEXT, AND THOSE THAT ARE "THE"
PASS   = $02
FROM   = $03          ; WHERE THE WORD BEGINS
W      = $FD
N      = $04
       JSR CLKON
       LDA #0
       STA W
       STA W+1
       STA N
       LDA #30
       STA PASS
@1     LDX #0
@2     STX FROM
@3     LDA TXT,X      ; TO ITS BLANK
       INX
       CMP #" "
       BNE @3
       INC W
       BNE @4
       INC W+1
@4     TXA            ; 3 LETTERS (AND THE BLANK)?
       SEC
       SBC FROM
       CMP #4
       BNE @6
       LDY FROM
       LDA TXT,Y
       CMP #"T"
       BNE @6
       LDA TXT+1,Y
       CMP #"H"
       BNE @6
       LDA TXT+2,Y
       CMP #"E"
       BNE @6
       INC N
@6     CPX #41
       BCC @2
       DEC PASS
       BNE @1
       JSR CLKOFF
       LDA #<T
       LDX #>T
       JSR PUTS
       LDA W
       LDX W+1
       JSR PUTN
       LDA #<T2
       LDX #>T2
       JSR PUTS
       LDA N
       LDX #0
       JSR PUTN
       LDA #<T3
       LDX #>T3
       JSR PUTS
       JMP PUTT
T      .TEXT "TEXT ",0
T2     .TEXT " WORDS, ",0
T3     .TEXT " THE,",0
TXT    .TEXT "THE OLD MAN AND THE SEA AND THE OLD SHIP "
       .INCLUDE "BPRINT"
