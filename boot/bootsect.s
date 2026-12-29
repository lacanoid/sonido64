; ===========================================================================
; bootsect.s - track 1, sector 0: a C128 loads it to $0B00 at its start and
; runs it (boot/README.md). It loads the disk's first program (or the one
; named) in burst mode and RUNs it. A C64 program's SYS leads to $08xx,
; cleared here: a BRK, and autostart64.s takes it to C64 mode.
;
; From run64, boot/bootsect.128.s (Žiga Kranjec; begun from Richard
; Halkyard's 128boot64; MIT, boot/LICENSE).
; ===========================================================================

        .setcpu "6502"
        .include "../c128/sys.inc"
        .include "boot.inc"

        .import AS64

VIC_BORDER = $D020
VIC_BG0    = $D021
COLOR_RAM  = $D800
VDC_COLS   = $1A                ; the VDC's register: the colours
CH_LOWER   = 14                 ; the lower case set
CH_UP      = $91

        .segment "DISKHDR"
        .byte "CBM"             ; a boot sector
        .addr AS64              ; the next sectors: to there,
        .byte 0                 ;  in bank 0,
        .byte 1                 ;  one of them
        .byte "RUN64", 0        ; "BOOTING RUN64..." (5 letters: what is
        .byte 0                 ;  after is at fixed places); no file here
        jmp boot128

; the settings, byte 17 on (common/prefs.inc BB_...; tools/bootprefs.py,
; PREFS and DISKUTIL write them; $80 and up: a colour left as it is)
bootctl: .byte 0                ; $80 80 columns, $40 a C64 program always
bootbgc: .byte 6                ; background
bootfgc: .byte 1                ; text
bootexc: .byte 6                ; border
fnadr:   .byte ":*", 0          ; the program: the first (byte 21)
         .res 10                ; (byte 26 on: run64's preferences)
        .assert fnadr - $0B00 = 21, error, "BB_NAME"

        .segment "BOOT128"
boot128:
        ldx #0                  ; $0800-$08FF: BRKs
        txa
:       sta $0800,x
        dex
        bne :-
        lda #<AS64              ; a BRK: autostart64
        sta CBINV
        lda #>AS64
        sta CBINV+1

        bit MODE80              ; 80 columns asked for, and not there yet
        bmi :+
        bit bootctl
        bpl :+
        jsr SWAPPER
:
        ldx bootfgc             ; the colours
        bmi @bg
        bit MODE80
        bpl :+
        lda COLADJ,x
        tax
:       stx COLOR
@bg:    ldx bootbgc
        bmi @ex
        stx VIC_BG0
        cpx #11                 ; (dark grey: the VDC's next one)
        bne :+
        inx
:       lda COLADJ,x
        ldx #VDC_COLS
        jsr VDCOUT
@ex:    lda bootexc
        bmi :+
        sta VIC_BORDER
:
        ldx #4                  ; the settings to the C64 half too
:       lda bootctl-1,x
        sta __CARTHDR_LOAD__+9-1,x
        dex
        bne :-
        jsr colors

        lda #$80                ; the KERNAL's errors, not its messages
        jsr SETMSG
        jsr PRIMM
        .byte CH_LOWER, CH_UP, 0
        ldx #0                  ; the program's name
:       lda fnadr,x
        beq :+
        inx
        bne :-
:       txa
        ldx #<fnadr
        ldy #>fnadr
        jsr SETNAM
        lda #1
        ldx FA
        bne :+
        ldx #8
:       ldy #0
        jsr SETLFS
        lda #0
        ldx TXTTAB
        ldy TXTTAB+1
        jsr LOAD
        lda bootctl
        and #$40
        beq :+
boot_go: jmp $0800              ; a C64 program: the BRK (DISKUTIL's
                                ;  copies go to GO64GO: diskutil_boot.inc)
:       jmp JRUN_A_PROGRAM
        rts
        .assert boot_go = $0BB5, lderror, "diskutil_boot.inc: where its JMP is"

; colors: the text colour where the message is
colors: ldx #40*5
:       lda VIC_BG0
        sta COLOR_RAM+40*15-1,x ; (the C64 half's bytes there: not seen)
        sta COLOR_RAM+40*20-1,x
        lda COLOR
        sta COLOR_RAM,x
        sta COLOR_RAM+40*5-1,x
        dex
        bne :-
        rts
