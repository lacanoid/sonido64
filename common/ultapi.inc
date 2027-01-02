; ===========================================================================
; ultapi.inc - the Ultimate library (common/ult.inc) for a program: built
; in, or xdos64's (docs/SYS.md, The core).
;
; ULT_XDOS = 0: the library is assembled into the program (ult.inc after
; this file); `ucall "name"` is `jsr ult_name`, its data in the program's BSS.
; ULT_XDOS = 1: xdos64's library, under the KERNAL at $E000, reached
; through the stub at XSTUB in the core; its data in the exchange area at
; XCHG, which the program reads and writes directly. ult_there says
; whether xdos64 is loaded with it (the nucleus, the stub; the stub checks
; the library itself on every call: carry set and A = 0 when it is gone).
;
; The functions: A, X, Y in; carry and A out (see ult.inc).
; ===========================================================================

ULT_API = 16                    ; up with every change below (7: the
                                ; exchange area after the built-in driver's
                                ; header; dv_find, dv_chg; 8: sw_run;
                                ; 9: fx_quit; 10: the crash record, cr_ask;
                                ; 11: the files, f_open ... f_close;
                                ; 12: the clipboard, cb_ask; 13: f_dir;
                                ; 14: the suspended programs, su_ask;
                                ; 15: the assigns, f_assign)

        .include "ucidefs.inc"

; The functions' numbers in the library's table (xdos64)
uf_detect  = 0                  ; uci_kind
uf_cmd     = 1                  ; A/X the command, Y its length
uf_next    = 2                  ; the next part of an answer
uf_stop    = 3                  ; the rest of an answer not wanted
uf_drive   = 4                  ; ult_drv: the drive images go on
uf_mount   = 5                  ; ult_name on ult_drv (DOS: MOUNT_DISK)
uf_cd      = 6                  ; into ult_name (DOS: CHANGE_DIR)
uf_up      = 7                  ; the folder above
uf_nameat  = 8                  ; ult_name = entry A of the folder
uf_fatmnt  = 9                  ; ult_name on the software IEC drive,
                                ; mounted (firmware 3.15: GET_FATNAME)
