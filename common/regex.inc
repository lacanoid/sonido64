; ===========================================================================
; regex.inc - a small regular expression engine (docs/REGEX.md): a pattern
; compiled into a compact program, then a backtracking matcher with a step
; limit and a bounded stack. Shared: REGEX (the test app), later VI128's
; search and :s, txed64's find, the shells' wildcards.
;
; The bytes are PETSCII (or any 8-bit text): a pattern's letters match
; themselves, case counts. The meta characters are ASCII's:
;   .  any byte but CR ($0D) and LF ($0A)
;   [abc] [a-z] [^...]  a class (a ] first is itself; - first or last too)
;   \d \w \s  a digit, a word character, white space (\D \W \S: not one;
;             in a class \d \w \s only); \b \B a word boundary, not one;
;   \t \n \r  $09 $0A $0D; \1-\9 the text of a group again; \ before any
;             other sign: the sign itself (a letter or digit not listed:
;             an error, as Python's)
;   ^ $       the text's start, its end
;   * + ? {n} {n,} {n,m} {,m}  repeats, greedy; with ? after: lazy
;   |         either side (the lowest precedence); ( ) a group, captured
;             (1-9), (?: ) not captured
; A word character: 0-9, $41-$5A and $C1-$DA (PETSCII's letters, both
; cases), $61-$7A (ASCII's lower case), $5F (_, or PETSCII's back arrow).
; Meta characters PETSCII lacks are ASCII's codes ($7B { $7C | $7D },
; RXC_* below); \ is $5C (the pound key) and ^ is $5E (the up arrow).
;
; The program (rx_prog): instructions of 1-2 bytes (a class longer),
; jumps relative (so a repeat {n,m} copies its atom as it is):
;   MATCH | CHR c | ANY | CLS n lo hi.. (n ranges, bit 7: not) | BOL | EOL
;   SPL d (go on, the other way d later) | SPLR d (go to d, on later)
;   JMP d | SAVE k (slot k = the position) | EMPT k (the position is
;   slot k: skip the next, a loop's split) | BREF k | BND f (\b 0, \B 1)
; A loop over a group marks where each pass began (a slot of its own):
; a pass that took nothing ends the loop, so (a*)* cannot loop forever.
;
; The matcher tries each start from rx_start to the text's end (leftmost;
; only 0 after ^), each the backtracking way; its stack holds the ways
; not yet tried (the instruction, the position) and the slots' old
; values (SAVE), so a failed way gives back the groups as they were.
;
;   rx_compile  RX_ZP -> the pattern, A its length. Carry clear: compiled
;               (rx_ngrp its groups). Carry set: A an error (RXE_*),
;               rx_epos where in the pattern.
;   rx_exec     RX_ZP -> the text, A its length (at most 254); rx_start
;               the first position tried, rx_limit the most steps (1 or
;               more). Carry clear: A 1 a match, 0 none; carry set: A
;               RXE_STEPS (the limit met) or RXE_STACK (too deep).
;               rx_slot: 0, 1 the match's start and end, 2k, 2k+1 group
;               k's ($FF: not taken part); rx_steps the steps taken.
; All registers changed. Defined before the include: RX_ZP (2 bytes of
; zero page, required); RX_PROGMAX (the program's bytes, at most 224,
; default 224), RX_STACK (the stack's entries, default 128, 2 bytes
; each), RX_DEPTH (groups within groups, default 8), RX_ONCE (rx_exec: only
; a match at rx_start itself: VI128, which tries each place). Code and tables in
; the segment of the include: 2306 bytes (rx_compile 1649, rx_exec 657);
; variables in BSS: 584 bytes with the defaults (the program 224, the
; stack 256, the slots 28, the depths 32, the rest 44). A step is about
; 30 instructions (90-100 cycles): 5000 steps take about half a second.
; ===========================================================================

.ifndef RX_ZP
  .error "regex.inc: RX_ZP (2 bytes of zero page) first"
.endif
.ifndef RX_PROGMAX
RX_PROGMAX = 224
.endif
.ifndef RX_STACK
RX_STACK = 128
.endif
.ifndef RX_DEPTH
RX_DEPTH = 8
.endif
.assert RX_PROGMAX <= 224, error, "regex.inc: RX_PROGMAX at most 224"
.ifndef RXC_BAR
RXC_BAR = $7C                   ; |
.endif
.ifndef RXC_LBR
RXC_LBR = $7B                   ; {
.endif
.ifndef RXC_RBR
RXC_RBR = $7D                   ; }
.endif
.ifndef RXC_BSL
RXC_BSL = $5C                   ; \
.endif
.ifndef RXC_CARET
RXC_CARET = $5E                 ; ^
.endif

