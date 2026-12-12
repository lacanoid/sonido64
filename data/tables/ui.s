; UI.SN64: Short sounds for menus and buttons. 12 bytes a row (docs/SPEC.md);
; made for the Sonido64 disk as examples. The rows are the abstract sounds
; (docs/GUI.md, Abstract sounds): their names in common/ultapi.inc.

fx_tab:
.byte $FF, $80, $00, $80, $00, $00, $01, $00, $A0, $00, $00, $FF   ; 0 CLICK
.byte $FF, $40, $00, $60, $00, $00, $01, $00, $80, $08, $00, $FF   ; 1 TICK
.byte $FF, $10, $00, $38, $00, $00, $03, $00, $C4, $00, $00, $FF   ; 2 SELECT
.byte $FF, $40, $00, $30, $00, $00, $03, $00, $C5, $08, $00, $04   ; 3 OK
.byte $FF, $40, $00, $48, $00, $00, $06, $00, $C5, $08, $00, $FF   ; 4 (OK 2)
.byte $FF, $40, $00, $48, $00, $00, $03, $00, $C5, $08, $00, $06   ; 5 BACK
.byte $FF, $40, $00, $30, $00, $00, $06, $00, $C5, $08, $00, $FF   ; 6 (BACK 2)
.byte $FF, $20, $00, $0A, $00, $00, $0C, $00, $F2, $00, $84, $FF   ; 7 ERROR
.byte $FF, $10, $00, $18, $00, $03, $08, $00, $F3, $00, $00, $FF   ; 8 OPEN
.byte $FF, $10, $00, $30, $00, $FD, $08, $00, $F3, $00, $00, $FF   ; 9 CLOSE
.byte $FF, $80, $00, $C0, $00, $00, $01, $00, $90, $00, $00, $FF   ; 10 KEY
.byte $FF, $40, $00, $50, $00, $00, $1E, $00, $F2, $08, $86, $FF   ; 11 ALERT
.byte $FF, $40, $00, $28, $00, $04, $05, $00, $C4, $08, $00, $FF   ; 12 ACTIVATE
.byte $FF, $40, $00, $06, $00, $00, $05, $00, $A0, $08, $00, $FF   ; 13 DENIED
.byte $FF, $10, $00, $30, $00, $06, $04, $00, $A1, $00, $00, $FF   ; 14 ON
.byte $FF, $10, $00, $48, $00, $FA, $04, $00, $A1, $00, $00, $FF   ; 15 OFF
.byte $FF, $10, $00, $30, $00, $00, $04, $00, $C4, $00, $00, $11   ; 16 DONE
.byte $FF, $10, $00, $40, $00, $00, $08, $00, $C4, $00, $00, $FF   ; 17 (DONE 2)
.byte $FF, $80, $00, $E0, $00, $00, $01, $00, $80, $00, $00, $FF   ; 18 KEYUP (a softer, higher click than KEY: the key let go)
.byte $FF, $40, $00, $38, $00, $03, $0A, $00, $C4, $08, $00, $FF   ; 19 QUESTION (rising: the program needs an answer)
