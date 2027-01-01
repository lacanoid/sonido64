; ===========================================================================
; names.inc - the reader of a table of names (docs/languages/NAMES.md): C64.SYM, or a
; program's own, SYM "NAME" in MASM64. The table is wherever the program
; loaded it (LOAD with secondary address 0), in RAM.
;
;   nm_open   A/X a table: NM_P its first entry; carry set: no table there
;   nm_name   A/X a table: the name NM_NAME (NM_LEN letters, upper case)
;             looked for: carry set: NM_P its entry
;   nm_addr   A/X a table: the address NM_ADR looked for: carry set: NM_P
;             its entry, A/X how far into it (TIME+1: 1). The entry of that
;             address itself first, else the last one that reaches it
;   nm_next   NM_P the next entry
;   nm_kind   NM_P's entry: A its kind (NK_...), Z set at the table's end;
;             X the name's length, Y its place: (NM_P),Y the first letter
;   nm_size   A/X how many bytes it stands for (a word 2, a list its own)
;   The address: (NM_P),Y with Y 1 and 2
;
; The program defines NM_P (2 bytes, zero page), NM_NAME, NM_LEN and
; NM_ADR (2 bytes, anywhere) and NM_V, 5 bytes of the reader's own
; (anywhere). Written in what both assemblers take (ca65 and
; languages/asm6502.py): plain labels, no macros. 273 bytes.
; ===========================================================================

NK_NAME    = 0                  ; no more known (a program's own labels)
NK_ROUTINE = 1
NK_BYTE    = 2
NK_WORD    = 3
NK_LIST    = 4                  ; bytes, so many
NK_TEXT    = 5
NK_WRITE   = 6                  ; a byte only written: reading says nothing
NK_READ    = 7                  ; only read

nm_open: STA NM_P
        STX NM_P+1
        LDY #3
nmo1:   LDA (NM_P),Y
        CMP nmsig,Y
        BNE nmo9
        DEY
        BPL nmo1
        LDA #7                  ; (the machine and the count passed over)
        BNE nmadd
nmo9:   SEC
        RTS
nmsig:  .byte $53,$59,$4D,1     ; "SYM", version 1

nm_next: LDY #0
        LDA (NM_P),Y
        TAX
        AND #31
        CPX #$80                ; (a list or a text: 2 bytes more)
        BCC nmn1
        CPX #$C0
        BCS nmn1
        ADC #2
nmn1:   CLC
        ADC #3
nmadd:  CLC
        ADC NM_P
        STA NM_P
        BCC nmn2
        INC NM_P+1
        CLC
nmn2:   RTS

nm_kind: LDY #0
        LDA (NM_P),Y
        PHA
        AND #31
        TAX
        LDY #3
        PLA
        LSR A
        LSR A
        LSR A
        LSR A
        LSR A
        CMP #NK_LIST
        BCC nmk1
        CMP #NK_WRITE
        BCS nmk1
        LDY #5
nmk1:   CPX #0                  ; (no name: the end)
        RTS

nm_size: JSR nm_kind
        LDX #0
        CPY #5
        BNE nms1
        DEY
        LDA (NM_P),Y
        TAX
        DEY
        LDA (NM_P),Y
        RTS
nms1:   CMP #NK_WORD            ; (carry set: a word)
        BEQ nms2
        LDA #1
        RTS
nms2:   LDA #2
        RTS

nm_name: JSR nm_open
        BCS nmnno
nmnm1:  LDY #0
        LDA (NM_P),Y
        BEQ nmnno
        AND #31
        CMP NM_LEN
        BNE nmnm3
        JSR nm_kind
        LDX #0
nmnm2:  LDA (NM_P),Y
        CMP NM_NAME,X
        BNE nmnm3
        INY
        INX
        CPX NM_LEN
        BNE nmnm2
        SEC
        RTS
nmnm3:  JSR nm_next
        JMP nmnm1
nmnno:  CLC
        RTS

NM_B   = NM_V                   ; the best entry so far (high byte 0: none)
NM_E   = NM_V+2                 ; how far the address is from this one's
NM_D   = NM_V+4                 ; (a low byte)
nm_addr: JSR nm_open
        BCS nmnno
        LDA #0
        STA NM_B+1
nmad1:  JSR nm_kind
        BEQ nmad8
        LDY #1
        LDA NM_ADR
        SEC
        SBC (NM_P),Y
        STA NM_E
        INY
        LDA NM_ADR+1
        SBC (NM_P),Y
        STA NM_E+1
        BCC nmad8               ; past it (they are in order)
        ORA NM_E
        BNE nmad2
        TAX                     ; the very one
        SEC
        RTS
nmad2:  JSR nm_size
        SEC                     ; does it reach that far?
        SBC NM_E
        STA NM_D
        TXA
        SBC NM_E+1
        BCC nmad3
        ORA NM_D
        BEQ nmad3
        LDA NM_P
        STA NM_B
        LDA NM_P+1
        STA NM_B+1
nmad3:  JSR nm_next
        JMP nmad1
nmad8:  LDA NM_B+1
        BEQ nmnno
        STA NM_P+1
        LDA NM_B
        STA NM_P
        LDY #1
        LDA NM_ADR
        SEC
        SBC (NM_P),Y
        PHA
        INY
        LDA NM_ADR+1
        SBC (NM_P),Y
        TAX
        PLA
        SEC
        RTS
