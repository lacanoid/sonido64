; ===========================================================================
; klang - the instrument editor, a first sketch (docs/KLANG.md)
;
;   KLANG ["]NAME["] [,U] [/Dn]  the library NAME (an .IN64 file), on
;                         drive n (Minibench gives it for a file on another
;                         drive than its own)
;   KLANG                GM.IN64 from the drive it was loaded from
;
; Browse an instrument library (docs/SOUND.md, Instrument libraries): its
; instruments as a list at the left (number and name, the chosen one lit,
; the scroll bar right of it, column 18), the chosen one's 16 bytes as
; fields at the right (hex, and decoded where it is short). Play: the
; C64's main keys as a piano, two octaves, as trackers have them (Z S X D
; C V G B H N J M , L . ; / and Q 2 W 3 E R 5 T 6 Y 7 U I 9 O 0 P), read
; from the keyboard matrix, so a key sounds as long as it is held; up to
; three notes at once, through the instrument engine (common/instr.inc,
; MIDIPLAY's). The piano keyboard on the screen is lit by the notes and
; can be clicked. Tweak: CRSR up/down choose a field, CRSR left/right
; change it (with C= held: a bigger step), heard at the next note. F6:
; the next page of fields: the 16 bytes, the layers (more instruments on
; voices of their own), the chains (the next instruments on the same
; voice, 0.07). Below the list, a scope for each voice (0.20,
; klang_scope.inc: KLING's trace, from the engine's state). The
; layers and the chain drawn as bands, lit by the voices sounding them;
; RETURN on a layer's or a step's sound picks it from the list (0.22,
; klang_bands.inc).
;
; The keys (none of them in the piano's rows): + - the instrument (SHIFT:
; a page), HOME the first; F1/F7 the octave; F2 (F4) TEST: a tone on each
; SID voice in turn, then each SID's filter (a second SID looked for at
; the start, as MIDIPLAY: sidfind.inc); F3 (C= + O) OPEN another library
; (the file chooser); F5 (C= + S) SAVE; RUN/STOP, F8, C= + Q, the close box
; QUIT (asking first when the library has changes not saved). The mouse
; (1351, port 1) clicks the buttons, the list, the fields, the scroll bar
; and the piano.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md), the gui64 look
CH_HALF_INK_R = $E0             ; the piano's black keys while a file loads
                                ;  (kb_plain), in the font's spare codes
CH_LAYERS = $E2                 ; a sound with layers: a stack; with a
CH_CHAIN  = $E3                 ;  chain: an arrow on (0.08, the same)
CH_HALF_INK_L = $E1             ; (not used)
        .include "glyphs.inc"

