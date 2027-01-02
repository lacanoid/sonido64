; ===================================================================
; (0.26) relative files: ORGANIZATION RELATIVE, the drive's REL files (a
; record found by its number: "P" on the command channel). COBOL-74's rules:
; WRITE a new record (22 when it is there), REWRITE and DELETE one that is
; (23 when not), READ by RELATIVE KEY, or NEXT over the empty ones, START.
; An empty record begins with $FF, as the drive makes them. FILE STATUS for
; every kind of file.
; ===================================================================
; SELECT's clauses, A = the keyword (fsel's loop)
rlsel:  LDY NFILE
        LDX #1
        CMP #KW_RELATIVE        ; (ORGANIZATION IS RELATIVE, RELATIVE KEY)
        BEQ rls1
        INX
        CMP #KW_RANDOM
        BEQ rls2
        INX
        CMP #KW_DYNAMIC
        BEQ rls2
        CMP #KW_KEY
        BEQ rls3
        CMP #KW_STATUS
        BEQ rls4
        CMP #KW_INDEXED
        BNE rls9
        JMP synerr
rls1:   TXA
        STA FREL,Y
        LDX #PC_REL
        JMP pcneed
rls2:   TXA
        STA FACC,Y
rls9:   RTS
rls3:   JSR rlsnm
        STA FRKL,Y
        TXA
        STA FRKH,Y
        RTS
rls4:   JSR rlsnm
        STA FRSL,Y
        TXA
        STA FRSH,Y
        RTS
rlsnm:  JSR next                ; [IS] name: into the pool
        JSR kwcode
        CMP #KW_IS
        BNE rlsn1
        JSR next
rlsn1:  LDA TOK
        CMP #T_ID
        BEQ rlsn2
        JMP synerr
rlsn2:  JSR pooladd
        LDY NFILE
        RTS
; after the DATA DIVISION: the names as items (FRKL, FRSL the numbers)
rlres:  LDX NFILE
rlr1:   DEX
        BMI rls9
        STX FX
        LDA FRKL,X
        LDY FRKH,X
        BEQ rlr2
        JSR rlrf
        STA FRKL,X
rlr2:   LDA FRSL,X
        LDY FRSH,X
        BEQ rlr1
        JSR rlrf
        STA FRSL,X
        JMP rlr1
rlrf:   STA Z0
        STY Z0+1
        LDY #0
        LDA (Z0),Y
        STA NLEN
        TAY
rlrf1:  LDA (Z0),Y
        STA NAME-1,Y
        DEY
        BNE rlrf1
        JSR finditem
        BCS rlrf2
        JMP synerr
rlrf2:  LDX FX
        RTS

; the file FX's status item = A X (two digits)
stok:   LDA #'0'
        TAX
rlst:   STA RLSB
        STX RLSB+1
        LDX FX
        LDA FRSH,X
        BNE rlst1
        RTS
rlst1:  LDA FRSL,X
        JSR rlitem
        LDA #<RLSB
        STA SP1
        LDA #>RLSB
        STA SP1+1
        LDA #2
        STA SL1
        JMP setitem
; the drive's number A as a status: 0 00, 50 23, 62 35, else 30; A = 1 bad
stdos:  LDX #'0'
        TAY
        BNE sdo1
        JSR stok
        LDA #0
        RTS
sdo1:   LDA #'2'
        CPY #50
        BNE sdo2
        LDX #'3'
        BNE sdo3
sdo2:   LDA #'3'
        CPY #62
        BNE sdo3
        LDX #'5'
sdo3:   JSR rlst
        LDA #1
        RTS
rlitem: JSR itemptr             ; item A: IP, DPTR
        LDY #6
        LDA (IP),Y
        STA DPTR
        INY
        LDA (IP),Y
        STA DPTR+1
        RTS

; CHROUT's vector and RLHV change places
rlhk:   LDX #1
rlh1:   LDA IBSOUT,X
        LDY RLHV,X
        STA RLHV,X
        TYA
        STA IBSOUT,X
        DEX
        BPL rlh1
        RTS
rlcol:  STX RLX
        LDX RLEN
        CPX #255
        BEQ rlc1
rlcs:   STA RELBUF,X
        INC RLEN
rlc1:   LDX RLX
        CLC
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
;@PIECE REL
; OPEN: INPUT and I-O a file that is there, OUTPUT a new one (the old
; one scratched)
rlopen: LDA FIT1,X
        STA RI
        LDA #0
        STA FPL,X
        STA FPH,X
        STA RLEN
        LDA FIT2,X
        STA RIE
rlo1:   LDA RI                  ; the record's length: its items'
        CMP RIE
        BCS rlo4
        JSR ritem
        BCS rlo1
        LDY #0
        LDA (IP),Y
        CMP #4
        BEQ rlo3a
        LDY #5
        LDA (IP),Y
        BNE rlo2
        LDA #1
rlo2:   STA RCNT
rlo3:   JSR fldw
        CLC
        ADC RLEN
        BCS rlolng
        STA RLEN
        CMP #255
        BCS rlolng
        DEC RCNT
        BNE rlo3
rlo3a:  INC RI
        BNE rlo1
rlolng: JSR rterr
        .byte "RECORD TOO LONG",0
rlo4:   LDX FX
        LDA RLEN
        STA FRW,X
        BEQ rlolng
        LDA FOM
        CMP #3
        BNE rlo5
        JMP synrt
rlo5:   CMP #2
        BNE rlo8
        LDX #3
rlo6:   LDA rlscr-1,X
        STA OPNBUF-1,X
        DEX
        BNE rlo6
        LDX #3
        JSR rlnam
        JSR rt_dos
        LDX #0
        JSR rlnam
        LDY #0
rlo7:   LDA rlell,Y
        STA OPNBUF,X
        INX
        INY
        CPY #3
        BNE rlo7
        LDY FX
        LDA FRW,Y
        STA OPNBUF,X
        LDA #0
        STA OPNBUF+1,X
        BEQ rlo9
rlo8:   LDX #0
        JSR rlnam
rlo9:   JSR fchan
        JSR rt_fopen
        STA FERR
        TAY
        BEQ rlo10
        LDX FX
        STA FEOF,X
rlo10:  JMP stdos
rlscr:  .byte "S0:"
rlell:  .byte ",L,"
; the file's name into OPNBUF at X, PTR = OPNBUF
rlnam:  LDY FX
        LDA FCBLO,Y
        STA Z0
        LDA FCBHI,Y
        STA Z0+1
        LDY #0
        LDA (Z0),Y
        STA FTMP
rln1:   CPY FTMP
        BEQ rln2
        INY
        LDA (Z0),Y
        STA OPNBUF,X
        INX
        BNE rln1
rln2:   LDA #0
        STA OPNBUF,X
        LDA #<OPNBUF
        STA PTR
        LDA #>OPNBUF
        STA PTR+1
        RTS

; the drive's place at record FPL/FPH: A = the drive's number
rlpos:  JSR io_slow
        BIT D15
        BMI rlp1
        LDA #<rlnul
        STA PTR
        LDA #>rlnul
        STA PTR+1
        JSR qdos
rlp1:   LDX #15
        JSR CHKOUT
        BCS rlp9
        LDA #'P'
        JSR CHROUT
        CLC
        LDA FX
        ADC #2+96
        JSR CHROUT
        LDX FX
        LDA FPL,X
        JSR CHROUT
        LDX FX
        LDA FPH,X
        JSR CHROUT
        LDA #1
        JSR CHROUT
        LDA #13                 ; (the drive drops a RETURN in the last two)
        JSR CHROUT
        JSR CLRCHN
        JSR qdst
        JMP io_fast
rlp9:   JSR CLRCHN
        LDA #255
        JMP io_fast
rlnul:  .byte 0
; is there a record? C clear: yes, in RELBUF, RLEN bytes; C set: no (FERR 0
; or 50), or the drive's error FERR
rlget:  JSR rlpos
        STA FERR
        TAY
        BNE rlg9
        JSR io_slow
        LDA #0
        STA STATUS
        STA RLEN
        JSR fchan
        TAX
        JSR CHKIN
        BCS rlg8
