; ===========================================================================
; mount - a disk image in a drive (the user, 2026-12-29: "we need a cli
; mount command which can mount stuff"):
;
;   MOUNT NAME [/A | /B] [/Dn]   on an Ultimate's IEC drive: mounted on its
;                     drive A or B (without: the one of the lower number);
;                     on another drive (sd2iec): gone into there
;   MOUNT             the Ultimate's drives A and B: on or off, what they
;                     are, their numbers
;
; NAME as BOOT takes it: 10:NAME, an assign's M:NAME, a path, a pattern.
; The source is BOOT's (cmds/boot.s), without the reset.
; ===========================================================================
MOUNT = 1
.define MOUNT_VERSION "0.01"
        .include "../cmds/boot.s"