uf_opendir = 10                 ; the folder, opened for READ_DIR
; the sound driver (KLING's, apps/kling/sound.s), API 2:
uf_sfx_init  = 11               ; silence; X = 0: the built-in UI table,
                                ; else A/X its address (12-byte rows)
uf_sfx_play  = 12               ; A = the effect
uf_sfx_stop  = 13               ; A = the voice: fade it out
uf_sfx_frame = 14               ; once a video frame (NTSC: 5 of 6 played)
; the REU (API 3; docs/XDOS.md, The REU): named blocks of whole pages
uf_rx_mount = 15                ; xdos64's part of the REU: its EBR read,
                                ; or made; carry set: no REU
uf_rx_put  = 16                 ; keep rx_start-rx_end as rx_name
uf_rx_get  = 17                 ; bring rx_name back (rx_start, rx_end and
                                ; X/Y the end); carry set: not there
uf_rx_shell = 18                ; the same for the shell in KEEP (k_shname)
uf_rx_part = 19                 ; the partition rx_name: rx_start its
                                ; first page, rx_end its last (API 4)
; the program cache (API 5; docs/XDOS.md, Who uses the REU): the file
; being loaded (SETNAM, SETLFS: FNADR, FNLEN, FA) from the shell's drive
uf_xc_get  = 20                 ; from the REU to $0801: X/Y its end
                                ; (EAL too), carry clear; carry set: not kept
uf_xc_put  = 21                 ; (xl_load's own) after the LOAD: A = 0, EAL its
                                ; end: kept, X/Y = EAL; else 2 x the error + 1:
                                ; carry set, A = $FF: load again (sh_path)
uf_xc_stamp = 22                ; A = a drive, rx_start its directory's
                                ; stamp: another one drops that drive's files
; the effects (API 6; docs/XDOS.md, Effects): xdos64's part FX, kept in
; the REU, brought into memory the caller lends
uf_fx_get  = 23                 ; A = the lent buffer's page (FX_PAGES
                                ; pages, below $CC00): the part put there,
                                ; ready; carry set: not there (no REU, an
                                ; older xdos64). Then jsr to the buffer
; numbers as text (API 6; docs/XDOS.md, Numbers as text): the library's
; again (the stub sends uf_rx_mount ... uf_fx_get to the REU's code;
; uf_sw_run too, through the library)
uf_dec16   = 24                 ; A (high) X (low) in decimal, no leading
                                ; zeros, ASCII at xd_num: Y = how many
uf_hex16   = 25                 ; the same in hex: Y = 4 digits, or 2 (X)
; the sound driver again (API 6)
uf_sfx_busy = 26                ; A = 0: silent (every voice done, its
                                ; release too); else a sound is playing
; the built-in driver (API 7; docs/XDOS.md, Device drivers; driver.inc)
uf_dv_find = 27                 ; A = a drive: X = the page of the driver
                                ; that serves it ($C8-$CB loaded, $CC the
                                ; built-in); carry set: none
uf_dv_chg  = 28                 ; A = a drive: the disk changed? (DF_CHG:
                                ; A = 0 the same, else another; carry
                                ; set: not told, not a 1541 or 1571)
; the swap (API 8; docs/XDOS.md, Swapping a program out): the caller (its
; letters +W) kept in a frame in the REU while another program runs
uf_sw_run  = 29                 ; BUF the command line (NAME ARGS, $00), A
                                ; the drive, Y the end page kept (0: MEMSIZ's):
                                ; carry clear when back (A: k_err, how the
                                ; other ended); carry set: not done (A:
                                ; SWE_REU, SWE_W, SWE_ROOM, SWE_LINE)
; the quit's transition (API 9; docs/XDOS.md, Effects): xfq BUF
uf_fx_quit = 30                 ; A = the lent buffer's page: fx_get of the
                                ; part for FXE_QUIT (the TV off, SFX_CLOSE),
                                ; the sprites off, the IRQs off after; carry
                                ; set: off (KD_NOFX) or not there
; the crash record (API 10; docs/XDOS.md, The crash record): what runs,
; kept in the REU (written by xc_get and rx_shell); the starts that did
; not come back, a log of 8
uf_cr_ask  = 31                 ; A = CRA_...; X/Y a buffer: carry clear and
                                ; the answer there; carry set: no record
                                ; (no REU, an older xdos64)
; the files (API 11; docs/FILEAPI.md, common/fstub.inc): A/X an FCB; carry
; clear, or set and A the error (FE_EOF, FE_IO, FE_STOP, the KERNAL's 1-9); f_read,
; f_write: X/Y the bytes done. Through the serial bus, at 1 MHz
uf_f_open  = 32
uf_f_read  = 33
uf_f_write = 34
uf_f_close = 35
; the clipboard (API 12; docs/CLIPBOARD.md, common/clip.inc): A = CBA_...,
; X/Y clip.inc's block (CB_BLK bytes); both stores, the newer read
uf_cb_ask  = 36
; a directory's next line (API 13; common/fdir.inc makes it a record): as
; uf_f_read, ended by the line's 0 (fstub.inc's FN_DIR, uf_f_open + 5)
uf_f_dir   = 37
; the suspended programs (API 14; docs/SUSPEND.md): A = SUA_..., X/Y a
; buffer (SUA_LIST) or X a slot; in SULIB, the window's code from RX_SU
uf_su_ask  = 38
; the assigns (API 15; docs/FILEAPI.md, Names and assigns): the table in
; the REU (RX_AS), f_open's names through it; carry set, A = 0: none here
; (no REU, XDOS64S, an older xdos64)
uf_f_assign = 39                ; A = FAS_GET, FAS_PUT (X/Y a page: the
                                ; table), FAS_RES (the name SETNAM and
                                ; SETLFS set: FNADR, FNLEN, FA made the
                                ; assign's, in AS_BUF's page; carry, A =
                                ; FE_AS: not assigned), FAS_NTH (the same,
                                ; X the place: 0 the name's first; carry:
                                ; no more of them)
uf_f_load  = 40                 ; (the LOAD hook's own) the file SETNAM and SETLFS
                                ; set from the Ultimate's drive, past the bus
                                ; (docs/FASTDISK.md): carry clear: done, A = 0
                                ; (EAL the end) or the error; set: over the bus
UF_N       = 41                 ; how many
FAS_RES    = 2
FAS_GET    = 3                  ; (0 and 1 until xdos64 0.31: the table of
FAS_PUT    = 4                  ;  32-byte entries; refused now)
FAS_NTH    = 5
; the table (0.32; a page, RX_AS): "AS", its version, AS_HOME; the
; lookup's variables; from AS_FIRST the entries, up to a 0 and at most to
; AS_END; after it code of the lookup's own. An entry: its length (bits
; 0-5, this byte in it) and AS_F_..., the drive (AS_PROG the program's,
; k_dev; AS_SYS the system's, k_shdev), then the name, ":" and the path as
; the drive takes it, one text ("M://MUSIC/")
AS_VER     = 2
AS_FIRST   = 16
AS_END     = 192
AS_LEN     = 0
AS_DEV     = 1
AS_TXT     = 2
AS_F_AS    = $80                ; the path starts with an assign's name
AS_F_MORE  = $40                ; one more place for the name before: no
                                ;  name here, the path alone
AS_LMAX    = 63
AS_HOME    = 3                  ; (the header's: SYS:'s path is home's)
AS_PROG    = $FE
AS_SYS     = $FF
AS_BUF     = XCHG+$133          ; the name made, for OPEN (ult_cbuf's place,
                                ;  idle outside an Ultimate call)
CRA_LOOK   = 0                  ; a start that did not come back: logged;
                                ;  carry clear when one is still to be told
                                ;  (its 32 bytes to X/Y), else carry set
CRA_TELL   = 1                  ; the one to be told, and told (said once;
                                ;  not looked: a shell's start)
CRA_LOG    = 2                  ; the log's page (256 bytes) to X/Y
CRA_REC    = 3                  ; the record (CR_N bytes) to X/Y
CRA_CLEAR  = 4                  ; the log emptied
CRA_DONE   = 5                  ; the one running marked back (left on
                                ;  purpose: PREFS's REBOOT; CR_HOW $FE)
; the record (CR_N bytes; a log entry: its first 32, as it was)
CR_STATE   = 2                  ; CRS_RUN, CRS_BACK, CRS_LOST
CR_HOW     = 3                  ; how it ended (k_err), when back
CR_COUNT   = 4                  ; the starts counted (2 bytes)
CR_TIME    = 6                  ; the jiffy clock at its start (TIME, 3)
CR_DRIVE   = 9                  ; its drive
CR_NLEN    = 10                 ; its name (BUF): the length, the name (16)
CR_NAME    = 11
CR_NEXT    = 27                 ; the log's next entry (0-7)
CR_LOGN    = 28                 ; the log's entries (0-8)
CR_TELL    = 29                 ; 1: the last lost one not told yet
CR_KEEP    = 32                 ; KEEP at the start ($0110-$013E, 47)
CR_N       = CR_KEEP + 47
CRS_RUN    = 1                  ; started (not back yet)
CRS_BACK   = 2                  ; came back (the shell, a frame)
CRS_LOST   = 3                  ; did not: logged
CRS_SUSP   = 4                  ; suspended (CTRL + RESTORE): in a frame
; su_ask's calls and answers (docs/SUSPEND.md)
SUA_LIST   = 0                  ; X/Y: SU_MAX entries of SUH_N bytes, each a
                                ;  slot's header's first (SUH_STATE 0: free);
                                ;  A = the slots there are
SUA_DROP   = 1                  ; X = the slot: freed
SUA_RESUME = 2                  ; X = the slot: no return when it is resumed
SUA_ARM    = 3                  ; (the library's, a program loaded: NMINV)
SUE_PART   = 1                  ; (carry set, A:) no SUSPEND partition
SUE_ROOM   = 2                  ; no free slot (at the key)
SUE_SLOT   = 3                  ; no such slot, or not kept
SUE_STACK  = 4                  ; the stack too deep for the resume's tail
SU_MAX     = 16                 ; slots at most
; a slot's header (its first SUH_N bytes are SUA_LIST's entry)
SUH_STATE  = 3                  ; after "SU" and SU_VER: SUS_FREE, SUS_KEPT
SUH_NLEN   = 4                  ; the name as run (the crash record's)
SUH_NAME   = 5                  ;  (16)
SUH_TOD    = 21                 ; CIA 1's clock at the key: hours, minutes,
                                ;  seconds (BCD, as the CIA has them)
SUH_PC     = 24                 ; where it stopped (2)
SUH_01     = 26                 ; the CPU port, S, A, X, Y, P
SUH_S      = 27
SUH_N      = 32
SUS_FREE   = 0
SUS_KEPT   = 1
SU_VER     = 1
SWE_REU    = 0                  ; no REU's code (no REU, CLI's core, older)
SWE_W      = 1                  ; the caller's letters have no +W
SWE_ROOM   = 2                  ; no room in XDOS's partition
SWE_LINE   = 3                  ; no name in BUF
xd_num     = XCHG+$15           ; dec16, hex16: the digits (uci_st's place:
                                ;  the Ultimate's last status text is lost)

; the built-in table's effects (data/tables/ui.s): the abstract sounds
; (docs/GUI.md); rows 4, 6, 17 are second halves (OK, BACK, DONE chain
; to them)
SFX_CLICK  = 0
SFX_TICK   = 1
SFX_SELECT = 2
SFX_OK     = 3
SFX_BACK   = 5
SFX_ERROR  = 7
SFX_OPEN   = 8
SFX_CLOSE  = 9
SFX_KEY    = 10
SFX_ALERT  = 11
SFX_ACTIVATE = 12
SFX_DENIED = 13
SFX_ON     = 14
SFX_OFF    = 15
SFX_DONE   = 16
SFX_KEYUP  = 18                 ; a key let go (SFX_KEY: pressed)
SFX_QUESTION = 19               ; the program needs input

; The core: the exchange area and the stub (xdos64 puts them there). The
; exchange page starts with the built-in driver's header (driver.inc:
; DV_SIG ... DV_FN, XCHG+0 to XCHG+5); its names follow it
XCHG     = $CC00
XSTUB    = $CE00                ; the stub: jsr XSTUB with XFN set
XSIG     = XSTUB - 2            ; "XU": the stub is there
ULT_LIB  = $E000                ; the library, under the KERNAL: "XU",
                                ; ULT_API, then the table of UF_N words
XFN      = XCHG+14              ; the function, for XSTUB
rx_tab   = XCHG+$33             ; rx_mount: the partitions (4 x 16 bytes:
                                ; a name of 12, the first and last page)
rx_name  = XCHG+$1C1            ; the REU functions: a block's name (16),
rx_nlen  = XCHG+$1D1            ;  its length,
rx_start = XCHG+$1D2            ;  where it starts in the C64's memory
rx_end   = XCHG+$1D4            ;  and its end (the byte after it)
rxc_pg   = XCHG+$1D6            ; the REU's code (RXLIB): its first page in
rxc_ok   = XCHG+$1D8            ;  the REU (page, bank); 1 when it is there
xs_y     = XCHG+$1D9            ; (the stub: Y)
XLOAD    = XCHG+$1DA            ; xdos64's LOAD for the nucleus's launcher
                                ; (xl_load: the program cache), up to XSIG
RXW      = $F100                ; the window it runs in, under the KERNAL
                                ;  (0.27: $F500 before the clipboard):
RX_CODE  = 13                   ;  its code's pages (the last: the program
                                ;  cache's list),
RX_WIN   = RX_CODE + 1          ;  the window's (the code, the EBR's page)
RX_CR    = RX_CODE + RX_WIN     ; then the crash record's page and its log's,
RX_CLIP  = RX_CR + 2            ;  the clipboard's REU clip (CB_PAGES),
CB_PAGES = 16
RX_SU    = RX_CLIP + CB_PAGES   ;  SULIB, the suspend's code (SU_PAGES:
SU_PAGES = 9                    ;  docs/SUSPEND.md), run at RXW too
RX_AS    = RX_SU + SU_PAGES     ; the assigns' table (a page; API 15)
RX_ASC   = RX_AS + 1            ;  and their code (ASLIB, a page),
RX_ASF   = RX_ASC + 1           ;  and home's folders' names (ASLIB3, a page),
RX_DN    = RX_ASF + 1           ;  RESTORE's dump (DEV builds: DNLIB, DN_PAGES),
DN_PAGES = 2
RX_RES   = RX_DN + DN_PAGES     ; the REU's pages for them, XDOS's first

; the effects' parameters (fx_get, then jsr to the buffer: the effect
; runs, IRQs on, and returns; the screen at $0400, the colour RAM)
FX_PAGES   = 6                  ; the lent buffer: 1.5 KB, on a page
fxp_eff    = XCHG+$1B7          ; FXE_ZOOM, FXE_TV, FXE_FADE
fxp_dir    = XCHG+$1B8          ; 0 open, 1 close
fxp_paper  = XCHG+$1B9          ; the colour it ends in
fxp_row    = XCHG+$1BA          ; the zoom's cell
fxp_col    = XCHG+$1BB
fxp_dur    = XCHG+$1BC          ; frames of 20 ms (0: 20, 400 ms)
fxp_bord   = XCHG+$1BD          ; 0, or FXP_BORD + the border's colour first,
                                ;  or FXP_BEND + it, when it ends
fxp_edge   = XCHG+$1BE          ; the zoom's edge (COL_SEL)
fxp_dark   = XCHG+$1BF          ; the TV's dark and bright (light theme:
fxp_bright = XCHG+$1C0          ;  COL_INK, COL_PAPER; dark: the other way)
FXE_ZOOM   = 0
FXE_TV     = 1
FXE_FADE   = 2
FXE_QUIT   = 3                  ; (fx_quit's) the TV off to black, its sound
FXP_BORD   = $10
FXP_BEND   = $20                 ; fxp_bord: + the colour, set when it ends (0.19)

; xfx BUF: the effect fxp_... say, in the buffer BUF (a constant, on a
; page) lent for it; nothing when the part is not there (carry set)
.macro xfx buf
        lda #>buf
        xcall "fx_get"
        bcs :+
        jsr buf
:
.endmacro

; xfq BUF: a program's last step before it goes back (sys_quit with
; APP_QUITFX): the TV switched off in BUF (FX_PAGES pages lent), the
; interrupts off after it; nothing when off or not there. xdos64 there
; first (the nucleus: app_xd)
.macro xfq buf
        lda #uf_fx_quit         ; (xcall's, shorter: A a constant)
        sta XFN
        lda #>buf
        jsr XSTUB
        bcs :+
        jsr buf
:
.endmacro

; xcall "name": through the stub always (xdos64 must be there: XSIG)
.macro xcall fn
        pha
        lda #.ident(.concat("uf_", fn))
        sta XFN
        pla
        jsr XSTUB
.endmacro

.if ULT_XDOS
UCI_EXT = 1
uci_kind  = XCHG+6
uci_len   = XCHG+7
uci_n     = XCHG+8
uci_more  = XCHG+9
uci_sn    = XCHG+10
ult_nlen  = XCHG+11             ; ult_name's length
ult_drv   = XCHG+12             ; the drive an image went on
ult_step  = XCHG+13             ; uf_fatmnt: the step that failed ('1'-'3')
uci_st    = XCHG+$15            ; UCI_ST bytes
uci_buf   = XCHG+$33            ; UCI_BUF bytes
ult_name  = XCHG+$B3            ; UCI_BUF bytes
ult_cbuf  = XCHG+$133           ; 3+UCI_BUF+1 bytes: commands made here

; ucall "name": the library's function ult_name through the stub
.macro ucall fn
        pha
        lda #.ident(.concat("uf_", fn))
        sta XFN
        pla
        jsr XSTUB
.endmacro

.else

.macro ucall fn
        jsr .ident(.concat("ult_", fn))
.endmacro

.endif
