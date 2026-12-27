; ===========================================================================
; orgel - the C64 as a live instrument (docs/ORGEL.md)
;
;   ORGEL ["]NAME["] [,U] [/Dn]  the setups NAME (an .ORG64 file) on drive n
;   ORGEL                        the ten setups built in
;
; The C64's keys play every SID found (1 to 8). F1 the layout: PIANO, one
; long keyboard (Z S X D ... and Q 2 W 3 ...), ORGAN, two manuals, one
; above the other, or BASSES, JANKO, HARMONY (orgellay.inc); each manual its own instrument of the library (.IN64, KLANG's),
; octave, volume and SIDs. F5 COUPLE, F7 UNISON; SHIFT LOCK the sustain
; pedal. F3 the page: PLAY, SOUND (the library's list); CTRL to it and
; back. C= + 1 to 8 the
; setups, C= + K and a number keeps one, C= + O and S the files. C= + A the
; arpeggiator, C= + H its HOLD, its page ARP; the chord held is named.
; C= + D the drums (orgeldrum.inc), C= + F a fill, their page DRUMS.
;
; Time: CIA 1's timer A interrupts 200 times a second (tick), PAL and NTSC
; alike: the keyboard matrix is read and a note's gate written at once
; (instr.inc, INSTR_LIVE), then a quarter of the voices have their frame.
; Everything that sounds is done in the tick, the screen in the main loop.
; ===========================================================================

        .include "sys.inc"
        .import __ONCE_LOAD__, __ONCE_RUN__, __ONCE_SIZE__
        .import __BSS_RUN__, __BSS_SIZE__, __BSS2_RUN__, __BSS2_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md)
        .include "glyphs.inc"
; fcode "text": as this font's codes (chordname.inc's names; font.inc has it
; with KLING's glyphs)
.macro fcode t
        .repeat .strlen(t), i
        .byte <(.strat(t, i) + $80 - (.strat(t, i) >= $40) * $40 + (.strat(t, i) >= $60) * $20)
        .endrepeat
.endmacro

.ifndef HARMONIC
.define ORGEL_VERSION "0.02"
        .define APP_NAME "ORGEL"
.else
.define ORGEL_VERSION "0.01"
        .define APP_NAME "HARMONIC"
NM_INDEXED = 1                  ; (libnames.inc: h_unp's index)
CH_NAMES3 = 1                   ; (chooser.inc: its names in BSS3)
NOTE_FOLD = 106                 ; above A#7 an octave lower (the SID ends there)
.endif

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011
VIC_RASTER = $D012              ; (VIC_SPREN: ports.inc's)
VIC_MEMSETUP = $D018
VIC_IRR    = $D019
VIC_IMR    = $D01A
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_PRA   = $DC00              ; (ports.inc: CIA1_PRB)
CIA1_TALO  = $DC04              ; timer A: the tick; the KERNAL's jiffy
CIA1_TAHI  = $DC05              ;  outside
CIA1_ICR   = $DC0D
CIA1_CRA   = $DC0E
P_LORAM    = $01                ; R6510: BASIC's ROM in
JIFFY_PAL  = $4025              ; the KERNAL's timer A (IOINIT's)
JIFFY_NTSC = $4295
TICK_PAL   = 985248/200-1       ; 200 a second
TICK_NTSC  = 1022727/200-1
SPR_DATA   = $3FC0              ; the pointer's sprite (ports.inc)
PLAY_T     = $5C                ; in a button's text: the play triangle ($9C)
CH_BLOCK   = $A0                ; a reversed space: the cell all colour

.ifndef HARMONIC
LIB      = $9F00                ; the instrument library ($9A00 before the mixer), on
LIB_END  = $C000                ;  into the RAM under BASIC's ROM
.else
LIB      = $9CC0                ; (the start's code)
LIB_END  = $C000                ;  into the RAM under BASIC's ROM (HARMONIC:
                                ;  its setups there, BSS3)
.endif
KB_CHARS = $3800                ; the piano's characters (piano.inc)
KB_TOP   = 12                   ;  its rows of the screen
KB_ROWS  = 7
.ifndef HARMONIC
ONCE_PG  = 6                    ; the start's code: pages
.else
ONCE_PG  = 6
.endif
BI_N     = 17                   ; the built-in sounds
INSTR_CHIPS = 8                 ; (instr.inc)
CH_MAX   = 72                   ; (chooser.inc: files listed, ch_mask's)
.ifdef HARMONIC
        .segment "BSS3"         ; (its first: rbuf runs on into it)
ch_names: .res CH_MAX*16
.endif
INSTR_LIVE  = 1
INSTR_PEAK  = 1                 ; (instr.inc: lower peaks, orgelmix.inc)
.macro PEAK_BSS                 ; where its variables are
  .ifdef HARMONIC
        .segment "BSS4"
  .else
        .segment "BSS"
  .endif
.endmacro
INSTR_SLIDE = 6                 ; SLIDE's frames: 120 ms
DRUM_CH  = $FF

KEY_S9    = $9E                 ; C= + 9, 0 (key_cmd)
KEY_S0    = $9F
KEY_SSPC  = $A0                 ; SHIFT + SPACE; C= + SPACE (key_cmd)
KEY_CSPC  = $9C
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_O = $B9
KEY_CBM_S = $AE
KEY_CBM_K = $A1
KEY_CBM_A = $B0
KEY_CBM_H = $B4
KEY_CBM_P = $AF
KEY_CBM_R = $B2
KEY_CBM_L = $B6
KEY_CBM_D = $AC
KEY_CBM_F = $BB
KEY_DEL   = $14
KEY_CLR   = $93
KEY_SIL   = $FD                 ; (SILENCE clicked)
KEY_STOP  = $03
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_SUST  = $FE                 ; (SUSTAIN clicked)
KEY_CTRL  = $F7                 ; (CTRL by itself)
KEY_TAB   = $F8                 ; (a tab clicked: its page + this)
KEY_DOWN  = $11
KEY_UP    = $91
KEY_RIGHT = $1D
KEY_LEFT  = $9D
KEY_HOME  = $13
KEY_F1    = $85
KEY_F2    = $89
KEY_F3    = $86
KEY_F5    = $87
KEY_F7    = $88
KEY_RETURN = $0D
KEY_ARROW = $5F                 ; the left arrow: cancel
KEY_SPLUS = $DB
KEY_SMINUS = $DD

BAR_ROW  = 1                    ; the files and the setups
V_ROW    = 2                    ; the voices' lights
COL_FULL = 2                    ; red: every voice is a held note's
MODE_ROW = 3                    ; the layout and the toggles
F_ROW    = 5                    ; the manuals (PLAY), the list and fields
BAR2_ROW = 20                   ; < > - + and SILENCE
HELP_ROW = 21
TAB_ROW  = 23
STA_ROW  = 24
L_ROW    = F_ROW                ; the SOUND page's list
L_ROWS   = 16                   ;  a bank (0.02: "01 GRAND PIANO"), its letters above;
L_COL    = 0                    ;  the rows BAR2, HELP one lower on that page
L_W      = NM_LMAX+3
L_HC     = L_COL+3              ;  (the letters)
PG_PLAY  = 0                    ; the pages
PG_ARP   = 1
PG_SEQ   = 2
PG_DRUM  = 3
PG_SOUND = 4
NPAGES   = 5
NPK      = 34                   ; the note keys of these layouts
KM_LSHIFT = 15                  ; SHIFT LOCK's switch
KM_RSHIFT = 52
KM_CTRL  = 58
KM_CBM   = 61
KM_CRSRR = 2                    ; (the CRSR keys)
KM_CRSRD = 7
KM_PLUS  = 40
KM_MINUS = 43
RPT_WAIT = 80                   ; ticks before a held key repeats, then
RPT_RATE = 16                   ;  between
MSG_TIME = 150                  ; frames a message stays

NLAY     = 5                    ; the layouts
LAY_PIANO = 0
LAY_MAN  = 1                    ; (ORGAN)
LAY_BAS  = 2                    ; (orgellay.inc: the C64's keys)
LAY_JAN  = 3
LAY_HAR  = 4
; a setup, 32 bytes (the file's too)
S_LAY    = 0                    ; the layout
S_FLAGS  = 1                    ; bit 0 COUPLE, bit 1 UNISON ... (FL_)
S_SPLIT  = 2                    ; PIANO: keys from C left of it, the left
                                ;  hand's sound (0: not split)
S_MAN    = 4                    ; a manual (0 the lower, 1 the upper), 8
SM_SND   = 0                    ;  bytes: the instrument, the octave, the
SM_OCT   = 1                    ;  volume, the SIDs (a bit each; $FF all)
SM_VOL   = 2
SM_SIDS  = 3
S_ARP    = 20                   ; the arpeggiator: the fields F_ARP on
SA_MAN   = 0                    ;  0 the upper manual, 1 the lower, 2 both
SA_ORD   = 1                    ;  the order (AO_)
SA_OCTS  = 2                    ;  1-3 octaves
SA_RATE  = 3                    ;  0-7: 1/4, 1/4T, 1/8 ... 1/32T
SA_GATE  = 4                    ;  1-10: tenths of a step; 10 tied
SA_TEMPO = 5                    ;  40-240 (0: a file without: a_def)
SA_N     = 6
S_SEQ    = S_ARP+SA_N           ; the sequencer: the fields F_SEQ on
SQ_MAN   = 0                    ;  0 the upper manual, 1 the lower
SQ_RATE  = 1                    ;  a step, as SA_RATE
SQ_GATE  = 2                    ;  as SA_GATE (0: a file without: a_def)
SQ_SWING = 3                    ;  0-5: the first of two steps 50% to 75%
SQ_LOOP  = 4                    ;  0 the pattern, 1 the song
SQ_KEYS  = 5                    ;  1: that manual's keys transpose
SQ_N     = 6
S_N      = 32
        .assert S_SEQ+SQ_N = S_N, error, "a setup: 32 bytes"
NPAT     = 8                    ; the sequencer's (orgelseq.inc): patterns,
NSTEP    = 64                   ;  their steps, the song's length
NSONG    = 16
Q_DATA   = NSONG+NPAT+NPAT*NSTEP
FL_COUPLE = 1
FL_UNISON = 2
FL_ARP   = 4
CH_ALL   = 16                   ; the channels (CH_)
FL_HOLD  = 8
FL_SLIDE = 16
SL_GROUP = 8                    ; notes within so many ticks: one chord
AO_UP    = 0
AO_DOWN  = 1
AO_UPDN  = 2
AO_PLAYED = 3
AO_RND   = 4
AO_CHORD = 5
NA       = 10                   ; the arpeggiator's notes, a manual
A_STEP   = 24000                ; a step, in tempo x a_mul: the ticks (200 a
                                ;  second) a quarter at 1 bpm, twice
CH_ARP   = 4                    ; a channel's bit: the arpeggiator's
CH_SEQ   = 8                    ;  the sequencer's
NSET     = 10                   ; C= + 1 to 9, 0
NSET1    = 8                    ; (an older file's; the others at the end)
ORG_SND  = 1                    ; the order of GM.IN64's sounds from 128 (0: before 0.85)
ORG_HEAD = 24                   ; an .ORG64 file: "ORG2", 8, the setup taken, the
ORG_N1   = ORG_HEAD+(NSET1+1)*S_N;  pattern shown, ORG_SND, the library's name, what
.ifndef HARMONIC
ORG_NO   = ORG_N1+Q_DATA        ;  plays, the setups, the song, the lengths, the
ORG_NQ   = ORG_NO
.else
ORG_NQ   = ORG_N1+Q_DATA        ;  plays, the setups, the song, the lengths, the
ORG_NO   = ORG_NQ               ;  patterns (then, after 9 and 10, HARMONIC's
H_OWN    = 32                   ;  changed instruments, so many at most: harmonic.inc)
.endif
ORG_N    = ORG_NO+(NSET-NSET1)*S_N ;  (since 0.85: byte 4 is 10) setups 9 and 10
                                ;  patterns (to these: "ORG1", 0.01's first)

LF_FILE  = 2
LF_CMD   = 15
NAME_MAX = 16

        .segment "ZEROPAGE"
ch_p:   .res 2
ch_q:   .res 2
ch_t:   .res 2
ch_c:   .res 2
cp = ch_p                       ; (puts: the text)
dp = ch_q                       ; (the screen, the colour RAM: at)
ep = ch_t
lp = ch_t                       ; (read_file)
ip = ch_c                       ; (the library)

        .segment "ZPFREE": zeropage
zt:     .res 2                  ; the engine's (the tick's)
wp:     .res 2
rp = wp
        .segment "ZPSID": zeropage
sidp:   .res 2
sid_at_z = sidp
sid_of_z = zt

        .segment "LOADADDR"
        .word $0801
.ifndef HARMONIC
        .include "orgel.r64.inc"
.else
        .include "harmonic.r64.inc"
.endif
        .segment "EXEHDR"
        prog_info "+PNCEIDAGKJH #TE"
        jmp start

        .segment "INIT"         ; (run once; then the piano's characters)
start:
.ifdef HARMONIC
        jsr h_unp               ; (what lies where that code will run)
.endif
        ldx #0                  ; more of the start's code, from where the
:                               ;  variables will be to where the library
        .repeat ONCE_PG, i
        lda __ONCE_LOAD__+i*256,x
        sta __ONCE_RUN__+i*256,x
        .endrep
        inx
        bne :-
        .assert __ONCE_SIZE__ <= ONCE_PG*256, lderror, "ONCE: ONCE_PG pages"
        ldx #(CLR_N-1)*4        ; the variables 0 (to their end, no further:
@s:     lda clr_t,x             ;  the start's code is right after them)
        sta cp
        lda clr_t+1,x
        sta cp+1
        lda clr_t+2,x
        sta dp
        lda clr_t+3,x
        sta dp+1
        ldy #0
        tya
@p:     dec dp+1                ; whole pages
        bmi @l
:       sta (cp),y
        iny
        bne :-
        inc cp+1
        bne @p
@l:     cpy dp                  ; the rest
        beq :+
        sta (cp),y
        iny
        bne @l
:       dex
        dex
        dex
        dex
        bpl @s
        jsr sys_init
        lda R6510               ; BASIC's ROM out: RAM to $BFFF (sys_quit
        and #<~P_LORAM          ;  puts it back)
        sta R6510
.ifdef HARMONIC
.endif
        jsr take_args           ; (BUF first)
        lda FA
        cmp #8
        bcs :+
        lda #8
:       sta drive
        sta libdrv
        lda adrive
        beq :+
        sta drive
:       lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        sta VIC_SPREN           ; (the font, the ink: draw_screen's kb_hide,
        jsr detect_system       ;  so the shell's screen stays until then)
        lda app_caps
        and #CM_C128
        jsr sid_find
        ldx #0                  ; the engine's chips
:       lda sid_lo,x
        sta chip_lo,x
        lda sid_hi,x
        sta chip_hi,x
        lda #15
        sta f_vol,x
        inx
        cpx nsid
        bne :-
        lda #0                  ; a bit for each
:       sec
        rol a
        dex
        bne :-
        sta have
        ldx nsid
        jsr voices_setup
        lda #$0F
        jsr sids_clear
        jsr silence             ; no key sounds
        lda #$FF
        sta rp_key
        jsr seq_def
        ldx #0                  ; the setups built in; the first to start
:       lda org_def,x
        sta setups,x
        inx
        bne :-
        .assert NSET1*S_N = 256, error, "org_def: 256 bytes"
        ldx #(NSET-NSET1)*S_N-1
:       lda org_def+$100,x
        sta setups2,x
        dex
        bpl :-
        ldx #S_N-1
:       lda org_def,x
        sta cur,x
        sta lay_keep,x
        lda org_def+S_N,x
        sta lay_keep+S_N,x
        dex
        bpl :-
        ldx #3*S_N-1            ; the other layouts' own
:       lda lay_def,x
        sta lay_keep+LAY_BAS*S_N,x
        dex
        bpl :-
        inc curset
.ifdef HARMONIC
        jsr h_reset             ; the instruments, their names
        lda #HR_N
        sta lib_n
        lda #<h_ram
        sta p_ins
        lda #>h_ram
        sta p_ins+1
        lda #$40
        sta lib_ok
        lda #2
        sta h_sel
        sta h_pg
.endif
        jmp start2
clr_t:  .addr __BSS_RUN__, __BSS_SIZE__, __BSS2_RUN__, __BSS2_SIZE__
.ifdef HARMONIC
        .import __BSS3_RUN__, __BSS3_SIZE__
        .addr __BSS3_RUN__+CH_MAX*16, __BSS3_SIZE__-CH_MAX*16   ; (not ch_names: the start's code runs on into it; no further: h_unp's after it)
.endif
CLR_N = (* - clr_t)/4

        .segment "CODE"
start2: jsr kb_glyphs           ; (over the start's code; itself in ONCE)
.ifdef HARMONIC
        lda #0                  ; (BSS4 is not cleared)
        ldx #PEAK_N
:       sta peak_v-1,x
        dex
        bne :-
        ldx #mx_end-c_vol
:       sta c_vol-1,x
        dex
        bne :-
.endif
.ifndef HARMONIC
        jsr lib_builtin         ; (until the library is read)
.endif
        jsr irq_on
        jsr wait_frame
        jsr wait_frame
        jsr mouse_init
        jsr hold
        jsr changed
        jsr draw_screen
        lda flen                ; the setups given
        beq @lib
        ldx #NAME_MAX-1
:       lda fname,x
        sta oname,x
        dex
        bpl :-
        lda flen
        sta olen
        jsr load_org
.ifndef HARMONIC
        lda lib_ok              ; (it named a library: read already)
        bne loop
@lib:   jsr gm_name
        jsr load_lib
.else
@lib:
.endif

; the main loop, once a frame (50 a second): the mouse, the picture, a key
loop:   jsr wait_frame
        jsr mouse_get
        jsr joy_keys
        jsr held
        jsr mix_poll
        jsr status
        jsr pedal_show
        jsr seq_show
        jsr drum_show
        jsr mouse
        bcs @key
        jsr GETIN
        beq loop
@key:
.ifdef FEEDBACK
        cmp #FB_KEY
        beq @fb
        cmp #FB_KEY2
        bne :+
@fb:    jsr io_begin
        jsr fb_open
        jsr io_end
        jsr draw_screen
        jmp loop
:
.endif
        ldx #NKEYS-1
:       cmp keys,x
        beq @do
        dex
        bpl :-
        bmi loop
@do:    stx kx
        lda armed               ; KEEP waits for a number: another key
        beq @go                 ;  ends it
        cpx #NSET
        bcc @go
        lda #0
        sta armed
        jsr draw_modes
        jsr msg_off
        ldx kx
        cpx #K_CANCEL
        bcc @go
        jmp loop
@go:    txa
        asl a
        tax
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
        rts

wait_frame:
        lda frame
:       cmp frame
        beq :-
        rts

        .pushseg
        .segment "RODATA"
keys:   .byte $81, $95, $96, $97, $98, $99, $9A, $9B, KEY_S9, KEY_S0 ; C= + 1 to 0
        .byte KEY_SSPC, KEY_CSPC
        .byte KEY_F1, KEY_F2, KEY_F3, KEY_F5, KEY_F7
        .byte KEY_DOWN, KEY_UP, KEY_RIGHT, KEY_LEFT
        .byte '+', '-', KEY_SPLUS, KEY_SMINUS, KEY_HOME, KEY_RETURN
        .byte KEY_SIL, KEY_SUST, KEY_CBM_O, KEY_CBM_S, KEY_CBM_K
        .byte KEY_CBM_A, KEY_CBM_H, KEY_CBM_L, KEY_CBM_D, KEY_CBM_F
        .byte KEY_CBM_P, KEY_CBM_R, ' ', '=', KEY_DEL, KEY_CLR
        .byte KEY_CTRL
        .repeat NPAGES, i
        .byte KEY_TAB+i
        .endrep
K_CANCEL = * - keys
        .byte KEY_STOP, KEY_ARROW, KEY_CBM_Q, KEY_CLOSE
NKEYS = * - keys
key_acts:
        .repeat NSET
        .word k_set-1
        .endrep
        .word k_drum-1, k_both-1
        .word k_lay-1, k_layb-1, k_page-1, k_couple-1, k_unison-1
        .word k_fnext-1, k_fprev-1, k_right-1, k_left-1
        .word k_plus-1, k_minus-1, k_pplus-1, k_pminus-1, k_home-1, k_ret-1
        .word k_silence-1, k_sust-1, k_open-1, k_save-1, k_keep-1
        .word k_arp-1, k_hold-1, k_slide-1, k_drum-1, k_fill-1
        .word k_seq-1, k_rec-1, k_sil-1, k_tie-1, k_del-1, k_clr-1
        .word k_ctrl-1
        .repeat NPAGES
        .word k_tab-1
        .endrep
        .word k_silence-1, k_play-1, k_quit-1, k_quit-1  ; (STOP: silence)
        .popseg

; ---------------------------------------------------------------------------
; The commands

; k_set: C= + 1 to 9, 0 (kx 0-9): the setup taken; KEEP armed: kept there
k_set:  lda kx
        jsr set_at
        lda armed
        bne @keep
        jsr hold
        jsr cur_get
        jsr changed
        lda kx
        sta curset
        inc curset
        jsr draw_screen
        jmp loop
@keep:  jsr cur_put
        lda #0
        sta armed
        ldx kx
        inx
        stx curset
        inc dirty
        jsr draw_modes
        lda kx
        clc
        adc #'1'
        cmp #'9'+1
        bcc :+
        lda #'0'
:       sta txt_kept_n
        lda #<txt_kept
        ldy #>txt_kept
        jsr msg
        jmp loop

; set_at, keep_at: cp: setup A, layout A's own setting; cur_get, cur_put:
; what plays from there, to there
        .pushseg
        .segment "MIDCODE2"
keep_at:
        ldx #<lay_keep
        ldy #>lay_keep
        bne set_x
set_at: ldx #<setups
        ldy #>setups
        cmp #NSET1
        bcc set_x
        sbc #NSET1
        ldx #<setups2
        ldy #>setups2
set_x:  stx cp
        sty cp+1
        asl a                   ; x 32
        asl a
        asl a
        asl a
        asl a
        clc
        adc cp
        sta cp
        bcc :+
        inc cp+1
:       rts
        .popseg
cur_get:
        ldy #S_N-1
:       lda (cp),y
        sta cur,y
        dey
        bpl :-
        rts
cur_put:
        ldy #S_N-1
:       lda cur,y
        sta (cp),y
        dey
        bpl :-
        rts

; k_lay: F1: from another page to PLAY; there the next layout, as it was
; last (each keeps its own setting); k_layb: F2, the one before
        .segment "MIDCODE"
k_lay:  lda page
        bne k_toplay
        ldx cur+S_LAY
        inx
        cpx #NLAY
        bcc :+
        ldx #0
:       jmp lay_go
k_layb: lda page
        bne k_toplay
        ldx cur+S_LAY
        dex
        bpl :-
        ldx #NLAY-1
        bne :-
k_toplay:
        jmp k_play
        .segment "CODE"
lay_go: txa
        pha
        jsr hold
        lda cur+S_LAY
        jsr keep_at
        jsr cur_put
        pla
        jsr keep_at
        jsr cur_get
        lda #0
        sta curset
        .assert PG_PLAY = 0, error, "lay_go: PG_PLAY"
        sta page                ; (its keys to be seen)
        jsr changed
        jsr draw_screen
        jmp loop

k_couple:
        lda #FL_COUPLE
        bne tg
k_arp:  lda #FL_ARP
        bne tg
k_hold: lda #FL_HOLD
        bne tg
k_slide:
        lda #FL_SLIDE
        bne tg
k_unison:
        lda #FL_UNISON
tg:
.ifdef HARMONIC
        pha
.endif
        eor cur+S_FLAGS
        sta cur+S_FLAGS
        jsr hold
        jsr changed
.ifdef HARMONIC
        pla                     ; ROTOR: in the notes that sound too
        and #FL_UNISON
        beq :+
        jsr h_rotor
:
.endif
        jsr draw_body
        jsr draw_modes
        jmp loop

; k_silence: every voice silent at once, the pedal's too
silence:
        jsr hold
        jsr drum_off
        jsr voices_reset
        jsr vols
        ldx #63
        lda #$FF
:       sta pl_sn,x
        sta pl_s2,x
        dex
        bpl :-
        sta mnote
        sta ms_note
        sta mkey
        sta ms_key
        jsr nc_clr
        jsr slide_clr
        lda #0                  ; (no arpeggio)
        sta a_n
        sta a_n+1
        sta q_on                ; (no sequencer)
        sta q_rec
        jmp unhold

k_page: ldx page                ; F3: the next page
        inx
        cpx #NPAGES
        bcc page_go
        ldx #0
        beq page_go
k_ret:  ldx #PG_SOUND           ; RETURN: the list for the sound, and back
.ifdef HARMONIC
        cpx page                ; (there: LIST, BARS, SHAPE)
        bne :+
        jsr h_ret
        jmp loop
:
.endif
        lda page
        beq page_go
k_play: ldx #PG_PLAY            ; (the left arrow: PLAY)
.ifdef HARMONIC
page_go:
        ldy #0                  ; (SOUND: its BARS; k_ctrl: its list)
pg_y:   sty h_pg
        jsr page_new
        jmp loop
k_tab:  lda kx                  ; a tab clicked
        sec
        sbc #K_CANCEL-NPAGES
        tax
        jmp page_go
.else
page_go:
        jsr page_new
        jmp loop
.endif

        .segment "MIDCODE2"             ; (what room is left there)
.ifdef HARMONIC
k_ctrl: ldx #PG_SOUND           ; CTRL: the list, and back to the page it
        cpx page                ;  was pressed on (as ORGEL's below), BARS
        bne @l                  ;  too
        lda h_pg
        lsr a
        beq @e
        ldx pg_back
        beq :+
        lda pg_fld
        sta fsel
:       jmp page_go
@e:     stx pg_back
@l:     ldy #2
        jmp pg_y
.else
k_ctrl: ldx #PG_SOUND           ; CTRL: the list, and back to the page it
        cpx page                ;  was pressed on, its field too (PLAY has
        bne :+                  ;  SOUND's fields: the one chosen now)
        ldx pg_back
        beq :+
        lda pg_fld
        sta fsel
:       jmp page_go
k_tab:  lda kx                  ; a tab clicked
        sec
        sbc #K_CANCEL-NPAGES
        tax
        jmp page_go
.endif
k_sust: lda pedal2
        eor #$80
        sta pedal2
        jmp loop
        .segment "CODE"
; page_new: the page X
page_new:
.ifdef HARMONIC
        cpx page
        bne :+
        cpx #PG_SOUND           ; (its BARS or its list)
        bne @r
        jmp h_sub
:
.else
        cpx page
        beq @r
.endif
        cpx #PG_SOUND
        bne @g
        lda fsel
        sta pg_fld
        lda page
        sta pg_back
        cmp #PG_SEQ             ; (from SEQ: the sound it plays)
        bne @g
        ldy #4
        lda q_man
        beq @f
        ldy #0
@f:     sty fsel
@g:
        stx page
        jsr fld_fix
        jmp draw_screen
@r:     rts
        .segment "MIDCODE"
k_silence:
        jsr silence
        jmp loop
; key_ctl: (key_dn) CTRL pressed
key_ctl:
        lda #$FF                ;  port 1's left, a wheel's pulse, looks
        sta CIA1_PRA            ;  the same when it comes in mid-scan
        lda CIA1_PRB
        ldx #$7F
        stx CIA1_PRA
        and #$04
        beq :+
        lda #KEY_CTRL
        jmp key_put
:       rts
        .segment "CODE"

k_fnext:
.ifdef HARMONIC
        lda #KEY_DOWN
        jsr h_key
        bcc h_kr
.endif
        lda #8                  ; (the steps: a row down)
        jsr seq_vert
        bcs fld_r
        ldx fsel
:       inx
        cpx #NFIELDS
        bcc :+
        ldx #0
:       jsr fld_there
        beq :--
        bne fld_go
k_fprev:
.ifdef HARMONIC
        lda #KEY_UP
        jsr h_key
        bcc h_kr
.endif
        lda #<-8
        jsr seq_vert
        bcs fld_r
        ldx fsel
:       dex
        bpl :+
        ldx #NFIELDS-1
:       jsr fld_there
        beq :--
fld_go: jsr fld_sel
fld_r:
h_kr:   jmp loop
fld_sel:                        ; field X chosen
        lda fsel
        stx fsel
        tax
        jsr draw_field
        ldx fsel
        jsr draw_field
        lda page
        cmp #PG_SOUND
        bne :+
        jmp list_cur            ; (another manual's sound)
:       rts

k_right:
.ifdef HARMONIC
        lda #KEY_RIGHT
        jsr h_key
        bcc h_kr
.endif
        lda #0
        beq chg
k_left:
.ifdef HARMONIC
        lda #KEY_LEFT
        jsr h_key
        bcc h_kr2
.endif
        lda #1
chg:    sta fdir
        jsr change
h_kr2:  jmp loop

k_home:
.ifdef HARMONIC
        lda #KEY_HOME
        jsr h_key
        bcc h_kr2
.endif
        lda page                ; (SEQ: the first step)
        cmp #PG_SEQ
        bne :+
        lda #0
        jsr cur_to
        jmp loop
:       lda #0
        jsr snd_set_a
        jmp loop
        .pushseg
        .segment "HICODE"
k_plus: lda #1                  ; the value in focus: a step (a sound: the
        bne k_snd               ;  next; SHIFT: a bank)
k_minus:
        lda #$FF
        bne k_snd
k_pplus:
        lda #L_ROWS
        bne k_snd
k_pminus:
        lda #<-L_ROWS
k_snd:  jsr seq_snd             ; (a step's note, the song's; an octave)
        bcs kv_r
        ldx fsel
        cpx #F_SPLIT
        bcs kv_v
        tay
        txa
        and #3
        bne kv_y
        tya
        cmp #L_ROWS
        beq :+
        cmp #<-L_ROWS
        beq :+
        jsr snd_step
        jmp loop
:       jsr snd_bank
        jmp loop
kv_y:   tya
kv_v:   jsr fld_step
kv_r:   jmp loop
; fld_step: the field in focus a step up, or (A < 0) down
fld_step:
        asl a
        lda #0
        rol a
        sta fdir
        jmp change
        .popseg

k_keep: lda #1
        sta armed
        jsr draw_modes
        lda #<txt_keep
        ldy #>txt_keep
        jsr msg
        lda #0                  ; (until it is answered)
        sta msg_t
        jmp loop

k_quit: jsr ask_dirty
        bcs :+
        jmp loop
:       jsr io_begin
        jmp sys_quit

k_open: jsr ask_dirty
        bcs :+
        jmp loop
:       jsr choose
        bcs @r
        ldx ch_olen
        beq @r
        cpx #NAME_MAX+1
        bcs @long
        jsr is_org
.ifndef HARMONIC
        bcs @org
        lda ch_drive
        sta libdrv
        ldx #0
        jsr take_name
        jsr load_lib
        jmp loop
.endif
@org:   lda ch_drive
        sta drive
        ldx #oname-lname
        jsr take_name
        lda ch_olen
        sta olen
        jsr load_org
@r:     jmp loop
@long:  lda #<txt_name
        ldy #>txt_name
        jsr msg_e
        jmp loop

k_save: jsr save_org
        jmp loop

        .segment "MIDCODE"
; take_name: the chooser's name into lname + X (NAME_MAX, 0s after it)
take_name:
        ldy #0
:       lda #0
        cpy ch_olen
        bcs :+
        lda ch_out,y
:       sta lname,x
        inx
        iny
        cpy #NAME_MAX
        bne :--
        rts

; is_org: carry set when ch_out ends in .ORG64
is_org: ldy #TXT_ORG_N-1
        ldx ch_olen
        cpx #TXT_ORG_N
        bcc @no
@l:     dex
        lda ch_out,x
        cmp txt_org,y
        bne @no
        dey
        bpl @l
        sec
        rts
@no:    clc
        rts

; ask_dirty: carry set to go on: nothing kept since the last save, or the
; user says so
ask_dirty:
        sec
        lda dirty
        beq @r
        lda #<txt_dirty
        ldy #>txt_dirty
        jsr msg_e
        jsr type_on
@w:     jsr GETIN
        cmp #'Y'
        beq @yes
        cmp #'N'
        beq @no
        cmp #KEY_ARROW
        beq @no
        cmp #KEY_STOP
        bne @w
@no:    clc
@yes:   php                     ; (Y: carry set by the compare)
        jsr type_off
        jsr msg_off
        plp
@r:     rts

; type_on, type_off: the keys are typed (the KERNAL's scan), not played;
; what they held sounding is let go
type_on:
        jsr silence
        lda #1
        sta typing
        lda #0
        sta NDX
        rts
type_off:
        ldx #100                ; the key let go first (two seconds)
:       lda SFDX
        cmp #$40
        beq :+
        jsr wait_frame
        dex
        bne :-
:       lda #0
        sta typing
        sta NDX
        rts

        .segment "HICODE"
; ---------------------------------------------------------------------------
; Fields: a manual's sound, octave, volume and SIDs (0-3 the upper's, 4-7
; the lower's), the split (8); on the ARP page the arpeggiator's (9-14: S_ARP)

NFIELDS = 31
F_SPLIT = 8
F_ARP   = 9
F_TEMPO = F_ARP+SA_TEMPO        ; (SEQ has it too)
F_SEQ   = F_ARP+SA_N            ; the SEQ page's: S_SEQ,
F_PAT   = F_SEQ+SQ_N            ;  the pattern, its length, its steps, the
F_LEN   = F_PAT+1               ;  song
F_STEP  = F_PAT+2
F_SONG  = F_PAT+3
F_RHY   = F_PAT+4               ; the DRUMS page's: S_RHY,
F_FILL  = F_RHY+1               ;  S_FILL, S_SYN
F_MIX   = F_RHY+3               ; the mixer's, on every page but SOUND

; fld_there: Z set when field X is not on the screen now (X kept)
fld_there:
        lda page
        cpx #F_MIX
        bcc :+
        eor #PG_SOUND
        rts
:
        cpx #F_ARP
        bcs @arp
        cmp #PG_ARP
        beq @r
        cmp #PG_SEQ
        beq @r
        cmp #PG_DRUM
        beq @r
.ifdef HARMONIC
        jsr on_bars              ; (BARS: the instruments alone)
        bcs @hp
        cpx #F_SPLIT
        beq @no
        txa
        and #3
        bne @no
@hp:
.endif
        cpx #F_SPLIT
        beq @split
        cpx #4
        bcs @low
        lda #1
        rts
@low:   lda two
        rts
@split: jmp fld_split
@r:     rts
@arp:   cmp #PG_SEQ
        beq @seq
        cmp #PG_DRUM
        beq @dr
        cpx #F_SEQ
        bcs @no
        cmp #PG_ARP
        beq @yes
@no:    lda #0
        rts
@dr:    cpx #F_TEMPO
        beq @yes
        cpx #F_RHY
        bcs @yes
        bcc @no
@seq:   cpx #F_TEMPO
        bcc @no
        cpx #F_RHY
        bcs @no
@yes:   lda #1
        rts

; fld_split: Z set when the layout has no split (PIANO's; BASSES' first
; column); X kept
fld_split:
        lda cur+S_LAY
        cmp #LAY_JAN
        bcc :+
        lda #LAY_MAN
:       eor #LAY_MAN
        rts

; fld_fix: the field chosen gone: the page's first
fld_fix:
        ldx fsel
        jsr fld_there
        bne @r
        ldx #0
        lda page
        cmp #PG_SEQ
        bne :+
        ldx #F_STEP
:       cmp #PG_DRUM
        bne :+
        ldx #F_RHY
:       cmp #PG_ARP
        bne :+
        ldx #F_ARP
:       stx fsel
@r:     rts

; fld_man: Y = the setting's place in cur of field X's manual, A the
; manual (0, 1)
fld_man:
        ldy #S_MAN
        cpx #4
        lda #0
        bcs :+
        ldy #S_MAN+8
        lda #1
:       rts

; the chosen manual: the field's (the split: the upper, the right hand)
cur_man:
        ldx fsel
        cpx #F_SPLIT
        bcc fld_man
        ldx page                ; (SEQ: the one it plays)
        cpx #PG_SEQ
        bne :+
        ldx #4
        lda q_man
        beq fld_man
:       ldx #0
        beq fld_man

; change: the chosen field up (fdir 0) or down (1), with C= a bigger step
change: lda mat+7
        and #$20                ; (C=)
        sta fbig
        ldx fsel
        cpx #F_SPLIT
        beq @split
        bcc :+
        jmp ch_arp
:       txa
        and #3
        beq @snd
        cmp #SM_OCT
        beq @oct
        cmp #SM_VOL
        beq @vol
        jmp ch_sids
@snd:   lda #1
        ldx fbig
        beq :+
        lda #16
:       ldx fdir
        beq :+
        eor #$FF
        clc
        adc #1
:       jmp snd_step
@oct:   jsr fld_man
        iny
        ldx #7                  ; (PIANO: 6, its keys go higher)
        lda cur+S_LAY
        bne :+
        dex
:       stx fmax
        jmp @step
@vol:   jsr fld_man
        iny
        iny
        lda #15
        sta fmax
@step:  lda cur,y
        ldx fdir
        bne @dn
        cmp fmax
        bcs @r
        adc #1
        bne @put
@dn:    sec
        sbc #1
        bmi @r
@put:   sta cur,y
        jmp ch_done
@r:     rts
@split: ldy #28                 ; (BASSES: 12 columns, else 29 keys)
        lda cur+S_LAY
        beq :+
        ldy #11
:       sty fmax
        ldx cur+S_SPLIT
        lda fdir
        bne :+
        cpx fmax
        inx
        bcc @sp
        ldx #0
        beq @sp
:       dex
        bpl @sp
        ldx fmax
@sp:    stx cur+S_SPLIT
        jsr hold
        jsr changed
        jmp draw_body

; ch_arp: the arpeggiator's field X up or down: the first two go round
ch_arp: cpx #F_MIX
        bcc :+
        jmp ch_mix
:       cpx #F_RHY
        bcc :+
        jmp ch_drum
:       cpx #F_PAT
        bcc :+
        jmp ch_seq
:       lda cur+S_ARP-F_ARP,x
        ldy fbig                ; (the tempo with C=: 10)
        beq :+
        ldy #10
        cpx #F_ARP+SA_TEMPO
        beq :++
:       ldy #1
:       sty fstep
        ldy fdir
        bne @dn
        clc
        adc fstep
        cmp a_max-F_ARP,x
        bcc @put
        lda a_min-F_ARP,x
        ldy a_rnd_f-F_ARP,x
        bne @put
        lda a_max-F_ARP,x
        sec
        sbc #1
        bne @put
@dn:    sec
        sbc fstep
        bcc @lo
        cmp a_min-F_ARP,x
        bcs @put
@lo:    lda a_min-F_ARP,x
        ldy a_rnd_f-F_ARP,x
        beq @put
        lda a_max-F_ARP,x
        sec
        sbc #1
@put:   sta cur+S_ARP-F_ARP,x
        cpx #F_ARP+SA_MAN       ; (which manual: the SIDs too)
        beq ch_done
        jsr hold
        jsr arp_fix
        jsr seq_fix
        jsr unhold
        ldx fsel
        jmp draw_field
ch_done:
        jsr hold
        jsr changed
        ldx fsel
        jmp draw_field

; ch_sids: the SIDs of the manual: all, the odd ones (the left ones, as
; a U64 is usually set), the even ones, then each alone; with C= every
; set in turn
ch_sids:
        jsr fld_man
        iny
        iny
        iny
        sty fy
        lda fbig
        beq @pre
        lda cur,y
        and have
        ldx fdir
        bne :+
        clc
        adc #1
        and have
        bne @put
        lda #1
        bne @put
:       sec
        sbc #1
        bne @put
        lda have
@put:   ldy fy
        sta cur,y
        jmp ch_done
@pre:   lda cur,y               ; which of the presets it is now
        jsr sid_first
        cpx #NPRE
        bcc :+
        ldx #0
:       stx fmax
@nx:    lda fdir                ; the next that is a set not met before
        beq :+
        dex
        bpl :++
        ldx #NPRE-1
        bne :++
:       inx
        cpx #NPRE
        bcc :+
        ldx #0
:       cpx fmax
        beq @r
        stx fi
        lda sid_pre,x
        jsr sid_first
        cpx fi
        beq @got
        ldx fi
        jmp @nx
@got:   lda sid_pre,x
        jmp @put
@r:     rts
sid_pre: .byte $FF, $55, $AA, 1, 2, 4, 8, 16, 32, 64, 128
NPRE = * - sid_pre

; sid_first: X = the first preset that is the set A here (none: NPRE; an
; empty set too)
sid_first:
        and have
        sta fset
        ldx #NPRE
        lda fset
        beq @r
        ldx #0
:       lda sid_pre,x
        and have
        cmp fset
        beq @r
        inx
        cpx #NPRE
        bne :-
@r:     rts

; sid_tog: SID A (0-7) clicked in field X: in or out of its manual's set
; (the last one stays)
sid_tog:
        cmp nsid
        bcs @r
        tay
        lda chip_bit,y
        pha
        jsr fld_man
        pla
        eor cur+SM_SIDS,y
        and have
        beq @r
        sta cur+SM_SIDS,y
        jmp ch_done
@r:     rts

; snd_bank: A 16 or -16: the chosen manual's sound a bank on, the same
; place in it (past the end: the last sound; before the first bank: none);
; snd_to: sound A, or the last one
snd_bank:
        sta fstep
        jsr cur_man
        tax
        lda m_snd,x
        clc
        adc fstep
        ldx fstep
        bpl :+
        bcs snd_set_a
        rts
:       bcc snd_to
        lda #$FF
snd_to: cmp lib_n
        bcc snd_set_a
        lda lib_n
        sbc #1
        jmp snd_set_a

; snd_step: the chosen manual's sound A on (signed); snd_set_a: sound A
snd_step:
        sta fstep
        jsr cur_man
        tax
        lda m_snd,x             ; (the one that plays)
        clc
        adc fstep
        ldx fstep
        bmi @dn
        bcs @wrap0
        cmp lib_n
        bcc snd_set_a
@wrap0: lda #0
        beq snd_set_a
@dn:    bcs snd_set_a
        lda lib_n
        sec
        sbc #1
snd_set_a:
        bit lib_ok              ; (a built-in one: kept as GM's number)
        bvs :+
        asl a
        asl a
        asl a
:       pha
        jsr cur_man
        pla
        sta cur+SM_SND,y
        jsr hold
        jsr changed
        jsr cur_man             ; its field
        eor #1
        asl a
        asl a
        tax
        jsr draw_field
        lda page
        cmp #PG_SOUND
        bne :+
        jmp list_cur
:       rts

        .segment "CODE"
; ---------------------------------------------------------------------------
; The setting made what plays

; hold: the tick leaves the sounds alone (the main loop changes what it
; reads, or uses the engine itself); unhold
hold:   lda #1
        sta t_hold
        rts
unhold: lda #0
        sta t_hold
        rts

; changed: from the setting (cur): each manual's sound, SIDs and first
; note, the SIDs' volumes, each key's note, the pianos' keys and letters.
; Called held; unheld after
changed:
        lda cur+S_LAY           ; is the lower manual there? (JANKO,
        cmp #LAY_JAN            ;  HARMONY: with COUPLE)
        bcs :+
        cmp #LAY_PIANO
        bne @two
        lda cur+S_SPLIT
        bne @two
:
        lda cur+S_FLAGS
        and #FL_COUPLE
        beq @one
@two:   lda #1
@one:   sta two
        jsr fld_fix
        ldx #1
@m:     txa
        asl a
        asl a
        asl a
        tay
        lda cur+S_MAN+SM_SND,y  ; the sound (not in this library: its
        bit lib_ok              ;  family among the built-in)
        bvc @fam
        cmp lib_n
        bcc @snd
@fam:   cmp #128
        lda #2                  ; (an organ)
        bcs :+
        lda cur+S_MAN+SM_SND,y
        lsr a
        lsr a
        lsr a
:       cmp lib_n
        bcc @snd
        lda #0
@snd:   sta m_snd,x
        lda cur+S_MAN+SM_SIDS,y
        and have
        bne :+
        lda have
:       sta m_set,x
        lda cur+S_MAN+SM_VOL,y
        and #$0F
        sta m_vol,x
        lda cur+S_MAN+SM_OCT,y
        and #7
        pha
        sta c_t                 ; x 12, + 12
        asl a
        adc c_t
        asl a
        asl a
        adc #12
        sta m_z,x
        pla                     ; the piano's first note: C-2 while the
        cmp #2                  ;  octave is on it, else a C below or above
        bcs :+
        lda m_z,x
        bne @base
:       cmp #6
        lda #36
        bcc @base
        lda #48
@base:  sta kb_base,x
        dex
        bmi :+
        jmp @m
:
.ifdef HARMONIC
        jsr h_fix
.endif
        jsr arp_fix
        jsr seq_fix
        jsr arp_sids
        jsr vols
        ldx #63                 ; the keys: none a note, then the 34
        lda #$FF
:       sta pl_note,x
        sta pl_cpl,x
        dex
        bpl :-
        ldx #63
        lda #0
:       sta pl_typ,x
        dex
        bpl :-
        ldx #KB_NOTES*2-1
        lda #0
:       sta kb_lw,x
        dex
        cpx #$FF
        bne :-
        jsr is_grid
        bcc :+
        jsr lay_grid            ; the C64's keys: no pianos
        lda #0
        sta kb_mode
        sta kb_mode+1
        jmp @kr
:       ldx #0
@k:     lda pk_semi,x
        ldy cur+S_LAY
        beq @pia
        ldy #0                  ; ORGAN: the Z row the lower, the Q row
        cpx #17                 ;  the upper, both from C
        bcc @got
        sbc #12
        iny
        bne @got
@pia:   ldy #1                  ; PIANO: left of the split the lower
        cmp cur+S_SPLIT
        bcs @got
        dey
@got:   sta c_s                 ; (the key's place from C; Y the manual)
        sty c_m
        clc
        adc m_z,y
        pha
        sec                     ; the letter on the piano
        sbc kb_base,y
        jsr letter
        pla
        ldy pk_place,x
        sta pl_note,y
        lda c_m
        sta pl_man,y
        lda cur+S_FLAGS         ; COUPLE: the lower manual's key takes the
        and #FL_COUPLE          ;  upper's down with it; a PIANO not split:
        beq @n                  ;  both sounds on every key
        lda cur+S_LAY
        ora cur+S_SPLIT
        beq :+
        lda c_m
        bne @n
:       lda c_m
        eor #1
        tay
        lda c_s
        clc
        adc m_z,y
        ldy pk_place,x
        sta pl_cpl,y
@n:     inx
        cpx #NPK
        bne @k
        lda #1                  ; the pianos: two low ones, or a tall one
        ldx two
        bne :+
        lda #2
:       sta kb_mode+1
        lda two
        sta kb_mode
@kr:    lda #KB_TOP
        sta kb_row+1
        lda #KB_TOP+4
        sta kb_row
        lda #1
        sta kb_dirty
        jmp unhold

; letter: the letter of key X at place A of piano Y (carry clear: before
; the first; X, Y kept)
letter: bcc @r
        cmp #KB_NOTES
        bcs @r
        cpy #0
        beq :+
        clc
        adc #KB_NOTES
:       tay
        txa
        clc
        adc #1
        sta kb_lw,y
        ldy c_m
@r:     rts

chip_bit: .byte 1, 2, 4, 8, 16, 32, 64, 128

; ---------------------------------------------------------------------------
; The tick

; irq_on: timer A at 200 a second, its interrupt ours
irq_on: sei
        lda #$7F
        sta CIA1_ICR
        lda CIA1_ICR
        lda #<irq
        sta CINV
        lda #>irq
        sta CINV+1
        ldx #<TICK_PAL
        ldy #>TICK_PAL
        lda ntsc
        beq :+
        ldx #<TICK_NTSC
        ldy #>TICK_NTSC
:       jsr ta_set
        lda #0
        sta t_busy
        cli
        rts

; irq_off: the KERNAL's interrupt again
irq_off:
        sei
        lda #$7F
        sta CIA1_ICR
        lda qu_cinv
        sta CINV
        lda qu_cinv+1
        sta CINV+1
        ldx #<JIFFY_PAL
        ldy #>JIFFY_PAL
        lda ntsc
        beq :+
        ldx #<JIFFY_NTSC
        ldy #>JIFFY_NTSC
:       jsr ta_set
        cli
        rts
ta_set: stx CIA1_TALO
        sty CIA1_TAHI
        lda #$11
        sta CIA1_CRA
        lda CIA1_ICR
        lda #$81
        sta CIA1_ICR
        rts

irq:    lda CIA1_ICR
        and #1
        bne tick
        jmp kb_split            ; (the raster's: the piano's splits)
tick:   inc tkn                 ; (the arpeggiator's clock: none lost)
        bne @tk
        inc tkh
@tk:
        lda t_busy              ; the last one not done yet: this one lost
        beq :+
        inc t_lost
        jmp irq_x
:       inc t_busy
        cli                     ; the splits may come in between
        ldx phase
        inx
        cpx #4
        bcc :+
        ldx #0
:       stx phase
        cpx #0
        bne :+
        inc frame
        jsr mouse_frame         ; (the POT lines: 5 ms after the last scan)
:       lda t_hold
        bne tk_end
        lda typing
        bne tk_type
        inc pk_add
        jsr kscan
        jsr play                ; the keys: notes, the pedal, commands
        jsr seq
        jsr drums
        jsr peak_tick
        jsr arp
        lda phase
        jsr voices_slice
.ifdef HARMONIC
        lda phase
        bne :+
        jsr h_filt
:
.endif
        lda phase               ; a voice kept ready for each manual
        cmp #2
        bcc tk_clk
        and #1
        tax
        lda m_set,x
        jsr voices_ready
tk_clk: lda clk                 ; the KERNAL's clock, 60 a second, and
        clc                     ;  RUN/STOP
        adc #60
        cmp #200
        bcc :+
        sbc #200
        sta clk
        jsr UDTIM
        jmp tk_end
:       sta clk
tk_end: lda #0
        sta t_busy
irq_x:  pla
        tay
        pla
        tax
        pla
        rti
tk_type:
        lda phase               ; typing: the KERNAL's scan, once a frame
        bne :+
        lda #$FF                ; (not while port 1 has a line down: the
        sta CIA1_PRA            ;  mouse's buttons read as keys)
        lda CIA1_PRB
        cmp #$FF
        bne @no
        jsr SCNKEY
@no:    lda #$7F
        sta CIA1_PRA
:       lda phase
        jsr voices_slice
        jmp tk_clk

; ---------------------------------------------------------------------------
; Playing

; kscan: mnew, a bit set for each key down (mnew+column, bit row); the
; lines a mouse or joystick holds low with no column chosen are not keys.
; (Tests: a RTS here, mnew set.)
kscan:  lda #$FF
        sta CIA1_PRA
        lda CIA1_PRB
        sta jfree
        ldx #7
@col:   lda col_sel,x
        sta CIA1_PRA
:       lda CIA1_PRB            ; (settled: two alike, as SCNKEY does; the
        cmp CIA1_PRB            ;  turbo)
        bne :-
        eor #$FF
        and jfree
        sta mnew,x
        dex
        bpl @col
        lda #$7F                ; port 1 for the POT registers
        sta CIA1_PRA
        rts
        .pushseg
        .segment "MIDCODE"
col_sel: .byte $FE, $FD, $FB, $F7, $EF, $DF, $BF, $7F
        .popseg

; play: what changed in the matrix. A key is down when a scan sees it, up
; after two that do not (its contacts bounce: 5 ms). mat: the keys as
; taken; msup: those held back as phantoms (ghost)
play:   ldx #7
@c:     lda mnew,x
        cmp mprev,x
        bne @new
        cmp mat,x
        bne @new
        dex
        bpl @c
        bmi @same               ; (as it was)
@new:   ldx #7
:       lda mnew,x
        tay
        ora mprev,x
        sta mcur,x
        tya
        sta mprev,x
        lda mat,x
        sta mold,x
        lda msup,x              ; (a key held back and let go: forgotten)
        and mcur,x
        sta msup,x
        dex
        bpl :-
        ldx #7
@col:   lda mcur,x
        eor mat,x
        bne @chg
@next:  dex
        bpl @col
@same:  jsr latch
        jsr play_mouse
        jsr pedal
        jmp repeat
@chg:   sta p_chg
        stx p_c
        ldy #7
@bit:   lda p_chg
        and chip_bit,y
        beq @nb
        sty p_r
        sta p_b
        txa                     ; the key's place
        asl a
        asl a
        asl a
        ora p_r
        sta p_k
        lda p_b
        and mat,x
        bne @up
        jsr ghost               ; pressed: a phantom?
        ldx p_c
        lda p_b
        bcc :+
        ora msup,x
        sta msup,x
        bne @bn
:       ora mat,x
        sta mat,x
        lda p_b                 ; (no longer held back)
        eor #$FF
        and msup,x
        sta msup,x
        jsr key_dn
        jmp @bn
@up:    eor mat,x
        sta mat,x
        jsr key_up
@bn:    ldx p_c
        ldy p_r
@nb:    dey
        bpl @bit
        bmi @next

; ghost: the key p_k (column p_c, row p_r, its bit p_b), just seen: carry
; set when it is to be held back. Three keys held in an L make the matrix
; show a fourth, the corner opposite, and both new keys look alike: the one
; that sounds better with the two held is played (both when it is close,
; or sounds well too: both hands may play the same chord);
; a key that is no note is held back (F keys, SHIFT LOCK, RUN/STOP never
; come from a chord)
ghost:  ldx p_c                 ; (alone in its column: no)
        lda mcur,x
        cmp p_b
        beq @no0
        ldx #7
@c2:    cpx p_c
        beq @n
        lda mcur,x              ; the other column has this row,
        and p_b
        beq @n
        ldy p_c
        lda mcur,x
        and mcur,y              ;  and both another one
        eor p_b
        bne @rect
@n:     dex
        bpl @c2
@no0:   clc
        rts
@sup:   ldx p_c                 ; seen with three there: held back if it
        lda msup,x              ;  was
        and p_b
        bne @yes
        clc
        rts
@yes:   sec
        rts
@rect:  stx g_c
        ldy #7                  ; that row
:       cmp chip_bit,y
        bcs :+
        dey
        bpl :-
:       sty g_r
        lda chip_bit,y
        sta g_b
        ldy p_k                 ; no note: held back
        lda pl_note,y
        cmp #$FF
        beq @yes
        sta g_n
        lda mat+7               ; (C= held: a command)
        and #$20
        bne @yes
        ldx p_c                 ; its rival: the corner that is new too,
        lda mold,x              ;  beside it in the column,
        and g_b
        beq @m1
        ldx g_c                 ;  in the row,
        lda mold,x
        and p_b
        beq @m2
        lda mold,x              ;  or opposite
        and g_b
        bne @sup                ; (none: all three were there)
        ldx g_c                 ; opposite: held are the two beside
        ldy g_r
        jsr @place
        sta g_m
        ldx p_c
        ldy g_r
        jsr @place
        sta g_1
        ldx g_c
        ldy p_r
        jmp @two
@m1:    ldx p_c                 ; in the column: held are the two of the
        ldy g_r                 ;  other
        jsr @place
        sta g_m
        ldx g_c
        ldy p_r
        jsr @place
        sta g_1
        ldx g_c
        ldy g_r
        jmp @two
@m2:    ldx g_c
        ldy p_r
        jsr @place
        sta g_m
        ldx p_c
        ldy g_r
        jsr @place
        sta g_1
        ldx g_c
        ldy g_r
@two:   jsr @place
        sta g_2
        lda g_m                 ; the rival no note: this one plays
        cmp #$FF
        beq @no
        jsr @score
        sta g_s
        lda g_n
        jsr @score
        cmp #6                  ; (it sounds well: played)
        bcc @no
        sec                     ; worse by two or more: held back
        sbc g_s
        bcc @no
        cmp #2                  ; (carry set: so)
        rts
@no:    clc
        rts
@place: txa                     ; the note of the key at column X, row Y
        asl a
        asl a
        asl a
        sty g_t
        ora g_t
        tay
        lda pl_note,y
        rts
@score: sta g_t                 ; how note A sounds with g_1 and g_2: 0
        lda g_1                 ;  best
        jsr @int
        sta g_u
        lda g_2
        jsr @int
        clc
        adc g_u
        rts
@int:   cmp #$FF                ; (a key that is no note: nothing)
        beq @i0
        sec
        sbc g_t
        bcs :+
        eor #$FF
        adc #1
:       cmp #12
        bcc :+
        sbc #12
        bcs :-
:       tay
        lda g_rank,y
        rts
@i0:    lda #0
        rts
g_rank: .byte 1, 9, 6, 3, 2, 1, 8, 0, 3, 4, 5, 7        ; by semitones

; key_dn: the key at place p_k pressed
key_dn: ldx p_k
        lda mat+7               ; with C= held no notes
        and #$20
        bne @cmd
        lda pl_note,x
        cmp #$FF
        beq @cmd
        ldy pl_sn,x             ; (sounding already: the mouse's)
        iny
        bne @lt
        jsr k_free              ; (HOLD, no voice left: no more of this)
        sta pl_sn,x
        ldy pl_man,x
        tya
        sta pl_sm,x
        lda pl_cpl,x
        cmp #$FF
        beq :+
        sec                     ; (a counter-bass: so much above its bass)
        sbc pl_note,x
        clc
        adc pl_sn,x
:       sta pl_s2,x
        lda pl_sn,x             ; its note
        jsr key_on
        ldx p_k                 ; (bit 7: the arpeggiator's; bit 6: the
        bcc :+                  ;  coupled one is)
        lda pl_sm,x
        ora #$80
        sta pl_sm,x
:                               ; the coupled one
        lda pl_s2,x
        cmp #$FF
        bne :+
        jmp cho_dn              ; (or a chord's others)
:
        pha
        lda pl_sm,x
        and #1
        eor #3
        tay
        pla
        jsr key_on
        bcc @r
        ldx p_k
        lda pl_sm,x
        ora #$40
        sta pl_sm,x
@r:     rts
@lt:    lda nolat               ; (HOLD: off again)
        beq key_rel
        rts
@cmd:   cpx #KM_LSHIFT          ; (SHIFT LOCK: pedal)
        beq @r
        cpx #KM_RSHIFT
        beq @r
        cpx #KM_CTRL
        bne :+
        jmp key_ctl
:
        cpx #KM_CBM
        beq @r
        stx rp_key
        lda #RPT_WAIT
        sta rp_cnt
key_cmd:                        ; the key X as GETIN gives it (the right
        lda mat+7               ;  SHIFT, C=; SHIFT LOCK is the pedal)
        and #$20
        beq @plain
        cpx #KM_CRSRR           ; (C= + CRSR: the CRSR keys)
        beq @plain
        cpx #KM_CRSRD
        beq @plain
        lda KBD_CBM,x
        cmp #')'                ; (C= + 9, 0: not as ) and 0)
        bne :+
        lda #KEY_S9
:       cmp #'0'
        bne :+
        lda #KEY_S0
:       cmp #KEY_SSPC
        bne :+
        lda #KEY_CSPC
:       jmp key_put
@plain: lda mat+6
        and #$10                ; (the right SHIFT)
        bne :+
        lda KBD_NORM,x
        jmp key_put
:       lda KBD_SHIFT,x
key_put:
        ldx NDX
        cpx #4                  ; (a busy main loop: no more)
        bcs :+
        sta KEYD,x
        inc NDX
:       rts

; key_up: the key at p_k let go: the notes it plays off
key_up: ldx p_k
        cpx rp_key
        bne :+
        lda #$FF
        sta rp_key
:       lda nolat               ; (HOLD: it goes on, if it sounds: the
        bne key_rel             ;  sequencer took the key, bit 7)
        lda pl_sm,x
        bpl ku_r
key_rel:                        ; key X's notes let go
        lda pl_sn,x
        cmp #$FF
        beq ku_r
        pha
        lda #$FF
        sta pl_sn,x
        lda pl_sm,x
        and #1
        tay
        lda pl_sm,x
        asl a
        pla
        jsr key_off
        ldx p_k
        lda pl_sm,x
        and #$20
        beq :+
        jmp cho_up
:       lda pl_s2,x
        cmp #$FF
        beq ku_r
        pha
        lda #$FF
        sta pl_s2,x
        lda pl_sm,x
        and #1
        eor #3
        tay
        lda pl_sm,x
        asl a
        asl a
        pla
        jmp key_off
ku_r:   rts

; key_on: note A of a key for channel Y: played, or (carry set) given to
; the arpeggiator when it plays that manual; key_off: let go, carry as
; key_on gave it
key_on: jsr drum_key
        jsr q_key               ; (the sequencer's: recorded; or it moves
        ror q_tk                ;  the pattern and does not sound)
        bpl key_on2
        sec
        rts
key_on2:
        pha
        tya
        and #1
        tax
        lda chip_bit,x
        and a_on
        bne @arp
        pla
        jsr nc_ix               ; (counted: orgellay.inc)
        bcs :+
        inc nc_a,x
        bcc :++
:       inc nc_b,x
:       jsr key_new
        clc
        rts
@arp:   pla
        jsr arp_add
        sec
        rts
key_off:
        bcs :+++
        jsr nc_ix               ; (another key on the same note: it stays)
        bcs :+
        dec nc_a,x
        beq :++
        rts
:       dec nc_b,x
        beq :+
        rts
:       jmp man_off
:       pha
        tya
        and #1
        tax
        pla
        jmp arp_rel

; repeat: the CRSR keys, + and - held: again
repeat: ldx rp_key
        cpx #KM_CRSRR
        beq @do
        cpx #KM_CRSRD
        beq @do
        cpx #KM_PLUS
        beq @do
        cpx #KM_MINUS
        bne @r
@do:    dec rp_cnt
        bne @r
        lda #RPT_RATE
        sta rp_cnt
        jmp key_cmd
@r:     rts

; play_mouse: the note the main loop asks for (ms_note, ms_man: $FF none)
; when it is another than the one sounding for the mouse
play_mouse:
        lda ms_key              ; (a key of the C64's)
        cmp mkey
        beq @nt
        ldx mkey
        sta mkey
        cpx #$FF
        beq :+
        stx p_k
        jsr key_up
:       ldx mkey
        cpx #$FF
        beq @nt
        stx p_k
        jsr key_dn
@nt:
        lda ms_note
        cmp mnote
        beq @r
        bit mman                ; (HOLD's: stays)
        bvs :+
        lda mnote
        cmp #$FF
        beq :+
        pha
        lda mman
        and #1
        tay
        lda mman
        asl a
        pla
        jsr key_off
:       lda ms_man
        sta mman
        lda ms_note
        sta mnote
        cmp #$FF
        beq @r
        ldy nolat
        bne @nl
        jmp ms_lat
@nl:
        ldy mman
        jsr key_on
        bcc @r
        lda mman
        ora #$80
        sta mman
@r:     rts

; ms_lat: HOLD: the piano's note A, clicked, off when a key or a click has it
; on; else on, kept as a key's: in the place of a key that is no note
        .pushseg
        .segment "HICODE"
ms_lat: ldx #63
@f:     lda pl_sn,x
        cmp mnote
        bne @fn
        lda pl_sm,x
        eor mman
        lsr a
        bcs @fn
        stx p_k
        jsr key_rel
        jmp @mark
@fn:    dex
        bpl @f
        ldy mman
        jsr v_full
        bcs @mark
        ldx #63
@e:     lda pl_note,x
        and pl_sn,x
        cmp #$FF
        beq @new
        dex
        bpl @e
        rts
@new:   stx p_k
        sta pl_s2,x
        lda mman
        sta pl_sm,x
        tay
        lda mnote
        sta pl_sn,x
        jsr key_on
        bcc @mark
        ldx p_k                 ; (the sequencer took it: as a click)
        lda #$FF
        sta pl_sn,x
        lda #$80
        .byte $2C
@mark:  lda #$40
        ora mman
        sta mman
        rts
; k_free: (key_dn) key p_k's note, as g_shift; no voice left for it: key_dn
; left, the key not on
k_free: ldy pl_man,x
        jsr v_full
        ldx p_k
        bcs :+
        lda pl_note,x
        jmp g_shift
:       pla
        pla
        rts
; key_new: man_on for a key's note: no voice left, silent (COUPLE's, a
; chord's others)
key_new:
        pha
        jsr v_full
        pla
        bcs :+
        jmp man_on
:       rts
; v_full: carry set: HOLD's keys go on and off, and each voice channel Y may
; take is a held note's own (not a layer, a bar: those give way); Y kept
v_full: lda nolat
        bne @y
        tya
        and #1
        tax
        lda m_set,x
        sta vsetm
        ldx vlast
@v:     lda v_cbit,x
        and vsetm
        beq @n
        lda v_state,x
        cmp #1
        bne @y
        lda v_lay,x
        bne @y
@n:     dex
        bpl @v
        sec
        rts
@y:     clc
        rts
        .segment "MIDCODE2"
; latch: HOLD without ARP: a key on, again: off (nolat 0; not while REC is
; on). When that ends: what it kept let go
latch:  lda cur+S_FLAGS
        and #FL_ARP|FL_HOLD
        eor #FL_HOLD
        ora q_rec
        cmp nolat
        beq @r
        sta nolat
        cmp #0
        beq @r
        ldx #63
@k:     stx p_k
        jsr key_rel
        ldx p_k
        dex
        bpl @k
@r:     rts
        .popseg

; pedal: SHIFT LOCK (or SUSTAIN clicked) let up: the notes it held let go
pedal:  lda mat+KM_LSHIFT/8
        ora pedal2
        and #$80
        ldx nolat               ; (HOLD: its own way, no pedal)
        bne :+
        txa
:       cmp ped
        beq @r
        sta ped
        tax
        bne @r
        ldx vlast
:       lda v_sus,x
        beq @n
        lda v_state,x
        cmp #1
        bne @n
        jsr voice_off
@n:     dex
        bpl :-
@r:     rts

; man_on: note A on for channel Y: the manual (bit 0), coupled (bit 1)
man_on: sta d1
        sta vnote
        sty chan
        jsr slide_src
        tya
        and #1
        tax
.ifdef HARMONIC
        lda m_set,x
        sta vsetm
        jmp h_note
.else
        lda m_snd,x
        sta vins
        lda m_set,x
        sta vsetm
        jmp note_play
.endif

; man_off: note A of channel Y off; the pedal down: held by it
man_off:
        sta d1
        sty chan
        lda ped
        bne :+
        jmp note_off
:       ldx vlast
@v:     lda v_state,x
        cmp #1
        bne @n
        lda v_ch,x
        cmp chan
        bne @n
        lda v_key,x
        cmp d1
        bne @n
        lda #1
        sta v_sus,x
@n:     dex
        bpl @v
        rts

        .segment "HICODE"
; slide_src: (man_on) sl_src, the note that note vnote of channel Y slides
; from: SLIDE on, the last one before it on its channel, held or not; a
; chord's notes (SL_GROUP) all from the one before the chord. Y kept
slide_src:
        lda tkn
        sec
        sbc sl_tl,y
        tax
        lda tkh
        sbc sl_th,y
        bne @new
        cpx #SL_GROUP
        bcc @same
@new:   lda sl_last,y
        sta sl_from,y
        lda tkn
        sta sl_tl,y
        lda tkh
        sta sl_th,y
@same:  lda vnote
        sta sl_last,y
        ldx #$FF
        lda cur+S_FLAGS
        and #FL_SLIDE
        beq @r
        lda sl_from,y
        cmp vnote
        beq @r
        tax
@r:     stx sl_src
        rts
; slide_clr: no note before
slide_clr:
        ldx #CH_ALL-1
        lda #$FF
:       sta sl_last,x
        sta sl_from,x
        dex
        bpl :-
        rts

; ---------------------------------------------------------------------------
; The arpeggiator: each manual in a_on has its own, both on one clock. A
; list of the notes held (a_srt in order, a_cnt the keys on each; a_ord as
; played); HOLD keeps those let go until a key comes with none held. Its
; notes are on channels of their own (CH_ARP), the pedal is not theirs

; arp: (the tick, after the keys) the clock: tempo x a_mul each 1/200 s, a
; step at A_STEP: exact at any tempo, a step at most a tick late
arp:    lda tkn
        sec
        sbc tkd
        sta a_k                 ; (ticks since: more than one after a busy
        lda tkn                 ;  one)
        sta tkd
        lda a_n
        ora a_n+1
        bne :+
        rts
:       lda a_now               ; the first note: at once
        beq @k
        lda #0
        sta a_now
        sta a_acc
        sta a_acc+1
        lda d_on                ; (the sequencer or the drums play: on
        and #1                  ;  their beat)
        ora q_on
        beq :+
        jsr arp_sync
        bcc @r1
:       jmp arp_step
@r1:    rts
@k:     lda a_acc
        clc
        adc a_inc
        sta a_acc
        lda a_acc+1
        adc a_inc+1
        sta a_acc+1
        lda a_acc
        cmp #<A_STEP
        lda a_acc+1
        sbc #>A_STEP
        bcc @mid
        tay
        lda a_acc
        sbc #<A_STEP            ; (carry set)
        sta a_acc
        sty a_acc+1
        jsr arp_step
        jmp @n
@mid:   lda a_gf                ; the gate's end
        beq @rd
        lda a_acc
        cmp a_gthr
        lda a_acc+1
        sbc a_gthr+1
        bcc @n
        lda #0
        sta a_gf
        ldx #1
        jsr arp_off
        ldx #0
        jsr arp_off
@rd:    lda a_rf                ; before the next step: voices for it
        beq @n
        lda a_acc
        cmp a_rthr
        lda a_acc+1
        sbc a_rthr+1
        bcc @n
        lda #0
        sta a_rf
        ldx #1
        jsr arp_ready
        ldx #0
        jsr arp_ready
@n:     dec a_k
        bne @k
@r:     rts

; arp_step: each manual's next note
arp_step:
        lda #1
        sta a_gf
        sta a_rf
        sta a_m
:       ldx a_m
        lda a_n,x
        beq :+
        jsr arp_off             ; (tied)
        jsr arp_play
:       dec a_m
        bpl :--
        rts

; arp_off: manual X's arpeggio: what sounds let go
arp_off:
        txa
        ora #CH_ARP
chn_off:                        ; (channel A's)
        sta chan
        ldx vlast
@v:     lda v_state,x
        cmp #1
        bne @n
        lda v_ch,x
        cmp chan
        bne @n
        jsr voice_off
@n:     dex
        bpl @v
        rts

; arp_ready: manual X: voices ready for the steps that come before one let
; go now would be (a_need): when too few of its SIDs' are, those let go
; longest have their tails cut (three frames: voice_rest)
arp_ready:
        lda m_set,x
        sta vsetm
        lda a_n,x
        beq rdy_r
        ldy cur+S_ARP+SA_ORD
        cpy #AO_CHORD
        beq :+
        lda #1
:       ldy a_need
        sta a_t
        lda #0
:       clc
        adc a_t
        dey
        bne :-
; rdy_go: A voices ready among vsetm's
rdy_go: sta a_t
        ldx vlast
@c:     lda v_cbit,x
        and vsetm
        beq @cn
        lda v_state,x
        beq @got
        cmp #3
        bne @cn
@got:   dec a_t
        beq @r
@cn:    dex
        bpl @c
@cut:   ldx vlast
        ldy #$FF
        lda #0
        sta a_e
@v:     lda v_cbit,x
        and vsetm
        beq @n
        lda v_state,x
        cmp #2
        bne @n
        lda v_rage,x
        cmp a_e
        bcc @n
        sta a_e
        txa
        tay
@n:     dex
        bpl @v
        tya
        bmi @r
        tax
        jsr voice_rest
        dec a_t
        bne @cut
@r:
rdy_r:  rts

; arp_play: manual a_m's step a_pos: its note (CHORD: all of them)
arp_play:
        ldx a_m
        ldy #0
        sty a_b
        txa
        beq :+
        lda #NA
        sta a_b                 ; its lists
:       lda #0                  ; the steps up: notes x octaves (CHORD: the
        ldy cur+S_ARP+SA_OCTS   ;  octaves)
:       clc
        adc a_n,x
        dey
        bne :-
        ldy cur+S_ARP+SA_ORD
        cpy #AO_CHORD
        bne :+
        lda cur+S_ARP+SA_OCTS
:       sta a_tot
        cpy #AO_RND
        beq @rnd
        cpy #AO_UPDN            ; UP+DOWN: neither end twice
        bne :+
        cmp #2
        bcc :+
        asl a
        sbc #2                  ; (carry clear: 3 less, + 1)
        adc #0
:       sta a_len
        lda a_pos,x
        cmp a_len
        bcc :+
        lda #0
:       sta a_i
        clc
        adc #1
        sta a_pos,x
        lda a_i
        cpy #AO_DOWN
        bne :+
        lda a_tot
        clc
        sbc a_i
        bcs @i                  ; (always)
:       cmp a_tot
        bcc @i
        lda a_len
        sec
        sbc a_i
        bcs @i
@rnd:   lda a_rnd               ; RANDOM: x 5 + 17, no note twice in a row
        asl a
        asl a
        clc
        adc a_rnd
        adc #17
        eor CIA1_TALO
        sta a_rnd
        sta a_t
        lda #0                  ; x the steps / 256
        ldy #8
@mu:    lsr a_t
        bcc :+
        clc
        adc a_tot
:       ror a
        dey
        bne @mu
        cmp a_pos,x
        bne :+
        adc #0                  ; (carry set)
        cmp a_tot
        bcc :+
        lda #0
:       sta a_pos,x
@i:     ldy #0                  ; its octave, its place in the list
        ldx cur+S_ARP+SA_ORD
        cpx #AO_CHORD
        beq @chd
        ldx a_m
:       cmp a_n,x
        bcc :+
        sbc a_n,x
        iny
        bne :-
:       sty a_o
        clc
        adc a_b
        tax
        lda cur+S_ARP+SA_ORD
        cmp #AO_PLAYED
        bne @srt
        lda a_ord,x
        bne @one
@chd:   sta a_o
        ldx a_m
        lda a_n,x
        sta a_i
        ldx a_b
@c:     stx a_b
        lda a_srt,x
        jsr @one
        ldx a_b
        inx
        dec a_i
        bne @c
        rts
@srt:   lda a_srt,x
@one:   ldy a_o                 ; the note A, a_o octaves up
        beq @on
:       clc
        adc #12
        dey
        bne :-
@on:    cmp #120                ; (too high: octaves lower)
        bcc :+
        sbc #12
        bcs @on
:       pha
        lda a_m
        ora #CH_ARP
        tay
        pla
        jmp man_on

; arp_find: note A in manual X's list: carry set, Y its place; not there:
; Y where it goes, a_e the list's end
arp_find:
        sta a_t
        ldy #0
        cpx #0
        beq :+
        ldy #NA
:       tya
        clc
        adc a_n,x
        sta a_e
@l:     cpy a_e
        beq @no
        lda a_srt,y
        cmp a_t
        beq @r                  ; (carry set)
        bcs @no
        iny
        bne @l
@no:    clc
@r:     rts

; arp_add: a key down with note A on manual X
arp_add:
        sta a_t
        ldy a_n,x
        bne @more
        tya
        sta a_pos,x
        lda a_n                 ; the first of all: the clock starts now
        ora a_n+1
        bne @ins
        inc a_now
        bne @ins
@more:  lda cur+S_FLAGS         ; HOLD, no key held: a new chord
        and #FL_HOLD
        beq @ins
        txa
        beq :+
        lda #NA
:       tay
        lda a_n,x
        sta a_e
:       lda a_cnt,y
        bne @ins
        iny
        dec a_e
        bne :-
        lda #0
        sta a_n,x
        sta a_pos,x
@ins:   lda a_t
        jsr arp_find
        bcc :+
        lda a_cnt,y             ; there already: one key more
        adc #0
        sta a_cnt,y
        rts
:       lda a_n,x
        cmp #NA
        bcs @r                  ; (full)
        inc a_n,x
        sty a_i
        ldy a_e
        lda a_t
        sta a_ord,y
@mv:    cpy a_i
        beq @put
        lda a_srt-1,y
        sta a_srt,y
        lda a_cnt-1,y
        sta a_cnt,y
        dey
        jmp @mv
@put:   lda a_t
        sta a_srt,y
        lda #1
        sta a_cnt,y
@r:     rts

; arp_rel: a key with note A on manual X let go
arp_rel:
        jsr arp_find
        bcc @r
        lda a_cnt,y
        beq @r
        sbc #1
        sta a_cnt,y
        bne @r
        lda cur+S_FLAGS
        and #FL_HOLD
        beq arp_del
@r:     rts

; arp_del: the note at Y out of manual X's list (a_e its end)
arp_del:
        lda a_srt,y
        sta a_t
        dec a_n,x
        dec a_e
        sty a_i
@l:     cpy a_e
        bcs @o
        lda a_srt+1,y
        sta a_srt,y
        lda a_cnt+1,y
        sta a_cnt,y
        iny
        bne @l
@o:     ldy #0                  ; and out of the order played
        cpx #0
        beq :+
        ldy #NA
:       lda a_ord,y
        cmp a_t
        beq @m
        iny
        bne :-
@m:     cpy a_e
        bcs @e
        lda a_ord+1,y
        sta a_ord,y
        iny
        bne @m
@e:     lda a_n,x               ; the last: silent at once
        bne @r
        jmp arp_off
@r:     rts

; arp_fix: (held) from the setting: its manuals, its times; the notes that
; are no longer its own let go
arp_fix:
        ldx #SA_N-1             ; (a file's: each within its bounds)
@b:     lda cur+S_ARP+SA_TEMPO
        beq @d
        lda cur+S_ARP,x
        cmp a_min,x
        bcc @d
        cmp a_max,x
        bcc @ok
@d:     lda a_def,x
        sta cur+S_ARP,x
        cpx #SA_TEMPO           ; (no tempo: none of them)
        bne @ok
        ldx #SA_N-2
:       lda a_def,x
        sta cur+S_ARP,x
        dex
        bpl :-
        bmi @bd
@ok:    dex
        bpl @b
@bd:    lda cur+S_FLAGS
        and #FL_ARP
        beq :+
        lda #2                  ; its manuals, a bit each
        ldx two
        beq :+
        ldx cur+S_ARP+SA_MAN
        lda a_mans,x
:       sta a_on
        lda cur+S_ARP+SA_TEMPO  ; what a tick adds
        sta m1
        lda #0
        sta m1+1
        ldx cur+S_ARP+SA_RATE
        lda a_mul,x
        jsr mul8
        lda prod
        sta a_inc
        lda prod+1
        sta a_inc+1
        lda #<A_STEP            ; voices got ready 13 ticks before a step
        sta a_rthr
        lda #>A_STEP
        sta a_rthr+1
        ldx #1
        stx a_need
        ldx #13
:       lda a_rthr
        sec
        sbc a_inc
        sta a_rthr
        lda a_rthr+1
        sbc a_inc+1
        sta a_rthr+1
        bcs :+
        inc a_need              ; (more than a step)
        lda a_rthr
        adc #<A_STEP
        sta a_rthr
        lda a_rthr+1
        adc #>A_STEP
        sta a_rthr+1
:       dex
        bne :--
        lda a_need              ; (then from the gate's end on)
        cmp #2
        bcc @g
        stx a_rthr
        stx a_rthr+1
@g:     lda #A_STEP/100         ; the gate
        sta m1
        lda cur+S_ARP+SA_GATE   ; (x 10)
        asl a
        asl a
        adc cur+S_ARP+SA_GATE
        asl a
        jsr mul8
        lda prod
        sta a_gthr
        lda prod+1
        sta a_gthr+1
        ldx #1                  ; the notes
@m:     lda a_n,x
        beq @n
        lda chip_bit,x
        and a_on
        bne @h
        sta a_n,x
        stx a_m
        jsr arp_off
        ldx a_m
        bpl @n
@h:     lda cur+S_FLAGS         ; no HOLD: those of no key
        and #FL_HOLD
        bne @n
        txa
        beq :+
        lda #NA
:       tay
@l:     txa
        beq :+
        lda #NA
:       clc
        adc a_n,x
        sta a_e
        cpy a_e
        bcs @n
        lda a_cnt,y
        bne @nx
        sty a_b
        stx a_m
        jsr arp_del
        ldx a_m
        ldy a_b
        jmp @l
@nx:    iny
        bne @l
@n:     dex
        bpl @m
        rts

; arp_sids: the arpeggiator on one manual of two: on SIDs that the other
; has not; both on all: the last one its own
arp_sids:
        lda a_on
        lsr a                   ; (1: 0, 2: 1; none, both: no more)
        beq @x
        bcs @r
@x:     tax
        lda a_on
        beq @r
        lda two
        beq @r
        txa
        eor #1
        tay
        lda m_set,y
        eor #$FF
        and m_set,x
        bne @put
        lda m_set,x
        ldx #8
:       dex
        asl a
        bcc :-
        lda chip_bit,x
        sta a_t
        eor #$FF
        and m_set,y
        beq @r                  ; (one SID)
        sta m_set,y
        tya
        eor #1
        tax
        lda a_t
@put:   sta m_set,x
@r:     rts
; the fields F_ARP on, the sequencer's six after the arpeggiator's
a_min:  .byte 0, 0, 1, 0, 1, 40,  0, 0, 1, 0, 0, 0
a_max:  .byte 3, 6, 4, 8, 11, 241,  2, 8, 11, 6, 2, 2   ; (+ 1)
a_def:  .byte 0, 0, 1, 4, 5, 120,  1, 4, 5, 0, 0, 0
a_rnd_f: .byte 1, 1, 0, 0, 0, 0,  1, 0, 0, 0, 1, 1      ; 1: round
a_mans: .byte 2, 1, 3
a_mul:  .byte 2, 3, 4, 6, 8, 12, 16, 24 ; steps a quarter, x 2

        .segment "CODE"
.ifndef HARMONIC
; note_more: (instr.inc, after a note and its layers) UNISON: the note
; again on a voice of each other SID of the manual, each detuned a little
; (one SID: on another voice of it). They are as layers: let go with the
; note, taken from it when voices run out
note_more:
        lda cur+S_FLAGS
        and #FL_UNISON
        beq @r
        ldx vmain
        lda v_cbit,x
        eor vsetm
        bne :+
        lda v_cbit,x            ; (one SID: itself)
:       sta u_set
        lda v_hd,x
        sta u_ins
        lda v_fbh,x             ; about 6 cents: the frequency / 256
        cmp #2
        bcs :+
        lda #2
:       cmp #64
        bcc :+
        lda #63
:       sta u_d
        lda #0
        sta u_i
@c:     lda u_set               ; the next SID's bit
        beq @r
        sec
        sbc #1
        and u_set
        tay
        eor u_set
        sta vsetm
        sty u_set
        lda #0
        jsr oldest
        bpl @take
        jsr drop
        jmp @c
@r:     rts
@take:  stx u_v
        lda u_ins
        sta vins
        jsr ins_zt
        ldy #I_RS
        lda (zt),y
        sta vrs
        lda u_i                 ; + - +1/2 -1/2 +1 1/2 -1 1/2 +1/4
        inc u_i
        lsr a
        php
        tay
        lda u_d
        cpy #0
        beq @d
        lsr a
        cpy #1
        beq @d
        cpy #3
        beq @q
        clc
        adc u_d
        bne @d
@q:     lsr a
@d:     plp
        bcc :+
        eor #$FF
        adc #0                  ; (carry set)
:       sta vdet
        lda #0
        sta vltr
        sta vdly
        sta vgl
        sta vleg
        lda vnote0
        sta vnote
        ldx vmain
        inx
        stx vlay
        ldx u_v
        jsr voice_take
        jmp @c

.endif

; the note keys' places in the matrix (column x 8 + row) and their
; semitones from C, as KLANG's: Z S X D C V G B H N J M , L . ; / then Q 2
; W 3 E R 5 T 6 Y 7 U I 9 O 0 P. (The other layouts: orgellay.inc)
pk_place:
        .byte 12, 13, 23, 18, 20, 31, 26, 28, 29, 39, 34, 36
        .byte 47, 42, 44, 50, 55
        .byte 62, 59, 9, 8, 14, 17, 16, 22, 19, 25, 24, 30, 33
        .byte 32, 38, 35, 41
        .assert * - pk_place = NPK, error, "pk_place: NPK keys"
pk_semi:
        .byte 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16
        .byte 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28

        .include "instr.inc"
        rts                     ; (voices_reset's end)

        .segment "HICODE"
; ---------------------------------------------------------------------------
; What is held, on the pianos and the status line

; held1: (held, once a frame) each piano's lit keys as the voices are; what
; changed drawn again
held1:  lda page                ; (SEQ, SOUND have no piano)
        cmp #PG_SEQ
        bcs :+
        lda t_hold
        beq :++
:       rts
:       jsr crd_clear
        lda kb_dirty            ; drawn whole after a change
        beq :+
        jsr pic_draw
        lda #0
        sta kb_dirty
        inc st_chg
:       ldx #KB_NOTES*2-1
        lda #0
:       sta litn,x
        dex
        cpx #$FF
        bne :-
        ldx vlast
@v:     lda v_state,x
        cmp #1
        bne @n
        lda v_lay,x             ; (a layer lights nothing of its own)
        bne @n
        lda v_ch,x
        and #CH_ARP|CH_SEQ      ; (the arpeggiator's, the sequencer's: lit
        cmp #1                  ;  only)
        lda #0
        bcs :+
        lda v_key,x
        jsr crd_add
        lda #$80
:       sta h_f
        lda v_ch,x
        and #1
        tay
        lda v_key,x
        jsr @place
        bcs @n
        lda litn,y              ; (held wins over the pedal's)
        lsr a
        bcs :+
        lda v_sus,x
        adc #1
        bne :++
:       rol a
:       ora h_f
        ora litn,y
        cmp #$83                ; (both: 1)
        bne :+
        lda #$81
:       sta litn,y
@n:     dex
        bpl @v
        ldx #63                 ; the chord: the keys that found no voice
:       lda pl_sn,x             ;  too
        bmi :+
        jsr crd_add
        lda pl_sm,x
        and #$20
        beq :+
        lda pl_s2,x
        jsr crd_add
        lda pl_s3,x
        jsr crd_add
:       dex
        bpl :--
        ldx #1                  ; the arpeggiator's notes: as the pedal's
@am:    stx h_x
        lda a_n,x
        beq @an
        sta h_n
        txa
        beq :+
        lda #NA
:       tax
@al:    lda a_srt,x
        jsr crd_add
        lda a_srt,x
        ldy h_x
        jsr @place
        bcs :++
        lda litn,y
        bne :+
        lda #2
:       ora #$80
        sta litn,y
:       inx
        dec h_n
        bne @al
@an:    ldx h_x
        dex
        bpl @am
        lda #0
        sta h_chg
        ldx #KB_NOTES*2-1
@k:     lda litn,x              ; held (bit 7): the status line's
        and #$80
        cmp h_on,x
        beq :+
        sta h_on,x
        inc h_chg
:       lda litn,x
        and #$7F
        cmp kb_lit,x
        beq @s
        sta kb_lit,x
        inc st_chg
        stx h_x
        ldy #0
        txa
        cmp #KB_NOTES
        bcc :+
        sbc #KB_NOTES
        iny
:       sty kb_k
        pha
        lda kb_mode,y
        beq @hid
        pla
        jsr kb_note
        jsr kb_cell
        jmp :+
@hid:   pla
:       ldx h_x
@s:     dex
        cpx #$FF
        bne @k
        jsr is_grid
        bcc :+
        jsr grid_held
:       jsr chord
        lda h_chg
        beq @r
        lda msg_t               ; (a message stays its time)
        ora armed
        bne @r
        jmp draw_held
@r:     rts
@place: sec                     ; note A on piano Y: Y its place in litn;
        sbc kb_base,y           ;  carry set: not on it
        bcc @pn
        cmp #KB_NOTES
        bcs @r
        cpy #0
        beq :+
        clc
        adc #KB_NOTES
:       tay
        clc
        rts
@pn:    sec
        rts

; chord: the name of the notes held (crd_, common/chordname.inc), when
; they are the same for CS_STILL frames: Cm7, C/E; three notes at least
CS_STILL = 5
chord:  lda crd_low
        cmp cs_low
        bne @new
        lda crd_m
        cmp cs_m
        bne @new
        lda crd_m+1
        cmp cs_m+1
        bne @new
        lda cs_cnt
        cmp #CS_STILL
        bcs @r
        inc cs_cnt
        cmp #CS_STILL-1
        beq @see
@r:     rts
@new:   lda crd_low
        sta cs_low
        lda crd_m
        sta cs_m
        lda crd_m+1
        sta cs_m+1
        lda #0
        sta cs_cnt
        rts
@see:   ldx #CS_ROW
        ldy #CS_COL
        jsr at
        ldy #CS_W-1
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
        jsr crd_find
        ror cs_no               ; (bit 7: no name)
        lda crd_n
        cmp #3
        bcc @r
        lda cs_no
        bpl :+
        lda #'?'
        jmp putc
:       lda crd_root
        jsr @note
        ldx crd_type
        lda crd_txt_lo,x
        ldy crd_txt_hi,x
        jsr puts
        lda crd_bass
        cmp crd_root
        beq @r
        lda cur+S_LAY           ; (BASSES: a chord's key alone has no bass)
        cmp #LAY_BAS
        bne :+
        lda m_z
        clc
        adc #11
        cmp crd_low
        bcc @r
:       lda #'/'
        jsr putc
        lda crd_bass
@note:  asl a
        tay
        lda txt_notes,y
        jsr putc
        lda txt_notes+1,y
        cmp #'#'
        bne :+
        jmp putc
:       rts

; draw_held: the notes held on the status line
draw_held:
        jsr msg_blank
        ldx #STA_ROW
        ldy #1
        jsr at
        lda #0
        sta h_n
        ldx #0
@l:     stx h_x
        lda h_on,x
        beq @n
        lda h_n                 ; (eight at most)
        cmp #8
        bcs @r
        cmp #0
        bne :+
        lda #<txt_held
        ldy #>txt_held
        jsr puts
:       inc h_n
        ldy #0
        lda h_x
        cmp #KB_NOTES
        bcc :+
        sbc #KB_NOTES
        iny
:       clc
        adc kb_base,y
        jsr put_note
@n:     ldx h_x
        inx
        cpx #KB_NOTES*2
        bne @l
        lda h_n
        bne @r
        lda #<txt_ready
        ldy #>txt_ready
        jmp puts
@r:     rts

; put_note: note A (12-127) as C-3 and a space
put_note:
        jsr put_n3
        lda #' '
        jmp putc
put_n3: ldx #<-1
        sec
:       inx
        sbc #12
        bcs :-
        adc #12
        asl a
        tay
        dex                     ; (MIDI 12 is C-0)
        lda txt_notes,y
        jsr putc
        iny
        lda txt_notes,y
        jsr putc
        txa
        ora #'0'
        jmp putc

; status: a light for each voice on row V_ROW: free, held, let go, a held
; note's layer or bar (it gives way to a new note); a space, then a red box
; when a manual has only held notes' own voices left (as v_full: a new note
; would cut one of them); a message's time over: the notes held again
status: ldx vlast
        lda #0                  ; (the SIDs with a voice to take)
        sta vl_free
@v:     ldy v_state,x
        cpy #1
        bne @fr
        lda v_lay,x
        beq @own
        ldy #3
@fr:    lda v_cbit,x
        ora vl_free
        sta vl_free
@own:   lda vl_ch,y
        sta SCREEN+V_ROW*40+1,x
        lda vl_col,y
        sta COLRAM+V_ROW*40+1,x
        dex
        bpl @v
        ldy #COL_PAPER
        ldx #1
@m:     lda m_set,x
        beq @mn                 ; (no SIDs of its own)
        and vl_free
        bne @mn
        ldy #COL_FULL
@mn:    dex
        bpl @m
        tya
        ldx vlast
        sta COLRAM+V_ROW*40+3,x
        lda #CH_BLOCK
        sta SCREEN+V_ROW*40+3,x
        lda msg_t
        beq :+
        dec msg_t
        beq msg_off
:       rts
msg_off:
        lda #0
        sta msg_t
        jmp draw_held

; pedal_show: SUSTAIN lit while the pedal is down
pedal_show:
        lda ped
        cmp ped_s
        beq :+
        sta ped_s
        jmp draw_sust
:       rts

        .segment "CODE"
; ---------------------------------------------------------------------------
; The screen

draw_screen:
        jsr kb_hide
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
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        ldx #0
        ldy #2
        lda #<txt_title
        sta cp
        lda #>txt_title
        jsr putsat
        ldx #0                  ; the file open
:       cpx olen
        bcs :+
        lda oname,x
        jsr putc
        inx
        bne :-
:
.ifdef FEEDBACK
        jsr fb_icon
.endif
        lda #<bar2
        ldy #>bar2
        ldx #BAR2_ROW
        jsr draw_bar
        lda #<tabs
        ldy #>tabs
        ldx #TAB_ROW
        jsr draw_bar
        ldx page                ; the page's tab lit
.ifdef HARMONIC
        cpx #PG_SOUND           ; (BARS and SHAPE, or the list)
        bne :+
        lda h_pg
        lsr a
        beq :+
        inx
:
.endif
        ldy tab_s,x
        lda tab_n,x
        tax
        lda #COL_SEL
:       sta COLRAM+TAB_ROW*40,y
        iny
        dex
        bne :-
.ifndef HARMONIC                ; (HARMONIC: BARS's tab has the room; the lights)
        ldx #TAB_ROW            ; the SIDs
        ldy #34
        jsr at
        lda nsid
        ora #'0'
        jsr putc
        lda #<txt_sids
        ldy #>txt_sids
        ldx nsid
        dex
        bne :+
        lda #<txt_sid
        ldy #>txt_sid
:       jsr puts
.endif
        jsr draw_modes
        jsr draw_body
        lda msg_t
        ora armed
        beq :+
        jmp msg_draw
:       jmp draw_held

; draw_modes: the setups' row and the toggles'
draw_modes:
        lda #<bar1
        ldy #>bar1
        ldx #BAR_ROW
        jsr draw_bar
        lda curset              ; the setup taken lit
        beq :+
        asl a
        tax
        lda #COL_SEL
        sta COLRAM+BAR_ROW*40+18,x
:       lda armed
        beq @lay
        ldx #3
        lda #COL_ON
:       sta COLRAM+BAR_ROW*40+15,x
        dex
        bpl :-
@lay:   lda #<bar3
        ldy #>bar3
        ldx #HELP_ROW
        jsr draw_bar
        lda cur+S_FLAGS
        and #FL_ARP
        beq @na
        ldx #2
        ldy #5
        jsr lit_h
@na:    lda cur+S_FLAGS
        and #FL_HOLD
        beq @nh
        ldx #3
        ldy #9
        jsr lit_h
@nh:    lda q_on                ; PLAY, REC
        beq @np
        ldx #4
        ldy #14
        jsr lit_h
@np:    lda q_rec
        beq @nr
        ldx #2
        ldy #20
        jsr lit_h
@nr:    lda cur+S_FLAGS
        and #FL_SLIDE
        beq @ns
        ldx #4
        ldy #24
        jsr lit_h
@ns:    lda d_on                ; DRUMS, FILL
        beq @nd
        ldx #4
        ldy #30
        jsr lit_h
@nd:    lda d_fl
        ora d_req
        beq @nf
        ldx #3
        ldy #36
        jsr lit_h
@nf:    lda cur+S_LAY           ; the layout's name into its button
        asl a
        asl a
        asl a
        tax
        ldy #0
:       lda lay_nm,x
        sta bar_lay_n,y
        inx
        iny
        cpy #8
        bne :-
        lda #<bar_lay
        ldy #>bar_lay
        ldx #MODE_ROW
        jsr draw_bar
        lda cur+S_FLAGS
        and #FL_COUPLE
        beq @nc
        ldx #8
        lda #COL_ON
:       sta COLRAM+MODE_ROW*40+12,x
        dex
        bpl :-
@nc:    lda cur+S_FLAGS
        and #FL_UNISON
        beq draw_sust
        ldx #8
        lda #COL_ON
:       sta COLRAM+MODE_ROW*40+22,x
        dex
        bpl :-
draw_sust:
        ldx #6
        lda #COL_BTN
        ldy ped
        beq :+
        lda #COL_ON
:       sta COLRAM+MODE_ROW*40+32,x
        dex
        bpl :-
        rts

        .pushseg
        .segment "MIDCODE2"
; lit_h: X + 1 cells from column Y of the toggles' row lit
lit_h:  lda page
        cmp #PG_SOUND           ; (its row there one lower; the last page)
        tya
        bcc :+
        adc #39
        tay
:       lda #COL_ON
        sta COLRAM+HELP_ROW*40,y
        iny
        dex
        bpl :-
        rts
        .assert PG_SOUND = NPAGES-1, error, "lit_h: PG_SOUND the last"
        .popseg

; draw_body: the page: the manuals and the pianos, or the list and the
; fields
draw_body:
        jsr g_last
        ldx #F_ROW              ; the rows blank
@r:     ldy #0
        jsr at
        ldy #39
:       lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        dey
        bpl :-
        inx
        cpx #KB_TOP
        bne @r
        sty cs_low              ; (the chord's name again)
        lda page
        cmp #PG_SEQ
        bne :+
        jsr kb_hide
        jmp draw_seq
:       cmp #PG_DRUM
        bne :+
        jsr kb_hide
        jmp draw_drum
:
        cmp #PG_SOUND
        bne @play
        jsr kb_hide
.ifdef HARMONIC
        jsr on_bars
        bcs :+
        jmp h_draw
:       jsr h_btn
.endif
        ldx #0                  ; SOUND: the words
@w:     stx d_i
        cpx #4                  ; (the lower's, the split: when there)
        bcc @wd
        cpx #8
        bcc @wl
        jsr fld_split
        bne @wd
        beq @wn
@wl:    lda two
        beq @wn
@wd:    lda sw_t,x
        pha
        lda sw_row,x
        tax
        ldy #20
        pla
        jsr @word
@wn:    ldx d_i
        inx
        cpx #9
        bne @w
        jsr draw_fields
        jmp list_cur
@play:  cmp #PG_ARP
        bne @pl
        ldx #SA_N-1             ; ARP: the words
@a:     stx d_i
        ldy aw_col,x
        lda aw_row,x
        pha
        txa
        clc
        adc #W_ARP
        sta d_w
        pla
        tax
        lda d_w
        jsr @word
        ldx d_i
        dex
        bpl @a
        bmi @pe
@pl:    ldx #0                  ; PLAY: the words
@p:     stx d_i
        cpx #8                  ; (the split's)
        bne :+
        jsr fld_split
        bne @pw
        beq @pn
:       cpx #4                  ; (the lower manual's)
        bcc @pw
        lda two
        beq @pn
@pw:    lda pw_t,x
        pha
        ldy pw_col,x
        lda pw_row,x
        tax
        pla
        jsr @word
@pn:    ldx d_i
        inx
        cpx #9
        bne @p
@pe:    ldx #CS_ROW
        ldy #CS_COL-6
        lda #W_CHORD
        jsr @word
        jsr draw_fields
        jsr pic_draw
        lda #0
        sta kb_dirty
        lda kb_on
        bne :+
        jsr is_grid
        bcs :+
        jsr kb_show
:       rts
; the word A at row X, column Y; words 0 and 1 the manuals' names as the
; layout has them
@word:  sta d_w
        jsr at
        lda d_w
        cmp #12                 ; (SPLIT; BASSES: FROM)
        bne :+
        ldx cur+S_LAY
        beq @wt
        lda #W_FROM
        bne @wt
:       cmp #2
        bcs @wt
        jsr man_word
@wt:    tax
put_w:  lda w_lo,x              ; the word X
        ldy w_hi,x
        jmp puts
; man_word: manual A (0 the upper, 1 the lower): its word
man_word:
        ldx cur+S_LAY           ; (BASSES: CHORD, BASS; JANKO, HARMONY:
        cpx #LAY_BAS            ;  KEYS, WITH)
        bcc @mw
        beq :+
        clc
        adc #2
:       tax
        lda mw_t,x
        rts
@mw:    sta d_w
        asl a                   ; the upper (0): PIANO, RIGHT, UPPER; the
        adc d_w                 ;  lower (1): WITH, LEFT, LOWER (x 3)
        ldx cur+S_LAY
        beq :+
        adc #4
        rts
:       ldx cur+S_SPLIT
        beq :+
        adc #1
:       adc #2
        rts

draw_fields:
        ldx #0
:       txa
        pha
        jsr fld_there
        beq :+
        jsr draw_field
:       pla
        tax
        inx
        cpx #NFIELDS
        bne :--
        rts

; draw_field: field X's value, lit when it is the chosen one
draw_field:
        stx d_f
        jsr fld_there
        bne :+
        rts
:       lda #COL_PAPER
        cpx fsel
        bne :+
        lda #COL_SEL
:       sta d_c
        cpx #F_MIX
        bcc :+
        jmp draw_mix
:       cpx #F_RHY
        bcs :++
        cpx #F_STEP             ; (the steps, the song: their own)
        bcc :++
        bne :+
        lda q_cur
        jmp draw_step
:       jmp draw_song
:       jsr fld_at              ; its place
        tax
        jsr at
        ldx d_f
        jsr fld_w
        jsr @paint
        ldx d_f
        cpx #F_SPLIT
        bcc :+
        bne @arp
        jmp @split
:
        jsr fld_man
        sta d_m
        lda d_f
        and #3
        beq @snd
        cmp #SM_OCT
        beq @oct
        cmp #SM_VOL
        beq @vol
        ldy #0                  ; the SIDs: a digit each, lit when in
@s:     lda chip_bit,y
        ldx d_m
        and m_set,x
        beq :+
        lda d_c
        cmp #COL_SEL
        beq @sc
        lda #COL_ON
        bne @sc
:       lda #COL_BTN
@sc:    sta (ep),y
        tya
        clc
        adc #$B1                ; (1)
        sta (dp),y
        iny
        cpy nsid
        bne @s
        rts
@oct:   lda cur+SM_OCT,y
        ora #'0'
        jmp putc
@vol:   lda cur+SM_VOL,y
        jmp put2
@snd:   ldx d_m
        lda m_snd,x
        jmp put_snd
@arp:   cpx #F_SEQ
        bcc :++
        cpx #F_RHY
        bcc :+
        jmp draw_dfld
:       jmp @seq
:       ldy cur+S_ARP-F_ARP,x
        cpx #F_ARP+SA_ORD
        bcc @am
        beq @ao
        cpx #F_ARP+SA_RATE
        bcc @ad
        beq @ar
        cpx #F_ARP+SA_GATE
        beq @ag
        tya
        jmp put3
@am:    ldx #W_BOTH
        cpy #2
        bcc :+
        lda two
        bne @aw
        tay
:       tya
        ldx two
        bne :+
        txa
:       jsr man_word
        tax
@aw:    jmp put_w
@ao:    tya
        adc #W_ORD-1            ; (carry set)
        tax
        bne @aw
@ar:    tya
        adc #W_RATE-1
        tax
        bne @aw
@ad:    tya
        ora #'0'
        jmp putc
@ag:    ldx #W_TIED
        cpy #10
        beq @aw
        tya
        ora #'0'
        jsr putc
        lda #<txt_0pc
        ldy #>txt_0pc
        jmp puts
@seq:   cpx #F_PAT
        bcs @sp
        ldy cur+S_ARP-F_ARP,x
        cpx #F_SEQ+SQ_RATE
        bcc @am
        beq @ar1
        cpx #F_SEQ+SQ_SWING
        bcc @ag
        beq @sw
        cpx #F_SEQ+SQ_KEYS
        bcs @sk
        ldx #W_SEQ              ; PATTERN, SONG
        tya
        beq @awj
        ldx #W_SEQ+5
        bne @awj
@sk:    ldx #W_SEQ+7            ; PLAY, TRANSP
        tya
        beq @awj
        inx
@awj:   jmp put_w
@ar1:   tya
        clc
        adc #W_RATE
        tax
        bne @awj
@sw:    tya                     ; 50% + 5 x it
        sta d_w
        asl a
        asl a
        adc d_w
        adc #50
        jsr put2
        lda #'%'
        jmp putc
@sp:    ldx q_pat
        bcc @awj
        lda d_f
        cmp #F_LEN
        beq :+
        txa
        clc
        adc #'1'
        jmp putc
:       lda q_lens,x
        jmp put2
@split: lda cur+S_LAY           ; (BASSES: the first column's)
        beq :+
        ldx cur+S_SPLIT
        lda g_fif,x
        asl a
        tay
        lda g_nam,y
        jsr putc
        iny
        lda g_nam,y
        jmp putc
:       lda cur+S_SPLIT
        bne :+
        lda #<txt_off
        ldy #>txt_off
        jmp puts
:       lda #<txt_left          ; LEFT OF Q: the key's letter
        ldy #>txt_left
        jsr puts
        ldx #NPK
:       dex
        lda pk_semi,x
        cmp cur+S_SPLIT
        bne :-
        lda pk_let,x
        jmp putc
@paint: tay                     ; A cells in the colour, blank
        dey
:       lda #CH_BLOCK
        sta (dp),y
        lda d_c
        sta (ep),y
        dey
        bpl :-
        rts

        .pushseg
        .segment "RODATA"
; the fields' places, PLAY's then SOUND's
f_row:  .byte 5, 6, 6, 6, 7, 8, 8, 8, 10
aw_row: .byte 6, 7, 8, 6, 7, 8          ; (ARP's, its words' too)
        .byte 5, 6, 7, 6, 7, 7, 5, 6, 10, 8     ; SEQ's
        .byte 5, 6, 6                   ; DRUMS'
        .byte MIX_ROW, MIX_ROW, MIX_ROW
        .byte 6, 7, 8, 9, 12, 13, 14, 15, 17
        .byte 5, 5                      ; TEMPO on SEQ, DRUMS
f_col:  .byte 7, 11, 18, 27, 7, 11, 18, 27, 7
        .byte 9, 9, 9, 28, 28, 28
        .byte 20, 20, 20, 33, 6, 33, 9, 9, 4, 6
        .byte 9, 9, 28
        .byte 1, 15, 27
        .byte 20, 28, 28, 28, 20, 28, 28, 28, 28
        .byte 33, 28
f_w:    .byte NM_LMAX+4, 1, 2, 8
        .res F_SPLIT-4
        .byte 9                         ; the split, ARP's
        .byte 5, 9, 1, 5, 4, 3
        .byte 5, 5, 4, 3, 7, 6, 1, 2, 0, 0      ; (the steps, the song: seq_click)
        .byte 10, 10, 10
        .byte 6+MIX_N, 4+MIX_N, 6+MIX_N
aw_col: .byte 1, 1, 1, 21, 21, 21
CS_ROW = KB_TOP-2                       ; the chord's name
CS_COL = 24
CS_W   = 11                              ; (to the staff)
; the words: PLAY's (row, column, word), SOUND's (column 20)
pw_row: .byte 5, 6, 6, 6, 7, 8, 8, 8, 10
pw_col: .byte 1, 7, 14, 22, 1, 7, 14, 22, 1
pw_t:   .byte 0, 9, 10, 11, 1, 9, 10, 11, 12
sw_row: .byte 5, 7, 8, 9, 11, 13, 14, 15, 17
sw_t:   .byte 0, 13, 14, 11, 1, 13, 14, 11, 12
.define WORDS w_pia, w_pia, w_pia, w_rgt, w_upp, w_wth, w_lft, w_low, w_snd, w_oct, w_vol, w_sids, w_spl, w_octv, w_volu, w_plays, w_order, w_octs, w_rate, w_gate, w_tempo, w_chord, w_both, w_tied, w_up, w_down, w_updn, w_asp, w_rnd, w_chord, w_r4, w_r4t, w_r8, w_r8t, w_r16, w_r16t, w_r32, w_r32t, w_patt, w_len, w_swing, w_loop, w_keys, w_song, w_hint, w_play, w_trans, w_bass, w_from
W_ARP   = 15
W_CHORD = 21
W_BOTH  = 22
W_TIED  = 23
W_ORD   = 24
W_RATE  = 30
W_SEQ   = 38
W_BASS  = 47
W_FROM  = 48
w_lo:   .lobytes WORDS
w_hi:   .hibytes WORDS
w_pia:  .byte "PIANO", 0
w_rgt:  .byte "RIGHT", 0
w_upp:  .byte "UPPER", 0
w_wth:  .byte "WITH", 0
w_lft:  .byte "LEFT", 0
w_low:  .byte "LOWER", 0
w_snd:  .byte "SOUND", 0
w_oct:  .byte "OCT", 0
w_vol:  .byte "VOL", 0
w_sids: .byte "SIDS", 0
w_spl:  .byte "SPLIT", 0
w_octv: .byte "OCTAVE", 0
w_volu: .byte "VOLUME", 0
w_plays: .byte "PLAYS", 0
w_order: .byte "ORDER", 0
w_octs: .byte "OCTAVES", 0
w_rate: .byte "RATE", 0
w_gate: .byte "GATE", 0
w_tempo: .byte "TEMPO", 0
w_chord: .byte "CHORD", 0
w_both: .byte "BOTH", 0
w_tied: .byte "TIED", 0
w_updn: .byte "UP+"
w_down: .byte "DOWN", 0
w_up:   .byte "UP", 0
w_asp:  .byte "AS PLAYED", 0
w_rnd:  .byte "RANDOM", 0
w_r4:   .byte "1/4", 0
w_r4t:  .byte "1/4T", 0
w_r8:   .byte "1/8", 0
w_r8t:  .byte "1/8T", 0
w_r16:  .byte "1/16", 0
w_r16t: .byte "1/16T", 0
w_r32:  .byte "1/32", 0
w_r32t: .byte "1/32T", 0
w_patt: .byte "PATTERN", 0
w_len:  .byte "LENGTH", 0
w_swing: .byte "SWING", 0
w_loop: .byte "LOOP", 0
w_keys: .byte "KEYS", 0
w_song: .byte "SONG", 0
w_hint: .byte "+ - NOTE   REC: SPACE REST  = TIE  DEL", 0
w_play: .byte "PLAY", 0
w_trans: .byte "TRANSP", 0
w_bass: .byte "BASS", 0
w_from: .byte "FROM", 0
mw_t:   .byte W_CHORD, W_BASS, W_SEQ+4, 5
txt_0pc: .byte "0%", 0
pk_let: .byte "ZSXDCVGBHNJM,L.;/Q2W3ER5T6Y7UI9O0P"
        .popseg

; draw_bar: the text at A/Y as buttons on row X (KLANG's): ^K the key K
; (shown, in the key's colour), {K the key K (the next letter in the key's
; colour), ~K the key K (not shown); a space the paper, no key; | a space
; of the button; letters with no key on the paper. The keys by column in
; bar_key, 40 for each of the rows bar_rows
draw_bar:
        sta cp
        sty cp+1
        stx bi
        ldy #4
:       lda bar_rows,y
        cmp bi
        beq :+
        dey
        bne :-
:       lda bar_off,y
        sta bko
        tya                     ; (BAR2, HELP on SOUND: a row lower)
        lsr a
        bcs :+
        beq :+
        lda page
        cmp #PG_SOUND
        bne :+
        inx
:
        ldy #0
        jsr at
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
        lda (cp),y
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
        lda (cp),y
        sta key
        inc bi
        jmp @n
:       cmp #' '
        bne :+
        jsr @blank
        jmp @n
:       cmp #'|'
        bne :+
        lda #' '
:       jsr scr_rev
        ldy bcol
        sta (dp),y
        lda key                 ; (no key: a word on the paper)
        beq @pap
        lda kcol
        bne @col
        lda #COL_BTN
        bne @col
@pap:   lda #COL_PAPER
@col:   sta (ep),y
        lda #0
        sta kcol
        jsr @k
        jmp @n
@rest:  ldy bcol
        cpy #40
        bcs @r
        jsr @blank
        jmp @rest
@blank: ldy bcol
        lda #CH_BLOCK
        sta (dp),y
        lda #COL_PAPER
        sta (ep),y
        lda #0
        sta key
@k:     lda bcol
        clc
        adc bko
        tax
        lda key
        sta bar_key,x
        inc bcol
@r:     rts
bar_rows: .byte BAR_ROW, MODE_ROW, BAR2_ROW, TAB_ROW, HELP_ROW   ; (0, 2: even ones move)
bar_off:  .byte 0, 40, 80, 120, 160

; ---------------------------------------------------------------------------
; The SOUND page's list

; list_cur: the bank of the chosen manual's sound drawn, and the banks'
; letters above it
list_cur:
        lda page
        cmp #PG_SOUND
        beq :+
        rts
:
.ifdef HARMONIC
        jsr on_bars
        bcs :+
        jmp h_list
:       jsr h_bank
.endif
        jsr cur_man
        tax
        lda m_snd,x
        sta l_cur
        and #<~(L_ROWS-1)
        sta l_top
        ldx #14
@b:     txa
        asl a
        asl a
        asl a
        asl a
        ldy #COL_PAPER
        cmp lib_n
        bcs @no                 ; (past the last: blank)
        ldy #COL_BTN
        cmp l_top
        bne :+
        ldy #COL_SEL
:       txa
        clc
        adc #$81                ; ("A" reversed)
        .byte $2C
@no:    lda #CH_BLOCK
        sta SCREEN+(L_ROW-1)*40+L_HC,x
        tya
        sta COLRAM+(L_ROW-1)*40+L_HC,x
        dex
        bpl @b
        lda l_top
        jsr nm_at
        ldx #0
@row:   stx li
        txa
        clc
        adc #L_ROW
        tax
        ldy #L_COL
        jsr at
        lda li
        ora l_top
        cmp lib_n
        bcc @snd
        lda #COL_PAPER
        jsr @bl
        jmp @n
@snd:   ldx #COL_PAPER
        cmp l_cur
        bne :+
        ldx #COL_SEL
:       txa
        jsr @bl
        lda li
        jsr put_no
        lda #' '
        jsr putc
        ldy #NM_LMAX
        jsr nm_next
@n:     ldx li
        inx
        cpx #L_ROWS
        bne @row
        rts
@bl:    sta d_c
        ldy #L_W-1
:       lda #CH_BLOCK
        sta (dp),y
        lda d_c
        sta (ep),y
        dey
        bpl :-
        rts

; put_snd: sound A: C05 (its bank, its number there), and its name; put_no:
; the number alone
put_snd:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        clc
        adc #'A'
        jsr putc
        pla
        pha
        jsr put_no
        lda #' '
        jsr putc
        pla
        ldy #NM_LMAX
        jmp nm_show
put_no: and #L_ROWS-1
        clc
        adc #1
        jmp put2

; ---------------------------------------------------------------------------
; The mouse

; mouse: the pointer follows the mouse. A click on a button: carry set, A
; its key; on a field, the list, the scroll bar or a piano: done here,
; carry clear. A key of the piano sounds until the button is let go, and
; the next ones as the pointer goes over them
mouse:  lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq :+
        lda mouse_on
        bne :+
        inc mouse_on
        jsr pointer_on
:       jsr wheel_poll          ; the wheel: the value under the pointer a
        lda wheel               ;  step; else SOUND's list, a sound a notch
        beq :+
        jsr wh_val
:       lda in_p1               ; the left button: pressed, let go, held
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        bne @chg
        txa
        beq @no
        jsr mouse_cell
.ifdef HARMONIC
        lda h_drag
        beq :+
        jsr h_pull
        jmp @no
:
.endif
        lda mx_drag
        beq :+
        jsr mix_pull
        jmp @no
:       lda ms_key              ;  a key, a note: the one it is on now
        cmp #$FF
        beq :+
        jsr g_hit
        bcs @no
        jmp @key
:       lda ms_note
        cmp #$FF
        beq @no
        jsr kb_hit
        bcs @no
        jmp @note
@chg:   txa
        bne @down
        lda #$FF
        sta ms_note
        sta ms_key
        lda #0
        sta mx_drag
.ifdef HARMONIC
        sta h_drag
.endif
@no:    clc
        rts
@down:  lda mouse_on
        beq @no
        jsr mouse_cell
        ldy mc_col
        lda mc_row
        bne @bars
        cpy #0                  ; the title bar: the close box, the @
        beq @close
.ifdef FEEDBACK
        cpy #39
        bne @no
        lda #FB_KEY
        sec
        rts
.else
        bne @no
.endif
@close: lda #KEY_CLOSE
        sec
        rts
@bars:  ldx page                ; (SOUND: BAR2, HELP a row lower)
        cpx #PG_SOUND
        bne :+
        cmp #BAR2_ROW
        bcc :+
        cmp #TAB_ROW
        bcs :+
        sbc #0
        cmp #BAR2_ROW           ; (BAR2_ROW itself: the list's)
        bcs :+
        adc #1
        bne @list
:       ldx #4                  ; a row of buttons
:       cmp bar_rows,x
        beq @bar
        dex
        bpl :-
        ldx page
        cpx #PG_SOUND
        beq @list
        cpx #PG_DRUM
        bne :+
        jsr drum_click          ; a rhythm
        lda mc_row
        bcc @fldj
        clc
        rts
@fldj:  jmp @fld
:       cpx #PG_SEQ
        bne :+
        jsr seq_click           ; the steps, the song
        lda mc_row
        bcc @fldj
        clc
        rts
:       jsr is_grid             ; the C64's keys
        bcc :+
        jsr g_hit
        bcc @key
        lda mc_row
        bcs @fld
:       jsr kb_hit              ; the piano
        bcc @note
        bcs @fld
@key:   sta ms_key
        clc
        rts
@note:  adc kb_base,y           ; (carry clear)
        sty ms_man
        sta ms_note
        clc
        rts
@bar:   tya
        clc
        adc bar_off,x
        tax
        lda bar_key,x           ; (no key there: carry clear)
        cmp #1
        rts
.ifdef HARMONIC
@list:  jsr h_click
        bcs :+
        rts
:       jsr on_bars
        bcc @fld
        ldy mc_col
        lda mc_row
        cpy #L_COL+L_W
.else
@list:  cpy #L_COL+L_W          ; the list, the banks' letters
.endif
        bcs @fld
        sec
        sbc #L_ROW
        bcc @let
        cmp #L_ROWS
        bcs @fld
        adc l_top               ; (carry clear)
        cmp lib_n
        bcs @r
        jsr snd_set_a
        jmp @r
@let:   cmp #<-1
        bne @r
        tya
        sbc #L_HC
        bcc @r
        cmp #15
        bcs @r
        asl a
        asl a
        asl a
        asl a
        cmp lib_n
        bcs @r
        sta l_top
        lda l_cur               ; (the same place in it)
        and #L_ROWS-1
        ora l_top
        jsr snd_to
@r:     clc
        rts
@fld:   jsr fld_hit             ; a field
        bcs @hit
@none:  clc
        rts
@hit:   ldx fi
        cpx #F_MIX
        bcc :++
        cpx fsel
        beq :+
        jsr fld_sel
        ldx fi
:       jsr mix_click
        clc
        rts
:       cpx fsel
        beq @again
        jsr fld_sel
        jsr @sid
        clc
        rts
@again: jsr @sid
        bcs @none
        lda page                ; the chosen sound clicked: the list
        bne @none
        lda fi
        and #3
        bne @none
        lda fi
        cmp #F_SPLIT
        beq @none
        lda #KEY_RETURN
        sec
        rts
@sid:   lda fi                  ; a SID's digit: in or out (carry set)
        cmp #F_SPLIT
        bcs @sn
        and #3
        cmp #SM_SIDS
        bne @sn
        ldx fi
        lda fset
        jsr sid_tog
        sec
        rts
@sn:    clc
        rts

; fld_hit: carry set: fi the field under the pointer (mc_col, mc_row), fset
; the place in it
fld_hit:
        ldx #NFIELDS-1
@f:     stx fi
        jsr fld_there
        beq @fn
        jsr fld_at
        cmp mc_row
        bne @fn
        sty fmax
        lda mc_col
        sec
        sbc fmax
        bcc @fn
        sta fset                ; (the place in it)
        jsr fld_w
        sta fmax
        lda fset
        cmp fmax
        bcc @y
@fn:    ldx fi
        dex
        bpl @f
        clc
        rts
@y:     sec
        rts

; wh_val: a notch of the wheel (not 0)
wh_val: jsr mouse_cell
.ifdef HARMONIC
        jsr on_bars
        bcs :+
        lda wheel
        jsr h_wheel
        bcc @r
:
.endif
        lda #5                  ; (its word left of it is it too)
        ldx mc_col
        cpx #20
        bcc :+
        lda #9
:       sta d_c
@w:     jsr fld_hit
        bcs :+
        inc mc_col
        dec d_c
        bne @w
        beq @list
:       ldx fi
        cpx fsel
        beq :+
        jsr fld_sel
:       lda fsel                ; (a sound: down the next, as the list's)
        cmp #F_SPLIT
        bcs :+
        and #3
        beq @snd
:       lda wheel               ; up: more
        eor #$80
        jmp fld_step
@list:  lda page
        cmp #PG_SOUND
        bne @r
@snd:   lda wheel               ; (its sign)
        asl a
        lda #1
        bcc :+
        lda #<-1
:       jmp snd_step
@r:     rts

; fld_at: A, Y: field X's row and column on this page (X kept); fld_w: A
; its cells
fld_at: stx d_w
        lda page
        cmp #PG_SEQ
        bne :+
        cpx #F_TEMPO            ; (SEQ's)
        bne @at
        ldx #NFIELDS+9
        bne @at
:       cmp #PG_DRUM            ; (DRUMS')
        bne :+
        cpx #F_TEMPO
        bne @at
        ldx #NFIELDS+10
        bne @at
:       cmp #PG_SOUND
        bne @at
.ifdef HARMONIC
        jsr on_bars              ; (BARS: rows 4, 5)
        bcs :+
        txa
        lsr a
        lsr a
        adc #F_ROW-1
        ldy #8
        rts
:
.endif
        txa
        clc
        adc #NFIELDS
        tax
@at:    lda f_col,x
        tay
        lda f_row,x
        ldx d_w
        rts
fld_w:  txa
        tay
        cpx #F_SPLIT
        bcs :+
        and #3
        tay
:       lda f_w,y
        cpy #SM_SIDS
        bne :+
        lda nsid
:       rts

; ---------------------------------------------------------------------------
; Files

; io_begin: before a drive is used, or another screen: nothing sounds, no
; splits, no sprites, the KERNAL's interrupt; io_end: ours again (the
; program draws its screen)
io_begin:
        jsr silence
        jsr kb_hide
        lda #0
        sta VIC_SPREN
        jmp irq_off
io_end: lda #COL_INK
        sta VIC_BG0
        ldx #7                  ; (the keys held meanwhile are new)
        lda #0
        sta NDX
        sta mb_prev
:       sta mat,x
        sta mprev,x
        sta msup,x
        dex
        bpl :-
        jsr irq_on
        jsr wait_frame
        jsr wait_frame
        jsr mouse_init
        lda mouse_on
        beq :+
        jsr pointer_on
:       rts

; choose: the file chooser; carry set: cancelled. The screen drawn again
choose: jsr io_begin
        lda drive
        sta ch_drive
        jsr chooser             ; (in our font: its skin is ours)
        php
        jsr io_end
        jsr draw_screen
        plp
        rts

.ifndef HARMONIC
; name_lib, name_org: the name into nbuf, nlen; dr its drive
name_lib:
        ldx libdrv
        stx dr
        ldx #0
        beq nm_put
.endif
name_org:
        ldx drive
        stx dr
        ldx #oname-lname
nm_put: ldy #0
:       lda lname,x
        beq :+
        sta nbuf,y
        inx
        iny
        cpy #NAME_MAX
        bne :-
:       sty nlen
        rts

.ifndef HARMONIC
gm_name:
        ldx #NAME_MAX-1
:       lda txt_gm,x
        sta lname,x
        dex
        bpl :-
        rts

        .segment "HICODE"
; load_lib: the library lname read into LIB and checked; else the built-in
; sounds
load_lib:
        lda #<txt_loading
        ldy #>txt_loading
        jsr msg
        jsr io_begin
        jsr ll_load
        pha
        jsr io_end
        jsr hold
        jsr changed
        jsr draw_screen
        pla
        beq @ok
        cmp #1
        beq @bad
        ldy stlen               ; "62,FILE NOT FOUND: BUILT-IN"
        ldx #0
:       lda txt_nolib,x
        sta stbuf,y
        beq :+
        iny
        inx
        bne :-
:       lda #<stbuf
        ldy #>stbuf
        jmp msg_e
@ok:    lda #<txt_libok
        ldy #>txt_libok
        jmp msg
@bad:   lda #<txt_libbad
        ldy #>txt_libbad
        jmp msg_e
ll_load:                        ; A: 0 read, 1 not a library, 2 the drive's
        jsr name_lib            ;  error (stbuf)
        lda #8                  ; its first bytes alone first (another
        ldy #>LIB               ;  file, long, refused at once)
        jsr @rd
        bcc @nl
        beq @err
        ldx #3
:       lda LIB,x
        cmp txt_in64,x
        bne @nl
        dex
        bpl :-
        lda #0
        ldy #>LIB_END
        jsr @rd
        bcc @all
        beq @err
        bne @nl                 ; (too long)
@rd:    sta lim                 ; the file read into LIB as far as A/Y;
        sty lim+1               ;  carry set: Z the drive's error, else too
        lda #<LIB               ;  long
        sta lp
        lda #>LIB
        sta lp+1
        jmp read_file
@all:        jsr lib_check
        bcs @nl
        lda #$40
        sta lib_ok
        lda #0
        sta l_top
        rts
@nl:    jsr lib_builtin
        lda #1
        rts
@err:   ldy stlen               ; (its words, not the track and sector)
        cpy #20
        bcc :+
        lda #17
        sta stlen
:       jsr lib_builtin
        lda #2
        rts

.endif
; load_org: the setups oname: what plays, the eight, the library they name
load_org:
        lda #<txt_loading
        ldy #>txt_loading
        jsr msg
        jsr io_begin
        jsr name_org
        lda #<rbuf
        sta lp
        lda #>rbuf
        sta lp+1
.ifdef HARMONIC
RB_END = rbuf+ORG_N+H_OWN*17+1
.else
RB_END = rbuf+ORG_N+1
.endif
        lda #<RB_END
        sta lim
        lda #>RB_END
        sta lim+1
        jsr read_file
        php
        pha
        jsr io_end
        pla
        plp
        bcc @read
        cmp #1
        beq @bad
        jsr draw_screen
        jmp status_msg
@bad:   lda #0                  ; (not that file's)
        sta olen
        jsr draw_screen
        lda #<txt_orgbad
        ldy #>txt_orgbad
        jmp msg_e
@read:  lda rbuf                ; its first five bytes (ORG1, ORG2), its
        cmp txt_org1            ;  length
        bne @bad
        ldx #2
:       lda rbuf,x
        cmp txt_org1,x
        bne @bad
        dex
        bne :-
.ifdef HARMONIC
        jsr h_take              ; (its instruments too)
        bcs @bad
        lda #1
        sta fi
.else
        lda rbuf+3
        sec
        sbc #'1'
        cmp #2
        bcs @bad
        sta fi                  ; (0: ORG1, no patterns)
        tax
        lda rbuf+4              ; its setups: eight, or ten
        cmp #NSET1
        beq :+
        cmp #NSET
        bne @bad
        ldx #2
:
        lda lp
        cmp @n_lo,x
        bne @bad
        lda lp+1
        cmp @n_hi,x
        bne @bad
        beq @good
@n_lo:  .byte <(rbuf+ORG_N1), <(rbuf+ORG_NO), <(rbuf+ORG_N)
@n_hi:  .byte >(rbuf+ORG_N1), >(rbuf+ORG_NO), >(rbuf+ORG_N)
.endif
@good:
.ifndef HARMONIC
        jsr org_new
.endif
        jsr hold
        ldx #S_N-1
:       lda rbuf+ORG_HEAD,x
        sta cur,x
        dex
        bpl :-
        inx
:       lda rbuf+ORG_HEAD+S_N,x
        sta setups,x
        inx
        bne :-
@ly:    lda setups+S_LAY,x      ; (a layout to come: PIANO)
        cmp #NLAY
        bcc :+
        lda #0
        sta setups+S_LAY,x
:       txa
        clc
        adc #S_N
        tax
        bne @ly
        lda rbuf+4              ; 9 and 10 (not in the file: as they were)
        cmp #NSET
        bne @no2
        ldx #(NSET-NSET1)*S_N-1
:       lda rbuf+ORG_NO,x
        sta setups2,x
        dex
        bpl :-
@no2:   lda cur+S_LAY
        cmp #NLAY
        bcc :+
        lda #0
        sta cur+S_LAY
:       lda rbuf+5
        cmp #NSET+1
        bcc :+
        lda #0
:       sta curset
        jsr seq_clear           ; the patterns
        lda #0
        sta dirty
        sta q_cur
        sta q_pat
        ldx fi
        beq @np
        lda rbuf+6
        and #NPAT-1
        sta q_pat
        ldx #0
:       lda rbuf+ORG_N1,x
        sta q_data,x
        lda rbuf+ORG_N1+$100,x
        sta q_data+$100,x
        lda rbuf+ORG_NQ-$100,x
        sta q_data+Q_DATA-$100,x
        inx
        bne :-
        ldx #NPAT-1             ; (each length 1 to 64)
:       lda q_lens,x
        beq :+
        cmp #NSTEP+1
        bcc :++
:       lda #16
        sta q_lens,x
:       dex
        bpl :---
@np:    jsr changed
.ifndef HARMONIC
        ldx #NAME_MAX-1         ; the library: another than this one?
        ldy lib_ok
@lb:    lda rbuf+8,x
        cmp lname,x
        beq :+
        ldy #0
:       sta lname,x
        dex
        bpl @lb
        tya
        bne @same
        lda drive
        sta libdrv
        jmp load_lib
.endif
@same:  jsr draw_screen
        lda #<txt_loaded
        ldy #>txt_loaded
        jmp msg

        .segment "HICODE"
.ifndef HARMONIC
; org_new: a file from before 0.85 (its byte 7 is 0) with GM.IN64: its
; sounds from 128 as they are numbered now
org_new:
        lda rbuf+7
        bne @r
        ldx #NAME_MAX-1
:       lda rbuf+8,x
        cmp txt_gm,x
        bne @r
        dex
        bpl :-
        ldx #0                  ; (the eight)
:       lda rbuf+ORG_HEAD+S_N+S_MAN+SM_SND,x
        jsr @one
        sta rbuf+ORG_HEAD+S_N+S_MAN+SM_SND,x
        lda rbuf+ORG_HEAD+S_N+S_MAN+8+SM_SND,x
        jsr @one
        sta rbuf+ORG_HEAD+S_N+S_MAN+8+SM_SND,x
        txa
        clc
        adc #S_N
        tax
        bne :-
        lda rbuf+ORG_HEAD+S_MAN+SM_SND ; (what plays)
        jsr @one
        sta rbuf+ORG_HEAD+S_MAN+SM_SND
        lda rbuf+ORG_HEAD+S_MAN+8+SM_SND
        jsr @one
        sta rbuf+ORG_HEAD+S_MAN+8+SM_SND
        rts
@one:   cmp #128
        bcc @r
        cmp #128+SND_NEW_N
        bcs @r
        tay
        lda snd_new-128,y
@r:     rts
snd_new:                        ; (128 on: each one's number now)
        .byte 128, 129, 130, 131, 132, 133, 134, 135, 144, 145, 156, 157
        .byte 158, 159, 136, 137, 138, 139, 140, 141, 146, 148, 150, 151
        .byte 152, 153, 154, 155, 184, 182, 183, 142, 143, 170, 171, 172
        .byte 149, 147, 164, 165, 166, 167, 160, 161, 162, 163, 176, 177
        .byte 178, 179, 180, 181, 168, 169, 173, 174, 175
SND_NEW_N = * - snd_new

.endif
; save_org: the name asked for, then written: the old file scratched
; first, then a USR file
save_org:
        jsr ask_name
        bcc :+
        rts
:       lda #<txt_saving
        ldy #>txt_saving
        jsr msg
        jsr io_begin
        ldx #7                  ; the head
:       lda txt_org1,x
        sta orgf,x
        dex
        bpl :-
        lda curset
        sta orgf+5
        lda q_pat
        sta orgf+6
        ldx #NAME_MAX-1
:       lda lname,x
        sta orgf+8,x
        dex
        bpl :-
.ifdef HARMONIC
        jsr h_pack
        bcc :+
        jsr io_end
        jsr draw_screen
        lda #<txt_hmany
        ldy #>txt_hmany
        jmp msg_e
:
.endif
        jsr @save
        php
        jsr io_end
        jsr draw_screen
        plp
        bcc :+
        jmp status_msg
:       lda #0
        sta dirty
        lda #<txt_saved
        ldy #>txt_saved
        jmp msg
@save:  jsr name_org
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
@err:   sec
        rts
@open:  lda #1                  ; "0:NAME,U,W"
        sta try_usr
        sta wmode
        jsr set_name
        lda #LF_FILE
        ldx dr
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs @kerr
        jsr read_status
        bcs @bad
        ldx #LF_FILE
        jsr CHKOUT
        bcs @kerr
.ifdef HARMONIC
        lda #<rbuf
        sta lp
        lda #>rbuf
        sta lp+1
@wr:    lda lp
        cmp lim
        lda lp+1
        sbc lim+1
.else
        lda #<orgf
        sta lp
        lda #>orgf
        sta lp+1
@wr:    lda lp
        cmp #<(orgf+ORG_N)
        lda lp+1
        sbc #>(orgf+ORG_N)
.endif
        bcs @end
        ldy #0
        lda (lp),y
        jsr CHROUT
        inc lp
        bne @wr
        inc lp+1
        bne @wr
@end:   jmp close_file          ; (carry: the drive's answer)
@kerr:  jsr read_status
@bad:   jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        sec
        rts

; ask_name: the setups' name typed on the status line (oname, olen),
; .ORG64 put after it when it is not there; carry set: cancelled
ask_name:
        jsr type_on
        ldx #NAME_MAX-1
:       lda oname,x
        sta ebuf,x
        dex
        bpl :-
        lda olen
        sta le_len
        lda #NAME_MAX
        sta le_max
        lda #<ebuf
        ldy #>ebuf
        jsr le_init
@draw:  jsr msg_blank
        ldx #STA_ROW
        ldy #1
        lda #<txt_saveas
        sta cp
        lda #>txt_saveas
        jsr putsat
        lda dp                  ; (the colours too)
        sta ep
        lda dp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta ep+1
        ldy #0
@c:     lda #COL_EDIT
        cpy le_pos
        bne :+
        lda #COL_SEL
:       sta (ep),y
        lda #' '
        cpy le_len
        bcs :+
        lda ebuf,y
:       jsr scr_rev
        sta (dp),y
        iny
        cpy #NAME_MAX+1
        bne @c
@w:     jsr GETIN
        cmp #0
        beq @w
        cmp #KEY_RETURN
        beq @ok
        cmp #KEY_STOP
        beq @no
        cmp #KEY_ARROW
        beq @no
        jsr le_key
        bcc @draw
        ldx #NBADCH-1           ; the characters a name may have
:       cmp txt_badch,x
        beq @w
        dex
        bpl :-
        cmp #' '
        bcc @w
        cmp #$5F
        bcs @w
        jsr le_type
        jmp @draw
@no:    jsr type_off
        jsr msg_off
        sec
        rts
@ok:    ldx le_len
        beq @no
        cpx #TXT_ORG_N+1        ; .ORG64 at its end?
        bcc @add
        ldy #TXT_ORG_N-1
:       lda ebuf-1,x
        cmp txt_org,y
        bne @add
        dex
        dey
        bpl :-
        bmi @has
@add:   ldx le_len
        cpx #NAME_MAX-TXT_ORG_N
        bcc :+
        ldx #NAME_MAX-TXT_ORG_N
:       ldy #0
:       lda txt_org,y
        sta ebuf,x
        inx
        iny
        cpy #TXT_ORG_N
        bne :-
        stx le_len
@has:   ldx #0
:       lda #0
        cpx le_len
        bcs :+
        lda ebuf,x
:       sta oname,x
        inx
        cpx #NAME_MAX
        bne :--
        lda le_len
        sta olen
        jsr type_off
        clc
        rts

        .segment "CODE"
; read_file: the file nbuf (nlen) on drive dr read from lp up to lim; carry
; clear: read, lp past its end. Carry set: A = 0 the drive's error (stbuf),
; 1 too long (read as far as lim). (As KLANG's)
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
        ldx dr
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
@rd:    lda lp                  ; full: too long
        cmp lim
        lda lp+1
        sbc lim+1
        bcs @long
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
        ldx dr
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

        .segment "MIDCODE2"
.ifndef HARMONIC
; ---------------------------------------------------------------------------
; The library (docs/SOUND.md, Instrument libraries), as KLANG's

; lib_check: LIB holds a library (as far as lp): the pointers set, carry
; clear; else carry set
lib_check:
        ldx #3                  ; "IN64", version 2, 3 (layers), 4
:       lda LIB,x               ;  (chains) or 5 (the names)
        cmp txt_in64,x
        bne @bad0
        dex
        bpl :-
        lda LIB+4
        cmp #2
        bcc @bad0
        cmp #6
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
        lda LIB+4               ; the names
        jsr lib_names
        bcs @bad
        lda LIB+4               ; the layers (version 3), the chains (4)
        jsr lib_layers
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

; lib_builtin: the built-in library in LIB (MIDIPLAY's): a sound for each
; General MIDI family, and the drums
lib_builtin:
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
        dec lib_n               ; (not the drums)
        lda #0
        sta lib_ok
        sta l_top
        rts

BI_W  = LIB+8+BI_N*16           ; the built-in library: its wave table,
BI_B  = BI_W+1                  ;  its bank,
BI_K  = BI_B+130                ;  its kit,
BI_NM = BI_K+257                ;  its names

        .pushseg
        .segment "RODATA"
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

        .popseg

.endif
        .segment "HICODE"
        .include "libnames.inc"

        .segment "MIDCODE"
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

; put2: A (0-99) as two digits
put2:   ldx #'0'-1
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

; putsat: the text at cp (low), A (high) at row X, column Y
putsat: pha
        jsr at
        pla
        tay
        lda cp
        jmp puts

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
        jmp put2

; scr_rev: ASCII (PETSCII) to a reversed screen code
scr_rev:
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
        rts

        .segment "MIDCODE2"
; msg: the text at A/Y on the status line for MSG_TIME (msg_e: as an error,
; in COL_EDIT); kept, so draw_screen draws it again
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
:       lda #MSG_TIME
        sta msg_t
msg_draw:
        lda msg_col
        jsr msg_bl
        ldx #STA_ROW
        ldy #1
        lda #<msg_txt
        sta cp
        lda #>msg_txt
        jmp putsat
msg_blank:
        lda #COL_PAPER
msg_bl: ldx #39
        sta d_c
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda d_c
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        rts

        .segment "CODE"
; quit_hook: (sys_back) the SIDs silent
quit_hook:
        lda #0
        jmp sids_clear

        .segment "INIT"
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

        .segment "ONCE"
; take_args: the command line (SHELL.md, Arguments): ORGEL ["]NAME["]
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
:       ldx #' '                ; "NAME", or NAME up to a space (or a comma)
        cmp #'"'
        bne :+
        tax
        iny
:       stx ta_t
        ldx #0
@name:  lda BUF,y
        beq @got
        cmp ta_t
        beq @got
        cmp #','
        beq @got
        cpx #NAME_MAX
        bcs :+
        sta fname,x
        inx
:       iny
        bne @name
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


; ---------------------------------------------------------------------------
; Texts and tables

        .segment "RODATA"
txt_title:  .byte APP_NAME, " V", ORGEL_VERSION, " ", 0
.ifndef HARMONIC
ch_t_title: .byte "ORGEL V", ORGEL_VERSION, " OPEN ORG64 IN64", 0
.else
ch_t_title: .byte "HARMONIC V", ORGEL_VERSION, " OPEN HAR64", 0
.endif
bar1:   .byte " C=+ {", KEY_CBM_O, "OPEN {", KEY_CBM_S, "SAVE {", KEY_CBM_K, "KEEP {"
        .byte $81, "1 {", $95, "2 {", $96, "3 {", $97, "4 {", $98, "5 {"
        .byte $99, "6 {", $9A, "7 {", $9B, "8 {", KEY_S9, "9 {", KEY_S0, "0", 0
.ifndef HARMONIC
.define UNI_NAME "UNISON"
.else
.define UNI_NAME "ROTOR|"
.endif
bar_lay: .byte " {", KEY_F1, "F{", KEY_F1, "1|"
bar_lay_n: .byte "PIANO   "
        .byte "{", KEY_F5, "F{", KEY_F5, "5|COUPLE {", KEY_F7, "F{", KEY_F7, "7|", UNI_NAME, " ~", KEY_SUST, "SUSTAIN", 0
lay_nm: .byte "PIANO   ORGAN   BASSES  JANKO   HARMONY "
        .assert * - lay_nm = NLAY*8, error, "lay_nm: 8 a layout"
bar2:   .byte " ~", KEY_LEFT, "< ~", KEY_RIGHT, "> ^- ^+ CHANGE  {", ' ', "S{", ' ', "P{", ' ', "A{", ' ', "C{", ' ', "E|", PLAY_T, "|PLAY {", KEY_SIL, "S{", KEY_SIL, "T{", KEY_SIL, "O{", KEY_SIL, "P|QUIET", 0
.define SND_NAME "SOUND"
.ifdef HARMONIC
tabs:   .byte " {", KEY_F3, "F{", KEY_F3, "3 ~", KEY_TAB, "PLAY ~", KEY_TAB+PG_ARP, "ARP ~", KEY_TAB+PG_SEQ, "SEQ ~", KEY_TAB+PG_DRUM, "DRUMS ~", KEY_TAB+PG_SOUND, "BARS {", KEY_CTRL, "C{", KEY_CTRL, "T{", KEY_CTRL, "R{", KEY_CTRL, "L|~", KEY_CTRL, SND_NAME, 0
tab_s:  .byte 4, 9, 13, 17, 23, 33
tab_n:  .byte 4, 3, 3, 5, 4, 5
.else
tabs:   .byte " {", KEY_F3, "F{", KEY_F3, "3 ~", KEY_TAB, "PLAY ~", KEY_TAB+PG_ARP, "ARP ~", KEY_TAB+PG_SEQ, "SEQ ~", KEY_TAB+PG_DRUM, "DRUMS {", KEY_CTRL, "C{", KEY_CTRL, "T{", KEY_CTRL, "R{", KEY_CTRL, "L|~", KEY_TAB+PG_SOUND, SND_NAME, 0
tab_s:  .byte 4, 9, 13, 17, 28      ; the tabs' columns, their lengths
tab_n:  .byte 4, 3, 3, 5, 5
.endif
bar3:   .byte " C=+ {", KEY_CBM_A, "ARP {", KEY_CBM_H, "HOLD ~", KEY_CBM_P, PLAY_T, "{", KEY_CBM_P, "PLAY {", KEY_CBM_R, "REC ~", KEY_CBM_L, "S{", KEY_CBM_L, "LIDE ~", KEY_CBM_D, PLAY_T, "{", KEY_CBM_D, "DRUM {", KEY_CBM_F, "FILL", 0
vl_ch:  .byte CH_RADIO, CH_RADIO_ON, CH_RADIO_ON, CH_RADIO_ON     ; (status: by v_state)
vl_col: .byte COL_PAPER, COL_ON, COL_BTN, COL_SEL
.ifndef HARMONIC
txt_sids:   .byte " SIDS", 0
txt_sid:    .byte " SID", 0
.endif
txt_held:   .byte "HELD ", 0
txt_ready:  .byte "READY", 0
txt_off:    .byte "OFF", 0
txt_left:   .byte "LEFT OF ", 0
txt_keep:   .byte "KEEP AS WHICH? 1-0", 0
txt_kept:   .byte "KEPT AS "
txt_kept_n: .byte "1, C= + S SAVES THE FILE", 0
txt_dirty:  .byte "SETUPS NOT SAVED: GO ON? Y/N", 0
txt_name:   .byte "NAME TOO LONG", 0
txt_loading: .byte "LOADING", 0
txt_loaded: .byte "SETUPS LOADED", 0
txt_saving: .byte "SAVING", 0
txt_saved:  .byte "SAVED", 0
txt_saveas: .byte "SAVE AS ", 0
txt_orgbad: .byte "NOT ", APP_NAME, "'S SETUPS", 0
txt_libok:  .byte "SOUNDS LOADED", 0
txt_libbad: .byte "NOT A LIBRARY: BUILT-IN SOUNDS", 0
txt_nolib:  .byte ": BUILT-IN", 0
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
txt_in64:   .byte "IN64", 3
.ifndef HARMONIC
txt_org:    .byte ".ORG64"
.else
txt_org:    .byte ".HAR64"
.endif
TXT_ORG_N = * - txt_org
.ifndef HARMONIC
txt_org1:   .byte "ORG2", NSET, 0, 0, ORG_SND
.else
txt_org1:   .byte "HAR3", NSET, 0, 0, 0
.endif
txt_badch:  .byte $22, ",:*?="
NBADCH = * - txt_badch
txt_gm:     .byte "GM.IN64", 0, 0, 0, 0, 0, 0, 0, 0, 0
txt_notes:  .byte "C-C#D-D#E-F-F#G-G#A-A#B-"
row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep
; the setups built in (GM.IN64's sounds)
.macro setup lay, flags, split, s0, o0, v0, c0, s1, o1, v1, c1, am, ao, an, ar, ag, at
        .byte lay, flags, split, 0
        .byte s0, o0, v0, c0, 0, 0, 0, 0
        .byte s1, o1, v1, c1, 0, 0, 0, 0
  .ifblank am
        .res SA_N, 0            ; (a_def)
  .else
        .byte am, ao, an, ar, ag, at
  .endif
        .res S_N-S_ARP-SA_N, 0
.endmacro
        .pushseg
        .segment "ONCE"
.ifndef HARMONIC
org_def:
        setup LAY_PIANO, 0, 0, 163, 4, 15, $FF, 160, 3, 15, $FF ; PIPE ORGAN (ORGAN FLUTE)
        setup LAY_MAN, 0, 0, 160, 3, 15, $55, 163, 4, 15, $AA   ; PIPE ORGAN, ORGAN FLUTE
        setup LAY_MAN, 0, 0, 156, 3, 15, $55, 16, 4, 15, $AA    ; ORGAN SAW, DRAWBAR ORGAN
        setup LAY_PIANO, 0, 12, 33, 2, 15, $FF, 4, 3, 15, $FF   ; FINGERED BASS, E PIANO 1
        setup LAY_PIANO, FL_UNISON, 0, 89, 3, 15, $FF, 48, 3, 15, $FF ; STRING ENS 1
        setup LAY_MAN, FL_ARP|FL_HOLD, 0, 39, 2, 15, $55, 81, 4, 15, $AA, 1, AO_UP, 2, 4, 5, 120 ; SYNTH BASS 2 (arpeggio), SAW LEAD
        setup LAY_BAS, 0, 0, 168, 2, 15, $55, 168, 4, 11, $AA ; ACCORD
        setup LAY_PIANO, FL_COUPLE, 0, 88, 4, 15, $FF, 89, 3, 15, $FF ; WARM PAD, NEW AGE PAD
        setup LAY_MAN, FL_SLIDE, 0, 35, 2, 15, $55, 80, 4, 15, $AA ; FRETLESS BASS, SQUARE LEAD, sliding
        setup LAY_HAR, 0, 0, 160, 3, 15, $FF, 11, 3, 15, $FF    ; VIBRAPHONE, chords
lay_def:
        setup LAY_BAS, 0, 0, 168, 2, 15, $55, 168, 4, 11, $AA   ; ACCORD
        setup LAY_JAN, 0, 0, 160, 3, 15, $FF, 163, 4, 15, $FF   ; ORGAN FLUTE
        setup LAY_HAR, 0, 0, 160, 3, 15, $FF, 163, 3, 15, $FF
.else
org_def:                        ; (the instruments: harmonic.inc)
        setup LAY_PIANO, 0, 0, 1, 3, 15, $FF, 0, 3, 15, $FF ; ADDITIVE LEAD, GLASS HARMONICS
        setup LAY_MAN, 0, 0, 2, 3, 12, $55, 1, 4, 15, $AA ; STARDUST PAD, ADDITIVE LEAD
        setup LAY_MAN, FL_ARP|FL_HOLD, 0, 7, 2, 15, $55, 27, 4, 15, $AA, 1, AO_UP, 2, 4, 5, 120 ; ELECTRO BASS, LASER LEAD
        setup LAY_PIANO, 0, 12, 19, 2, 15, $FF, 5, 3, 15, $FF ; BASS PULSE, SOLINA SKY
        setup LAY_PIANO, 0, 0, 11, 3, 15, $FF, 3, 3, 15, $FF ; BLOOM, RESONANT SWEEP
        setup LAY_MAN, FL_ARP|FL_HOLD, 0, 18, 2, 14, $55, 14, 4, 15, $AA, 1, AO_UPDN, 3, 4, 4, 112 ; SEQUENCE PLUCK, SPACE FLUTE
        setup LAY_MAN, FL_SLIDE, 0, 22, 3, 12, $55, 10, 4, 15, $AA ; COSMIC CHOIR, MAGNETIC BRASS
        setup LAY_PIANO, 0, 0, 12, 3, 15, $FF, 25, 3, 15, $FF ; FADING STARS, WARM POLY
        setup LAY_MAN, 0, 0, 20, 3, 15, $55, 9, 4, 15, $AA ; TUBULAR, CRYSTAL BELLS
        setup LAY_HAR, FL_ARP|FL_HOLD, 0, 0, 3, 15, $FF, 18, 3, 15, $FF, 0, AO_UPDN, 3, 4, 4, 120 ; SEQUENCE PLUCK, its chords broken
lay_def:
        setup LAY_BAS, 0, 0, 25, 2, 13, $55, 28, 4, 15, $AA ; WARM POLY, COMBO ORGAN
        setup LAY_JAN, 0, 0, 0, 3, 15, $FF, 4, 4, 15, $FF ; GLASS HARMONICS, PERCUSSIVE
        setup LAY_HAR, 0, 0, 0, 3, 15, $FF, 2, 3, 15, $FF ; GLASS HARMONICS, STARDUST PAD
.endif
        .popseg
        .include "notes_tab.inc"
        .include "orgellay.inc"

        .segment "HICODE"
KB_ONCE = 1                     ; kb_glyphs from ONCE
        .include "piano.inc"
        .include "lineed.inc"
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_WHEEL = 1                 ; the wheel (0.02)
PORTS_WHEEL_HI = 1
PORTS_IRQ_HI = 2                ;  (its code in HICODE)
        .segment "CODE"
        .include "ports.inc"

        .segment "HICODE"
QUIT_HOOK  = 1                  ; (app.inc: quit_hook)
QUIT_ZP_AT = zt                 ; (zt, wp: the engine's)
QUIT_ZP_N  = 4
        .include "prefs.inc"
APP_INIT_INIT = 1
APP_QUITFX = (LIB+$FF) & $FF00  ; the TV off on quitting: 6 pages lent, from a
                                ;  page boundary (HARMONIC: $9D00-$A2FF, rbuf and
                                ;  ch_names: BASIC's ROM is out)
        .include "app.inc"
        .segment "HICODE"
CH_KEEP = 1                     ; (0.85) opened again where it was
CH_STAY = 1                     ; the drive left in the file's directory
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
CH_MASK = 1
        .include "chooser.inc"
        .segment "HICODE"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.ifndef HARMONIC
.define FB_ID "ORGEL V", ORGEL_VERSION
.else
.define FB_ID "HARMONIC V", ORGEL_VERSION
.endif
        .include "feedback.inc"
        .segment "HICODE"
.endif
        .include "chordname.inc"
        .include "orgelseq.inc"
        .include "orgeldrum.inc"
        .include "orgelmix.inc"
        .include "orgelstaff.inc"
.ifdef HARMONIC
        .include "harmonic.inc"
.endif
        .segment "HICODE"
; ch_mask: (chooser.inc) the entry just read: carry set, not listed: folders
; and disk images are, and names that end in .ORG64 or .IN64 (G64, IN64)
ch_mask:
        ldx ch_n
        lda ch_t1,x
        cmp #'D'
        beq @keep
        cmp #'C'
        beq @keep
        ldy ch_len
        dey
        lda (ch_p),y
        cmp #'4'
        bne @drop
        dey
        lda (ch_p),y
        cmp #'6'
        bne @drop
        dey
        lda (ch_p),y
.ifndef HARMONIC
        cmp #'G'
        beq @keep
        cmp #'N'                ; (not RUN64)
        bne @drop
        dey
        lda (ch_p),y
        cmp #'I'
        beq @keep
.else
        cmp #'R'                ; (not NAME.R64)
        bne @drop
        dey
        lda (ch_p),y
        cmp #'A'
        beq @keep
.endif
@drop:  sec
        rts
@keep:  clc
        rts
        .segment "INIT"         ; (run before the piano's characters come)
; seq_def: the patterns at the start: a bass line in the first
seq_def:
        jsr seq_clear
        ldx #15
:       lda @pat,x
        sta q_pats,x
        dex
        bpl :-
        lda #48
        sta q_last
        lda #$FF
        sta q_sh
        sta q_ss
        rts
@pat:   .byte 36, 0, 36, 48, 0, 36, 39, 0, 41, 0, 41, 53, 0, 43, 46, 1
        .segment "ONCE"
        .include "sidfind.inc"
        .assert __BSS_RUN__ + __BSS_SIZE__ <= LIB, lderror, "the variables run into LIB"

        .segment "SOLID"
        .res 8, $FF
        .assert * = KB_SOLID+8, lderror, "KB_SOLID"
        .segment "FONT"         ; chars14_mac, where the VIC-II sees RAM
font:   .incbin "chars14_mac.bin", 0, 8
        .byte $FF, $FF, $FF, $00, $00, $FF, $FF, $FF   ; CH_GROOVE, CH_KNOB: the
        .incbin "chars14_mac.bin", 2*8, 8              ;  mixer's sliders (two of the
        .byte $81, $BD, $A5, $24, $24, $A5, $BD, $81   ;  font's greys' places)
        .incbin "chars14_mac.bin", 4*8, ($9C-4)*8
        .byte $FF, $9F, $87, $81, $81, $87, $9F, $FF   ; CH_PLAY: a play triangle, as
        .incbin "chars14_mac.bin", $9D*8, ($E0-$9D)*8  ;  DEEPNOTE's (the reversed pound's place)
FONT_MEM = <($10 | ((font >> 10) & $0E))   ; $D018: the screen, the font

        .segment "BSS"
drive:     .res 1               ; the setups' drive
libdrv:    .res 1               ; the library's
dr:        .res 1               ; (the files' code: the one used)
adrive:    .res 1               ; the drive from /Dn (0: none)
ta_d:      .res 1               ; (take_args)
ta_t:      .res 1
ntsc:      .res 1
nsid:      .res 1
have:      .res 1               ; the SIDs there are, a bit each
sf_v:      .res SF_VARS         ; (sidfind.inc)
fname:     .res NAME_MAX        ; the argument
flen:      .res 1
lname:     .res NAME_MAX        ; the library (0s after it)
oname:     .res NAME_MAX        ; the setups' file
olen:      .res 1
ebuf:      .res NAME_MAX+1
nbuf:      .res NAME_MAX        ; (read_file's name)
nlen:      .res 1
lim:       .res 2
try_usr:   .res 1
wmode:     .res 1               ; 1: set_name for writing
stlen:     .res 1
st_y:      .res 1
; the library
lib_ok:    .res 1               ; $40: read; 0: the built-in sounds
lib_n:     .res 1
p_ins:     .res 2
lib_b:     .res 1
lib_w:     .res 1
p_waves:   .res 2
lib_k:     .res 1
.ifndef HARMONIC
nm_ix:     .res 32              ; (libnames.inc)
.endif

        .segment "BSS2"
.ifdef HARMONIC
rbuf = LIB                      ; (a file read, or to write: no library here)
        .assert ch_names = $A000, lderror, "rbuf: ch_names after it"
        .assert $A000-LIB+CH_MAX*16 > ORG_N+H_OWN*17, error, "rbuf: a byte more than the longest file"
.else
rbuf = ch_names                 ; (a file read: the chooser's list lent)
        .assert CH_MAX*16 > ORG_N, error, "rbuf: ORG_N+1 bytes"
.endif
; the setting: what plays, the eight (an .ORG64 file as it is), each
; layout's own
        .pushseg
.ifndef HARMONIC
        .segment "BSS"
.else
        .segment "BSS3"
.endif
orgf:      .res ORG_HEAD
cur:       .res S_N
setups:    .res NSET1*S_N
q_data:
q_song:    .res NSONG           ; the song: patterns, 1-8; 0 its end
q_lens:    .res NPAT            ; the patterns' lengths,
q_pats:    .res NPAT*NSTEP      ;  their steps
setups2:   .res (NSET-NSET1)*S_N ; setups 9 and 10
        .assert * - orgf = ORG_N, error, "orgf: an .ORG64 file as it is"
; the sequencer's (orgelseq.inc): the tick's
q_on:      .res 1               ; 1: it plays
q_z:                            ; (0 at its start)
q_now:     .res 1               ; 1: the first step now
q_pos:     .res 1               ; the step
q_half:    .res 2               ; the place in a half note
q_acc:     .res 2               ;  in the step
q_si:      .res 1               ; the song's place
q_tr:      .res 1               ; moved by so many semitones (signed)
q_gf:      .res 1               ; 1: the gate's end still to come
q_rf:      .res 1               ; 1: a voice to get ready
q_skip:    .res 1               ; 1: the next note not played
q_z_n = * - q_z
q_pl:      .res 1               ; the pattern
q_man:     .res 1               ; its manual
q_inc:     .res 2               ; a tick's part of a step
q_len:     .res 2               ; this step's length,
q_l:       .res 4               ;  the first's of two, the second's
q_gthr:    .res 2
q_rdy:     .res 2               ; so long before a step a voice is got ready
q_need:    .res 1               ;  (for so many steps)
q_k:       .res 1
q_v:       .res 1
q_v2:      .res 1
q_in:      .res 1               ; a note recorded (0: none)
; the main loop's
q_rec:     .res 1               ; 1: the keys recorded
q_pat:     .res 1               ; the pattern shown, the step chosen,
q_cur:     .res 1
q_sc:      .res 1               ;  the song's place chosen
q_last:    .res 1               ; the note put last
q_sh:      .res 1               ; the step, the song's place shown lit
q_ss:      .res 1
q_st:      .res 1               ;  PLAY, REC as shown
q_i:       .res 1
        .popseg
lay_keep:  .res NLAY*S_N
curset:    .res 1               ; the setup taken (1-10; 0 none)
dirty:     .res 1               ; 1: a setup kept, not saved
armed:     .res 1               ; 1: KEEP waits for its number
; made from it (changed)
two:       .res 1               ; 1: the lower manual is there
m_snd:     .res 2               ; each manual's instrument, SIDs, volume,
m_set:     .res 2               ;  its keys' first note
m_vol:     .res 2
m_z:       .res 2
pl_note:   .res 64              ; each key's note ($FF none), its manual,
pl_man:    .res 64              ;  the coupled one's note ($FF none)
pl_cpl:    .res 64
c_t:       .res 1
c_s:       .res 1
c_m:       .res 1
; the arpeggiator
tkh:       .res 1               ; (SLIDE: tkn's high byte)
tkn:       .res 1               ; the ticks counted, as last seen
tkd:       .res 1
a_on:      .res 1               ; its manuals, a bit each
a_inc:     .res 2               ; a tick's part of a step
a_acc:     .res 2
a_gthr:    .res 2               ; the gate's end, the voices got ready
a_rthr:    .res 2
a_need:    .res 1               ;  (for so many steps)
a_gf:      .res 1               ; 1: these still to come in this step
a_rf:      .res 1
a_now:     .res 1               ; 1: the first step now
a_k:       .res 1
a_n:       .res 2               ; each manual's notes: how many, the step
a_pos:     .res 2
a_srt:     .res 2*NA            ;  in order,
a_cnt:     .res 2*NA            ;  the keys down on each,
a_ord:     .res 2*NA            ;  as played
sl_last:   .res CH_ALL          ; (SLIDE) each channel's last note, the one
sl_from:   .res CH_ALL          ;  its chord slides from, when it began
sl_tl:     .res CH_ALL
sl_th:     .res CH_ALL
sl_src:    .res 1
a_m:       .res 1
a_b:       .res 1
a_e:       .res 1
a_i:       .res 1
a_o:       .res 1
a_t:       .res 1
a_tot:     .res 1
a_len:     .res 1
a_rnd:     .res 1
; the tick
frame:     .res 1               ; 50 a second
phase:     .res 1
clk:       .res 1
t_busy:    .res 1
t_hold:    .res 1
t_lost:    .res 1               ; ticks lost (the last not done yet)
typing:    .res 1
jfree:     .res 1
mnew:      .res 8               ; the matrix: read now, the last time, both,
mprev:     .res 8               ;  as taken, before, held back
mcur:      .res 8
mat:       .res 8
mold:      .res 8
msup:      .res 8
p_chg:     .res 1
p_c:       .res 1
p_r:       .res 1
p_b:       .res 1
p_k:       .res 1
g_c:       .res 1               ; (ghost)
g_r:       .res 1
g_b:       .res 1
g_n:       .res 1
g_m:       .res 1
g_1:       .res 1
g_2:       .res 1
g_s:       .res 1
g_t:       .res 1
g_u:       .res 1
pl_sn:     .res 64              ; each key's note sounding ($FF none), its
pl_sm:     .res 64              ;  manual, the coupled one's note
pl_s2:     .res 64
rp_key:    .res 1               ; the key that may repeat
rp_cnt:    .res 1
ped:       .res 1               ; the pedal: $80 down
pedal2:    .res 1               ;  by the mouse
vl_free:   .res 1               ; (status)
nolat:     .res 1               ; 0: HOLD's keys go on and off (latch)
ped_s:     .res 1               ;  as shown
ms_note:   .res 1               ; the mouse's note asked for, sounding
ms_man:    .res 1
mnote:     .res 1
mman:      .res 1
u_set:     .res 1               ; (UNISON)
u_ins:     .res 1
u_d:       .res 1
u_i:       .res 1
u_v:       .res 1
sv_v:      .res 1               ; (snd_vol)
sv_c:      .res 1
; the engine's (instr.inc)
chan:      .res 1
d1:        .res 1
        instr_vars
; the picture's
cmdbuf:    .res NAME_MAX+8
stbuf:     .res 52
litn:      .res KB_NOTES*2      ; the pianos' keys lit; bit 7: held
h_on:      .res KB_NOTES*2      ;  (as the status line has them)
bar_key:   .res 200
msg_txt:   .res 40
        .segment "BSS"
; the main loop's
kx:        .res 1
page:      .res 1
pg_back:   .res 1               ; the page SOUND was opened from, its field
pg_fld:    .res 1
fsel:      .res 1               ; the chosen field
fdir:      .res 1
fbig:      .res 1
fstep:     .res 1
fmax:      .res 1
fset:      .res 1
fy:        .res 1
fi:        .res 1
d_f:       .res 1
d_c:       .res 1
d_m:       .res 1
d_i:       .res 1
d_w:       .res 1
l_top:     .res 1
l_cur:     .res 1
li:        .res 1
kb_dirty:  .res 1
h_chg:     .res 1
h_x:       .res 1
h_n:       .res 1
h_f:       .res 1
cs_low:    .res 1               ; (chord: the notes last seen)
cs_m:      .res 2
cs_cnt:    .res 1
cs_no:     .res 1
m1:        .res 2
m2:        .res 1
prod:      .res 2
pc_y:      .res 1
dv:        .res 2
bi:        .res 1
bcol:      .res 1
bko:       .res 1
key:       .res 1
kcol:      .res 1
mb_prev:   .res 1
msg_col:   .res 1
msg_t:     .res 1
pc_t:      .res 1               ; (ports.inc)
pc_w:      .res 1
