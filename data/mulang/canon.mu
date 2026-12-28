@title "CANON IN D"
// after Johann Pachelbel: a bass that goes round, and one tune played
// by two violins, the second two bars behind the first

@track bass = "cello"
@track one  = "violin"
@track two  = "violin"

$wait = [ p | p ]
$tune = [
  | +3 +2 +1 7 | 6 5 6 7                                    // slow
  | +1 7 +1 3 | 4 3 4 5
  | (+1 +3) (+5 +4) (+3 +1) (+3 +2) | (+1 6) (+1 +5) (+4 +6) (+5 +4)      // twice as fast
  | (+3 +1 +2 +3) (+2 7 +1 +2) (+1 6 7 +1) (7 5 6 7)                      // and again
  | (6 4 5 6) (5 3 4 5) (6 4 5 6) (7 5 6 7)
  | +3 +2 +1 7 | 6 5 6 7                                    // slow again
]

[ T60 "bass" V80 -D | 6x [ 1 -5 -6 -3 | -4 -1 -4 -5 ] | 1 _ _ _ ]
[ "one" V80 D |                 [$tune] | +1 7 +1 7 | 6 5 6 7 | +3 _ _ _ ]
[ "two" V70 D | [$wait]       | [$tune]                         | +1 _ _ _ ]
