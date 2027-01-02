PROGRAM BREAKOUT
C IN FOUR FILES: THIS ONE, BRICKS, BAT, SCORE
C MOUSE (PORT 1), JOYSTICK (PORT 2) OR Z AND X MOVE THE BAT.
C FIRE, BUTTON OR SPACE SERVES. P PAUSES.
C CX,CY: THE BALL; FX,FY: 16THS
INTEGER BR(114), RC(6), VXT(9), VYT(9), KX(80), JD(32)
W = 40
XS = 1
IF (SCREEN(79, 0) .GE. 0) THEN
  W = 80
  XS = 2
END IF
C 19 BRICKS A ROW, BW WIDE; BAT PW WIDE
BW = 2 * XS
XOFF = (W - 19 * BW) / 2
PW = 6 * XS
CALL SETUP(W, XS, XOFF, BW, KX, JD, RC)
C THE KEY HELD NOW: AT 203, C128 212
KB = 203
IF (PEEK(65534) .EQ. 23) KB = 212
OB = BORDER()
OP = PAPER()
HI = 0
J = MOUSE(1)
10 SCORE = 0
LIVES = 3
LEVEL = 1
20 CALL BOARD(BR, RC, W, XOFF, BW, LEVEL, NB)
NHIT = 0
S = MIN(LEVEL + 4, 9)
CALL SPEED(S, XS, VXT, VYT)
CALL SHOW(SCORE, LIVES, LEVEL, HI)
PX = W / 2 - PW / 2
PF = 0
CALL BAT(-99, PX, PW)
C A BALL, ON THE BAT TILL SERVED
30 SERVE = 1
CX = 0
CY = 0
DO WHILE (LIVES .GT. 0 .AND. NB .GT. 0)
  SND = 0
  NB0 = NB
  OX = CX
  OY = CY
C THE BAT, IN 8THS OF A CELL (MOUSE PIXELS)
  DX = MOUSE(1)
  IF (XS .EQ. 2) DX = DX + DX
  J = JOY(2)
  KC = PEEK(KB)
  IF (KC .EQ. 12) DX = DX - 5 * XS
  IF (KC .EQ. 23) DX = DX + 5 * XS
  PF = PF + DX + JD(J + 1)
  CALL MOVE(PX, PF, W, PW)
  K = KEY()
  IF (K .EQ. 80) THEN
    CALL PAUSE(W)
    J = MOUSE(1)
    OX = -1
  END IF
  IF (SERVE .EQ. 1) THEN
    CX = PX + PW / 2
    FX = 0
    CY = 22
    FY = 8
    MB = MOUSE(3)
    IF (J .GE. 16 .OR. MB .EQ. 1 .OR. MB .EQ. 3 .OR. K .EQ. 32) THEN
      SERVE = 0
      VX = VXT(4 + 2 * RND(2) - 2)
      VY = VYT(5)
      SND = 440
    END IF
  ELSE
    FX = FX + VX
    IF (FX .LT. 0 .OR. FX .GE. 16) THEN
      NX = CX + 1
      IF (FX .LT. 0) NX = CX - 1
      HC = WHAT(BR, KX, NX, CY, W)
      IF (HC .EQ. 0) THEN
        IF (NX .GT. CX) FX = FX - 16
        IF (NX .LT. CX) FX = FX + 16
        CX = NX
      ELSE
        FX = FX - VX
        VX = -VX
        SND = 220
        IF (HC .GT. 0) CALL HIT(BR, HC, BW, XOFF, SCORE, NB, SND)
      END IF
    END IF
    FY = FY + VY
    IF (FY .LT. 0 .OR. FY .GE. 16) THEN
      NY = CY + 1
      IF (FY .LT. 0) NY = CY - 1
      IF (NY .EQ. 23 .AND. CX .GE. PX .AND. CX .LT. PX + PW) THEN
C WHERE IT HITS THE BAT SETS THE ANGLE
        Z = ((CX - PX) * 16 + FX - PF * 2 - PW * 8) * 9 / (PW * 16)
        Z = MAX(-4, MIN(Z, 4)) + 5
        FY = FY - VY
        VX = VXT(Z)
        VY = VYT(Z)
        SND = 660
      ELSE
        HC = WHAT(BR, KX, CX, NY, W)
        IF (HC .EQ. 0) THEN
          IF (NY .GT. CY) FY = FY - 16
          IF (NY .LT. CY) FY = FY + 16
          CY = NY
        ELSE
          FY = FY - VY
          VY = -VY
          SND = 220
          IF (HC .GT. 0) CALL HIT(BR, HC, BW, XOFF, SCORE, NB, SND)
        END IF
      END IF
    END IF
  END IF
  IF (CX .NE. OX .OR. CY .NE. OY) THEN
    CALL BALL(OX, OY, CX, CY, PX, PW)
  END IF
  IF (CY .GE. 24) THEN
    LIVES = LIVES - 1
    CALL LOST
    CALL SHOW(SCORE, LIVES, LEVEL, HI)
    IF (LIVES .GT. 0) GOTO 30
  END IF
C BRICKS HIT: THE SCORE; FASTER EVERY 10
  IF (NB .LT. NB0) THEN
    HI = MAX(HI, SCORE)
    CALL SHOW(SCORE, LIVES, LEVEL, HI)
    NHIT = NHIT + NB0 - NB
    IF (NHIT .GE. 10 .AND. S .LT. 11) THEN
      NHIT = 0
      S = S + 1
      CALL SPEED(S, XS, VXT, VYT)
    END IF
  END IF
  IF (SND .GT. 0) THEN
    CALL SOUND(SND, 1)
  ELSE
    CALL WAIT(1)
  END IF
END DO
IF (NB .EQ. 0) THEN
  CALL WON
  LEVEL = LEVEL + 1
  GOTO 20
END IF
IF (AGAIN(W) .EQ. 1) GOTO 10
CALL COLOR(OB, OP)
CALL CLS
END
INCLUDE 'BRICKS'
INCLUDE 'BAT'
INCLUDE 'SCORE'
