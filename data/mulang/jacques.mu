@title "FRERE JACQUES"
// a French round: the same tune three times, two bars apart

$jacques = [ 2x [ 1 2 3 1 ] | 2x [ 3 4 5: ] | 2x [ (5. 6' 5 4) 3 1 _ ] | 2x [ 1 -5 1 _ ] ]
$rest    = [ p | p ]
$twice   = [ [$jacques] | [$jacques] ]

[ T132 "flute"    V80 +C |                 [$twice] ]
[      "clarinet" V70 C  | [$rest]       | [$twice] ]
[      "bassoon"  V80 -C | 2x [$rest]    | [$twice] ]
