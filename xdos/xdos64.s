; ===========================================================================
; xdos64 - the core, for a start: puts the nucleus at $CF00 (docs/SYS.md,
; Resident and transient). A normal program: run it once (from BASIC or a
; shell), and it stays until the machine is switched off or something
; overwrites $CF00-$CFFF.
;
; The nucleus holds, for now, a copy of the shells' launcher
; (common/launcher.inc): the shells then run programs through it instead
; of the one in the tape buffer, which some programs overwrite.
;
;   $CF00  "XD"            the signature
;   $CF02  LAUNCH_VERSION  of the launcher in it
;   $CF03  JMP l_run       run a program (as the shells' sh_run)
;   $CF06  JMP l_hook      READY's hook
;   $CF09  the launcher
;
; And the Ultimate library (common/ult.inc, common/ultapi.inc), for the
; smaller Minibench builds (mb64, mb64m) and other programs:
;
;   $CC00  the exchange area: the answers, the status text, a name
;   $CDFE  "XU", then at $CE00 the stub: the KERNAL switched out (I/O
;          stays), the function XFN called under it, the KERNAL back
;   $E000  "XU", ULT_API, the functions' table, the library: in the RAM
;          under the KERNAL, which BASIC programs do not use; NMI and IRQ
;          there point at an RTI (they are off during a call anyway)
; ===========================================================================

        .include "sys.inc"

.define XDOS_VERSION "0.02"

        .segment "ZEROPAGE"
ptr:    .res 2
dst:    .res 2
cnt:    .res 2
IN_NUCLEUS = 1                  ; (launcher.inc: assembled for $CF09)
SHELL_ID = 'X'                  ; (launcher.inc wants these; xdos64 is
.define SHELL_FILE ""           ;  not a shell)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS 2061
        .word @next
        .word 10
        .byte $9E
        .byte "2061"
        .byte 0
@next:  .word 0

        .segment "CODE"

start:  lda N_SIG               ; there already? (said; put again anyway:
        cmp #'X'                ; a program may have overwritten the rest)
        bne @put
        lda N_SIG+1
        cmp #'D'
        bne @put
        lda N_VER
        cmp #LAUNCH_VERSION
        bne @put
        lda #1
        sta was
@put:   sei
        ldx #0                  ; the nucleus to $CF00
:       lda __NUCHEAD_LOAD__,x
        sta NUC,x
        inx
        cpx #<NUC_SIZE
        bne :-
        lda #<__XSTUB_LOAD__    ; the stub to $CDFE
        ldx #>__XSTUB_LOAD__
        ldy #<__XSTUB_RUN__
        sty dst
        ldy #>__XSTUB_RUN__
        sty dst+1
        ldy #<__XSTUB_SIZE__
        sty cnt
        ldy #>__XSTUB_SIZE__
        sty cnt+1
        jsr copy
        lda #<__ULTLIB_LOAD__   ; the library to $E000 (writes there go to
        ldx #>__ULTLIB_LOAD__   ; the RAM under the KERNAL)
        ldy #<__ULTLIB_RUN__
        sty dst
        ldy #>__ULTLIB_RUN__
        sty dst+1
        ldy #<__ULTLIB_SIZE__
        sty cnt
        ldy #>__ULTLIB_SIZE__
        sty cnt+1
        jsr copy
        lda #<ult_rti           ; NMI and IRQ under the KERNAL: an RTI
        sta $FFFA
        sta $FFFE
        lda #>ult_rti
        sta $FFFB
        sta $FFFF
        lda #0
        sta uci_kind
        cli
        ldx #<txt_put
        ldy #>txt_put
        lda was
        beq @say
        ldx #<txt_there
        ldy #>txt_there
@say:   stx ptr
        sty ptr+1
        ldy #0
:       lda (ptr),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       rts

; copy: cnt bytes from A/X to dst
copy:   sta ptr
        stx ptr+1
        ldy #0
@b:     lda cnt
        ora cnt+1
        beq @r
        lda (ptr),y
        sta (dst),y
        inc ptr
        bne :+
        inc ptr+1
:       inc dst
        bne :+
        inc dst+1
:       lda cnt
        bne :+
        dec cnt+1
:       dec cnt
        jmp @b
@r:     rts

txt_put:   .byte "XDOS64 V", XDOS_VERSION, ": THE NUCLEUS AT $CF00,", $0D
           .byte "THE ULTIMATE LIBRARY AT $E000", $0D, 0
txt_there: .byte "XDOS64 V", XDOS_VERSION, ": THERE (PUT AGAIN)", $0D, 0
was:       .byte 0

        .segment "NUCHEAD"
        .byte "XD", LAUNCH_VERSION
        jmp l_run
        jmp l_hook

        .include "launcher.inc"

; ---------------------------------------------------------------------------
; The Ultimate library and its stub

ULT_XDOS = 1
uci_ptr = $FB                   ; (the stub keeps $FB-$FC as they were)
        .include "ultapi.inc"
xs_a  = XCHG+9
xs_x  = XCHG+10
xs_01 = XCHG+11
xs_i  = XCHG+12
xs_zp = XCHG+13                 ; 2 bytes

        .segment "XSTUB"
        .byte "XU"
; xstub (XSTUB): the library's function XFN, with A X Y; carry and A back
xstub:  php
        sei
        sta xs_a
        pla
        and #$04                ; the interrupts were off?
        sta xs_i
        stx xs_x
        lda uci_ptr
        sta xs_zp
        lda uci_ptr+1
        sta xs_zp+1
        lda R6510
        sta xs_01
        lda #$35                ; the KERNAL and BASIC out, I/O in
        sta R6510
        lda ULT_LIB             ; the library still there?
        cmp #'X'
        bne @gone
        lda ULT_LIB+1
        cmp #'U'
        bne @gone
        lda ULT_LIB+2
        cmp #ULT_API
        bne @gone
        lda XFN
        cmp #UF_N
        bcs @gone
        asl a
        tax
        lda ULT_LIB+3,x
        sta @j+1
        lda ULT_LIB+4,x
        sta @j+2
        ldx xs_x
        lda xs_a
@j:     jsr $FFFF
        sta xs_a
        jmp @back
@gone:  lda #0
        sta xs_a
        sec
@back:  lda xs_01               ; (loads and stores keep the carry)
        sta R6510
        lda xs_zp
        sta uci_ptr
        lda xs_zp+1
        sta uci_ptr+1
        lda xs_i
        bne :+
        cli
:       lda xs_a
        rts

        .segment "ULTLIB"
        .byte "XU", ULT_API
        .word ult_detect, ult_cmd, ult_next, ult_stop, ult_drive
        .word ult_mount, ult_cd, ult_up, ult_nameat, ult_fatmnt
        .word ult_opendir
        .assert * - ULT_LIB - 3 = UF_N * 2, error, "the table and UF_N"
ult_rti: rti
        .include "ult.inc"

        .import __XSTUB_LOAD__, __XSTUB_RUN__, __XSTUB_SIZE__
        .import __ULTLIB_LOAD__, __ULTLIB_RUN__, __ULTLIB_SIZE__
        .assert __XSTUB_RUN__ + 2 = XSTUB, error, "the stub's place"

        .import __NUCHEAD_LOAD__, __NUCHEAD_SIZE__
NUC_SIZE = __NUCHEAD_SIZE__ + __LAUNCH_SIZE__
        .assert NUC_SIZE <= 256, error, "the nucleus is one page"

