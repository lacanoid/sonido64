; ===================================================================
; MASM64, step 2: the table of names (common/names.inc, docs/languages/NAMES.md),
; local names, .INCLUDE, MAKE, SYM. mbuild.py joins it to masm.asm
; ===================================================================

; ---------------- C64.SYM ----------------
; At TABAT, under the names (SYMLIM: how far down they may come). Loaded
; when a name is not found, from the drive MASM64 came from; kept through
; LOAD and SAVE (LDBUF is above it). A program that ran may have written
; there: its sum is looked at before it is used. The names or a program
; that need the room get it (tabdrop)
; tabok: C set: it is there, whole
tabok:  LDA TABIN
        BEQ @no
.ifndef C128                    ; (bank 1: no program of ours writes there)
        JSR tabsum
        CMP TABS
        BNE tabdrop
        CPX TABS+1
        BNE tabdrop
.endif
        SEC
        RTS
@no:    CLC
        RTS
tabdrop: LDA #0
        STA TABIN
        LDA #>NAMLO
        STA SYMLIM
        CLC
        RTS
.ifndef C128
; tabsum: A/X the sum of its bytes, to TABEND
tabsum: LDA #<TABAT
        STA NM_P
        LDA #>TABAT
        STA NM_P+1
        LDX #0
        LDY #0
        TXA
@1:     CLC
        ADC (NM_P),Y
        BCC @2
        INX
@2:     EOR #$55                ; (two bytes changed about are seen too)
        INY
        BNE @1
        INC NM_P+1
        LDY NM_P+1
        CPY TABEND+1
        BEQ @3
        BCS @9
@3:     LDY #0
        BEQ @1
@9:     RTS
.endif
; tabget: C set: the table is there, loaded if need be. TABNO: 1 it is not
; on the disk, 2 no room for it (told by tabmsg, not tried again until then)
tabget: JSR tabok
        BCS @r
        LDA TABNO
        BNE @no
        LDA #2
        STA TABNO
        LDA SYMLO+1             ; (its size is not known yet)
        CMP #>TABAT+TABMAX
        BCC @no
        DEC TABNO
        JSR io_slow
        LDA #TABNL
        LDX #<s_tab
        LDY #>s_tab
        JSR SETNAM
        LDA #1
        LDX SHSELF
        LDY #0
        JSR SETLFS
.ifdef C128
        LDA #1                  ; into bank 1, the name in bank 0
        LDX #0
        JSR SETBNK
.endif
        LDA #0
        LDX #<TABAT
        LDY #>TABAT
        JSR LOAD
.ifdef C128
        PHP
        PHA
        TXA
        PHA
        LDA #0
        TAX
        JSR SETBNK
        PLA
        TAX
        PLA
        PLP
.endif
        BCS @err
        STX TABEND
        STY TABEND+1
        LDA #<TABAT
        LDX #>TABAT
        JSR nm_open
        BCS @err
.ifndef C128
        LDX TABEND+1
        INX
        STX SYMLIM
        JSR tabsum
        STA TABS
        STX TABS+1
.endif
        INC TABIN
        LDA #0
        STA TABNO
        JSR io_fast
        SEC
@r:     RTS
@err:   LDA DEV                 ; the drive's error read (its light)
        PHA
        LDA SHSELF
        STA DEV
        JSR dstat0
        PLA
        STA DEV
        JSR io_fast
@no:    CLC
        RTS
s_tab:  .byte "C64.SYM"
s_tabe:
TABNL  = s_tabe-s_tab
; tabfind: C set: NAME is in it, its address in VAL
tabfind: LDA NAME
        CMP #'@'
        BEQ @no
        JSR tabget
        BCC @no
        LDA #<TABAT
        LDX #>TABAT
        JSR nm_name
        BCC @no
        LDY #1
        LDA (NM_P),Y
        STA VAL
        INY
        LDA (NM_P),Y
        STA VAL+1
        LDA #0
        STA VAL+2
        SEC
        RTS
@no:    CLC
        RTS
