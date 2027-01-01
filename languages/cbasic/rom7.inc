; ---- what BASIC 7's ROM does itself (CBASIC128 only; docs/CBASIC.md, step C)
; SPRITE A,B+1: our code works out the values, each goes to a slot, a variable
; of BASIC's (A to P); the program has JSR rt_rom, a byte (how many slots; +$80:
; they come back), its line's number, the line SPRITE A,B in tokens, 0. gates.inc, rt7.inc run it.
T_USING = $FB
T_ERR   = $D3
NSLOT   = 16
lbp     = nerr+1                ; the line being made: its end,
lbb     = lbp+1                 ;  where it starts (a function's: behind the
slotn   = lbb+1                 ;  one it is in); slots in use
vmf     = slotn+1               ; 1: ::, to the line's end
vn0     = vmf+1                 ; ::, the slots' variables
vn1     = vn0+NSLOT
vmn     = vn1+NSLOT
vdf     = vmn+1                 ; in a DEF: 1, its variable is known: 2,
vdn     = vdf+1                 ;  that one
draws   = vdn+2                 ; $24: it draws
lbuf    = draws+1
LBN     = <(TOKB+$300-lbuf)
; the statements: a token, or the second byte of $FE's; how they are read
MA      = 0                     ; values, commas between
MD      = 1                     ; the disk's: values only behind # and in ()
MV      = 2                     ; as ::, variables that may be written
romt:   .byte $DA, $DB, $DD, $E7, $E0, 3, 4, 5, 6, 7, 8, 10, 18, 26, 28, 31, 33, 35
                                ; SOUND VOL PUDEF COLOR CHAR FILTER PLAY TEMPO
                                ; MOVSPR SPRITE SPRCOLOR ENVELOPE RECORD WINDOW
                                ; WIDTH STASH FETCH SWAP
ROMG    = * - romt
        .byte $DE, $DF, $E1, $E2, $E3, $E5, $E6, $E9
ROMA    = * - romt              ; GRAPHIC PAINT BOX CIRCLE GSHAPE DRAW LOCATE SCALE
        .byte $EE, $F1, $F2, $F3, $F4, $F5, $F6, 12, 13, 14, 15, 16, 17, 19, 21
ROMD    = * - romt              ; DIRECTORY HEADER SCRATCH COLLECT COPY RENAME
                                ; BACKUP CATALOG DOPEN APPEND DCLOSE BSAVE BLOAD
                                ; CONCAT DCLEAR
        .byte 9, 22, $E4        ; RREG SPRSAV SSHAPE
NROM    = * - romt
rominit: ldx #0
        stx lbp
        stx lbb
        stx slotn
        rts
romst:  ldx #NROM-1
@s:     cmp romt,x
        beq @f
        dex
        bpl @s
        jmp c_cant
@f:     pha
        txa
        pha
        jsr rominit
        tsx
        lda $0102,x
        bmi @1
        lda #T_X2
        jsr lbput
@1:     pla
        tax
        pla
        jsr lbput
        txa                     ; (X: lbput keeps it)
        pha
        jsr CHRGET
        tay
        pla
        cmp #ROMG               ; does it draw? Not GRAPHIC 0, 5, CLR
        bcc @nd
        bne @1b
        cpy #'0'
        beq @nd
        cpy #'5'
        beq @nd
        cpy #T_CLR
        beq @nd
@1b:    cmp #ROMA
        bcc @d
        cmp #NROM-1
        bne @nd
@d:     ldy making
        bne *+5
        jmp c_draw              ; (the editor is where the bitmap would be)
        ldy #$24
        sty draws
@nd:    cmp #ROMD
        bcc *+7
        lda #0
        jmp vmode
        cmp #ROMA
        bcc *+5
        jmp dmode
        jsr amode
emit0:  lda #0
; the line made so far into the program, A the flag
emitln: pha
        JSRTO rt_rom
        pla
        ora slotn
        jsr emit
        lda CURLIN
        jsr emit
        lda CURLIN+1
        jsr emit
        ldx lbb
@l:     cpx lbp
        beq @e
        txa
        pha
        lda lbuf,x
        jsr emit
        pla
        tax
        inx
        bne @l
@e:     lda lbb
        sta lbp
        lda #0                  ; its end, the end of BASIC's program
        jsr emit
        lda #0
        jsr emit
        lda #0
        jmp emit
c_draw: jsr rt_ptxt
        .byte 13, "?DRAWING NEEDS MAKE", 0
        jmp inline
lbput:  sty VX                  ; A to the line (A, X, Y kept)
        ldy lbp
        cpy #LBN
        bcs @m
        sta lbuf,y
        inc lbp
        ldy VX
        rts
@m:     jmp toomany
lbnext: jsr lbput
        jmp CHRGET
; values and what is between them
amode:  jsr CHRGOT
        beq @x
        cmp #')'
        beq @x
        cmp #T_CLR              ; GRAPHIC CLR: the text; its memory stays ours
        bne @0
        lda #'0'
        jsr lbnext
        jmp amode
