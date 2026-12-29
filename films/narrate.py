#!/usr/bin/env python3
"""narrate.py [NAME...]: the lines of narration.txt as build/film/voice/NAME.aiff
(all, or those named), spoken by Kokoro's George and Alice (Apache 2.0). A line
that has its file already is left alone. After c128-cpm22's films/narrate.py.

Needs build/venv-film (python3 -m venv; kokoro-onnx, soundfile, numpy) and, in
$KOKORO, model.onnx and voices.npz. PHONEMES=1 prints how each line is said."""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.environ.get("FILMDIR", os.path.join(HERE, "../build/film")), "voice")
KOKORO = os.environ.get("KOKORO", os.path.expanduser("~/src/c128-cpm22/build/kokoro"))
VOICES = {"George": "bm_george", "Alice": "bf_alice"}
SPEED = 1.0
SAY = [(r"\brun64\b", "run sixty-four"), (r"\bSIDs\b", "sids"), (r"\bSID\b", "sid"), (r"\bMIDIPLAY\b", "middy play"),
       (r"\bMIDI\b", "middy"), (r"\bORGEL\b", "Orghel"), (r"\bHARMONIX\b", "Harmonix"), (r"\bKLING\b", "Kling"),
       (r"\bDRUM\b", "Drum"), (r"\bLISSAJOUS\b", "Lissajous"), (r"\bBALLS\b", "Balls"), (r"\bDESK\b", "Desk"),
       (r"\bPROLOG\b", "Prolog"), (r"\bSNOBOL\b", "Snowball"), (r"\bCBASIC\b", "C basic"), (r"\bBASIC\b", "basic"),
       (r"\bFORTH\b", "Forth"), (r"\bLOGO\b", "Logo"), (r"\bKICK64\b", "Kick sixty-four"), (r"\b0\.86\b", "zero point eighty-six"),
       (r"\bCommodore 64\b", "Commodore sixty-four")]


def lines():
    with open(os.path.join(HERE, "narration.txt")) as f:
        for line in f:
            if line.strip() and line[0] not in "#[":
                yield line.rstrip("\n").split(" ", 2)


def kokoro(jobs):
    import numpy as np
    import onnxruntime as rt
    import soundfile as sf
    from kokoro_onnx import Kokoro
    o = rt.SessionOptions()
    o.intra_op_num_threads = 4
    s = rt.InferenceSession(KOKORO + "/model.onnx", o, providers=["CPUExecutionProvider"])
    s._model_path = KOKORO + "/model.onnx"
    k = Kokoro.from_session(s, KOKORO + "/voices.npz")
    for f, voice, text in jobs:
        for a, b in SAY:
            text = re.sub(a, b, text)
        if os.environ.get("PHONEMES"):
            print(os.path.basename(f), k.tokenizer.phonemize(text, "en-gb"))
        a, rate = k.create(text, voice=VOICES[voice], speed=SPEED, lang="en-gb")
        rms = np.sqrt(np.mean(a[np.abs(a) > .01] ** 2))         # all lines equally loud
        a = a * min(.11 / rms, .9 / np.abs(a).max())
        sf.write(f, a, rate, format="AIFF", subtype="PCM_16")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    jobs = []
    for name, voice, text in lines():
        f = os.path.join(OUT, name + ".aiff")
        if os.path.exists(f) or (sys.argv[1:] and name not in sys.argv[1:]):
            continue
        jobs.append((f, voice, text))
    if jobs:
        kokoro(jobs)