; the instructions
RX_MATCH = 0
RX_CHR   = 1
RX_ANY   = 2
RX_CLS   = 3
RX_BOL   = 4
RX_EOL   = 5
RX_SPL   = 6
RX_SPLR  = 7
RX_JMP   = 8
RX_SAVE  = 9
RX_EMPT  = 10
RX_BREF  = 11
RX_BND   = 12

RX_NCAP  = 20                   ; slots 0-19: the match, groups 1-9
RX_NSLOT = 28                   ; then 8 loops' marks
RX_MARK  = $E0                  ; on the stack: a slot's old value (+ slot)

; the errors
RXE_PAREN  = 1                  ; missing )
RXE_UNPAR  = 2                  ; ) not opened
RXE_REPEAT = 3                  ; nothing to repeat
RXE_MULTI  = 4                  ; a repeat repeated
RXE_CLASS  = 5                  ; missing ]
RXE_RANGE  = 6                  ; a range the wrong way round (z-a)
RXE_ESC    = 7                  ; a \ not known (or at the end)
RXE_GROUPS = 8                  ; more than 9 groups
RXE_LONG   = 9                  ; the program too long, a jump too far
RXE_DEPTH  = 10                 ; groups nested too deep
RXE_MINMAX = 11                 ; {n,m} with m less than n
RXE_REF    = 12                 ; \n: no such group (or still open)
RXE_STEPS  = 13                 ; rx_exec: the step limit met
RXE_STACK  = 14                 ; rx_exec: the stack full

        .pushseg
        .segment "BSS"
rx_prog:  .res RX_PROGMAX
rx_sta:   .res RX_STACK         ; the stack: an instruction, or RX_MARK + slot
rx_stb:   .res RX_STACK         ;  the position, or the slot's old value
rx_slot:  .res RX_NSLOT
rx_cseq:  .res RX_DEPTH         ; compiling, each depth: its alternative's start
rx_cchn:  .res RX_DEPTH         ;  its JMPs to the end, chained ($FF: none)
rx_catm:  .res RX_DEPTH         ;  the group's start
rx_cgrp:  .res RX_DEPTH         ;  its number (0: not captured)
rx_start: .res 1                ; rx_exec: the first start tried
rx_limit: .res 2                ;  the most steps
rx_steps: .res 2                ;  the steps taken
rx_ngrp:  .res 1                ; rx_compile: the groups
rx_epos:  .res 1                ;  an error's place
rx_anch:  .res 1                ;  1: the program starts with ^
rx_len:   .res 1                ; the pattern's or the text's length
rx_n:     .res 1                ; the program's length
rx_i:     .res 1                ; the place in the pattern
rx_d:     .res 1                ; the depth
rx_atom:  .res 1                ; the last atom's start ($FF: none)
rx_agrp:  .res 1                ;  1: it may match nothing (a group)
rx_aq:    .res 1                ;  1: it was repeated
rx_nmark: .res 1                ; the next loop's slot
rx_k:     .res 1                ; rx_ins: bytes; rx_crng: ranges
rx_ccnt:  .res 1                ; a class: its ranges (bit 7: not)
rx_cpos:  .res 1                ;  its start
rx_cfst:  .res 1                ;  1: at its first character
rx_clo:   .res 1
rx_chi:   .res 1
rx_kind:  .res 1                ; rx_esc's answer
rx_qmin:  .res 1                ; a repeat: at least, at most ($FF: no end)
rx_qmax:  .res 1
rx_lazy:  .res 1
rx_ql:    .res 1                ;  the atom's length, where it is copied from
rx_qs:    .res 1
rx_qr:    .res 1                ;  copies to go
rx_qf:    .res 1                ;  the first optional copy's split
rx_qb:    .res 1
rx_t:     .res 3
rx_csp:   .res 1                ; the stack pointer at the call
rx_sp:    .res 1                ; rx_exec: the stack's entries
rx_pos:   .res 1                ;  the position in the text
rx_s:     .res 1                ;  the start being tried
rx_cnt:   .res 2                ;  steps to go
rx_c:     .res 1
rx_cn:    .res 1
rx_hit:   .res 1
rx_pb:    .res 1                ; rx_push: the second byte
        .popseg

