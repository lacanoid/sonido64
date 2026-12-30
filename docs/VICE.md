# VICE: running and debugging, for agents

Several agents run VICE on this machine at once, and the user runs their own. **Nearly every "VICE crashed" so far was somebody else's run**: read the first two sections before the first test. They hold for any project here; the rest is about run64's driver, `tools/vicetest.py` (its header lists every step), and what VICE does that surprises.

## It is probably not a crash

| What you see | What it is | What to do |
| --- | --- | --- |
| The connection closes, no answer, VICE is gone | killed: your own watchdog or `alarm`, or another agent who cleaned up too widely | look at the exit code: 137 or -9 is KILL, 143 or -15 TERM: **stopped, not crashed**. 139 or -11 is a real crash |
| The screen shows another program, keys arrive that you did not send, the registers make no sense | **two runs on one port**: your VICE could not open it, and you are connected to another agent's | another port. Do not send `quit`: it ends theirs |
| "No monitor connection" | the port is taken, an option is not known (exit code 255), or the machine is busy | the same line again on a free port, once |
| VICE stands still, the program "hangs" | the monitor has it stopped: every binary monitor command stops the CPU until `exit` ($AA); a text monitor connection that was closed leaves it stopped too | continue it; keep a text connection open until the end |
| It hangs only when others run too | too many at once; two heavy runs have stalled each other | wait, run it again alone, then judge |

Before you report a crash: the same run again, alone, on its own port. Then without your program. Say the exit code.

## Living with other agents

- **Your own port, and the one after it** (binary monitor, text monitor). `vicetest.py` finds a free pair by itself: leave `VICETEST_PORT` out, unless you were given a range. It ends at once if the port is taken, and never joins a VICE it did not start. With a script of your own: test the port by binding to it, not by connecting (a connection stops the VICE there).
- **Stop only what you started, by its process id.** Never `pkill`, `killall` or `kill $(pgrep x64sc)`: that is what "crashes" the others.
- **A VICE without `-binarymonitor` is the user's. Never touch it.** One with a port that is not yours is another agent's: leave it, however old.
- **Killing the script is enough** (`vicetest.py` takes its VICE along). By hand: `x64sc` in `bin` is a shell script that starts the real one, so killing its id alone leaves the emulator running. Start it in a group of its own and kill the group.
- **Your own copy of the disk image for each run.** Two VICEs on one image spoil it; so does `c1541` while VICE has it.
- **Two or three runs at a time** each, about six on the machine.
- **Always a limit**: `perl -e 'alarm 70; exec @ARGV' ...` (macOS has no `timeout`). The driver's watchdog ends VICE after 3 minutes, or the script's waits and one more; `VICETEST_MAX` changes it.
- **At the end** look for what is left: `ps -axo pid,ppid,etime,command | grep '[b]inarymonitor'`, and stop your own.

## A run

VICE 3.10 is in `/Applications/vice-x86-64-sdl2-3.10/bin` (3.8 beside it).

```
perl -e 'alarm 70; exec @ARGV' python3 -u tools/vicetest.py \
  /Applications/vice-x86-64-sdl2-3.10/bin/x64sc build/hello.prg - \
  "pal,nowait,-warp,-drive8type,1581,+drive8truedrive,-trapdevice8,-8,COPY.d81" \
  'wait 5;key LOAD"$",8\r;wait 4;png /tmp/a.png' </dev/null
```

