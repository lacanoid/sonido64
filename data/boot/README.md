# The C128 boot block

`bootsect.128` and `autostart64.128` are the boot loader from
[run64](https://github.com/lacanoid/run64/tree/master/boot) (commit 16a5c70),
built there, copied here unchanged. They go to track 1, sectors 0 and 1 of the
disk (`make` does it, for the .d64 and the .d81), and those sectors are marked
used in the BAM.

A C128 started with the disk in drive 8 finds `CBM` in track 1, sector 0,
loads the disk's first file (`:*`, Minibench's MB64U), switches to C64 mode
and runs it. A C64 ignores the boot block: `LOAD"*",8` and `RUN` as before.

The boot message says `BOOTING RUN64...`: the name has a fixed 5-character
place in the sector (the settings after it are read at a fixed offset).
run64's code is MIT licensed (it started from Richard Halkyard's 128boot64).