.define KLANG_VERSION "0.33"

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
SPR_DATA   = $3FC0              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a reversed space: the cell all colour
IRQ_LINE   = 251                ; below the text (PAL and NTSC)
                                ; (the SID's registers: instr.inc)

LIB      = $7800                ; the instrument library, up to LIB_END (0.27: $7800, 10 KB, GM.IN64 6280 bytes; 0.22: $7000, 12 KB; 0.21: $6B00, 13.25 KB)
LIB_END  = $A000                ;  (13.5 KB; 14.25 before the scopes, 14.75
                                ;  before the line editor, 15.5 before the
                                ;  feedback line)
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
KEY_F2    = $89
KEY_F4    = $8A
KEY_F8    = $8C
KEY_F6    = $8B
KEY_RETURN = $0D
KEY_SPLUS = $DB                 ; SHIFT + +, SHIFT + -
KEY_SMINUS = $DD

BAR_ROW  = 1                    ; the button bar
HEAD_ROW = 2                    ; the header: the instrument, the library
L_ROW    = 3                    ; the fields (rows 3-17) and the list
L_ROWS   = 12                   ;  (rows 3-14; the scopes below it, 0.20)
F_ROWS   = 15
L_COL    = 1                    ; the list's text (number, name)
SB_COL   = 18                   ; the scroll bar
SB_TRACK = L_ROWS-2             ;  its track (rows 4-13)
SB_DELAY = 20                   ; frames before a held arrow repeats
SB_REP   = 3                    ;  then a step every 3 frames
F_COL    = 20                   ; a field: its name,
FV_COL   = 28                   ;  its value in hex,
FD_COL   = 32                   ;  decoded (8 characters)
F_W      = 20                   ; the fields' width (columns 20-39)
NFIELDS  = 15                   ; the fields of the 16 bytes (page 0),
NLFIELDS = 8                    ;  of the layers (page 1: after them)
NCFIELDS = 6                    ;  of the chains (page 2: after those)
F_PULSE  = 4                    ; (the one of 12 bits)
LN_COL   = F_COL+2              ; (a layer's sound's name, the row below)
V_ROW    = 18                   ; - and +, the voices
OCT_COL  = 27                   ; OCTAVE n on the button bar
KB_ROW   = 19                   ; the piano keyboard: rows 19-21
KB_COL   = 1                    ;  38 white keys from column 1
KB_W     = 38
KB_LOW   = 36                   ;  C2 (MIDI 36) to E7 (100)
KB_HIGH  = 100
HELP_ROW = 22                   ; a row of keys
SIDS_ROW = 23                   ; the tab bar, the SIDs found (from
SIDS_COL = 28                   ;  column 28)
STA_ROW  = 24
NPK      = 34                   ; the piano's keys on the C64's keyboard
KM_CBM   = 61                   ; C= in the matrix (held: no notes)
KM_LSHIFT = 15                  ; the SHIFT keys (with C= + CRSR: which
KM_RSHIFT = 52                  ;  way)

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

        .segment "ZPSID": zeropage ; $57-$58: BASIC's floating point
sidp:   .res 2                  ;  scratch, idle: the engine's (instr.inc;
sid_at_z = sidp                 ;  sidfind.inc and the test too)

        .segment "LOADADDR"
        .word $0801

        .include "klang.r64.inc"      ; (its resource lines: an app, KLANG.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDAGKJH #TE"
        jmp start               ; (SYS comes here; then the piano's KBGLYPH)

        .segment "CODE"

start:  lda #<__BSS_RUN__       ; the variables 0 (the BSS holds what the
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
        jsr sys_init            ; (app.inc: the machine kept, given back
                                ;  by sys_quit)
        jsr take_args           ; (BUF first: nothing else has used it)
        lda FA                  ; the drive we came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta drive
        lda adrive              ; /Dn given: the library's drive
        beq :+
        sta drive
:       lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        lda #3                  ; the octave: Z is C-3
        sta octave
        lda #NFIELDS            ; the fields: page 0's, then 1's and
        sta fend                ;  2's first
        sta fsels+1
        lda #NFIELDS+NLFIELDS
        sta fsels+2
        ldx #NPK-1              ; no key held
        lda #$FF
:       sta pk_note,x
        dex
        bpl :-
        sta mnote
        lda #FONT_MEM           ; the screen at $0400, the font (chars14_mac)
        sta VIC_MEMSETUP
        lda #COL_INK            ; the ink (the font: a set bit is paper)
        sta VIC_BG0
        lda #0
        sta VIC_SPREN
        jsr detect_system
        lda app_caps            ; the SIDs (sidfind.inc, as DEEPNOTE): the
        and #CM_C128
        jsr sid_find            ;  first found after $D400 is the second
        lda #0
        tay
        ldx nsid
        dex
        beq :+
        lda sid_lo+1
        ldy sid_hi+1
:       sta sid2
        sty sid2+1
        jsr voices_setup        ; the engine: 3 voices, or 6 on two SIDs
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
        jsr mouse_get
        jsr joy_keys
        jsr kscan               ; the keyboard matrix
        jsr piano               ;  the notes from it
        jsr draw_voices
        jsr kb_update
        jsr sc_tick             ; the scopes (0.20)
        jsr bd_tick             ; the bands lit by the voices (0.22)
        jsr mouse               ; a click: as its key
        bcs @key
        lda redraw              ; (the mouse chose: drawn again)
        beq :+
        jsr draw_ins
:       jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
@key:   ldx pick            ; picking a sound (0.22): its keys
        beq kdisp
        jmp pk_key
kdisp:  ldx #NKEYS-1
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

keys:   .byte '+', '-', KEY_SPLUS, KEY_SMINUS, KEY_HOME
        .byte KEY_DOWN, KEY_UP, KEY_RIGHT, KEY_LEFT
        .byte KEY_F1, KEY_F7, KEY_F3, KEY_CBM_O, KEY_F5, KEY_CBM_S
        .byte KEY_F2, KEY_F4, KEY_STOP, KEY_F8, KEY_CBM_Q, KEY_CLOSE
        .byte KEY_F6, KEY_RETURN
NKEYS = * - keys
key_acts:
        .word k_down-1, k_up-1, k_pgdn-1, k_pgup-1, k_home-1
        .word k_fnext-1, k_fprev-1, k_plus-1, k_minus-1
        .word k_octdn-1, k_octup-1, k_open-1, k_open-1, k_save-1, k_save-1
        .word k_test-1, k_test-1, k_quit-1, k_quit-1, k_quit-1, k_quit-1
        .word k_page-1, k_pick-1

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
        cpx fend
        bcc :+
        ldx fbase
:       stx fsel
        jmp k_fields
k_fprev:
        ldx fsel
        cpx fbase
        bne :+
        ldx fend
:       dex
        stx fsel
k_fields:
        jsr draw_fields
        jmp loop


k_plus: lda #0                  ; CRSR right and left: a step; with C=
        beq k_chg               ;  held a bigger one
k_minus:
        lda #1
k_chg:  sta fdir
        lda #0
        sta fbig
        lda #KM_CBM
        jsr held
        beq @go
        inc fbig                ; C= held: the KERNAL gives CRSR left for
        lda #0                  ;  both (its C= table is the SHIFT one), so
        sta fdir                ;  the direction from SHIFT in the matrix
        lda #KM_LSHIFT
        jsr held
        bne @left
        lda #KM_RSHIFT
        jsr held
        beq @go
@left:  inc fdir
@go:    jsr change
        jmp loop

k_octdn:
        lda octave
        beq k_none
        dec octave
        jmp k_oct
k_octup:
        lda octave
        cmp #7
        bcc :+
        jmp k_none
:       inc octave
k_oct:  jsr draw_oct
        jmp loop

k_test: jsr voice_test
        jmp loop

k_open: jsr ask_discard
        bcs :+
        jmp k_none
:       jsr choose
        bcs @help
        ldx ch_olen        ; its name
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

; k_page: F6: the next page: the 16 bytes, the layers, the chains (each
; page keeps its chosen field); go_page: page X (a tab clicked)
k_page: ldx page
        inx
        cpx #3
        bcc :+
        ldx #0
:       jsr go_page
        jmp loop
go_page:
        lda fsel
        ldy page
        sta fsels,y
        stx page
        lda fsels,x
        sta fsel
        jsr set_page
        jmp draw_page

k_quit: lda dirty
        beq :+
        lda #<txt_quitq
        ldy #>txt_quitq
        jsr ask
        bcs :+
        jmp loop
:       jsr kb_plain
        jmp quit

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

; kscan: mat, a bit set for each key held (mat+column, bit row: as KEYCAPS);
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
:       lda CIA1_PRB            ; (settled: two alike, as SCNKEY does; the turbo)
        cmp CIA1_PRB
        bne :-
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
        adc pk_semi,x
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

; the piano's keys in the matrix (column x 8 + row) and their semitones
; from the octave's C: Z S X D C V G B H N J M , L . ; / (C to E above),
; then Q 2 W 3 E R 5 T 6 Y 7 U I 9 O 0 P (the next octave, C to E above)
pk_place:
        .byte 12, 13, 23, 18, 20, 31, 26, 28, 29, 39, 34, 36
        .byte 47, 42, 44, 50, 55
        .byte 62, 59, 9, 8, 14, 17, 16, 22, 19, 25, 24, 30, 33
        .byte 32, 38, 35, 41
        .assert * - pk_place = NPK, error, "pk_place: NPK keys"
pk_semi:
        .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16
        .byte 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28
        .assert * - pk_semi = NPK, error, "pk_semi: NPK keys"

; note_down: the note A on, with the chosen instrument and its layers
; (instr.inc's note_play: legato on the voice held, else the voice that
; plays this note, else the one let go longest ago, else a layer's, else
; the oldest held)
note_down:
        sei
        sta d1
        sta vnote
        lda #0
        sta chan
        lda cur
        sta vins
        jsr note_play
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

; ---------------------------------------------------------------------------
; The instrument engine (docs/SOUND.md), shared with MIDIPLAY

        .include "instr.inc"
        rts                     ; (voices_reset's end)

; sid_init: the SID's registers 0, the volume up
sid_init:
        lda #$0F
        jmp sids_clear

; the SIDs (sid_find; the voice test's too)
sid_of_z = zt                   ; (sidfind.inc: a SID found)
        .pushseg                ; (HICODE: CODE is full)
        .segment "HICODE"
        .include "klang_scope.inc"      ; the scopes (0.20)
        .include "klang_bands.inc"      ; the bands, picking (0.22)
        .popseg
QUIT_HOOK  = 1                  ; (app.inc: quit_hook)
QUIT_ZP_AT = zt                 ; (zt, wp: the engine's)
QUIT_ZP_N  = 4
        .pushseg                ; the tiny preferences (common/prefs.inc:
        .segment "HICODE"       ;  sys_back's colours, the pointer's): CODE
        .include "prefs.inc"    ;  is full
        .popseg
APP_INIT_HI = 1                 ; (0.21: sys_init in HICODE, CODE full with the scopes)
APP_QUITFX = LIB                ; the TV off on quitting: 6 pages lent (past HIGH)
        .include "app.inc"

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
        lda qu_cinv
        sta CINV
        lda qu_cinv+1
        sta CINV+1
        lda #$81
        sta CIA1_ICR
        cli
        rts

irq:    lda #1
        sta VIC_IRR             ; acknowledged
        lda kb_st               ; the piano's two splits (0.31)
        bne irq_kb
        lda kb_on
        beq :+
        sta kb_st
        lda #KB_LINE-3
        sta VIC_RASTER
:       inc frame
        jsr mouse_frame         ; the mouse, the pointer (ports.inc)
        lda testing             ; (the voice test plays the SIDs itself)
        bne :+
        jsr voices_frame
:       jsr UDTIM               ; the clock (and the STOP flag)
        lda #$FF                ; anything pressed in port 1 (the mouse's
        sta CIA1_PRA            ;  buttons, a joystick)? It would read as
        lda CIA1_PRB            ;  keys: no keyboard scan this frame
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F                ; port 1 for the POT registers
        sta CIA1_PRA
        lda CIA1_ICR
irq_x:  pla                     ; as the KERNAL's IRQ ends
        tay
        pla
        tax
        pla
        rti
irq_kb: jmp kb_split

; ---------------------------------------------------------------------------
; Editing: the chosen field of the chosen instrument

; change: the field fsel up (fdir 0) or down (1) by its step (fbig: the
; bigger one); the library changed, heard at the next note. A layer's
; or a chain's field: the instrument's entry made when it has none
change: jsr fld_ipw
        bcc :+
        rts                     ; (no room for an entry)
:       ldx fsel
        ldy f_off,x
        cpx #F_PULSE
        beq @pw
        lda f_dec,x
        cmp #D_LAY
        beq @lay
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
        jmp chg_done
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
        jmp chg_done
@lay:   lda f_small,x           ; a layer's sound: $FF (none), then 0 to
        ldx fbig                ;  the last instrument, and round
        beq :+
        ldx fsel
        lda f_big,x
:       sta fstep
        lda (ip),y
        ldx fdir
        bne @ldn
        cmp #$FF
        bne :+
        lda #0
        beq @lput
:       clc
        adc fstep
        bcs @loff
        cmp lib_n
        bcc @lput
@loff:  lda #$FF
        bne @lput
@ldn:   cmp #$FF
        bne :+
        ldx lib_n
        dex
        txa
        jmp @lput
:       sec
        sbc fstep
        bcc @loff
@lput:  sta (ip),y
        jsr pv_play             ; (heard at once, 0.22)
chg_done:
        lda #1
        sta dirty
        lda page                ; the layers, the chains: the marks too
        beq :+
        jsr mk_flags
        jsr draw_list
        jsr draw_head
        jmp draw_page
:       jsr draw_head
        jmp draw_fields

; the fields: the byte, the steps (+ -, SHIFT + -), how it is shown
; (page 0, the 16 bytes; page 1, the layers: an entry's bytes 1-8; page
; 2, the chains: an entry's bytes 1-6)
f_off:   .byte I_AD, I_SR, I_WAVE, I_WT, I_PWL, I_PSW, I_VIB, I_VDEL
         .byte I_GLIDE, I_TRANS, I_DETUNE, I_FILT, I_CUT, I_CSW, I_RS
         .byte 0, 1, 2, 3, 4, 5, 6, 7
         .byte 0, 1, 2, 3, 4, 5
f_small: .byte 1, 1, $10, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
         .byte 1, 1, 1, 1, 1, 1, 1, 1
         .byte 1, 1, 1, 1, 1, 1
f_big:   .byte $10, $10, 2, $10, 0, $10, $10, $10, $10, 12, $10, $10, $10, $10, $40
         .byte $10, $10, 12, $10, $10, $10, 12, $10
         .byte $10, $10, $40, $10, $10, $40
f_dec:   .byte D_NONE, D_NONE, D_WAVE, D_OFF, D_PCT, D_SIGNED, D_VIB, D_DEC
         .byte D_OFFDEC, D_SIGNED, D_SIGNED, D_FILT, D_NONE, D_SIGNED, D_RS
         .byte D_LAY, D_SIGNED, D_SIGNED, D_DEC, D_LAY, D_SIGNED, D_SIGNED, D_DEC
         .byte D_LAY, D_AFTER, D_HOW, D_LAY, D_AFTER, D_HOW
f_row:   .repeat NFIELDS, i     ; its row
         .byte L_ROW+i
         .endrep
         .byte L_ROW+2, L_ROW+4, L_ROW+5, L_ROW+6  ; (the title above, the
         .byte L_ROW+7, L_ROW+9, L_ROW+10, L_ROW+11 ;  sound's band; a sound's
         .byte L_ROW+4, L_ROW+6, L_ROW+7          ;  name the row below it;
         .byte L_ROW+8, L_ROW+10, L_ROW+11        ;  the chain's parts, 0.22)
f_name:  .byte "AD     SR     WAVE   W.TABLEPULSE  P.SWEEPVIBRATO"
         .byte "V.DELAYGLIDE  TRANSP.DETUNE FILTER CUTOFF C.SWEEPRESTART"
         .byte "LAYER 1DETUNE TRANSP.DELAY  LAYER 2DETUNE TRANSP.DELAY  "
         .byte "CHAIN 1AFTER  MORPH  CHAIN 2AFTER  MORPH  "
         .assert * - f_name = (NFIELDS+NLFIELDS+NCFIELDS)*7, error, "f_name: 7 each"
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
D_LAY    = 10
D_AFTER  = 11
D_HOW    = 12
dec_lo: .byte <(dc_none-1), <(dc_wave-1), <(dc_off-1), <(dc_pct-1)
        .byte <(dc_signed-1), <(dc_vib-1), <(dc_dec-1), <(dc_offdec-1)
        .byte <(dc_filt-1), <(dc_rs-1), <(dc_lay-1), <(dc_after-1)
        .byte <(dc_how-1)
dec_hi: .byte >(dc_none-1), >(dc_wave-1), >(dc_off-1), >(dc_pct-1)
        .byte >(dc_signed-1), >(dc_vib-1), >(dc_dec-1), >(dc_offdec-1)
        .byte >(dc_filt-1), >(dc_rs-1), >(dc_lay-1), >(dc_after-1)
        .byte >(dc_how-1)

; set_page: the fields of the page: fbase, fend; the help row, the tab
; bar
set_page:
        ldx page
        lda pg_first,x
        sta fbase
        lda pg_first+1,x
        sta fend
        ldx #HELP_ROW
        ldy #1
        jsr at
        lda #<txt_help1
        ldy #>txt_help1
        ldx page
        beq :+
        lda #<txt_help2         ; (the layers, the chain: RETURN picks)
        ldy #>txt_help2
:       jsr puts
        jmp draw_tabs
        .segment "HICODE"
; draw_tabs: the tab bar (row 23, docs/GUI.md): SOUND, LAYERS, CHAIN, the
; page shown lit (a click on a tab: go_page)
draw_tabs:
        ldx #SIDS_ROW
        ldy #1
        jsr at
        lda #<txt_tabs
        ldy #>txt_tabs
        jsr puts
        ldx #2
@t:     lda tab_s,x
        sta mt
        lda #COL_BTN
        cpx page
        bne :+
        lda #COL_SEL
:       ldy tab_e,x
:       sta (ep),y
        cpy mt
        beq :+
        dey
        bpl :-
:       dex
        bpl @t
        rts
tab_s:      .byte 0, 8, 18      ; the tabs' first and last columns (from
tab_e:      .byte 6, 16, 25     ;  column 1)
        .segment "CODE"
pg_first:   .byte 0, NFIELDS, NFIELDS+NLFIELDS, NFIELDS+NLFIELDS+NCFIELDS
pg_txt_lo:  .byte <txt_lay1, <txt_lay2, <txt_chn1, <txt_chn2
pg_txt_hi:  .byte >txt_lay1, >txt_lay2, >txt_chn1, >txt_chn2
pg_tt_lo:   .byte <txt_tlay, <txt_tchn, <txt_nolay, <txt_nochn
pg_tt_hi:   .byte >txt_tlay, >txt_tchn, >txt_nolay, >txt_nochn

; draw_page: the fields' side (columns F_COL-39, rows L_ROW to +14)
; cleared, the page's fields drawn; the layers' and the chain's: a title
; (whose they are) and what they are, at the bottom
draw_page:
        ldx #L_ROW
@r:     stx fi
        ldy #F_COL-1            ; (column 19 too: the bands' strips)
        jsr at
        ldy #F_W
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        ldx fi
        inx
        cpx #L_ROW+F_ROWS
        bcc @r
        lda page                ; what the layers, the chains are: two
        beq @f                  ;  rows at the bottom; the title
        ldx #L_ROW
        ldy #F_COL
        jsr at
        ldx page
        lda pg_tt_lo-1,x
        ldy pg_tt_hi-1,x
        jsr puts
        lda cur
        jsr put3
        lda page
        asl a
        sta fi
        ldx #L_ROW+F_ROWS-2
@t:     ldy #F_COL
        jsr at
        ldx fi
        lda pg_txt_lo-2,x
        ldy pg_txt_hi-2,x
        jsr puts
        inc fi
        ldx #L_ROW+F_ROWS-1
        lda fi
        lsr a
        bcs @t
@f:     jmp draw_fields

; fld_ip: ip = the bytes the page's fields show: the chosen instrument's
; 16 (page 0), its layers' 8 (page 1: its entry's, lay_none when it has
; none) or its chain's 6 (page 2: ch_none when none). fld_ipw: the same,
; an entry made when it has none (carry set: no room)
fld_ip: lda page
        bne :+
        jmp cur_ip
:       lsr a
        bcc @ch
        jsr lay_ent
        bcc ent_ip1
        lda #<lay_none
        ldy #>lay_none
        bne @none
@ch:    jsr ch_ent
        bcc ent_ip1
        lda #<ch_none
        ldy #>ch_none
@none:  sta ip
        sty ip+1
        rts
ent_ip1:
        inc ip                  ; (its bytes after the instrument)
        bne :+
        inc ip+1
:       clc
fld_no: rts
fld_ipw:
        lda page
        bne :+
        jsr cur_ip
        clc
        rts
:       lsr a
        bcc @ch
        jsr lay_ent             ; a layer entry: at the layers' end, the
        bcc ent_ip1             ;  chains moved up to make room
        lda lib_l
        cmp #255
        bcs fld_no
        lda p_chn               ; (the chains' count: the layers' end)
        sec
        sbc #1
        sta ip
        lda p_chn+1
        sbc #0
        sta ip+1
        jsr ins_gap             ; (gsz: 9, lay_ent's)
        bcs fld_no
        lda p_chn
        clc
        adc #9
        sta p_chn
        bcc :+
        inc p_chn+1
:       ldy #8
:       lda lay_none-1,y
        sta (ip),y
        dey
        bne :-
        inc lib_l
        ldx lib_l
        lda p_lay
        ldy p_lay+1
        jmp @new
@ch:    jsr ch_ent              ; a chain entry: at the library's end
        bcc ent_ip1
        lda lib_c
        cmp #255
        bcs fld_no
        lda lib_endp
        sta ip
        lda lib_endp+1
        sta ip+1
        jsr ins_gap             ; (gsz: 7, ch_ent's)
        bcs fld_no
        ldy #6
:       lda ch_none-1,y
        sta (ip),y
        dey
        bne :-
        inc lib_c
        ldx lib_c
        lda p_chn
        ldy p_chn+1
@new:   sec                     ; the count before the entries: X
        sbc #1
        sta cp
        tya
        sbc #0
        sta cp+1
        ldy #0
        txa
        sta (cp),y
        lda cur                 ; the entry's instrument
        sta (ip),y
        jmp ent_ip1
lay_none: .byte $FF, 0, 0, 0, $FF, 0, 0, 0
ch_none:  .byte $FF, 0, 0, $FF, 0, 0

; lay_ent, ch_ent: ip = the chosen instrument's layer (chain) entry, carry
; clear; carry set: none (gsz its entries' size)
lay_ent:
        lda #9
        ldx lib_l
        ldy p_lay
        sty ip
        ldy p_lay+1
        jmp ent_find
ch_ent: lda #7
        ldx lib_c
        ldy p_chn
        sty ip
        ldy p_chn+1
ent_find:
        sta gsz
        sty ip+1
        cpx #0
        beq @no
@e:     ldy #0
        lda (ip),y
        cmp cur
        beq @yes
        lda ip
        clc
        adc gsz
        sta ip
        bcc :+
        inc ip+1
:       dex
        bne @e
@no:    sec
        rts
@yes:   clc
        rts

; ins_gap: gsz bytes made at ip: the library from there to its end moved
; up, its end (lib_endp) with it; carry set: no room (nothing moved)
ins_gap:
        lda lib_endp
        clc
        adc gsz
        tax
        lda lib_endp+1
        adc #0
        cmp #>LIB_END
        bcs @r
        pha
        lda lib_endp            ; cp: the byte moved, from the end down
        sta cp
        lda lib_endp+1
        sta cp+1
        stx lib_endp
        pla
        sta lib_endp+1
@mv:    lda cp
        cmp ip
        bne :+
        lda cp+1
        cmp ip+1
        beq @done
:       lda cp
        bne :+
        dec cp+1
:       dec cp
        ldy #0
        lda (cp),y
        ldy gsz
        sta (cp),y
        jmp @mv
@done:  clc
@r:     rts

; cur_ip: ip = the chosen instrument (p_ins + 16 x cur)
cur_ip: lda cur
ins_ip: ldx #0                  ; (ins_ip: instrument A's)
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
; The voice test (F2, F4, TEST): can each SID voice be heard?

; voice_test: a short tone on each voice in turn (SID 1's three, then the
; second SID's when there is one), each higher, the status line saying
; which; then a filter sweep on each SID; then what was found. A key or a
; click stops it; everything silent after. The engine rests meanwhile
; (testing: the IRQ leaves the SIDs alone); its voices are already those
; of every SID found (0.13).
voice_test:
        jsr halt
        jsr keys_up             ; (the key that started it let go)
        lda #1
        sta testing
        lda #$0F
        jsr sids_clear
        lda #0
        sta tv
@v:     ldx tv                  ; voice tv: a square, gate on
        jsr vsid
        lda tv_note,x
        jsr t_freq
        ldy #2
        lda #0                  ; the pulse width $800
        sta (sidp),y
        iny
        lda #8
        sta (sidp),y
        ldy #5
        lda #$09                ; AD, SR
        sta (sidp),y
        iny
        lda #$A8
        sta (sidp),y
        ldy #4
        lda #$41
        sta (sidp),y
        jsr tb_clr              ; SID n $xxxx VOICE m
        ldx tv
        lda v_chip_t,x
        jsr tb_sid
        lda #<txt_t_voice
        ldy #>txt_t_voice
        jsr tb_str
        lda tv
        cmp #3
        bcc :+
        sbc #3
:       clc
        adc #'1'
        jsr tb_c
        jsr t_msg
        lda #25                 ; half a second
        jsr t_wait
        bcs @x
        ldx tv
        jsr vsid
        ldy #4
        lda #$40                ; gate off
        sta (sidp),y
        lda #8
        jsr t_wait
        bcs @x
        inc tv
        lda tv
        cmp nvoices
        bcc @v
        bcs @fl
@x:     jmp @stop               ; (a key or a click)
@fl:    lda #0                  ; the filters: a saw on each SID's voice 1,
        sta tchip               ;  through the low pass, the cutoff rising
@f:     jsr tb_clr
        lda tchip
        jsr tb_sid
        lda #<txt_t_filt
        ldy #>txt_t_filt
        jsr tb_str
        jsr t_msg
        ldx tchip
        jsr csid
        lda #36                 ; C-2
        jsr t_freq
        ldy #5
        lda #0
        sta (sidp),y
        iny
        lda #$F0
        sta (sidp),y
        ldy #F_RES
        lda #$F1                ; resonance 15, voice 1 filtered
        sta (sidp),y
        iny
        lda #$1F                ; low pass, volume 15
        sta (sidp),y
        ldy #4
        lda #$21
        sta (sidp),y
        lda #0
        sta tcut
@s:     ldx tchip
        jsr csid
        ldy #F_CHI
        lda tcut
        sta (sidp),y
        lda #1
        jsr t_wait
        bcs @x
        lda tcut
        clc
        adc #4
        sta tcut
        bcc @s                  ; (64 frames)
        ldx tchip
        jsr csid
        ldy #4
        lda #$20
        sta (sidp),y
        lda #10
        jsr t_wait
        bcs @x
        inc tchip
        lda tchip
        cmp nchips
        bcc @f
        lda sid2+1              ; what was found
        bne :+
        lda #<txt_t_one
        ldy #>txt_t_one
        bne @m
:       jsr tb_clr
        lda #<txt_t_two
        ldy #>txt_t_two
        jsr tb_str
        ldx #0
        jsr tb_chip
        ldx #1
        jsr tb_chip
        lda #<tbuf
        ldy #>tbuf
        bne @m
@stop:  lda #<txt_t_stop
        ldy #>txt_t_stop
@m:     jsr msg
        lda #0                  ; every SID silent
        jsr sids_clear
        jsr sid_init
        jsr voices_reset
        lda #0
        sta testing
        rts

tv_note: .byte 60, 64, 67, 72, 76, 79   ; C-4 E G C-5 E G: rising

; t_freq: the frequency of note A at sidp (no detune)
t_freq: tax
        ldy #0
        lda ntsc
        bne :+
        lda nt_pal_lo,x
        sta (sidp),y
        lda nt_pal_hi,x
        jmp :++
:       lda nt_ntsc_lo,x
        sta (sidp),y
        lda nt_ntsc_hi,x
:       iny
        sta (sidp),y
        rts

; t_wait: A frames; carry set when a key or a click stopped it
t_wait: sta tw
@f:     lda frame
:       cmp frame
        beq :-
        jsr GETIN
        bne @stop
        jsr mouse_get
        lda in_p1               ; the left button pressed (not held)
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq :+
        txa
        bne @stop
:       dec tw
        bne @f
        clc
        rts
@stop:  sec
        rts

t_msg:  lda #<tbuf
        ldy #>tbuf
        jmp msg

; tbuf, a text built: tb_clr empties it, tb_c adds the character A, tb_str
; the text at A/Y, tb_sid "SID n $xxxx" (SID A: 0 the first, 1 the
; second), tb_chip " $xxxx" (SID X), tb_sids "1 $D400" or "2 $D420" (the
; second's)
tb_clr: lda #0
        sta tbi
        sta tbuf
        rts
tb_c:   ldy tbi
        sta tbuf,y
        iny
        sty tbi
        lda #0
        sta tbuf,y
        rts
tb_str: sta cp
        sty cp+1
        ldy #0
@c:     lda (cp),y
        beq @r
        sty tb_y
        jsr tb_c
        ldy tb_y
        iny
        bne @c
@r:     rts
tb_sid: pha
        lda #<txt_t_sid
        ldy #>txt_t_sid
        jsr tb_str
        pla
        tax
        clc
        adc #'1'
        jsr tb_c
tb_chip:
        lda #>SID
        ldy #<SID
        cpx #0
        beq :+
        lda sid2+1
        ldy sid2
:       sty tb_lo
        pha
        lda #' '
        jsr tb_c
        lda #'$'
        jsr tb_c
        pla
        jsr tb_hex
        lda tb_lo
tb_hex: pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @nib
        pla
        and #$0F
@nib:   cmp #10
        bcc :+
        adc #'A'-'0'-10-1       ; (carry set)
:       adc #'0'
        jmp tb_c
tb_sids:
        lda nsid                ; (how many found; the first two play)
        ora #'0'
        jsr tb_c
        ldx #0
        lda sid2+1
        beq :+
        inx
:
        jmp tb_chip

; draw_sids: the SIDs found, right of the tab bar
draw_sids:
        jsr tb_clr
        lda #<txt_l_sids
        ldy #>txt_l_sids
        jsr tb_str
        jsr tb_sids
        ldx #SIDS_ROW
        ldy #SIDS_COL
        jsr at
        lda #<tbuf
        ldy #>tbuf
        jmp puts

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
        dex                     ; (on the paper: the font's own title bar)
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        ldx #0
        ldy #2
        jsr at
        lda #<txt_title
        ldy #>txt_title
        jsr puts
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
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
        jsr set_page            ; (the help row)
        jsr draw_sids
        jsr draw_oct
        jsr kb_draw
        jsr scope_on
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
        jmp draw_page

; draw_head: the chosen instrument's number and name (and its marks:
; layers, a chain); the library's name (and * when changed)
draw_head:
        ldx #HEAD_ROW
        ldy #F_COL
        jsr at
        lda cur
        jsr put3
        lda cur
        jsr put_nm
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

; put_nm: instrument A's name between its marks: CH_LAYERS before it when
; it has layers, CH_CHAIN after it when it has a chain (else spaces)
put_nm: sta lk2
        jsr put_lm
        lda lk2
        jsr put_name
        lda lk2
        jmp put_cm

; put_lm, put_cm: instrument A's mark at dp: CH_LAYERS (put_lm) when it
; has layers, CH_CHAIN (put_cm) a chain; else a space. mark: the same,
; in A (X: 0 layers, 32 the chain); mseen counted up when it has one
put_lm: ldx #0
        .byte $2C
put_cm: ldx #32
        jsr mark
        jmp putc
mark:   stx mt
        jsr fl_at
        lda lflags,x
        and bits,y
        beq @no
        inc mseen
        lda #CH_LAYERS
        ldx mt
        beq :+
        lda #CH_CHAIN
:       rts
@no:    lda #CH_BLOCK
        rts
; fl_at: instrument A's bit in lflags (mt: 0, or 32 the chains'): X its
; byte, Y its bit (in bits)
fl_at:  pha
        and #7
        tay
        pla
        lsr a
        lsr a
        lsr a
        ora mt
        tax
        rts

        .segment "HICODE"
; mk_flags: lflags, which instruments have layers (a bit each; from
; lflags+32: a chain): an entry with a sound in it. After the library
; is read, and a layer or a chain changed
mk_flags:
        ldx #63
        lda #0
:       sta lflags,x
        dex
        bpl :-
        sta mt
        lda #9                  ; the layers: 9 bytes, the sounds at 1, 5
        ldx #5
        ldy p_lay
        sty cp
        ldy p_lay+1
        sty cp+1
        ldy lib_l
        jsr @walk
        lda #32
        sta mt
        lda #7                  ; the chains: 7 bytes, the next at 1, 4
        ldx #4
        ldy p_chn
        sty cp
        ldy p_chn+1
        sty cp+1
        ldy lib_c
@walk:  sta gsz
        stx mo2
        sty mn
        tya
        beq @r
@e:     ldy #1
        lda (cp),y
        cmp #$FF
        bne @set
        ldy mo2
        lda (cp),y
        cmp #$FF
        beq @nx
@set:   ldy #0
        lda (cp),y
        jsr fl_at
        lda lflags,x
        ora bits,y
        sta lflags,x
@nx:    lda cp
        clc
        adc gsz
        sta cp
        bcc :+
        inc cp+1
:       dec mn
        bne @e
@r:     rts
        .segment "CODE"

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
        jsr list_sel            ; (lsel: cur, or the sound picked)
        lda follow
        beq @rows
        lda #0
        sta follow
        lda lsel
        cmp l_top
        bcs :+
        sta l_top
:       sec
        sbc l_top
        cmp #L_ROWS
        bcc @rows
        lda lsel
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
        cmp lsel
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
        lda lk
        jsr put_nm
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

; draw_fields: the chosen instrument's fields (of the page), the chosen
; field lit
draw_fields:
        jsr df_all
        lda page                ; the layers, the chain: as bands (0.22)
        bne :+
        rts
:       jmp bd_draw
df_all: lda #0
        sta mseen
        lda fbase
        sta fi
df_row: jsr fld_ip              ; (put_name moves ip)
        ldx fi
        lda f_row,x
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
        ldx fi                  ; a layer's sound: its name below
        lda f_dec,x
        cmp #D_LAY
        bne @nx
        ldy f_row,x
        iny
        tya
        tax
        ldy #LN_COL-1
        jsr at
        jsr fld_ip
        ldx fi
        ldy f_off,x
        lda (ip),y
        cmp lib_n
        bcs @none
        jsr put_nm              ; (its marks: not followed, mseen)
        jmp @nx
@none:  ldy #13
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
@nx:    inc fi
        lda fi
        cmp fend
        bcs :+
        jmp df_row
:       lda page                ; the layers, the chain: none (how to add
        beq @r                  ;  them), or the sounds' own marks shown:
        ldx #L_ROW+12           ;  ignored
        ldy #F_COL
        jsr at
        ldy #F_W-1
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
        lda mseen
        bne @ign
        ldx #0
        lda page
        lsr a
        bcs :+
        ldx #32
:       lda cur
        jsr mark
        cmp #CH_BLOCK
        bne @r
        ldx page
        lda pg_tt_lo+1,x
        ldy pg_tt_hi+1,x
        jmp puts
@ign:   lda #<txt_ign
        ldy #>txt_ign
        jmp puts
@r:     rts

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

; a layer's sound: OFF ($FF, or none such), else its number
dc_lay: cmp lib_n
        bcs d_offs
        bcc dc_dec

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

; a chain's frames: WT END (0: when the wave table stops), else frames
dc_after:
        cmp #0
        bne :+
        lda #<txt_wtend
        ldy #>txt_wtend
        jmp d_end
:       jmp dc_dec

; a chain's how: ATK (bit 7: a new attack) or ENV (the envelope goes on);
; then P (bit 6: the pitch kept), or G and the glide's frames (bits 0-3)
dc_how: asl a
        lda #<txt_env
        ldy #>txt_env
        bcc :+
        lda #<txt_atk
        ldy #>txt_atk
:       jsr d_str
        bit dv
        bvc :+
        lda #<txt_kp
        ldy #>txt_kp
        jmp d_end
:       lda dv
        and #$0F
        beq :+
        pha
        lda #<txt_gl
        ldy #>txt_gl
        jsr d_str
        pla
        jmp dc_dec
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

; draw_voices: the voices on V_ROW: the number in its colour (after it
; CH_LAYERS: a layer; CH_CHAIN: a chain gone on), its note while held
; (C-4), else ---. Six (two SIDs, 0.13): closer, from column 11, the mark
; in the number's place (no room for both)
draw_voices:
        ldx #0
@v:     stx vi
        lda #CH_BLOCK           ; (a stack: a layer of a note; an arrow:
        ldy v_state,x           ;  a chain gone on)
        cpy #1
        bne @mk
        ldy v_lay,x
        bne @lay
        ldy v_cs,x
        beq @mk
        lda #CH_CHAIN
        .byte $2C
@lay:   lda #CH_LAYERS
@mk:    sta vmk
        txa
        ldy nchips              ; two SIDs: the second half of v_col
        cpy #2
        bcc :+
        adc #2                  ; (carry set: + 3)
:       tay
        lda v_col,y
        tay
        ldx #V_ROW
        jsr at
        ldx vi
        txa
        clc
        adc #'1'
        jsr scr_rev
        ldy nchips
        cpy #2
        bcc :+
        ldy vmk                 ; six: the mark, if any, for the number
        cpy #CH_BLOCK
        beq :+
        tya
:       ldy #0
        sta (dp),y
        lda v_lit_col,x
        sta (ep),y
        inc dp
        lda nchips
        cmp #2
        bcs :+
        lda vmk
        jsr putc
:       ldx vi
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
        cpx nvoices
        bcs :+
        jmp @v
:       rts

; ---------------------------------------------------------------------------
; The scroll bar (column 18, rows 3-14, as the chooser's and Minibench's:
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
; +2 (as MIDIPLAY's). Since 0.31 its rows are in the VIC's extended
; background colour mode, by two raster splits (kb_split): the white key is
; the cell's background ($D021 white, $D022-$D024 the voices' colours), the
; black key its ink (black, or the voice's colour). A black key is 6 pixels
; over the line between two white keys: 4 in its white key's cell (these
; light), 2 in the next, always black, its shaded side; the cell whose own
; black key is lit leaves them out. The characters are KLANG's own, in the
; block at $0800 (codes 0-63 are all this mode has).
KB_LINE  = 51+KB_ROW*8          ; the piano's first raster line
KB_ENDL  = KB_LINE+24           ; the line after it
.if THEME_IS_DARK
KB_WHITE = 15                   ; the white keys: light grey on the dark
.else
KB_WHITE = 1
.endif
KB_MEM   = $12                  ; $D018: the screen $0400, characters $0800

        .segment "KBGLYPH"
kbg:    .byte $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F   ; 0 a black key at the right
        .byte $CF,$CF,$CF,$CF,$CF,$CF,$CF,$CF   ; 1 and the last one's side
        .byte $C1,$C1,$C1,$C1,$C1,$C1,$C1,$C1   ; 2 only that, and the line
        .byte $0F,$0F,$0F,$0F,$0F,$0F,$07,$01   ; 3-5 the same, their ends
        .byte $CF,$CF,$CF,$CF,$CF,$CF,$87,$01
        .byte $C1,$C1,$C1,$C1,$C1,$C1,$81,$01
        .byte $01,$01,$01,$01,$01,$01,$01,$FF   ; 6 a white key's front
        .byte $FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF   ; 7 beside the piano
KBG_ = (kbg - $0800) / 8
        .assert kbg + 64 <= $0A00, lderror, "the piano's characters: codes 0-63 only"
        .segment "HICODE"

; kb_draw: the keyboard, nothing lit; the splits on
kb_draw:
        ldx vlast
        lda #$FF
:       sta kb_lit,x
        dex
        bpl :-
        ldx #2                  ; the voices' colours, for the white keys
:       lda v_lit_col,x
        sta VIC_BG0+1,x
        dex
        bpl :-
        lda kb_on               ; from the text's look: drawn just below the
        bne :+                  ;  rows, so the split comes on with them
        jsr kb_below
        sei                     ; (this frame's: its IRQ is past)
        lda #1
        sta kb_on
        sta kb_st
        lda #KB_LINE-3
        sta VIC_RASTER
        cli
:       ldx #KB_W-1
:       stx kb_c
        jsr kb_column
        ldx kb_c
        dex
        bpl :-
        ldx #2                  ; the columns beside it: the paper
:       ldy kb_side,x
        lda #<(KBG_+7)
        sta SCREEN+KB_ROW*40,y
        sta SCREEN+KB_ROW*40+39,y
        lda #COL_PAPER
        sta COLRAM+KB_ROW*40,y
        sta COLRAM+KB_ROW*40+39,y
        dex
        bpl :-
        rts
kb_side: .byte 0, 40, 80

; kb_below: wait for the frame's IRQ done (the splits past)
kb_below:
        lda frame
:       cmp frame
        beq :-
        rts

; kb_plain: the splits off, the keyboard drawn in the text's font, unlit:
; for a load, a save (the drive's routines hold the IRQ off) and the
; programs that take the IRQ
kb_plain:
        lda kb_on
        beq @r
        lda #0
        sta kb_on
        jsr kb_below
        ldx #KB_W-1
:       ldy #CH_HALF_INK_R
        lda kb_col_top,x
        cmp #2
        bne :+
        ldy #CH_EDGE_L
:       tya
        sta SCREEN+KB_ROW*40+KB_COL,x
        sta SCREEN+(KB_ROW+1)*40+KB_COL,x
        lda #CH_EDGE_L
        sta SCREEN+(KB_ROW+2)*40+KB_COL,x
        lda #COL_PAPER
        sta COLRAM+KB_ROW*40+KB_COL,x
        sta COLRAM+(KB_ROW+1)*40+KB_COL,x
        sta COLRAM+(KB_ROW+2)*40+KB_COL,x
        dex
        bpl :--
        ldx #2
:       ldy kb_side,x
        lda #CH_BLOCK
        sta SCREEN+KB_ROW*40,y
        sta SCREEN+KB_ROW*40+39,y
        dex
        bpl :-
@r:     rts

; kb_split: (the IRQ, kb_st 1 or 2) into the piano's mode in the border
; after the line above it, back into the text's after its last line. The
; IRQ comes two lines early; the three writes end in the left border
kb_split:
        cmp #2
        beq @end
        inc kb_st
        lda #KB_ENDL-3
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$7F
        ora #$40
        sta kb_m
        ldx #KB_MEM
        ldy #KB_WHITE
        lda #KB_LINE-2
        bne @wait
@end:   lda #0
        sta kb_st
        lda #IRQ_LINE
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$3F
        sta kb_m
        ldx #FONT_MEM
        ldy #COL_INK
        lda #KB_ENDL-2
@wait:
@w:     cmp VIC_RASTER
        bcs @w
        lda #7                  ; (to the end of the line)
@d:     sec
        sbc #1
        bne @d
        lda kb_m
        sta VIC_CTRL1
        stx VIC_MEMSETUP
        sty VIC_BG0
        jmp irq_x
        .assert >@w = >*, lderror, "kb_split crosses a page: its timing"

; kb_update: each voice's lit key as its held note now (only what
; changed drawn again)
kb_update:
        ldx vlast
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
        lda #0                  ; the white key's background, the black
        sta kb_wc               ;  key's colour (0: black, not lit)
        sta kb_bc
        ldy vlast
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
        bcs :+
        lda kb_ecm,y
        sta kb_wc
        bcc @n
:       lda kb_bcol,y
        sta kb_bc
        bcs @n
@no:    plp
@n:     dey
        bpl @v
        ldx kb_c
        lda kb_col_top,x
        ldy kb_bc               ; its black key lit: without the last one's
        beq :+                  ;  side
        lda #0
:       clc
        adc #<KBG_
        ora kb_wc
        sta SCREEN+KB_ROW*40+KB_COL,x
        clc
        adc #3
        sta SCREEN+(KB_ROW+1)*40+KB_COL,x
        lda #<(KBG_+6)
        ora kb_wc
        sta SCREEN+(KB_ROW+2)*40+KB_COL,x
        tya
        sta COLRAM+KB_ROW*40+KB_COL,x
        sta COLRAM+(KB_ROW+1)*40+KB_COL,x
        lda #0
        sta COLRAM+(KB_ROW+2)*40+KB_COL,x
        rts

; kb_hit: the key under the pointer (mc_col, mc_row on the keyboard; the
; place in a cell from px): A = its note; carry set when none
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
        lda mc_row              ; the top two rows: a black key's four
        cmp #KB_ROW+2           ;  pixels at the right, two at the left?
        bcs @r
        ldy kb_col_top,x
        lda px
        and #7
        cmp #4
        bcc @l
        cpy #2
        beq @r
        inc kb_y
        bne @r
@l:     cmp #2
        bcs @r
        cpy #0
        beq @r
        dec kb_y
@r:     lda kb_y
        cmp #KB_HIGH+1
        rts                     ; (carry: past the top)
@no:    sec
        rts

kb_white: .byte 0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6     ; a key's white key
kb_black: .byte 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0     ; 1: a black key
kb_wnote: .byte 0, 2, 4, 5, 7, 9, 11                   ; a white key's note
kb_col_top:                     ; each column: 0 a black key at the right,
        .repeat KB_W, i         ;  1 one at both sides, 2 at the left
        .if (i .mod 7) = 0 || (i .mod 7) = 3
        .byte 0
        .elseif (i .mod 7) = 2 || (i .mod 7) = 6
        .byte 2
        .else
        .byte 1
        .endif
        .endrep
kb_ecm:  .byte $40, $80, $C0, $40, $80, $C0     ; a voice's background
.if THEME_IS_DARK
kb_bcol: .byte COL_SEL, COL_ON, COL_VOICE3, COL_SEL, COL_ON, COL_VOICE3
.else
kb_bcol: .byte 3, 5, 6, 3, 5, 6 ; its colour on a black key: darker than on a
.endif                          ;  white one, to stand out of the white
v_lit_col: .byte COL_SEL, COL_ON, COL_VOICE3  ; the voices' colours (the
        .byte COL_SEL, COL_ON, COL_VOICE3  ;  second SID's as the first's)

        .segment "CODE"

; ---------------------------------------------------------------------------
; The mouse

; mouse: the pointer follows the mouse. A click on a button: carry set, A
; its key (on the close box KEY_CLOSE); on the list, a field, the scroll
; bar or the piano: done here (redraw set when the screen is to be drawn
; again), carry clear. A note clicked sounds until the button is let go.
mouse:  lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:
@still: jsr wheel_poll          ; (0.32) the wheel: the list, 3 rows a notch
        lda wheel               ;  (the choice stays, as with the scroll bar)
        beq :+
        lda l_top
        ldx sb_max
        jsr wheel_top
        beq :+
        jsr sb_set
:       lda in_p1               ; the left button: pressed, let go, held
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
        jsr pk_click            ; (picking: ended by a click elsewhere)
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
:       cmp #SIDS_ROW
        bne :+
        txa                     ; a tab: its page
        sec
        sbc #1
        ldx #2
@tab:   cmp tab_s,x
        bcc @tn
        cmp tab_e,x
        beq @tgo
        bcc @tgo
@tn:    dex
        bpl @tab
        bmi @nok
@tgo:   jsr go_page
@nok:   clc
        rts
:       cmp #KB_ROW
        bcc @list
        cmp #KB_ROW+3
        bcs @nok
        jsr kb_hit              ; the piano
        bcs @nok
        sta mnote
        jsr note_down
        clc
        rts
@list:  sec
        sbc #L_ROW
        bcc @nok
        tay                     ; Y: the row in the list, the field
        cpx #SB_COL
        bne :+
        cpy #L_ROWS             ; (below it: the scopes)
        bcs @nok
        lda lib_n
        cmp #L_ROWS+1
        bcc @nok
        jsr sb_press
        clc
        rts
:       cpx #F_COL
        bcs @field
        cpx #SB_COL             ; (the list: L_COL to the scroll bar)
        bcs @no2
        cpx #L_COL
        bcc @no2
        cpy #L_ROWS
        bcs @no2
        tya                     ; an instrument
        clc
        adc l_top
        cmp lib_n
        bcs @no2
        jmp list_pick           ; (cur; picking: the sound)
@no2:   clc
        rts
@field: jmp fld_click

; ---------------------------------------------------------------------------
; The instrument library (docs/SOUND.md, Instrument libraries)

; load_lib: the library lname read into LIB and checked; else the
; built-in sounds
load_lib:               ; (0.31: no splits while the drive holds IRQs off)
        jsr kb_plain
        jsr ll_load
        jmp kb_draw
ll_load:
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
        jsr mk_flags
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
        ldx #3                  ; "IN64", version 2, 3 (layers) or 4
:       lda LIB,x               ;  (chains)
        cmp txt_in64,x
        bne @bad0
        dex
        bpl :-
        lda LIB+4
        cmp #2
        bcc @bad0
        cmp #5
        bcs @bad0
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
        jsr @inside2
        bcs @bad
        lda LIB+4               ; the layers (version 3), the chains (4)
        jsr lib_layers
        bcs @bad
        lda LIB+4               ; version 2: no layers, 3: no chains: an
        cmp #3                  ;  empty section added for each (saved as
        bcs :+                  ;  version 4)
        jsr @empty
        sta p_lay
        sty p_lay+1
:       lda LIB+4
        cmp #4
        bcs @end
        jsr @empty
        sta p_chn
        sty p_chn+1
        lda #4
        sta LIB+4
@end:   lda ip                  ; the end (SAVE)
        sta lib_endp
        lda ip+1
        sta lib_endp+1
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
@empty:                         ; a count of 0 at ip, ip past it; A/Y:
        ldy #0                  ;  where its entries would be
        tya
        sta (ip),y
        inc ip
        bne :+
        inc ip+1
:       lda ip
        ldy ip+1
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
        stx BI_NM+BI_N*12       ; no layers
        lda #<(BI_NM+BI_N*12+1)
        sta lp
        lda #>(BI_NM+BI_N*12+1)
        sta lp+1
        jsr lib_check           ; (the pointers)
        lda #0
        sta llen
        sta cur
        sta l_top
        sta dirty
        jsr mk_flags
        inc follow
        jmp draw_ins

BI_W  = LIB+8+BI_N*16           ; the built-in library: its wave table,
BI_B  = BI_W+1                  ;  its bank,
BI_K  = BI_B+130                ;  its kit,
BI_NM = BI_K+257                ;  its names

        .segment "RODATA"       ; (the tables: past the sprite)
v_col:  .byte 16, 23, 30        ; the voices' columns: one SID, then
        .byte 11, 16, 21, 26, 31, 36 ;  two (draw_voices)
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
        .segment "CODE"

; save_lib: the library written back under its name (the built-in set as
; NEW.IN64): the old file scratched first, then written as a USR file;
; the drive's answers on the status line
save_lib:
        jsr kb_plain
        jsr sl_save
        jmp kb_draw
sl_save:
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

; take_args: the command line (SHELL.md, Arguments): KLANG ["]NAME["]
; [,U] [/Dn] -> fname, flen (0: none); /Dn the drive, adrive (0: none),
; as MIDIPLAY takes it
take_args:
        lda #0
        sta flen
        sta adrive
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
@sl:    lda BUF,y               ; then /Dn: the drive
        beq @r
        iny
        cmp #'/'
        bne @sl
        lda BUF,y
        cmp #'D'
        bne @sl
        iny
        ldx #0                  ; X: the number
@dig:   lda BUF,y
        sec
        sbc #'0'
        cmp #10
        bcs @dn
        sta ta_d
        txa                     ; X x 10 + the digit
        asl a
        sta ta_t
        asl a
        asl a
        clc
        adc ta_t
        adc ta_d
        tax
        iny
        bne @dig
@dn:    cpx #8                  ; 8-30
        bcc @r
        cpx #31
        bcs @r
        stx adrive
@r:     rts
@add:   cpx #NAME_MAX
        bcs :+
        sta fname,x
        inx
:       rts

; choose: the file chooser (the notes let go: it has its own IRQ); carry
; set: cancelled. The screen drawn again
choose: jsr halt
        jsr kb_plain            ; (no splits: the chooser has its own IRQ)
        jsr scope_off
        jsr irq_off
        lda drive
        sta ch_drive
        jsr chooser             ; (in our font: its skin is ours)
        php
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

; cmd_open: channel 15 opened (the name set before); carry set: no drive.
; The sprites off until cmd_close (0.28): three on a badline (the scopes)
; take so many cycles that the KERNAL's ACPTR misses a bit of the
; drive's (bad bytes, or waits for a bit forever: the hang reading
; GM.IN64)
cmd_open:
        lda VIC_SPREN
        ora spr_save
        sta spr_save
        lda #0
        sta VIC_SPREN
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
        lda VIC_SPREN           ; the sprites back (the pointer may be on
        ora spr_save            ;  again: the IRQ's)
        sta VIC_SPREN
        lda #0
        sta spr_save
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
quit:   jmp sys_quit            ; (app.inc: the keys let go, the machine
                                ;  given back, to the caller)

; quit_hook: (sys_back) both SIDs silent
quit_hook:
        lda #0
        jmp sids_clear

; detect_system: ntsc = 1 on a 60 Hz machine (262 or 263 raster lines,
; as KLING finds it)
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

txt_title:  .byte "KLANG  V", KLANG_VERSION, " ", 0
ch_t_title: .byte "KLANG  V", KLANG_VERSION, " OPEN LIBRARY     DRIVE", 0
        .assert .strlen("KLANG  V") + .strlen(KLANG_VERSION) + 18 + 5 = 35, error, "ch_t_title: DRIVE not at 35"
bar:        .byte " ~", KEY_F3, "OPEN  ~", KEY_F5, "SAVE  ~", KEY_F2, "TEST  ~", KEY_CLOSE, "QUIT {", KEY_F1, "F1"
            .byte "          {", KEY_F7, "F7", 0
bar2:       .byte " ^-  ^+  ~", KEY_LEFT, "<  ~", KEY_RIGHT, "> ", 0
txt_oct:    .byte "OCTAVE ", 0
txt_help1:  .byte "+- SOUND  CRSR FIELD (C=: BIG)  F6 PAGE", 0
txt_help2:  .byte "+- SOUND CRSR FIELD RETURN PICK F6 PAGE", 0
txt_pick:   .byte "PICK: + - CRSR, A CLICK; RETURN, STOP", 0
txt_tabs:   .byte " SOUND   ", CH_LAYERS, "LAYERS   ", CH_CHAIN, "CHAIN ", 0
txt_tlay:   .byte CH_LAYERS, " LAYERS OF ", 0
txt_tchn:   .byte CH_CHAIN, " CHAIN OF ", 0
txt_nolay:  .byte "NO LAYERS: > TO ADD", 0
txt_nochn:  .byte "NO CHAIN: > TO ADD", 0
txt_ign:    .byte "THEIR OWN ", CH_LAYERS, CH_CHAIN, " IGNORED", 0
txt_lay1:   .byte "PLAYED WITH IT, EACH", 0
txt_lay2:   .byte "ON ITS OWN VOICE", 0
txt_chn1:   .byte "IT GOES ON AS THESE,", 0
txt_chn2:   .byte "ON THE SAME VOICE", 0
txt_wtend:  .byte "WT END", 0
txt_env:    .byte "ENV", 0
txt_atk:    .byte "ATK", 0
txt_kp:     .byte " P", 0
txt_gl:     .byte " G", 0
txt_help:   .byte "F3 OPEN  F5 SAVE  F2 TEST  F1 F7 OCTAVE", 0
txt_l_sids: .byte "SIDS ", 0
txt_t_sid:  .byte "SID ", 0
txt_t_voice: .byte " VOICE ", 0
txt_t_filt: .byte " FILTER", 0
txt_t_one:  .byte "1 SID $D400: NO SECOND SID FOUND", 0
txt_t_two:  .byte "2 SIDS:", 0
txt_t_stop: .byte "TEST STOPPED", 0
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
txt_libok:  .byte "LIBRARY LOADED", 0
txt_nolib:  .byte ": BUILT IN", 0
txt_libbad: .byte "NOT AN IN64 LIBRARY: BUILT-IN SOUNDS", 0
txt_name:   .byte "NAME TOO LONG", 0
txt_saved:  .byte "SAVED", 0
txt_quitq:  .byte "CHANGES NOT SAVED: QUIT? Y/N", 0
txt_discq:  .byte "CHANGES NOT SAVED: OPEN ANOTHER? Y/N", 0
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
txt_in64:   .byte "IN64", 3
txt_gm:     .byte "GM.IN64"
txt_gm_len = * - txt_gm
txt_new:    .byte "NEW.IN64"
txt_new_len = * - txt_new

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep

row_hi: .repeat 25, i           ; (0.11-0.?: in RODATA, CODE was full
        .byte >(SCREEN + i*40)  ;  with KLANG.R64's resource lines; back
        .endrep                 ;  in CODE for the fake folders)
        .segment "RODATA"       ; (the note table: past the sprite)
        .include "notes_tab.inc"
        .segment "CODE"
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_WHEEL = 1                 ; the wheel (0.32)
PORTS_WHEEL_HI = 1
PORTS_IRQ_HI = 2                ;  (its code in HICODE: CODE is full)
        .include "ports.inc"

; the file chooser (common/chooser.inc), in our skin (chars14_mac,
; GLYPHS_FONT 0: no font switch); its code past the sprite
        .segment "HICODE"
CH_STAY = 1                     ; the drive left in the library's directory:
                                ;  SAVE writes it back there
; (0.30) the directory through the file API (docs/FILEAPI.md): xdos64's
; files library, else the stub; fdir.inc's records (the switch after the
; font, in fakedir.inc's place there)
FS_FNLEN = FNLEN
FS_DIR  = 1
        .include "fstub.inc"
FC_NONE = fs_call
FC_DIR  = 1
        .pushseg
        .segment "FONT2"
        .include "fcall.inc"
        .popseg
FDR_NOTYPE = 1
FDR_BSS = 1
        .include "fdir.inc"
CH_FDIR = 1
CH_FFIND = 1
        .include "chooser.inc"
        .segment "CODE"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "KLANG V", KLANG_VERSION
        .pushseg
        .segment "HICODE"
        .include "feedback.inc"
        .popseg
.endif
        .assert __BSS_RUN__ + __BSS_SIZE__ <= LIB, lderror, "the variables run into LIB"
        .assert __BSS_RUN__ + (>__BSS_SIZE__+1)*256 <= LIB+256, lderror, "the variables (cleared by the page) clear more than LIB's first page (read after)"

; ---------------------------------------------------------------------------
; The font: chars14_mac at $3800 (klang.cfg), where the VIC-II sees RAM;
; $E0-$E1, unused there, the piano's black keys (a set bit is paper)
        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $E0*8
        .res 8, $F0             ; $E0 CH_HALF_INK_R: the left half paper
        .res 8, $0F             ; $E1 CH_HALF_INK_L: the right half paper
        .byte $C1, $DD, $05, $75, $71, $77, $07, $FF  ; $E2 CH_LAYERS: two
        .byte $FF, $F7, $F3, $01, $F3, $F7, $FF, $FF  ;  sheets; $E3 CH_CHAIN
        .assert font = $3800, error, "the font must be at $3800"
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font
        .segment "CODE"

        .segment "HICODE"       ; the SIDs' search, last: before kb_split it
        .include "sidfind.inc"  ;  would push its timed loops over a page
        .segment "BSS"
drive:     .res 1
adrive:    .res 1               ; the drive from /Dn (0: none)
ta_d:      .res 1               ; (take_args)
ta_t:      .res 1
ntsc:      .res 1
frame:     .res 1               ; frames (the IRQ counts)
testing:   .res 1               ; the voice test runs (the engine rests)
sid2:      .res 2               ; the second SID (high 0: none)
nsid:      .res 1               ; the SIDs found (the first two play)
sf_v:      .res SF_VARS         ; (sidfind.inc)
tv:        .res 1               ; (the voice test: the voice, the SID,
tchip:     .res 1               ;  the cutoff, frames to wait)
tcut:      .res 1
tw:        .res 1
tbi:       .res 1               ; (tbuf: its length, scratch)
tb_y:      .res 1
tb_lo:     .res 1
tbuf:      .res 40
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
spr_save:  .res 1               ; (cmd_open: the sprites that were on)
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
fsels:     .res 3               ;  each page's, while not shown
page:      .res 1               ; 0 the 16 bytes, 1 the layers, 2 the chains
gsz:       .res 1               ; (ent_find, ins_gap: an entry's size)
fbase:     .res 1               ;  its fields: the first, past the last
fend:      .res 1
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
vmk:       .res 1               ; (draw_voices: the voice's mark)
voct:      .res 1
li:        .res 1
lk:        .res 1
lk2:       .res 1               ; (put_nm)
mt:        .res 1               ; (the marks: 0 layers, 32 the chains)
mn:        .res 1
mo2:       .res 1
mseen:     .res 1               ; (draw_fields: marks shown)
lflags:    .res 64              ; who has layers (a bit each), a chain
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
kb_lit:    .res 6               ; each voice's key lit ($FF: none)
kb_v:      .res 1
kb_c:      .res 1
kb_y:      .res 1
kb_on:     .res 1               ; the splits on (kb_draw, kb_plain)
kb_st:     .res 1               ; the next IRQ: 0 the frame's, 1, 2 a split
kb_wc:     .res 1
kb_bc:     .res 1
kb_m:      .res 1               ; (kb_split: $D011)
kb_t:      .res 1
kb_tc:     .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
