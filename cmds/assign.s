; ===========================================================================
; assign - the assigns from the shell (docs/COMMANDS.md, File specs and
; assigns; docs/FILEAPI.md, Names and assigns), as AmigaDOS's ASSIGN:
;
;   ASSIGN              the assigns: the name, the drive (right-aligned),
;                       the path; PROG: and SYS: the given ones
;   ASSIGN M: 10//MUSIC/  M: set: drive 10, the folder MUSIC ("10://MUSIC/"
;                       too; "*" the system's drive, KEEP's shell drive)
;   ASSIGN M:           M: cleared
;
; The table is xdos64's (0.29, API 15: f_assign, in the REU), so they
; last through programs, xdos64 put again and a reset; without xdos64 or
; an REU there are none: said so. A transient command, not CLI's own:
; CLI has no room (docs/CLI.md).
; ===========================================================================

        .include "sys.inc"
        .include "keep.inc"
        .include "proginfo.inc"
ULT_XDOS = 1
        .include "ultapi.inc"

.define ASSIGN_VERSION "0.02"

KEY_RETURN = $0D
TAB     = $2000                 ; the table, a page (f_assign: FAS_GET)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"
        prog_info "+PNCEIOATKH #T", "NAME,TARGET"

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

; list: each assign, a line: NAME:, the drive right-aligned (" 8", "10"),
; the path; PROG and SYS (the drive by KEEP) named
list:   ldx #AS_E
@l:     lda TAB+AS_DEV,x
        bne :+
        jmp @nx
:       stx lx
        ldy #0
@nm:    lda TAB,x
        cmp #' '
        beq :+
        jsr CHROUT
        inx
        iny
        cpy #4
        bcc @nm
:       lda #':'
        jsr CHROUT
        iny
:       lda #' '
        jsr CHROUT
        iny
        cpy #6
        bcc :-
        ldx lx
        lda TAB+AS_DEV,x
        cmp #AS_PROG
        bne :+
        lda #' '
        jsr CHROUT
        jsr CHROUT
        jmp @path
:       cmp #AS_SYS
        bne :+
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
@path:  lda #' '
        jsr CHROUT
        ldx lx
        lda TAB+AS_PLEN,x
        sta ln
:       dec ln
        bmi :+
        lda TAB+AS_PATH,x
        jsr CHROUT
        inx
        bne :-
:       ldx lx
        lda TAB+AS_DEV,x
        ldx #t_prog-t_msg
        cmp #AS_PROG
        beq :+
        ldx #t_sys-t_msg
        cmp #AS_SYS
        bne :++
:       jsr msg
:       lda #KEY_RETURN
        jsr CHROUT
        ldx lx
@nx:    txa
        clc
        adc #AS_E
        tax
        beq :+
        jmp @l
:       rts

; name: NAME or NAME: (1-4 letters, not U, the Ultimate's), then a target
; or none (cleared)
name:   ldx #0
@n:     lda BUF,y
        cmp #'A'
        bcc @e
        cmp #'Z'+1
        bcs @e
        cpx #4
        bcs bad
        sta ent,x
        inx
        iny
        bne @n
@e:     txa
        beq bad
        dex                     ; "U" alone: the Ultimate's (later)
        bne :+
        lda ent
        cmp #'U'
        beq bad
:       inx
        lda BUF,y
        cmp #':'
        bne :+
        iny
:       lda #' '                ; the name padded
:       cpx #4
        bcs :+
        sta ent,x
        inx
        bne :-
:       lda BUF,y
        beq :+
        cmp #' '
        bne bad
:       jsr skip
        bne target
        jsr find                ; ASSIGN NAME: cleared
        bcs @not
        lda #0
        ldy #AS_E-1
:       sta ent,y
        dey
        bpl :-
        jmp put
@not:   ldx #t_not-t_msg        ; ?NOT ASSIGNED
        jmp msgr
bad:    ldx #t_bad-t_msg        ; ?BAD ARGUMENT
        jmp msgr

; target: the drive (8-30, or "*" the system's), ":" after it or not,
; the path as the drive takes it (up to AS_PMAX)
target: cmp #'*'
        bne :+
        iny
        lda #AS_SYS
        bne @dv
:       jsr digit
        bcs bad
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
        bcc @bd
        cmp #31
        bcs @bd
@dv:    sta ent+AS_DEV
        lda BUF,y
        cmp #':'
        bne :+
        iny
:       ldx #0
@p:     lda BUF,y
        beq @pe
        cmp #' '
        beq @pe
        cpx #AS_PMAX
        bcs bad
        sta ent+AS_PATH,x
        inx
        iny
        bne @p
@pe:    stx ent+AS_PLEN
        jsr find
        bcc put
        txa                     ; not there: a free entry
        bne put
        ldx #t_full-t_msg       ; ?NO ROOM
        jmp msgr
@bd:    ldx #t_drv-t_msg        ; ?BAD DRIVE
        jmp msgr

; put: ent into the table at X, the table back to xdos64
put:    ldy #0
:       lda ent,y
        sta TAB,x
        inx
        iny
        cpy #AS_E
        bcc :-
        lda #FAS_PUT
        ldx #<TAB
        ldy #>TAB
        xcall "f_assign"
        rts

; find: X = the entry named as ent, carry clear; else carry set and X a
; free one (0: none)
find:   lda #0
        sta fr
        ldx #AS_E
@l:     lda TAB+AS_DEV,x
        bne :+
        lda fr
        bne @nx
        stx fr
        beq @nx
:       lda TAB,x
        cmp ent
        bne @nx
        lda TAB+1,x
        cmp ent+1
        bne @nx
        lda TAB+2,x
        cmp ent+2
        bne @nx
        lda TAB+3,x
        cmp ent+3
        bne @nx
        clc
        rts
@nx:    txa
        clc
        adc #AS_E
        tax
        bne @l
        ldx fr
        sec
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
t_bad:  .byte "?BAD ARGUMENT (ASSIGN NAME: 10//PATH/)", 0
t_drv:  .byte "?BAD DRIVE (8-30, OR *)", 0
t_not:  .byte "?NOT ASSIGNED", 0
t_full: .byte "?NO ROOM (7 ASSIGNS)", 0
t_prog: .byte "(THE PROGRAM'S DRIVE)", 0
t_sys:  .byte "(THE SYSTEM'S DRIVE)", 0
        .assert * - t_msg <= 256, error, "msg: the texts in 256 bytes"

        .segment "BSS"
ent:    .res AS_E               ; the entry set (or cleared: zeros)
lx:     .res 1
ln:     .res 1
fr:     .res 1
