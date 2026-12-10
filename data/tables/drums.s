; DRUMS.SN64: A drum kit. 12 bytes a row (docs/SPEC.md);
; made for the Sonido64 disk as examples.

fx_tab:
.byte $FF, $10, $00, $18, $80, $FD, $06, $00, $F5, $00, $00, $FF   ; 0 KICK
.byte $FF, $80, $00, $40, $00, $FF, $04, $00, $F6, $00, $00, $FF   ; 1 SNARE
.byte $FF, $80, $00, $E0, $00, $00, $01, $00, $A2, $00, $00, $FF   ; 2 HIHAT
.byte $FF, $80, $00, $E0, $00, $00, $06, $00, $F6, $00, $00, $FF   ; 3 OPENHAT
.byte $FF, $10, $00, $10, $A0, $FF, $08, $00, $F5, $00, $00, $FF   ; 4 TOMHI
.byte $FF, $10, $00, $0A, $C0, $FF, $0A, $00, $F6, $00, $00, $FF   ; 5 TOMLO
.byte $FF, $80, $00, $50, $00, $00, $09, $00, $F3, $00, $83, $FF   ; 6 CLAP
.byte $FF, $80, $00, $C0, $E0, $FF, $0A, $00, $FA, $00, $00, $FF   ; 7 CRASH
.byte $FF, $40, $00, $50, $00, $00, $01, $00, $A1, $04, $00, $FF   ; 8 RIM
.byte $FF, $40, $00, $3A, $00, $00, $06, $00, $F6, $08, $00, $FF   ; 9 COWBELL
.byte $FF, $20, $00, $03, $00, $00, $0A, $00, $F4, $00, $00, $FF   ; 10 BASS