; tabmsg: why there was no table, when one was wanted
tabmsg: LDX TABNO
        LDA #0
        STA TABNO
        DEX
        BMI @r
        BEQ @1
        .prs "NO ROOM FOR C64.SYM (C64 NAMES)|"
        RTS
@1:     .prs "C64.SYM (C64 NAMES): NOT ON DRIVE"
        LDA SHSELF
        LDX #0
        JSR rt_pri
        LDA #13
        JSR CHROUT
@r:     RTS

; ---------------- the names used and not given ----------------
; Pass 1 enters a name it meets before its line as wanted (bit 5). Those
; still wanted after it: looked for in the table, entered with its value
; (bit 4: known all along). ANYT: some were, so pass 1 is done again (a
; name in the zero page takes one byte). Your own name always wins
symwant: LDA #0
        STA ANYT
        JSR ent0
@1:     JSR entend
        BCS @r
        LDY #2
        LDA (SP0),Y
        AND #$20
        BEQ @2
        JSR entnm
        JSR tabfind
        BCC @2
        LDY #2
        LDA #$10
        STA (SP0),Y
        STA ANYT
        JSR symset
@2:     JSR entnxt
        JMP @1
@r:     RTS
; ent0: SP0 the first entry; entend: C set: past the last; entnxt: the next
ent0:   LDA SYMLO
        STA SP0
        LDA SYMLO+1
        STA SP0+1
        RTS
entend: LDA SP0+1
        CMP #>SYMTOP
        RTS
entnxt: LDY #3
        LDA (SP0),Y
        CLC
        ADC #7
        ADC SP0
        STA SP0
        BCC @r
        INC SP0+1
@r:     RTS
; entnm: NAME, NLEN the entry's
entnm:  LDY #3
        LDA (SP0),Y
        STA NLEN
        CLC
        ADC #7
        TAY
@1:     DEY
        CPY #7
        BCC @r
        LDA (SP0),Y
        STA NAME-7,Y
        BCS @1
@r:     RTS
; entown: C set: the entry is a full name of the source's, 0 to 65535
entown: LDY #2
        LDA (SP0),Y
        AND #$30
        BNE @no
        LDY #6
        LDA (SP0),Y
        BNE @no
        INY
        LDA (SP0),Y
        CMP #'@'
        BEQ @no
        SEC
        RTS
@no:    CLC
        RTS

; ---------------- local names ----------------
; locname: @LOOP at TP: NAME @, the scope (SCOPE, 2 bytes, counted up by
; each full name given), LOOP
locname: JSR inctp
        JSR name
        BCS @long
        LDX NLEN
        BEQ @none
        CPX #NMAX-2
        BCS @long
@1:     DEX
        LDA NAME,X
        STA NAME+3,X
        TXA
        BNE @1
        LDA #'@'
        STA NAME
        LDA SCOPE
        STA NAME+1
        LDA SCOPE+1
        STA NAME+2
        INC NLEN
        INC NLEN
        INC NLEN
        RTS
@none:  .err "A NAME IS MISSING AFTER THE @"
@long:  .err "NAME TOO LONG:"
; scopeup: NAME is given: a full one ends the @ names' reach
scopeup: LDA NAME
        CMP #'@'
        BEQ @r
        INC SCOPE
        BNE @r
        INC SCOPE+1
@r:     RTS

