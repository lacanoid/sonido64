; ARCADE.SN64: Classic arcade game sounds. 12 bytes a row (docs/SPEC.md);
; made for the Sonido64 disk as examples.

fx_tab:
.byte $FF, $40, $BE, $41, $00, $00, $04, $00, $A6, $08, $00, $01   ; 0 COIN
.byte $FF, $40, $D6, $57, $00, $00, $0A, $00, $A6, $08, $00, $FF   ; 1 (COIN 2)
.byte $FF, $40, $00, $18, $80, $01, $0C, $00, $F4, $04, $00, $FF   ; 2 JUMP
.byte $FF, $20, $00, $90, $00, $F6, $0A, $00, $F2, $00, $00, $FF   ; 3 LASER
.byte $FF, $80, $00, $60, $00, $FA, $06, $00, $F3, $00, $00, $FF   ; 4 SHOOT
.byte $FF, $80, $00, $20, $C0, $FF, $14, $00, $F9, $00, $00, $FF   ; 5 EXPLODE
.byte $FF, $80, $00, $30, $00, $FD, $03, $00, $F1, $00, $00, $FF   ; 6 HIT
.byte $FF, $10, $00, $0C, $00, $01, $28, $00, $F4, $00, $08, $FF   ; 7 POWERUP
.byte $FF, $10, $00, $20, $00, $FE, $08, $00, $F2, $00, $00, $FF   ; 8 BOUNCE
.byte $FF, $40, $00, $2A, $00, $00, $05, $00, $C4, $08, $00, $0A   ; 9 1UP
.byte $FF, $40, $00, $35, $00, $00, $05, $00, $C4, $08, $00, $0B   ; 10 (1UP 2)
.byte $FF, $40, $00, $3F, $00, $00, $05, $00, $C4, $08, $00, $0C   ; 11 (1UP 3)
.byte $FF, $40, $00, $54, $00, $00, $0C, $00, $C6, $08, $00, $FF   ; 12 (1UP 4)
.byte $FF, $10, $00, $14, $F0, $FF, $5A, $00, $F8, $00, $00, $FF   ; 13 GAMEOVER
.byte $FF, $20, $00, $08, $00, $03, $32, $00, $F4, $00, $90, $FF   ; 14 WARP
