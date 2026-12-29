; ===========================================================================
; autostart128.s - track 1, sector 1, its C128 half: a program that ran
; into a BRK at $08xx (a C64 program) moved to $0801, a cartridge's header
; put at $8000, and C64 mode, whose reset finds it (autostart64.s).
;
; From run64, boot/autostart64.128.s (MIT, boot/LICENSE).
; ===========================================================================

        .setcpu "6502"
        .include "../c128/sys.inc"
        .include "boot.inc"

        .export AS64

DE      = $C3                   ; where to

        .segment "GO64"
AS64:   lda $03                 ; the BRK's page (the monitor's PC)
        cmp #$08
        beq GO64GO
        jmp MON_BRK             ; another BRK: the monitor

        .assert GO64GO = $0C09, lderror, "diskutil_boot.inc, c128/go64.inc: they go there"
        .assert __CARTHDR_LOAD__ + 9 = $0C6E, lderror, "c128/go64.inc: AS_SET"
GO64GO: ldx #<(__VICGO64_SIZE__+__CARTHDR_SIZE__+__AUTOSTART64_SIZE__+1)
:       lda __VICGO64_LOAD__-1,x ; the rest to the screen's memory
        sta VICGO64-1,x
        dex
        bne :-
        sec                     ; the program's end, as it will be
        lda EAL
        sbc SAL
        sta EAL
        lda EAL+1
        sbc SAL+1
        sta EAL+1
        clc
        inc EAL                 ; ($0801's 1; the carry past $FF is not
        lda EAL+1               ;  taken: a length of n * 256 + 255)
        adc #>C64DEST
        sta EAL+1
        jmp VICGO64

        .segment "VICGO64"
        lda #<C64DEST           ; the program to $0801
        sta DE
        lda #>C64DEST
        sta DE+1
        sta MMU_LCRA            ; (RAM everywhere, bank 0)
        ldx EAL+1
        inx
        sei
        ldy #0
:       lda (SAL),y
        sta (DE),y
        iny
        bne :-
        inc SAL+1
        inc DE+1
        dex
        bne :-
        ldx #<(__CARTHDR_SIZE__+1) ; the header at $8000, what was there
:       lda VICCRTB-1,x         ;  kept in its place
        tay
        lda __CARTHDR_RUN__-1,x
        sta VICCRTB-1,x
        tya
        sta __CARTHDR_RUN__-1,x
        dex
        bne :-
        stx MMU_CR
        jmp C64MODE
