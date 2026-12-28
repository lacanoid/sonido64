"""The tests of tools/mulang.py: bars worked out by hand (make mulangtest)."""
import os
import sys
from fractions import Fraction as F
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mulang import Tune, MuError, MODES, vlq  # noqa: E402

N = {k: i for i, k in enumerate(('c', 'c#', 'd', 'd#', 'e', 'f', 'f#', 'g', 'g#', 'a', 'a#', 'b'))}


def keys(text):
    """'c4 e4+g4': the keys, + together"""
    return [sorted(12 * (int(k[-1]) + 1) + N[k[:-1]] for k in x.split('+')) for x in text.split()]


def played(text):
    """[(on, [keys], [lengths])] by time"""
    out = {}
    for _, on, off, key, v in Tune(text).events():
        out.setdefault(on, []).append((key, off - on, v))
    return [(on, sorted(out[on])) for on in sorted(out)]


# the text, its notes, their lengths in 1/n of a bar of 4/4 (384 ticks)
NOTES = [
    ('[ C c d e f | Dm c d e f ]', 'c4 d4 e4 f4 c4 d4 e4 f4'),
    ('[ D c d e f g a b ]', 'c#4 d4 e4 f#4 g4 a4 b4'),
    ('[ A c d e f g a b ]', 'c#4 d4 e4 f#4 g#4 a4 b4'),
    ('[ Bb c d e f g a b ]', 'c4 d4 d#4 f4 g4 a4 a#4'),
    ('[ C# c d e b ]', 'c#4 d#4 f4 c5'),
    ('[ Eb c d e f g a b ]', 'c4 d4 d#4 f4 g4 g#4 a#4'),
    ('[ C 1 2 3 4 | Dm 1 2 3 4 5 6 7 ]', 'c4 d4 e4 f4 d4 e4 f4 g4 a4 a#4 c5'),
    ('[ Am a b c d | 1 2 3 4 | a b +c +d | 1 2 +3 +4 ]', 'a4 b4 c4 d4 a4 b4 c5 d5 a4 b4 c5 d5 a4 b4 c6 d6'),
    ('[ e fb d## ]', 'e4 e4 e4'),
    ('[ D -4 -5 -6 -7 | 5 6 7 +1 ]', 'g3 a3 b3 c#4 a4 b4 c#5 d5'),
    ('[ C 1 2 | -C 1 ++C 3 ]', 'c4 d4 c3 e6'),
    ('[ C(II) 1 2 3 4 | C(VII) 5 ]', 'c4 d4 d#4 f4 f#4'),
    ('[ C | II 1 2 3 4 | III 1 2 3 4 | -VI 1 | I 1 ]', 'd4 e4 f4 g4 e4 f4 g4 a4 a3 c4'),
    ('[ Bm | I 1&3&5 | II 1&3&5 | V 1&3&5 | V(I) 1&3&5 ]', 'b4+d5+f#5 c#5+e5+g5 f#5+a5+c#6 f#5+a#5+c#6'),
    ('[ C V 1&3&5&7 | IVm 1&3&5 ]', 'g4+b4+d5+f5 f4+g#4+c5'),
    ('$p = 1 3 [ C | $p | V $p | -$p# ]', 'c4 e4 g4 b4 g#3 c4'),
    ('$a = $b { $b = 1 [ C $a ] } $b = 5 [ C p | $a ]', 'c4 g4'),
    ('$k = Dm [ C 1 $k 1 ]', 'c4 d4'),
    ('[ C (Dm 1 V 1) 1 ]', 'd4 a4 c4'),
    ('$s = [ | 1 | $x ] { $x = 5 [ C | [$s] | 2 ] }', 'c4 g4 d4'),
    ('@track d = kit [ "d" b s! h | c&o ]', 'c2 d2 f#2 a#2+c#3'),
    ('[ "percussion" --C 1 2 ]', 'c2 d2'),
]
TIMES = [
    ('[ 1 1 1 1 | 1 1 ]', '1/4 1/4 1/4 1/4 1/2 1/2'),
    ('[ (1 1) 1 | (1 1 1) 1 ]', '1/4 1/4 1/2 1/6 1/6 1/6 1/2'),
    ('[ 1 1 ; 1 ]', '1/4 1/4 1/2'),
    ('[ (1 ; 1 1) 1 ]', '1/4 1/8 1/8 1/2'),
    ("[ 1 1 1: | 1' 1' 1 ]", '1/4 1/4 1/2 1/4 1/4 1/2'),
    ("[ (1 2: 1) 2 (3 4)' 5' 6 ]", '1/16 1/8 1/16 1/4 1/16 1/16 1/8 1/4'),
    ("[ 1' 2. | 1.. 2'' ]", '1/4 3/4 7/8 1/8'),
    ("[ (1. 2') 3 | (1 2)' 3. ]", '3/8 1/8 1/2 1/8 1/8 3/4'),
    ('[ 3x 1 2 | 2x (1 2) ]', '1/4 1/4 1/4 1/4 1/4 1/4 1/4 1/4'),
    ('[ 2x [ 1 | 2 2 ] | 3 ]', '1 1/2 1/2 1 1/2 1/2 1'),
    ('[ 3/4 1 2 3 | 4/4 1 ]', '1/4 1/4 1/4 1'),
    ('[ 1 _ 2 | _ 3 ]', '2/3 5/6 1/2'),
    ('[ 1 _: _ | _ | 2 ]', '2 1'),
    ('[ 1^ 2 ; Q4 3 4_ ]', '1/8 1/4 1/8 1/4'),
    ('[ C | Dm | 1 | V80 ]', '1'),
    ('$p = 1 2 3 4 5 6 7 [ $p ]', ' '.join(['1/7'] * 7)),
]
ERRORS = [
    ('[ 1 2', '1:1 ?] MISSING'), ('[ $x ]', '1:3 ?NO MACRO $X'), ('$a = $a [ $a ]', '1:6 ?$A USES ITSELF'),
    ('[ 1 3/4 2 ]', "1:5 ?THE MEASURE"), ('[3/4 1] [2/4 1]', '1:10 ?ANOTHER TRACK HAS 3/4'),
    ('@track d = kit [ "d" g ]', '1:22 ?NO SUCH DRUM: g'), ('[ s ]', '1:3 ?NO SUCH NOTE: s'), ('[ _ 1 ]', '1:3 ?NOTHING TO HOLD'),
    ('[ (1 2 ]', '1:3 ?) MISSING'), ('[ "nose" 1 ]', '1:3 ?NO SOUND "nose"'), ('1 2', '1:1 ?NOT UNDERSTOOD'),
    ('[ 12 ]', '1:4 ?A BLANK'), ('$b = [ 1 ] [ 1 $b ]', '1:14 ?BARS AND NOTES'), ('$b = [ 1 ] [ 1 ($b) ]', '1:17 ?$B HAS BARS'),
    ('[ & 1 ]', '1:3 ?NOTHING BEFORE &'), ('[ 1 ; ]', '1:7 ?NOTHING HERE'), ('/* a', '1:1 ?COMMENT'), ('$x 1', '1:1 ?NOTES GO IN'),
]


