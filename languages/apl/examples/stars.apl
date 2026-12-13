STAR←{⎕PLOT (¯1+?40),(¯1+?25),42,?15 ⋄ ⎕SOUND (200+?800),2 ⋄ 0}
SKY←{⎕KEY≠0:'GOOD NIGHT!' ⋄ Z←STAR 0 ⋄ ∇ ⍵}
⎕LX←'⎕CLS ⋄ SKY 0'
