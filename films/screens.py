#!/usr/bin/env python3
"""screens.py: the first screen of each film and the common last one, in
build/film/screens/. Behind the text runs take LI (LISSAJOUS), the tune is take
TU's (HARMONIX), so both are the C64's own. The letters are our own font's,
chars14_mac (after c128-cpm22's films/screens.py)."""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import cut  # noqa: E402
import films  # noqa: E402

W, H = 1440, 1080
OUT = os.path.join(cut.WORK, "screens")
GREEN, WHITE, YELLOW = (170, 255, 102), (255, 255, 255), (238, 238, 119)
PICTURE, TUNE = 53, 51          # takes LI and TU: from here on


def font():
    with open(os.path.join(HERE, "../data/fonts/chars14_mac.bin"), "rb") as f:
        b = f.read()
    d = {}
    for i in range(0x20, 0x60):                 # a screen code, reversed: ink where a bit is 0
        c = (i & 0x1F if i >= 0x40 else i) | 0x80
        d[chr(i)] = [int("{:08b}".format(x ^ 0xFF)[::-1], 2) for x in b[c * 8:c * 8 + 8]]
    d["\xa9"] = [0x3C, 0x42, 0x99, 0x85, 0x85, 0x99, 0x42, 0x3C]
    return d


def layer(glyphs, texts, band, out):
    """a see-through picture: texts (string, scale, colour, y) on a dark band"""
    p = bytearray(W * H * 4)

    def fill(x, y, w, h, c):
        for k in range(y, y + h):
            p[(k * W + x) * 4:(k * W + x + w) * 4] = bytes(c) * w
    fill(0, band[0], W, band[1] - band[0], (0, 0, 0, 205))
    for y in (band[0], band[1] - 6):
        fill(0, y, W, 6, (*GREEN, 255))
    for s, z, colour, y in texts:
        x = (W - len(s) * 8 * z) // 2
        for d, c in ((max(2, z // 2), (0, 0, 0)), (0, colour)):     # the shadow first
            for i, ch in enumerate(s):
                for r, b in enumerate(glyphs[ch]):
                    for k in range(8):
                        if b >> k & 1:
                            fill(x + (i * 8 + k) * z + d, y + r * z + d, z, z, (*c, 255))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}",
                    "-i", "-", out], input=bytes(p), check=True)


def film(start, length, png, tune, out, fade):
    cut.pictures("LI", start, start + length, out + ".txt")
    with open(os.path.join(cut.WORK, "TU", "woff")) as f:
        at = tune - float(f.read())
    cut.ffmpeg("-f", "concat", "-safe", "0", "-i", out + ".txt", "-loop", "1", "-t", str(length), "-i", png,
               "-ss", "%.3f" % at, "-t", str(length), "-i", os.path.join(cut.WORK, "TU", "s.wav"), "-filter_complex",
               f"[0:v]fps=30,format=rgb24,{cut.CROP['t']}[p];"
               "[1:v]format=rgba,fade=t=in:st=0.5:d=0.5:alpha=1[t];"
               f"[p][t]overlay,fade=t=in:d=0.4,fade=t=out:st={length - fade}:d={fade},format=yuv420p[v]",
               "-map", "[v]", "-map", "2:a", "-af",
               f"volume=0.8,afade=t=in:d=0.05,apad,afade=t=out:st={length - 1.2}:d=1.2", "-t", str(length), *cut.CODEC, out)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    g = font()
    for k, t in films.TITLES.items():
        layer(g, [("RUN64", 14, WHITE, 640), (t.upper(), 6, GREEN, 790)], (600, 880), f"{OUT}/{k}.png")
        film(PICTURE, 6, f"{OUT}/{k}.png", TUNE, f"{OUT}/first_{k}.mp4", .4)
    layer(g, [("RUN64", 10, WHITE, 530), ("FREE AND OPEN SOURCE", 5, GREEN, 645),
              ("GITHUB.COM/LACANOID/SONIDO64", 5, YELLOW, 720), ("\xa9 MMXXVI", 5, WHITE, 795)],
          (490, 870), OUT + "/last.png")
    film(PICTURE + 6, 7, OUT + "/last.png", TUNE + 8, OUT + "/last.mp4", 1)