; ---------------------------------------------------------------------------
; Compiling

rx_compile:
        sta rx_len
        tsx
        stx rx_csp
        lda #0
        sta rx_i
        sta rx_n
        sta rx_ngrp
        sta rx_d
        sta rx_cseq
        sta rx_aq
        lda #RX_NCAP
        sta rx_nmark
        lda #$FF
        sta rx_cchn
        sta rx_atom
rx_cloop:
        ldy rx_i
        sty rx_epos
        cpy rx_len
        bne :+
        jmp rx_cend
:       lda (RX_ZP),y
        inc rx_i
        cmp #'*'
        beq rx_cq
        cmp #'+'
        beq rx_cq
        cmp #'?'
        beq rx_cq
        cmp #RXC_LBR
        bne rx_cnq
        jsr rx_brace
        bcc rx_cqgo
        lda #RXC_LBR            ; not a repeat: { itself
        jmp rx_clit

rx_cq:  ldx #0                  ; * {0,}, + {1,}, ? {0,1}
        ldy #$FF
        cmp #'*'
        beq :++
        cmp #'+'
        bne :+
        inx
        bne :++
:       iny
        iny
:       stx rx_qmin
        sty rx_qmax
rx_cqgo:
        lda rx_atom
        cmp #$FF
        bne :+
        lda #RXE_REPEAT
        jmp rx_err
:       lda rx_aq
        beq :+
        lda #RXE_MULTI
        jmp rx_err
:       ldx #0                  ; ? after: lazy
        ldy rx_i
        cpy rx_len
        bcs :+
        lda (RX_ZP),y
        cmp #'?'
        bne :+
        inc rx_i
        inx
:       stx rx_lazy
        jsr rx_quant
        lda #1
        sta rx_aq
        jmp rx_cloop

rx_cnq: cmp #'('
        bne :+
        jmp rx_copen
:       cmp #')'
        bne :+
        jmp rx_cclose
:       cmp #RXC_BAR
        bne :+
        jmp rx_cbar
:       cmp #'['
        bne :+
        jmp rx_class
:       cmp #RXC_BSL
        bne :+
        jmp rx_cesc
:       ldx #RX_BOL
        cmp #RXC_CARET
        beq :+
        ldx #RX_EOL
        cmp #'$'
        bne :++
:       txa                     ; ^ $: not repeated
        jsr rx_emit
rx_cnoatom:
        lda #$FF
        sta rx_atom
        bne rx_caq
:       cmp #'.'
        bne rx_clit
        jsr rx_atom1
        lda #RX_ANY
        jsr rx_emit
        jmp rx_caq
rx_clit:                        ; a literal: A
        pha
        jsr rx_atom1
        pla
        tay
        lda #RX_CHR
        jsr rx_emit2
rx_caq: lda #0
        sta rx_aq
        jmp rx_cloop

; rx_atom1: an atom of one character starts here
rx_atom1:
        lda #0
        sta rx_agrp
        lda rx_n
        sta rx_atom
        rts

