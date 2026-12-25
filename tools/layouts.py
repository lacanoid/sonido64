#!/usr/bin/env python3
"""layouts.py: ORGEL's layouts on the C64's keys (docs/ORGEL.md): each
layout's notes, and which of its common chords make a phantom key.

  tools/layouts.py             the tables and the chords
  tools/layouts.py --check F   the same tables read from cmds/orgellay.inc

The keyboard has no diodes: of three keys held in an L of the matrix the
fourth corner reads as held too. A phantom matters when that corner plays a
note that the chord has not; ORGEL's ghost scoring then has to choose.
"""
import itertools, re, sys

ROWS = [("1234567890", [56, 59, 8, 11, 16, 19, 24, 27, 32, 35]),
        ("QWERTYUIOP@*", [62, 9, 14, 17, 22, 25, 30, 33, 38, 41, 46, 49]),
        ("ASDFGHJKL:;", [10, 13, 18, 21, 26, 29, 34, 37, 42, 45, 50]),
        ("ZXCVBNM,./", [12, 23, 20, 31, 28, 39, 36, 47, 44, 55])]
KEYS = [(ch, pl, r, c) for r, (s, ps) in enumerate(ROWS)
        for c, (ch, pl) in enumerate(zip(s, ps))]
RSHIFT = 52
NAMES = "C C# D D# E F F# G G# A A# B".split()
JANKO = {k[0]: [-3, -2, -1, 0][k[2]] + 2 * k[3] for k in KEYS}
HARMONY = {k[0]: [-9, -6, -3, 0][k[2]] + 7 * k[3] for k in KEYS}
CHORDS = {"major": (0, 4, 7), "minor": (0, 3, 7), "7th": (0, 4, 7, 10),
          "minor 7th": (0, 3, 7, 10), "major 7th": (0, 4, 7, 11),
          "dim": (0, 3, 6), "aug": (0, 4, 8), "sus4": (0, 5, 7)}
PLACE = {k[0]: k[1] for k in KEYS}


def phantoms(places):
    """the places that read as held besides those that are"""
    seen = set(places)
    while True:
        more = {a // 8 * 8 + b % 8 for a in seen for b in seen
                if any(c // 8 == b // 8 and c % 8 == a % 8 for c in seen)}
        # a's column, b's row: reads when the corner opposite is held
        more = {p for p in more if p not in seen}
        if not more:
            return seen - set(places)
        seen |= more


def report(name, notes):
    at = {PLACE[k]: n for k, n in notes.items()}
    print(name)
    for s, _ in ROWS:
        print("   " + " ".join("%s:%-3s" % (k, NAMES[notes[k] % 12]) for k in s))
    lo, hi = min(notes.values()), max(notes.values())
    for chord, iv in CHORDS.items():
        n = clean = 0
        for root in range(lo, hi + 1):
            ways = [[k for k in notes if notes[k] == root + i] for i in iv]
            if not all(ways):
                continue
            n += 1
            pcs = {root + i for i in iv}
            for w in itertools.product(*ways):
                ph = phantoms([PLACE[k] for k in w])
                if all(p not in at or at[p] in pcs for p in ph):
                    clean += 1
                    break
        print("   %-10s %2d chords, %2d with a fingering free of phantoms"
              % (chord, n, clean))


def basses():
    print("BASSES")
    used = [k for k in KEYS if k[3] < 10]
    pairs = triples = 0
    places = {k[1] for k in used}
    two = [(a, b) for a in used for b in used if a[2] == 3 and b[2] < 3]
    for a, b in two:
        pairs += bool(phantoms([a[1], b[1], RSHIFT]) & places)
    for col in range(10):
        c = [k for k in used if k[3] == col]
        for t in itertools.combinations(c, 3):
            triples += bool(phantoms([k[1] for k in t]) & places)
    print("   a bass and a chord, right SHIFT held: %d phantoms in %d pairs"
          % (pairs, len(two)))
    print("   three keys of one column: %d with a phantom" % triples)


def check(path):
    t = open(path).read()
    def table(label):
        m = re.search(r"^%s:(.*?)(?=^\w+:|^\w+ +=)" % label, t, re.M | re.S)
        out = []
        for line in m.group(1).splitlines():
            line = line.split(";")[0]
            if ".byte" in line:
                out += [int(x) for x in re.findall(r"<?\(?(-?\d+)", line)]
        return out
    assert table("gk_place") == [k[1] for k in KEYS], "gk_place"
    assert table("g_jst") == [-3, -2, -1, 0], "g_jst"
    assert table("g_hst") == [-9, -6, -3, 0], "g_hst"
    assert table("gk_col") == [k[3] for k in KEYS], "gk_col"
    print("layouts.py: %s agrees" % path)


if __name__ == "__main__":
    if sys.argv[1:2] == ["--check"]:
        check(sys.argv[2])
    else:
        basses()
        report("JANKO", JANKO)
        report("HARMONY", HARMONY)
