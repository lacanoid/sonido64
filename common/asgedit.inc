; ===========================================================================
; asgedit.inc - the assigns set from a line of text, listed, saved: ASSIGN
; (cmds/assign.s) and PREFS's ASSIGNS page (cmds/prefs.s)
;
;   asg_get   the table to ASG_TAB; carry set: none here, X its text
;   asg_line  BUF from Y: NAME: TARGET /A /S as ASSIGN takes it (NAME: alone
;             clears it; /S: saved too; /S alone: saved as it is); carry set:
;             X its text, or $FF: the drive's answer, asg_ans
;   asg_list  a line each to ASG_OUT (A a character, X and Y kept; $0D ends
;             a line); ASG_OWN = 1: not PROG: and SYS:
;
; Texts: asg_t + X, a 0 after each. The includer gives ASG_OUT, ASG_TAB (two
; pages of its own), hm_name (home.inc, HM_NAMES, HM_DEV = asg_drv) and
; includes ultapi.inc (ULT_XDOS = 1).
; ===========================================================================

        .scope asg_s
TAB     = ASG_TAB               ; the table, a page (f_assign: FAS_GET)
NEW     = ASG_TAB+$100          ; the one made from it
NM_MAX  = 5                     ; a name and its ":"
P_MAX   = ::AS_LMAX - ::AS_TXT - NM_MAX ; a path
ASG_AT  = $5100                 ; (the file's address, not used)

; list: each assign, a line: NAME: (or "+"), the drive right-aligned (" 8:",
; "10:"; none before another assign's name), the path; PROG and SYS (the
; drive by KEEP) named
list:   ldx #AS_FIRST
@l:     stx lx
        lda TAB,x
        bne :+
        rts
:       sta fl
        and #AS_LMAX
        clc
        adc lx
        sta nx
.ifdef ASG_OWN                  ; (PROG: and SYS: left out)
        jsr given
        bcc :+
        ldx nx
        bne @l
:
.endif
        lda TAB+AS_DEV,x
        sta dv
        inx
        inx
        ldy #0
        bit fl
        bvc @nm
        lda #'+'
        jsr ASG_OUT
        iny
        bne :+
@nm:    lda TAB,x
        jsr ASG_OUT
        inx
        iny
        cmp #':'
        bne @nm
:       lda #' '
        jsr ASG_OUT
        iny
        cpy #6
        bcc :-
        stx lx
        bit fl
        bmi @no
        lda dv
        cmp #AS_PROG
        beq @no
        bcc :+
        lda k_shdev
:       ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        txa
        cmp #'0'                ; (right-aligned: " 8", "10")
        bne :+
        lda #' '
:       jsr ASG_OUT
        pla
        jsr ASG_OUT
        lda #':'                ; ("10:", then the path)
        bne @path
@no:    lda #' '
        jsr ASG_OUT
        jsr ASG_OUT
@path:  jsr ASG_OUT
        ldx lx
:       cpx nx
        beq :+
        lda TAB,x
        jsr ASG_OUT
        inx
        bne :-
:       bit fl
        bmi @r
        lda dv
        cmp #AS_PROG
        bcc @r
        ldy #t_prog-t_msg
        cmp #AS_PROG
        beq :+
        ldy #t_sys-t_msg
        lda #' '                ; (a space after its ":" or path)
        jsr ASG_OUT
:       lda t_msg,y
        beq @r
        jsr ASG_OUT
        iny
        bne :-
@r:     lda #$0D
        jsr ASG_OUT
        ldx nx
        jmp @l

; name: NAME or NAME: (1-4 letters, not U, the Ultimate's), then a target
; or none (cleared); then /A, /S. /S alone: the table saved as it is
line:   ldx #0
        stx sv
        stx md
        jsr skip
        cmp #'/'
        bne name
        jsr switch
        bcs bad
        jmp save
name:   ldx #0
        stx fl
        stx dv
        stx pl
        stx md
        jsr letters
        bcs bad
        cpx #1                  ; "U" alone: the Ultimate's (later)
        bne :+
        lda nm
        cmp #'U'
        beq bad
:       lda #':'
        sta nm,x
        inx
        stx nl
        lda BUF,y
        cmp #':'
        bne :+
        iny
        lda BUF,y
:       tax                     ; (the end: the compare's flags are not A's)
        beq :+
        cmp #' '
        bne bad
:       jsr skip
        beq :+
        cmp #'/'
        bne target
        jsr switch
        bcs bad
:       jmp make                ; ASSIGN NAME: cleared (md 0)
bad:    ldx #t_bad-t_msg        ; ?BAD ARGUMENT
        .byte $2C
bdrv:   ldx #t_drv-t_msg        ; ?BAD DRIVE
        sec
        rts

; target: the drive, 8: to 30: (the user: "assign q: 8:" for a drive; the
; ":" may be left out before "//"), or "*" or "*:", the system's; or
; another assign's name and ":"; the path as the drive takes it (up to
; P_MAX); " /A": one more place
target: inc md                  ; (1: set)
        cmp #'*'
        bne :+
        iny
        lda #AS_SYS
        bne @dv
:       jsr digit
        bcs @as
        sta ln
        iny
        jsr digit
        bcs :+
        iny
        pha
        lda ln                  ; ln * 10 + the digit
        asl a
        asl a
        adc ln
        asl a
        sta ln
        pla
        adc ln
        sta ln
:       lda ln
        cmp #8
        bcc bdrv
        cmp #31
        bcs bdrv
        ldx BUF,y
        cpx #':'
        beq @dv
        cpx #'/'
        bne bdrv
        ldx BUF+1,y             ; ("8/S": no path)
        cpx #'/'
        bne bdrv
@dv:    sta dv
        lda BUF,y
        cmp #':'
        bne :+
        iny
:       tya                     ; (as listed: a space before the "//")
        tax
        jsr skip
        cmp #'/'
        bne :+
        cmp BUF+1,y
        beq :++
:       txa
        tay
:       ldx #0
        beq @p
@as:    ldx #NM_MAX             ; NAME: (to path, as it is)
        jsr letters
        bcs bad
        lda BUF,y
        cmp #':'
        bne bad
        sta nm,x
        inx
        iny
        lda #AS_F_AS
        sta fl
        txa                     ; (nm+NM_MAX is path)
        sec
        sbc #NM_MAX
        tax
@p:     lda BUF,y
        beq @pe
        cmp #' '
        beq @pe
        cpx #P_MAX
        bcs bad2
        sta path,x
        inx
        iny
        bne @p
@pe:    stx pl
        jsr switch
        bcs bad2
        jmp make

; switch: /A (one more place), /S (saved too), any order, to the end
switch: jsr skip
        beq @ok
        cmp #'/'
        bne @bad
        iny
        lda BUF,y
        iny
        cmp #'A'
        bne :+
        lda md                  ; (a target there)
        beq @bad
        lda #2
        sta md
        bne switch
:       cmp #'S'
        bne @bad
        sta sv
        beq switch              ; (always)
@bad:   sec
        rts
@ok:    clc
        rts

bad2:   jmp bad

; make: NEW from TAB with the change (md 0: nm out, 1: nm this place alone,
; 2: one more place after nm's), back to xdos64
make:   tsx
        stx sp
        ldx #0
:       lda TAB,x               ; (the header; xdos64's code after AS_END)
        cpx #AS_FIRST
        bcc :+
        cpx #AS_END
        bcs :+
        lda #0
:       sta NEW,x
        inx
        bne :--
        stx fnd
        ldy #AS_FIRST
        sty to
        ldx #AS_FIRST
@e:     lda TAB,x
        beq @end
        and #AS_F_MORE
        bne @cp
        jsr same
        bne @cp
        inc fnd
        lda md
        cmp #2
        bne :+
        jsr ecopy               ; added: its places first
:       jsr eskip
        lda TAB,x
        and #AS_F_MORE
        beq @its
        lda md
        cmp #2
        bne :-
        jsr ecopy
        jmp :-
@its:   lda md
        beq @e
        cmp #2
        lda #0
        bcc :+
        lda #AS_F_MORE
:       jsr eput
        jmp @e
@cp:    jsr ecopy
        jsr eskip
        jmp @e
@end:   lda fnd
        bne @ok
        lda md
        bne :+
        ldx #t_not-t_msg        ; ?NOT ASSIGNED
        sec
        rts
:       lda #0
        jsr eput
@ok:    lda #FAS_PUT
        ldx #<NEW
        ldy #>NEW
        xcall "f_assign"
        jsr get
        lda sv
        bne save
        clc
        rts

; save: the assigns but PROG: and SYS: to the file ASSIGNS, on the system's
; drive, in home's SYSTEM: a load address, the entries as in the table, a 0.
; xdos64 puts them in its table when it makes it (docs/FILEAPI.md, Names
; and assigns). Carry set: X the text, or $FF: the drive's answer, in ans
save:   lda k_shdev             ; home's drive, or the shell's
        ldx HM_MARK
        cpx #HM_SET
        bne :+
        lda HM_DRV
:       cmp #8
        bcc :+
        cmp #31
        bcc :++
:       lda #8
:       sta adrv
.ifdef ASG_DEV                  ; (the program's HM_DEV)
        sta ASG_DEV
.endif
        lda #15                 ; the old one scratched
        ldx adrv
        tay
        jsr SETLFS
        lda #t_file-t_scr
        ldx #<t_scr
        ldy #>t_scr
        jsr hm_name
        jsr SETNAM
        jsr OPEN
        bcs @e
        jsr answer
        lda #t_file_e-t_file
        ldx #<t_file
        ldy #>t_file
        jsr hm_name
        jsr SETNAM
        lda #2
        ldx adrv
        ldy #1
        jsr SETLFS
        jsr OPEN
        bcs @e
        jsr answer              ; (refused: seen before the bytes go)
        bcs @e
        ldx #2
        jsr CHKOUT
        bcs @e
        lda #<ASG_AT
        jsr CHROUT
        lda #>ASG_AT
        jsr CHROUT
        ldx #AS_FIRST
@l:     stx lx
        lda TAB,x
        beq @z
        and #AS_LMAX
        sta ln
        jsr given
        bcs @n
:       lda TAB,x
        jsr CHROUT
        inx
        dec ln
        bne :-
@n:     lda lx
        tax
        lda TAB,x
        and #AS_LMAX
        clc
        adc lx
        tax
        bne @l
@z:     lda #0
        jsr CHROUT
        jsr CLRCHN
        lda #2
        jsr CLOSE
        jsr answer
@e:     php
        jsr CLRCHN
        lda #2
        jsr CLOSE
        lda #15
        jsr CLOSE
        ldx #$FF
        plp
        rts

; answer: the drive's, to ans (a 0 after it); carry set: 20 or more
answer: ldx #15
        jsr CHKIN
        ldx #0
:       jsr CHRIN
        cmp #$0D
        beq :+
        sta ans,x
        inx
        cpx #38
        bcc :-
:       lda #0
        sta ans,x
        jsr CLRCHN
        lda ans
        cmp #'2'
        rts

; given: carry set: the entry at TAB+X is PROG: or SYS:, or one more place
; of theirs; X kept
given:  lda TAB,x
        and #AS_F_MORE
        bne @m
        lda TAB+AS_TXT,x
        cmp #'P'
        bne :+
        lda TAB+AS_TXT+4,x      ; (4 letters, "PROG:"; PIC: is 3)
        cmp #':'
        bne @no
        lda TAB+AS_TXT+3,x
        cmp #'G'
        bne @no
        beq @yes
:       cmp #'S'
        bne @no
        lda TAB+AS_TXT+1,x
        cmp #'Y'
        bne @no
        lda TAB+AS_TXT+3,x
        cmp #':'
        bne @no
@yes:   sec
        .byte $24
@no:    clc
        ror gvn
@m:     lda gvn
        asl a
        rts

; get: the table to TAB; carry set: none (no xdos64 or no REU), X the text
get:    lda XSIG
        cmp #'X'
        bne @no
        lda XSIG+1
        cmp #'U'
        bne @no
        lda #FAS_GET
        ldx #<TAB
        ldy #>TAB
        xcall "f_assign"
        bcc @r
@no:    ldx #t_none-t_msg       ; ?ASSIGNS NEED XDOS64 AND AN REU
        sec
@r:     rts

; same: Z set: the entry at TAB+X is nm's; X kept
same:   stx lx
        ldy #0
:       lda TAB+AS_TXT,x
        cmp nm,y
        bne :+
        inx
        iny
        cmp #':'
        bne :-
:       php
        ldx lx
        plp
        rts

; eskip: X to the entry after it
eskip:  lda TAB,x
        and #AS_LMAX
        stx lx
        clc
        adc lx
        tax
        rts

; ecopy: the entry at TAB+X to NEW's end; X kept
ecopy:  stx lx
        lda TAB,x
        and #AS_LMAX
        jsr room
:       lda TAB,x
        sta NEW,y
        inx
        iny
        dec ln
        bne :-
        ldx lx
        rts

; eput: the new entry, A = 0 or AS_F_MORE (without the name); X kept
eput:   stx lx
        sta ln
        ora fl
        sta fl
        lda pl
        clc
        adc #AS_TXT
        bit fl
        bvs :+
        adc nl
:       pha
        jsr room
        pla
        ora fl
        sta NEW,y
        iny
        lda dv
        sta NEW,y
        iny
        ldx #0
        bit fl
        bvs @p
:       lda nm,x
        sta NEW,y
        iny
        inx
        cpx nl
        bne :-
        ldx #0
@p:     cpx pl
        beq :+
        lda path,x
        sta NEW,y
        iny
        inx
        bne @p
:       ldx lx
        rts

; room: Y = NEW's end, moved on by A (ln); no room: said, and out
room:   sta ln
        ldy to
        clc
        adc to
        sta to
        cmp #AS_END+1
        bcs :+
        rts
:       ldx sp
        txs
        ldx #t_full-t_msg       ; ?NO ROOM
        sec
        rts

; letters: 1-4 letters at BUF+Y to nm+X: carry clear, X and Y after them;
; else carry set
letters:
        lda #4
        sta ln
@n:     lda BUF,y
        cmp #'A'
        bcc @e
        cmp #'Z'+1
        bcs @e
        sta nm,x
        inx
        iny
        dec ln
        bpl @n
@b:     sec
        rts
@e:     lda ln
        cmp #4
        beq @b
        clc
        rts

; digit: A = BUF,Y as a number 0-9, carry clear; else carry set
digit:  lda BUF,y
        sec
        sbc #'0'
        cmp #10
        rts

; skip: Y past the spaces; Z set at the line's end
skip:   lda BUF,y
        cmp #' '
        bne :+
        iny
        bne skip
:       cmp #0
        rts


        .pushseg
        .segment "RODATA"
t_msg:
t_none: .byte "?NO ASSIGNS HERE (XDOS64 AND AN REU)", 0
t_bad:  .byte "?BAD ARGUMENT (M: 10://PATH/ [/A])", 0
t_drv:  .byte "?A DRIVE IS 8: TO 30:, OR *:", 0
t_not:  .byte "?NOT ASSIGNED", 0
t_full: .byte "?NO ROOM FOR MORE ASSIGNS", 0
t_prog: .byte "(THE PROGRAM'S DRIVE)", 0
t_sys:  .byte "(THE SYSTEM'S DRIVE)", 0
        .assert * - t_msg <= 256, error, "msg: the texts in 256 bytes"

t_scr:  .byte "S//:ASSIGNS"
t_file: .byte "//:ASSIGNS"      ; (secondary address 1: written, a PRG)
t_file_e:

        .segment "BSS"
nm:     .res NM_MAX             ; the name and ":" (then path: letters)
path:   .res P_MAX + NM_MAX
nl:     .res 1                  ; the name's length, with ":"
pl:     .res 1                  ; the path's
dv:     .res 1                  ; the drive
fl:     .res 1                  ; AS_F_...
md:     .res 1                  ; 0 cleared, 1 set, 2 one more place
fnd:    .res 1                  ; the name was there
to:     .res 1                  ; NEW's end
nx:     .res 1
sp:     .res 1                  ; the stack, for ?NO ROOM
lx:     .res 1
ln:     .res 1
sv:     .res 1                  ; /S
adrv:   .res 1                  ; the file's drive
gvn:    .res 1                  ; bit 7: the last name was PROG: or SYS:
ans:    .res 40                 ; the drive's answer
        .popseg
        .endscope
asg_get  = asg_s::get
asg_line = asg_s::line
asg_list = asg_s::list
asg_t    = asg_s::t_msg
asg_ans  = asg_s::ans
asg_drv  = asg_s::adrv
