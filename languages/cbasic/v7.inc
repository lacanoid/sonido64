; ---- BASIC 7's words in the compiler (CBASIC128 only; docs/languages/CBASIC.md) ------
; DO, BEGIN and ELSE jump to numbered labels: the first pass meets them in
; the same order as the second and notes where each is (LABL, LABH).
T_ELSE  = $D5
T_DEC   = $D1
T_HEX   = $D2
T_INSTR = $D4
T_SCNCLR = $E8
T_DO    = $EB
T_LOOP  = $EC
T_EXIT  = $ED
T_KEY   = $F9
T_UNTIL = $FC
T_WHILE = $FD
T_X1    = $CE                   ; two bytes: this and
X1_XOR  = 8
T_X2    = $FE                   ;  this
X2_BANK = 2
X2_SLEEP = 11
X2_BEGIN = 24
X2_BEND = 25
X2_FAST = 37
X2_SLOW = 38
NBLK    = 24                    ; DO and BEGIN in one another
NPEND   = 8                     ; labels waiting for a line's ELSE or end
BT_DO   = 0
BT_IF   = 1                     ; IF ... BEGIN
BT_EL   = 2                     ; ELSE BEGIN
        .pushseg
        .segment "LABS"
LABL:   .res 256
LABH:   .res 256
        .segment "LOWB"
KW1:    .res NKW                ; the words: first letters,
KWL:    .res NKW                ;  where they are in the ROM
KWH:    .res NKW
bk_t:   .res NBLK               ; what is open: BT_,
bk_l:   .res NBLK               ;  its label (DO: the next is behind LOOP),
bk_f:   .res NBLK               ;  forc then,
bk_i:   .res NBLK               ;  ifcnt then,
bk_n:   .res NBLK               ;  its line
bk_m:   .res NBLK
bsp:    .res 1
nlab:   .res 1
pe:     .res NPEND              ; labels for the line's ELSE, or its end
npe:    .res 1
px:     .res NPEND              ; for its end
npx:    .res 1
ifcnt:  .res 1                  ; IFs in this line
forc:   .res 1                  ; FORs so far
gkey:   .res 1                  ; GETKEY
elst:   .res 1
cch:    .res 1
        .popseg

; ---- a line tokenized -------------------------------------------------
; The ROM's order: the words of $FE, those of $CE, then the others (DOPEN
; before DO). In KW1 in that order
NX2     = 37
NX1     = 9
rom_cru:
        ldy #3
        ldx #0
        stx datafl
@l:     lda (LNK),y
        bne *+5
        jmp @end
        bpl @1
        cmp #T_PI               ; (other shifted characters: passed over)
        beq @put0
        iny
        bne @l
@put0:  jmp @put
@1:     cmp #' '
        beq @put0
        cmp #'"'
        bne *+5
        jmp @q
        bit datafl
        bvs @put0
        cmp #'?'
        bne @2
        lda #T_PRINT
        bne @put0
@2:     cmp #'0'
        bcc @kw
        cmp #'<'
        bcc @put0
@kw:    sty si                  ; a word of BASIC's here?
        stx di
        ldx #0
@w:     cmp KW1,x
        beq @t
@nx:    inx
        cpx #NKW
        bne @w
        ldx di
        ldy si
        lda (LNK),y
        bne @put0
@t:     stx tokn
        lda KWL,x
        sta WP
        lda KWH,x
        sta WP+1
        sty sj
@c:     ldy sj
        lda (LNK),y
        sta cch
        ldy #0
        jsr kwrd
        eor #$FF                ; cch - it
        sec
        adc cch
        beq @same
        cmp #$80                ; its last letter, or a short form
        beq @match
        ldx tokn
        ldy si
        lda (LNK),y
        bne @nx
@same:  jsr incwp
        inc sj
        bne @c
@match: ldx di
        ldy sj
        lda tokn
        cmp #NX2+NX1
        bcs @one
        cmp #NX2
        bcs @ce
        pha
        lda #T_X2
        bne @two
@ce:    sbc #NX2
        pha
        lda #T_X1
@two:   sta TOKB,x
        inx
        pla
        clc
        adc #2
        sta TOKB,x
        inx
        iny
        jmp @l
@one:   adc #$80-NX2-NX1-1      ; (C set)
@put:   sta TOKB,x
        inx
        iny
        cmp #':'
        bne @3
        lda #0
        sta datafl
        jmp @l
@3:     cmp #T_DATA
        bne @4
        lda #$40
        sta datafl
        jmp @l
@4:     cmp #T_REM
        beq @r
        jmp @l
@r:     lda (LNK),y
        beq @end
        sta TOKB,x
        inx
        iny
        bne @r