def main():
    n = bad = 0

    def check(what, got, want):
        nonlocal n, bad
        n += 1
        if got != want:
            bad += 1
            print('FAIL', what, '\n  got ', got, '\n  want', want)

    check('modes', [MODES[0], MODES[1], MODES[5]], [(0, 2, 4, 5, 7, 9, 11), (0, 2, 3, 5, 7, 9, 10), (0, 2, 3, 5, 7, 8, 10)])
    for text, want in NOTES:
        check(text, [[k for k, _, _ in ks] for _, ks in played(text)], keys(want))
    for text, want in TIMES:
        ev = Tune(text).events()
        check(text, [off - on for _, on, off, _, _ in ev], [int(F(x) * 384 + F(1, 2)) if '/7' not in x else None for x in want.split()]
              if '/7' not in want else [55, 55, 55, 54, 55, 55, 55])
    for text, want in ERRORS:
        try:
            Tune(text)
            got = 'no error'
        except MuError as e:
            got = str(e)
        check(text, got[:len(want)], want)
    check('at once', [on for on, _ in played('[ 1 | 2 ] [ 3 3 ]')], [0, 192, 384])
    check('scope at once', [on for on, _ in played('{ [ 1 ] [ 2 | 3 ] } [ 4 | p | 5 ]')], [0, 384, 768])
    check('no drift', [played('[ %s | 1 ]' % ' '.join(['(1 (1 1 1) 1)'] * 7))[-1][0]], [384])
    v = [k[0][2] for _, k in played('[ V60 1 2! 3?? << 4 (V100 5) 6 V300 7 ]')]
    check('loudness', v, [60, 72, 36, 84, 100, 84, 127])
    m = Tune('@title "T" [ T120 1 | T60 2 ]').midi()
    check('tempo', (m.count(b'\xff\x51\x03'), b'\xff\x51\x03\x07\xa1\x20' in m, vlq(384) + b'\xff\x51\x03\x0f\x42\x40' in m), (2, True, True))
    check('two sounds, drums', [bytes([0xC0, 40]) in m2 and bytes([0x99, 38, 66]) in m2 for m2 in
                               [Tune('@track d = kit ["violin" 1] ["d" s]').midi()]], [True])
    print('mulang: %d checks, %d failed' % (n, bad))
    return bad


if __name__ == '__main__':
    sys.exit(1 if main() else 0)
