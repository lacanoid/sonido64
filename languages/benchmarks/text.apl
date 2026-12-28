L←'THE OLD MAN AND THE SEA AND THE OLD SHIP'
I←⍳37
W←{⍵=0:⍺ ⋄ U←' ',L,' ' ⋄ (⍺+(+/' '=1↓U),+/(' '=U[I])∧('T'=U[I+1])∧('H'=U[I+2])∧('E'=U[I+3])∧' '=U[I+4]) W ⍵-1}
B←{T←⎕TI ⋄ S←0 0 W 30 ⋄ T←⎕TI-T ⋄ 'TEXT ',(⍕S[1]),' WORDS, ',(⍕S[2]),' THE, IN ',(⍕T),' JIFFIES'}
⎕LX←'B 0'