@q:     sta TOKB,x
        inx
        iny
        lda (LNK),y
        beq @end
        cmp #'"'
        bne @q
        jmp @put
@end:   sta TOKB,x
        lda #<(TOKB-1)
        sta TXTPTR
        lda #>(TOKB-1)
        sta TXTPTR+1
        rts
incwp:  inc WP
        bne @1
        inc WP+1
@1:     rts
; the words' first letters and places, for it
kwinit: ldx #0
        ldy #0
@g:     sty sj
        lda kwsl,y
        sta WP
        lda kwsh,y
        sta WP+1
        ldy #0
@l:     lda WP
        sta KWL,x
        lda WP+1
        sta KWH,x
        jsr kwrd
        and #$7F
        sta KW1,x
@s:     jsr kwrd
        php
        jsr incwp
        plp
        bpl @s
        inx
        txa
        ldy sj
        cmp kwse,y
        php
        ldy #0
        plp
        bne @l
        ldy sj
        iny
        cpy #3
        bne @g
        rts
kwsl:   .lobytes B7_WORDS2, B7_WORDS1, B7_RESLST
kwsh:   .hibytes B7_WORDS2, B7_WORDS1, B7_RESLST
kwse:   .byte NX2, NX2+NX1, NKW
datafl: .byte 0
si:     .byte 0
sj:     .byte 0
di:     .byte 0
tokn:   .byte 0

; ---- labels -----------------------------------------------------------
v7init: jsr rominit             ; a pass begins
        lda #0
        sta bsp
        sta nlab
        sta npe
        sta npx
        sta forc
        sta ifcnt
        ldx PASS
        bne @x
        tax
@l:     sta LABH,x
        inx
        bne @l
@x:     rts
newlab: ldx nlab                ; a new one: X
        inc nlab
        beq manyl
        rts
manyl:  jmp toomany
labhere:                        ; the label X is here
        lda PASS
        bne @x
        lda PC
        sta LABL,x
        lda PC+1
        sta LABH,x
@x:     rts
jmplab: lda LABL,x              ; JMP to it
        pha
        lda LABH,x
        tax
        pla
        jmp ejmp
; the line ends: what waited for its end is here
v7line: jsr rominit
        jsr placepe
        ldx npx
@l:     beq @d
        dex
        txa
        pha
        lda px,x
        tax
        jsr labhere
        pla
        tax
        jmp @l
@d:     stx npx
        stx ifcnt
        ldx #NBLK-1
        lda #0
@i:     sta bk_i,x
        dex
        bpl @i
        rts
placepe:
        ldx npe
@l:     beq @d
        dex
        txa
        pha
        lda pe,x
        tax
        jsr labhere
        pla
        tax
        jmp @l
@d:     stx npe
        rts
addpe:  ldy npe                 ; A: a label to wait for the ELSE,
        cpy #NPEND
        bcs manyl
        sta pe,y
        inc npe
        rts
addpx:  ldy npx                 ;  for the line's end
        cpy #NPEND
        bcs manyl
        sta px,y
        inc npx
        rts
; the first pass is over: a BEGIN without BEND, a DO without any LOOP?
v7end:  lda PASS
        bne @x
@l:     ldx bsp
        beq @x
        dex
        stx bsp
        ldy #37                 ; ?BEND NOT FOUND
        lda bk_t,x
        bne @e
        ldy bk_l,x
        lda LABH+1,y
        bne @l
        ldy #32                 ; ?LOOP NOT FOUND
@e:     lda bk_n,x
        sta CURLIN
        lda bk_m,x
        sta CURLIN+1
        lda #0
        sta bsp
        tya
        tax
        jmp c_err
@x:     rts
push:   ldx bsp                 ; the label A, Y what
        cpx #NBLK
        bcc *+5
        jmp manyl
        sta bk_l,x
        tya
        sta bk_t,x
        lda forc
        sta bk_f,x
        lda ifcnt
        sta bk_i,x
        lda CURLIN
        sta bk_n,x
        lda CURLIN+1
        sta bk_m,x
        inc bsp
        rts

; ---- IF, ELSE, BEGIN, BEND --------------------------------------------
; the word $FE A at TXTPTR? Z
x2at:   sta VX
        ldy #0
        lda (TXTPTR),y
        cmp #T_X2
        bne @x
        iny
        lda (TXTPTR),y
        cmp VX
@x:     rts
; an ELSE later in this line, a statement's first word? C; Y at its colon
scanels:
        ldy #0
        sty elst                ; (1: right behind a colon)
        sty VX                  ; (1: in quotes)
@l:     lda (TXTPTR),y
        beq @no
        cmp #' '
        beq @n
        cmp #'"'
        bne @1
        lda VX
        eor #1
        sta VX
        bcs @z                  ; (always)
