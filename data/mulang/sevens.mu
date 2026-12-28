@title "SEVENS"
// a dance in 7/8, counted 3 2 2; written for run64. The bar has three
// beats, the first one and a half long: (1 2 3). 4 5

@track tapan  = kit
@track reeds  = "accordion"
@track low    = "acoustic_bass"

$beat = [ "tapan" V80 | 7x [ (b! p h). (s h) (s h) ] | (b! h s). (b! s) (s! s!) ]

$tune = [ "reeds" V80 Dm
  | (1 2 3). (4 3) (2 1) | (2 3 4). 5 5 | (6 5 4). (5 4) (3 2) | (3 2 -7). 1 1
  | (1 2 3). (4 3) (2 1) | (2 3 4). 5 5 | (6 5 4). (3 2) (3 -7) | 1. 1 _ ]
$answer = [ "reeds" V80 Dm
  | (+1 7 +1). 5 5 | (6 5 6). 4 4 | (5 4 5). (3 4) (5 3) | (4 3 2). 2 _
  | (+1 7 +1). 5 5 | (6 5 6). 4 4 | (5 4 3). (3 2) (3 -7) | 1. 1 _ ]
$chords = [ "low" V90 -Dm
  | I 1. 5 5 | IV 1. -5 -5 | -VI 1. 5 5 | -VII 1. I 1 1
  | I 1. 5 5 | IV 1. -5 -5 | -VII 1. 5 5 | I 1. 1 _ ]

$first  = { [$tune]   [$chords] [$beat] }
$second = { [$answer] [$chords] [$beat] }

[ T150 7/8 | [$tune] | 2x [ [$first] | [$second] ] ]
