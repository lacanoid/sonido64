; ===========================================================================
; insted - the instrument editor, a first sketch (docs/INSTED.md)
;
;   INSTED ["]NAME["]     the library NAME (an .IN64 file)
;   INSTED                GM.IN64 from the drive it was loaded from
;
; Browse an instrument library (docs/SOUND.md, Instrument libraries): its
; instruments as a list at the right (number and name, the chosen one lit,
; the scroll bar in column 39), the chosen one's 16 bytes as fields at the
; left (hex, and decoded where it is short). Play: the C64's keys as a
; piano, as trackers have them (Z S X D C V G B H N J M an octave, Q 2 W 3
; E R 5 T 6 Y 7 U I the next), read from the keyboard matrix, so a key
; sounds as long as it is held; up to three notes at once, through the
; instrument engine (common/instr.inc, MIDIPLAY's). The piano keyboard on
; the screen is lit by the notes and can be clicked. Tweak: a field chosen
; (CRSR left/right, a click) changes with + and - (SHIFT: a bigger step),
; heard at the next note; SAVE writes the library back (C= + S).
;
; The keys: CRSR up/down the instrument, F3/F5 a page, HOME the first;
; CRSR left/right the field; + - change it; F1/F7 the octave; O (C= + O)
; OPEN another library (the file chooser); C= + S SAVE; RUN/STOP all notes
; off; C= + Q, the close box, QUIT quit (asking first when the library has
; changes not saved). The mouse (1351, port 1) clicks the buttons, the
; list, the fields, the scroll bar and the piano.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define INSTED_VERSION "0.01"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011              ; bit 7: the raster's bit 8
VIC_RASTER = $D012
                                ; (VIC_SPREN, $D015: ports.inc's)
VIC_MEMSETUP = $D018            ; the screen and character set's places
VIC_IRR    = $D019
VIC_IMR    = $D01A
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_PRA   = $DC00              ; (ports.inc: CIA1_PRB)
CIA1_ICR   = $DC0D
SPR_DATA   = $3C00              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a reversed space: the cell all colour
IRQ_LINE   = 251                ; below the text (PAL and NTSC)
                                ; (the SID's registers: instr.inc)

LIB      = $5000                ; the instrument library, up to LIB_END
LIB_END  = $A000                ;  (20 KB)
DRUM_CH  = $FF                  ; (instr.inc: no channel is drums here)
BI_N     = 17                   ; the built-in sounds (bi_ins)

KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_O = $B9                 ; C= + O
KEY_CBM_S = $AE                 ; C= + S
KEY_STOP  = $03                 ; RUN/STOP
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_DOWN  = $11
KEY_UP    = $91
KEY_RIGHT = $1D
KEY_LEFT  = $9D
KEY_HOME  = $13
KEY_F1    = $85
KEY_F3    = $86
KEY_F5    = $87
KEY_F7    = $88
KEY_SPLUS = $DB                 ; SHIFT + +, SHIFT + -
KEY_SMINUS = $DD

BAR_ROW  = 1                    ; the button bar
HEAD_ROW = 2                    ; the header: the instrument, the library
L_ROW    = 3                    ; the fields and the list: rows 3-17
L_ROWS   = 15
L_COL    = 22                   ; the list's text (number, name)
SB_COL   = 39                   ; the scroll bar
SB_TRACK = L_ROWS-2             ;  its track (rows 4-16)
SB_DELAY = 20                   ; frames before a held arrow repeats
SB_REP   = 3                    ;  then a step every 3 frames
F_COL    = 1                    ; a field: its name,
FV_COL   = 9                    ;  its value in hex,
FD_COL   = 13                   ;  decoded (8 characters)
F_W      = 20                   ; the fields' width (columns 1-20)
NFIELDS  = 15
F_PULSE  = 4                    ; (the one of 12 bits)
V_ROW    = 18                   ; - and +, the voices
OCT_COL  = 22                   ; OCTAVE n on the button bar
KB_ROW   = 19                   ; the piano keyboard: rows 19-21
KB_COL   = 1                    ;  38 white keys from column 1
KB_W     = 38
KB_LOW   = 36                   ;  C2 (MIDI 36) to E7 (100)
KB_HIGH  = 100
HELP_ROW = 22                   ; two rows of keys
STA_ROW  = 24
NPK      = 25                   ; the piano's keys on the C64's keyboard
KM_CBM   = 61                   ; C= in the matrix (held: no notes)

LF_FILE  = 2                    ; logical file and secondary address
LF_CMD   = 15
NAME_MAX = 16

        .segment "ZEROPAGE"     ; $22-$29: the main loop's; lent to the
ch_p:   .res 2                  ;  chooser while it runs
ch_q:   .res 2
ch_t:   .res 2
ch_c:   .res 2
cp = ch_p                       ; (puts: the text)
dp = ch_q                       ; (puts: where on the screen)
ep = ch_t                       ; (the colour RAM there)
lp = ch_t                       ; (read_file: where the next byte goes)
ip = ch_c                       ; (the library: building, names; the
                                ;  chosen instrument)

        .segment "ZPFREE": zeropage ; $FB-$FE: the engine's (instr.inc)
zt:     .res 2                  ; the instrument being played
wp:     .res 2                  ; (wt_row: the wave table's row)
rp = wp                         ; (wt_row keeps rp: MIDIPLAY's)

        .segment "LOADADDR"
        .word $0801

        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDAGKJ #T"

        .segment "CODE"

start:  tsx
        stx sp_save
        lda #<__BSS_RUN__       ; the variables 0 (the BSS holds what the
        sta cp                  ;  last program left)
        lda #>__BSS_RUN__
        sta cp+1
        ldx #>__BSS_SIZE__+1
        ldy #0
        tya
:       sta (cp),y
        iny
        bne :-
        inc cp+1
        dex
        bne :-
        tsx                     ; (sp_save was cleared)
        stx sp_save
        ldx #3                  ; the zero page we take from $FB
:       lda zt,x
        sta zp_save,x
        dex
        bpl :-
        lda VIC_BORDER
        sta old_border
        lda VIC_BG0
        sta old_bg
        lda VIC_MEMSETUP
        sta old_chars
        lda VIC_SPREN
        sta old_spren
        lda MODE
        sta old_mode
        lda COLOR
        sta old_color
        lda CINV
        sta old_cinv
        lda CINV+1
        sta old_cinv+1
        jsr take_args           ; (BUF first: nothing else has used it)
        lda FA                  ; the drive we came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta drive
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        lda #3                  ; the octave: Z is C-3
        sta octave
        ldx #NPK-1              ; no key held
        lda #$FF
:       sta pk_note,x
        dex
        bpl :-
        sta mnote
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #COL_INK            ; the ink: reversed cells
        sta VIC_BG0
        lda #0
        sta VIC_SPREN
        jsr detect_system
        jsr sid_init
        jsr lib_builtin         ; (until the library is read)
        jsr voices_reset
        jsr irq_on
        lda frame               ; a frame later: the POT values settled
:       cmp frame
        beq :-
        jsr mouse_init
        jsr draw_screen
        ldx flen                ; a name given, else GM.IN64
        beq @gm
        stx llen
:       lda fname-1,x
        sta lname-1,x
        dex
        bne :-
        beq @load
@gm:    ldx #txt_gm_len
        stx llen
:       lda txt_gm-1,x
        sta lname-1,x
        dex
        bne :-
@load:  jsr load_lib

; the main loop, once a frame: the mouse, the piano, the keys, the screen
loop:   lda frame
:       cmp frame
        beq :-
        jsr read_ports
        jsr joy_keys
        jsr kscan               ; the keyboard matrix
        jsr piano               ;  the notes from it
        jsr draw_voices
        jsr kb_update
        jsr mouse               ; a click: as its key
        bcs @key
        lda redraw              ; (the mouse chose: drawn again)
        beq :+
        jsr draw_ins
:       jsr GETIN
        beq loop
@key:   ldx #NKEYS-1
:       cmp keys,x
        beq @do
        dex
        bpl :-
        jmp loop                ; not ours (the piano's keys, the 1351's
@do:    txa                     ;  button): nothing
        asl a
        tax
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
        rts                     ; (the action returns to the loop)

keys:   .byte KEY_DOWN, KEY_UP, KEY_F5, KEY_F3, KEY_HOME
        .byte KEY_RIGHT, KEY_LEFT, '+', '-', KEY_SPLUS, KEY_SMINUS
        .byte KEY_F1, KEY_F7, 'O', KEY_CBM_O, KEY_CBM_S, KEY_STOP
        .byte KEY_CBM_Q, KEY_CLOSE
NKEYS = * - keys
key_acts:
        .word k_down-1, k_up-1, k_pgdn-1, k_pgup-1, k_home-1
        .word k_fnext-1, k_fprev-1, k_plus-1, k_minus-1, k_bplus-1, k_bminus-1
        .word k_octdn-1, k_octup-1, k_open-1, k_open-1, k_save-1, k_stop-1
        .word k_quit-1, k_quit-1

k_down: ldx cur
        inx
        cpx lib_n
        bcs k_none
        stx cur
        bcc k_list
k_up:   lda cur
        beq k_none
        dec cur
        jmp k_list
k_pgdn: lda cur
        clc
        adc #L_ROWS
        bcs :+
        cmp lib_n
        bcc :++
:       ldx lib_n
        dex
        txa
:       sta cur
        jmp k_list
k_pgup: lda cur
        sec
        sbc #L_ROWS
        bcs :+
        lda #0
:       sta cur
        jmp k_list
k_home: lda #0
        sta cur
k_list: inc follow              ; (the list follows the choice)
        jsr draw_ins
k_none: jmp loop

k_fnext:
        ldx fsel
        inx
        cpx #NFIELDS
        bcc :+
        ldx #0
:       stx fsel
        jmp k_fields
k_fprev:
        ldx fsel
        dex
        bpl :+
        ldx #NFIELDS-1
:       stx fsel
k_fields:
        jsr draw_fields
        jmp loop

k_plus: lda #0                  ; + and -: a step; SHIFT: a bigger one
        ldx #0
        beq k_chg
k_minus:
        lda #1
        ldx #0
        beq k_chg
k_bplus:
        lda #0
        ldx #1
        bne k_chg
k_bminus:
        lda #1
        ldx #1
k_chg:  sta fdir
        stx fbig
        jsr change
        jmp loop

k_octdn:
        lda octave
        beq k_none
        dec octave
        jmp k_oct
k_octup:
        lda octave
        cmp #7
        bcs k_none
        inc octave
k_oct:  jsr draw_oct
        jmp loop

k_stop: jsr halt
        lda #<txt_silent
        ldy #>txt_silent
        jsr msg
        jmp loop

k_open: jsr ask_discard
        bcc k_none
        jsr choose
        bcs @help
        ldx ch_olen             ; its name
        beq @help
        cpx #NAME_MAX+1
        bcs @long
        stx llen
:       dex
        bmi :+
        lda ch_out,x
        sta lname,x
        jmp :-
:       lda ch_drive
        sta drive
        jsr load_lib
        jmp loop
@long:  lda #<txt_name
        ldy #>txt_name
        jsr msg_e
        jmp loop
@help:  lda #<txt_help
        ldy #>txt_help
        jsr msg
        jmp loop

k_save: jsr save_lib
        jmp loop

k_quit: lda dirty
        beq :+
        lda #<txt_quitq
        ldy #>txt_quitq
        jsr ask
        bcs :+
        jmp loop
:       jmp quit

; ask_discard: carry set when the library may be replaced (no changes, or
; the user says so)
ask_discard:
        sec
        lda dirty
        beq @r
        lda #<txt_discq
        ldy #>txt_discq
        jmp ask
@r:     rts

; ask: the question at A/Y on the status line, answered with Y (carry
; set), N or RUN/STOP (carry clear); the keys let go before going on
ask:    pha
        tya
        pha
        jsr halt
        pla
        tay
        pla
        jsr msg_e
        lda #0
        sta NDX                 ; (keys typed before are not answers)
@w:     jsr GETIN
        cmp #'Y'
        beq @yes
        cmp #'N'
        beq @no
        cmp #KEY_STOP
        bne @w
@no:    jsr keys_up
        lda #<txt_help
        ldy #>txt_help
        jsr msg
        clc
        rts
@yes:   jsr keys_up
        sec
        rts

; keys_up: wait until no key is held (at most about a second), the keys
; typed forgotten
keys_up:
        ldx #0
        ldy #0
@k:     lda #0
        sta CIA1_PRA
        lda CIA1_PRB
        cmp #$FF
        beq @up
        dex
        bne @k
        dey
        bne @k
@up:    lda #$7F
        sta CIA1_PRA
        lda #0
        sta NDX
        rts

; halt: every voice let go, and the piano's keys forgotten (they sound
; again when pressed again)
halt:   sei
        jsr gates_off
        cli
        ldx #NPK-1
        lda #$FF
:       sta pk_note,x
        dex
        bpl :-
        sta mnote
        rts

; ---------------------------------------------------------------------------
; Playing: the piano's keys in the keyboard matrix, notes on and off

; kscan: mat, a bit set for each key held (mat+column, bit row: as KEYS);
; the lines a joystick or the mouse in port 1 holds low with no column
; chosen are not keys. (Tests replace it with an RTS and set mat.)
kscan:  php
        sei
        lda CIA1_PRA
        pha
        lda #$FF
        sta CIA1_PRA
        lda CIA1_PRB            ; port 1's lines: 1 where free
        sta jfree
        ldx #0
        lda #$FE
@col:   sta CIA1_PRA
        pha
        lda CIA1_PRB
        eor #$FF
        and jfree
        sta mat,x
        pla
        sec
        rol a
        inx
        cpx #8
        bne @col
        pla
        sta CIA1_PRA
        plp
        rts

; piano: each of the piano's keys: pressed, its note on (the octave's);
; let go, the note it played off. With C= held (C= + Q, + O, + S) none
; sounds.
piano:  lda #KM_CBM
        jsr held
        sta pk_cbm
        ldx #NPK-1
@k:     stx pk_i
        lda pk_place,x
        jsr held
        beq @up
        lda pk_cbm
        bne @n
        ldx pk_i
        lda pk_note,x
        cmp #$FF
        bne @n                  ; (held already)
        lda octave              ; the note: (octave + 1) x 12 + the key's
        asl a
        sta pk_t
        asl a
        adc pk_t                ; (x 6)
        asl a                   ; (x 12)
        adc #12
        adc pk_i
        sta pk_note,x
        jsr note_down
        jmp @n
@up:    ldx pk_i
        lda pk_note,x
        cmp #$FF
        beq @n
        pha
        lda #$FF
        sta pk_note,x
        pla
        jsr note_up
@n:     ldx pk_i
        dex
        bpl @k
        rts

; held: Z clear when the key at matrix place A is held
held:   pha
        lsr a
        lsr a
        lsr a
        tax
        pla
        and #7
        tay
        lda mat,x
        and bits,y
        rts
bits:   .byte 1, 2, 4, 8, 16, 32, 64, 128

; the piano's keys in the matrix (column x 8 + row), a semitone each from
; C: Z S X D C V G B H N J M, then Q 2 W 3 E R 5 T 6 Y 7 U I
pk_place:
        .byte 12, 13, 23, 18, 20, 31, 26, 28, 29, 39, 34, 36
        .byte 62, 59, 9, 8, 14, 17, 16, 22, 19, 25, 24, 30, 33
        .assert * - pk_place = NPK, error, "pk_place: NPK keys"

; note_down: the note A on, with the chosen instrument: legato (it glides
; or is not restarted) on the voice held, else the voice that plays this
; note, else the one let go longest ago, else the oldest held
note_down:
        sei
        sta d1
        sta vnote
        lda #0
        sta chan
        sta vleg
        lda cur
        sta vins
        jsr ins_zt
        ldy #I_GLIDE
        lda (zt),y
        sta vgl
        ldy #I_RS
        lda (zt),y
        sta vrs
        lda vgl
        bne :+
        lda vrs
        and #$40
        beq @pick
:       ldx #2                  ; legato: the voice held
:       lda v_state,x
        cmp #1
        bne :+
        inc vleg
        bne @take
:       dex
        bpl :--
@pick:  ldx #2                  ; the voice of this note
:       lda v_state,x
        beq :+
        lda v_key,x
        cmp d1
        beq @take
:       dex
        bpl :--
        lda #0                  ; else not held: the one let go longest ago
        jsr oldest
        bpl @take
        lda #1                  ; else held: the oldest
        jsr oldest
@take:  jsr voice_take
        cli
        rts

; note_up: the note A off
note_up:
        sei
        sta d1
        lda #0
        sta chan
        jsr note_off
        cli
        rts

; ins_zt: zt = the instrument vins (p_ins + 16 x it)
ins_zt: lda vins
        ldx #0
        stx zt+1
        asl a
        rol zt+1
        asl a
        rol zt+1
        asl a
        rol zt+1
        asl a
        rol zt+1
        clc
        adc p_ins
        sta zt
        lda zt+1
        adc p_ins+1
        sta zt+1
        rts

; ---------------------------------------------------------------------------
; The instrument engine (docs/SOUND.md), shared with MIDIPLAY

        .include "instr.inc"
        rts                     ; (voices_reset's end)

; sid_init: the SID's registers 0, the volume up
sid_init:
        ldx #$18
        lda #0
:       sta SID,x
        dex
        bpl :-
        lda #$0F
        sta SID_VOL
        rts

voff:   .byte 0, 7, 14          ; the voices' registers

; ---------------------------------------------------------------------------
; The IRQ: once a frame, at IRQ_LINE: the voices, the clock, the keys

irq_on: sei
        lda #$7F                ; CIA 1's timer IRQ off: the raster drives
        sta CIA1_ICR            ;  the keyboard scan and the clock
        lda CIA1_ICR
        lda #<irq
        sta CINV
        lda #>irq
        sta CINV+1
        lda #IRQ_LINE
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$7F
        sta VIC_CTRL1
        lda #1
        sta VIC_IMR
        sta VIC_IRR
        cli
        rts

; irq_off: the KERNAL's IRQ from CIA 1's timer again
irq_off:
        sei
        lda #0
        sta VIC_IMR
        lda #$0F
        sta VIC_IRR
        lda old_cinv
        sta CINV
        lda old_cinv+1
        sta CINV+1
        lda #$81
        sta CIA1_ICR
        cli
        rts

irq:    lda #1
        sta VIC_IRR             ; acknowledged
        inc frame
        jsr voices_frame
        jsr UDTIM               ; the clock (and the STOP flag)
        lda #$FF                ; anything pressed in port 1 (the mouse's
        sta CIA1_PRA            ;  buttons, a joystick)? It would read as
        lda CIA1_PRB            ;  keys: no keyboard scan this frame
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F                ; port 1 for the POT registers
        sta CIA1_PRA
        lda CIA1_ICR
        pla                     ; as the KERNAL's IRQ ends
        tay
        pla
        tax
        pla
        rti

; ---------------------------------------------------------------------------
; Editing: the chosen field of the chosen instrument

; change: the field fsel up (fdir 0) or down (1) by its step (fbig: the
; bigger one); the library changed, heard at the next note
change: jsr cur_ip
        ldx fsel
        ldy f_off,x
        cpx #F_PULSE
        beq @pw
        lda f_small,x
        ldx fbig
        beq :+
        ldx fsel
        lda f_big,x
:       sta fstep
        lda fdir
        bne @sub
        lda (ip),y
        clc
        adc fstep
        jmp @put
@sub:   lda (ip),y
        sec
        sbc fstep
@put:   sta (ip),y
        jmp @done
@pw:    lda #$10                ; the pulse width: $10, or $100
        ldx #0
        lda fbig
        beq :+
        lda #0
        inx
        .byte $2C
:       lda #$10
        sta fstep
        stx fstep+1
        lda fdir
        bne @pdn
        lda (ip),y
        clc
        adc fstep
        sta (ip),y
        iny
        lda (ip),y
        adc fstep+1
        jmp @pend
@pdn:   lda (ip),y
        sec
        sbc fstep
        sta (ip),y
        iny
        lda (ip),y
        sbc fstep+1
@pend:  and #$0F
        sta (ip),y
@done:  lda #1
        sta dirty
        jsr draw_head
        jmp draw_fields

; the fields: the byte, the steps (+ -, SHIFT + -), how it is shown
f_off:   .byte I_AD, I_SR, I_WAVE, I_WT, I_PWL, I_PSW, I_VIB, I_VDEL
         .byte I_GLIDE, I_TRANS, I_DETUNE, I_FILT, I_CUT, I_CSW, I_RS
f_small: .byte 1, 1, $10, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
f_big:   .byte $10, $10, 2, $10, 0, $10, $10, $10, $10, 12, $10, $10, $10, $10, $40
f_dec:   .byte D_NONE, D_NONE, D_WAVE, D_OFF, D_PCT, D_SIGNED, D_VIB, D_DEC
         .byte D_OFFDEC, D_SIGNED, D_SIGNED, D_FILT, D_NONE, D_SIGNED, D_RS
f_name:  .byte "AD     SR     WAVE   W.TABLEPULSE  P.SWEEPVIBRATO"
         .byte "V.DELAYGLIDE  TRANSP.DETUNE FILTER CUTOFF C.SWEEPRESTART"
         .assert * - f_name = NFIELDS*7, error, "f_name: 7 each"
D_NONE   = 0
D_WAVE   = 1
D_OFF    = 2
D_PCT    = 3
D_SIGNED = 4
D_VIB    = 5
D_DEC    = 6
D_OFFDEC = 7
D_FILT   = 8
D_RS     = 9
dec_lo: .byte <(dc_none-1), <(dc_wave-1), <(dc_off-1), <(dc_pct-1)
        .byte <(dc_signed-1), <(dc_vib-1), <(dc_dec-1), <(dc_offdec-1)
        .byte <(dc_filt-1), <(dc_rs-1)
dec_hi: .byte >(dc_none-1), >(dc_wave-1), >(dc_off-1), >(dc_pct-1)
        .byte >(dc_signed-1), >(dc_vib-1), >(dc_dec-1), >(dc_offdec-1)
        .byte >(dc_filt-1), >(dc_rs-1)

; cur_ip: ip = the chosen instrument (p_ins + 16 x cur)
cur_ip: lda cur
        ldx #0
        stx ip+1
        asl a
        rol ip+1
        asl a
        rol ip+1
        asl a
        rol ip+1
        asl a
        rol ip+1
        clc
        adc p_ins
        sta ip
        lda ip+1
        adc p_ins+1
        sta ip+1
        rts

; ---------------------------------------------------------------------------
; The screen

; draw_screen: the paper, the title bar, the bars, the help, the piano,
; the instrument
draw_screen:
        ldx #0
:       lda #CH_BLOCK
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        lda #COL_PAPER
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne :-
        lda #COL_FRAME
        sta VIC_BORDER
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        lda #COL_TITLE_ROM
        sta COLRAM,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #COL_CLOSE          ; the close box's own colour
        sta COLRAM
        lda #CH_BLOCK
        sta SCREEN+1
        ldx #0
        ldy #2
        jsr at
        lda #<txt_title
        ldy #>txt_title
        jsr puts
        ldx #39                 ; the status line
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        lda #<bar
        ldy #>bar
        ldx #BAR_ROW
        jsr draw_bar
        lda #<bar2
        ldy #>bar2
        ldx #V_ROW
        jsr draw_bar
        ldx #HELP_ROW
        ldy #1
        jsr at
        lda #<txt_help1
        ldy #>txt_help1
        jsr puts
        ldx #HELP_ROW+1
        ldy #1
        jsr at
        lda #<txt_help2
        ldy #>txt_help2
        jsr puts
        jsr draw_oct
        jsr kb_draw
        inc follow
        jsr draw_ins
        lda msg_len             ; the message again
        beq :+
        jsr msg_draw
:       rts

; draw_bar: the text at A/Y as buttons on row X: ^K the key K (shown, in
; the key's colour), {K the key K (the next letter in the key's colour),
; ~K the key K (not shown); a space the paper, no key. The keys by column
; in bar_key (row 1) and bar_key+40 (row V_ROW)
draw_bar:
        sta cp
        sty cp+1
        ldy #0
        jsr at
        lda #0
        cpx #BAR_ROW
        beq :+
        lda #40
:       sta bko
        lda #0
        sta bi
        sta bcol
        sta key
        sta kcol
@n:     ldy bi
        lda (cp),y
        beq @rest
        inc bi
        cmp #'^'
        bne :+
        ldy bi
        lda (cp),y              ; ^X: the key X, shown next
        sta key
        lda #COL_KEY
        sta kcol
        bne @n
:       cmp #'{'
        bne :+
        lda #COL_KEY
        sta kcol
        bne @kb
:       cmp #'~'
        bne :+
@kb:    ldy bi
        lda (cp),y              ; {K, ~K: the key K, not shown
        sta key
        inc bi
        jmp @n
:       cmp #' '
        bne :+
        ldy bcol                ; between buttons: the paper, no key
        lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        lda #0
        sta key
        jsr @k
        jmp @n
:       jsr scr_rev
        ldy bcol
        sta (dp),y
        lda kcol                ; a key's letter, or the button
        bne :+
        lda #COL_BTN
:       sta (ep),y
        lda #0
        sta kcol
        jsr @k
        jmp @n
@rest:  ldy bcol                ; the rest of the row: paper
        cpy #40
        bcs @r
        lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        lda #0
        sta key
        jsr @k
        jmp @rest
@r:     rts
@k:     lda bcol                ; the key at this column
        clc
        adc bko
        tax
        lda key
        sta bar_key,x
        inc bcol
        rts

; draw_oct: OCTAVE n on the button bar (the note Z plays: C-n)
draw_oct:
        ldx #BAR_ROW
        ldy #OCT_COL
        jsr at
        lda #<txt_oct
        ldy #>txt_oct
        jsr puts
        lda octave
        ora #'0'
        jmp putc

; draw_ins: the header, the list, the fields (after the instrument, the
; library changed)
draw_ins:
        lda #0
        sta redraw
        jsr draw_head
        jsr draw_list
        jmp draw_fields

; draw_head: the chosen instrument's number and name; the library's name
; (and * when changed)
draw_head:
        ldx #HEAD_ROW
        ldy #F_COL
        jsr at
        lda cur
        jsr put3
        lda #CH_BLOCK
        jsr putc
        lda cur
        jsr put_name
        ldx #HEAD_ROW
        ldy #L_COL
        jsr at
        ldy #SB_COL-L_COL
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
        ldy #0
:       cpy llen
        beq :+
        lda lname,y
        jsr scr_rev
        sta (dp),y
        iny
        bne :-
:       lda llen                ; built in: so named
        bne :+
        lda #<txt_builtin
        ldy #>txt_builtin
        jsr puts
:       lda dirty               ; changed: *
        beq :+
        lda #'*' | $80
        sta SCREEN+HEAD_ROW*40+SB_COL-1
:       rts

; put_name: the name of instrument A (12 characters) at dp
put_name:
        sta m1
        lda #0
        sta m1+1
        lda #12
        jsr mul8
        lda prod
        clc
        adc p_names
        sta ip
        lda prod+1
        adc p_names+1
        sta ip+1
        ldy #0
:       lda (ip),y
        sty pc_y2
        jsr putc
        ldy pc_y2
        iny
        cpy #12
        bcc :-
        rts

; draw_list: the instruments from l_top, the chosen one lit; after a key
; the chosen one on the screen (follow); the scroll bar
draw_list:
        lda follow
        beq @rows
        lda #0
        sta follow
        lda cur
        cmp l_top
        bcs :+
        sta l_top
:       sec
        sbc l_top
        cmp #L_ROWS
        bcc @rows
        lda cur
        sec
        sbc #L_ROWS-1
        sta l_top
@rows:  lda #0
        sta li
@row:   lda li
        clc
        adc #L_ROW
        tax
        ldy #L_COL
        jsr at
        ldx #COL_PAPER
        lda li
        clc
        adc l_top
        cmp cur
        bne :+
        ldx #COL_SEL
:       txa
        ldy #SB_COL-L_COL-1     ; the row's colour (to the scroll bar)
:       sta (ep),y
        dey
        bpl :-
        lda li
        clc
        adc l_top
        sta lk
        cmp lib_n
        bcs @blank
        jsr put3
        lda #CH_BLOCK
        jsr putc
        lda lk
        jsr put_name
        lda #CH_BLOCK
        jsr putc
        jmp @next
@blank: ldy #SB_COL-L_COL-1
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
@next:  inc li
        lda li
        cmp #L_ROWS
        bcc @row
        jmp sb_draw

; draw_fields: the chosen instrument's fields, the chosen field lit
draw_fields:
        lda #0
        sta fi
df_row: jsr cur_ip              ; (put_name moves ip)
        lda fi
        clc
        adc #L_ROW
        tax
        ldy #F_COL
        jsr at
        ldx #COL_PAPER          ; the row's colour
        lda fi
        cmp fsel
        bne :+
        ldx #COL_SEL
:       txa
        ldy #F_W-1
:       sta (ep),y
        dey
        bpl :-
        lda fi                  ; its name: 7 characters
        asl a
        asl a
        asl a
        sec
        sbc fi
        tax
        ldy #7
:       lda f_name,x
        jsr putc
        inx
        dey
        bne :-
        lda #CH_BLOCK
        jsr putc
        ldx fi                  ; the value in hex (the pulse: 3 digits)
        ldy f_off,x
        cpx #F_PULSE
        bne @byte
        iny
        lda (ip),y
        and #$0F
        ora #'0'
        cmp #'9'+1
        bcc :+
        adc #6
:       jsr putc
        dey
        lda (ip),y
        jsr put_hex
        jmp @dec
@byte:  lda (ip),y
        jsr put_hex
        lda #CH_BLOCK
        jsr putc
@dec:   lda #CH_BLOCK
        jsr putc
        ldx #7                  ; decoded, into dbuf (8 characters)
        lda #' '
:       sta dbuf,x
        dex
        bpl :-
        lda #0
        sta dbi
        ldx fi
        ldy f_off,x
        lda (ip),y
        sta dv
        iny
        lda (ip),y
        sta dv+1
        lda f_dec,x
        tax
        lda dec_hi,x
        pha
        lda dec_lo,x
        pha
        lda dv
        rts                     ; (to the decoder, A the byte; it ends at
dc_done:                        ;  dc_none)
dc_none:
        ldx #0
:       lda dbuf,x
        jsr putc
        inx
        cpx #8
        bcc :-
        inc fi
        lda fi
        cmp #NFIELDS
        bcs :+
        jmp df_row
:       rts

; the decoders: A (and dv) the byte (dv+1 the next), into dbuf

; the waveform: TRI SAW PUL NOI one, or their letters; SYN, RNG, S+R, TST
dc_wave:
        and #$F0
        bne :+
        lda #<txt_off           ; none
        ldy #>txt_off
        jsr d_str
        jmp @bits
:       ldx #3                  ; one: its name
:       cmp wv_bit,x
        beq @one
        dex
        bpl :-
        ldx #0                  ; more: their letters
:       lda dv
        and wv_bit,x
        beq :+
        lda wv_let,x
        jsr d_chr
:       inx
        cpx #4
        bcc :--
        jmp @bits
@one:   stx pc_t2               ; its name: x 3
        txa
        asl a
        adc pc_t2
        tax
        adc #3
        sta pc_t2
:       lda txt_waves,x
        jsr d_chr
        inx
        cpx pc_t2               ; (3 x + 3: past its name)
        bne :-
@bits:  lda #5                  ; then the bits: sync, ring, test
        sta dbi
        lda dv
        and #$06
        beq @test
        cmp #$06
        bne :+
        lda #<txt_sr
        ldy #>txt_sr
        jmp d_end
:       cmp #$02
        bne :+
        lda #<txt_syn
        ldy #>txt_syn
        jmp d_end
:       lda #<txt_rng
        ldy #>txt_rng
        jmp d_end
@test:  lda dv
        and #$08
        beq :+
        lda #<txt_tst
        ldy #>txt_tst
        jmp d_end
:       jmp dc_done
wv_bit: .byte $10, $20, $40, $80
wv_let: .byte "TSPN"

; OFF for 0, else ON
dc_off: cmp #0
        bne :+
d_offs: lda #<txt_off
        ldy #>txt_off
        jmp d_end
:       lda #<txt_on
        ldy #>txt_on
        jmp d_end

; the pulse width as a share: 12 bits x 100 / 4096 (%)
dc_pct: lda dv+1                ; the top 8 of 12 bits
        and #$0F
        sta m1+1
        lda dv
        lsr m1+1
        ror a
        lsr m1+1
        ror a
        lsr m1+1
        ror a
        lsr m1+1
        ror a
        sta m1
        lda #0
        sta m1+1
        lda #100
        jsr mul8
        lda prod+1              ; (/ 256)
        jsr d_num
        lda #'%'
        jsr d_chr
        jmp dc_done

; signed, in decimal: +n, -n, 0
dc_signed:
        cmp #0
        beq dc_dec
        bpl :+
        eor #$FF
        clc
        adc #1
        pha
        lda #'-'
        bne :++
:       pha
        lda #'+'
:       jsr d_chr
        pla
        ; (on)
; in decimal
dc_dec: jsr d_num
        jmp dc_done

; OFF for 0, else in decimal
dc_offdec:
        cmp #0
        beq dc_off
        bne dc_dec

; vibrato: OFF (depth 0), or D (depth) and S (speed)
dc_vib: and #$F0
        beq d_offs
        lsr a
        lsr a
        lsr a
        lsr a
        pha
        lda #'D'
        jsr d_chr
        pla
        jsr d_num
        lda #' '
        jsr d_chr
        lda #'S'
        jsr d_chr
        lda dv
        and #$0F
        jmp dc_dec

; the filter: OFF, or its modes (L B H) and R the resonance
dc_filt:
        bmi :+
        jmp d_offs
:
        ldx #0
:       lda dv
        and fl_bit,x
        beq :+
        lda fl_let,x
        .byte $2C
:       lda #'-'
        jsr d_chr
        inx
        cpx #3
        bcc :--
        lda #' '
        jsr d_chr
        lda #'R'
        jsr d_chr
        lda dv
        and #$0F
        jmp dc_dec
fl_bit: .byte $10, $20, $40
fl_let: .byte "LBH"

; restart: HR and its frames, T the test bit, L legato
dc_rs:  lda #'H'
        jsr d_chr
        lda #'R'
        jsr d_chr
        lda dv
        and #$0F
        jsr d_num
        bit dv
        bpl :+
        lda #' '
        jsr d_chr
        lda #'T'
        jsr d_chr
:       bit dv
        bvc :+
        lda #' '
        jsr d_chr
        lda #'L'
        jsr d_chr
:       jmp dc_done

; d_chr: A into dbuf (8 at most)
d_chr:  ldy dbi
        cpy #8
        bcs :+
        sta dbuf,y
        inc dbi
:       rts

; d_str: the text at A/Y into dbuf
d_str:  sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sty pc_y2
        jsr d_chr
        ldy pc_y2
        iny
        bne :-
:       rts
d_end:  jsr d_str
        jmp dc_done

; d_num: A (0-255) in decimal into dbuf, no leading zeros
d_num:  ldx #0                  ; X: digits so far (a zero once one is)
        ldy #100
        jsr @dig
        ldy #10
        jsr @dig
        ora #'0'
        jmp d_chr
@dig:   sty pc_t2
        ldy #'0'-1
        sec
:       iny
        sbc pc_t2
        bcs :-
        adc pc_t2
        pha
        cpy #'0'
        bne :+
        cpx #0
        beq @none
:       inx
        tya
        jsr d_chr
@none:  pla
        rts

; draw_voices: the three voices on V_ROW: the number in its colour, its
; note while held (C-4), else ---
draw_voices:
        ldx #0
@v:     stx vi
        lda v_col,x
        tay
        ldx #V_ROW
        jsr at
        ldx vi
        txa
        clc
        adc #'1'
        jsr scr_rev
        ldy #0
        sta (dp),y
        lda v_lit_col,x
        sta (ep),y
        inc dp
        lda #CH_BLOCK
        jsr putc
        ldx vi
        lda v_state,x
        cmp #1
        beq @note
        lda #'-'
        jsr putc
        jsr putc
        jsr putc
        jmp @nx
@note:  lda v_key,x             ; the note: C-4, F#3 (60 is C-4)
        ldx #0
:       cmp #12
        bcc :+
        sbc #12
        inx
        bne :-
:       stx voct
        asl a
        tax
        lda txt_notes,x
        jsr putc
        lda txt_notes+1,x
        jsr putc
        lda voct
        beq :+
        clc
        adc #'0'-1
        jsr putc
        jmp @nx
:       lda #'-'
        jsr putc
@nx:    ldx vi
        inx
        cpx #3
        bcc @v
        rts
v_col:  .byte 16, 23, 30        ; the voices' columns

; ---------------------------------------------------------------------------
; The scroll bar (column 39, rows 3-17, as the chooser's and Minibench's:
; docs/GUI.md): the arrows scroll a line, the track a page, both repeating
; while held; the thumb is dragged. Scrolling does not change the chosen
; instrument.

; sb_geom: sb_max (the highest top), sb_size, sb_room (where the thumb
; can move), sb_pos (its first cell in the track)
sb_geom:
        lda lib_n
        sec
        sbc #L_ROWS
        bcc @none
        beq @none
        sta sb_max
        lda #<(SB_TRACK*L_ROWS) ; the size: the track x the screen's
        sta dv                  ;  share of the list (at least 1)
        lda #>(SB_TRACK*L_ROWS)
        sta dv+1
        lda lib_n
        jsr sb_div
        bne :+
        lda #1
:       sta sb_size
        lda #SB_TRACK
        sec
        sbc sb_size
        sta sb_room
        lda #0                  ; the place: room x top / max
        sta dv
        sta dv+1
        ldx sb_room
        beq @div
:       lda dv
        clc
        adc l_top
        sta dv
        bcc :+
        inc dv+1
:       dex
        bne :--
@div:   lda sb_max
        jsr sb_div
        cmp sb_room
        bcc :+
        lda sb_room
:       sta sb_pos
        rts
@none:  lda #0
        sta sb_max
        sta sb_pos
        lda #SB_TRACK
        sta sb_size
        rts

; sb_div: A = dv / A (the answer under 256)
sb_div: sta dvd2
        ldx #0
:       lda dv
        sec
        sbc dvd2
        tay
        lda dv+1
        sbc #0
        bcc :+
        sta dv+1
        sty dv
        inx
        bne :-
:       txa
        rts

; sb_draw: the bar, when the list is longer than the screen
sb_draw:
        lda lib_n
        cmp #L_ROWS+1
        bcs :+
        ldx #L_ROWS-1           ; shorter: the column blank
@clr:   txa
        pha
        clc
        adc #L_ROW
        tax
        ldy #SB_COL
        jsr at
        ldy #0
        lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        pla
        tax
        dex
        bpl @clr
        rts
:       jsr sb_geom
        ldx #0                  ; X: the row in the list
@row:   stx li
        txa
        clc
        adc #L_ROW
        tax
        ldy #SB_COL
        jsr at
        ldx li
        lda #CH_UP
        cpx #0
        beq @put
        lda #CH_DOWN
        cpx #L_ROWS-1
        beq @put
        txa                     ; the track: the thumb where it is
        sec
        sbc #1
        sec
        sbc sb_pos
        cmp sb_size
        lda #CH_SB_TRACK
        bcs @put
        lda #CH_SB_THUMB
@put:   ldy #0
        sta (dp),y
        lda #COL_BTN
        sta (ep),y
        ldx li
        inx
        cpx #L_ROWS
        bne @row
        rts

; sb_press: the button down on the bar, Y its row in the list
sb_press:
        lda #SB_DELAY
        sta sb_r
        tya
        bne :+
        lda #1                  ; the up arrow
        bne @go
:       cpy #L_ROWS-1
        bne :+
        lda #2                  ; the down arrow
        bne @go
:       dey                     ; the track: above the thumb, below it,
        tya                     ;  on it
        sec
        sbc sb_pos
        bcs :+
        lda #3
        bne @go
:       cmp sb_size
        bcc :+
        lda #4
        bne @go
:       sta sb_grab             ; the thumb: where it was taken
        lda #5
        sta sb_m
        rts
@go:    sta sb_m
        jmp sb_step

; sb_hold: each frame while the button is held after sb_press
sb_hold:
        lda sb_m
        cmp #5
        bne :+
        jmp sb_drag
:       dec sb_r
        bne @r
        lda #SB_REP
        sta sb_r
        lda sb_m                ; the track: until the thumb is there
        cmp #3
        bcc sb_step
        jsr sb_ptr
        bcc @r
        sec
        sbc sb_pos
        ldx sb_m
        cpx #4
        beq :+
        bcs @r                  ; (3: the pointer above the thumb)
        bcc sb_step
:       bcc @r                  ; (4: below it)
        cmp sb_size
        bcs sb_step
@r:     rts

; sb_step: a step of sb_m: 1 a line up, 2 down, 3 a page up, 4 down
sb_step:
        lda l_top
        ldx sb_m
        cpx #3
        bcs @page
        cpx #1
        bne @dn
        cmp #0
        beq @r
        sec
        sbc #1
        jmp sb_set
@dn:    cmp sb_max
        bcs @r
        clc
        adc #1
        jmp sb_set
@page:  bne @pdn
        sec
        sbc #L_ROWS-1
        bcs sb_set
        lda #0
        beq sb_set
@pdn:   clc
        adc #L_ROWS-1
        bcs :+
        cmp sb_max
        bcc sb_set
:       lda sb_max
        jmp sb_set
@r:     rts

; sb_set: the list's top = A (redraw: it moved)
sb_set: cmp l_top
        beq :+
        sta l_top
        inc redraw
        jsr sb_geom
:       rts

; sb_ptr: A = the pointer's cell in the track (carry set), or carry
; clear when it is not on it
sb_ptr: lda mc_row
        sec
        sbc #L_ROW+1
        bcc @no
        cmp #SB_TRACK
        bcs @no
        sec
        rts
@no:    clc
        rts

; sb_drag: the thumb follows the pointer (as far as it goes), the list
; with it
sb_drag:
        lda mc_row              ; the thumb's first cell: the pointer's
        sec                     ;  row less where it was taken
        sbc #L_ROW+1
        bcs :+
        lda #0
:       sec
        sbc sb_grab
        bcs :+
        lda #0
:       cmp sb_room
        bcc :+
        lda sb_room
:       sta sb_tt               ; top: the cell x max / room, the nearest
        lda #0
        sta dv
        sta dv+1
        ldx sb_tt
        beq @div
:       lda dv
        clc
        adc sb_max
        sta dv
        bcc :+
        inc dv+1
:       dex
        bne :--
@div:   lda sb_room
        beq :+
        lsr a
        clc
        adc dv
        sta dv
        bcc :+
        inc dv+1
:       lda sb_room
        beq :+
        jsr sb_div
        cmp sb_max
        bcc :++
:       lda sb_max
:       jmp sb_set

; ---------------------------------------------------------------------------
; The piano keyboard: 38 white keys, C2-E7, a column each, rows KB_ROW to
; +2 (as MIDIPLAY's). The black keys in the top two rows, in the right
; half of the cell of the white key below them (CH_HALF_INK_R: the white
; key's top the left half). A held note lights its key in its voice's
; colour: a white key its cells' paper, a black key the right half of its
; cells (CH_HALF_INK_L, the left half then ink).

; kb_draw: the keyboard, nothing lit
kb_draw:
        ldx #2
        lda #$FF
:       sta kb_lit,x
        dex
        bpl :-
        ldx #KB_W-1
:       stx kb_c
        jsr kb_column
        ldx kb_c
        dex
        bpl :-
        rts

; kb_update: each voice's lit key as its held note now (only what
; changed drawn again)
kb_update:
        ldx #2
@v:     stx kb_v
        lda #$FF                ; held: its key (in the range)
        ldy v_state,x
        cpy #1
        bne :+
        lda v_key,x
        cmp #KB_LOW
        bcc :+
        cmp #KB_HIGH+1
        bcc :++
:       lda #$FF
:       cmp kb_lit,x
        beq @n
        ldy kb_lit,x            ; the old one, then the new one
        sta kb_lit,x
        tya
        jsr kb_key
        ldx kb_v
        lda kb_lit,x
        jsr kb_key
@n:     ldx kb_v
        dex
        bpl @v
        rts

; kb_key: the column of the key A ($FF: none) drawn again
kb_key: cmp #$FF
        beq @r
        jsr kb_pos
        jmp kb_column
@r:     rts

; kb_pos: A = a key (KB_LOW-KB_HIGH) -> X = its column (0-37), carry set
; for a black key
kb_pos: sec
        sbc #KB_LOW
        ldx #0
:       cmp #12
        bcc :+
        sbc #12
        pha
        txa
        clc
        adc #7
        tax
        pla
        jmp :-
:       tay
        txa
        clc
        adc kb_white,y
        tax
        lda kb_black,y
        lsr a
        rts

; kb_column: column X drawn as the lit keys say
kb_column:
        stx kb_c
        lda #COL_PAPER          ; the white key's colour, the black key's
        sta kb_wc
        lda #0
        sta kb_bc
        ldy #2
@v:     lda kb_lit,y
        cmp #$FF
        beq @n
        sty kb_y
        jsr kb_pos
        php
        ldy kb_y
        cpx kb_c
        bne @no
        plp
        lda v_lit_col,y
        bcs :+
        sta kb_wc
        bcc @n
:       sta kb_bc
        jmp @n
@no:    plp
@n:     dey
        bpl @v
        ldx kb_c                ; the top: a black key there?
        lda kb_col_top,x
        sta kb_t
        lda kb_wc
        sta kb_tc
        lda kb_t
        cmp #CH_HALF_INK_R
        bne :+
        lda kb_bc               ; a black key lit
        beq :+
        sta kb_tc
        lda #CH_HALF_INK_L
        sta kb_t
:       lda kb_t
        sta SCREEN+KB_ROW*40+KB_COL,x
        sta SCREEN+(KB_ROW+1)*40+KB_COL,x
        lda kb_tc
        sta COLRAM+KB_ROW*40+KB_COL,x
        sta COLRAM+(KB_ROW+1)*40+KB_COL,x
        lda #CH_EDGE_L
        sta SCREEN+(KB_ROW+2)*40+KB_COL,x
        lda kb_wc
        sta COLRAM+(KB_ROW+2)*40+KB_COL,x
        rts

; kb_hit: the key under the pointer (mc_col, mc_row on the keyboard; the
; right half of a cell from px): A = its note; carry set when none
kb_hit: lda mc_col
        sec
        sbc #KB_COL
        bcc @no
        cmp #KB_W
        bcs @no
        tax
        ldy #0                  ; Y: the octave's first note
        sta kb_t
:       lda kb_t
        cmp #7
        bcc :+
        sbc #7
        sta kb_t
        tya
        adc #12-1               ; (carry set)
        tay
        bne :-
:       sty kb_tc
        ldy kb_t                ; the white key
        lda kb_wnote,y
        clc
        adc kb_tc
        adc #KB_LOW
        sta kb_y
        lda mc_row              ; the top two rows, the right half, where
        cmp #KB_ROW+2           ;  there is a black key: it
        bcs @r
        lda kb_col_top,x
        cmp #CH_HALF_INK_R
        bne @r
        lda px
        and #4
        beq @r
        inc kb_y
@r:     lda kb_y
        cmp #KB_HIGH+1
        rts                     ; (carry: past the top)
@no:    sec
        rts

kb_white: .byte 0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6     ; a key's white key
kb_black: .byte 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0     ; 1: a black key
kb_wnote: .byte 0, 2, 4, 5, 7, 9, 11                   ; a white key's note
kb_col_top:                     ; each column's top: a black key, or none
        .repeat KB_W, i
        .if (i .mod 7) = 2 || (i .mod 7) = 6
        .byte CH_EDGE_L
        .else
        .byte CH_HALF_INK_R
        .endif
        .endrep
v_lit_col: .byte COL_SEL, COL_ON, COL_KEY  ; the voices' colours

; ---------------------------------------------------------------------------
; The mouse

; mouse: the pointer follows the mouse. A click on a button: carry set, A
; its key (on the close box KEY_CLOSE); on the list, a field, the scroll
; bar or the piano: done here (redraw set when the screen is to be drawn
; again), carry clear. A note clicked sounds until the button is let go.
mouse:  lda in_potx
        ldy mx_old
        jsr mdelta
        sty mx_old
        sta mdx
        lda in_poty
        ldy my_old
        jsr mdelta
        sty my_old
        eor #$FF
        clc
        adc #1
        sta mdy
        ora mdx
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:  lda mdx
        ldx #0
        jsr move_axis
        lda mdy
        ldx #2
        jsr move_axis
        jsr pointer_pos
@still: lda in_p1               ; the left button: pressed, let go, held
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        bne @chg
        txa                     ; held: the scroll bar, each frame
        beq @no
        lda sb_m
        beq @no
        jsr mouse_cell
        jsr sb_hold
@no:    clc
        rts
@chg:   txa
        bne @down
        sta sb_m                ; let go: the scroll bar, the note
        lda mnote
        cmp #$FF
        beq @no
        pha
        lda #$FF
        sta mnote
        pla
        jsr note_up
        clc
        rts
@down:  lda mouse_on
        beq @no
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       ldx mc_col
        cmp #BAR_ROW
        bne :+
        lda bar_key,x           ; a button (0: none)
        beq @no
        sec
        rts
:       cmp #V_ROW
        bne :+
        lda bar_key+40,x
        beq @no
        sec
        rts
:       cmp #KB_ROW
        bcc @list
        cmp #KB_ROW+3
        bcs @no
        jsr kb_hit              ; the piano
        bcs @no
        sta mnote
        jsr note_down
        clc
        rts
@list:  sec
        sbc #L_ROW
        bcc @no
        tay                     ; Y: the row in the list, the field
        cpx #SB_COL
        bne :+
        lda lib_n
        cmp #L_ROWS+1
        bcc @no
        jsr sb_press
        clc
        rts
:       cpx #L_COL
        bcc @field
        tya                     ; an instrument
        clc
        adc l_top
        cmp lib_n
        bcs @no2
        sta cur
        inc redraw
@no2:   clc
        rts
@field: cpx #F_COL
        bcc @no2
        cpx #F_COL+F_W
        bcs @no2
        sty fsel
        inc redraw
        clc
        rts

; ---------------------------------------------------------------------------
; The instrument library (docs/SOUND.md, Instrument libraries)

; load_lib: the library lname read into LIB and checked; else the
; built-in sounds
load_lib:
        jsr halt
        lda #0
        sta cur
        sta l_top
        sta dirty
        ldx llen
:       lda lname-1,x
        sta nbuf-1,x
        dex
        bne :-
        lda llen
        sta nlen
        lda #<txt_loading
        ldy #>txt_loading
        jsr msg
        lda #<LIB
        sta lp
        lda #>LIB
        sta lp+1
        lda #>LIB_END
        sta lim
        jsr read_file
        bcs @none
        jsr lib_check
        bcs @bad
        inc follow
        jsr draw_ins
        lda #<txt_libok
        ldy #>txt_libok
        jmp msg
@bad:   jsr lib_builtin
        lda #<txt_libbad
        ldy #>txt_libbad
        jmp msg_e
@none:  cmp #1                  ; too long, or the drive's answer
        beq @bad
        jsr lib_builtin
        ldy stlen               ; "62,FILE NOT FOUND,00,00: BUILT-IN SOUNDS"
        ldx #0
:       lda txt_nolib,x
        cpy #38
        bcs :+
        sta stbuf,y
        iny
        inx
        cmp #0
        bne :-
:       lda #0
        sta stbuf+38
        lda #<stbuf
        ldy #>stbuf
        jmp msg_e

; lib_check: LIB holds a library (as far as lp): the pointers set, its
; end (lib_endp), carry clear; else carry set
lib_check:
        ldx #4                  ; "IN64", version 2
:       lda LIB,x
        cmp txt_in64,x
        bne @bad0
        dex
        bpl :-
        lda LIB+6               ; b banks, k kits: 1 and more
        beq @bad0
        sta lib_b
        lda LIB+7
        beq @bad0
        sta lib_k
        lda LIB+5               ; n: 1-255
        bne :+
@bad0:  sec
        rts
:       sta lib_n
        lda #<(LIB+8)           ; the instruments
        sta p_ins
        lda #>(LIB+8)
        sta p_ins+1
        lda lib_n               ; the wave table: after 16 n bytes
        ldx #0
        stx ip+1
        asl a
        rol ip+1
        asl a
        rol ip+1
        asl a
        rol ip+1
        asl a
        rol ip+1
        clc
        adc p_ins
        sta ip
        lda ip+1
        adc p_ins+1
        sta ip+1
        jsr @inside             ; (its length byte there?)
        bcc :+
        jmp @bad
:
        ldy #0                  ; 1 + 2 w bytes
        lda (ip),y
        sta lib_w
        lda ip
        clc
        adc #1
        sta p_waves
        lda ip+1
        adc #0
        sta p_waves+1
        lda (ip),y
        asl a
        tax
        lda #0
        rol a
        tay
        txa
        sec                     ; (+1)
        adc ip
        sta ip
        tya
        adc ip+1
        sta ip+1
        ldx lib_b               ; the banks: b x 130
@bk:    lda #130
        jsr @add
        bcs @bad
        dex
        bne @bk
        ldx lib_k               ; the kits: k x 257
@kt:    inc ip+1
        lda #1
        jsr @add
        bcs @bad
        dex
        bne @kt
        lda ip                  ; the names: 12 n bytes
        sta p_names
        lda ip+1
        sta p_names+1
        lda lib_n               ; their end
        sta m1
        lda #0
        sta m1+1
        lda #12
        jsr mul8
        lda p_names
        clc
        adc prod
        sta ip
        sta lib_endp
        lda p_names+1
        adc prod+1
        sta ip+1
        sta lib_endp+1
        jsr @inside2
        bcs @bad
        clc
        rts
@bad:   sec
        rts
@add:                           ; ip += A; carry set: past the library's
        clc                     ;  room
        adc ip
        sta ip
        bcc :+
        inc ip+1
:       lda ip+1
        cmp #>LIB_END
        rts
@inside:                        ; carry clear: ip < lp (a byte there)
        lda ip
        cmp lp
        lda ip+1
        sbc lp+1
        rts
@inside2:                       ; carry clear: ip <= lp
        lda lp
        cmp ip
        lda lp+1
        sbc ip+1
        bcc :+
        clc
        rts
:       sec
        rts

; lib_builtin: the built-in library in LIB (MIDIPLAY's): a sound for each
; General MIDI family, and the drums
lib_builtin:
        jsr halt
        ldx #4
:       lda txt_in64,x
        sta LIB,x
        dex
        bpl :-
        lda #BI_N
        sta LIB+5
        lda #1                  ; a bank, a kit
        sta LIB+6
        sta LIB+7
        ldx #BI_N*8             ; the instruments (two halves)
:       lda bi_ins-1,x
        sta LIB+8-1,x
        lda bi_ins+BI_N*8-1,x
        sta LIB+8+BI_N*8-1,x
        dex
        bne :-
        lda #0
        sta BI_W                ; no wave table
        sta BI_B                ; bank 0 0
        sta BI_B+1
        sta BI_K                ; kit 0
        ldx #127                ; the maps
:       txa
        lsr a
        lsr a
        lsr a
        sta BI_B+2,x            ; a program: its family
        lda #$FF
        sta BI_K+1,x
        txa
        clc
        adc #12
        bpl :+
        lda #127
:       sta BI_K+129,x
        cpx #35                 ; GM's drums: keys 35-81
        bcc :+
        cpx #82
        bcs :+
        lda #BI_N-1
        sta BI_K+1,x
:       dex
        bpl :---
        ldx #BI_N*12            ; the names
:       lda bi_names-1,x
        sta BI_NM-1,x
        dex
        bne :-
        lda #<(BI_NM+BI_N*12)
        sta lp
        lda #>(BI_NM+BI_N*12)
        sta lp+1
        jsr lib_check           ; (the pointers)
        lda #0
        sta llen
        sta cur
        sta l_top
        sta dirty
        inc follow
        jmp draw_ins

BI_W  = LIB+8+BI_N*16           ; the built-in library: its wave table,
BI_B  = BI_W+1                  ;  its bank,
BI_K  = BI_B+130                ;  its kit,
BI_NM = BI_K+257                ;  its names

; the built-in sounds: AD, SR, waveform, wave table, pulse width (low,
; high), pulse sweep, vibrato, its delay, glide, transpose, detune,
; filter, cutoff, its sweep, restart (docs/SOUND.md)
bi_ins: .byte $09,$48,$40,0, $00,$04, 0,0,0,0, 0,0, 0,0,0, $81 ; piano
        .byte $0A,$08,$10,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; chromatic perc.
        .byte $00,$F3,$40,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; organ
        .byte $09,$28,$20,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; guitar
        .byte $06,$A6,$10,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; bass
        .byte $86,$A9,$20,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; strings
        .byte $66,$C8,$20,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; ensemble
        .byte $55,$B6,$20,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; brass
        .byte $44,$C6,$40,0, $00,$03, 0,0,0,0, 0,0, 0,0,0, $81 ; reed
        .byte $55,$C6,$10,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; pipe
        .byte $03,$D6,$40,0, $00,$05, 0,0,0,0, 0,0, 0,0,0, $81 ; synth lead
        .byte $A9,$CA,$20,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; synth pad
        .byte $5A,$8A,$20,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; synth effects
        .byte $08,$48,$40,0, $00,$02, 0,0,0,0, 0,0, 0,0,0, $81 ; ethnic
        .byte $08,$08,$10,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; percussive
        .byte $0A,$08,$80,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; sound effects
        .byte $06,$00,$80,0, $00,$08, 0,0,0,0, 0,0, 0,0,0, $81 ; drums
bi_names:
        .byte "PIANO       CHROM. PERC.ORGAN       GUITAR      "
        .byte "BASS        STRINGS     ENSEMBLE    BRASS       "
        .byte "REED        PIPE        SYNTH LEAD  SYNTH PAD   "
        .byte "SYNTH FX    ETHNIC      PERCUSSIVE  SOUND FX    "
        .byte "DRUMS       "
        .assert * - bi_names = BI_N*12, error, "bi_names: 12 each"

; save_lib: the library written back under its name (the built-in set as
; NEW.IN64): the old file scratched first, then written as a USR file;
; the drive's answers on the status line
save_lib:
        jsr halt
        lda llen                ; built in: NEW.IN64
        bne @named
        ldx #txt_new_len
        stx llen
:       lda txt_new-1,x
        sta lname-1,x
        dex
        bne :-
@named: ldx llen
:       lda lname-1,x
        sta nbuf-1,x
        dex
        bne :-
        lda llen
        sta nlen
        lda #'S'                ; "S0:NAME": scratched (62: not there)
        sta cmdbuf
        ldx #1
        ldy #0
        jsr name_at
        ldx #<cmdbuf
        ldy #>cmdbuf
        jsr SETNAM
        jsr cmd_open
        bcs @err
        jsr read_status
        bcc @open
        cmp #62
        beq @open
        jsr cmd_close
@err:   jmp status_msg
@open:  lda #1                  ; "0:NAME,U,W"
        sta try_usr
        sta wmode
        jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @kerr
        jsr read_status
        bcs @bad
        ldx #LF_FILE
        jsr CHKOUT
        bcs @kerr
        lda #<LIB
        sta lp
        lda #>LIB
        sta lp+1
@wr:    lda lp
        cmp lib_endp
        lda lp+1
        sbc lib_endp+1
        bcs @end
        ldy #0
        lda (lp),y
        jsr CHROUT
        inc lp
        bne @wr
        inc lp+1
        bne @wr
@end:   jsr close_file
        bcs @err
        lda #0
        sta dirty
        jsr draw_head
        lda #<txt_saved
        ldy #>txt_saved
        jmp msg
@kerr:  jsr read_status
@bad:   jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        jmp status_msg

; ---------------------------------------------------------------------------
; Files

; take_args: the command line (SHELL.md, Arguments): INSTED ["]NAME["]
; -> fname, flen (0: none)
take_args:
        lda #0
        sta flen
        lda BUF                 ; run from BASIC: none
        bmi @r
        ldy COUNT
:       lda BUF,y               ; spaces
        cmp #' '
        bne :+
        iny
        bne :-
:       ldx #0
        cmp #'"'
        bne @plain
        iny
:       lda BUF,y               ; "NAME"
        beq @got
        cmp #'"'
        beq @got
        jsr @add
        iny
        bne :-
@plain: lda BUF,y               ; NAME up to a space or a comma
        beq @got
        cmp #' '
        beq @got
        cmp #','
        beq @got
        jsr @add
        iny
        bne @plain
@got:   stx flen
@r:     rts
@add:   cpx #NAME_MAX
        bcs :+
        sta fname,x
        inx
:       rts

; choose: the file chooser (the notes let go: it has its own IRQ); carry
; set: cancelled. The screen drawn again
choose: jsr halt
        jsr irq_off
        lda drive
        sta ch_drive
        jsr chooser
        php
        lda VIC_MEMSETUP        ; (the ROM font, as before)
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        jsr irq_on              ; ours again (it put back the CIA's)
        lda frame
:       cmp frame
        beq :-
        jsr mouse_init
        lda #0
        sta mb_prev
        sta sb_m
        jsr draw_screen
        plp
        rts

; read_file: the file nbuf (nlen) read from lp up to the page lim; carry
; clear: read, lp past its end. Carry set: A = 0 the drive's error
; (stbuf), 1 too long
read_file:
        lda #0
        sta wmode
        jsr SETNAM              ; the command channel
        jsr cmd_open
        bcc :+
        lda #0
        rts
:       lda #0                  ; as named (PRG, SEQ), then as a USR file
        sta try_usr
@open:  jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @kerr
        jsr read_status         ; there? (62: not found)
        bcc @found
        cmp #64                 ; 64, FILE TYPE MISMATCH: USR
        bne @bad
        lda try_usr
        bne @bad
        inc try_usr
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jmp @open
@found: ldx #LF_FILE
        jsr CHKIN
        bcs @kerr
@rd:    lda lp+1                ; full: too long
        cmp lim
        beq @long
        jsr CHRIN
        ldy #0
        sta (lp),y
        inc lp
        bne :+
        inc lp+1
:       jsr READST
        beq @rd
        and #$BF                ; anything but the end: an error
        bne @kerr
        jsr close_file
        lda #0
        rts                     ; (carry from close_file)
@long:  jsr close_file
        lda #1
        sec
        rts
@kerr:  jsr read_status
@bad:   jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        lda #0
        sec
        rts

; close_file: the file closed, the drive's answer read; carry set when
; it is an error
close_file:
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr read_status
        php
        jsr cmd_close
        plp
        rts

; set_name: SETNAM with "0:" (unless the name has a colon: a path), the
; name, and ",U" on the second try (",U,W" to write: wmode)
set_name:
        ldx #0
        ldy #0
        jsr name_at
        lda try_usr
        beq :+
        lda #','
        sta cmdbuf,x
        inx
        lda #'U'
        sta cmdbuf,x
        inx
        lda wmode
        beq :+
        lda #','
        sta cmdbuf,x
        inx
        lda #'W'
        sta cmdbuf,x
        inx
:       txa
        ldx #<cmdbuf
        ldy #>cmdbuf
        jmp SETNAM

; name_at: "0:" and the name (nbuf, nlen) into cmdbuf from X (with a
; colon in the name, a path: the name alone); A, X = the length
name_at:
        ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        iny
        cmp #':'
        bne :-
        ldy #0                  ; (a colon: as it is)
        beq @name
:       lda #'0'
        sta cmdbuf,x
        inx
        lda #':'
        sta cmdbuf,x
        inx
        ldy #0
@name:  cpy nlen
        beq :+
        lda nbuf,y
        sta cmdbuf,x
        inx
        iny
        bne @name
:       txa
        rts

; cmd_open: channel 15 opened (the name set before); carry set: no drive
cmd_open:
        lda #LF_CMD
        ldx drive
        ldy #15
        jsr SETLFS
        jsr OPEN
        bcs nodev
        jsr READST
        bmi nodev
        clc
        rts

cmd_close:
        jsr CLRCHN
        lda #LF_CMD
        jmp CLOSE

; read_status: the drive's status line into stbuf; A = its number,
; carry set when it is an error (20 or more; 99: no drive)
read_status:
        ldx #LF_CMD
        jsr CHKIN
        bcs nodev
        ldy #0
@rd:    sty st_y
        jsr CHRIN
        ldy st_y
        cmp #$0D
        beq @end
        cpy #38
        bcs :+
        sta stbuf,y
        iny
:       sty st_y
        jsr READST
        ldy st_y
        and #$80                ; no drive
        bne nodev
        jsr READST
        ldy st_y
        and #$40                ; the end of the line
        beq @rd
@end:   sty stlen
        jsr CLRCHN
        lda stbuf               ; "nn,..." -> nn
        and #$0F
        asl a
        sta st_y
        asl a
        asl a
        adc st_y
        sta st_y
        lda stbuf+1
        and #$0F
        adc st_y
        cmp #20
        rts
nodev:  jsr cmd_close
        ldx #txt_nodrive_len-1
:       lda txt_nodrive,x
        sta stbuf,x
        dex
        bpl :-
        lda #txt_nodrive_len
        sta stlen
        lda #99
        sec
        rts

; status_msg: the drive's status line on the status line
status_msg:
        ldy stlen
        lda #0
        sta stbuf,y
        lda #<stbuf
        ldy #>stbuf
        jmp msg_e

; ---------------------------------------------------------------------------
; Text

; mul8: prod (16 bits) = m1 (8 bits; m1+1 0) x A
mul8:   sta m2
        lda #0
        sta prod
        sta prod+1
        ldx #8
:       asl prod
        rol prod+1
        asl m2
        bcc :+
        lda prod
        clc
        adc m1
        sta prod
        bcc :+
        inc prod+1
:       dex
        bne :--
        rts

; at: dp = the screen at row X, column Y; ep its colour RAM
at:     tya
        clc
        adc row_lo,x
        sta dp
        sta ep
        lda row_hi,x
        adc #0
        sta dp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta ep+1
        rts

; puts: the text at A/Y ($00 at its end) at dp, reversed; dp moves on
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        jsr putc
        inc cp
        bne :-
        inc cp+1
        bne :-
:       rts

; putc: A (ASCII, or a screen code from $A0) at dp, reversed; dp moves on
putc:   cmp #$A0
        bcs :+
        jsr scr_rev
:       sty pc_y
        ldy #0
        sta (dp),y
        ldy pc_y
        inc dp
        bne :+
        inc dp+1
:       rts

; put_hex: A as two hex digits
put_hex:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @dig
        pla
        and #$0F
@dig:   ora #'0'
        cmp #'9'+1
        bcc :+
        adc #6
:       jmp putc

; put3: A (0-255) as three digits
put3:   ldx #'0'-1
        sec
:       inx
        sbc #100
        bcs :-
        adc #100
        pha
        txa
        jsr putc
        pla
        ldx #'0'-1
        sec
:       inx
        sbc #10
        bcs :-
        adc #'0'+10
        pha
        txa
        jsr putc
        pla
        jmp putc

; scr_rev: ASCII (PETSCII) to a reversed screen code
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

; msg: the text at A/Y on the status line (msg_e: as an error, in
; COL_EDIT); kept, so draw_screen draws it again
msg:    ldx #COL_BTN
        .byte $2C               ; (skips the next ldx)
msg_e:  ldx #COL_EDIT
        stx msg_col
        sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        sta msg_txt,y
        beq :+
        iny
        cpy #38
        bcc :-
        lda #0
        sta msg_txt,y
:       sty msg_len
msg_draw:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda msg_col
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #<msg_txt
        ldy #>msg_txt
        jmp puts

; ---------------------------------------------------------------------------
; Quitting; the machine

; quit: the machine as it was; back to BASIC (and the shell)
quit:   jsr keys_up             ; the keys let go (C= + Q): none typed
        jsr irq_off             ;  into the shell
        sei
        jsr sid_init            ; silent
        lda #0
        sta SID_VOL
        lda old_spren
        sta VIC_SPREN
        lda old_chars
        sta VIC_MEMSETUP
        lda old_border
        sta VIC_BORDER
        lda old_bg
        sta VIC_BG0
        lda old_mode
        sta MODE
        lda old_color
        sta COLOR
        ldx #3
:       lda zp_save,x
        sta zt,x
        dex
        bpl :-
        lda #0
        sta NDX
        sta BLNSW
        cli
        jsr CLSR
        ldx sp_save
        txs
        rts

; detect_system: ntsc = 1 on a 60 Hz machine (262 or 263 raster lines,
; as Sonido64 finds it)
detect_system:
        lda #0
        sta ntsc
@w1:    lda VIC_RASTER
        bne @w1
@w2:    lda VIC_CTRL1
        bpl @w2                 ; line 256 or more
@w3:    lda VIC_RASTER
        cmp #$20
        bcs @pal
        lda VIC_CTRL1
        bmi @w3
        inc ntsc
@pal:   rts

; ---------------------------------------------------------------------------
; Texts

txt_title:  .byte "INSTED  V", INSTED_VERSION, " ", 0
ch_t_title: .byte "INSTED  V", INSTED_VERSION, " OPEN A LIBRARY  DRIVE", 0
        .assert .strlen("INSTED  V") + .strlen(INSTED_VERSION) + 17 + 5 = 35, error, "ch_t_title: DRIVE not at 35"
bar:        .byte " ^OPEN  ~", KEY_CBM_S, "SAVE  ~", KEY_CLOSE, "QUIT  {", KEY_F1, "F1"
            .byte "          {", KEY_F7, "F7", 0
bar2:       .byte " ^-  ^+ ", 0
txt_oct:    .byte "OCTAVE ", 0
txt_help1:  .byte "CRSR SOUND, FIELD  + - CHANGE (SHIFT)", 0
txt_help2:  .byte "PLAY: Z S X D C V... Q 2 W 3 E R 5...", 0
txt_help:   .byte "CRSR, + -, F1 F7, O OPEN, C= S SAVE", 0
txt_builtin: .byte "BUILT IN", 0
txt_notes:  .byte "C-C#D-D#E-F-F#G-G#A-A#B-"
txt_waves:  .byte "TRISAWPULNOI"
txt_off:    .byte "OFF", 0
txt_on:     .byte "ON", 0
txt_syn:    .byte "SYN", 0
txt_rng:    .byte "RNG", 0
txt_sr:     .byte "S+R", 0
txt_tst:    .byte "TST", 0
txt_loading: .byte "LOADING", 0
txt_silent: .byte "ALL NOTES OFF", 0
txt_libok:  .byte "LIBRARY LOADED", 0
txt_nolib:  .byte ": BUILT IN", 0
txt_libbad: .byte "NOT AN IN64 LIBRARY: BUILT-IN SOUNDS", 0
txt_name:   .byte "NAME TOO LONG", 0
txt_saved:  .byte "SAVED", 0
txt_quitq:  .byte "CHANGES NOT SAVED: QUIT? Y/N", 0
txt_discq:  .byte "CHANGES NOT SAVED: OPEN ANOTHER? Y/N", 0
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
txt_in64:   .byte "IN64", 2
txt_gm:     .byte "GM.IN64"
txt_gm_len = * - txt_gm
txt_new:    .byte "NEW.IN64"
txt_new_len = * - txt_new

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

        .include "notes_tab.inc"
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
        .include "ports.inc"
CH_STAY = 1                     ; the drive left in the library's directory:
        .include "chooser.inc"  ;  SAVE writes it back there

        .segment "BSS"
sp_save:   .res 1
zp_save:   .res 4
old_border: .res 1
old_bg:    .res 1
old_chars: .res 1
old_spren: .res 1
old_mode:  .res 1
old_color: .res 1
old_cinv:  .res 2
drive:     .res 1
ntsc:      .res 1
frame:     .res 1               ; frames (the IRQ counts)
fname:     .res NAME_MAX        ; the argument
flen:      .res 1
lname:     .res NAME_MAX        ; the library (llen 0: built in)
llen:      .res 1
nbuf:      .res NAME_MAX        ; (read_file's name)
nlen:      .res 1
lim:       .res 1
cmdbuf:    .res NAME_MAX+8
try_usr:   .res 1
wmode:     .res 1               ; 1: set_name for writing
stbuf:     .res 40
stlen:     .res 1
st_y:      .res 1
; the library
lib_n:     .res 1
p_ins:     .res 2
lib_b:     .res 1               ; banks
lib_w:     .res 1               ; the wave table's rows
p_waves:   .res 2               ;  its first row
lib_k:     .res 1               ; kits
p_names:   .res 2
lib_endp:  .res 2               ; its end (SAVE)
dirty:     .res 1               ; 1: changed since loaded or saved
; the editor
cur:       .res 1               ; the chosen instrument
l_top:     .res 1               ; the list's first row
follow:    .res 1               ; 1: the list follows the choice
redraw:    .res 1               ; 1: the mouse changed what is shown
fsel:      .res 1               ; the chosen field
fdir:      .res 1               ; (change: 0 up, 1 down; the bigger step)
fbig:      .res 1
fstep:     .res 2
fi:        .res 1
dbuf:      .res 8               ; a field decoded
dbi:       .res 1
dv:        .res 2
octave:    .res 1               ; the octave Z plays (C-n)
; the piano
mat:       .res 8               ; the keyboard matrix (kscan)
jfree:     .res 1
pk_note:   .res NPK             ; each key's note sounding ($FF: none)
pk_i:      .res 1
pk_t:      .res 1
pk_cbm:    .res 1
mnote:     .res 1               ; the note the mouse holds ($FF: none)
; the engine's (instr.inc)
chan:      .res 1
d1:        .res 1
        instr_vars
; the main loop's
m1:        .res 2
m2:        .res 1
prod:      .res 2
pc_y:      .res 1
pc_y2:     .res 1
pc_t2:     .res 1
vi:        .res 1
voct:      .res 1
li:        .res 1
lk:        .res 1
bi:        .res 1
bcol:      .res 1
bko:       .res 1
key:       .res 1
kcol:      .res 1
mb_prev:   .res 1
msg_col:   .res 1
msg_len:   .res 1
msg_txt:   .res 40
bar_key:   .res 80              ; the buttons' keys: row 1, then V_ROW
sb_max:    .res 1               ; the scroll bar
sb_size:   .res 1
sb_room:   .res 1
sb_pos:    .res 1
sb_m:      .res 1               ;  held: 1-4 a step, 5 the thumb dragged
sb_r:      .res 1
sb_grab:   .res 1
sb_tt:     .res 1
dvd2:      .res 1
kb_lit:    .res 3               ; each voice's key lit ($FF: none)
kb_v:      .res 1
kb_c:      .res 1
kb_y:      .res 1
kb_wc:     .res 1
kb_bc:     .res 1
kb_t:      .res 1
kb_tc:     .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
