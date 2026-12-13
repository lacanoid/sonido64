; ===========================================================================
; launcher.inc - the shells' resident part (docs/SHELL.md), shared by
; Minibench and imon
;
; The launcher's code runs in the tape buffer ($0334: 8 unused bytes, then
; the tape buffer at $033C). It is the same in every shell, so one shell
; copying it over another's changes nothing. What changes is kept in KEEP
; ($0110-$013E, the bottom of the stack page): the shell to return to, the
; program's drive and name length, how it ended, the shell's own state.
;
; Running a program: the shell puts the command line in BUF (the name,
; then a space and the arguments, then $00), COUNT at the arguments, fills
; in KEEP (sh_self, k_dev, k_len, k_state) and jumps to sh_run, which
; hooks BASIC's READY vector (IERROR, $0300); the launcher (l_run) loads the program to the
; start of BASIC and RUNs it. When it ends (READY, an error, RUN/STOP +
; RESTORE), the hook takes itself out, keeps how it ended and loads the
; shell again: k_shname from k_shdev (":*", the first file, when no name
; was set). Holding RUN/STOP on for about a second more stays in BASIC
; (so RUN/STOP + RESTORE, let go, comes back to the shell). Before loading, it waits
; until no key is held (at most about a second) and empties the keyboard
; buffer: the keys that ended the program (as C= + Q) are not typed into
; BASIC or the next program.
;
; The nucleus (docs/SYS.md, Resident and transient): xdos64 puts a copy of
; the same launcher at $CF00, where programs that use the tape buffer do
; not overwrite it. A shell that finds it there (the signature and this
; LAUNCH_VERSION) hooks READY to it and runs programs through it.
; There l_load goes through xdos64's xl_load (the core, $CDDA): the program
; from the REU when its cache has it (docs/XDOS.md, Programs loaded from
; the REU), else LOADed and kept there.
; ===========================================================================

LAUNCH_VERSION = 5              ; up with every change to the launcher or KEEP
                                ; (4: names without "//:", 12; the tiny
                                ; preferences at KEEP_TINY, 2026-12-12;
                                ; 5: the nucleus's loads through xdos64's
                                ; program cache, 2026-12-13)

