; made by tools/balls_tab.py: do not edit
; the ball (multicolour, 22 x 21) and the squares 0-63 (see the tool)
ball:
        .byte $00, $A8, $00
        .byte $02, $AA, $00
        .byte $0A, $AA, $80
        .byte $09, $AA, $80
        .byte $25, $6A, $A0
        .byte $25, $6A, $A0
        .byte $25, $6A, $A0
        .byte $A5, $6A, $A8
        .byte $A9, $AA, $A8
        .byte $AA, $AA, $A8
        .byte $AA, $AA, $A8
        .byte $AA, $AA, $AC
        .byte $AA, $AA, $AC
        .byte $AA, $AA, $BC
        .byte $2A, $AA, $F0
        .byte $2A, $AB, $F0
        .byte $2A, $AB, $F0
        .byte $0A, $AF, $C0
        .byte $0A, $BF, $C0
        .byte $02, $FF, $00
        .byte $00, $FC, $00
        .byte 0
sq_lo:
        .byte $00, $01, $04, $09, $10, $19, $24, $31, $40, $51, $64, $79, $90, $A9, $C4, $E1
        .byte $00, $21, $44, $69, $90, $B9, $E4, $11, $40, $71, $A4, $D9, $10, $49, $84, $C1
        .byte $00, $41, $84, $C9, $10, $59, $A4, $F1, $40, $91, $E4, $39, $90, $E9, $44, $A1
        .byte $00, $61, $C4, $29, $90, $F9, $64, $D1, $40, $B1, $24, $99, $10, $89, $04, $81
sq_hi:
        .byte $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
        .byte $01, $01, $01, $01, $01, $01, $01, $02, $02, $02, $02, $02, $03, $03, $03, $03
        .byte $04, $04, $04, $04, $05, $05, $05, $05, $06, $06, $06, $07, $07, $07, $08, $08
        .byte $09, $09, $09, $0A, $0A, $0A, $0B, $0B, $0C, $0C, $0D, $0D, $0E, $0E, $0F, $0F