@0:     ldx #NSEPA-1
@s:     cmp sepa,x
        beq @raw
        dex
        bpl @s
        cmp #T_X2               ; OFF
        bne @1
        jsr lbnext
@raw:   jsr lbnext
        jmp amode
@1:     ldx #0
        cmp #T_MINUS            ; (MOVSPR 1,-5,+5: the sign is to be seen)
        bne @2
        jsr lbput
        inx
@2:     txa
        jsr arg
        jmp amode
@x:     rts
sepa:   .byte ",;#", T_PLUS, T_TO, T_USING
NSEPA   = * - sepa
; the disk's
dmode:  jsr CHRGOT
        bne *+5
        jmp emit0
        cmp #'"'
        bne @1
        jsr cpq
        jmp dmode
@1:     cmp #'('
        beq @v
        cmp #'#'
        bne @raw
@v:     cmp #'#'                ; (#3, #A: the ROM wants #(A))
        bne @p
        jsr lbnext
        cmp #'('
        beq @p
        lda #'('
        jsr lbput
        jsr arg0
        jmp dmode
@p:     jsr lbnext
        jsr arg0
        lda #')'
        jsr expect
        jmp dmode
@raw:   jsr lbnext
        jmp dmode
arg0:   lda #0
        jsr arg
rpar:   lda #')'
        jmp lbput
cpq:    jsr lbput               ; "a text" as it is
@l:     jsr rawnx
        beq @x
        jsr lbput
        cmp #'"'
        bne @l
        jmp CHRGET
@x:     lda #'"'
        jmp lbput
rawnx:  inc TXTPTR
        bne *+4
        inc TXTPTR+1
        ldy #0
        lda (TXTPTR),y
        rts
; a value to the next slot, its name to the line; A 1: the sign turned
arg:    pha
        lda slotn
        cmp #NSLOT
        bcs @m
        pha
        inc slotn
        lda #0
        jsr expr
        lda TYP
        bne @s
        jsr force
        pla
        tax
        pla
        beq @1
        txa
        pha
        JSRTO rt_neg
        pla
        tax
@1:     txa
        pha
        jsr elda
        JSRTO rt_slot
        pla
        jmp lbname
@s:     pla
        tax
        pla
        txa
        pha
        jsr elda
        JSRTO rt_slots
        pla
        jsr lbname
        jmp lbstr
@m:     jmp toomany
lbname: clc
        adc #'A'
        jmp lbput
lbstr:  lda #'$'
        jmp lbput
elda:   pha                     ; LDA #A
        lda #$A9
        jsr emit
        pla
        jmp emit

; ---- its functions: A=JOY(B) ------------------------------------------
romf:   .byte $CC, $CD, $CF, $D0, T_ERR, 2, 3, 4, 5, 6, 7, 9
NROMF   = * - romf              ; RGR RCLR JOY RDOT ERR$ POT BUMP PEN RSPPOS
                                ; RSPRITE RSPCOLOR RWINDOW
romfun: ldx #NROMF-1            ; the token A, or $CE's second byte
@s:     cmp romf,x
        beq @f
        dex
        bpl @s
        jmp c_cant
@f:     ldx #0
        cmp #T_ERR
        bne *+3
        inx
        jsr fbegin
        cmp #$80
        bcs @1
        pha
        lda #T_X1
        jsr lbput
        pla
@1:     jsr lbput
        jsr CHRGET
        lda #'('
        jsr lbput
        jsr expect
        jsr amode
        jsr rpar
        jsr expect
        jmp fend
; DS, DS$ (X 1)
romds:  jsr fbegin
        lda #'D'
        jsr lbput
        lda #'S'
        jsr lbput
        txa
        beq fend
        jsr lbstr
; the line of a function: A its slot, X 1 a string's. (A, X kept)
fend:   tsx                     ; the slot: under the string's mark
        lda $0102,x
        jsr elda
        tsx
        lda $0101,x
        beq @nn
        JSRTO rt_slns
        jmp @nl
@nn:    JSRTO slad
@nl:    lda #$80
        jsr emitln
        pla
        tay                     ; X 1: a string,
        pla
        sta slotn               ;  its slot,
        pla
        sta lbb
        tya
        pha
        lda slotn
        jsr elda
        pla
        beq @n
        JSRTO rt_slsl
        jmp instr
@n:     JSRTO rt_slotl
        jmp inacc
