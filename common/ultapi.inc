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

ULT_API = 1                     ; up with every change below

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
UF_N       = 11                 ; how many

; The core: the exchange area and the stub (xdos64 puts them there)
XCHG     = $CC00
XSTUB    = $CE00                ; the stub: jsr XSTUB with XFN set
XSIG     = XSTUB - 2            ; "XU": the stub is there
ULT_LIB  = $E000                ; the library, under the KERNAL: "XU",
                                ; ULT_API, then the table of UF_N words

.if ULT_XDOS
UCI_EXT = 1
uci_kind  = XCHG+0
uci_len   = XCHG+1
uci_n     = XCHG+2
uci_more  = XCHG+3
uci_sn    = XCHG+4
ult_nlen  = XCHG+5              ; ult_name's length
ult_drv   = XCHG+6              ; the drive an image went on
ult_step  = XCHG+7              ; uf_fatmnt: the step that failed ('1'-'3')
XFN       = XCHG+8              ; the function, for XSTUB
uci_st    = XCHG+$10            ; UCI_ST bytes
uci_buf   = XCHG+$30            ; UCI_BUF bytes
ult_name  = XCHG+$B0            ; UCI_BUF bytes
ult_cbuf  = XCHG+$130           ; 3+UCI_BUF+1 bytes: commands made here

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
