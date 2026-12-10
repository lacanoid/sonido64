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
; ===========================================================================

        .include "sys.inc"

.define XDOS_VERSION "0.01"

        .segment "ZEROPAGE"
ptr:    .res 2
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

start:  lda N_SIG               ; there already?
        cmp #'X'
        bne @put
        lda N_SIG+1
        cmp #'D'
        bne @put
        lda N_VER
        cmp #LAUNCH_VERSION
        bne @put
        ldx #<txt_there
        ldy #>txt_there
        bne @say
@put:   ldx #0                  ; the nucleus to $CF00
:       lda __NUCHEAD_LOAD__,x
        sta NUC,x
        inx
        cpx #<NUC_SIZE
        bne :-
        ldx #<txt_put
        ldy #>txt_put
@say:   stx ptr
        sty ptr+1
        ldy #0
:       lda (ptr),y
        beq :+
        jsr CHROUT
        iny
        bne :-
:       rts

txt_put:   .byte "XDOS64 V", XDOS_VERSION, ": THE NUCLEUS IS AT $CF00", $0D, 0
txt_there: .byte "XDOS64 V", XDOS_VERSION, ": THE NUCLEUS IS THERE", $0D, 0

        .segment "NUCHEAD"
        .byte "XD", LAUNCH_VERSION
        jmp l_run
        jmp l_hook

        .include "launcher.inc"

        .import __NUCHEAD_LOAD__, __NUCHEAD_SIZE__
NUC_SIZE = __NUCHEAD_SIZE__ + __LAUNCH_SIZE__
        .assert NUC_SIZE <= 256, error, "the nucleus is one page"

