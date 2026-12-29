#!/usr/bin/env python3
"""record.py TAKE...: x64sc at its real speed, without a window, driven through
VICE's text monitor by the events in takes.py (after c128-cpm22's films/record.py).

Of each take there is then build/film/TAKE/: f/NNNNN.png, the pictures; times,
when each was taken (seconds of the C64's time, so a slow Mac does no harm);
s.wav, the sound, and woff, the time it starts at. The disks: build/film/disks/
(copies: `cp build/*.d81 build/film/disks/`), so a build meanwhile does no harm.
WARP=1: a quick try, all in warp, to find the times (no sound)."""
import os
import re
import shutil
import signal
import socket
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import takes  # noqa: E402

WORK = os.environ.get("FILMDIR", os.path.join(ROOT, "build/film"))
X64 = os.environ.get("X64SC", "/Applications/vice-x86-64-sdl2-3.10/bin/x64sc")
CLOCK = 985248.0
# the note keys' places in the matrix (cmds/orgel.s, pk_place)
NOTES = dict(zip("ZSXDCVGBHNJM,L.;/Q2W3ER5T6Y7UI9O0P",
                 (12, 13, 23, 18, 20, 31, 26, 28, 29, 39, 34, 36, 47, 42, 44, 50, 55,
                  62, 59, 9, 8, 14, 17, 16, 22, 19, 25, 24, 30, 33, 32, 38, 35, 41)))


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class Take:
    def __init__(self, name):
        self.name, self.dir = name, os.path.join(WORK, name)
        if os.path.exists(self.dir):            # keep the last one
            os.rename(self.dir, self.dir + time.strftime(".%Y%m%d-%H%M%S"))
        os.makedirs(self.dir + "/f")
        given = list(takes.MACHINE.get(name, ()))
        self.disk, sids, opts = given + ["sonido64", 1, []][len(given):]
        shutil.copy(os.path.join(WORK, "disks", self.disk + ".d81"), self.dir + "/a.d81")
        self.opts = ["-pal", "-reu", "-reusize", "2048", "-sidenginemodel", "257", "-drive8type", "1581",
                     "+drive8truedrive", "-trapdevice8", "-8", self.dir + "/a.d81", *[x.replace("DISKS", os.path.join(WORK, "disks")) for x in opts]]
        if sids > 1:
            self.opts += ["-sidextra", str(sids - 1)]
            for i in range(1, sids):
                self.opts += ["-sid%daddress" % (i + 1), "0x%x" % (0xD400 + 32 * i)]
        self.last, self.shots = 0.0, []

    # --- the monitor
    def mon(self, cmd, wait=.05, until=None):
        self.s.sendall((cmd + "\n").encode("latin1"))
        out, end = b"", time.time() + wait
        while time.time() < end:
            try:
                out += self.s.recv(65536)
                end = time.time() + wait
                if until and re.search(until, out):
                    break
            except socket.timeout:
                pass
        return out.decode("latin1")

    def now(self):
        t = [int(x) / CLOCK for x in re.findall(r"(?<!\d)(\d{3,10})(?!\d)", self.mon("sw", .1, rb"\d{3,}[^\n]*\n"))]
        t = [x for x in t if self.last <= x < self.last + 60]
        if t:
            self.last = t[-1]
            return self.last
        return None

    def read(self, a, n, bank="ram"):
        for i in range(40):                     # (a busy Mac: VICE may take a while)
            self.mon("bank " + bank, .01)
            r = []
            for m in re.finditer(r">C:[0-9a-f]{4}\s+((?:[0-9a-f]{2}\s+){1,16})",
                                 self.mon("m %x %x" % (a, a + n - 1), .15,
                                          rb"(?s)>C:%04x.*\n\(C:" % (a + (n - 1 & ~15)))):
                r += [int(x, 16) for x in m[1].split()]
            if len(r) >= n:
                return r[:n]
            time.sleep(min(.2 + i * .1, 2))
        raise RuntimeError("no answer from the monitor")

    def poke(self, a, *v, bank="ram"):
        self.mon("bank " + bank, .008)
        self.mon("> %x %s" % (a, " ".join("%02x" % x for x in v)), .008)

    def scan(self, app):
        """ORGEL's and HARMONIX's kscan: a RTS there, its result (mnew) set by us"""
        lbl = {}
        with open(os.path.join(WORK, "disks", app + ".lbl")) as f:
            for x in f:
                lbl[x.split()[2]] = int(x.split()[1], 16)
        self.mnew = lbl[".mnew"]
        self.poke(self.mnew, *[0] * 8)
        assert self.read(lbl[".kscan"], 3) == [0xA9, 0xFF, 0x8D], "kscan is not there"
        self.poke(lbl[".kscan"], 0x60)

    def event(self, what, t):
        k, _, v = what.partition(":")
        if k == "V":                            # type it, a key each .09 s; V0: at once
            # (the monitor takes ASCII, a small letter the key without SHIFT, and drops a space at the end)
            self.typing = ["\\x20" if x == " " else x.lower() for x in re.findall(r"\\x..|\\.|.", v)]
        elif k == "scan":
            self.scan(v)
        elif k == "n":                          # the notes held, by their keys
            m = [0] * 8
            for c in v:
                m[NOTES[c] >> 3] |= 1 << (NOTES[c] & 7)
            self.poke(self.mnew, *m)
        elif k == "poke":
            a, *b = v.split()
            self.poke(int(a, 16), *[int(x, 16) for x in b])
        elif k == "io":
            a, *b = v.split()
            self.poke(int(a, 16), *[int(x, 16) for x in b], bank="io")
        elif k == "set":                        # APP LABEL BYTES: a program's variable, by its name
            app, name, *b = v.split()
            with open(os.path.join(WORK, "disks", app + ".lbl")) as f:
                a = [int(x.split()[1], 16) for x in f if x.split()[2] == "." + name][0]
            self.poke(a, *[int(x, 16) for x in b])
        elif k == "nmi":                        # RESTORE, as the CPU takes it
            for i in range(40):                 # (a busy Mac: VICE may take a while)
                f = re.search(r"\.;([0-9a-f]{4}) (..) (..) (..) (..) .. .. ([01]{8})", self.mon("r", .3))
                if f:
                    break
                time.sleep(.2)
            pc, sp, fl = int(f[1], 16), int(f[5], 16), int(f[6], 2)
            self.poke(0x100 + sp - 2, fl & 0xEF | 0x20, pc & 255, pc >> 8, bank="cpu")
            lo, hi = self.read(0xFFFA, 2, "rom")
            self.mon("r sp=%02x, pc=%04x" % (sp - 3, lo | hi << 8), .1)
        elif k == "mon":
            self.mon(v)
        elif k == "disk":
            shutil.copy(os.path.join(WORK, "disks", v + ".d81"), self.dir + "/b.d81")
            self.mon('attach "%s/b.d81" 8' % self.dir, .3)
        elif k in ("w0", "w1"):
            self.warp = k == "w1"
            self.mon("warp " + ("on" if k == "w1" else "off"))
        elif k in ("rec", "stop"):
            self.filming = k == "rec"
        elif k == "end":
            self.done = True
        else:
            raise RuntimeError("what is " + what)

    def picture(self, t):
        if not self.shots:
            with open(self.dir + "/woff", "w") as f:
                f.write(str(t - self.wav_seconds()))
        self.mon('screenshot "%s/f/%05d.png" 2' % (self.dir, len(self.shots)), .1, rb"\(C:")
        self.shots.append(t)

    def wav_seconds(self):
        n = os.path.getsize(self.dir + "/s.wav") - 44
        with open(self.dir + "/s.wav", "rb") as f:
            h = f.read(44)
        return n / (2 * h[22] * int.from_bytes(h[24:28], "little")) if n > 0 else 0

    def run(self):
        self.typing, self.filming, self.done, self.warp = [], False, False, True
        port = free_port()
        env = dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_MAC_BACKGROUND_APP="1")
        address = "ip4://127.0.0.1:%d" % port
        log = open(self.dir + "/vice.log", "w")
        vice = subprocess.Popen([X64, "-default", "-warp", *self.opts, "-sound", "-sounddev", "wav", "-soundarg",
                                 self.dir + "/s.wav", "-remotemonitor", "-remotemonitoraddress", address,
                                 "-limitcycles", "900000000"], env=env, stdout=log, stderr=subprocess.STDOUT,
                                start_new_session=True)
        try:
            for _ in range(400):
                time.sleep(.25)
                try:
                    self.s = socket.create_connection(("127.0.0.1", port))
                    break
                except OSError:
                    pass
            self.s.settimeout(.01)
            self.mon("x")
            events, typed, start = list(takes.TAKES[self.name]), 0, time.time()
            while not self.done and time.time() - start < float(os.environ.get("LIMIT", "900")):
                t = self.now()
                if t is None:
                    self.mon("x", .01)
                    time.sleep(.05)
                    continue
                if self.typing and t - typed > .09 and self.read(0xC6, 1)[0] == 0:
                    self.mon("keybuf " + self.typing.pop(0), .01)
                    typed = t
                while events and events[0][0] <= t and not self.typing and not self.done:
                    at, what = events.pop(0)
                    if t - at > .15 and self.filming:   # late: all the rest too
                        events = [(a + t - at, w) for a, w in events]
                    self.event(what, t)
                if self.filming and (not self.warp or not self.shots or t - self.shots[-1] > .4):
                    self.picture(t)
                self.mon("x", .004)
                time.sleep(.03 if self.filming and not self.warp else .1 if self.typing or not self.warp or
                           events and events[0][0] < t + 2 else .5)       # (each look stops the C64 a moment)
        finally:
            # our own VICE and the script that started it: the process group made above, nobody else's.
            # Asked to end, it writes the sound first
            for sig, n in (signal.SIGTERM, 80), (signal.SIGKILL, 4):
                try:
                    os.killpg(vice.pid, sig)
                    for _ in range(n):
                        vice.poll()
                        os.killpg(vice.pid, 0)
                        time.sleep(.5)
                except (ProcessLookupError, PermissionError):
                    break
            with open(self.dir + "/times", "w") as f:
                f.write("".join("%05d %.4f\n" % x for x in enumerate(self.shots)
                                if os.path.exists("%s/f/%05d.png" % (self.dir, x[0]))))
        print(self.name, len(self.shots), "pictures")


if __name__ == "__main__":
    if os.environ.get("WARP"):
        for k, v in takes.TAKES.items():
            takes.TAKES[k] = [(t, w) for t, w in v if w != "w0"]
    for take in sys.argv[1:]:
        for _ in range(1 if "LIMIT" in os.environ else 3):                      # VICE 3.10 crashes in "screenshot" now and then
            try:
                Take(take).run()
                break
            except (OSError, RuntimeError, AssertionError) as e:
                print(take, "ended:", e)
