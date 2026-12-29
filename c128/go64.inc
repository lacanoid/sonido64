; ===========================================================================
; go64.inc - CLI128 starts C64 programs (docs/C128.md): one whose first
; line is a SYS and which was saved for $0801 is taken to C64 mode by
; autostart64 (boot/: put at $0C00 here, so any start of the C128 will do),
; with the command line, which its C64 half puts back in BUF and COUNT. So
; CLI ; ONE ; TWO goes on in C64 mode. (From the first run64's kmon128.)
; ===========================================================================

TPA128   = $1C01                ; where BASIC 7 has the program loaded
AS_AT    = $0C00                ; autostart64's place, its entry (the
AS_GO    = AS_AT + $09          ;  program loaded: SAL, EAL) and its
AS_SET   = AS_AT + $6E          ;  settings: 0, background, text, border
AS_LINE  = $0160                ; the line for the C64: 89 bytes
TOK_SYS  = $9E
VIC_BORDER = $D020
VIC_BG0    = $D021

        .segment "GO64"         ; (at $1300: outlasts the program's LOAD)
        .import __GO64_LOAD__, __GO64_RUN__, __GO64_SIZE__

; l_go64: from the launcher, a program loaded (X/Y its end)
l_go64: lda TPA128+1           ; its first link, as in the file: $08..
        cmp #>$0801
        bne @r
        lda TPA128+4           ; and a SYS
        cmp #TOK_SYS
        bne @r
        stx EAL
        sty EAL+1
        lda #<TPA128
        sta SAL
        lda #>TPA128
        sta SAL+1
        jmp AS_GO
@r:     jmp l_start

        .segment "CODE"
; go64_prep: before a program: all of it in place
go64_prep:
        ldx #<(__GO64_SIZE__-1)
:       lda __GO64_LOAD__,x
        sta __GO64_RUN__,x
        dex
        bpl :-
        ldx #LINE_MAX
:       lda BUF,x
        sta AS_LINE,x
        dex
        bpl :-
        inx
:       lda as64,x
        sta AS_AT,x
        inx
        bne :-
        lda VIC_BG0             ; the colours as they are
        and #$0F
        sta AS_SET+1
        lda VIC_BORDER
        and #$0F
        sta AS_SET+3
        lda COLOR
        bit MODE80              ; (80 columns: the VDC's numbers: white)
        bpl :+
        lda #1
:       and #$0F
        sta AS_SET+2
        rts
as64:   .incbin "autostart64.128"
