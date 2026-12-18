⍝ THE GAME OF LIFE: A GLIDER AND AN R-PENTOMINO ON A 20 BY 38 TORUS
R←20 ⋄ C←38
PUT←{1=(R,C)⍴(⍳R×C)∊(C×⍺-1)+⍵}
B←(2 3 4 4 4,10 10 11 11 12) PUT 3 4 2 3 4,20 21 19 20 20
H←{⍉⍵+(1⌽⍵)+¯1⌽⍵}
NEXT←{⍵ {3=⍵-⍺×4=⍵} H H ⍵}
SHOW←{⎕LOCATE 0 0 ⋄ ⎕←(⍴⍵)⍴' ○'[1+,⍵] ⋄ ⎕LOCATE 21 1 ⋄ ⎕←'GENERATION ',(⍕⍺),'  CELLS ',⍕+/,⍵}
LIFE←{Z←⍺ SHOW ⍵ ⋄ ⍺=N:'' ⋄ (⍺+1) ∇ NEXT ⍵}
N←200
⎕LX←'⎕CLS ⋄ 0 LIFE B'
