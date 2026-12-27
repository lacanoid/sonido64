; ===========================================================================
; kick64 - the boot cartridge (docs/CARTRIDGE.md, KICK64): 8 KB at $8000
; (ROML), a Magic Desk / Domark cartridge (.crt type 19), whose ROM goes
; away when bit 7 is written to $DE00.
; The same image is inside KICK128 (cart/kick128.s), whose C128-mode front
; copies it to RAM at $8000: there it runs from RAM, as after step 1.
;
; At reset the KERNAL finds "CBM80" at $8004 and jumps here. KICK64:
; 1. copies its 8 KB into the RAM under it (a write to the ROM's place
;    goes to the RAM) and switches the ROM off: it runs from that copy;
; 2. RUN/STOP or C= held: plain BASIC (below);
; 3. does what the KERNAL's reset would (IOINIT; RAMTAS's results without
;    its slow RAM test; RESTOR; CINT; BASIC's INITV, INITCZ, INITMS's NEW
;    without the banner); before the program, the SIDs and the REU as
;    their reset leaves them (docs/CARTRIDGE.md, At start);
; 4. a screen: the machine (common/detect.inc, machine.inc, sidfind.inc,
;    uci.inc: the C64 or what it is, PAL or NTSC, the KERNAL, the REU, the
;    SIDs, the Ultimate), drives 8-11 as they answer (their status line:
;    the DOS), what it would boot, and a countdown of 2 seconds;
; 5. boots from the drive chosen (the last one booted from, in KEEP, else
;    8): a run64 disk (its boot sector, track 1 sector 0: "CBM", "RUN64")
;    as RUN64 would (common/runboot.inc: KEEP, the preferences, XDOS64 or
;    the shell by the launcher); a big drive with run64 installed: its
;    starter BOOT64 (look); another disk with a C128 boot sector: its
;    program, if it names one; else RUN64 if the disk has it, else C64 OS
;    (look), else the first file (LOAD"*",dev,1 and RUN).
; Keys: RETURN or SPACE boot now; 8 9 0 1 (F1 F3 F5 F7) the drive; D the
; directory (cursor keys, RETURN runs one); I INFO from the drive; B or
; RUN/STOP plain BASIC; S STAY; C the chosen drive's C64 OS (its button
; is there when the drive has it); any other key (or the mouse moved) stops
; the countdown.
; Before any of it starts, the copy at $8000-$9FFF is cleared (the wipe,
; from BASIC's input buffer), so nothing of KICK64 is left: "CBM80" gone,
; no vector changed. Plain BASIC is the KERNAL's own reset after the wipe.
; STAY (S; KEEP_DRIVE's KD_NOSTAY clear, the default): the header's first
; STUB_N bytes are kept at $8000 (the stub: "CBM80", cs_cold switching the
; ROM in), so a reset that leaves the ROM off comes back here; a program
; writing $8000-$8029 takes it away (Bench writes it back: KEEP_DRIVE's
; KD_KICK, set here when staying). Not from RAM (KICK128's C64 MODE).
; The EBR (rows 17-21): xdos64's REU blocks, read only.
; The mouse (a 1351 in port 1, common/ports.inc): a pointer once it moves;
; a click on a drive's row chooses it, on a button (COL_BTN, its key in
; COL_KEY) is its key; in the directory a click on a name runs it. A joystick in port 1 moves nothing, so its
; fire is no click.
;
; Built with C128 (cart/kick128.s, make kick128) it is KICK128's screen in
; C128 mode: run from the function ROM ($A100), its variables at $1300, the
; same screen on the VIC (40 columns): the machine, drives 8-11, what it
; boots: CLI128 (or IMON128, KEEP's shell's C128 build) when the drive has
; it, by RUN64's work (runboot.inc), else the disk's own C128 boot. Keys:
; as above, but B BASIC 7, C C64 MODE (KICK64 in C64 mode), K the 128's
; boot of the disk; no INFO (a C64 program). A click as above.
; ===========================================================================

        .include "sys.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
        .include "caps.inc"
        .include "release.inc"  ; RUN64_RELEASE (the Makefile)
        .include "builddate.inc"  ; RUN64_DATE
        .include "devset.inc"   ; DEVBUILD: make DEV=1 (the crash dump)
CD_DEV .set 0
.ifndef C128
.if .xmatch(DEVBUILD, "1")
CD_DEV .set 1                   ; bank 1, cart/kick64d.s: the crash dump
CD_NAMES = 1                    ;  (docs/XDOS.md); RUN64 boots run64 disks
        .include "crashdump.inc"
.endif
.endif

.ifdef C128
        .import go64, stay      ; (kick128.s: to C64 mode; back to PHOENIX)
        .export cold
.endif
        .include "cartstub.inc" ; (MD_BANK, MD_OFF; the header and the stub)
.ifndef C128
        .import __BSS_RUN__     ; (kick64.cfg: $CA80, 384 bytes)
.endif
CIA1_PRA = $DC00                ; keyboard columns (CIA1_PRB: ports.inc)
CIA2_PRA = $DD00                ; the serial bus: bit 7 DATA in (0: held)
IEC_DATA = $80
SID      = $D400                ; the SID (and where a second may be)
SCREEN   = $0400
COLRAM   = $D800
.ifdef C128
DIRBUF   = $2000                ; the directory's names, 16 bytes each
dtext    = $2A00                ; the drives' status lines (32 bytes each)
SPR_DATA = SPR7_IMAGE           ; the pointer (ports.inc): sprite 7's shape
.else
DIRBUF   = MEM_EDITOR           ; the directory's names, 16 bytes each
dtext    = MEM_EDITOR+$A00      ; the drives' status lines (32 bytes each)
SPR_DATA = $3FC0                ; the pointer (ports.inc): the VIC's bank 0
.endif
DIR_MAX  = 144                  ;  (2304 bytes, $C000-$C8FF; C128 $2000)
CD_TIME  = 120                  ; the countdown, in jiffies (2 s)
CD_WAIT  = 300                  ; the most to wait for the drive (5 s)
PROBE_T  = 15                   ; drives looked for again every 1/4 s

; the rows of the screen
R_TITLE = 0
R_MACH  = 2
R_DRV   = 8                     ; 8-11
R_PLAN  = 13
R_MSG   = 15
R_EBR   = 17                    ; the REU's EBR: its use, then its blocks
                                ;  (18-21, two a row)
R_KEYS  = 22
R_DLIST = R_MACH+2              ; the directory's first name (20 rows)

; T: A = a text for pt: its place after t_base (1-255, never 0)
.macro T txt
        .assert txt - t_base < 256, error, "kick64: a text past pt's reach"
        lda #<(txt - t_base)
.endmacro

        .segment "ZEROPAGE"
.ifndef C128
det_p:  .res 2                  ; (detect.inc; sid_at_z)
.endif
ptr:    .res 2                  ; (uci.inc; pstr)
zp_c:   .res 2                  ; the row on the screen
zp_d:   .res 2                  ; the row in the colours
.ifndef C128
sid_at_z = det_p
sid_of_z = zp_c
.endif
zp_s    = ptr

.ifndef C128
        .segment "HEADER"
; The header and the stub (STAY, docs/CARTRIDGE.md; common/cartstub.inc,
; the same source as the copies Bench writes): these first CS_N bytes are
; left in the RAM at $8000 when KICK64 stays, the ROM off, so a reset that
; leaves the ROM off (SYS 64738, a program's reset, the U64's) still finds
; "CBM80". The RAM's cs_cold switches the ROM in, and the next instruction
; is then the ROM's: the same bytes, JMP cold. Only the stub's JMP differs:
; cs_none, reached when no ROM came in (no cartridge now): the mark taken
; away, the KERNAL's own reset. cs_basic: plain BASIC while staying.
        cart_stub cold
STUB_N = CS_N
.endif

        .segment "CODE"

.ifdef C128
; cold: from KICK128's front (PHOENIX's call, the KERNAL in, the I/O in):
; the stack kept for the 128's own boot (K: back to PHOENIX)
cold:   tsx
        stx k_sp
        cld
        lda PF_BORDER           ; the 128's colours, put back by leave
        sta k_cols
        lda PF_BG
        sta k_cols+1
        lda COLOR
        sta k_cols+2
        lda #<read_ports        ; (the tests put a fake there)
        sta rp_v+1
        lda #>read_ports
        sta rp_v+2
        lda #$4C
        sta rp_v
        lda MMU_CR              ; the file names (in this ROM) from the
        and #$0C                ;  KERNAL's bank 12 (the internal function
        lsr a                   ;  ROM at $8000, the KERNAL, the I/O; bits
        lsr a                   ;  2-3 = 1) or 13 (the external: 2)
        clc
        adc #11
        tax
        lda #0                  ; (LOAD's data: bank 0)
        jsr SETBNK
        cli
.else
cold:   sei
        ldx #$FF
        txs
        cld