@1:     ldx VX
        bne @n
        cmp #':'
        bne @2
        sty WP
        lda #1
        sta elst
        bne @n
@2:     cmp #T_ELSE
        bne @3
        lda elst
        beq @n
        ldy WP
        sec
        rts
@3:     cmp #T_REM
        beq @no
        cmp #T_X1
        beq @s
        cmp #T_X2
        bne @z
@s:     iny
@z:     lda #0
        sta elst
@n:     iny
        bne @l
@no:    clc
        rts
; a truth left as a flag: NE true
cond:   lda PC                  ; (a comparison leaves it)
        cmp lastrel
        bne @t
        lda PC+1
        cmp lastrel+1
        beq @x
@t:     JSRTO rt_tst
@x:     rts
; JMP to the next line: the entry below this line's
jmpnext:
        lda PASS
        beq @1
        sec
        lda LNP
        sbc #2
        sta WP
        lda LNP+1
        sbc #0
        sta WP+1
        ldy #1
        lda (WP),y
        tax
        dey
        lda (WP),y
@1:     jmp ejmp
; false: to this line's next ELSE, else to the next line
falsej: jsr scanels
        bcc jmpnext
        ldx npe
        beq @new
        ldx pe
        jmp jmplab
@new:   jsr newlab
        txa
        jsr addpe
        tax
        jmp jmplab

s_if:   jsr CHRGET
        jsr exprf
        jsr cond
        inc ifcnt
        lda #$D0                ; true: over the JMP
        jsr emit
        lda #3
        jsr emit
        jsr CHRGOT
        cmp #T_GOTO
        bne @1
        jsr falsej
        jsr CHRGOT
        jmp dispatch
@1:     cmp #T_THEN
        beq *+5
        jmp syntax
        jsr CHRGET
        lda #X2_BEGIN
        jsr x2at
        beq ifbeg
        jsr falsej
; behind THEN, ELSE: a line's number, a statement
thenp:  jsr CHRGOT
        bcs @s
        jsr togo                ; (what is behind it is never reached,
        jsr scanels             ;  but for an ELSE)
        bcs @e
        jmp s_rest
@e:     jmp adv
@s:     jmp ifstm
ifbeg:  jsr newlab
        ldy #BT_IF
blkin:  txa                     ; JMP behind the block; it begins
        pha
        tya
        pha
        jsr jmplab
        pla
        tay
        cpy #BT_EL
        bne @1
        jsr placepe
        ldy #BT_EL
@1:     pla
        jsr push
        jsr CHRGET
        jsr CHRGET
        jmp ifstm
; reached from above: the rest of the line is not for us
s_else: inc ifcnt
        jsr CHRGET
        lda #X2_BEGIN
        jsr x2at
        bne @1
        jsr newlab
        ldy #BT_EL
        bne blkin
@1:     jsr jmpnext
        jsr placepe
        jmp thenp
; the block's false way: to the ELSE behind BEND, else to the next line
s_bend: jsr CHRGET
        ldx bsp
@l:     dex
        bmi @x
        lda bk_t,x
        beq @l                  ; (a DO left open in it)
        stx bsp
        inc ifcnt
        cmp #BT_EL
        beq @end
        txa
        pha
        jsr scanels
        pla
        tax
        bcc @end
        lda bk_l,x
        jmp addpe
@end:   lda bk_l,x
        jmp addpx
@x:     rts

; ---- DO, LOOP, EXIT ---------------------------------------------------
; The FORs open at DO: kept in a variable of its own, EXIT drops the others
dovar:  sta NAM+1               ; OPA: that of the label A
        lda #1
        sta NAM
        jmp findvar
s_do:   jsr CHRGET
        jsr newlab
        txa
        pha
        jsr newlab
        pla
        pha
        ldy #BT_DO
        jsr push
        pla
        pha
        jsr dovar
        lda #$A5                ; LDA FSP, STA it
        jsr emit
        lda #FSP
        jsr emit
        lda #$8D
        jsr eopad
        pla
        tax
        jsr labhere
        jsr CHRGOT
        cmp #T_WHILE
        beq @w
        cmp #T_UNTIL
        bne @x
@w:     ldx #0
        jsr docond
        ldx bsp
        lda bk_l-1,x
        tax
        inx
        jmp jmplab
@x:     rts
eopad:  jsr emit                ; the opcode A, OPA
        lda OPA
        jsr emit
        lda OPA+1
        jmp emit
; WHILE, UNTIL (A): over the JMP that follows, when it goes on (X 0), when it
; does not ($20)
docond: stx VX
        lsr a                   ; (C: WHILE)
        lda #$D0                ; BNE, BEQ
        bcs @1
        lda #$F0