rlg1:   JSR CHRIN
        LDY RLEN
        STA RELBUF,Y
        INC RLEN
        LDA STATUS
        BNE rlg2
        LDX FX
        LDA RLEN
        CMP FRW,X
        BNE rlg1
rlg2:   JSR CLRCHN
        JSR io_fast
        LDA RELBUF
        CMP #$FF
        BEQ rlg9
        CLC
        RTS
rlg8:   JSR CLRCHN
        JSR io_fast
        LDA #255
        STA FERR
rlg9:   SEC
        RTS
; the next record that is there -> C clear; C set: none
rlnext: LDX FX
        INC FPL,X
        BNE rlx1
        INC FPH,X
        BEQ rlg9
rlx1:   JSR rlget
        BCC rlx9
        LDA FERR
        BEQ rlnext
        SEC
rlx9:   RTS
; the record's number from RELATIVE KEY: C set when it is none
rlkey:  LDX FX
        LDA FRKH,X
        BNE rlk1
        JMP synrt
rlk1:   LDA FRKL,X
        JSR rlitem
        JSR ldnum
        JSR toint
        LDX FX
        LDA RA
        STA FPL,X
        LDA RA+1
        STA FPH,X
        ORA RA
        BEQ rlg9
        LDA RA+2
        ORA RA+3
        CMP #1
        RTS
; REWRITE, DELETE, WRITE: the number (not RANDOM, DYNAMIC: as it is)
rlkeyr: LDX FX
        LDA FACC,X
        BNE rlkey
        LDA FPL,X
        ORA FPH,X
        BEQ rlg9
        CLC
        RTS
; RELATIVE KEY = the record's number
rlkset: LDX FX
        LDA FRKH,X
        BEQ rlx9
        JSR rzero
        LDX FX
        LDA FPL,X
        STA RA
        LDA FPH,X
        STA RA+1
        LDA FRKL,X
        JSR rlitem
        JMP stnum
; the file FX's record as text -> RELBUF, RLEN: CHROUT collected
rlgath: JSR rihk
        JSR recio
        JMP rlhk
; RELBUF -> the record: A = the drive's number
rlput:  JSR rlpos
        JSR fchan
        JSR rt_fcb
        LDA #<RELBUF
        STA RTFCB+FC_BUF
        LDA #>RELBUF
        STA RTFCB+FC_BUF+1
        LDA RLEN
        STA RTFCB+FC_LEN
        LDA #0
        STA RTFCB+FC_LEN+1
        JSR io_slow
        LDY #FN_WRITE
        JSR rt_fdo
        JSR rt_dst
        STA FERR
        PHA
        JSR rlpos               ; (and there again: the 1541's own remedy for a
        PLA                     ;  record written over its neighbour)
        RTS
; the record, or what follows FROM (XP there), into RELBUF, as long as it is
rlrec:  JSR xpeek
        CMP #KW_FROM
        BNE rlgath
        JSR xskip1
        JSR opstr
        LDX FX
        LDA FRW,X
        STA RLEN
        LDY #0
rlrc1:  LDA #32
        CPY SL1
        BCS rlrc2
        LDA (SP1),Y
rlrc2:  STA RELBUF,Y
        INY
        CPY RLEN
        BNE rlrc1
        RTS
; past [FROM x] without it
rlnofr: JSR xpeek
        CMP #KW_FROM
        BNE rlnf9
        JSR xskip1
        JMP opstr
rlnf9:  RTS

; WRITE
rlwr:   LDA FMODE,X
        CMP #1
        BEQ rlfnop
        LDA FACC,X
        BEQ rlw2
        JSR rlkey
        BCS rlbad
        BCC rlw3
rlw2:   INC FPL,X               ; one after the other
        BNE rlw3
        INC FPH,X
rlw3:   LDX FX
        LDA FMODE,X             ; (OUTPUT, one after the other: none is there)
        CMP #2
        BNE rlw4
        LDA FACC,X
        BEQ rlw5