- **`pal` or `ntsc` comes first** in the options; after it `nowait` (do not wait for a title), `rom` (the ROM's font), `boot`, `sound`, `faketurbo`, and any option of VICE's, commas for spaces.
- `PRG` has to exist, even if the test only types at BASIC (`build/hello.prg` prints a line and ends). The next is its label file (`build/NAME.lbl`), `-` for none.
- **A `.d81` or `.d64` as `PRG`** is started by itself, but with the drive emulated exactly: slow. For speed, a small PRG and the disk with `-8`, as above.
- **`</dev/null`**, or a background run can stop at the terminal.
- **Waits are seconds of real time.** On a busy machine the C64 does less in them: wait for something (`idle`, `until HEX B N`) rather than for a time.
- `-reu,-reusize,512` for an REU; a folder of the Mac as drive 10: `-drive10type,0,-busdevice10,-fs10,DIR,-fslongnames`; more SIDs: `-sidextra,1,-sid2address,0xd420` (three extra at most).

## Fast or exact drives

| | Options | For |
| --- | --- | --- |
| **traps** | `-drive8type,1581,+drive8truedrive,-trapdevice8` | nearly everything: loads take a second or two |
| **exact** | `-drive8type,1581,-drive8truedrive` | the error channel, drive commands (`M-R`, `U1`, `B-P`), swaps, copy programs. A 60 KB load takes over a minute |

**No long timing runs with exact drives**: the user measures on the real machine. Put a blank on the test list.

## What the tests cannot do

- **Hold a key.** `key` fills the keyboard buffer: no C=, SHIFT, CTRL, no key held, nothing that reads the matrix. By hand: `poke 0277 XX;poke 00C6 1`. RUN/STOP: `stopkey 1` for programs that read $DC01 (the KERNAL does not see it: all rows low is SHIFT too); `poke 0091 7F` for STKEY, but the KERNAL's IRQ writes it again each time, so a program that looks after it needs a poke of its own.
- **Press RESTORE.** `nmi` is one as the CPU takes it, `nmi stop` with RUN/STOP. `pc FE66` skips the program's own handler.
- **A joystick**: `-controlport2device,37`, then `joy 2 EF`. All five lines are pressed until the first `joy`: start with `joy 2 FF`.
- **Move the mouse.** `fake_ports`, then poke the bytes ($02A7-$02AA); real ones in port 1 stay still.
- **Hear.** Runs are silent; the SID's registers show what was written.
- **Be an Ultimate**: no command interface, no turbo (`faketurbo` counts bus bytes at speed), no JiffyDOS. An sd2iec and folders in images neither. What needs those goes on the user's list, as "not tested".

## Oddities

**Keys and the screen**
- Type **capitals**: small letters arrive as shifted ones (C64 and C128), and a command is not understood.
- Steps are cut at `;` and trimmed. A space at the ends is `\x20`, RETURN `\r`, a `;` `\x3b`.
- The buffer holds 10 keys: longer lines get through only while the program reads. Type once the prompt is there, or the start's own `LOAD"*"` or `RUN` eats them.
- `screen` reads the chars14_mac font. Garbage from a program with the ROM's font is no fault: `rom`, or `png` and look.
- `png` lacks the border; `pngb` has it, but not the lines VICE does not show (PAL past 288; NTSC past 255 and 0-12).
- The C128's 80 columns: `vdc`, `pngv`.

**Memory**
- `peek` reads as the CPU sees it, ROM and all, without side effects (so not what reading a register would do); under the ROMs: `ram`. `poke` writes RAM; to a chip: `io`.
- RAM at the start has a pattern, much the same each time. The real machine's differs: tests of the start should fill it with junk.
- A CIA's clock (TOD) stands still until a time is written to it.
- `mem` and `poke` with a label need the label file of this very build.

**Drives and files**
- **A file with 0 blocks or a `*` after the run**: VICE ended before the exact drive wrote its track. Wait a few seconds after a save, or let the test read the directory before it ends. Not the program's fault.
- `attach` while an exact 1581 is on has hung the next LOAD: start with the disk in, or use traps.
- The virtual drive with no disk in it says OK, then `?FILE NOT FOUND`.
- **A big drive by traps (`-trapdevice10`) can answer a name that is not there with another file**: after a `LOAD` by path (`//RUN64/SYSTEM/:CLI.APP`), `LOAD"APP:HELLO.BAT",10` loads that folder's file instead of `FILE NOT FOUND`, from plain BASIC too (2026-12-30). CLI without an REU then seems to run CLI.APP as a batch file: not our bug.
- The Mac's folder as a drive takes `CD:NAME` and `DIR/NAME`, but not `//:NAME`, `CD//` or images, and ignores `//DIR/` before a name. **Opening a file by its path changes its current folder.**
- With an absent drive OPEN may succeed and CHKIN hang: look at the status in between.
- Never `c1541 -validate`: our disks have partitions. There are several `c1541`: use the one beside `x64sc`.

**Sound**
- With `-sounddev dummy` (always, unless `sound`) reading a SID gives nothing: INFO finds NO SID, every chip looks like an 8580. To test finding them, silently: `sound,-sounddev,wav,-soundarg,FILE.wav`.
- Tunes ran faster than real time in some runs: do not judge a tempo by the clock on the wall.

**The machines**
- NTSC works in 3.10. It ended with a segfault at the start on some days here, with no program loaded; then 3.8.
- `x128` with an exact 1581 boots slowly: allow a minute, or 40 seconds go by without READY. With traps the disk's boot sector is found, but not its first file.
- A program cannot find out that it runs in VICE.

## A hang

1. `regs`, a wait, `regs`: is the PC moving, and where? The label file says in what.
2. PC in $ED00-$EEFF: waiting for a drive. $E5CD: the KERNAL waits for a key, so nothing hangs.
3. `pcs 5 sHEX xHEX`: who writes a byte, who comes by, with the stack. `watch LO HI` and `hits` count writes.
4. Not every time? Then start it 10 times: what differs is usually the clock, or memory not set at the start.
5. **Never in VICE, but on the U64**: turbo, JiffyDOS, the Ultimate's drive or a held key. Say so; do not call it fixed.

## In the report

What was run, how often, PAL or NTSC, fast or exact drives; what was not tested; a crash only with its exit code. Look at the pictures yourself. No VICE of yours left running.
