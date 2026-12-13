; ===========================================================================
; repl.inc - a command's prompt loop (docs/DUP.md, Its prompt; the user,
; 2026-12-13: "dup and pip should run in REPL loops which end on empty
; input line (enter)"): pip's and DUP's. The title once, then the prompt,
; a line read with the screen editor into BUF (from BUF+1, BUF a space),
; the prompt passed over when the line was typed over an old one, and
; do_line run on it; an empty line ends it, back to the caller of start
; (quit: the stack as sp_save had it).
;
; The program gives: t_msg, t_title, t_prompt (4 characters: "PIP>"),
; msg, out, do_line, sp_save; args.inc's ag_sp before it.
; ===========================================================================

repl:   ldx #t_title-t_msg      ; PIP V0.01
        jsr msg
@l:     ldx #t_prompt-t_msg     ; PIP>
        jsr msg
        lda #' '                ; (BUF+1 on: args_word's word never at 0)
        sta BUF
        ldy #1
@r:     jsr CHRIN               ; the line, with the screen editor
        cmp #$0D
        beq @e
        cpy #88
        bcs @r
        sta BUF,y
        iny
        bne @r
@e:     lda #0
        sta BUF,y
        lda #$0D
        jsr out
        ldy #1                  ; typed again over an old prompt: past it
        ldx #3
:       lda BUF+1,x
        cmp t_prompt,x
        bne :+
        dex
        bpl :-
        ldy #5
:       sty COUNT
        jsr ag_sp
        beq quit                ; an empty line ends it
        jsr do_line
        jmp @l
quit:   ldx sp_save
        txs
        rts
