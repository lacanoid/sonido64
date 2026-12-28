B←{X←101|37×⍳100 ⋄ T←⎕TI ⋄ X←X[⍋X] ⋄ T←⎕TI-T ⋄ 'ORDER ',(⍕+/X=⍳100),' IN ',(⍕T),' JIFFIES'}
⎕LX←'B 0'
