; ===========================================================================
; args.inc - the command line's arguments (docs/SHELL.md, Arguments):
; words from BUF + COUNT, split on spaces, a quoted name kept whole
;
; 1. The switches, alone: args_mask. Every /X (A-Z) sets bit n of
;    arg_mask, n = the letter's code AND $1F (pip's GETOPT: /A $02 in
;    byte 0, /Z bit 2 of byte 3); arg_test 'F' gives Z clear when /F was
;    typed. A switch is "/" and a letter, then the word's end, digits
;    (/D9: a switch with a value) or the next switch (/F/D); "/GAMES/:X"
;    is a name. Inside quotes nothing is a switch.
;
;    args_word: the next word that is not a switch, for a program that
;    takes a name or two and the switches (INFO).
;
; 2. Typed (ARGS_TMPL defined before the include: where the template's
;    text is, prog_info's pi_tmpl; and .define ARGS_TEMPLATE, the same
;    text, from which tables are made when it is assembled): args_read reads the words against a template
;    as AmigaDOS's ReadArgs does, tiny. The template is a line of text,
;    as HELP and CLI's NAME ? print it, items between commas:
;
;       IMAGE,TO/K,ALL/S,DRIVE/K/N,/D/N,/F
;
;    NAME     a word, by its place (the first free such item)
;    NAME/K   a keyword: NAME, then the value as the next word
;    NAME/S   a keyword alone (given or not)
;    /L       the switch /L (its bit in arg_mask too); /L/N: /L9
;    /A       required: missing, "?REQUIRED ARGUMENT: NAME"
;    /N       a number: decimal, or $hex, 16 bits
;
;    Item n (0-7) gives bit n of arg_given (args_bit n) and arg_at,n /
;    arg_len,n: where the word is in BUF and its length (a quoted name:
;    without its quotes); a number: arg_at its low byte, arg_len its
;    high. A keyword's or a quoted word is never a keyword. Carry set on
;    an error, told as the system's errors are (docs/CLI.md):
;    ?REQUIRED ARGUMENT: NAME, ?BAD ARGUMENT: WORD (a word too many, a
;    keyword without its value, not a number).
;
; Run from BASIC (BUF starts with a token): no arguments. No zero page.
; It is code: include it after the program's start, before code that
; uses arg_test (a macro); ARGS_N, the items, may be used anywhere.
; ARGS_MASK_AT: where arg_mask is (CLI: ARG_MASK), else 4 bytes of BSS.
; ===========================================================================

; arg_test c: A = /c's bit of arg_mask (Z set: not typed)
.macro arg_test c
        lda arg_mask + ((c & $1F) >> 3)
        and #(1 << ((c & $1F) & 7))
.endmacro

        .segment "CODE"

; args_mask: arg_mask from the command line (and, typed, each word into
; its item: ag_take)
args_mask:
        lda #0
        ldx #3
:       sta arg_mask,x
        dex
        bpl :-
.ifdef ARGS_TMPL
        sta arg_given
.endif
        bit BUF                 ; run from BASIC: none
        bmi @r
        ldy COUNT
@w:     jsr ag_sp
        beq @r
        jsr ag_word
.ifdef ARGS_TMPL
        jsr ag_take
.endif
        jmp @w
@r:     rts

; args_word: from Y, the next word that is not a switch (ag_word: ag_w,
; ag_we, ag_q); Z clear and X = ag_w when there is one; Y past it.
; From COUNT, after args_mask (and BUF's first byte checked: run from BASIC)
args_word:
        jsr ag_sp
        beq @r
        jsr ag_word
        lda ag_sw
        bne args_word
        ldx ag_w                ; (never 0: the name is at BUF)
@r:     rts

; ag_sp: Y past spaces; A the character there, Z set at the line's end
ag_sp:  lda BUF,y
        cmp #' '
        bne :+
        iny
        bne ag_sp
:       cmp #0
        rts

; ag_word: the word at Y (A its first character): ag_w its start, ag_we
; its end, ag_q 1 when quoted (ag_w past the quote, ag_we at the closing
; one; what follows up to a space, ,S say, passed over), ag_sw 1 a switch
; (its bit set); Y past it
ag_word:
        ldx #0
        stx ag_sw
        cmp #'"'
        bne :+
        inx
        iny
:       stx ag_q
        sty ag_w
        cmp #'/'
        bne @l
        lda BUF+2,y             ; a letter after the letter: a name
        jsr ag_bit
        bcc @l
        lda BUF+1,y
        jsr ag_bit
        bcs @l
        inc ag_sw
        ora arg_mask,x
        sta arg_mask,x
@l:     lda BUF,y
        beq @e
        ldx ag_q
        bne @in
        cmp #' '
        beq @e
        cmp #'/'                ; a switch ends at the next "/"
        bne @n
        cpy ag_w
        beq @n
        ldx ag_sw
        bne @e
@n:     iny
        bne @l
@in:    cmp #'"'
        bne @n
        sty ag_we
:       iny
        lda BUF,y
        beq :+
        cmp #' '
        bne :-
:       rts
@e:     sty ag_we
        rts

; ag_bit: A a letter A-Z: X the byte of arg_mask, A its bit (carry
; clear); carry set when A is not a letter. Y kept
ag_bit: sec
        sbc #'A'
        cmp #26
        bcs @r
        adc #1                  ; (carry clear) the code AND $1F
        pha
        and #7
        tax
        lda ag_bits,x
        sta ag_t
        pla
        lsr a
        lsr a
        lsr a
        tax
        lda ag_t
        clc
@r:     rts

ag_bits: .byte 1, 2, 4, 8, 16, 32, 64, 128

.ifdef ARGS_TMPL

; The template's items, as tables made when it is assembled (from the
; string ARGS_TEMPLATE): ag_ns, ag_nl the name in ARGS_TMPL, ag_fl:
AG_A = $01                      ; /A required
AG_S = $02                      ; /S
AG_K = $04                      ; /K
AG_P = $40                      ; taken by its place (not /K /S, not /L)
AG_N = $80                      ; /N a number

