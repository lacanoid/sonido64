; regex_test.s - the test program of common/regex.inc (tools/regex_test.py,
; docs/REGEX.md): runs the cases of build/regex_cases.inc (made by the
; Python script) and writes each one's result at `results`, then `done`
; = $AA. Run in tools/regex_test.py's 6502 simulator, or in VICE
; (--vice). No ROM used: it ends with RTS.
;
; A case: the pattern's length, its bytes, the text's length, its bytes,
; the step limit (2 bytes); $FF ends the list. A result, 24 bytes: the
; status (0 no match, 1 a match, $80 + a compile error, $40 + rx_exec's
; error), the error's place, the 20 slots, the steps taken (2 bytes).

RX_ZP = $22
cp = $24                        ; the case
rp = $26                        ; its result

        .segment "LOADADDR"
        .word $0801
        .segment "EXEHDR"
        .word @next, 10
        .byte $9E, "2061", 0
@next:  .word 0
        .segment "CODE"

start:  lda #<cases
        sta cp
        lda #>cases
        sta cp+1
        lda #<results
        sta rp
        lda #>results
        sta rp+1
        lda #0
        sta done
@case:  ldy #0
        lda (cp),y
        cmp #$FF
        bne :+
        jmp @end
:       sta plen
        jsr cp_next             ; the pattern
        lda cp
        sta RX_ZP
        lda cp+1
        sta RX_ZP+1
        lda plen
        jsr rx_compile
        bcc @ok
        ora #$80
        sta st
        lda rx_epos
        sta ep
        lda plen                ; past the pattern and the text
        jsr cp_add
        jsr cp_text
        jmp @put
@ok:    lda plen
        jsr cp_add
        jsr cp_text
        lda cp
        sta RX_ZP
        lda cp+1
        sta RX_ZP+1
        ldy tlen
        lda (cp),y
        sta rx_limit
        iny
        lda (cp),y
        sta rx_limit+1
        lda #0
        sta rx_start
        lda tlen
        jsr rx_exec
        bcc :+
        ora #$40
:       sta st
        lda #0
        sta ep
@put:   lda tlen                ; past the text and the limit
        clc
        adc #2
        jsr cp_add
        ldy #0
        lda st
        sta (rp),y
        iny
        lda ep
        sta (rp),y
        ldx #0
:       iny
        lda rx_slot,x
        sta (rp),y
        inx
        cpx #20
        bne :-
        iny
        lda rx_steps
        sta (rp),y
        iny
        lda rx_steps+1
        sta (rp),y
        lda rp
        clc
        adc #24
        sta rp
        bcc :+
        inc rp+1
:       jmp @case
@end:   lda #$AA
        sta done
        rts

; cp_text: the text's length read (tlen), cp at its bytes
cp_text:
        ldy #0
        lda (cp),y
        sta tlen
cp_next:
        lda #1
cp_add: clc
        adc cp
        sta cp
        bcc :+
        inc cp+1
:       rts

        .include "regex.inc"

        .segment "RODATA"
cases:
        .include "regex_cases.inc"
        .byte $FF

        .segment "BSS"
done:   .res 1
plen:   .res 1
tlen:   .res 1
st:     .res 1
ep:     .res 1
results:
