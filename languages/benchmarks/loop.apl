C←{⍵=0:⍺ ⋄ (⍺+1) ∇ ⍵-1}
B←{T←⎕TI ⋄ S←0 C 10000 ⋄ 'LOOP ',(⍕S),' IN ',(⍕⎕TI-T),' JIFFIES'}
⎕LX←'B 0'