rlw4:   JSR rlget
        BCS rlw4a
        JSR rlnofr
        LDA #'2'
        TAX
        BNE rlfail
rlw4a:  LDA FERR
        BEQ rlw5
        CMP #50
        BNE rldrv
rlw5:   JSR rlrec
        JSR rlput
        JSR stdos
        PHA
        LDX FX
        LDA FACC,X
        BNE rlw6
        JSR rlkset
rlw6:   PLA
        JMP rlclau
rlbad:  JSR rlnofr              ; no such record
        LDA #'2'
        LDX #'3'
rlfail: JSR rlst
        LDA #1
        JMP rlclau
rldrv:  JSR rlnofr              ; the drive said no
        LDA FERR
        JSR stdos
        JMP rlclau
rlfnop: JMP fnop
; what REWRITE and DELETE begin with: the file open I-O, the record there
rlio:   JSR xskip1
        JSR fileref
        LDX FX
        LDA FREL,X
        BEQ rlfnop
        LDA FMODE,X
        CMP #4
        BNE rlfnop
        JSR rlkeyr
        BCS rlio9
        JMP rlget
rlio9:  LDA #0
        STA FERR
        RTS
rlnone: LDA FERR
        BEQ rlbad
        CMP #50
        BEQ rlbad
        BNE rldrv
; REWRITE rec [FROM x]
h_rewrite: JSR rlio
        BCS rlnone
        JSR rlrec
rlrw1:  JSR rlput
        JSR stdos
        JMP rlclau
; DELETE f [RECORD]
h_delete: JSR rlio
        PHP
        LDA #KW_RECORD
        JSR xopt
        PLP
        BCS rlnone
        LDA #$FF
        STA RELBUF
        LDA #1
        STA RLEN
        BNE rlrw1
; START f [KEY [IS] = > >= the key]: where READ NEXT goes on
h_start: JSR xskip1
        JSR fileref
        LDX FX
        LDA FREL,X
        BEQ rlfnop
        LDA FMODE,X
        BEQ rlfnop
        LDA #1
        STA RLC
        JSR xpeek
        CMP #KW_KEY
        BNE rlt1
        JSR xskip1
        JSR relop
        EOR RNOT                ; (NOT <: 2 EOR 1, taken as >=)
        STA RLC
        LDA RNOT
        BEQ zrlt0
        LDA #5
        STA RLC
zrlt0:   JSR xskip1              ; (the key's name)
rlt1:   JSR rlkey
        BCC rlt1a
        JMP rlbad
rlt1a:  LDA RLC
        CMP #3
        BEQ rlt3                ; >: from the next on
        CMP #1
        BNE rlt2
        JSR rlget               ; =: this one
        BCS rlnon2
        BCC rlt4
rlt2:   JSR rlbk                ; >=: this one or after
rlt3:   JSR rlnext
        BCS rlnon2
rlt4:   JSR rlbk
        JSR stok
        LDA #0
        JMP rlclau
rlnon2: JMP rlnone
rlbk:   LDX FX
        LDA FPL,X
        BNE rlb1
        DEC FPH,X
rlb1:   DEC FPL,X
        RTS

; READ: A = 0 a record (in RELBUF), 1 none (the status set)
rlread: LDA RNX
        BNE rlrd1
        LDX FX
        LDA FACC,X
        BNE rlrd3
rlrd1:  JSR rlnext
        BCC rlrd2
        LDA FERR
        CMP #50
        BNE rlrd5
        LDA #'1'
        LDX #'0'
        BNE rlrd4
rlrd2:  JSR rlkset
        JMP rlrd6
rlrd3:  JSR rlkey
        BCS rlrd7
        JSR rlget
        BCC rlrd6
        LDA FERR
        BNE rlrd5
rlrd7:  LDA #'2'
        LDX #'3'
rlrd4:  JSR rlst
        LDA #1
        RTS
rlrd5:  JMP stdos
rlrd6:  JSR stok
        LDA #0
        RTS
;@ENDPIECE
