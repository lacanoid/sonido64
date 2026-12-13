TRY←{⎕←'GUESS A NUMBER, 1 TO 100' ⋄ G←⎕ ⋄ G=⍵:'YOU GOT IT!' ⋄ G<⍵:LOW ⍵ ⋄ HIGH ⍵}
LOW←{⎕←'TOO LOW' ⋄ TRY ⍵}
HIGH←{⎕←'TOO HIGH' ⋄ TRY ⍵}
⎕LX←'TRY ?100'