AG_COUNT .set 0
ag_st  .set 0                   ; the item's start, its name's length,
ag_ln  .set 0                   ;  its modifiers, the state (0 its name,
ag_md  .set 0                   ;  1 after a "/" of a modifier, 2 past
ag_sm  .set 0                   ;  it)
.repeat .strlen(ARGS_TEMPLATE) + 1, ag_i
  .if ag_i = .strlen(ARGS_TEMPLATE)
ag_ch  .set ','
  .else
ag_ch  .set .strat(ARGS_TEMPLATE, ag_i)
  .endif
  .if ag_ch = ','
    .if (ag_md & (AG_K | AG_S)) = 0 .and .strat(ARGS_TEMPLATE, ag_st) <> '/'
ag_md  .set ag_md | AG_P
    .endif
    .ident(.sprintf("AG_NS%d", AG_COUNT)) = ag_st
    .ident(.sprintf("AG_NL%d", AG_COUNT)) = ag_ln
    .ident(.sprintf("AG_FL%d", AG_COUNT)) = ag_md
AG_COUNT .set AG_COUNT + 1
ag_st  .set ag_i + 1
ag_ln  .set 0
ag_md  .set 0
ag_sm  .set 0
  .elseif ag_sm = 1
    .if ag_ch = 'A'
ag_md  .set ag_md | AG_A
    .elseif ag_ch = 'S'
ag_md  .set ag_md | AG_S
    .elseif ag_ch = 'K'
ag_md  .set ag_md | AG_K
    .elseif ag_ch = 'N'
ag_md  .set ag_md | AG_N
    .endif
ag_sm  .set 2
  .elseif ag_ch = '/' .and ag_ln > 0
ag_sm  .set 1
  .elseif ag_sm = 0
ag_ln  .set ag_ln + 1
  .endif
.endrepeat
        .assert AG_COUNT <= 8, error, "args.inc: at most 8 items"
ARGS_N = AG_COUNT               ; the items (usable before the include)

ag_ns:
.repeat AG_COUNT, ag_i
        .byte .ident(.sprintf("AG_NS%d", ag_i))
.endrepeat
ag_nl:
.repeat AG_COUNT, ag_i
        .byte .ident(.sprintf("AG_NL%d", ag_i))
.endrepeat
ag_fl:
.repeat AG_COUNT, ag_i
        .byte .ident(.sprintf("AG_FL%d", ag_i))
.endrepeat

; args_read: the command line against the template; carry set on an
; error (told)
args_read:
        tsx
        stx ag_s
        jsr args_mask
        ldx #0                  ; the required items: given?
@i:     lda ag_fl,x
        lsr a
        bcc @nx
        lda ag_bits,x
        and arg_given
        beq @req
@nx:    inx
        cpx #AG_COUNT
        bne @i
        clc
        rts
@req:   lda ag_nl,x             ; ?REQUIRED ARGUMENT: NAME
        sta ag_c
        lda ag_ns,x
        pha
        ldx #0
        jsr ag_msg
        pla
        tax
:       lda ARGS_TMPL,x
        jsr CHROUT
        inx
        dec ag_c
        bne :-
        jmp ag_fail

; ag_take: the word (ag_word) into its item; Y kept (or past a keyword's
; value)
ag_take:
        sty ag_y
        lda ag_q
        bne @pos                ; quoted: by its place
        lda ag_we               ; the word's length (a switch: /L, 2)
        sec
        sbc ag_w
        ldx ag_sw
        beq :+
        lda #2
:       jsr ag_find
        lda ag_sw
        beq @wd
        bcs @r                  ; (not in the template: arg_mask has it)
        inc ag_w                ; the value after /L
        inc ag_w
        bcc @set
