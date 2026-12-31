; ===========================================================================
; asname.inc - a short name (NAME:REST with an assign's NAME, docs/PLACES.md)
; as its drive takes it, asked of xdos64: one source for CLI, PIP, BOOT,
; txed64 and the search for programs (progfind.inc)
;
;   as_ask drv, place, no [, there]   A long, at X/Y: a name. FNADR,
;           FNLEN, FA what OPEN takes: "//RUN64/APPS/GAMES/:REST" (without
;           a path: "REST") and its drive. drv: the drive a name without one
;           means (a variable); place: which of the assign's places (#0 the
;           first, or a variable). To no when it is no short name, or there
;           is no xdos64 (with an REU): FNADR, FNLEN, FA then as given.
;           there: the includer's own check for xdos64 (Z set: there)
;
; What FNADR points to is the core's page: copy it, or OPEN it at once.
; The includer has sys.inc and ultapi.inc (xcall)
; ===========================================================================

.macro as_ask drv, place, no, there
        jsr SETNAM
  .ifblank there
        lda XSIG                ; the core's stub there?
        cmp #'X'
        bne no
        lda XSIG+1
        cmp #'U'
  .else
        jsr there
  .endif
        bne no
        lda #1                  ; (channel 15's names are left alone)
        ldx drv
        ldy #0
        jsr SETLFS
        lda #FAS_NTH
        ldx place
        xcall "f_assign"
        bcs no
        lda FNADR+1             ; (as it was: not an assign's form)
        cmp #>AS_BUF
        bne no
.endmacro