@1:
        eor VX
        pha
        jsr CHRGET
        jsr exprf
        jsr cond
        pla
        jsr emit
        lda #3
        jmp emit
finddo: ldx bsp                 ; the DO we are in: X
@l:     dex
        bmi @no
        lda bk_t,x
        bne @l
        rts
@no:    ldx #33                 ; ?LOOP WITHOUT DO
        jmp c_err
s_exit: jsr CHRGET
        jsr finddo
        lda bk_l,x
        tax
        inx
        jmp jmplab
s_loop: JSRTO rt_brk
        jsr finddo
        txa
        pha
        jsr CHRGET
        cmp #T_WHILE
        beq @w
        cmp #T_UNTIL
        bne @j
@w:     ldx #$20
        jsr docond
@j:     pla
        pha
        tax
        lda bk_l,x
        tax
        jsr jmplab
        pla
        pha
        tax
        lda bk_l,x
        pha
        tax
        inx
        jsr labhere
        pla
        tay
        pla
        tax
        pha
        lda bk_f,x
        cmp forc
        beq @nf
        tya                     ; the FORs in it are over
        jsr dovar
        lda #$AD
        jsr eopad
        lda #$85
        jsr emit
        lda #FSP
        jsr emit
@nf:    pla
        tax                     ; IF ... THEN LOOP: the DO stays open
        inx
        cpx bsp
        bne @x
        dex
        lda bk_i,x
        cmp ifcnt
        bne @x
        stx bsp
@x:     rts

; ---- the small ones ---------------------------------------------------
s_x2:   jsr CHRGET
        cmp #X2_BEND
        bne *+5
        jmp s_bend
        cmp #X2_SLEEP
        beq @sl
        cmp #X2_BANK
        beq @bk
        cmp #X2_FAST
        beq @f
        cmp #X2_SLOW
        beq *+5
        jmp romst
        JSRTO rt_slow
        jmp CHRGET
@f:     JSRTO rt_fast
        jmp CHRGET
@sl:    jsr CHRGET
        jsr exprf
        JSRTO rt_adr
        JSRTO rt_sleep
        rts
@bk:    jsr getc                ; BANK 0, 15: what we have
        beq @x
        cmp #15
        bne cant7
@x:     rts
cant7:  jmp c_cant
; the next is a constant: A (Z)
getc:   jsr CHRGET
        bcs @no
        jsr number
        lda UVF
        beq @no
        lda UV+1
        bne @no
        lda UV
        rts
@no:    jmp c_cant
s_scnclr:
        jsr CHRGET
        beq @1
        bcs @no
        jsr number
        lda UV                  ; 0, 5: the text
        beq @1
        cmp #5
        bne @no
@1:     JSRTO rt_scn
        rts
@no:    jmp c_cant
; RESTORE, RESTORE 100
s_rest1:
        jsr CHRGET
        bcc @n
        JSRTO rt_rset
        rts
@n:     jsr linenum
        lda PASS
        beq @1
        jsr findln
@1:     lda LINNUM
        ldx LINNUM+1
        jsr eay
        JSRTO rt_rsln
        rts
; SYS A,a,x,y,p: each waits
sysarg: JSRTO rt_ixad
        lda #0
@l:     pha
        jsr CHRGET
        jsr exprf
        JSRTO rt_ixb
        pla
        clc
        adc #1
        cmp #4
        beq @e
        pha
        jsr CHRGOT
        tax
        pla
        cpx #','
        beq @l
@e:     jsr eldx
        JSRTO rt_sysr
        rts

; the functions
func7:  cmp #T_HEX
        beq @hex
        cmp #T_DEC
        beq @dec
        cmp #T_INSTR
        beq @ins
        cmp #T_X1
        bne @rom
        jsr CHRGET
        cmp #X1_XOR
        beq @xor
@rom:   jmp romfun
@hex:   jsr CHRGET
        cmp #'('
        beq *+5
        jmp syntax
        jsr paren
        JSRTO rt_hex
        jmp instr
@dec:   jsr @str1
        EXPECT ')'
        JSRTO rt_dec
        jmp inacc
@str1:  jsr CHRGET
        EXPECT '('
        jmp exprs0
@ins:   jsr @str1
        JSRTO rt_spu
        EXPECT ','
        jsr exprs0
        jsr CHRGOT
        cmp #','
        beq @i3
        EXPECT ')'
        JSRTO rt_ins2
        jmp inacc
@i3:    JSRTO rt_spu
        jsr paren
        JSRTO rt_ins3
        jmp inacc
@xor:   jsr CHRGET
        EXPECT '('
        jsr exprf
        JSRTO rt_ixa
        EXPECT ','
        jsr exprf
        EXPECT ')'
        JSRTO rt_xor
        jmp inacc