fbegin: sta tokn
        pla                     ; (our caller's)
        sta RL
        pla
        sta RH
        lda lbb
        pha
        lda lbp
        sta lbb
        lda slotn
        pha
        cmp #NSLOT
        bcs @m
        inc slotn
        jsr lbname
        txa
        pha
        beq @1
        jsr lbstr
@1:     lda #T_EQ
        jsr lbput
        lda RH
        pha
        lda RL
        pha
        lda tokn
        rts
@m:     jmp toomany

; ---- :: and what writes variables ---------------------------------------
; Each variable of ours named in it goes to a slot and comes back; arrays and
; functions are BASIC's own
vline:  jsr rominit             ; ::, at its second colon
        jsr CHRGET
        lda #1
vmode:  sta vmf
        ldx #0
        stx vdf
@l:     jsr CHRGOT
        cmp #0
        bne @1
@e:     jmp @end
@1:     cmp #':'
        bne @2
        ldy vmf
        beq @e
        ldx #0
        stx vdf
@raw:   ldx #0                  ; (the E of 1E6 is no variable)
        cmp #'.'
        beq @ra
        cmp #'0'
        bcc @rb
        cmp #'9'+1
        bcs @rb
@ra:    inx
@rb:    stx vmn
        jsr lbnext
        cmp #'E'
        bne @l
        lda vmn
        beq @l
        lda #'E'
        jsr lbnext
        jmp @l
@2:     cmp #'"'
        bne @3
        jsr cpq
        jmp @l
@3:     cmp #T_REM
        beq @e
        ldx #NNOT-1
@c:     cmp romnot,x
        beq @cant
        dex
        bpl @c
        cmp #T_DEF
        bne *+5
        inc vdf
        cmp #T_THEN
        beq @t
        cmp #T_ELSE
        bne @4
@t:     jsr lbnext
        bcs @l
@cant:  jmp c_cant              ; (THEN 100)
@4:     cmp #T_X1
        beq @2b
        cmp #T_X2
        bne @5
@2b:    jsr lbput
        jsr rawnx
        jmp @raw
@5:     cmp #T_FN
        bne @6
        jsr lbnext
        jsr getname
        jsr rawnam
        jmp @l
@6:     jsr letter
        bcc @raw
        jsr getname
        cmp #'('
        bne @v
        ldx na                  ; an array: not one of ours
@a:     dex
        bmi @rn
        lda atab0,x
        cmp NAM
        bne @a
        lda atab1,x
        cmp NAM+1
        bne @a
        beq @cant
@rn:    jsr rawnam
        jmp @l
@v:     jsr special
        bcs @rn
        ldx vdf                 ; in a DEF: its own variable only (A to P are
        beq @vn                 ;  others in the next line)
        dex
        bne @v2
        inc vdf
        lda NAM
        sta vdn
        lda NAM+1
        sta vdn+1
@v2:    lda NAM
        cmp vdn
        bne @cant
        lda NAM+1
        cmp vdn+1
        bne @cant
        lda #'Z'                ; BASIC's own (a slot may be A$ by then)
        jsr lbput
        jmp @l
@vn:
        ldx slotn               ; in a slot already?
@f:     dex
        bmi @new
        lda vn0,x
        cmp NAM
        bne @f
        lda vn1,x
        cmp NAM+1
        bne @f
        txa
        jmp @put
@new:   ldx slotn
        cpx #NSLOT
        bcs @m
        lda NAM
        sta vn0,x
        lda NAM+1
        sta vn1,x
        inc slotn
        txa
        pha
        jsr findvar
        jsr nty
        cmp #1
        beq @ns
        lda #0
        sta TYP
        lda #1
        sta OPK
        jsr force
        pla
        pha
        jsr elda
        jsr nty                 ; (N%: an integer there too)
        cmp #2
        beq @ni
        JSRTO rt_slot
        pla
        jmp @put
@ni:    JSRTO rt_sloti
        pla
        jmp @put
@ns:    jsr eopa
        JSRTO rt_sl
        pla
        pha
        jsr elda
        JSRTO rt_slots
        pla
@put:   jsr lbname
        jsr lbtyp
        jmp @l
@m:     jmp toomany
@end:   lda #$80
        jsr emitln
@o:     ldx slotn               ; what the line did to them
        beq @x
        dex
        stx slotn
        lda vn0,x
        sta NAM
        lda vn1,x
        sta NAM+1
        txa
        jsr elda
        jsr findvar
        jsr vtyp
        sta LVT
        lda OPA
        sta LVA
        lda OPA+1
        sta LVA+1
        lda #3
        sta LVX
        lda LVT
        cmp #1
        beq @os
        jsr nty
        cmp #2
        beq @oi
        JSRTO rt_slotl
        jmp @os1
@oi:    JSRTO rt_slil
        jmp @os1
@os:    JSRTO rt_slsl
@os1:   jsr lset
        jmp @o
@x:     lda #0
        sta OPK
        rts
; the name NAM, with its % or $
rawnam: lda NAM
        and #$7F
        jsr lbput
        lda NAM+1
        and #$7F
        beq lbtyp
        jsr lbput
lbtyp:  jsr nty
        cmp #0                  ; (its Z may be BIT's)
        beq @x
        cmp #1
        beq @s
        lda #'%'
        jmp lbput
@s:     jmp lbstr
@x:     rts
; what needs BASIC's program, or ends it (TRAP, RESUME, LOAD, SAVE, RUN ...)
romnot: .byte T_DATA, T_READ, T_RESTORE, T_GOTO, T_GO, T_GOSUB, T_RETURN, T_RUN
        .byte T_LOAD, T_LOAD+1, T_CLR-2, T_CLR-1, T_CLR, T_GET+1, $D6, $D7, $DE, $F0
NNOT    = * - romnot