; ---------------- .INCLUDE "NAME" ----------------
; The file's text goes after the source's end, whole, its RETURNs made 0:
; read once, in pass 1; the others find it there (files are counted as
; they come: INCN; INCA their starts, INCA+1 the next one's: the end)
d_incl: JSR skip
        CMP #34
        BEQ @1
@q:     .err "A QUOTE IS MISSING"
@1:     JSR inctp
        LDX INCN
        CPX #INCMAX
        BCS @many
        LDA INCD
        CMP #4
        BCS @many
        LDA TP                  ; (the name stays there, for the errors)
        STA INCML,X
        LDA TP+1
        STA INCMH,X
        LDX #0
@2:     LDY #0
        LDA (TP),Y
        BEQ @q
        CMP #34
        BEQ @3
        CPX #16
        BCS @4
        STA FNAME,X
        STA NAME,X
        INX
@4:     JSR inctp
        JMP @2
@3:     JSR inctp
        STX FNLEN
        STX NLEN
        LDA INCN
        INC INCN
        CMP INCK
        BCC @there
        JSR incload
@there: LDX INCN
        DEX
        LDA INCE,X
        BEQ @go
        CMP #2
        BEQ @room
        .err "CANNOT READ:"
@room:  .err "NO ROOM FOR:"
@many:  .err "TOO MANY .INCLUDES"
@go:    LDA ASP                 ; this statement waits
        PHA
        LDA TP
        PHA
        LDA TP+1
        PHA
        LDA CURLINE
        PHA
        LDA CURLINE+1
        PHA
        LDA INCF
        PHA
        LDA INCP
        PHA
        LDA INCP+1
        PHA
        INC INCD
        STX INCF
        LDA INCA,X
        STA INCP
        LDA INCAH,X
        STA INCP+1
        LDA #10
        STA CURLINE
        LDA #0
        STA CURLINE+1
@line:  LDX INCF                ; at the end?
        LDA INCP
        CMP INCA+1,X
        LDA INCP+1
        SBC INCAH+1,X
        BCS @end
        LDA INCP
        STA TP
        LDA INCP+1
        STA TP+1
        JSR stmt
        LDA NERR
        CMP #10
        BCS @end
        JSR linecnt
        CLC                     ; its line in the file as LOAD numbers it
        LDA CURLINE
        ADC #10
        STA CURLINE
        BCC @5
        INC CURLINE+1
@5:     LDA INCP                ; past its 0
        STA TP
        LDA INCP+1
        STA TP+1
        LDY #0
@6:     LDA (TP),Y
        BEQ @7
        INY
        BNE @6
        INC TP+1
        INC INCP+1
        BNE @6
@7:     TYA
        SEC
        ADC INCP
        STA INCP
        BCC @line
        INC INCP+1
        BNE @line
@end:   DEC INCD
        PLA
        STA INCP+1
        PLA
        STA INCP
        PLA
        STA INCF
        PLA
        STA CURLINE+1
        PLA
        STA CURLINE
        PLA
        STA TP+1
        PLA
        STA TP
        PLA
        STA ASP
        LDA #0
        STA LERR
        RTS
; incload: the file FNAME as number INCK, from FREELO; INCE: 1 cannot be
; read, 2 no room (then it is empty)
incload: LDX INCK
        LDA FREELO
        STA INCA,X
        STA LP2
        LDA FREELO+1
        STA INCAH,X
        STA LP2+1
        LDA #1
        STA INCE,X
        JSR addext
        JSR ropen
        BCC @open
        LDA EXTF
        BEQ @bad
        JSR dropext
        JSR ropen
        BCC @open
@bad:   JSR close15
        JMP @done
@open:  LDA #0
        STA INUMS
        LDA #2
        JSR rt_fin
        LDA LP2                 ; read where it stays, up to the names' room
        STA RBP
        LDA LP2+1
        STA RBP+1
        SEC
        LDA #<SRCTOP-1
        SBC LP2
        STA RBN
        LDA #>SRCTOP-1
        SBC LP2+1
        STA RBN+1
        LDA #0
        STA RSTOP
        JSR rt_frst
        JSR io_fast
@1:     LDA LP2                 ; full?
        CMP #<SRCTOP-1
        LDA LP2+1
        SBC #>SRCTOP-1
        BCS @full
        JSR rt_getc
        STA LCH
        LDA RST
        CMP #$42                ; (past the end: an empty file)
        BEQ @eof
        AND #$BF
        BNE @cls
        LDA LCH
        CMP #13
        BNE @2
        LDA #0
@2:     CMP #10                 ; (a PC's line ends)
        BNE @3
        LDA #32
@3:     TAX
        LDA EDM                 ; NUMBERS (the editor's): a line's number off,
        AND #EDM_NUMS           ;  and the space behind it
        BEQ @3b
        TXA
        BEQ @3a
        LDA INUMS
        BNE @3b
        CPX #'0'
        BCC @3c
        CPX #'9'+1
        BCC @3d
@3c:    INC INUMS
        CPX #32
        BNE @3b
@3d:    TXA
        BNE @4
@3a:    STA INUMS
@3b:    TXA
        LDY #0
        STA (LP2),Y
        INC LP2
        BNE @4
        INC LP2+1
@4:     TAX                     ; (X: the last one)
        BIT RST
        BVC @1
        TXA
        BEQ @eof
        TYA                     ; the last line without its RETURN
        STA (LP2),Y
        INC LP2
        BNE @eof
        INC LP2+1
@eof:   LDA #0
        BEQ @set
@full:  LDA #2
@set:   LDX INCK
        STA INCE,X
@cls:   JSR rt_fend
        LDA #2
        JSR rt_fclose
        JSR close15
@done:  LDX INCK
        LDA INCE,X
        BNE @5
        LDA LP2
        STA FREELO
        LDA LP2+1
        STA FREELO+1
@5:     INC INCK
        LDA FREELO
        STA INCA+1,X
        LDA FREELO+1
        STA INCAH+1,X
        RTS
; prinf: " OF NAME" after a line's number, X its file ($FF: the source)
prinf:  CPX #$FF
        BEQ @r
        LDA INCML,X
        STA LP2
        LDA INCMH,X
        STA LP2+1
        .prs " OF "
        LDY #0
@1:     LDA (LP2),Y
        BEQ @r
        CMP #34
        BEQ @r
        STY LLY
        JSR CHROUT
        LDY LLY
        INY
        BNE @1
@r:     RTS
; linecnt: a line more, in the first pass
linecnt: LDA PASS
        CMP #1
        BNE @r
        LDA REDO
        BNE @r
        JMP pgstep
@r:     RTS

; ---------------- MAKE "NAME" ----------------
; Pass 1 finds how far the program goes (PLO, PHI). Then its bytes are
; collected in the window WINAT and written, WINN at a time, pass 2 done
; again for each: so *= may go up and down as it likes. No *= before the
; first byte: at $080D, the line 10 SYS 2061 before it
c_make: JSR tomain              ; (a part is in the editor: the main file)
        JSR takename            ; (its form looked at; taken again below)
        LDX qu_sp
        TXS
        JSR unstop
        TSX
        STX CSP
        LDA #1
        STA MAKEF
        JSR assem               ; (the first window's pass too)
        BCS @no
        LDA ATP                 ; the name again (.INCLUDE's were in FNAME)
        STA TP
        LDA ATP+1
        STA TP+1
        JSR next
        JSR takename
        JSR @put
@no:    LDA #0
        STA MAKEF
        STA RUNOK               ; (nothing in memory to run)
        LDX qu_sp
        TXS
        JMP mready
@put:   TSX
        STX CSP
        JSR pcreate
        LDA PLO
        JSR CHROUT
        LDA PLO+1
        JSR CHROUT
@win:   LDA #<WINAT
        STA NM_P
        LDA #>WINAT
        STA NM_P+1
        SEC                     ; how many of the window's: CNT
        LDA PHI
        SBC WIN
        STA CNT
        LDA PHI+1
        SBC WIN+1
        STA CNT+1
        INC CNT
        BNE @1
        INC CNT+1
@1:     LDA CNT+1
        CMP #>WINN
        BCC @2
        LDA #>WINN
        STA CNT+1
        LDA #0
        STA CNT
@2:     LDY #0
        LDA (NM_P),Y
        JSR CHROUT
        INC NM_P
        BNE @3
        INC NM_P+1
@3:     LDA CNT
        BNE @4
        DEC CNT+1
@4:     DEC CNT
        LDA CNT
        ORA CNT+1
        BNE @2
        CLC                     ; the next window
        LDA WIN+1
        ADC #>WINN
        STA WIN+1
        BCS @end
        LDA PHI
        CMP WIN
        LDA PHI+1
        SBC WIN+1
        BCC @end
        JSR winclr
        LDA #1
        JSR symstp
        LDA #2
        JSR apass
        JMP @win
@end:   JMP pclose
; winfst: MAKE after pass 1: the first window. C set: the parts too far apart
winfst: SEC
        LDA PHI
        SBC PLO
        TAX
        LDA PHI+1
        SBC PLO+1
        TAY
        TXA
        SEC
        SBC CNTB
        TYA
        SBC CNTB+1
        CMP #$FF                ; (no hole: -1)
        BEQ @1
        CMP #$20
        BCS @r
@1:        LDA PLO
        STA WIN
        LDA PLO+1
        STA WIN+1
        JSR winclr
        LDA HEADF               ; the SYS line
        BEQ @2
.ifdef C128
        LDA #<WINAT
        STA NM_P
        LDA #>WINAT
        STA NM_P+1
        LDY #11
@3:     LDA syslin,Y
        STA (NM_P),Y
        DEY
        BPL @3
.else
        LDX #11
@3:     LDA syslin,X
        STA WINAT,X
        DEX
        BPL @3
.endif
@2:     CLC
@r:     RTS
.ifdef C128
syslin: .byte $0B,$1C,10,0,$9E,"7181",0,0,0
.else
syslin: .byte $0B,$08,10,0,$9E,"2061",0,0,0
.endif
winclr: LDA #<WINAT
        STA NM_P
        LDA #>WINAT
        STA NM_P+1
        LDX #>WINN
        LDA #0
        TAY
@1:     STA (NM_P),Y
        INY
        BNE @1
        INC NM_P+1
        DEX
        BNE @1
        RTS
; pcreate: the file FNAME written anew, CHROUT into it; pclose: its end
; (an error: told, back to CSP)
pcreate: JSR mkscr
        JSR dstatus
        LDA DSC
        CMP #20
        BCS @err
        JSR open15
        LDY #0                  ; NAME,P,W
@1:     CPY FNLEN
        BEQ @2
        LDA FNAME,Y
        STA OPNBUF,Y
        INY
        BNE @1
@2:     LDX #0
@3:     LDA s_pw,X
        STA OPNBUF,Y
        INY
        INX
        CPX #4
        BNE @3
        TYA
        STA RTFCB+FC_NLEN
        LDX #<OPNBUF
        LDY #>OPNBUF
        JSR SETNAM
        JSR fopen2
        JSR dstat0
        LDA DSC
        BEQ @ok
        LDA #2
        JSR rt_fclose
@err:   JMP derr
@ok:    LDA #2                  ; (collected in BUF, 88 at a time)
        JSR rt_fout
        JMP io_fast
s_pw:   .byte ",P,W"
pclose: JSR rt_fend
        LDA #2
        JSR rt_fclose
        JSR dstat0
        JSR close15
        LDA DSC
        CMP #20
        BCS pcreate_err
        RTS

; ---------------- SYM ----------------
; SYM the source's names by their values; SYM NAME one (the table's too);
; SYM * the table; SYM "FILE" the names as a table (docs/languages/NAMES.md)
c_sym:  LDA TOK
        BEQ @list
        CMP #'*'
        BEQ @tab
        CMP #T_STR
        BNE @one
        JMP @save
@tab:   JSR tabget
        BCS @t0
        JSR tabmsg
        JMP cmdok
@t0:    LDA #<TABAT
        LDX #>TABAT
        JSR nm_open
@t1:    JSR nm_kind
        BEQ @tend
        STX NLEN
        LDX #0
@t2:    LDA (NM_P),Y
        STA NAME,X
        INY
        INX
        CPX NLEN
        BNE @t2
        LDY #1
        LDA (NM_P),Y
        STA VAL
        INY
        LDA (NM_P),Y
        STA VAL+1
        JSR symrow
        BCS @tend
        JSR nm_next
        JMP @t1
@tend:  JSR crlf
        JMP cmdok
@one:   JSR mstart              ; (a sum too)
        BCS @r
        BEQ @r
        LDX W
        LDA W+1
        JSR pradr
        LDA #13
        JSR CHROUT
@r:     JMP cmdok
@none:  .prs "NO NAMES: RUN FIRST|"
        JMP cmdok
@list:  JSR sorted
        BCC @none
@l1:    JSR entnm
        JSR symrow
        BCS @tend
        JSR sortnx
        BCS @l1
        BCC @tend
@save:  JSR sorted              ; (any?)
        BCC @none
        JSR takename
        LDY #0                  ; .SYM when it has no dot
@s1:    CPY FNLEN
        BEQ @s2
        LDA FNAME,Y
        CMP #'.'
        BEQ @s4
        INY
        BNE @s1
@s2:    CPY #13
        BCS @s4
        LDX #0
@s3:    LDA s_sym,X
        STA FNAME,Y
        INY
        INX
        CPX #4
        BNE @s3
        STY FNLEN
@s4:    LDA #0                  ; how many
        STA CNT
        STA CNT+1
        JSR ent0
@s5:    JSR entend
        BCS @s7
        JSR entown
        BCC @s6
        INC CNT
        BNE @s6
        INC CNT+1
@s6:    JSR entnxt
        JMP @s5
@s7:    JSR pcreate
        LDX #0
@s8:    LDA s_head,X
        JSR CHROUT
        INX
        CPX #7
        BNE @s8
        LDA CNT
        JSR CHROUT
        LDA CNT+1
        JSR CHROUT
        JSR sorted
@s9:    LDY #3                  ; the kind 0 and the length, the value, the name
        LDA (SP0),Y
        TAX
        JSR CHROUT
        INY
        LDA (SP0),Y
        JSR CHROUT
        INY
        LDA (SP0),Y
        JSR CHROUT
        INY
@s10:   INY
        LDA (SP0),Y
        JSR CHROUT
        DEX
        BNE @s10
        JSR sortnx
        BCS @s9
        LDA #0
        JSR CHROUT
        JSR pclose
        JMP cmdok
s_sym:  .byte ".SYM"
s_head: .byte 0,$A0,"SYM",1,0   ; (the load address; the version, no machine)
; symrow: $C000 NAME, two in a row. C set: stopped
symrow: LDX VAL
        LDA VAL+1
        JSR pradr
        LDA #32
        JSR CHROUT
        JSR prname
        SEC
        JSR PLOT
        CPY #20
        BCS @cr
@1:     LDA #32
        JSR CHROUT
        INY
        CPY #20
        BNE @1
        CLC
        RTS
@cr:    LDA #13
        JSR CHROUT
        JSR more
        BEQ @stop
        CLC
        RTS
@stop:  SEC
        RTS
; sorted, sortnx: SP0 the source's name with the lowest value, the next one
; (equal ones: as they were given); VAL its value; C clear: no more. The
; key: the value, then the entry's place from the top
sorted: LDA #0
        LDX #3
@1:     STA KLAST,X
        DEX
        BPL @1
sortnx: LDA #$FF
        LDX #3
@2:     STA KBEST,X
        DEX
        BPL @2
        JSR ent0
@3:     JSR entend
        BCS @end
        JSR entown
        BCC @5
        SEC
        LDA #<SYMTOP
        SBC SP0
        STA KTHIS
        LDA #>SYMTOP
        SBC SP0+1
        STA KTHIS+1
        LDY #4
        LDA (SP0),Y
        STA KTHIS+2
        INY
        LDA (SP0),Y
        STA KTHIS+3
        LDX #0                  ; after the last one?
        LDY #4
        SEC
@c1:    LDA KLAST,X
        SBC KTHIS,X
        INX
        DEY
        BNE @c1
        BCS @5
        LDY #4                  ; before the best so far?
        LDX #0
        SEC
@c2:    LDA KTHIS,X
        SBC KBEST,X
        INX
        DEY
        BNE @c2
        BCS @5
        LDX #3
@4:     LDA KTHIS,X
        STA KBEST,X
        DEX
        BPL @4
@5:     JSR entnxt
        JMP @3
@end:   LDX #3
@6:     LDA KBEST,X
        STA KLAST,X
        DEX
        BPL @6
        LDA KBEST
        AND KBEST+1
        CMP #$FF
        BEQ @no
        SEC
        LDA #<SYMTOP
        SBC KBEST
        STA SP0
        LDA #>SYMTOP
        SBC KBEST+1
        STA SP0+1
        LDA KBEST+2
        STA VAL
        LDA KBEST+3
        STA VAL+1
        SEC
        RTS
@no:    CLC
        RTS

; ---------------- D's names ----------------
; prnam: the name of the address NM_ADR after an instruction: the
; source's, else the table's (TABU: looked at, whole): JSR $FFD2 ;CHROUT
prnam:  LDA #0
        STA NLEN
        JSR ent0
@1:     JSR entend
        BCS @tab
        LDY #4
        LDA (SP0),Y
        CMP NM_ADR
        BNE @2
        INY
        LDA (SP0),Y
        CMP NM_ADR+1
        BNE @2
        JSR entown
        BCC @2
        JSR entnm
        JMP @show
@2:     JSR entnxt
        JMP @1
@tab:   LDA TABU
        BEQ @r
        LDA #<TABAT
        LDX #>TABAT
        JSR nm_addr
        BCC @r
        STA CNT                 ; how far into it
        STX CNT+1
        JSR nm_kind
        STX NLEN
        LDX #0
@3:     LDA (NM_P),Y
        STA NAME,X
        INY
        INX
        CPX NLEN
        BNE @3
        LDA CNT
        ORA CNT+1
        BEQ @show
        LDA #'+'
        STA NAME,X
        INX
        LDY #6                  ; +N, decimal
@4:     LDA #'0'
        STA LCH
@5:     LDA CNT
        SEC
        SBC p10,Y
        PHA
        LDA CNT+1
        SBC p10+1,Y
        BCC @6
        STA CNT+1
        PLA
        STA CNT
        INC LCH
        BNE @5
@6:     PLA
        LDA LCH
        CMP #'0'
        BNE @7
        CPY #0                  ; (no zeros before it: X past the +)
        BEQ @7
        LDA NAME-1,X
        CMP #'+'
        BEQ @8
        LDA LCH
@7:     STA NAME,X
        INX
@8:     DEY
        DEY
        BPL @4
        STX NLEN
@show:  LDA #38                 ; at column 29, or before if it is long
        SEC
        SBC NLEN
        CMP #29
        BCC @9
        LDA #29
@9:     STA CNT
        SEC
        JSR PLOT
@10:    LDA #32
        JSR CHROUT
        INY
        CPY CNT
        BCC @10
        LDA #$3B
        JSR CHROUT
        INY
        LDX #0
@11:    CPY #39
        BCS @r
        CPX NLEN
        BEQ @r
        LDA NAME,X
        JSR CHROUT
        INX
        INY
        BNE @11
@r:     RTS
p10:    .word 1,10,100,1000

; ---------------- G ----------------
; G, G ADDRESS: the stopped program goes on (after a BRK: past it), or the
; one RUN assembled last, from its start. The stack below its first RTS
; leads to gend
c_g:    LDA #$80
        STA GOF
        JMP c_zg
gostep: LDY #0                  ; (from c_z, its W the address)
        JSR mget
        CMP #0
        BNE @1
        INC RPC
        BNE @1
        INC RPC+1
@1:     JSR pghook
        LDA DEV
        STA FA
        LDA #0
        STA PACT
        JSR zpgive
        LDX RS
        TXS
        LDA RP
        PHA
        LDX RX
        LDY RY
        LDA RA
        PLP
        JMP (RPC)
gend:   JSR pgback
        LDX qu_sp
        TXS
        JMP mready
; unstop: a stopped program given up
unstop: LDA PACT
        BEQ @r
        JSR pgback
        LDA #0
        STA PACT
@r:     RTS
