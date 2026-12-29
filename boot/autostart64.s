; ===========================================================================
; autostart64.s - track 1, sector 1, its C64 half: a cartridge's header at
; $8000, so the C64's reset comes here: the reset's own work, BASIC's cold
; start, then the program is linked and RUN.
;
; From run64, boot/autostart64.s (Copyright 2018 Richard Halkyard, 2020
; Žiga Kranjec; MIT, boot/LICENSE). Changed: the KERNAL's jump table
; instead of the four routines' own addresses.
; ===========================================================================

        .setcpu "6502"
        .include "../common/sys.inc"
        .include "boot.inc"

VIC_CTRL2  = $D016
VIC_BORDER = $D020
VIC_BG0    = $D021

        .segment "CARTHDR"
        .addr hardrst           ; the reset
        .addr NMI_STOP          ; RESTORE: as without a cartridge
        .byte $C3, $C2, $CD, "80"
        .byte 0                 ; the settings, as bootsect.s put them
bootbgc: .byte 1                ; background
bootfgc: .byte 0                ; text
bootexc: .byte 14               ; border

hardrst:
        stx VIC_CTRL2           ; (as the KERNAL's reset)
        jsr IOINIT
        lda FA                  ; kept over RAMTAS: the drive, the
        pha                     ;  program's end, COUNT (the C128's $0D)
        lda EAL
        pha
        lda EAL+1
        pha
        lda $0D
        pha
        jsr RAMTAS
        jsr RESTOR
        pla
        sta COUNT
        pla
        sta EAL+1
        pla
        sta EAL
        pla
        sta FA
        ldx #<(__AUTOSTART64_SIZE__+1) ; the rest to the tape buffer
:       lda VICAS64-1,x
        sta __AUTOSTART64_RUN__-1,x
        dex
        bne :-
        ldx #88                 ; a C128 shell's command line, if it
                                ;  left one there (docs/C128.md)
:       lda $0160,x
        sta BUF,x
        dex
        bpl :-
        jmp init2

        .segment "AUTOSTART64"
        jmp old                 ; (SYS 820: the program again, un-NEWed)
init2:  jsr CINT
        lda bootfgc
        bmi :+
        sta COLOR
:       lda bootbgc
        bmi :+
        sta VIC_BG0
:       lda bootexc
        bmi :+
        sta VIC_BORDER
:       ldx #<(__CARTHDR_SIZE__+1) ; $8000 as it was
:       lda VICCRTB-1,x
        sta __CARTHDR_RUN__-1,x
        dex
        bne :-
        cli
        jsr INITV               ; BASIC's cold start
        jsr INITCZ
        jsr INITMS
        ldx #$FB
        txs
        lda #13
        jsr CHROUT
old:    lda #1                  ; (a link that is not 0: LNKPRG goes on)
        sta C64DEST+1
        jsr LNKPRG
        ldx EAL
        ldy EAL+1
        stx VARTAB
        sty VARTAB+1
        jsr RUNC
        jmp NEWSTT