@wd:    bcs @pos
        lda ag_fl,x
        and #AG_K|AG_S
        beq @pos                ; a word by its place, named as one
        and #AG_K
        beq @set                ; /S
        stx ag_n                ; /K: the value is the next word
        jsr ag_sp
        beq ag_bad
        jsr ag_word
        sty ag_y
        ldx ag_n
        bpl @set
@pos:   ldx #0                  ; the first free item taken by its place
@p:     cpx #AG_COUNT
        bcs ag_bad              ; none: a word too many
        lda ag_fl,x
        and #AG_P
        beq @pn
        lda ag_bits,x
        and arg_given
        beq @set
@pn:    inx
        bne @p
@set:   lda ag_bits,x
        ora arg_given
        sta arg_given
        lda ag_w
        sta arg_at,x
        lda ag_we
        sec
        sbc ag_w
        sta arg_len,x
        lda ag_fl,x
        bpl @r
        jsr ag_num
        bcs ag_bad
@r:     ldy ag_y
        rts

; ag_bad: ?BAD ARGUMENT: the word; ag_fail: back from args_read, carry set
ag_bad: ldx #ag_tbad-ag_txt
        jsr ag_msg
        ldy ag_w
:       cpy ag_we
        bcs ag_fail
        lda BUF,y
        jsr CHROUT
        iny
        bne :-
ag_fail:
        lda #$0D
        jsr CHROUT
        ldx ag_s
        txs
        sec
        rts

; ag_msg: "?REQUIRED" (X 0) or "?BAD" (X ag_tbad-ag_txt), " ARGUMENT: "
ag_msg: jsr @p
        ldx #ag_targ-ag_txt
@p:     lda ag_txt,x
        beq :+
        jsr CHROUT
        inx
        bne @p
:       rts

ag_txt:  .byte "?REQUIRED", 0
ag_tbad: .byte "?BAD", 0
ag_targ: .byte " ARGUMENT: ", 0

; ag_find: X the item named as the word (A its length, from ag_w);
; carry set when none; Y = ag_y
ag_find:
        sta ag_t
        ldx #AG_COUNT-1
@i:     lda ag_nl,x
        cmp ag_t
        bne @nx
        sta ag_c
        stx ag_n
        lda ag_ns,x
        tax
        ldy ag_w
:       lda ARGS_TMPL,x
        cmp BUF,y
        bne @no
        inx
        iny
        dec ag_c
        bne :-
        ldx ag_n                ; (carry set: equal)
        clc
        bcc @r
@no:    ldx ag_n
@nx:    dex
        bpl @i
        sec
@r:     ldy ag_y
        rts

; ag_num: the word (ag_w to ag_we) as a number, decimal or $hex, into
; arg_at,x (low) and arg_len,x (high); carry set when it is not one
ag_num: lda #0
        sta arg_at,x
        sta arg_len,x
        lda #10
        sta ag_c
        ldy ag_w
        lda BUF,y
        cmp #'$'
        bne :+
        lda #16
        sta ag_c
        iny
:       cpy ag_we               ; no digits: not a number
        bcs @r
@d:     lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcc :+
        sbc #'A'-'0'-10         ; A-F: 10-15
        cmp #10
        bcc @bad                ; (between 9 and A)
:       cmp ag_c
        bcs @r
        sta ag_t                ; the number x the base + the digit
        lda arg_at,x
        sta ag_v
        lda arg_len,x
        sta ag_v+1
        lda ag_t
        sta arg_at,x
        lda #0
        sta arg_len,x
        lda ag_c
        sta ag_t
:       lda arg_at,x
        clc
        adc ag_v
        sta arg_at,x
        lda arg_len,x
        adc ag_v+1
        sta arg_len,x
        dec ag_t
        bne :-
        iny
        cpy ag_we
        bcc @d
        clc
        rts
@bad:   sec
@r:     rts

.endif                          ; (ARGS_TMPL)

        .segment "BSS"
.ifdef ARGS_MASK_AT
arg_mask = ARGS_MASK_AT
.else
arg_mask: .res 4                ; /A-/Z: bit (letter AND $1F)
.endif
ag_w:   .res 1                  ; the word: its start, its end
ag_we:  .res 1
ag_q:   .res 1                  ; quoted
ag_sw:  .res 1                  ; a switch
ag_t:   .res 1
.ifdef ARGS_TMPL
arg_given: .res 1               ; bit n: item n given
arg_at:    .res AG_COUNT        ; item n: where in BUF (a number: low)
arg_len:   .res AG_COUNT        ;  and how long (a number: high)
ag_s:   .res 1                  ; the stack at args_read
ag_y:   .res 1
ag_n:   .res 1
ag_c:   .res 1
ag_v:   .res 2
.endif
        .segment "CODE"
