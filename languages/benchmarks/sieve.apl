I←⍳250
SV←{⍵>15:⍺ ⋄ (⍺∧(I≤⍵)∨0≠⍵|I) SV ⍵+1}
B←{T←⎕TI ⋄ S←(1<I) SV 2 ⋄ 'SIEVE ',(⍕+/S),' PRIMES IN ',(⍕⎕TI-T),' JIFFIES'}
⎕LX←'B 0'
