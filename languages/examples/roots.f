PROGRAM ROOTS
C SOLVES A*X**2 + B*X + C = 0
REAL A, B, C, D
COMPLEX Z
PRINT *, 'A*X**2 + B*X + C = 0'
PRINT *, 'A, B, C',
READ *, A, B, C
IF (A .EQ. 0) STOP
D = B**2 - 4*A*C
IF (D .LT. 0) THEN
  Z = CSQRT(CMPLX(D))
  PRINT *, 'X1 =', (-B + Z) / (2*A)
  PRINT *, 'X2 =', (-B - Z) / (2*A)
ELSE
  PRINT *, 'X1 =', (-B + SQRT(D)) / (2*A)
  PRINT *, 'X2 =', (-B - SQRT(D)) / (2*A)
END IF
C THE CUBE ROOT OF A, BY NEWTON
B = A
DO I = 1, 40
  D = (2*B + A/B**2) / 3
  IF (ABS(D - B) .LE. ABS(D) * 1E-8) EXIT
  B = D
END DO
PRINT *, 'CUBE ROOT OF A =', D
END
