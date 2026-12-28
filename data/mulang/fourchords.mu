@title "FOUR CHORDS"
// one row of chords, four ways to play it; written for run64

@track drums = kit
@track low   = "synth_bass_1"
@track keys  = "electric_piano_1"
@track pad   = "pad_2_warm"
@track lead  = "lead_1_square"

$song  = [ | I $p | VI $p | IV $p | V $p ]
$twice = [ | [$song] | [$song] ]

$low   = [ "low" V90 --C  | [$twice] ]
$keys  = [ "keys" V70 C   | [$twice] ]
$pad   = [ "pad" V50 C    | [$twice] ]
$beat  = [ "drums" V90 | 7x [ (b h) (s! h) (b b) (s! h) ] | (b h) (s! h) (b s) (s! s s s!) ]

$bass = 1. 1' +1 5
$riff = 1 3 5 3 +1 5 3 5

$one   = { { $p = $riff [$keys] } }
$two   = { { $p = $riff [$keys] } { $p = $bass [$low] } [$beat] }
$three = {
  { $p = 1 & 3 & 5   [$pad] }
  { $p = $bass       [$low] }
  [$beat]
  [ "lead" V80 C | 5 3 ; +1. 7' | 6 5 3: | 6 (5 4) ; 6 +1 | 7 5 2 _
               | 5 3 ; +1. +2' | +3 +1 6: | 6 5 4 6 | 5 _ p: ]
}
$end   = [ "keys" C V70 | 1 & 3 & 5 & +1 ]

[ T112 | [$one] | [$two] | [$three] | [$two] | [$end] ]
