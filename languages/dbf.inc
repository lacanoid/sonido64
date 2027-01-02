; ===========================================================================
; dbf.inc - dBase III .DBF files (docs/languages/XBASE.md, step 1), COBOL's first:
; a SELECT whose name ends in .DBF. Through the file API (rt.asm's RTFCB,
; rt_fcb, rt_fdo, rt_fout's collector).
;
; The file: a 32-byte header ($03, the date Y-1900 M D, the record count
; (4), the header's length (2), the record's (2), 20 zeros), a 32-byte
; descriptor a field (the name, 11, NUL-padded; the type C or N; 4 zeros;
; the width; the decimals; 14 zeros), $0D; the records (a byte, space or
; `*` deleted, then the fields as ASCII text, numbers right-aligned), $1A.
;
; A CBM drive cannot seek, so a file written (OUTPUT, EXTEND) goes to the
; temporary DBFTMPn first, its records counted; CLOSE writes the file: the
; header with the count, the records copied from DBFTMPn, $1A; DBFTMPn
; scratched. EXTEND copies the old records to DBFTMPn first.
;
; The record's items are its fields: one an elementary item, FILLER none;
; the names from the data names ('-' as '_', 10 at most), C from a text,
; N from a number (its digits, its V's decimals, a point and a sign as
; needed). Read: a field by its name (case not minded), else the field in
; the item's place; deleted records passed over; text ASCII <-> PETSCII
; (a-z <-> $C1-$DA, the rest as it is: COBOL's capitals are ASCII's).
;
; The program gives: FX (the file), fchan (its KERNAL file), recio (its
; record's items, RWM 2-5 calling dbslot for each), the item routines
; (ldnum, fmtitem, parsestr, stnum, strmove, s1num, prsl), rterr, NFILE,
; FDBF, FTMP, EOFPOS and DTOP (the room between them is free while it runs), DBP and DBR in
; the zero page, the scratch named below. About 1.6 KB.
; ===========================================================================
B_CNT  = 0              ; a file's block (DBS bytes): the records (2)
B_RL   = 2              ;  the record's length, with its flag byte
B_MAP  = 3              ;  read: 16 fields x (place, width, type)
DBS    = 51
SLN    = PDEC           ; the field (slot) being done
DBO    = PFLG           ; the header's second pass
DFLD   = EPIC           ; the descriptor being matched, its place
DOFF   = EVNEG
DS3    = EOCC           ; an item's flags kept while it is formatted
DS4    = EVK
DTY    = SSTART
DNAME  = PICBUF         ; a field's name (11)

dbext:  .byte ".DBF"
;@PIECE DBF
dbdate: .byte DBF_Y, DBF_M, DBF_D       ; a new file's date: the last read, else the build's
tmpnm:  .byte 7,"DBFTMP0"
scrnm:  .byte "S0:DBFTMP0",0

dberr:  JSR rterr
        .byte "DBF",0

; above the tokens, in the room the items leave: the files' blocks (file
; FX's at EOFPOS+2 + DBS*FX), up to the last .DBF file's, then DBR, the
; record buffer (0.21: as long as a read needs, checked in dbrd; it was
; 256 bytes before the blocks, and POLYDBF did not fit: the user, 0.81,
; "POLYDBF STARTS OK, BUT STOPS WITH ?DBF ERROR LINE 800"). No room: ?OUT
; OF MEMORY ERROR (it was ?DBF ERROR)
dbptr:  LDX FX
        JSR dbpx
        STA DBP
        STY DBP+1
        LDX NFILE
dbq1:   DEX                     ; (FX's is one: the loop ends there)
        LDA FDBF,X
        BEQ dbq1
        INX
        JSR dbpx
        STA DBR
        STY DBR+1
        CMP DTOP                ; below the items?
        TYA
        SBC DTOP+1
        BCS dbp3
        RTS
dbp3:   JSR rterr
        .byte "OUT OF MEMORY",0
; dbpx: EOFPOS + 2 + DBS * X -> A (low), Y (high)
dbpx:   LDY EOFPOS+1
        LDA EOFPOS
        CLC
        ADC #2
        BCC dbx2
dbx1:   INY
dbx2:   DEX
        BMI dbx9
        CLC
        ADC #DBS
        BCC dbx2
        BCS dbx1
dbx9:   RTS

; dbrd: A bytes of file DLFN into DBR (dbrdx: DBR + X), the room checked
; (they end at DTOP at most); carry set when they all came
dbrd:   LDX #0
dbrdx:  STA DRQ
        STA RBN
        TXA
        CLC
        ADC DBR
        STA RBP
        LDA DBR+1
        ADC #0
        STA RBP+1
        LDA RBP
        CLC
        ADC DRQ
        STA FTMP
        LDA RBP+1
        ADC #0
        STA RBN+1               ; (the end's high byte, a moment)
        LDA DTOP
        CMP FTMP
        LDA DTOP+1
        SBC RBN+1
        BCC dbp3
        LDA #0
        STA RBN+1
        STA RSTOP
        LDA DLFN
        JSR rt_fcb
        LDY #FN_READ
        JSR rt_fdo
        CPX DRQ
        RTS

; the files: DLFN the other one (FX+10), tmpset Z0 = DBFTMPn
dbalt:  JSR fchan
        CLC
        ADC #8
        STA DLFN
        RTS
tmpset: LDA FX
        ORA #'0'
        STA tmpnm+7
        STA scrnm+9
        LDA #<tmpnm
        STA Z0
        LDA #>tmpnm
        STA Z0+1
        RTS

; OPEN: INPUT the header read; OUTPUT DBFTMPn; EXTEND the old records
; copied to it (none: as OUTPUT)
dbopen: JSR dbptr
        LDA #0
        LDY #B_CNT
        STA (DBP),Y
        INY
        STA (DBP),Y
        LDX FX
        LDA FMODE,X
        CMP #2
        BEQ dbtmpw
        PHA
        LDA #1
        STA FOM
        JSR fonm
        PLA
        CMP #1
        BNE dbo1
        JSR fchan
        STA DLFN
        BNE dbo2
dbo1:   JSR dbalt
dbo2:   JSR rt_fopen
        STA FERR
        TAY
        BNE dbo5
        JSR dbhdr
        LDX FX
        LDA FMODE,X
        CMP #1
        BEQ dbo9
        JSR dbtmpw
        JSR dbcopy
dbo4:   LDA DLFN
        JMP rt_fclose
dbo5:   LDX FX
        LDA FMODE,X
        CMP #1
        BNE dbo6
        STA FEOF,X              ; none: READ at its end
dbo9:   RTS
dbo6:   JSR dbo4
dbtmpw: JSR tmpset
        LDA #2
        STA FOM
        JSR fonmz
        JSR fchan
        JSR rt_fopen
        STA FERR
        RTS

; the header of file DLFN: the count, the lengths, the date; each field
; matched to the record's items (dbslot 5)
dbhdr:  LDA #32
        JSR dbrd
        BCC dbe1
        LDY #0
        LDA (DBR),Y
        AND #7
        CMP #3
        BNE dbe1
        LDY #3
dh1:    LDA (DBR),Y
        STA dbdate-1,Y
        DEY
        BNE dh1
        LDY #4
        LDA (DBR),Y
        TAX
        INY
        LDA (DBR),Y
        LDY #B_CNT+1
        STA (DBP),Y
        DEY
        TXA
        STA (DBP),Y
        LDY #8
        LDA (DBR),Y
        STA HLEN
        INY
        LDA (DBR),Y
        STA HLEN+1
        INY
        LDA (DBR),Y
        TAX
        INY
        LDA (DBR),Y
        BEQ dh2
dbe1:   JMP dberr
dh2:    TXA
        LDY #B_RL
        STA (DBP),Y
        LDA #0
        LDY #B_MAP+47
dh2a:   STA (DBP),Y
        DEY
        CPY #B_MAP
        BCS dh2a
        STA DFLD
        LDA #1
        STA DOFF
        LDA #32
        JSR hlsub
dh3:    LDA #1
        JSR dbrd
        BCC dbe1
        LDA #1
        JSR hlsub
        LDY #0
        LDA (DBR),Y
        CMP #13
        BEQ dh8
        LDA #31
        LDX #1
        JSR dbrdx
        BCC dbe1
        LDA #31
        JSR hlsub
        LDA #5
        STA RWM
        JSR dbwalk
        CLC
        LDY #16
        LDA (DBR),Y
        ADC DOFF
        STA DOFF
        INC DFLD
        JMP dh3
dh8:    LDA HLEN                ; the header's rest passed over
        ORA HLEN+1
        BEQ dh9
        LDA #1
        JSR dbrd
        BCC dbe1
        LDA #1
        JSR hlsub
        JMP dh8
dh9:    RTS
hlsub:  STA DRQ
        SEC
        LDA HLEN
        SBC DRQ
        STA HLEN
        BCS hls9
        DEC HLEN+1
hls9:   RTS

; the record's items, RWM's way (dbslot for each)
dbwalk: LDA #0
        STA SLN
        JMP recio

; READ: the next record not deleted into the items; carry set: the end
dbread: JSR dbptr
        JSR fchan
        STA DLFN
dbr1:   LDY #B_CNT
        LDA (DBP),Y
        INY
        ORA (DBP),Y
        BEQ dbend
        LDY #B_CNT
        LDA (DBP),Y
        SEC
        SBC #1
        STA (DBP),Y
        INY
        LDA (DBP),Y
        SBC #0
        STA (DBP),Y
        LDY #B_RL
        LDA (DBP),Y
        JSR dbrd
        BCC dbend
        LDY #0
        LDA (DBR),Y
        CMP #'*'
        BEQ dbr1
        CMP #$1A
        BEQ dbend
        LDA #2
        STA RWM
        JSR dbwalk
        CLC
        RTS
dbend:  LDX FX
        LDA #1
        STA FEOF,X
        SEC
        RTS

; READ INTO: the record as a line (as a line file has it) into IBUF, RLEN
dbline: LDA #<IBUF
        STA RBP
        LDA #>IBUF
        STA RBP+1
        LDA #RBNDEF
        STA RBN
        LDA #0
        STA RBN+1
        STA RWM
        STA WHKD
        LDA #1
        STA WRF
        JSR rt_fwst
        JSR recio
        SEC
        LDA rb_m+1
        SBC #<IBUF
        STA RLEN
        JSR rw_sw
        LDA #0
        STA WHKD
        STA WRF
        RTS

; WRITE [FROM x]: the text cut into the items (as READ cuts a line), the
; record written to DBFTMPn and counted
dbwrite: JSR xpeek
        CMP #KW_FROM
        BNE dw4
        JSR xskip1
        JSR opstr
        LDA SL1
        CMP #RBNDEF+1
        BCC dw1
        LDA #RBNDEF
dw1:    STA RLEN
        TAY
dw2:    DEY
        CPY #$FF
        BEQ dw3
        LDA (SP1),Y
        STA IBUF,Y
        JMP dw2
dw3:    LDA #1
        STA RWM
        LDA #0
        STA RP
        JSR recio
dw4:    JSR dbptr
        JSR fchan
        JSR rt_fout
        LDA #32
        JSR CHROUT
        LDA #3
        STA RWM
        JSR dbwalk
        JSR rt_fend
        LDY #B_CNT
        LDA (DBP),Y
        CLC
        ADC #1
        STA (DBP),Y
        BCC dw9
        INY
        LDA (DBP),Y
        ADC #0
        STA (DBP),Y
dw9:    RTS

; B_CNT records copied from file DLFN to FX's
dbcopy: LDY #B_CNT
        LDA (DBP),Y
        STA DCN
        INY
        LDA (DBP),Y
        STA DCN+1
dcp1:   LDA DCN
        ORA DCN+1
        BEQ dcp9
        LDY #B_RL
        LDA (DBP),Y
        JSR dbrd
        BCC dbe2
        JSR fchan
        JSR rt_fcb
        LDY #FN_WRITE
        JSR rt_fdo
        LDA DCN
        BNE dcp2
        DEC DCN+1
dcp2:   DEC DCN
        JMP dcp1
dcp9:   RTS
dbe2:   JMP dberr

; CLOSE of a file written: the file made from DBFTMPn
dbclose: JSR dbptr
        JSR fchan
        JSR rt_fclose
        LDA #2
        STA FOM
        JSR fonm
        JSR fchan
        JSR rt_fopen
        STA FERR
        TAY
        BNE dbe2
        JSR tmpset
        LDA #1
        STA FOM
        JSR fonmz
        JSR dbalt
        JSR rt_fopen
        TAY
        BNE dbe2
        LDA #1                  ; the fields counted, the record measured
        STA HLEN
        LDA #0
        STA HLEN+1
        STA DBO
        LDA #4
        STA RWM
        JSR dbwalk
        LDA HLEN
        LDY #B_RL
        STA (DBP),Y
        JSR fchan
        JSR rt_fout
        LDA #3
        JSR CHROUT
        LDX #0
dcl1:    LDA dbdate,X
        JSR CHROUT
        INX
        CPX #3
        BNE dcl1
        LDY #B_CNT
        LDA (DBP),Y
        JSR CHROUT
        INY
        LDA (DBP),Y
        JSR CHROUT
        LDX #2
        JSR dbzx
        LDA #0                  ; the header's length: 32 a field + 33
        STA DCN+1
        LDA SLN
        LDX #5
dcl2:    ASL
        ROL DCN+1
        DEX
        BNE dcl2
        CLC
        ADC #33
        BCC dc3
        INC DCN+1
dc3:    JSR CHROUT
        LDA DCN+1
        JSR CHROUT
        LDA HLEN
        JSR CHROUT
        LDA #0
        JSR CHROUT
        LDX #20
        JSR dbzx
        INC DBO                 ; the descriptors
        JSR dbwalk
        LDA #13
        JSR CHROUT
        JSR rt_fend
        JSR dbcopy
        JSR fchan
        JSR rt_fout
        LDA #$1A
        JSR CHROUT
        JSR rt_fend
        LDA DLFN
        JSR rt_fclose
        LDA #<scrnm
        STA PTR
        LDA #>scrnm
        STA PTR+1
        JMP rt_dos
dbz4:   LDX #4
dbzx:   LDA #0
dbz1:   JSR CHROUT
        DEX
        BNE dbz1
        RTS

; dbslot: a field of the record (recio: IP the item, DPTR its element, RW
; its width in a line). RWM 2 read from DBR, 3 written (CHROUT), 4 its
; descriptor (DBO 0: only measured, into HLEN), 5 matched with the
; descriptor at DBR. FILLER is no field.
dbslot: LDY #9
        LDA (IP),Y
        BEQ ds9
        LDA RWM
        CMP #3
        BEQ dsw
        BCC dsr
        CMP #4
        BEQ dsh0j
        JMP dsm
dsh0j:  JMP dsh
ds8:    INC SLN
ds9:    RTS
; Y = the slot's place in the map; carry set: past the 16th
dsmap:  LDA SLN
        CMP #16
        BCS dsm9
        ASL
        ADC SLN
        ADC #B_MAP
        TAY
        CLC
dsm9:   RTS
; 2: the field's text (or none) into the item
dsr:    LDA #0
        STA SL1
        JSR dsmap
        BCS dsr2
        LDA (DBP),Y
        CLC
        ADC DBR
        STA SP1
        LDA DBR+1
        ADC #0
        STA SP1+1
        INY
        LDA (DBP),Y
        STA SL1
        INY
        LDA (DBP),Y
        BNE dsr1
        STA SL1
dsr1:   AND #$7F
        CMP #'C'
        BNE dsr2
        LDY SL1                 ; ASCII a-z -> $C1-$DA, in place
da1:    TYA
        BEQ dsr2
        DEY
        LDA (SP1),Y
        CMP #$61
        BCC da1
        CMP #$7B
        BCS da1
        EOR #$A0
        STA (SP1),Y
        BCC da1
dsr2:   LDY #0
        LDA (IP),Y
        CMP #2
        BNE dsr3
        LDA #32
        STA PAD1
        JSR strmove
        JMP ds8
dsr3:   JSR parsestr
        JSR stnum
        JMP ds8
; 3: written: a text converted, a number as dBase has it
dsw:    LDY #0
        LDA (IP),Y
        CMP #2
        BNE dsw2
dsw1:   CPY RW
        BEQ ds8
        LDA (DPTR),Y
        STY PRY
        CMP #$C1                ; $C1-$DA -> a-z
        BCC dsw1a
        CMP #$DB
        BCS dsw1a
        EOR #$A0
dsw1a:  JSR CHROUT
        LDY PRY
        INY
        BNE dsw1
dsw2:   JSR dsfmt
        STA RW
dsw3:   LDA NUMLEN
        CMP RW
        BCS dsw4
        LDA #32
        JSR CHROUT
        DEC RW
        BNE dsw3
dsw4:   JSR s1num
        JSR prsl
        JMP ds8
; a number item's value -> NUMBUF/NUMLEN as a .DBF's N field shows it
; (the point shown, the leading zeros as spaces); A = the field's width
dsfmt:  LDY #3
        LDA (IP),Y
        STA DS3
        INY
        LDA (IP),Y
        STA DS4
        LDY #2
        LDA (IP),Y
        BEQ df1
        LDA DS3
        ORA #2
        LDY #3
        STA (IP),Y
df1:    LDY #1
        LDA (IP),Y
        BEQ df2
        SEC
        SBC #1
        LDY #4
        STA (IP),Y
df2:    JSR ldnum
        JSR fmtitem
        LDY #3
        LDA DS3
        STA (IP),Y
        INY
        LDA DS4
        STA (IP),Y
; dbw: the item's width as a field: a text's length; a number's digits,
; a point when it has decimals, a sign when signed
dbw:    LDY #0
        LDA (IP),Y
        LDY #1
        CMP #2
        BEQ dbw3
        LDY #3
        LDA (IP),Y
        AND #1
        STA FTMP
        LDY #2
        LDA (IP),Y
        BEQ dbw2
        SEC
        ADC FTMP
        STA FTMP
dbw2:   CLC
        LDY #1
        LDA (IP),Y
        ADC FTMP
        RTS
dbw3:   LDA (IP),Y
        RTS
; 4: the descriptor (DBO 1), or the width added up (0)
dsh:    JSR dbw
        STA DTW
        LDX DBO
        BNE dsh1
        CLC
        ADC HLEN
        STA HLEN
        BCC dsh0
        JMP dberr
dsh0:   JMP ds8
dsh1:   JSR dsname
        LDX #0
dsh2:   LDA DNAME,X
        JSR CHROUT
        INX
        CPX #11
        BNE dsh2
        LDY #0
        LDA (IP),Y
        CMP #2
        LDA #'C'
        BCS dsh3
        LDA #'N'
dsh3:   JSR CHROUT
        JSR dbz4
        LDA DTW
        JSR CHROUT
        LDY #0
        LDA (IP),Y
        CMP #2
        LDA #0
        BCS dsh4
        LDY #2
        LDA (IP),Y
dsh4:   JSR CHROUT
        LDX #14
        JSR dbzx
        JMP ds8
; the slot's name as a field's -> DNAME (11, NUL-padded)
dsname: LDY #8
        LDA (IP),Y
        STA Z1
        INY
        LDA (IP),Y
        STA Z1+1
        LDX #10
        LDA #0
dn0:    STA DNAME,X
        DEX
        BPL dn0
        TAY
        LDA (Z1),Y
        CMP #11
        BCC dn1
        LDA #10
dn1:    STA FTMP
        LDX #0
dn2:    CPX FTMP
        BEQ dn4
        INX
        TXA
        TAY
        LDA (Z1),Y
        CMP #'-'
        BNE dn3
        LDA #'_'
dn3:    STA DNAME-1,X
        BNE dn2
dn4:    RTS
; 5: the descriptor at DBR matched: by its name (always), else by its
; place (when the slot has no field yet: type | $80)
dsm:    JSR dsname
        LDY #0
dm1:    LDA (DBR),Y
        CMP #$61
        BCC dm2
        CMP #$7B
        BCS dm2
        AND #$DF
dm2:    CMP DNAME,Y
        BNE dmno
        TAX
        BEQ dmyes
        INY
        CPY #11
        BNE dm1
dmyes:  LDA #0
        BEQ dmset
dmno:   LDA SLN
        CMP DFLD
        BNE dm9
        JSR dsmap
        BCS dm9
        INY
        INY
        LDA (DBP),Y
        BNE dm9
        LDA #$80
dmset:  STA DFLG
        JSR dsmap
        BCS dm9
        LDA DOFF
        STA (DBP),Y
        INY
        STY DTY
        LDY #16
        LDA (DBR),Y
        LDY DTY
        STA (DBP),Y
        INY
        STY DTY
        LDY #11
        LDA (DBR),Y
        ORA DFLG
        LDY DTY
        STA (DBP),Y
dm9:    JMP ds8
;@ENDPIECE