.if CD_DEV
kd_in:  lda #1                  ; to bank 1 (cart/kick64d.s): the crash
        sta MD_BANK             ;  dump, then back at kd_in+13; without a
        .res 8, $EA             ;  bank 1 (KICK128's copy in RAM): NOPs
        .assert kd_in = KD_IN, error, "kick64: KD_IN"
.endif
        ldy #<CART_COLD         ; the 8 KB to the RAM under the ROM
        sty zp_c
        lda #>CART_COLD
        sta zp_c+1
        ldx #$20
:       lda (zp_c),y
        sta (zp_c),y
        iny
        bne :-
        inc zp_c+1
        dex
        bne :-
        lda #$FF                ; the variables ($CA80-$CBFF, kick64.cfg)
        ldx #$BF                ;  as the ROM's padding left them before
:       sta __BSS_RUN__,x
        sta __BSS_RUN__+$C0,x
        dex
        cpx #$FF
        bne :-
        ldx #0                  ; a cartridge? (KICK128's C64 MODE: RAM)
        lda #$4C                ; the ROM's cs_jmp (JMP): a write goes to
        dec cs_jmp              ;  the RAM under it, the ROM reads the same
        cmp cs_jmp
        sta cs_jmp              ; (the RAM's byte back)
        bne :+
        inx
:       stx k_cart
        lda #MD_OFF             ; the ROM off: the same code goes on in RAM
        sta MD_BANK
        jsr keep_ok             ; STAY: KEEP's (KD_NOSTAY clear), else on
        stx k_kv
        lda #1
        bcc :+
        lda KEEP_DRIVE
        and #KD_NOSTAY
        eor #KD_NOSTAY          ; (KD_NOSTAY = $20: not 0 when staying)
:       sta k_stay
        jsr IOINIT
        lda #$7F                ; RUN/STOP (bit 7) or C= (bit 5) held:
        sta CIA1_PRA            ;  plain BASIC
held:   lda CIA1_PRB
        and #$A0
        cmp #$A0
        beq :+
        jmp basic
:       lda #0                  ; RAMTAS's results, without its RAM test
        tay                     ; (about 1.5 s): pages 0, 2 and 3 cleared
:       sta R6510+1,y
        sta BUF,y
        sta IERROR,y
        iny
        bne :-
        lda #<TBUFFR
        sta TAPE1
        lda #>TBUFFR
        sta TAPE1+1
        ldx #<(MEM_TPA-1)       ; BASIC's RAM: $0800-$9FFF
        ldy #>(MEM_TPA-1)
        clc
        jsr MEMBOT
        ldx #<(MEM_TPA_END+1)
        ldy #>(MEM_TPA_END+1)
        clc
        jsr MEMTOP
        lda #>SCREEN
        sta HIBASE
        jsr RESTOR
        jsr CINT
        jsr INITV               ; BASIC's vectors, CHRGET, its pointers
        jsr INITCZ
        lda #0                  ; INITMS's NEW, without the message: an
        sta MEM_TPA             ;  empty program, VARTAB after it, then
        sta MEM_TPA+1           ;  RUNC (TXTPTR, DATPTR, ARYTAB, STREND,
        lda #<(MEM_TPA+2)       ;  FRETOP, TEMPPT, CLALL): a READY after
        sta VARTAB              ;  a failed LOAD is safe to RUN
        lda #>(MEM_TPA+2)
        sta VARTAB+1
        jsr RUNC
        lda #$FF                ; direct mode
        sta CURLIN+1
        cli
.endif
        lda #0                  ; the drive: KEEP's shell's, 8-11, else 8
        sta sel
        lda k_sig
        cmp #'S'
        bne :+
        lda k_sig+1
        cmp #'H'
        bne :+
        lda k_shdev
        sec
        sbc #8
        cmp #4
        bcs :+
        sta sel
:       jsr machine             ; the tests (fast: no drive yet)
        lda #0
        ldx #3
:       sta dpres,x
.ifndef C128
        sta dhas,x
.endif
        dex
        bpl :-
        sta plan
        sta dmode
        jsr mouse_init          ; (ports.inc: the pointer when it moves)

; ---------------------------------------------------------------------------
; The screen and its loop

menu:
.ifdef C128
        ldx k_sp                ; (C128: PHOENIX's frames kept above)
.else
        ldx #$FF
.endif
        txs
        lda #0
        sta dmode
        jsr draw
        lda #1
        sta cd_on
        sei                     ; the time from here
        lda TIME+2
        sta t0
        lda TIME+1
        sta t0+1
        cli
        lda #$FF
        sta tprobe              ; (the drives looked for at once)
mloop:  jsr probe
        jsr GETIN
        bne :+
        jsr mpoll               ; (a click: carry set, A its key)
        bcc :++
:       jsr key
:       lda cd_on
        beq mloop
        sei                     ; el: the jiffies since
        lda TIME+2
        sec
        sbc t0
        sta el
        lda TIME+1
        sbc t0+1
        sta el+1
        cli
        lda plan
        beq @wait
        bmi mloop               ; (an error: shown, the countdown stopped)
        lda el+1
        bne @go
        lda el
        cmp #CD_TIME
        bcs @go
        jsr cd_show
        jmp mloop
@go:    jmp boot
@wait:  lda el+1                ; the drive not there yet: up to 5 s
        cmp #>CD_WAIT
        bcc @show
        lda el
        cmp #<CD_WAIT
        bcc @show
        lda #$FF                ; not there
        sta plan
        lda #0
        sta cd_on
        jsr t_notthere
        jmp mloop
@show:  jsr cd_show
        jmp mloop

; menu2: the screen again, no countdown (back from the directory)
menu2:
.ifdef C128
        ldx k_sp                ; (C128: PHOENIX's frames kept above)
.else
        ldx #$FF
.endif
        txs
        lda #0
        sta dmode
        jsr draw
        jsr cd_stop
        jmp mloop

; seldrv: drive = the chosen one, A too; numdrv: A's (0-3)
seldrv: lda sel
numdrv: clc
        adc #8
        sta drive
        rts

; key: A = the key
key:    ldx #NKEYS-1
:       cmp keys,x
        beq @k
        dex
        bpl :-
        jmp cd_stop             ; another: the countdown stops
@k:     lda key_hi,x
        pha
        lda key_lo,x
        pha
        rts

.ifdef C128
keys:   .byte 13, ' ', '8', '9', '0', '1', $85, $86, $87, $88, 'D', 'B', $03, 'C', 'K'
NKEYS = * - keys
.define KEY_ADDR k_boot-1, k_boot-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, dir-1, basic-1, basic-1, k_c64-1, k_c128-1
.else
keys:   .byte 13, ' ', '8', '9', '0', '1', $85, $86, $87, $88, 'D', 'I', 'B', $03, 'S', 'C'
NKEYS = * - keys
.define KEY_ADDR k_boot-1, k_boot-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, k_drv-1, dir-1, k_info-1, basic-1, basic-1, k_stay_t-1, k_c64os-1
.endif
key_lo: .lobytes KEY_ADDR
key_hi: .hibytes KEY_ADDR

k_drv:  dex                     ; (X: the key's place in keys, 2-9)
        dex
        txa
        and #3
        sta sel
        lda #0
        sta plan
.ifndef C128
        ldx sel                 ; (looked for again: a card changed)
        sta dhas,x
.endif
        jsr draw_drives
        jsr draw_plan
.ifndef C128
        jsr draw_keys
.endif
        jsr probe_sel
        jmp cd_stop

.ifndef C128
; k_stay_t: S, the STAY button: on or off (only from a cartridge)
k_stay_t:
        lda k_cart
        beq :+
        lda #1
        sta k_tog
        lda k_stay
        eor #1
        and #1
        sta k_stay
        jsr draw_keys
:       jmp cd_stop
.endif

.ifndef C128
; k_c64os: C, the C64 OS button: the chosen drive's C64 OS, if it has it
k_c64os:
        jsr hasos
        beq :+
        lda #6
        sta plan
        bne boot
:       jmp cd_stop
.endif

; k_boot: RETURN: boot now; after an error, try again
k_boot: lda plan
        beq :+
        bpl boot
:       lda #0
        sta plan
        jsr probe_sel
        lda plan
        beq @no
        bpl boot
        rts
@no:    jmp t_notthere

.ifdef C128
; k_c64: C64 MODE: KICK64 to RAM and C64MODE (kick128.s)
k_c64:  jsr ptr_off
        jmp go64

; k_c128: the 128's own boot of the disk (PHOENIX goes on to it)
k_c128: jsr leave
        ldx k_sp
        txs
        jmp stay
.else
k_info: jsr cd_stop
        jsr seldrv
        ldx #n_info-names
        jsr bname
        jsr exists
        bcc :+
        jmp t_status
:       lda #0
        ldx #4
        jmp plain
.endif

; ---------------------------------------------------------------------------
; Booting

boot:   jsr seldrv
        lda plan
.if CD_DEV
        cmp #1                  ; (DEV: a run64 disk by its RUN64, which
        beq @run64              ;  saves a crash dump)
.endif
        cmp #1
        bne @plain
        ; a run64 disk: RUN64's work (runboot.inc), as on a fresh machine
        jsr leave
        jsr rb_keep             ; KEEP's tiny preferences
.ifdef C128
        lda r64sec              ; (C128: the shell's file on any disk; the
        beq @go                 ;  boot sector's preferences on run64's)
.endif
        jsr bb_take             ; the boot sector's (still in sector)
@go:    jmp rb_go               ; KEEP, the colours, the line, the shell
@plain:
.ifdef C128
        jmp k_c128              ; (C128: the disk's own boot)
.else
        cmp #2
        bne @name
        ldx #0                  ; the C128 boot sector's program
:       lda pname,x
        sta BUF,x
        beq :+
        inx
        bne :-
:       jmp plain               ; (A = 0)
@run64: lda #3                  ; (DEV)
@name:  pha                     ; 3-6: a file by its name (names)
        tay
        ldx plan_n-3,y
        ldy sel
        jsr rname
        pla
        ldy #0
        cmp #4                  ; the first file, as LOAD"*",8,1; the
        bne :+                  ;  rest as LOAD"NAME",8
        iny
:       tya
        ; (falls into plain)
.endif

; plain: load BUF (X bytes) from the drive, secondary A, and RUN it, as
; LOAD and RUN typed: the loader (KLOAD) in the tape buffer, after the wipe
plain:  stx ld_n0
        sta ld_sa0
        jsr leave
        ldx #<(__KLOAD_SIZE__-1)
:       lda __KLOAD_LOAD__,x
        sta __KLOAD_RUN__,x
        dex
        cpx #$FF
        bne :-
        lda drive
        sta ld_dev
        lda ld_n0
        sta ld_n
        lda ld_sa0
        sta ld_sa
        lda #$80                ; "SEARCHING FOR", "LOADING" shown
        jsr SETMSG
        lda #<ld_go
        ldx #>ld_go
        jmp wipe

; rb_go's end (RB_RUN): the wipe, then the launcher's l_run
kk_lrun:
        lda #<l_run
        ldx #>l_run
        jmp wipe

.ifndef C128
; rb_go's RB_FAIL (the shell not on the drive, rb_check said why): the
; wipe, then BASIC's READY under the lines
kk_fail:
        lda #<READY
        ldx #>READY
        jmp wipe
.endif

.ifdef C128
; basic: BASIC 7's READY (its warm start), no boot
basic:  jsr leave
        lda SYSTEM_VECTOR
        ldx SYSTEM_VECTOR+1
.else
; basic: plain BASIC: the wipe, then the KERNAL's reset (no "CBM80" now);
; staying, the stub's cs_basic (the KERNAL's reset would find it)
basic:  jsr stays
        lda RESETV
        ldx RESETV+1
        bcc :+
        lda #<cs_basic
        ldx #>cs_basic
:
.endif
        ; (falls into wipe)

; wipe: A/X where to go after $8000-$9FFF are cleared (from BUF+48);
; staying (STAY), the stub kept, its JMP to cs_none
wipe:   pha
        txa
        pha
.ifndef C128
        jsr hw_reset            ; the SIDs, the REU: as after a reset
.endif
        ldx #<(__WIPE_SIZE__-1)
:       lda __WIPE_LOAD__,x
        sta __WIPE_RUN__,x
        dex
        bpl :-
.ifndef C128
        jsr keep_ok             ; STAY into KEEP (when it is valid), and
        bcc :+                  ;  KD_KICK: set only when staying (the
        lda KEEP_DRIVE          ;  stub left, for Bench to write back)
        and #<~KD_KICK
        ldx k_cart
        beq @k                  ; (no cartridge: KD_NOSTAY as it was)
        ora #KD_NOSTAY
        ldx k_stay
        beq @k
        eor #KD_NOSTAY|KD_KICK
@k:     sta KEEP_DRIVE
:       jsr stays
        bcc @w
        lda #<cs_none
        sta cs_jmp+1
        lda #>cs_none
        sta cs_jmp+2
        lda #STUB_N
        sta wp_y
@w:
.endif
        pla
        sta wp_to+1
        pla
        sta wp_to
        ldx #$FA
        txs
        jmp wp_go

; leave: the machine as at power-on for the program: the screen and its
; colours (CINT), the vectors, no keys waiting, STATUS 0, the pointer off
leave:  jsr ptr_off
        jsr RESTOR
        jsr CINT
        lda #0
        sta NDX
        sta STATUS              ; (the probes left 128: not there)
.ifdef C128
        tax                     ; (the banks of LOAD and the names: 0)
        jsr SETBNK
        lda k_cols              ; the colours as KICK128 found them (CINT
        sta PF_BORDER           ;  does not set the 128's border and
        lda k_cols+1            ;  background)
        sta PF_BG
        lda k_cols+2
        sta COLOR
.endif
        rts

.ifndef C128
; stays: carry set when KICK64 stays (a cartridge, STAY on)
stays:  clc
        lda k_cart
        beq :+
        lda k_stay
        beq :+
        sec
:       rts

; keep_ok: carry set, X = 1 when KEEP has its "SH" and the tiny
; preferences' mark; else carry clear, X = 0
keep_ok:
        ldx #0
        lda k_sig
        cmp #'S'
        bne @no
        lda k_sig+1
        cmp #'H'
        bne @no
        lda KEEP_MARK
        cmp #BB_P
        bne @no
        inx                     ; (carry set by the CMP)
        rts
@no:    clc
        rts
.endif

RB_RUN = kk_lrun
.ifndef C128
RB_FAIL = kk_fail
.endif
.define KICK64_VERSION  "0.08"  ; its own (0.86 DESK, CARDS; 0.84 the SIDs; 0.82 8-11 aligned; 0.74 uci.inc): 0.01 in
.define KICK128_VERSION "0.06"  ;  0.71, 0.02 in 0.72 (KICK128 0.01), 0.03 STAY
.ifdef C128
t_hello: .byte $93, "KICK128 ", KICK128_VERSION
.elseif CD_DEV
t_hello: .byte $93, "KICK64 ", KICK64_VERSION, " DEV"
.else
t_hello: .byte $93, "KICK64 ", KICK64_VERSION
.endif
        .byte ", ", RUN64_DATE, 13, 0
t_title = t_hello+1             ; (pstr ends at the 13)

.ifndef C128
; the names to open (bname), each to its 0. What a big drive (partitions
; and folders) may have at the root of its current partition: run64's
; starter (INSTALLER, docs/INSTALL.md) and C64 OS's booter, a BASIC
; program of that name (its User's Guide: LOAD"1//:C64OS",10 and RUN)
names:
n_info:  .byte "INFO", 0
n_run64: .byte "RUN64", 0
n_first: .byte "*", 0
n_boot:  .byte "//:BOOT64", 0
n_c64os: .byte "//:C64OS", 0
n_gp:    .byte "G-P", 0
n_cd:    .byte "CD//", 0
plan_n:  .byte n_run64-names, n_first-names, n_boot-names, n_c64os-names
DH_RUN64 = 1                    ; dhas: run64 is installed there
DH_C64OS = 2                    ;  C64 OS is
DH_ROOT  = $40                  ;  the names without "//:" (look)
DH_SEEN  = $80                  ;  looked at

; bname: the name at names+X to BUF; X = its length. rname: a "//:" name
; as drive Y (0-3) takes it
rname:  cpx #n_boot-names
        bcc bname
        lda dhas,y
        asl a                   ; (DH_ROOT)
        bpl bname
        inx
        inx
        inx
bname:  ldy #0
:       lda names,x
        sta BUF,y
        beq :+
        inx
        iny
        bne :-
:       tya
        tax
        rts
.endif

; ---------------------------------------------------------------------------
; The drives

; probe: every 1/4 s, the drives not there yet; the chosen one's plan
probe:  lda TIME+2
        sec
        sbc tprobe
        cmp #PROBE_T
        bcs :+
        rts
:       lda TIME+2
        sta tprobe
        ldx #0
@d:     stx di
        lda dpres,x
        bne @n
        txa
        clc
        adc #8
        jsr there
        bcs @n
        ldx di
        lda #1
        sta dpres,x
        jsr dstat               ; its status line: the DOS
        ; (the place for the drive's KIND: a nybble per drive 8-11 in KEEP
        ;  $0138-$0139, from this status line; planned, with the drivers')
        ldx di
        jsr draw_drive
@n:     ldx di
        inx
        cpx #4
        bne @d
.ifndef C128
        lda plan                ; then one drive a time looked at (look),
        bne look_n              ;  after the chosen one's plan
        ldx sel
        lda dpres,x
        beq look_n
.endif
probe_sel:
        lda plan                ; the chosen drive there, its plan not made
        bne @r
        ldx sel
        lda dpres,x
        beq @r
        jsr mkplan
        jsr draw_plan
@r:     rts

.ifndef C128
; look_n: a drive there and not looked at yet: look
look_n: ldx #3
:       lda dpres,x
        beq :+
        lda dhas,x
        beq look
:       dex
        bpl :--
        rts

; look: what is installed on drive X (0-3) into dhas, and its row. Only a
; drive with folders can have it: "G-P" answers with its partition's type
; (1-$2F, not a digit), and nothing on it is changed; refused, "CD//" (to
; the root) is tried, for a drive with folders and no G-P (VICE's: its
; "//:NAME" does not work, so there the names alone, DH_ROOT). A 1541 or
; 1581 refuses both at once, the disk not touched. The partition stays as
; it is. No C64 OS on the Ultimate's IEC drive: it does not run from it
; (docs/CARTRIDGE.md)
look:   stx di
        txa
        jsr numdrv
        ldx #n_gp-names
        jsr ask
        bcs ask_r               ; (busy: the next time)
        lda st_d
        cmp #'0'
        lda #DH_SEEN
        bcc @yes
        ldx #n_cd-names
        jsr ask
        lda st_d
        cmp #'0'
        beq @root
        lda #DH_SEEN
        ldx di
        sta dhas,x
        rts
@root:  lda #DH_SEEN|DH_ROOT
@yes:   ldx di
        sta dhas,x
        ldx #n_boot-names
        jsr @there
        bcs :+
        inc dhas,x
:       lda uci_kind
        beq :+
        lda UCI_IEC_ID
        cmp drive
        beq @draw
:       ldx #n_c64os-names
        jsr @there
        bcs @draw
        inc dhas,x
        inc dhas,x
@draw:  ldx di
        jsr draw_drive
        jmp draw_keys
@there: ldy di
        jsr rname
        jsr exists
        ldx di
        rts

; hasos: not 0 when the chosen drive has C64 OS
hasos:  ldx sel
        lda dhas,x
        and #DH_C64OS
        rts

; ask: the command names+X to the drive, its answer (stbuf, st_d); carry
; set: not there
ask:    jsr bname
        txa
        jsr st_opn
        bcs ask_r
        jsr st_read
        jsr st_close
        clc
ask_r:  rts
.endif

; bus_busy: carry set while a device holds the bus's DATA line: a 1541
; does from its reset until it can take ATN (about 1.5 s); ATN then would
; hang the KERNAL, which waits for DATA forever (docs/CARTRIDGE.md)
bus_busy:
        lda CIA2_PRA
        eor #IEC_DATA
        asl a
        rts

; there: carry set when drive A does not answer (or the bus is busy)
there:  sta drive
        jsr bus_busy
        bcs @r
        lda #0
        sta STATUS
        lda drive
        jsr LISTEN
        lda #$6F
        jsr SECOND
        jsr UNLSN
        lda STATUS
        asl a
@r:     rts

; dstat: drive di's status line into dtext: its message ("CBM DOS V2.6
; 1541" after a reset, "OK" later)
dstat:  jsr st_open
        bcs @r
        jsr st_read
        jsr st_close
        lda di
        asl a
        asl a
        asl a
        asl a
        asl a
        tax                     ; X: dtext's place (32 bytes a drive)
        ldy #0
:       iny                     ; after the first comma
        cpy stn
        bcs @end
        lda stbuf-1,y
        cmp #','
        bne :-
@c:     cpy stn
        bcs @end
        lda stbuf,y
        cmp #','
        beq @end
        sta dtext,x
        inx
        iny
        txa
        and #$1F
        cmp #29
        bne @c
@end:   lda #0
        sta dtext,x
@r:     rts

; mkplan: what drive sel would boot, the first of these: plan 1 a run64
; disk (its boot sector), 5 run64 installed (a big drive's BOOT64), 2 a
; C128 boot sector's program (pname), 3 RUN64, 6 C64 OS, 4 the first file;
; $FF an error (stbuf: the drive's answer)
.ifdef C128
; mkplan: what drive sel would boot in C128 mode: plan 1 the shell's C128
; build (sh_pick: CLI128 or IMON128) is on the disk, 2 the disk's own C128
; boot; $FF an error. r64sec: the boot sector is run64's
mkplan: jsr seldrv
        lda #0
        sta sector
        sta r64sec
        lda drive
        jsr bb_read
        bcs :+
        inc r64sec
:       jsr sh_pick
        ldy #0
:       lda sh_names,x
        beq :+
        sta BUF,y
        inx
        iny
        bne :-
:       tya
        tax
        jsr exists
        bcs :+
        lda #1
        sta plan
        rts
:       lda st_d                ; 62: not there: the disk's own boot
        cmp #'6'
        bne @err
        lda st_d+1
        cmp #'2'
        bne @err
        lda #2
        sta plan
        rts
@err:   lda #$FF
        sta plan
        lda #0
        sta cd_on
        jmp t_status
.else
mkplan: jsr seldrv
        lda #0
        sta sector
        lda drive
        jsr bb_read             ; (prefs.inc: U1 of track 1, sector 0)
        bcs :+
        lda #1                  ; run64's
        sta plan
        lda k_kv                ; STAY: the sector's, when KEEP had none
        ora k_tog               ;  and it was not changed here
        bne @r
        lda a:sector+BB_MARK
        cmp #BB_P
        bne @r
        lda a:sector+BB_MARK+KEEP_DRIVE-KEEP_MARK
        and #KD_NOSTAY
        eor #KD_NOSTAY
        sta k_stay
@r:     rts
:       ldx sel                 ; run64 installed?
        lda dhas,x
        bne :+
        jsr look
:       ldx sel
        lda dhas,x
        lsr a
        lda #5
        bcs @set
        ldx #2                  ; a C128 boot sector: "CBM"
:       lda sector,x
        cmp bb_cbm,x
        bne @file
        dex
        bpl :-
        ldy #7                  ; its message, to a 0
:       lda sector,y
        beq :+
        iny
        cpy #BB_N
        bcc :-
        bcs @file
:       ldx #0                  ; then its program's name, to a 0
:       iny
        cpy #BB_N
        bcs @file
        lda sector,y
        beq :+
        sta pname,x
        inx
        cpx #16
        bcc :-
:       lda #0
        sta pname,x
        txa
        beq @file
        lda #2
@set:   sta plan
        rts
@file:  ldx #n_run64-names      ; RUN64 on the disk?
        jsr bname
        jsr exists
        lda #3
        bcc @set
        jsr hasos               ; C64 OS?
        beq :+
        lda #6
        bne @set
:       lda st_d                ; 62: not there; else the drive's error
        cmp #'6'
        bne @err
        lda st_d+1
        cmp #'2'
        bne @err
        ldx #n_first-names      ; the first file
        jsr bname
        jsr exists
        lda #4
        bcc @set
@err:   lda #$FF
        sta plan
        lda #0
        sta cd_on
        jmp t_status
.endif

; exists: carry clear when the file BUF (X bytes) opens on the drive
; (stbuf, st_d: the drive's answer)
exists: stx ex_n
        jsr st_open
        bcs @r
        lda ex_n
        ldx #<BUF
        ldy #>BUF
        jsr open2
        jsr st_read
        php
        lda #2
        jsr CLOSE
        jsr st_close
        plp
@r:     rts

; open2: file 2, the name as for SETNAM
open2:  jsr SETNAM
        lda #2
        ldx drive
        ldy #0
        jsr SETLFS
        jmp OPEN

; st_open: the command channel (15) to the drive; carry set: not there;
; st_opn: with the command in BUF, A its length
st_open:
        lda #0
st_opn: sta col                 ; (free here)
        lda #'7'                ; (no answer: "75")
        sta st_d
        lda #'5'
        sta st_d+1
        lda #0
        sta stn
        jsr bus_busy            ; (a drive starting: not there yet)
        bcs :+
        lda col
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda #15
        ldx drive
        tay
        jsr SETLFS
        jsr OPEN
        bcs :+
        jsr READST
        cmp #$80
        bcc :+
        jsr st_close
        sec
:       rts

; st_read: the drive's answer into stbuf (stn bytes), st_d its digits;
; carry clear when "00"
st_read:
        ldx #15
        jsr CHKIN
        bcc :+
        jsr CLRCHN
        lda #0                  ; (no answer: "75", nothing to show)
        sta stn
        sec
        rts
:       ldy #0
:       jsr CHRIN
        cmp #13
        beq :+
        sta stbuf,y
        iny
        cpy #38
        bcs :+
        jsr READST
        beq :-
:       sty stn
        jsr CLRCHN
        lda stbuf
        sta st_d
        lda stbuf+1
        sta st_d+1
        lda st_d
        ora st_d+1
        cmp #'0'+1
        rts

st_close:
        lda #15
        jmp CLOSE

; ---------------------------------------------------------------------------
; The directory: the drive's programs, one chosen with the cursor keys

dir:    jsr cd_stop
        jsr seldrv
        ldx sel
        lda dpres,x
        bne :+
        jmp t_notthere
:       lda #1                  ; (a click on a name runs it: mhit)
        sta dmode
        jsr clear
        ldx #R_MACH
        ldy #1
        jsr at
        lda #<t_dir
        ldy #>t_dir
        jsr pstr
        lda drive
        jsr pdec
        ldx #24
        ldy #1
        jsr at
        lda #<t_dkeys
        ldy #>t_dkeys
        jsr pstr
        jsr st_open
        bcc :+
        jmp @back
:       lda #1
        ldx #<t_dollar
        ldy #>t_dollar
        jsr open2
        ldx #2
        jsr CHKIN
        lda #0
        sta dn
        sta di                  ; (the first line: the disk's name)
        jsr CHRIN               ; the load address
        jsr CHRIN
@line:  jsr CHRIN               ; the link
        sta ex_n
        jsr CHRIN
        ora ex_n
        beq @end
        jsr READST
        bne @end
        jsr CHRIN               ; the blocks
        jsr CHRIN
        ldy #0                  ; the line, to its 0
@ch:    jsr CHRIN
        beq @eol
        cpy #38
        bcs :+
        sta stbuf,y
        iny
:       jsr READST
        beq @ch
@eol:   lda #0
        sta stbuf,y
        jsr dline
        jsr READST
        beq @line
@end:   jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr st_read
        jsr st_close
        lda dn
        bne @list
        jsr t_status            ; (none: the drive's answer)
@back:  jsr getk
        jmp menu2
@list:  lda #0
        sta dtop
        sta dcur
@draw:  jsr dlist
@k:     jsr getk
        cmp #$11                ; CRSR down
        bne :+
        ldx dcur
        inx
        cpx dn
        bcs @k
        stx dcur
        txa
        sec
        sbc dtop
        cmp #20
        bcc @draw
        inc dtop
        bne @draw
:       cmp #$91                ; CRSR up
        bne :+
        ldx dcur
        beq @k
        dex
        stx dcur
        cpx dtop
        bcs @draw
        stx dtop
        bcc @draw
:       cmp #13
        beq @run
        cmp #$03                ; RUN/STOP, <-: back
        beq :+
        cmp #$5F
        bne @k
:       jmp menu2
@run:   lda dcur
        jsr dname
        ldy #0
:       lda (zp_s),y
        beq :+
        sta BUF,y
        iny
        cpy #16
        bne :-
:       tya
        tax
        lda #1                  ; as LOAD"NAME",8,1
        jmp plain

; dline: the line in stbuf: its name between quotes, then its type; a PRG
; kept in DIRBUF (the first line is the disk's name: skipped)
dline:  lda di
        bne :+
        inc di
        rts
:       ldy #0
:       lda stbuf,y
        beq @r
        iny
        cmp #'"'
        bne :-
        sty ex_n                ; the name's start
:       lda stbuf,y
        beq @r
        iny
        cmp #'"'
        bne :-
:       lda stbuf,y             ; its type, after the spaces
        iny
        cmp #' '
        beq :-
        cmp #'P'
        bne @r
        lda stbuf,y
        cmp #'R'
        bne @r
        lda stbuf+1,y
        cmp #'G'
        bne @r
        lda dn
        cmp #DIR_MAX
        bcs @r
        jsr dname
        ldx ex_n
        ldy #0
:       lda stbuf,x
        cmp #'"'
        beq :+
        sta (zp_s),y
        inx
        iny
        cpy #16
        bne :-
:       lda #0
:       cpy #16
        beq :+
        sta (zp_s),y
        iny
        bne :-
:       inc dn
@r:     rts

; dname: zp_s = DIRBUF + A * 16
dname:  ldx #0
        stx zp_s+1
        asl a
        rol zp_s+1
        asl a
        rol zp_s+1
        asl a
        rol zp_s+1
        asl a
        rol zp_s+1
        sta zp_s
        lda zp_s+1
        clc
        adc #>DIRBUF
        sta zp_s+1
        rts

; dlist: 20 names from dtop, dcur's in COL_SEL
dlist:  lda #0
        sta di
@r:     lda di
        clc
        adc #R_MACH+2
        tax
        jsr prow
        lda di
        clc
        adc dtop
        cmp dn
        bcs @n
        sta ex_n
        cmp dcur
        bne :+
        lda #COL_SEL
        jsr row
:       ldy #2
        sty col
        lda ex_n
        jsr dname
        ldy #0
:       sty dy
        lda (zp_s),y
        beq @n
        jsr pchr
        ldy dy
        iny
        cpy #16
        bne :-
@n:     inc di
        lda di
        cmp #20
        bne @r
        rts

; ---------------------------------------------------------------------------
; The machine: what the quick tests find (no drive)

.ifdef C128
machine:
        lda #CM_C128            ; (C128 mode: the KERNAL's PAL flag)
        ldx PALNTS
        beq :+
        ora #CM_PAL
:       sta mach
        lda #1
        sta m128
        rts
.else
machine:
        jsr uci_detect          ; (uci.inc: uci_kind)
        ldx uci_kind
        jsr det_type            ; (machine.inc: A CT_ bits, Y CM_C128)
        sta mtype
        sty m128
        jsr det_mach            ; (detect.inc: CM_ bits, det_rlast)
        sta mach
        lda m128                ; the SIDs (sidfind.inc; not $DE00: the
        jmp sid_find            ;  cartridge's place, a write there would
                                ;  switch it on again)

; hw_reset: what the tests and the EBR's reads wrote, as the reset line
; leaves it (from wipe): the SIDs
; at $D400, $D420, $D500 all 0 (their reset pin clears them), the REU's
; registers (its reset's: addresses 0, length $FFFF, no interrupts)
hw_reset:
        lda #0
        ldx #$18
:       sta SID,x
        sta SID+$20,x
        sta SID+$100,x
        dex
        bpl :-
        lda mach
        and #CM_REU
        beq @r
        ldx #REU_ACR-REU_C64
:       lda reu_rst,x
        sta REU_C64,x
        dex
        bpl :-
@r:     rts
reu_rst: .byte 0, 0, 0, 0, 0, $FF, $FF, 0, 0    ; REU_C64 ... REU_ACR
.endif

; ---------------------------------------------------------------------------
; Drawing

draw:   lda #COL_FRAME
        sta PF_BORDER
        lda #COL_INK
        sta PF_BG
        jsr clear
        ldx #R_MACH             ; the machine
        jsr label
        jsr m_name
.ifndef C128                    ; (C128 mode: the machine only)
        ldx #R_MACH+1           ; the KERNAL
        jsr label
        lda mach
        and #CM_JIFFY
        beq :+
        T t_jiffy
        jsr pt
        jmp @reu
:       ldx #NKREV-1
:       lda krev_b,x
        cmp KERNAL_REV
        beq :+
        dex
        bpl :-
        lda #'$'
        jsr pchr
        lda KERNAL_REV
        jsr phex
        jmp @reu
:       lda krev_lo,x
        ldy krev_hi,x
        jsr pstr
@reu:   ldx #R_MACH+2           ; the REU
        jsr label
        lda mach
        and #CM_REU
        bne :+
        T t_none
        jsr pt
        jmp @sid
:       ldx #8
:       lda det_banks,x
        cmp det_rlast
        beq :+
        dex
        bne :-
:       ldy #0                  ; 64 KB << X, from 4 1 MB << (X - 4)
        sty pw+1
        lda #64
        cpx #4
        php
        bcc @s
        txa
        sbc #4
        tax
        lda #1
@s:     dex
        bmi :+
        asl a
        rol pw+1
        bcc @s                  ; (always)
:       sta pw
        jsr pdw
        plp
        T t_mb
        bcs :+
        T t_kb
:       jsr pt
@sid:   ldx #R_MACH+3           ; the SIDs
        jsr label
        lda sid_os
        jsr sidname
        T t_d400
        jsr pt
        lda nsid
        cmp #2
        bcc @ult
        T t_comma
        jsr pt
        lda sid_os+1
        jsr sidname
        T t_at
        jsr pt
        lda sid_hi+1
        jsr phex
        lda sid_lo+1
        jsr phex
        lda nsid                ; (more: how many)
        sec
        sbc #1
        cmp #2
        bcc @ult
        adc #'0'-2
        pha
        T t_more
        jsr pt
        pla
        jsr pchr
@ult:   ldx #R_MACH+4           ; the Ultimate
        jsr label
        lda uci_kind
        bne :+
        T t_noult
        jsr pt
        jmp @drv
:       asl a
        asl a
        adc #<(t_kinds-4-t_base)
        jsr pt
        jsr firmware
        T t_iec
        jsr pt
        lda UCI_IEC_ID
        jsr pdec
.endif
@drv:   jsr draw_drives
        jsr draw_plan
.ifndef C128
        jsr draw_reu
.endif
        jmp draw_keys

.ifndef C128
; draw_reu: the REU's EBR (xdos64's, read only: reulist.inc, reufree.inc):
; XDOS's partition and the free space, then the blocks kept, two a row
draw_reu:
        lda mach
        and #CM_REU
        bne :+
        rts
:       ldx #R_EBR
        ldy #1
        jsr at
        T t_ebr
        jsr pt
        lda #10
        sta col
        lda det_rlast
        jsr rl_read
        bcc :+
        T t_noebr           ; none: a fresh REU, nothing recorded
        jmp pt
:       lda det_rlast
        jsr reu_free
        T t_noxdos
        ldx rf_xp
        beq :+
        T t_xuses
        jsr pt
        lda rf_xused
        ldx rf_xused+1
        sec                     ; (rounded up)
        jsr pkb
        T t_comma
:       jsr pt
        lda rf_free
        ldx rf_free+1
        clc
        jsr pkb
        T t_free
        jsr pt
        lda #0
        sta rb_n
        sta rb_y
@b:     ldx rb_n                ; the blocks
        cpx #7
        bcs @r
        inc rb_n
        jsr rl_block
        bcs @b
        cmp #9                  ; its name, cut to 9
        bcc :+
        lda #9
:       sta rb_l
        lda rb_y
        lsr a
        ldy #10
        bcc :+
        ldy #25
:       clc
        adc #R_EBR+1
        tax
        jsr at
        inc rb_y
        ldx rl_e
:       lda RL_EBR,x
        stx rb_x
        jsr pchr
        ldx rb_x
        inx
        dec rb_l
        bne :-
        lda #' '
        jsr pchr
        lda rl_pages
        ldx #0
        sec
        jsr pkb
        jmp @b
@r:     rts

; pkb: A/X pages as KB, "439K" (carry set: rounded up)
pkb:    sta pw
        stx pw+1
        lda #0
        bcc :+
        lda #3
:       adc pw                  ; (carry clear here)
        sta pw
        bcc :+
        inc pw+1
:       ldx #2
:       lsr pw+1
        ror pw
        dex
        bne :-
        jsr pdw
        lda #'K'
        jmp pchr

; pdw: pw (16 bits) in decimal, no leading zeros
pdw:    lda #0
        sta pw_z
        ldx #4
@d:     ldy #0
@s:     lda pw
        sec
        sbc pw_lo,x
        sta pw_t
        lda pw+1
        sbc pw_hi,x
        bcc @o
        sta pw+1
        lda pw_t
        sta pw
        iny
        bne @s
@o:     stx pw_x
        tya
        ora pw_z
        cpx #0
        bne :+
        ora #1                  ; (the last digit always)
:       tax
        beq @n
        sta pw_z
        tya
        ora #'0'
        jsr pchr
@n:     ldx pw_x
        dex
        bpl @d
        rts
pw_lo:  .byte <1, <10, <100, <1000, <10000
pw_hi:  .byte >1, >10, >100, >1000, >10000
.endif

; draw_keys: the button bar (rows R_KEYS, R_KEYS+1); STAY from a cartridge
draw_keys:
        ldx #R_KEYS
        jsr prow
        lda #<t_keys1
        ldy #>t_keys1
        jsr pstr
.ifndef C128
        jsr hasos               ; C64 OS on the chosen drive: its button
        beq :+
        lda #<t_c64os
        ldy #>t_c64os
        jsr pstr
:
.endif
        ldx #R_KEYS+1
        jsr prow
        lda #<t_keys2
        ldy #>t_keys2
.ifdef C128
        jmp pstr
.else
        jsr pstr
        lda k_cart
        beq @r
        inc col
        lda #<t_stay
        ldy #>t_stay
        jsr pstr
        lda #<t_ston
        ldy #>t_ston
        ldx k_stay
        bne :+
        lda #<t_stoff
        ldy #>t_stoff
:       jmp pstr
@r:     rts
.endif

; clear: the screen: the title bar, the rest the paper
clear:  ldx #24
:       jsr prow
        dex
        bne :-
        lda #COL_TITLE_ROM
        jsr row
        lda #<t_title
        ldy #>t_title
        jmp pstr

; row: row X filled with reversed spaces of colour A, which is then the
;  colour; col 1 (X kept)
prow:   lda #COL_PAPER          ; (prow: the paper's)
row:    sta colr
        sta colb
        ldy #0
        jsr at
        ldy #39
:       lda #$A0
        sta (zp_c),y
        lda colr
        sta (zp_d),y
        dey
        bpl :-
        ldy #1
        sty col
        rts

; label: row X's label (t_labels, 9 columns), the text from column 10
label:  lda #COL_PAPER            ; (plain text: not the title's colour
        sta colr                ;  left by clear)
        sta colb
        stx dy
        ldy #1
        jsr at
        lda dy
        sec
        sbc #R_MACH
        asl a
        asl a
        asl a
        adc #<t_labels
        ldy #>t_labels
        bcc :+
        iny
:       jsr pstr
        ldy #10
        sty col
        rts

.ifdef C128
; m_name: C128, PAL or NTSC, and the screen it was started on
m_name: T t_c128
        jsr pt
        T t_pal
        bit mach
        bmi :+
        T t_ntsc
:       jsr pt
        bit MODE80
        bpl :+
        T t_80col
        jmp pt
:       rts
.else
; m_name: the machine, PAL or NTSC, faster
m_name: lda mtype
        and #CT_U64
        beq :+
        T t_u64
        bne @n
:       lda mtype
        and #CT_C65
        beq :+
        T t_c65
        bne @n
:       lda m128
        beq :+
        T t_c128
        bne @n
:       lda mtype
        and #CT_SX64
        beq :+
        T t_sx64
        bne @n
:       T t_c64
@n:     jsr pt
        lda mach
        and #CM_PAL
        beq :+
        T t_pal
        bne @v
:       T t_ntsc
@v:     jsr pt
        lda mtype
        and #CT_FAST
        beq :+
        T t_fast
        jsr pt
:       lda mtype
        and #CT_ULTC
        beq :+
        T t_ultc
        jsr pt
:       rts

.endif
.ifndef C128
; firmware: before 3.15 or not, by the software IEC target's GET_FATNAME
; (3.15 and later; older ones answer $01 alone), as INFO tells it
firmware:
        lda #<uc_fat
        ldx #>uc_fat
        ldy #4
        jsr uci_cmd
        bcs @r
        lda uci_sn
        cmp #1
        bne @new
        lda uci_st
        cmp #5                  ; the IEC drive off: can't tell
        beq @r
        cmp #1
        bne @new
        T t_fwold
        jmp pt
@new:   T t_fwnew
        jmp pt
@r:     rts

.endif
; sidname: A = sid_model's answer
sidname:
        tax
        T t_6581
        cpx #$0B
        beq :+
        T t_8580
        cpx #$0A
        beq :+
        T t_sidq
:       jmp pt

draw_drives:
        ldx #0
:       stx dx
        jsr draw_drive
        ldx dx
        inx
        cpx #4
        bne :-
        rts

; draw_drive: drive X's row: its number, its status line or "-"
draw_drive:
        stx dx
        txa
        clc
        adc #R_DRV
        tax
        jsr prow
        lda #COL_BTN            ; the drive's button, lit when chosen
        ldy dx
        cpy sel
        bne :+
        lda #COL_SEL
:       sta colb
        sta colr
        T t_drive           ; " DRIVE ", " " or the 1 of 10 and 11
        jsr pt                ;  (right-aligned, the user, 2026-12-20:                ;  "align device numbers 8,9,10,11 on the
        lda #' '                ;  right side"), the key digit
        ldx dx
        cpx #2
        bcc :+
        lda #'1'
:       jsr pchr
        ldx dx
        lda #COL_KEY
        sta colr
        lda m_drv,x
        jsr pchr
        lda #5                  ; (pctl: the button's end)
        jsr pctl
        ldy #12
        sty col
        ldx dx
        lda dpres,x
        bne :+
        T t_dash
        jmp pt
:
.ifndef C128
        lda dhas,x              ; installed there: that, not its DOS
        and #DH_RUN64|DH_C64OS
        beq :+
        tax
        lda t_has-1,x
        ldy #>t_inst3
        jmp pstr
:
.endif
        txa
        asl a
        asl a
        asl a
        asl a
        asl a
        ldy #>dtext
        .assert <dtext = 0, error, "kick64: dtext"
        jmp pstr

; draw_plan: what it would boot
draw_plan:
        ldx #R_PLAN
        jsr prow
        T t_boot
        jsr pt
        ldy #10
        sty col
        lda plan
        bmi @r
        asl a
        tax
        lda plan_t,x
        ldy plan_t+1,x
        jsr pstr
        lda plan
        cmp #1
        bne :+
        T t_shell           ; run64's: the shell (and the core)
        jsr pt
        jmp r64_shell
:
.ifdef C128
        rts
.else
        cmp #2
        bne @r
        lda #<pname
        ldy #>pname
        jmp pstr
.endif
@r:     rts

; r64_shell: the shell the run64 disk would start (and XDOS64 first):
; KEEP's tiny preferences as runboot.inc would make them, then put back
r64_shell:
        jsr sh_pick
:       lda sh_names,x
        beq :+
        stx dx
        jsr pchr
        ldx dx
        inx
        bne :-
:
.ifndef C128                    ; (no core in C128 mode)
        lda shcore
        beq :+
        T t_xdos
        jsr pt
:
.endif
        rts

; sh_pick: X = the shell the boot would start (in sh_names), shcore not
; 0 when it runs the core first (KP_NOCORE clear): KEEP's tiny
; preferences as runboot.inc would make them (with the boot sector's when
; it is run64's), then put back
sh_pick:
        ldx #KEEP_TINY_N-1
:       lda KEEP_TINY,x
        sta ktiny,x
        dex
        bpl :-
        jsr fresh_cols           ; (the colours of a fresh machine)
        jsr rb_keep
.ifdef C128
        lda r64sec
        beq @sh
.endif
        jsr bb_take
@sh:    jsr rb_shell
        stx shx
        lda KEEP_PREFS
        and #KP_NOCORE          ; (shcore: not 0 when the core is run)
        eor #KP_NOCORE
        sta shcore
        ldx #KEEP_TINY_N-1
:       lda ktiny,x
        sta KEEP_TINY,x
        dex
        bpl :-
        lda #COL_FRAME          ; (the screen's colours back)
        sta PF_BORDER
        lda #COL_INK
        sta PF_BG
        ldx shx
        rts

; fresh_cols: the colours CINT gives (rb_keep fills KEEP from them when
; it has none): border light blue, background blue, the text light blue
fresh_cols:
        lda #14
        sta PF_BORDER
        lda #6
        sta PF_BG
        rts

; cd_show: the countdown, in tenths of a second; or waiting for the drive
cd_show:
        jsr mrow
        lda plan
        bne :+
        T t_waitd
        jsr pt
        jsr seldrv
        jmp pdec
:       lda #<t_cd
        ldy #>t_cd
        jsr pstr
        lda #CD_TIME            ; the jiffies left / 6: tenths
        sec
        sbc el
        ldx #0
:       cmp #6
        bcc :+
        sbc #6
        inx
        bne :-
:       txa
        jsr div10
        pha
        txa
        ora #'0'
        jsr pchr
        lda #'.'
        jsr pchr
        pla
        ora #'0'
        jmp pchr

; cd_stop: no countdown: RETURN boots
cd_stop:
        lda #0
        sta cd_on
        lda plan
        bmi :+
        lda #COL_PAPER
        jsr mrowc
        lda #<t_press
        ldy #>t_press
        jmp pstr
:       rts

; t_status: the drive's answer as the message
t_status:
        lda stn
        bne :+
        jmp t_notthere
:       jsr mrow
        lda drive
        jsr pdec
        lda #':'
        jsr pchr
        lda #' '
        jsr pchr
        ldx #0
:       cpx stn
        beq :+
        lda stbuf,x
        stx dx
        jsr pchr
        ldx dx
        inx
        bne :-
:       rts

t_notthere:
        jsr seldrv
        jsr mrow
        T t_drive
        jsr pt
        lda drive
        jsr pdec
        T t_nodev
        jmp pt

; mrow: the message's row cleared, in its colour (mrowc: A)
mrow:   lda #COL_EDIT
mrowc:  ldx #R_MSG
        jmp row

; at: zp_c, zp_d to row X (X * 40: * 8 and * 32), col = Y (X kept)
at:     sty col
        ldy #0
        sty zp_c+1
        txa
        asl a
        asl a
        asl a
        sta zp_d
        asl a
        rol zp_c+1
        asl a
        rol zp_c+1
        adc zp_d                ; (carry clear)
        sta zp_c
        sta zp_d
        lda zp_c+1
        adc #>SCREEN
        sta zp_c+1
        adc #>(COLRAM-SCREEN)
        sta zp_d+1
        rts
        .assert <SCREEN = 0, error, "kick64: at"

; pt: the text T loaded (its place after t_base), as pstr
pt:     clc
        adc #<t_base
        ldy #>t_base
        bcc pstr
        iny
; pstr: the string at A/Y (to a 0 or a 13): 1 = the key colour from here, 2 the
; row's colour again
pstr:   sta zp_s
        sty zp_s+1
        ldy #0
@l:     lda (zp_s),y
        beq @r
        cmp #13
        beq @r
        sty dy
        cmp #7
        bcs @c
        jsr pctl
        jmp @n
@c:     jsr pchr
@n:     ldy dy
        iny
        bne @l
@r:     rts

; pctl: pstr's codes: 1 the key's colour, 2 the button's (or the row's)
; again; 4 a button starts (its space, COL_BTN), 6 the STAY button starts
; (COL_ON when on), 5 a button ends (its space, then the paper)
pctl:   cmp #4
        bcs @b
        lsr a                   ; (1: carry set, the key's colour)
        lda colb
        bcc :+
        lda #COL_KEY
:       sta colr
        rts
@b:     cmp #5
        beq @e
        ldx #COL_BTN
.ifndef C128
        cmp #6
        bne :+
        lda k_stay
        beq :+
        ldx #COL_ON
:
.endif
        stx colb
        stx colr
        lda #' '
        jmp pchr
@e:     lda colb
        sta colr
        lda #' '
        jsr pchr
        lda #COL_PAPER
        sta colb
        sta colr
        rts

; pchr: the PETSCII character A, reversed, at col, in colr
pchr:   jsr p2s
        ora #$80
        ldy col
        cpy #40
        bcs :+
        sta (zp_c),y
        lda colr
        sta (zp_d),y
        inc col
:       rts

; p2s: PETSCII to a screen code (the upper case set)
p2s:    cmp #$20
        bcc @q
        cmp #$40
        bcc @r
        cmp #$60
        bcc @m40
        cmp #$80
        bcc @m20
        cmp #$A0
        bcc @q
        cmp #$C0
        bcc @m40
        cmp #$FF
        beq @pi
        sbc #$80
        rts
@m40:   sbc #$3F                ; (carry clear: $40)
        rts
@m20:   sbc #$1F
        rts
@q:     lda #'?'
@r:     rts
@pi:    lda #$5E
        rts

; div10: X = A / 10, A the rest
div10:  ldx #0
:       cmp #10
        bcc :+
        sbc #10
        inx
        bne :-
:       rts

; pdec: A in decimal
pdec:   jsr div10
        pha
        txa
        beq :+
        ora #'0'
        jsr pchr
:       pla
        ora #'0'
        jmp pchr

; phex: A in hex, two digits
phex:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr :+
        pla
        and #$0F
:       cmp #10
        bcc :+
        adc #6
:       adc #'0'
        jmp pchr

; ---------------------------------------------------------------------------
; Texts (1: a key's colour, 2: the row's colour again)

t_labels:
        .byte "MACHINE", 0
        .byte "KERNAL", 0, 0
        .byte "REU", 0, 0, 0, 0, 0
        .byte "SID", 0, 0, 0, 0, 0
        .byte "ULTIMATE", 0     ; (9: the last one)
t_base = * - 1                  ; (T, pt: those to t_waitd)
t_boot:  .byte "BOOT", 0
t_c64:   .byte "C64", 0
.ifdef C128
t_c128:  .byte "C128", 0
t_80col: .byte ", 80 COLUMNS", 0
.else
t_c128:  .byte "C128 IN C64 MODE", 0
.endif
t_u64:   .byte "ULTIMATE 64", 0
t_c65:   .byte "MEGA65", 0
t_sx64:  .byte "SX-64", 0
t_pal:   .byte ", PAL", 0
t_ntsc:  .byte ", NTSC", 0
t_fast:  .byte ", FAST", 0
t_ultc:  .byte ", U2", 0
t_jiffy: .byte "JIFFYDOS", 0
t_none:  .byte "NONE", 0
t_kb:    .byte " KB", 0
t_mb:    .byte " MB", 0
t_noult: .byte "NO COMMANDS", 0
t_ebr:   .byte "EBR", 0
t_noebr = t_none
t_noxdos: .byte "NO XDOS"
t_comma: .byte ", ", 0
t_xuses: .byte "XDOS ", 0
t_free:  .byte " FREE", 0
t_kinds: .byte "U64", 0, "U2", 0, 0, "ULT", 0
t_fwold: .byte " <3.15", 0
t_fwnew: .byte " 3.15+", 0
t_iec:   .byte ", IEC DRIVE ", 0
t_6581:  .byte "6581", 0
t_8580:  .byte "8580", 0
t_sidq   = t_none
t_d400:  .byte " $D400", 0
t_at:    .byte " $", 0
t_more:  .byte ", +", 0
t_dash:  .byte "-", 0
t_nodev: .byte " NOT THERE", 0
t_shell: .byte ": ", 0
t_xdos:  .byte ", XDOS64", 0
t_waitd: .byte "WAITING:"
t_drive: .byte " DRIVE ", 0
t_cd:    .byte "BOOTING IN ", 0
t_press: .byte "PRESS ", 1, "RETURN", 2, " TO BOOT", 0
.ifdef C128
t_dir:   .byte "ON DRIVE ", 0
.else
t_dir    = rb_ton+1             ; "ON DRIVE " (runboot.inc)
.endif
t_dollar: .byte "$"
t_dkeys: .byte 4, 1, "RETURN", 2, " RUN", 5, " ", 4, 1, "RUN/STOP", 2, " BACK", 5, 0
.ifdef C128
t_keys1: .byte 4, 1, "RETURN", 2, " BOOT", 5, " ", 4, 1, "D", 2, "IR", 5, " ", 4, 1, "K", 2, " C128 BOOT", 5, 0
t_keys2: .byte 4, 1, "C", 2, "64 MODE", 5, " ", 4, 1, "B", 2, "ASIC 7", 5, 0
plan_t:  .word t_dash, t_p1, t_p2
t_p1:    .byte "C128 MODE", 0
t_p2:    .byte "DISK'S C128 BOOT", 0
.else
t_keys1: .byte 4, 1, "RETURN", 2, " BOOT", 5, " ", 4, 1, "D", 2, "IR", 5, " ", 4, 1, "I", 2, "NFO", 5, 0
t_keys2: .byte 4, 1, "B", 2, "ASIC", 5, 0
t_stay:  .byte 6, 1, "S", 2, "TAY", 5, 0
t_ston:  .byte " ON: EVERY RESET", 0
t_stoff: .byte " OFF: ONCE", 0
plan_t:  .word t_dash, t_p1, t_p2, t_p3, t_p4, t_inst1, t_inst2
t_inst1: .byte "RUN64 INSTALLED", 0
t_inst3: .byte "RUN64, "
t_inst2: .byte "C64 OS INSTALLED", 0
t_has:   .byte <t_inst1, <t_inst2, <t_inst3
        .assert >t_inst1 = >t_inst2, error, "kick64: t_inst in two pages"
t_c64os: .byte " ", 4, 1, "C", 2, "64 OS", 5, 0
t_p1:    .byte "RUN64 DISK", 0
t_p2:    .byte "C128 BOOT: ", 0
t_p3     = n_run64
.endif
t_p4:    .byte "FIRST FILE", 0

krev_b:  .byte $AA, $00, $03, $43, $64
NKREV = 5
krev_lo: .byte <t_r1, <t_r2, <t_r3, <t_sx64, <t_4064
krev_hi: .byte >t_r1, >t_r2, >t_r3, >t_sx64, >t_4064
t_r1:    .byte "REV 1", 0
t_r2:    .byte "REV 2", 0
t_r3:    .byte "REV 3", 0
t_4064:  .byte "4064", 0
uc_fat:  .byte $05, $22, $02, "X"       ; software IEC: GET_FATNAME, "X"

.ifndef C128
        .include "detect.inc"
        .include "machine.inc"
SID_NOCART = 1
        .include "sidfind.inc"
        .include "uci.inc"
RL_EBR = MEM_EDITOR+$900        ; the EBR's copy (after DIRBUF)
RF_EBR = RL_EBR
        .include "reulist.inc"
        .include "reufree.inc"
.endif
        .include "runboot.inc"  ; (RUN64's work: prefs.inc, launcher.inc)
        .include "ports.inc"    ; (the mouse; after runboot.inc: prefs.inc)

; ---------------------------------------------------------------------------
; The mouse (a 1351 in port 1, proportional): mpoll once a jiffy

        .segment "CODE"

; getk: a key, or a click's key (mpoll), waited for
getk:   jsr GETIN
        bne :+
        jsr mpoll
        bcc getk
:       rts

; mpoll: the pointer follows the mouse (shown once it moves); the left
; button pressed: carry set, A the key the click stands for (mhit). Only
; once a jiffy (the POT lines are measured every 512 cycles)
mpoll:  lda TIME+2
        cmp m_t
        bne :+
        clc
        rts
:       sta m_t
.ifdef C128
        jsr rp_v                ; (read_ports, or a test's)
.else
        jsr read_ports
.endif
        lda in_potx
        ldy mx_old
        jsr mdelta
        sty mx_old
        sta mdx
        lda in_poty
        ldy my_old
        jsr mdelta
        sty my_old
        eor #$FF
        clc
        adc #1
        sta mdy
        ora mdx
        beq @still
        lda mouse_on
        bne :+
        inc mouse_on
        jsr pointer_on
:       lda cd_on               ; moved: the countdown stops (as a key)
        beq :+
        jsr cd_stop
:       lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jsr pointer_pos
@still: lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @no
        txa
        beq @no                 ; (let go)
        lda mouse_on            ; (no mouse moved: a joystick's fire)
        beq @no
        jsr mouse_cell
        jmp mhit
@no:    clc
        rts

; mhit: the click at mc_col, mc_row: carry set, A its key. In the
; directory a name (dcur, RETURN); else a drive's row (its number); in the
; button bar a button (its key: the cell in the key colour), lit while
; pressed. Text does nothing
mhit:   lda mc_row
        ldx dmode
        beq @menu
        sec
        sbc #R_DLIST
        cmp #20
        bcs @hint
        adc dtop
        cmp dn
        bcs @none
        sta dcur
        lda #13
        sec
        rts
@menu:  sec
        sbc #R_DRV
        cmp #4
        bcs @hint
        tax
        lda m_drv,x
        sec
        rts
@hint:  lda mc_row
        cmp #R_KEYS
        bcc @none
        tax
        ldy mc_col
        jsr at                  ; (zp_c the row, zp_d its colours)
        ldy mc_col
        jsr m_btn
        bne @none
:       dey                     ; the button's first cell
        bmi :+
        jsr m_btn
        beq :-
:       iny
        sty m_y
:       lda (zp_d),y            ; its key's cell
        and #$0F
        cmp #COL_KEY
        beq @k
        iny
        cpy #40
        bcs @none
        jsr m_btn
        beq :-
@none:  clc
        rts
@k:     lda (zp_c),y
        cmp #$92                ; R: RETURN, or RUN/STOP
        bne :+
        iny
        lda (zp_c),y
        cmp #$95
        lda #13
        bcc m_lite
        lda #$03
        bne m_lite
:       and #$3F                ; a letter: its key
        ora #$40
        ; (falls into m_lite)

; m_lite: the button from m_y lit (COL_ON, pressed) for 5 jiffies; then
; carry set, A the key
m_lite: sta m_k
        ldy m_y
:       jsr m_btn
        bne :+
        sta m_save,y
        lda #COL_ON
        sta (zp_d),y
        iny
        cpy #40
        bcc :-
:       sty m_x
        lda TIME+2
        clc
        adc #5
:       cmp TIME+2
        bne :-
        ldy m_y
:       lda m_save,y
        sta (zp_d),y
        iny
        cpy m_x
        bcc :-
        lda m_k
        sec
        rts

; m_btn: Z set when cell Y of the row is a button's (A its colour)
m_btn:  lda (zp_d),y
        and #$0F
        cmp #COL_BTN
        beq :+
        cmp #COL_KEY
        beq :+
        cmp #COL_ON
:       php
        lda (zp_d),y
        and #$0F
        plp
        rts

m_drv:  .byte "8901"

; ptr_off: the pointer hidden (before a program, or C64 mode)
ptr_off:
        lda VIC_SPREN
        and #<~PTR_BIT
        sta VIC_SPREN
        rts
        .import __KLOAD_LOAD__, __KLOAD_RUN__, __KLOAD_SIZE__
        .import __WIPE_LOAD__, __WIPE_RUN__, __WIPE_SIZE__

; ---------------------------------------------------------------------------
; Run elsewhere: copied out just before the end

        .segment "KLOAD"        ; the tape buffer: load and RUN
.ifdef C128
ld_go:  lda ld_n                ; (C128 mode: to BASIC 7's start, bank 0)
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda #1
        ldx ld_dev
        ldy #0
        jsr SETLFS
        lda #0
        tax
        jsr SETBNK
        lda #0
        ldx TXTTAB
        ldy TXTTAB+1
        jsr LOAD
        bcs @err
        stx TEXT_TOP            ; the program's end; BASIC 7 runs it
        sty TEXT_TOP+1
        lda #13
        jsr CHROUT
        lda #0
        jsr SETMSG
        lda #0
        sta BUF
        sta COUNT
        jmp JRUN_A_PROGRAM
@err:   tax
        jmp (IERROR)
.else
ld_go:  lda ld_n
        ldx #<BUF
        ldy #>BUF
        jsr SETNAM
        lda #1
        ldx ld_dev
        ldy ld_sa
        jsr SETLFS
        lda #0
        ldx #<MEM_TPA
        ldy #>MEM_TPA
        jsr LOAD
        bcs @err
        stx VARTAB              ; as BASIC's LOAD: the program's end
        sty VARTAB+1
        lda #13                 ; (after LOADING, as BASIC's LOAD)
        jsr CHROUT
        lda #0                  ; (program mode)
        jsr SETMSG
        lda #0                  ; no arguments (COUNT at a 0, as the
        sta BUF                 ;  shells leave it)
        sta COUNT
        jsr LNKPRG
        jsr RUNC
        jsr STXTPT
        jmp NEWSTT
@err:   tax                     ; the KERNAL's error is BASIC's: ?FILE
        jmp (IERROR)            ;  NOT FOUND, READY.
.endif
ld_dev: .byte 8
ld_sa:  .byte 0
ld_n:   .byte 0

        .segment "WIPE"         ; BUF+48: $8000-$9FFF cleared, then on
.ifdef C128
wp_go:  lda #0                  ; (C128 mode: nothing to clear; bank 15,
        sta MMU_CR              ;  BASIC 7 and the KERNAL, from here)
        cli
.else
wp_go:  lda #0
        ldy #0                  ; (STAY: the stub's length)
wp_y = * - 1
        ldx #>CART_COLD
@p:     stx @s+2
@s:     sta CART_COLD,y
        iny
        bne @s
        inx
        cpx #>(MEM_TPA_END+1)
        bne @p
        cli                     ; (the reset path sets it again)
.endif
        jmp (wp_to)
wp_to:  .word 0

        .segment "BSS"
drive:  .res 1                  ; the drive being used (8-11)
sel:    .res 1                  ; the drive chosen: 0-3 (8-11)
plan:   .res 1                  ; what it boots (mkplan)
pname:  .res 17                 ; a C128 boot sector's program, a 0
dpres:  .res 4                  ; each drive there
.ifndef C128
dhas:   .res 4                  ; what is installed on it (look: DH_)
.endif
stbuf:  .res 40                 ; the drive's answer, a directory line
stn:    .res 1
st_d:   .res 2
ex_n:   .res 1
di:     .res 1
dx:     .res 1
dy:     .res 1
dn:     .res 1                  ; the programs in DIRBUF
dtop:   .res 1
dcur:   .res 1
col:    .res 1
colr:   .res 1
colb:   .res 1
cd_on:  .res 1
t0:     .res 2
el:     .res 2
tprobe: .res 1
mach:   .res 1
mtype:  .res 1
m128:   .res 1
nsid:   .res 1
.ifndef C128
sf_v:   .res SF_VARS            ; (sidfind.inc)
.endif
ld_n0:  .res 1
ld_sa0: .res 1
ktiny:  .res KEEP_TINY_N
sector: .res BB_N               ; the boot sector's first bytes (bb_read)
shx:    .res 1                  ; (sh_pick)
shcore: .res 1
dmode:  .res 1                  ; 1: the directory is shown (mhit)
m_t:    .res 1                  ; (mpoll: the jiffy last seen)
m_y:    .res 1                  ; (m_lite: the button's first cell, its
m_x:    .res 1                  ;  end, the key, its colours)
m_k:    .res 1
m_save = stbuf                  ;  (40: m_lite, the drives not probed)
mb_prev: .res 1                 ; the left button, as last seen
pc_t:   .res 1                  ; (ports.inc)
pc_w:   .res 1
k_cart: .res 1                  ; 1: run from a cartridge (STAY can be)
k_stay: .res 1                  ; not 0: STAY (back at every reset)
k_kv:   .res 1                  ; 1: KEEP was valid at the start
k_tog:  .res 1                  ; 1: STAY changed on the screen
pw:     .res 2                  ; (pdw: the number)
pw_t:   .res 1
pw_z:   .res 1
pw_x:   .res 1
rb_n:   .res 1                  ; (draw_reu: the block, those shown, the
rb_y:   .res 1                  ;  name's length, where in it)
rb_l:   .res 1
rb_x:   .res 1
.ifdef C128
k_sp:   .res 1                  ; the stack at PHOENIX's call
k_cols: .res 3                  ; the border, background, text colours then
r64sec: .res 1                  ; the boot sector is run64's
rp_v:   .res 3                  ; JMP read_ports (a test puts its own)
.endif