NUC      = $CF00                ; the nucleus:
N_SIG    = NUC                  ;  "XD"
N_VER    = NUC+2                ;  its launcher's LAUNCH_VERSION
N_RUN    = NUC+3                ;  JMP l_run
N_HOOK   = NUC+6                ;  JMP l_hook (READY's hook)
N_LAUNCH = NUC+9                ;  the launcher

.ifndef CIA1_PRA
CIA1_PRA = $DC00                ; keyboard columns
CIA1_PRB = $DC01                ; keyboard rows
.endif

; KEEP: the shells' data (KEEP = $0110 in sys.inc; see docs/SYS.md)
k_sig    = KEEP                 ; "SH" when the rest is valid
k_old    = KEEP+2               ; IERROR as it was before the hook
k_dev    = KEEP+4               ; the program's drive
k_len    = KEEP+5               ; its name's length (at BUF)
k_err    = KEEP+6               ; how it ended: $80 READY, a BASIC error
                                ; number, $F0 + the KERNAL's error when it
                                ; was not loaded; $FF: nothing to report
k_id     = KEEP+7               ; the shell that ran it (SHELL_ID)
k_state  = KEEP+8               ; 2 bytes, that shell's own (Minibench: the
                                ; list's place)
k_shdev  = KEEP+10              ; the shell to return to: its drive,
k_shlen  = KEEP+11              ; its file's name: the length (0: ":*")
k_shname = KEEP+12              ; and the name, K_NAME bytes, without the
K_NAME   = 12                   ; "//:" (the launcher puts it before)
k_updev  = k_shname+K_NAME      ; the shell that started this one, if
k_uplen  = k_updev+1            ; one did (imon from Minibench): back to
k_upname = k_uplen+1            ; it when this one is left (0: none)
K_END    = k_upname+K_NAME
.if KEEP < KEEP_TINY            ; (C128 mode: the launcher's part after its code, c128/sys.inc)
        .assert K_END <= KEEP_TINY, error, "KEEP: the launcher's part reaches the tiny preferences"
.endif

        .segment "LAUNCH"

; l_run: run the program (BUF, k_len, k_dev); READY already hooked (sh_run)
l_run:  jsr l_keys              ; RETURN (or fire) let go
        lda k_len               ; the name, at the command line's start
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda k_dev
        jsr l_load
        bcc l_start
        ora #$F0                ; not loaded: $F0 + the KERNAL's error
        tax                     ; (4 file not found, 5 no device): back
                                ; to the shell
l_hook: stx k_err
.ifdef C128
        lda #0                  ; (128) bank 15: the I/O in (BASIC 7 comes
        sta MMU_CR              ;  here with it out: the KERNAL's serial
.endif                          ;  bus would find no drive)
        lda k_old               ; unhook
        sta IERROR
        lda k_old+1
        sta IERROR+1
        jsr l_keys              ; the keys let go (at most about a second:
        lda CIA1_PRB            ;  RUN/STOP still held then, as after
        bpl @basic              ;  RUN/STOP + RESTORE kept down, stays in
                                ;  BASIC; column 7 is chosen: bit 7 STOP)
.ifdef IN_NUCLEUS
        lda XSIG                ; xdos64: the shell from the REU, if it
        cmp #'X'                ; is kept there (docs/XDOS.md, The REU)
        bne @disk
        jsr xl_shell            ; (X/Y its end)
        bcc l_start
@disk:
.endif
        ldx k_shlen             ; the shell
        bne :+
        lda #2                  ; no name: ":*", the first file
        ldx #<l_star
        ldy #>l_star
        bne @last
:       lda k_shname-1,x        ; "//:NAME" (from the root: sd2iec, CMD),
        sta BUF+2,x             ;  in BUF (the program's line is done)
        dex
        bne :-
        lda #':'
        sta BUF+2
        lda #'/'
        sta BUF
        sta BUF+1
        lda k_shlen
        clc
        adc #3
        ldx #<BUF
        ldy #>BUF
        jsr l_shload
        bcc l_start
        lda k_shlen             ; did not load (or the path is not
        ldx #<k_shname          ;  understood): NAME in the current
        ldy #>k_shname          ;  directory
@last:  jsr l_shload
        bcc l_start
@basic: ldx #$80                ; READY.
        jmp (IERROR)

l_start:
.ifdef C128
        stx TEXT_TOP            ; the program's end; then BASIC 7 runs it
        sty TEXT_TOP+1          ; (as kmon128 does)
        jmp JRUN_A_PROGRAM
.else
        stx VARTAB              ; the program's end
        sty VARTAB+1
        jsr LNKPRG
        jsr RUNC
        jsr STXTPT
        jmp NEWSTT
.endif

; l_shload: A/X/Y the name: load it from the shell's drive
l_shload:
        jsr SETNAM
        lda k_shdev
; l_load: A = drive, the name set: load it to the start of BASIC
; (X/Y its end; carry set on an error, A the KERNAL's error)
l_load: tax
        ldy #0                  ; secondary 0: to the address given
        tya                     ; (file number 0: LOAD does not use it)
        jsr SETLFS
.ifdef C128
        lda #0                  ; the program into bank 0, its name from
        tax                     ;  bank 0 (BUF and KEEP: common RAM)
        jsr SETBNK
.endif
.ifdef IN_NUCLEUS
        ldx XSIG                ; xdos64's core: its LOAD, which keeps
        cpx #'X'                ;  the programs in the REU (xl_load)
        bne :+
        jmp xl_load
:
.endif
        lda #0
.ifdef C128
        ldx TXTTAB
        ldy TXTTAB+1
.else
        ldx #<MEM_TPA           ; (not TXTTAB: a program may have moved it)
        ldy #>MEM_TPA
.endif
        jmp LOAD

l_star: .byte ":*"

; l_keys: wait until no key is held (or about a second), then no keys
; waiting
l_keys: ldx #0
        ldy #0
@w:     lda #0                  ; all columns: any key pulls a row low
        sta CIA1_PRA
        lda CIA1_PRB
        cmp #$FF
        beq @up
        dex
        bne @w
        dey
        bne @w
@up:    lda #$7F
        sta CIA1_PRA
        lda #0
        sta NDX
        rts

        .ifdef C128
        .assert * <= KEEP, error, "the launcher does not fit in the tape buffer before KEEP"
        .elseif .not .defined(IN_NUCLEUS)
        .assert * <= $03FC, error, "the launcher does not fit in the tape buffer"
        .endif

.ifndef LAUNCH_ONLY            ; (READ: the launcher alone, for EDIT; no shell)
.ifdef SH_HICODE                ; (the shell's part: HICODE if the shell says)
        .segment "HICODE"
.else
        .segment "CODE"
.endif

; ---------------------------------------------------------------------------
; For the shell (it defines SHELL_ID, one character, and SHELL_FILE)

        .import __LAUNCH_LOAD__, __LAUNCH_RUN__, __LAUNCH_SIZE__

; sh_start: at the shell's start. Copies the launcher, makes KEEP valid,
; and tells how the shell was started: A = 0 fresh (from BASIC), 1 back
; from a program it ran (k_dev, k_err, k_state are for it; k_err is then
; cleared), 2 started by another shell (whose name is kept in k_up...,
; so leaving this one with sh_leave goes back to it).
sh_start:
        lda #0
        sta sh_how
        lda #<l_run             ; the launcher: the tape buffer's, or the
        sta sh_lrun             ; nucleus's when xdos64 put one there
        lda #>l_run
        sta sh_lrun+1
        lda #<l_hook
        sta sh_lhook
        lda #>l_hook
        sta sh_lhook+1
        lda N_SIG
        cmp #'X'
        bne :+
        lda N_SIG+1
        cmp #'D'
        bne :+
        lda N_VER
        cmp #LAUNCH_VERSION
        bne :+
        lda #<N_RUN
        sta sh_lrun
        lda #>N_RUN
        sta sh_lrun+1
        lda #<N_HOOK
        sta sh_lhook
        lda #>N_HOOK
        sta sh_lhook+1
:       lda k_sig               ; KEEP not set up (after power-on)
        cmp #'S'
        bne @init
        lda k_sig+1
        cmp #'H'
        bne @init
        jsr sh_hooked           ; a launcher's hook in READY: another
        bne @noh                ; shell ran this one as its program
        lda k_id
        cmp #SHELL_ID
        beq @copy               ; (itself: as from BASIC)
        ldx #K_NAME+1           ; the other shell: the one to go back to
:       lda k_shdev,x
        sta k_updev,x
        dex
        bpl :-
        lda #2
        bne @how
@noh:   lda k_id                ; back from its own program?
        cmp #SHELL_ID
        bne @fresh
        lda k_err
        cmp #$FF
        beq @fresh
        lda #1
@how:   sta sh_how
        bne @copy
@init:  lda #'S'
        sta k_sig
        lda #'H'
        sta k_sig+1
        lda #$FF
        sta k_err
.ifndef C128                    ; (C128 mode: the tiny preferences are not
        sta KEEP_MARK           ;  in KEEP's launcher part, and last through
.endif                          ;  a reset when it does not; else not "P":
                                ;  prefs_fill fills them)
@fresh: lda #0                  ; from BASIC: no shell to go back to
        sta k_uplen
@copy:  ldx #0                  ; the launcher to the tape buffer
:       lda __LAUNCH_LOAD__,x
        sta __LAUNCH_RUN__,x
        inx
        cpx #<__LAUNCH_SIZE__
        bne :-
.ifndef IN_NUCLEUS              ; (xdos64 is not a shell)
        jsr prefs_fill          ; the tiny preferences, if not there yet
        ror sh_new              ; (bit 7: filled now)
        jsr prefs_repeat        ; (the key repeat: KEEP's)
.endif
        lda sh_how
        rts

; prefs_fill: the tiny preferences (KEEP_TINY, common/prefs.inc) when KEEP
; has none (after power-on, or left by an older shell): the colours as
; they are now (border, background, COLOR), the theme's pointer colour,
; TURBO AUTO, the shell's theme (KP_DARK), the rest 0 (drive 8). Carry
; set: filled now (the shell may then read the boot sector's: bb_read,
; bb_take)
.ifdef COL_POINTER
SH_PTR = COL_POINTER
.else
SH_PTR = 2                      ; (red: the light theme's)
.endif
.ifdef THEME_IS_DARK
SH_PREFS = 1 | (THEME_IS_DARK * KP_DARK)
.else
SH_PREFS = 1
.endif
.ifndef IN_NUCLEUS
prefs_fill:
        jsr prefs_ok
        bcc :+
        clc
        rts
:       ldx #KEEP_TINY_N-4      ; (the bytes kept for more: 0)
        lda #0
:       sta KEEP_TINY,x
        dex
        bpl :-
        lda #BB_P
        sta KEEP_MARK
        lda PF_BG
        and #$0F
        sta KEEP_COLS
        lda PF_BORDER
        asl a
        asl a
        asl a
        asl a
        ora KEEP_COLS
        sta KEEP_COLS
        lda COLOR
        asl a
        asl a
        asl a
        asl a
        ora #SH_PTR
        sta KEEP_COLS+1
        lda #SH_PREFS
        sta KEEP_PREFS
        sec
        rts

        .include "prefs.inc"
.endif

; sh_self: A = the shell's drive: the program about to be run returns to
; this shell (SHELL_FILE from that drive); its k_err is $FF until then
sh_self:
        sta k_shdev
        lda #SHELL_ID
        sta k_id
        lda #$FF
        sta k_err
        ldx #.strlen(SHELL_FILE)
        stx k_shlen
        dex
:       lda sh_file,x
        sta k_shname,x
        dex
        bpl :-
        rts

; sh_leave: the shell is left (to BASIC, with RTS): if another shell
; started it, that one is loaded again instead, through the launcher.
; Call it just before the RTS.
sh_leave:
        lda k_uplen
        beq @r
        ldx #K_NAME+1           ; the one that started it is the shell now
:       lda k_updev,x
        sta k_shdev,x
        dex
        bpl :-
        lda #0
        sta k_uplen
        sta k_id                ; (it starts afresh there)
        jmp sh_arm               ; READY goes to the launcher
@r:     rts

; sh_run: run the program: hook READY (keeping the vector it had, unless
; a launcher's hook is in it already), then the launcher. A NAME not on
; the drive is run as NAME.R64 (sh_r64)
sh_run:
.ifndef IN_NUCLEUS
        jsr sh_r64
.endif
        jsr sh_arm
        jmp (sh_lrun)

.ifndef IN_NUCLEUS              ; (xdos64 runs no programs by name)

; sh_r64: an app made for run64 is NAME.R64 (docs/RESOURCES.md, Apps as
; NAME.R64): the name in BUF (k_len) without a "." that an OPEN on drive
; k_dev reads nothing from becomes NAME.R64, the arguments moved on 4
; (COUNT too) when the line has room; else BUF is left as it is
SH_LF = 14                      ; (a file number no shell keeps open)
sh_r64: ldx k_len
        beq @r
:       lda BUF-1,x             ; a "." in the name: taken as it is
        cmp #'.'
        beq @r
        dex
        bne :-
        lda k_len
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda #SH_LF
        ldx k_dev
        ldy #0
        jsr SETLFS
        sty sh_t                ; (Y 0: not 0 when it is not there)
        dec sh_t
        jsr OPEN                ; (no device: carry set, so not looked at)
        bcs @cl
        ldx #SH_LF
        jsr CHKIN
        bcs @cl
        jsr CHRIN               ; its first byte: read, or a timeout
        jsr READST
        sta sh_t
@cl:    jsr CLRCHN
        lda #SH_LF
        jsr CLOSE
        lda sh_t
        beq @r                  ; NAME is there
        ldx #0                  ; the line's end
:       lda BUF,x
        beq :+
        inx
        bne :-
:       cpx #88-4+1             ; (room for 4 more)
        bcs @r
:       lda BUF,x               ; the rest moved on 4, from its end
        sta BUF+4,x
        cpx k_len
        beq :+
        dex
        bne :-
:       ldy #0                  ; ".R64" after the name
:       lda sh_ext,y
        sta BUF,x
        inx
        iny
        cpy #4
        bne :-
        stx k_len
        lda COUNT
        clc
        adc #4
        sta COUNT
@r:     rts
sh_ext: .byte $2E, $52, $36, $34    ; ".R64"
.endif

sh_arm: jsr sh_hooked
        beq @hook
        lda IERROR
        sta k_old
        lda IERROR+1
        sta k_old+1
@hook:  lda sh_lhook
        sta IERROR
        lda sh_lhook+1
        sta IERROR+1
        rts

; sh_hooked: Z set when READY (IERROR) is a launcher's hook: the tape
; buffer's or the nucleus's
sh_hooked:
        lda IERROR+1
        cmp #>l_hook
        bne :+
        lda IERROR
        cmp #<l_hook
        beq @r
:       lda IERROR+1
        cmp #>N_HOOK
        bne @r
        lda IERROR
        cmp #<N_HOOK
@r:     rts

sh_file: .byte SHELL_FILE
        .assert .strlen(SHELL_FILE) <= K_NAME, error, "SHELL_FILE: at most 12 characters, without the //:"

        .segment "BSS"
sh_how: .res 1
sh_t:   .res 1                  ; (sh_r64)
sh_new: .res 1                  ; bit 7: the tiny preferences filled at this start
sh_lrun:  .res 2                ; the launcher's l_run and l_hook: the tape
sh_lhook: .res 2                ; buffer's, or the nucleus's
.ifdef SH_HICODE
        .segment "HICODE"
.else
        .segment "CODE"
.endif
.endif                          ; (LAUNCH_ONLY)
