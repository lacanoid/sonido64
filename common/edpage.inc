; edpage.inc - C= + F1, F3, F5, F7 in a listing: top, page up, page down,
; bottom (docs/GUI.md; docs/languages/EDITORS.md). One file for ca65 (CEDIT) and
; languages/asm6502.py (the languages), so: plain labels, no macros. The
; editor around it has the lines; what they are is its business:
;
;   ed_first  the first line is the one in hand; C set: no lines
;   ed_end    past the last line
;   ed_next   the next one; C set: past the last
;   ed_prev   the one before; C set: none, the first in hand
;   ed_top    the first line on the screen; C set: none there
;   ed_bot    the last one on the screen; C set: none
;   ed_full   C set: the EPN lines gone back fill 24 rows (EPN 24 will do)
;   ed_show   the line in hand printed from the cursor on, no RETURN
;   EPK, EPN  two bytes of its own; ed_show, ed_... leave them alone
;
; edpage: A = 0 top, 1 up, 2 down, 3 bottom. No line's rows are counted:
; forward, lines are printed until row 23 is reached; back, 24 lines are,
; and the screen scrolls the ones too many away. C clear at the end
edpage: STA EPK
        TAX
        BEQ epg1
        DEX
        BEQ epgu
        DEX
        BEQ epgd
epgb:   JSR ed_end
epg0:   LDA #0                  ; back 24 lines (the first: from there on)
        STA EPN
epg4:   JSR ed_prev
        BCS epg1                ; (none before: the top)
        INC EPN
        JSR ed_full
        BCC epg4
        JSR epcl
epg5:   JSR ed_show             ; they, the last one without a RETURN
        DEC EPN
        BEQ epg9
        JSR epcr
        JSR ed_next
        JMP epg5
epgu:   JSR ed_top
        BCC epg0
        BCS epgb
epgd:   JSR ed_bot
        BCS epg1
        JSR ed_next
        BCS epgb
        BCC epg2
epg1:   JSR ed_first
        BCS epg8
epg2:   JSR epcl
epg3:   JSR ed_show
        JSR ed_next
        BCS epg9
        SEC
        JSR PLOT                ; X the row
        CPX #23
        BCS epg9
        JSR epcr
        JMP epg3
epg9:   LDX #0                  ; the cursor: the top row, or the lowest
        LDA EPK                 ;  (CRSR goes on from there)
        LSR
        BEQ epg7
        BCS epg6                ; (3: the bottom page)
        LDX #24
epg7:   LDY #0
        CLC
        JSR PLOT
        CLC
        RTS
epg6:   JSR epcr                ; an empty row below the last line, to write on
epg8:   CLC
        RTS
epcl:   LDA #0                  ; a clear screen (not in quotes)
        STA QTSW
        STA INSRT
        LDA #147
        .byte $2C               ; (BIT abs: the LDA skipped)
epcr:   LDA #13
        JMP CHROUT
