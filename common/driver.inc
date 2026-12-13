; ===========================================================================
; driver.inc - device drivers: the pages, the map, a driver's header
; (docs/XDOS.md, Device drivers).
;
; $C800-$CFFF is 8 pages, DRIVER0-DRIVER7 (sys.inc), bit n of a byte for
; page n. DRIVER0-3 ($C800-$CBFF, MEM_DRIVERS): loaded drivers, one page
; each, their variables included. DRIVER4 ($CC00, the core's first page):
; the built-in driver, the KERNAL's serial bus for any drive, its code in
; xdos64's library under the KERNAL. DRIVER5-7 (the rest of the core and
; the nucleus): pages of the OS, not drivers. What a driver needs only now
; and then (its icon, a drive-side fast loader, rare functions) stays in
; its file, or in the REU when it is loaded: not in the page.
;
; Two bytes in the core say what the pages hold, so a page needs no
; signature:
;
;   DRV_MAP   bit n: DRIVERn holds a driver (bits 4-7 always set)
;   DRV_BUSY  bit n: DRIVERn in use (a call into it now, a file open
;             through it, an IRQ hook of its, a program pinning it): 0 may
;             be swapped out. Bits 5-7 always set (the OS's pages), bit 4
;             the built-in, set by the core around each call
;
; A slot is named by its 3 bits, n (DRIVERn = $C800 + n * 256), valid only
; while the core is up: drives 8-11 name theirs in KEEP_DRIVES's nybbles
; (sys.inc: bit 3 set, bits 0-2 the slot; clear, the drive's kind), read
; only with KEEP_MARK's "P" and the slot's DRV_MAP bit (after a reset with
; the core still there, its drivers too); else the built-in serves it.
;
; A driver's header, at its page's start: 2 bytes and one a function.
;
;   +0  DV_KIND  bits 4-6 the class (DC_DISK, DC_SCREEN, DC_POINTER ...),
;                bits 0-3 the kind in it (a disk driver's: the drive's,
;                KK_ in caps.inc; 0 any: the built-in)
;   +1  DV_N     how many functions follow (the rest: not there)
;   +2  DV_FN    a byte each, in the class's order (a disk driver's: DF_):
;                the entry's offset in the page, called as JMP (page +
;                offset); 0 not there. The built-in's: the library's
;                function number (xcall, through the stub)
;
; A disk driver's functions: A = the drive; carry set: not there, or not
; told.
; ===========================================================================

DRV_N     = 4                   ; pages for loaded drivers (DRIVER0-3)
DRV_CORE  = DRIVER4             ; the built-in driver's page
DRV_MAP   = DRIVER4+3           ; (after the built-in's header, 3 bytes;
DRV_BUSY  = DRIVER4+4           ;  the exchange area's names follow)
DRV_OS    = $E0                 ; DRIVER5-7, the OS's pages
DRV_BUILTIN = $10               ; DRIVER4

DV_KIND  = 0
DV_N     = 1
DV_FN    = 2

; DV_KIND's class (bits 4-6)
DC_DISK    = $00                ; drives (DF_ functions)
DC_SCREEN  = $10                ; a screen (the VDC, a bitmap ...)
DC_POINTER = $20                ; a mouse, a joystick, a light pen
DC_SOUND   = $30                ; a SID, MIDI
DC_REU     = $40                ; memory: the REU, a RAM disk

; the functions (DV_FN's order)
DF_CHG   = 0                    ; has the disk changed? A = 0 the same disk
                                ; (Z too), else another (since the last
                                ; call: it is then the known one)
DF_NAME  = 1                    ; the disk's name and ID
DF_FREE  = 2                    ; the blocks free
DF_STAT  = 3                    ; the drive's status (the error channel)
DF_LOAD  = 4                    ; a file loaded (fast where it can be)

; drv_header class, kind, fn ...: a driver's header (its functions in its
; class's order; up to 6 here)
.macro drv_header class, kind, f0, f1, f2, f3, f4, f5
        .byte (class) | (kind), .paramcount - 2
        .ifnblank f0
        .byte f0
        .endif
        .ifnblank f1
        .byte f1
        .endif
        .ifnblank f2
        .byte f2
        .endif
        .ifnblank f3
        .byte f3
        .endif
        .ifnblank f4
        .byte f4
        .endif
        .ifnblank f5
        .byte f5
        .endif
.endmacro
