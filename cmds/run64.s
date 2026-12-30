; ===========================================================================
; run64 - the disk's first file (docs/RUN64.md): what LOAD"*",8 and the
; C128's boot sector (":*") load. Used once, then the shell has the machine.
;
;   0 IF PEEK(65532)<>226 AND PEEK(791)<>12 THEN PRINT"RUN64 NEEDS A
;     C64":END
;   1 SYS 2xxx
;
; Line 0 is BASIC, so it runs on any Commodore 8-bit wherever its BASIC
; puts the program (a VIC-20 or a Plus/4 relocates LOAD"*",8 to its own
; BASIC start): the reset vector's low byte, $E2 on a C64 (or a C128 in
; C64 mode), as run64's uname tells the machines. Or a C128 booted by
; run64's boot sector (boot/bootsect.s): its BRK vector ($0316) at $0C00, its
; autostart64. There the SYS finds the zeros the boot sector left at
; $0800-$08FF: a BRK, so autostart64 copies RUN64 to C64 mode and RUNs
; it there (as it did Minibench's SYS before). On a C64 line 1 runs:
;
; 1. the machine's quick tests (common/detect.inc: PAL or NTSC, C128,
;    JiffyDOS, the REU). 0.01: not kept anywhere (the capabilities' place
;    is the nucleus's page, which only xdos64 sets up and protects); for
;    RUN64's own choices later (the fast loader).
;    Before them home (common/home.inc): from the field INSTALLER fills
;    in the file; empty, as built: none.
; 2. the tiny preferences into KEEP (common/prefs.inc): those KEEP has
;    (kept through a reset) or the colours as they are now, then the boot
;    sector of the drive RUN64 came from (bb_read: U1 of track 1 sector
;    0, its first 34 bytes): ours after the mark, else run64's colours.
;    KEEP's launcher part made valid ("SH", no shell to go back to, k_id
;    0), so a shell starting next takes KEEP as it is (sh_start: no fill).
; 3. the colours set, the screen cleared, one line (RUN64 and its
;    version).
; 4. the shell (K2_SHELL: 0 Bench UBENCH, 1 IMON, 2 CLI, 3 DESK, 4 CARDS,
;    5 the one the boot sector names: the diagnostics disk's CHECKLIST)
;    loaded and RUN by the launcher (common/launcher.inc, LAUNCH_ONLY, as
;    READ's EDIT): from the tape buffer, over RUN64, exactly as LOAD and
;    RUN would. Unless KP_NOCORE: XDOS64 first, READY hooked to the launcher,
;    which then loads the shell (k_shname) as after any program.
;    The shell's file opened first (rb_find): not on the disk (KEEP may
;    name another disk's), two lines say so and UBENCH, BENCH, CLI or IMON
;    is taken; none, a disk not read, no drive: said, then READY.
; Steps 2-4 are common/runboot.inc, shared with KICK64 (cart/kick64.s).
; No fast loader yet (0.01).
; make DEV=1, the development build (docs/XDOS.md, The crash dump;
; common/crashdump.inc): first thing, when xdos64's crash record says a
; program is still running, the 64 KB to an REU bank by DMA (but RUN64's
; own file: what the reset and its load left), unless KICK64 took them
; already; after the line, saved as DUMP-REL-NNN: to the Ultimate's
; /SD/RUN64/RESULTS (usave.inc), else on the drive (the one before
; scratched); then the REU's copy free (its header: saved).
; ===========================================================================

        .include "sys.inc"

        .include "release.inc"  ; RUN64_RELEASE: the build's release (the Makefile)
        .include "builddate.inc"  ; RUN64_DATE: the day it was built
        .include "devset.inc"   ; DEVBUILD: make DEV=1 (the crash dump)
CD_DEV .set 0
.if .xmatch(DEVBUILD, "1")
CD_DEV .set 1
.endif

        .segment "ZEROPAGE"
det_p:  .res 2                  ; (detect.inc)
.if CD_DEV
uci_ptr: .res 2                 ; (uci.inc, usave.inc)
.endif

        .segment "LOADADDR"
        .word $0801

.define T_NOT64 "RUN64 NEEDS A C64"
BT_START = $0801 + 36 + .strlen(T_NOT64) + 12   ; (the two lines' bytes)

        .segment "EXEHDR"
        .word l1, 0             ; 0 IF PEEK(65532)<>226 AND
        .byte $8B, $C2, "(65532)", $B3, $B1, "226", $AF
        .byte $C2, "(791)", $B3, $B1, "12", $A7 ; PEEK(791)<>12 THEN
        .byte $99, $22, T_NOT64, $22, ":", $80, 0
l1:     .word l2, 1             ;    PRINT"...":END
        .byte $9E, .sprintf("%d", BT_START), 0  ; 1 SYS start
l2:     .word 0

        .segment "CODE"

start:  .assert start = BT_START, error, "the SYS address is wrong"
        cld
.if CD_DEV
        jsr dv_take             ; the crash dump, before anything is written
.endif
        lda FA                  ; the drive RUN64 came from (8 if lower)
        cmp #8
        bcs :+
        lda #8
:       sta drive
        jsr hm_set              ; home: the folder INSTALLER put it in, or none
        jsr det_mach            ; the tests (A: CAP_MACH's bits)
        sta mach
        jsr rb_keep             ; the tiny preferences (runboot.inc)
        lda drive               ; the boot sector's, if it is run64's
        jsr bb_read
        bcs :+
        jsr bb_take
:
.if CD_DEV
        lda dv_go               ; a dump to save: the line first, then it
        beq :+
        jsr dv_save
:
.endif
        jmp rb_go               ; KEEP, the colours, the line, the shell

.if CD_DEV
t_hello: .byte $93, "RUN64 ", RUN64_RELEASE, " DEV, ", RUN64_DATE, 13, 0
.else
t_hello: .byte $93, "RUN64 ", RUN64_RELEASE, ", ", RUN64_DATE, 13, 0
.endif

HM_FIELD = 1
HM_NAMES = 1
HM_DEV = drive
        .include "home.inc"     ; (home's field: INSTALLER fills it)
RB_HOME = 1                     ; (the core and the shell in home's SYSTEM)
        .include "caps.inc"
        .include "detect.inc"
        .include "runboot.inc"  ; (RUN64's work, shared with KICK64)
.if CD_DEV
        .include "run64dev.inc" ; (the crash dump)
.endif

        .segment "BSS"
drive:  .res 1
mach:   .res 1                  ; det_mach's bits (CAP_MACH's), not kept
sector: .res BB_N               ; the boot sector's first bytes (bb_read)
