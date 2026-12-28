; ===================================================================
; (0.26) groups and REDEFINES. A group is an item of kind 4 before its own:
; +1 its width as text (one element's), +2 where its items end, +5 OCCURS,
; +10 1, +12 its number. It has no storage: read, its items are put together
; as in a record (grgath); written, the text is spread over them (grscat).
; Its OCCURS is given to each of its items, so A(I) needs no more.
; Shared storage (a REDEFINES and what it redefines) is text: an item's
; flags (+3) then have $80, +12 its width, +10 the step to the next element.
; +11: 1 it redefines, 2 its storage is text; +13 +14 where, +15 how long.
; ===================================================================
; the groups at level GLV or deeper end here
grclall: LDA #0
grclose: STA GLV
grc1:   LDX LVN
        BNE zb69217
        JMP grc9
zb69217:
        LDA LVL-1,X
        CMP GLV
        BCS zb92692
        JMP grc9
zb92692:
        DEC LVN
        LDA LVI-1,X
        STA GID
        JSR itemptr
        LDY #2
        LDA NITEMS
        STA (IP),Y
        STA RIE
        LDX GID                 ; its width: its items', none twice
        INX
        STX RI
        LDA #0
        STA GWD
        STA GWH
grc2:   LDA RI
        CMP RIE
        BCS grc4
        JSR ritem
        BCS grc2
        LDY #0
        LDA (IP),Y
        CMP #4
        BEQ grc3a
        JSR occ1                ; (of its own: a group's is not its width)
        STA RCNT
grc3:   JSR fldw
        CLC
        ADC GWD
        STA GWD
        BCC grc3b
        INC GWH
grc3b:  DEC RCNT
        BNE grc3
grc3a:  INC RI
        JMP grc2
grc4:   LDA GID
        JSR itemptr
        LDA GWH
        BEQ grc5
        LDA #0                  ; (too long to be a text)
        STA GWD
grc5:   LDY #1
        LDA GWD
        STA (IP),Y
        LDY #11
        LDA (IP),Y
        AND #1
        BNE zb46979
        JMP grc1
zb46979:
        LDA #$FF                ; a REDEFINES done: its items' places
        STA RDX
        JSR rdlay
        JMP grc1
grc9:   RTS
; the elements of the elementary item IP -> A (1 or more; inside a group with
; OCCURS: 1)
occ1:   LDX LVN                 ; (the one that ends here too)
        INX
        JSR gro1
        BNE occ1a
        LDY #5
        LDA (IP),Y
        BNE occ9
occ1a:  LDA #1
occ9:   RTS
; the OCCURS of the groups open -> A
grocc:  LDX LVN
gro1:   DEX
        BMI gro3
        LDA LVO,X
        BEQ gro1
        RTS
gro3:   LDA #0
        RTS
; the item RI: C set when it is a REDEFINES, RI past it
ritem:  LDA RI
        JSR itemptr
        LDY #11
        LDA (IP),Y
        LSR
        BCC rit9
        LDY #0
        LDA (IP),Y
        CMP #4
        BNE rit1
        LDY #2
        LDA (IP),Y
        STA RI
        SEC
        RTS
rit1:   INC RI
        SEC
rit9:   RTS

; REDEFINES name: ERD = 1, RBAS where its text is, RDND where it ends
rdprep: JSR next
        LDA TOK
        CMP #T_ID
        BEQ zb9417
        JMP rdpbad
zb9417:
        JSR finditem
        BCS zb95012
        JMP rdpbad
zb95012:
        STA GID
        LDY #11
        LDA (IP),Y
        AND #2
        BEQ zb55933
        JMP rdp5
zb55933:
        LDY #0
        LDA (IP),Y
        CMP #2
        BNE zb74244
        JMP rdp6
zb74244:
        LDA GID                 ; a number or a group: put together, a place for
        STA RI                  ;  it, spread there again
        LDA NITEMS
        STA RIE
        LDY #0
        LDA (IP),Y
        CMP #4
        BEQ rdp1
        LDX RI
        INX
        STX RIE
rdp1:   JSR rihk
        JSR rcrun0
        JSR rlhk
        LDA RLEN
        BNE zb26363
        JMP rdpbad
zb26363:
        CMP #255
        BNE zb26828
        JMP rdpbad
zb26828:
        STA RDL
        SEC
        LDA DTOP
        SBC RDL
        STA DTOP
        STA RBAS
        LDA DTOP+1
        SBC #0
        STA DTOP+1
        STA RBAS+1
        JSR chkmem
        LDA GID
        STA RI
        JSR layout
        LDA GID
        JSR itemptr
        LDY #13
        LDA RBAS
        STA (IP),Y
        INY
        LDA RBAS+1
        STA (IP),Y
        INY
        LDA RDL
        STA (IP),Y
        LDA GID
        STA RI
        LDA #1
        STA RWM
        LDA #0
        STA RP
        LDA RDL
        STA RLEN
        JSR rbrel
        JSR rcrun0
        LDA GID
        JSR itemptr
rdp5:   LDY #13
        LDA (IP),Y
        STA RBAS
        INY
        LDA (IP),Y
        STA RBAS+1
        INY
        CLC
        LDA (IP),Y
        ADC RBAS
        STA RDND
        LDA RBAS+1
        ADC #0
        STA RDND+1
        JMP rdp8
rdpbad: JSR cerr
        .byte "REDEFINES",0
rdp6:   LDY #6                  ; a text: where it is
        LDA (IP),Y
        STA RBAS
        STA RDND
        INY
        LDA (IP),Y
        STA RBAS+1
        STA RDND+1
        LDY #5
        LDA (IP),Y
        TAX
        BNE rdp7
        INX
rdp7:   LDY #1
        CLC
        LDA (IP),Y
        ADC RDND
        STA RDND
        BCC rdp7a
        INC RDND+1
rdp7a:  DEX
        BNE rdp7
rdp8:   LDA #1
        STA ERD
        RTS
; the REDEFINES item GID (all its items): laid over RBAS, not past RDND
rdlay:  LDA GID
        STA RI
        JSR layout
        LDA RDND
        CMP LP0
        LDA RDND+1
        SBC LP0+1
        BCS zb91378
        JMP rdpbad
zb91378:
        LDA GID                 ; (it can be redefined itself)
        JSR itemptr
        LDY #13
        LDA RBAS
        STA (IP),Y
        INY
        LDA RBAS+1
        STA (IP),Y
        INY
        SEC
        LDA LP0
        SBC RBAS
        STA (IP),Y
        LDY #11
        LDA (IP),Y
        ORA #3
        STA (IP),Y
        RTS
; the items from RI to RIE: their text from RBAS on, LP0 its end
layout: LDA RBAS
        STA LP0
        LDA RBAS+1
        STA LP0+1
        LDA #0
        STA GE
lay1:   LDA GE
        BEQ lay2
        CMP RI
        BNE lay2
        LDX GN                  ; a group with OCCURS: its other elements
        LDA GB
        STA LP0
        LDA GB+1
        STA LP0+1
lay1a:  LDA GWD
        JSR layadd
        DEX
        BNE lay1a
        STX GE
lay2:   LDA RI
        CMP RIE
        BCC lay3
        RTS
lay3:   JSR itemptr
        LDY #11
        LDA (IP),Y
        LSR
        BCC lay4
        LDA RI                  ; (a REDEFINES inside: no)
        CMP GID
        BNE rdpbad2
lay4:   LDA (IP),Y
        ORA #2
        STA (IP),Y
        LDY #0
        LDA (IP),Y
        CMP #4
        BNE lay6
        LDY #1
        LDA (IP),Y
        BEQ rdpbad2
        LDX GE
        BNE lay5
        STA GWD
        LDY #5
        LDA (IP),Y
        BEQ lay5
        STA GN
        LDY #2
        LDA (IP),Y
        STA GE
        LDA LP0
        STA GB
        LDA LP0+1
        STA GB+1
lay5:   INC RI
        JMP lay1
rdpbad2: JMP rdpbad
lay6:   JSR fldw
        STA RW
        LDY #12
        STA (IP),Y
        LDY #6
        LDA LP0
        STA (IP),Y
        INY
        LDA LP0+1
        STA (IP),Y
        LDY #0
        LDA (IP),Y
        CMP #1
        BNE lay7
        LDY #3
        LDA (IP),Y
        AND #$3F
        ORA #$80
        STA (IP),Y
lay7:   LDX #1
        LDA GE
        BNE lay8
        LDY #5
        LDA (IP),Y
        BEQ lay8a
        TAX
lay8a:  LDA RW
        BNE lay9
lay8:   LDA GWD
lay9:   LDY #10
        STA (IP),Y
lay9a:  LDA RW
        JSR layadd
        DEX
        BNE lay9a
        BEQ lay5
layadd: CLC
        ADC LP0
        STA LP0
        BCC lya9
        INC LP0+1
lya9:   RTS

; the new item IP is a group (mkitem)
mkgrp:  LDY #10
        LDA #1
        STA (IP),Y
        LDY #12
        LDA NITEMS
        STA (IP),Y
        LDY #5
        LDA EOCC
        STA (IP),Y
        LDY #11
        LDA ERD
        STA (IP),Y
        BEQ mkg1
        STA RDX
mkg1:   LDX LVN
        CPX #8
        BCC mkg2
        JMP toomany
mkg2:   LDA ELVL
        STA LVL,X
        LDA NITEMS
        STA LVI,X
        LDA EOCC
        STA LVO,X
        INC LVN
        JMP minam
; an item that redefines, or inside one that does: no storage of its own
mkred:  LDA ERD
        BEQ mkr9
        LDY #11
        STA (IP),Y
        LDA NITEMS
        STA GID
        JSR minam
        LDA NITEMS
        STA RIE
        JMP rdlay
mkr9:   JMP minam

; a group's text -> SP1/SL1, in RELBUF and GRBUF by turns (two can be
; compared)
grgath: LDA GBF
        EOR #1
        STA GBF
        BEQ grg1
        JSR rihk
        LDA #<GRBUF
        STA rlcs+1
        LDA #>GRBUF
        STA rlcs+2
        BNE grg2
grg1:   JSR rihk
grg2:   LDA rlcs+1
        PHA
        LDA rlcs+2
        PHA
        JSR grprun
        JSR rlhk
        PLA
        STA SP1+1
        PLA
        STA SP1
        LDA RLEN
        STA SL1
        LDA #32
        STA PAD1
        RTS
; CHROUT collected in RELBUF from now on, recio to write
rihk:   JSR rbrel
        STA rlcs+2
        LDA RBL
        STA rlcs+1
        LDA #0
        STA RLEN
        STA RWM
        JMP rlhk
rbrel:  LDA #32
        STA RPAD
        LDA #<RELBUF
        STA RBL
        LDA #>RELBUF
        STA RBH
        RTS
; SP1/SL1 (then PAD1) over the group's items
grscat: LDA SP1
        STA RBL
        LDA SP1+1
        STA RBH
        LDA SL1
        STA RLEN
        LDA PAD1
        STA RPAD
        LDA #1
        STA RWM
        LDA #0
        STA RP
; recio over the group IP (its element DPTR + 1)
grprun: LDY #12
        LDA (IP),Y
        TAX
        INX
        STX RI
        LDY #2
        LDA (IP),Y
        STA RIE
        LDY #5
        LDA (IP),Y
        BEQ grr1
        LDX DPTR
        INX
        TXA
grr1:   JMP rcrun

; a number kept as text at DPTR -> RA
ldnt:   LDA SP1
        PHA
        LDA SP1+1
        PHA
        LDA SL1
        PHA
        LDA DPTR
        STA SP1
        LDA DPTR+1
        STA SP1+1
        LDY #12
        LDA (IP),Y
        STA SL1
        JSR parsest
        PLA
        STA SL1
        PLA
        STA SP1+1
        PLA
        STA SP1
        RTS
; the text SP1/SL1 as the item IP's value: with no point, its PICTURE's V
; says where it is
parsest: JSR parsestr
        LDA PAFT
        BNE pst9
        LDY #2
        LDA RA+4                ; (a big one stays one)
        AND #$80
        ORA (IP),Y
        STA RA+4
pst9:   RTS
; RA (at the item's scale) -> the text at DPTR
stnt:   JSR fmtitem
        LDY #12
        SEC
        LDA (IP),Y
        SBC NUMLEN
        TAX
        LDY #0
snt1:   TXA
        BEQ snt2
        LDA #32
        STA (DPTR),Y
        INY
        DEX
        JMP snt1
snt2:   LDA NUMBUF,X
        STA (DPTR),Y
        INY
        INX
        CPX NUMLEN
        BNE snt2
        RTS
