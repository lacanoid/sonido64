ROLL←{?⍵⍴6}
COUNT←{+/(⍳6)∘.=⍵}
BARS←{(⍴M)⍴' *'[1+,M←⍵∘.≥⍳⌈/⍵]}
⎕LX←'BARS COUNT ROLL 60'
