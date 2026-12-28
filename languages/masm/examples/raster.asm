; RASTER: A BAR OF COLOURS THAT GOES UP AND DOWN, BY AN INTERRUPT
; OF THE VIC'S AT A LINE OF THE SCREEN. A KEY ENDS IT
GETIN  = $FFE4
CINV   = $0314 ; WHERE THE INTERRUPT GOES
VIC    = $D000
LINES  = 14 ; THE BAR'S HEIGHT
        *= $C000
START   LDA CINV
        STA OLD
        LDA CINV+1
        STA OLD+1
        SEI
        LDA #<BAR
        STA CINV
        LDA #>BAR
        STA CINV+1
        LDA #$7F ; NOT THE TIMER: THE VIC
        STA $DC0D
        AND VIC+$11 ; LINES BELOW 256
        STA VIC+$11
        LDA PLACE
        STA VIC+$12
        LDA #1
        STA VIC+$1A
        CLI
WAIT    JSR GETIN
        BEQ WAIT
        SEI ; ALL AS IT WAS
        LDA #0
        STA VIC+$1A
        LDA OLD
        STA CINV
        LDA OLD+1
        STA CINV+1
        LDA #$81
        STA $DC0D
        CLI
        RTS
BAR     LDA VIC+$20
        PHA
        LDA VIC+$21
        PHA
        LDX #0
NEXT    LDA VIC+$12 ; A NEW LINE BEGINS
SAME    CMP VIC+$12
        BEQ SAME
        LDA COLS,X
        STA VIC+$20
        STA VIC+$21
        INX
        CPX #LINES
        BNE NEXT
        LDA VIC+$12
LAST    CMP VIC+$12
        BEQ LAST
        PLA
        STA VIC+$21
        PLA
        STA VIC+$20
        LDA PLACE ; ONE LINE ON, OR BACK
        CLC
        ADC STEP
        STA PLACE
        STA VIC+$12
        CMP #60
        BEQ TURN
        CMP #220
        BNE OUT
TURN    LDA #0
        SEC
        SBC STEP
        STA STEP
OUT     LDA #$FF ; SEEN
        STA VIC+$19
        JMP (OLD) ; THE KERNAL'S: KEYS, CLOCK
OLD     .WORD 0
PLACE   .BYTE 100
STEP    .BYTE 1
COLS    .BYTE 6,6,14,14,3,3,1,1,3,3,14,14,6,6
