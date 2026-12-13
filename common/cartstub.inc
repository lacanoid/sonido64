; ===========================================================================
; cartstub.inc - the fake cartridge at $8000 (docs/CARTRIDGE.md, STAY;
; docs/MINIBENCH.md, Booting a program): one source for KICK64's ROM and
; for the copies programs write to the RAM there, so a copy is the ROM's
; own bytes (2026-12-13).
;
;   cart_hdr COLD        the CBM80 header (9 bytes, at CART_COLD): COLD,
;                        NMI_STOP (RESTORE as without a cartridge), "CBM80"
;   cart_stub JMPTO      KICK64's stay stub, the header first (CS_N bytes,
;                        .org CART_COLD): cs_cold switches the Magic Desk ROM
;                        in (bank 0), and the next instruction (cs_jmp) is
;                        then the ROM's. JMPTO: KICK64's ROM `cold`; a copy
;                        in RAM cs_none (no ROM came in: the mark taken
;                        away, the KERNAL's reset). cs_basic: BASIC by the
;                        KERNAL's reset after its cartridge test
; KEEP_DRIVE's KD_KICK (sys.inc) says the stub is there; Bench writes it
; back (mb64.s, cs_put).
; ===========================================================================

.ifndef CARTSTUB_INC
CARTSTUB_INC = 1

MD_BANK  = $DE00                ; Magic Desk / Domark: the bank (bits 0-5),
MD_OFF   = $80                  ;  bit 7: the ROM off

.macro cart_hdr cold
        .word cold              ; CART_COLD: the reset comes here
        .word NMI_STOP          ; CART_WARM: RESTORE as without a cartridge
        .byte $C3, $C2, $CD, $38, $30   ; CART_SIG: "CBM80"
.endmacro

.macro cart_stub jmpto
cs_hdr: cart_hdr cs_cold
cs_cold: lda #0                 ; the ROM in (bank 0)
        sta MD_BANK
cs_jmp: jmp jmpto               ; (the ROM's: cold; a copy's: cs_none)
cs_none: lda #0
        sta CART_SIG
        jmp (RESETV)
cs_basic:
        sei                     ; (RAMTAS clears the vectors)
        jsr IOINIT
        jsr RAMTAS              ; (its RAM test keeps what it tests)
        jsr RESTOR
        jsr CINT
        cli
        jmp (BCOLDV)
CS_N = * - cs_hdr
        .assert cs_hdr = CART_COLD, lderror, "the stub: at CART_COLD"
.endmacro

.endif
