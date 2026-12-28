; ===========================================================================
; assign - the assigns from the shell (docs/COMMANDS.md, File specs and
; assigns; docs/FILEAPI.md, Names and assigns), as AmigaDOS's ASSIGN:
;
;   ASSIGN              the assigns: the name, the drive (right-aligned),
;                       the path; PROG: and SYS: the given ones; "+" one
;                       more place for the name above
;   ASSIGN M: 10//MUSIC/  M: set: drive 10, the folder MUSIC ("10://MUSIC/"
;                       too; "*" the system's drive, KEEP's shell drive)
;   ASSIGN M: R:MUSIC/  M: the folder MUSIC in what R: is, then
;   ASSIGN M: 8 /A      M: one more place, looked in after the others
;   ASSIGN M:           M: cleared, all its places
;
; The table is xdos64's (0.32, API 15: f_assign, in the REU), so they
; last through programs, xdos64 put again and a reset; without xdos64 or
; an REU there are none: said so. A transient command, not CLI's own:
; CLI has no room (docs/CLI.md).
; ===========================================================================

        .include "sys.inc"
        .include "keep.inc"
        .include "proginfo.inc"
ULT_XDOS = 1
        .include "ultapi.inc"

.define ASSIGN_VERSION "0.03"

KEY_RETURN = $0D
TAB     = $2000                 ; the table, a page (f_assign: FAS_GET)
NEW     = $2100                 ; the one made from it
NM_MAX  = 5                     ; a name and its ":"
P_MAX   = AS_LMAX - AS_TXT - NM_MAX ; a path

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIOATKH #T", "NAME,TARGET,ADD/S"

        .segment "CODE"

start:  lda XSIG                ; xdos64 with its table (an REU)?
        cmp #'X'
        bne @no
        lda XSIG+1
        cmp #'U'
        bne @no
        lda #FAS_GET
        ldx #<TAB
        ldy #>TAB
        xcall "f_assign"
        bcc :+
@no:    ldx #t_none-t_msg       ; ?ASSIGNS NEED XDOS64 AND AN REU
        jmp msgr
:       lda BUF                 ; a token: run from BASIC, no arguments
        bmi list
        ldy COUNT
        jsr skip
        beq list
        jmp name

; list: each assign, a line: NAME: (or "+"), the drive right-aligned (" 8",
; "10"; none before another assign's name), the path; PROG and SYS (the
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
        lda TAB+AS_DEV,x
        sta dv
        inx
        inx
        ldy #0
        bit fl
        bvc @nm
        lda #'+'
        jsr CHROUT
        iny
        bne :+
@nm:    lda TAB,x
        jsr CHROUT
        inx
        iny
        cmp #':'
        bne @nm
:       lda #' '
        jsr CHROUT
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
:       cmp #10
        bcs :+
        pha
        lda #' '
        jsr CHROUT
        pla
:       tax
        lda #0
        jsr LINPRT
        jmp @path
@no:    lda #' '
        jsr CHROUT
        jsr CHROUT
@path:  lda #' '
        jsr CHROUT
        ldx lx
:       cpx nx
        beq :+
        lda TAB,x
        jsr CHROUT
        inx
        bne :-
:       bit fl
        bmi @r
        lda dv
        cmp #AS_PROG
        bcc @r
        pha
        cpx lx                  ; (a space after a path)
        beq :+
        lda #' '
        jsr CHROUT
:       pla
        ldx #t_prog-t_msg
        cmp #AS_PROG
        beq :+
        ldx #t_sys-t_msg
:       jsr msg
@r:     lda #KEY_RETURN
        jsr CHROUT
        ldx nx
        jmp @l

; name: NAME or NAME: (1-4 letters, not U, the Ultimate's), then a target
; or none (cleared)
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
        bne target
        jmp make                ; ASSIGN NAME: cleared (md 0)
bad:    ldx #t_bad-t_msg        ; ?BAD ARGUMENT
        jmp msgr
bdrv:   ldx #t_drv-t_msg        ; ?BAD DRIVE
        jmp msgr

; target: the drive (8-30, or "*" the system's), ":" after it or not, or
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
@dv:    sta dv
        lda BUF,y
        cmp #':'
        bne :+
        iny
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
        bcs bad
        sta path,x
        inx
        iny
        bne @p
@pe:    stx pl
        jsr skip                ; /A
        beq make
        cmp #'/'
        bne @bad
        lda BUF+1,y
        cmp #'A'
        bne @bad
        inc md                  ; (2: added)
        iny
        iny
        jsr skip
        beq make
@bad:   jmp bad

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
        jmp msgr
:       lda #0
        jsr eput
@ok:    lda #FAS_PUT
        ldx #<NEW
        ldy #>NEW
        xcall "f_assign"
        rts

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
        jmp msgr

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

; msgr: the text at t_msg + X, then a RETURN; msg: without it
msgr:   jsr msg
        lda #KEY_RETURN
        jmp CHROUT
msg:    lda t_msg,x
        beq :+
        jsr CHROUT
        inx
        bne msg
:       rts

        .segment "RODATA"
t_msg:
t_none: .byte "?NO ASSIGNS HERE (XDOS64 AND AN REU)", 0
t_bad:  .byte "?BAD ARGUMENT (M: 10//PATH/ [/A])", 0
t_drv:  .byte "?BAD DRIVE (8-30, OR *)", 0
t_not:  .byte "?NOT ASSIGNED", 0
t_full: .byte "?NO ROOM FOR MORE ASSIGNS", 0
t_prog: .byte "(THE PROGRAM'S DRIVE)", 0
t_sys:  .byte "(THE SYSTEM'S DRIVE)", 0
        .assert * - t_msg <= 256, error, "msg: the texts in 256 bytes"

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