; ( or (?:
rx_copen:
        ldx rx_d
        inx
        cpx #RX_DEPTH
        bcc :+
        lda #RXE_DEPTH
        jmp rx_err
:       stx rx_d
        lda rx_n
        sta rx_catm,x
        lda #$FF
        sta rx_cchn,x
        lda #0
        sta rx_cgrp,x
        ldy rx_i                ; (?:
        iny
        cpy rx_len
        bcs @cap
        dey
        lda (RX_ZP),y
        cmp #'?'
        bne @cap
        iny
        lda (RX_ZP),y
        cmp #':'
        bne @cap
        iny
        sty rx_i
        bne @seq
@cap:   inc rx_ngrp
        lda rx_ngrp
        cmp #10
        bcc :+
        lda #RXE_GROUPS
        jmp rx_err
:       ldx rx_d
        sta rx_cgrp,x
        asl a
        tay
        lda #RX_SAVE
        jsr rx_emit2
@seq:   ldx rx_d
        lda rx_n
        sta rx_cseq,x
        jmp rx_cnoatom

; )
rx_cclose:
        lda rx_d
        bne :+
        lda #RXE_UNPAR
        jmp rx_err
:       jsr rx_alts
        ldx rx_d
        lda rx_cgrp,x
        beq :+
        asl a
        ora #1
        tay
        lda #RX_SAVE
        jsr rx_emit2
:       ldx rx_d
        lda rx_catm,x
        sta rx_atom
        lda #1
        sta rx_agrp
        dec rx_d
        jmp rx_caq

; |: a split before this alternative, a jump from its end to the group's
rx_cbar:
        ldx rx_d
        lda rx_cseq,x
        pha
        ldx #2
        stx rx_k
        jsr rx_ins
        pla
        pha
        tax
        lda #RX_SPL
        sta rx_prog,x
        ldx rx_d
        ldy rx_cchn,x           ; (the chain's last)
        lda rx_n
        sta rx_cchn,x
        lda #RX_JMP
        jsr rx_emit2
        pla
        ldy rx_n                ; the split: to the next alternative
        jsr rx_rel
        ldx rx_d
        lda rx_n
        sta rx_cseq,x
        jmp rx_cnoatom

; rx_alts: the jumps of the depth's alternatives to here
rx_alts:
        ldx rx_d
        lda rx_cchn,x
@w:     cmp #$FF
        beq @r
        tax
        lda rx_prog+1,x
        pha
        txa
        ldy rx_n
        jsr rx_rel
        pla
        jmp @w
@r:     rts

; \ outside a class
rx_cesc:
        jsr rx_esc
        ldx rx_kind
        bne :+
        jmp rx_clit
:       cpx #4
        bne :+
        tay                     ; \b \B
        lda #RX_BND
        jsr rx_emit2
        jmp rx_cnoatom
:       cpx #5
        bne rx_cecl
        cmp rx_ngrp             ; \1-\9: a group that is closed
        beq :+
        bcs @bad
:       ldx rx_d
        beq :+
@open:  cmp rx_cgrp,x
        beq @bad
        dex
        bne @open
:       asl a
        tay
        lda rx_n
        sta rx_atom
        lda #1
        sta rx_agrp
        lda #RX_BREF
        jsr rx_emit2
        jmp rx_caq
@bad:   lda #RXE_REF
        jmp rx_err
rx_cecl:                        ; \d \w \s, \D \W \S: a class
        pha
        jsr rx_atom1
        sta rx_cpos
        lda #RX_CLS
        jsr rx_emit
        pla
        sta rx_ccnt
        jsr rx_emit
        jsr rx_crng
        jmp rx_cclend

; [...]
rx_class:
        jsr rx_atom1
        sta rx_cpos
        lda #0
        sta rx_ccnt
        lda #RX_CLS
        ldy #0
        jsr rx_emit2
        ldy rx_i
        cpy rx_len
        bcs @bad0
        lda (RX_ZP),y
        cmp #RXC_CARET
        bne :+
        inc rx_i
        lda #$80
        sta rx_ccnt
:       lda #1
        sta rx_cfst
        bne @cl
@bad0:  jmp @bad
@cl:    ldy rx_i
        cpy rx_len
        bcs @bad
        lda (RX_ZP),y
        inc rx_i
        ldx rx_cfst
        dec rx_cfst
        cmp #']'
        bne :+
        cpx #1
        bne rx_cclend
:       cmp #RXC_BSL
        bne @lo
        jsr rx_esc
        ldx rx_kind
        beq @lo
        cpx #4
        bcs @besc
        cmp #0
        bne @besc               ; \D \W \S not in a class
        jsr rx_crng
        jmp @cl
@lo:    sta rx_clo
        sta rx_chi
        ldy rx_i                ; - then not ]: a range
        cpy rx_len
        bcs @add
        lda (RX_ZP),y
        cmp #'-'
        bne @add
        iny
        cpy rx_len
        bcs @add
        lda (RX_ZP),y
        cmp #']'
        beq @add
        iny
        sty rx_i
        cmp #RXC_BSL
        bne :+
        jsr rx_esc
        ldx rx_kind
        bne @besc
:       sta rx_chi
        cmp rx_clo
        bcs @add
        lda #RXE_RANGE
        jmp rx_err
@add:   lda rx_clo
        ldy rx_chi
        jsr rx_emit2
        inc rx_ccnt
        jmp @cl
@bad:   lda #RXE_CLASS
        jmp rx_err
@besc:  lda #RXE_ESC
        jmp rx_err
rx_cclend:
        ldx rx_cpos
        lda rx_ccnt
        sta rx_prog+1,x
        jmp rx_caq

; the end of the pattern
rx_cend:
        lda rx_d
        beq :+
        lda #RXE_PAREN
        jmp rx_err
:       jsr rx_alts
        lda #RX_MATCH
        jsr rx_emit
        ldx #0
        lda rx_prog
        cmp #RX_BOL
        bne :+
        inx
:       stx rx_anch
        clc
        rts

; rx_err: A the error: back to rx_compile's caller, carry set
rx_elong:
        lda #RXE_LONG
rx_err: ldx rx_csp
        txs
        sec
        rts

; rx_emit: A at the program's end (X changed); rx_emit2: A, then Y
rx_emit2:
        jsr rx_emit
        tya
rx_emit:
        ldx rx_n
        cpx #RX_PROGMAX
        bcs rx_elong
        sta rx_prog,x
        inc rx_n
        rts

; rx_ins: rx_k bytes made free at A (what is after moved up)
rx_ins: sta rx_t
        lda rx_n
        clc
        adc rx_k
        cmp #RX_PROGMAX+1
        bcs rx_elong
        lda rx_n
        sec
        sbc rx_t
        sta rx_t+1              ; bytes to move
        ldx rx_n
        txa
        clc
        adc rx_k
        tay
        sty rx_n
@m:     lda rx_t+1
        beq @r
        dex
        dey
        lda rx_prog,x
        sta rx_prog,y
        dec rx_t+1
        jmp @m
@r:     rts

; rx_copy: the atom (rx_ql bytes at rx_qs) once more at the end
rx_copy:
        lda rx_n
        clc
        adc rx_ql
        cmp #RX_PROGMAX+1
        bcs rx_elong
        ldx rx_qs
        ldy rx_n
        lda rx_ql
        sta rx_t+1
@c:     lda rx_t+1
        beq @r
        lda rx_prog,x
        sta rx_prog,y
        inx
        iny
        dec rx_t+1
        jmp @c
@r:     sty rx_n
        rts

; rx_rel: the jump at A to Y (its offset, -128..127)
rx_rel: sta rx_t+2
        tya
        sec
        sbc rx_t+2
        tay
        bcc @neg
        bmi @long
        bpl @ok
@neg:   bpl @long
@ok:    ldx rx_t+2
        tya
        sta rx_prog+1,x
        rts
@long:  jmp rx_elong

; rx_esc: the character after \ : rx_kind 0 a literal (A), 1-3 \d \w \s
; (A 0, or $80 for \D \W \S), 4 \b (A 0) \B (1), 5 \1-\9 (A the group)
rx_esc: ldy rx_i
        cpy rx_len
        bcs @bad
        lda (RX_ZP),y
        inc rx_i
        ldx #RX_NESC-1
:       cmp rx_elet,x
        beq @hit
        dex
        bpl :-
        ldx #0
        stx rx_kind
        cmp #'0'
        bcc @r
        cmp #'9'+1
        bcs @alpha
        and #$0F                ; \1-\9
        beq @bad
        ldx #5
        stx rx_kind
@r:     rts
@alpha: pha                     ; a letter: not known
        and #$7F
        cmp #$41
        bcc :+
        cmp #$5B
        bcc @bad
:       pla
        rts
@hit:   lda rx_ekind,x
        sta rx_kind
        lda rx_eval,x
        rts
@bad:   lda #RXE_ESC
        jmp rx_err

; the letters after \ (PETSCII: d is $44, D $C4), what each is
rx_elet:  .byte $44, $C4, $57, $D7, $53, $D3, $42, $C2, $54, $4E, $52
RX_NESC = * - rx_elet
rx_ekind: .byte 1,   1,   2,   2,   3,   3,   4,   4,   0,   0,   0
rx_eval:  .byte 0,   $80, 0,   $80, 0,   $80, 0,   1,   $09, $0A, $0D

; rx_crng: the ranges of \d \w \s (rx_kind 1-3) into the class
rx_crng:
        ldx rx_kind
        lda rx_crc-1,x
        sta rx_k
        lda rx_cro-1,x
        sta rx_t
@r:     ldx rx_t
        lda rx_ctab,x
        ldy rx_ctab+1,x
        jsr rx_emit2
        inc rx_ccnt
        inc rx_t
        inc rx_t
        dec rx_k
        bne @r
        rts

rx_ctab:
rx_cd:  .byte $30,$39                                   ; \d
rx_cw:  .byte $30,$39, $41,$5A, $5F,$5F, $61,$7A, $C1,$DA ; \w
rx_cs:  .byte $20,$20, $09,$0D, $A0,$A0                  ; \s
rx_cro: .byte rx_cd-rx_ctab, rx_cw-rx_ctab, rx_cs-rx_ctab
rx_crc: .byte 1, 5, 3

; rx_brace: { just read: carry clear and rx_qmin, rx_qmax when a repeat
; {n} {n,} {,m} {n,m} follows (rx_i after it); carry set when not
rx_brace:
        ldy rx_i
        cpy rx_len
        bcs @no
        lda (RX_ZP),y
        cmp #RXC_RBR
        beq @no                 ; {}: itself
        jsr rx_num
        sta rx_qmin
        sta rx_qmax
        cpy rx_len
        bcs @no
        lda (RX_ZP),y
        cmp #','
        bne @end
        iny
        lda #$FF
        sta rx_qmax
        jsr rx_num
        cpx #0
        beq :+
        sta rx_qmax
        cmp #$FF
        beq @long
:       cpy rx_len
        bcs @no
        lda (RX_ZP),y
@end:   cmp #RXC_RBR
        bne @no
        iny
        sty rx_i
        lda rx_qmin
        cmp #$FF
        beq @long
        lda rx_qmax
        cmp rx_qmin
        bcs :+
        lda #RXE_MINMAX
        jmp rx_err
:       clc
        rts
@no:    sec
        rts
@long:  jmp rx_elong

; rx_num: the digits at Y: A their value (255: too big), X how many
rx_num: lda #0
        sta rx_t
        tax
@d:     cpy rx_len
        bcs @e
        lda (RX_ZP),y
        sec
        sbc #'0'
        cmp #10
        bcs @e
        sta rx_t+1
        lda rx_t
        cmp #25
        bcs @big
        asl a
        asl a
        adc rx_t
        asl a
        adc rx_t+1
        bcc :+
@big:   lda #$FF
:       sta rx_t
        iny
        inx
        bne @d
@e:     lda rx_t
        rts

; rx_quant: the atom (rx_atom to the end) repeated rx_qmin to rx_qmax
; times ($FF: no end), rx_lazy
rx_quant:
        lda rx_n
        sec
        sbc rx_atom
        sta rx_ql
        lda rx_atom
        sta rx_qs
        lda rx_qmin
        bne @mand
        lda rx_qmax
        cmp #$FF
        bne :+
        jmp rx_star             ; {0,}
:       cmp #0
        bne :+
        lda rx_atom             ; {0,0}: nothing
        sta rx_n
        rts
:       lda #2                  ; {0,m}: the atom the first optional one
        sta rx_k
        lda rx_atom
        jsr rx_ins
        ldx rx_atom
        stx rx_qf
        jsr rx_skop
        sta rx_prog,x
        inc rx_qs
        inc rx_qs
        ldx rx_qmax
        dex
        stx rx_qr
        jmp @opts
@mand:  ldx rx_qmin             ; {n,...}: n-1 more copies
        dex
        stx rx_qr
:       lda rx_qr
        beq :+
        jsr rx_copy
        dec rx_qr
        jmp :-
:       lda rx_qmax
        cmp #$FF
        bne @fin
        lda rx_qmin
        cmp #1
        bne :+
        jmp rx_plus             ; {1,}
:       lda rx_n                ; {n,}: a copy, repeated
        pha
        jsr rx_copy
        pla
        sta rx_atom
        jmp rx_star
@fin:   lda rx_qmax             ; {n,m}: m-n optional copies
        sec
        sbc rx_qmin
        sta rx_qr
        lda rx_n
        sta rx_qf
@opts:  lda rx_qr
        beq @patch
        jsr rx_skop
        ldy #0
        jsr rx_emit2
        jsr rx_copy
        dec rx_qr
        jmp @opts
@patch: lda rx_qf               ; each optional copy's split: to the end
@p:     cmp rx_n
        bcs @r
        pha
        ldy rx_n
        jsr rx_rel
        pla
        clc
        adc #2
        bcs @r
        adc rx_ql
        bcc @p
@r:     rts

; rx_skop: A the split that enters an optional part (or skips it, lazy)
rx_skop:
        lda rx_lazy
rx_skopa:
        beq :+
        lda #RX_SPLR - RX_SPL
:       clc
        adc #RX_SPL
        rts

; rx_star: the atom repeated, 0 or more times: a split to skip it, then
; rx_plus
rx_star:
        lda #2
        sta rx_k
        lda rx_atom
        jsr rx_ins
        ldx rx_atom
        jsr rx_skop
        sta rx_prog,x
        inc rx_atom
        inc rx_atom
        jsr rx_plus
        lda rx_atom
        sec
        sbc #2
        ldy rx_n
        jmp rx_rel

; rx_plus: the atom repeated, once or more: a split back to it (a group's
; pass marked, and the loop left when it took nothing)
rx_plus:
        lda rx_agrp
        beq @nm
        lda rx_nmark
        cmp #RX_NSLOT
        bcc :+
        jmp rx_elong
:       sta rx_qb
        inc rx_nmark
        lda #2
        sta rx_k
        lda rx_atom
        jsr rx_ins
        ldx rx_atom
        lda #RX_SAVE
        sta rx_prog,x
        lda rx_qb
        sta rx_prog+1,x
        lda #RX_EMPT
        ldy rx_qb
        jsr rx_emit2
@nm:    lda rx_n
        sta rx_qb
        lda rx_lazy             ; greedy: back first; lazy: on first
        eor #1
        jsr rx_skopa
        ldy #0
        jsr rx_emit2
        lda rx_qb
        ldy rx_atom
        jmp rx_rel

; ---------------------------------------------------------------------------
; Matching

rx_exec:
        sta rx_len
        tsx
        stx rx_csp
        lda rx_limit
        sta rx_cnt
        lda rx_limit+1
        sta rx_cnt+1
        lda rx_start
        sta rx_s
        cmp rx_len
        beq rx_try
        bcs rx_none
rx_try: ldx #RX_NSLOT-1         ; a start: no groups yet, the stack empty
        lda #$FF
:       sta rx_slot,x
        dex
        bpl :-
        lda #0
        sta rx_sp
        lda rx_s
        sta rx_pos
        ldx #0
        jmp rx_step

rx_fail0:                       ; nothing more to try from this start
.ifndef RX_ONCE
        lda rx_anch
        bne rx_none
        lda rx_s
        cmp rx_len
        bcs rx_none
        inc rx_s
        jmp rx_try
.endif
rx_none:
        lda #0
        clc
        bcc rx_out
rx_ok:  lda rx_s
        sta rx_slot
        lda rx_pos
        sta rx_slot+1
        lda #1
        clc
        bcc rx_out
rx_estack:
        lda #RXE_STACK
        sec
        bcs rx_out
rx_esteps:
        lda #RXE_STEPS
        sec
rx_out: ldx rx_csp
        txs
        php
        pha
        lda rx_limit            ; the steps taken
        sec
        sbc rx_cnt
        sta rx_steps
        lda rx_limit+1
        sbc rx_cnt+1
        sta rx_steps+1
        pla
        plp
        rts

; rx_push: A, then rx_pb, on the stack (X kept)
rx_push:
        ldy rx_sp
        cpy #RX_STACK
        bcs rx_estack
        sta rx_sta,y
        lda rx_pb
        sta rx_stb,y
        iny
        sty rx_sp
        rts

; rx_fail: back to the last way not tried (the slots given back on the
; way), or the next start
rx_fail:
        ldy rx_sp
        beq rx_fail0
        dey
        sty rx_sp
        lda rx_sta,y
        cmp #RX_MARK
        bcs @slot
        tax
        lda rx_stb,y
        sta rx_pos
        jmp rx_step
@slot:  and #$1F
        tax
        lda rx_stb,y
        sta rx_slot,x
        jmp rx_fail

; rx_step: the instruction at X (a step counted)
rx_step:
        lda rx_cnt
        bne :+
        lda rx_cnt+1
        beq rx_esteps
        dec rx_cnt+1
:       dec rx_cnt
        ldy rx_prog,x
        lda rx_oph,y
        pha
        lda rx_opl,y
        pha
        rts

rx_o_chr:
        ldy rx_pos
        cpy rx_len
        bcs rx_fail
        lda (RX_ZP),y
        cmp rx_prog+1,x
        bne rx_fail
        inc rx_pos
        inx
        inx
        jmp rx_step

rx_o_any:
        ldy rx_pos
        cpy rx_len
        bcs rx_fail
        lda (RX_ZP),y
        cmp #$0D
        beq rx_fail
        cmp #$0A
        beq rx_fail
        inc rx_pos
        inx
        jmp rx_step

rx_o_bol:
        lda rx_pos
        bne rx_fail
        inx
        jmp rx_step

rx_o_eol:
        lda rx_pos
        cmp rx_len
        bne rx_fl
        inx
        jmp rx_step

rx_fl:  jmp rx_fail

rx_o_cls:
        ldy rx_pos
        cpy rx_len
        bcs rx_fl
        lda (RX_ZP),y
        sta rx_c
        lda rx_prog+1,x
        sta rx_cn
        and #$7F
        tay
        inx
        inx
        lda #0
        sta rx_hit
@r:     dey
        bmi @e
        lda rx_c
        cmp rx_prog,x
        bcc @n
        lda rx_prog+1,x
        cmp rx_c
        bcc @n
        lda #$80
        sta rx_hit
@n:     inx
        inx
        bne @r
@e:     lda rx_hit
        eor rx_cn
        bpl rx_fl
        inc rx_pos
        jmp rx_step

rx_o_spl:                       ; on; the target later
        txa
        clc
        adc rx_prog+1,x
        ldy rx_pos
        sty rx_pb
        jsr rx_push
        inx
        inx
        jmp rx_step

rx_o_splr:                      ; to the target; on later
        txa
        clc
        adc #2
        ldy rx_pos
        sty rx_pb
        jsr rx_push
rx_o_jmp:
        txa
        clc
        adc rx_prog+1,x
        tax
        jmp rx_step

rx_o_save:
        ldy rx_prog+1,x
        lda rx_sp               ; (nothing to go back to: nothing kept)
        beq @set
        lda rx_slot,y
        sta rx_pb
        tya
        ora #RX_MARK
        jsr rx_push
        ldy rx_prog+1,x
@set:   lda rx_pos
        sta rx_slot,y
        inx
        inx
        jmp rx_step

rx_o_empt:
        ldy rx_prog+1,x
        lda rx_slot,y
        cmp rx_pos
        bne :+
        inx                     ; the pass took nothing: out of the loop
        inx
:       inx
        inx
        jmp rx_step

rx_o_match:
        jmp rx_ok

rx_o_bref:
        ldy rx_prog+1,x
        lda rx_slot,y
        sta rx_c
        cmp #$FF
        beq @f
        lda rx_slot+1,y
        cmp #$FF
        beq @f
        sec
        sbc rx_c
        bcc @f
        sta rx_cn               ; its length
        clc
        adc rx_pos
        bcs @f
        cmp rx_len
        beq :+
        bcs @f
:       stx rx_hit+0
@c:     lda rx_cn
        beq @ok
        ldy rx_c
        lda (RX_ZP),y
        sta rx_pb
        ldy rx_pos
        lda (RX_ZP),y
        cmp rx_pb
        bne @f
        inc rx_c
        inc rx_pos
        dec rx_cn
        jmp @c
@ok:    ldx rx_hit
        inx
        inx
        jmp rx_step
@f:     jmp rx_fail

rx_o_bnd:
        lda #0
        sta rx_hit
        ldy rx_pos
        beq :+
        dey
        lda (RX_ZP),y
        jsr rx_isw
        bcc :+
        inc rx_hit
:       ldy rx_pos
        cpy rx_len
        bcs :+
        lda (RX_ZP),y
        jsr rx_isw
        bcc :+
        inc rx_hit
:       lda rx_hit
        and #1
        eor rx_prog+1,x
        beq @f
        inx
        inx
        jmp rx_step
@f:     jmp rx_fail

; rx_isw: carry set when A is a word character (\w)
rx_isw: ldy #8
@l:     cmp rx_cw,y
        bcc @n
        cmp rx_cw+1,y
        beq @y
        bcc @y
@n:     dey
        dey
        bpl @l
        clc
        rts
@y:     sec
        rts

; the handlers, by instruction (their address - 1, for RTS)
rx_opl: .lobytes rx_o_match-1, rx_o_chr-1, rx_o_any-1, rx_o_cls-1, rx_o_bol-1, rx_o_eol-1, rx_o_spl-1, rx_o_splr-1, rx_o_jmp-1, rx_o_save-1, rx_o_empt-1, rx_o_bref-1, rx_o_bnd-1
rx_oph: .hibytes rx_o_match-1, rx_o_chr-1, rx_o_any-1, rx_o_cls-1, rx_o_bol-1, rx_o_eol-1, rx_o_spl-1, rx_o_splr-1, rx_o_jmp-1, rx_o_save-1, rx_o_empt-1, rx_o_bref-1, rx_o_bnd-1
