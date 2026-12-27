; ===========================================================================
; drum - DRUM, a drum machine (docs/DRUM.md)
;
;   DRUM ["]NAME["] [,U] [/Dn]   a .DRM64 file
;
; Eight pads, as the LinnDrum had a row of them: each a drum made here, from
; an idea (KICK, SNARE, HAT ...) and its variations, as KLING makes sounds;
; synthesized on as many voices as the SIDs give (drumsnd.inc). Sixteen
; patterns of up to 32 steps in ten meters, a song of 32 of them; 48 ready
; patterns, six kits. Played on the keys 1 to 8, recorded while it plays.
;
; The step grid is always there; below it one of three: the chosen drum's
; numbers (SOUND), the ready patterns (PATTERNS), the song (SONG).
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac
        .include "glyphs.inc"

.define DRUM_VERSION "0.02"

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1  = $D011
VIC_RASTER = $D012
VIC_MEMSETUP = $D018
VIC_BORDER = $D020
VIC_BG0    = $D021
CIA1_PRA   = $DC00              ; (ports.inc: CIA1_PRB)
CIA1_TALO  = $DC04
CIA1_TAHI  = $DC05
CIA1_ICR   = $DC0D
CIA1_CRA   = $DC0E
SPR_DATA   = $37C0              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a cell all paper
JIFFY_PAL  = $4025              ; the KERNAL's timer A (IOINIT's)
JIFFY_NTSC = $4295
TICK_PAL   = 985248/200-1       ; 200 a second
TICK_NTSC  = 1022727/200-1

KEY_STOP  = $03
KEY_RETURN = $0D
KEY_DOWN  = $11
KEY_HOME  = $13
KEY_DEL   = $14
KEY_RIGHT = $1D
KEY_F1    = $85
KEY_F3    = $86
KEY_F5    = $87
KEY_F7    = $88
KEY_UP    = $91
KEY_CLR   = $93
KEY_INST  = $94
KEY_LEFT  = $9D
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_O = $B9
KEY_CBM_S = $AE
KEY_SSPC  = $A0                 ; SHIFT + SPACE
KEY_TAB   = $F8                 ; (a tab clicked: its page + this)
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_BACK  = $5F

BAR1_ROW = 1
H1_ROW   = 3                    ; the header's two rows
H2_ROW   = 4
BT_ROW   = 6                    ; the beats
G_ROW    = 7                    ; the grid: eight rows, 32 steps
G_COL    = 8
P_ROW    = 16                   ; the page: rows 16-20
P_ROWS   = 5
BAR2_ROW = 21
BAR3_ROW = 22
TAB_ROW  = 23
STA_ROW  = 24
MSG_TIME = 150

NAME_MAX = 16
; the fields: the header's, the grid, a page's
F_PAT    = 0
F_MTR    = 1
F_LEN    = 2
F_TEMPO  = 3
F_SWING  = 4
F_KIT    = 5
F_MODE   = 6
F_GRID   = 7
F_SND    = 8                    ; SOUND's: the drum's numbers, in P_...'s order
F_LIST   = F_SND+P_N            ; PATTERNS'
F_SONG   = F_LIST+1             ; SONG's
PG_SOUND = 0
PG_LIST  = 1
PG_SONG  = 2
LC_N     = 4                    ; the list: columns, a page's names
LP_N     = LC_N*P_ROWS

        .segment "ZEROPAGE"     ; $22-$29: the main loop's; lent to the
ch_p:   .res 2                  ;  chooser while it runs
ch_q:   .res 2
ch_t:   .res 2
ch_c:   .res 2
cp = ch_p                       ; (puts: the text)
dp = ch_q                       ; (puts: where on the screen)
ep = ch_t                       ; (the colour RAM there)
lp = ch_c                       ; (a file's bytes; a pattern)
        .segment "ZPFREE": zeropage ; $FB-$FE: the tick's
ip:     .res 2                  ; a SID's voice
pp:     .res 2                  ; the pattern that plays
        .segment "ZPSID": zeropage
zt:     .res 2                  ; the drum that sounds
sid_at_z = ip                   ; (sidfind.inc: before the tick runs)
sid_of_z = pp

        .segment "LOADADDR"
        .word $0801
        .include "drum.r64.inc"
        .segment "EXEHDR"
        prog_info "+PNCEIDAGKJH #TE"
        jmp start

        .segment "CODE"
start:  lda #<__BSS_RUN__       ; the variables 0
        sta cp
        lda #>__BSS_RUN__
        sta cp+1
        ldx #>(__BSS_SIZE__+255)
        ldy #0
        tya
:       sta (cp),y
        iny
        bne :-
        inc cp+1
        dex
        bne :-
        jsr sys_init
        jsr take_args
        lda FA
        cmp #8
        bcs :+
        lda #8
:       sta drive
        lda adrive
        beq :+
        sta drive
:       lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0
        sta NDX
        sta VIC_SPREN
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        jsr detect_system
        lda app_caps
        and #CM_C128
        jsr sid_find
        jsr snd_init
        lda frame               ; (chance: the clock's)
        eor VIC_RASTER
        eor CIA1_TALO
        ora #1
        sta rnd
        lda TIME+2
        sta rnd+1
        lda rnd
        sta lk_r
        jsr defaults
        jsr irq_on
        jsr wait_frame
        jsr wait_frame
        jsr mouse_init
        jsr draw_screen
        lda flen                ; a file named
        beq loop
        ldx #NAME_MAX-1
:       lda fname,x
        sta oname,x
        dex
        bpl :-
        lda flen
        sta olen
        jsr load

; the main loop, once a frame
loop:   jsr wait_frame
        jsr mouse_get
        jsr joy_keys
        jsr show                ; what plays
        jsr mouse
        bcs key
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key
.endif
        beq loop
key:    sta kc
        cmp #KEY_TAB            ; a tab
        bcc :+
        cmp #KEY_TAB+3
        bcs :+
        sbc #KEY_TAB-1
        jsr k_tab_a
        jmp loop
:       ldx #7                  ; the pads: 1 to 8, an accent with SHIFT
:       ldy #1
        cmp pad_k,x
        beq @pad
        iny
        cmp pad_s,x
        beq @pad
        dex
        bpl :-
        ldx #NKEYS-1
:       cmp keys,x
        beq @do
        dex
        bpl :-
        jmp loop
@pad:   jsr pad
        jmp loop
@do:    txa
        asl a
        tax
        lda #>(loop-1)          ; (each returns to the loop)
        pha
        lda #<(loop-1)
        pha
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
        rts

keys:   .byte ' ', KEY_SSPC, KEY_STOP, KEY_RETURN, KEY_HOME, KEY_DEL, KEY_INST, KEY_CLR
        .byte KEY_DOWN, KEY_UP, KEY_RIGHT, KEY_LEFT, '+', '-'
        .byte KEY_F1, KEY_BACK, KEY_F3, KEY_F5, KEY_F7
        .byte 'N', 'V', 'B', 'A', 'L', 'N'+$80, 'V'+$80, 'B'+$80, 'A'+$80, 'U', 'M', 'R', 'C', 'P', 'T'
        .byte KEY_CBM_O, KEY_CBM_S, KEY_CBM_Q, KEY_CLOSE
NKEYS = * - keys
key_acts:
        .word k_play-1, k_song-1, k_stop-1, k_ret-1, k_home-1, k_del-1, k_row0-1, k_clr-1
        .word k_down-1, k_up-1, k_right-1, k_left-1, k_plus-1, k_minus-1
        .word k_grid-1, k_grid-1, k_page-1, k_prev-1, k_next-1
        .word k_new-1, k_vary-1, k_beat-1, k_alter-1, k_luck-1, k_kit-1, k_kit_v-1, k_beat1-1, k_alter1-1, k_undo-1, k_mute-1, k_rec-1, k_copy-1, k_paste-1, k_tap-1
        .word k_open-1, k_save-1, k_quit-1, k_quit-1
pad_k:  .byte "12345678"
pad_s:  .byte $21, $22, "#$%&'("

; ---------------------------------------------------------------------------
; Playing

; pad: pad X played (Y 1 a hit, 2 an accent); recorded while it plays and
; REC is on, on the nearest step
pad:    stx trk
        sty p_v
        sei
        tya
        jsr hit
        lda on
        and rec
        beq @x
        lda cur_p
        sta e2
        lda cur_s
        ldx acc+1               ; past half of it: the next step
        cpx t_hh+1
        bcc :+
        lda npl
        sta e2
        lda npos
:       cli
        pha
        lda e2
        jsr pat_ptr
        pla
        tax
        lda p_v
        jsr cell_put
        jsr touched
@x:     cli
        jsr draw_names
        jsr draw_grid
        lda page
        bne :+
        jmp draw_page
:       rts

k_play: sei
        lda on
        bne :+
        jsr play_on
        cli
        jmp draw_modes
:       jsr play_off
        cli
        jmp draw_modes
k_song: lda mode
        eor #1
        sta mode
        jmp draw_head
k_stop: sei
        jsr play_off
        sta rec
        cli
        jmp draw_modes
k_rec:  lda rec
        eor #1
        sta rec
        jmp draw_modes
k_mute: ldx trk
        lda mutes
        eor bit_t,x
        sta mutes
        jmp draw_names

; k_tap: the tempo tapped: the time since the last tap (12000 ticks a
; minute; under two seconds and over a quarter)
k_tap:  sei
        lda tk
        ldy tk+1
        ldx #0
        stx tk
        stx tk+1
        cli
        cpy #2                  ; (over 511 ticks: the first)
        bcs @r
        sta e2
        sty e2+1
        lda #<12000
        sta e3
        lda #>12000
        sta e3+1
        ldx #0
:       sec                     ; 12000 / it
        lda e3
        sbc e2
        sta e3
        lda e3+1
        sbc e2+1
        sta e3+1
        bcc :+
        inx
        cpx #241
        bcc :-
@r:     rts
:       cpx #40
        bcc @r
        stx tempo
        jsr touched
        jmp draw_head

; ---------------------------------------------------------------------------
; Moving

k_grid: lda #F_GRID
        jmp f_go
k_page: ldx page
        inx
        cpx #3
        bcc :+
        ldx #0
:       txa
k_tab_a:
        sta page
        tax
        lda pg_f,x
        jsr f_go
        jsr clr_page
        jsr draw_page
        jmp draw_modes
; f_go: field A chosen
f_go:   ldx fsel
        sta fsel
        stx f_old
        jsr draw_field
        ldx f_old
        jsr draw_field_x
        jmp draw_grid_c

k_home: lda #0
        sta stp
        lda fsel
        cmp #F_LIST
        bne :+
        lda #0
        sta l_sel
        jmp draw_page
:       cmp #F_SONG
        bne :+
        lda #0
        sta s_sel
        jmp draw_page
:       jmp draw_grid

k_right:
        lda fsel
        cmp #F_GRID
        beq @g
        bcc @h
        cmp #F_LIST
        beq @l
        bcs @s
        lda #P_ROWS             ; SOUND: the next column
        jmp snd_mv
@h:     adc #1
        cmp #F_GRID
        bne :+
        lda #0
:       jmp f_go
@g:     ldx stp
        inx
        txa
        and #31
        sta stp
        jmp draw_grid_c
@l:     lda #P_ROWS
        jmp l_mv
@s:     lda #1
        jmp s_mv
k_left: lda fsel
        cmp #F_GRID
        beq @g
        bcc @h
        cmp #F_LIST
        beq @l
        bcs @s
        lda #<-P_ROWS
        jmp snd_mv
@h:     sec
        sbc #1
        bcs :+
        lda #F_GRID-1
:       jmp f_go
@g:     ldx stp
        dex
        txa
        and #31
        sta stp
        jmp draw_grid_c
@l:     lda #<-P_ROWS
        jmp l_mv
@s:     lda #<-1
        jmp s_mv
k_down: lda fsel
        cmp #F_GRID
        beq @g
        bcc @h
        cmp #F_LIST
        beq @l
        bcs @s
        lda #1
        jmp snd_mv
@h:     cmp #F_TEMPO            ; the header's second row, then the grid
        lda #F_GRID
        bcs :+
        lda #F_TEMPO
:       jmp f_go
@g:     ldx trk
        inx
        cpx #8
        bcc :+
        ldx page                ; past the last pad: the page
        lda pg_f,x
        jmp f_go
:       stx trk
        jmp trk_new
@l:     lda #1
        jmp l_mv
@s:     lda #16
        jmp s_mv
k_up:   lda fsel
        cmp #F_GRID
        beq @g
        bcc @h
        cmp #F_LIST
        beq @l
        bcs @s
        lda #<-1
        jmp snd_mv
@h:     cmp #F_TEMPO
        lda #F_PAT
        jmp f_go
@g:     ldx trk
        dex
        bpl :+
        lda #F_TEMPO
        jmp f_go
:       stx trk
        jmp trk_new
@l:     lda #<-1
        jmp l_mv
@s:     lda #<-16
        jmp s_mv
trk_new:
        jsr draw_names
        jsr draw_grid_c
        lda page
        bne :+
        jmp draw_page
:       rts

; snd_mv: SOUND's field A on; off its top or bottom: the grid
snd_mv: sta e2
        ldx #P_N-1              ; its place on the page
        lda fsel
        sec
        sbc #F_SND
:       cmp snd_o,x
        beq :+
        dex
        bpl :-
:       txa
        jsr top5
        beq @g
        txa
        clc
        adc e2
        bmi @g
        cmp #P_N
        bcs @r
        tax
        lda snd_o,x
        adc #F_SND
        jmp f_go
@g:     lda #F_GRID
        jmp f_go
@r:     rts
l_mv:   sta e2
        lda l_sel
        jsr top5
        beq @g
        lda l_sel
        clc
        adc e2
        bmi @g
        cmp #NLIB
        bcs @r
        sta l_sel
        jmp draw_page
@g:     lda #F_GRID
        jmp f_go
@r:     rts
; top5: Z: up (e2 -1) from place A, the top of a column
top5:   ldy e2
        cpy #<-1
        bne @r
:       cmp #P_ROWS
        bcc :+
        sbc #P_ROWS
        bcs :-
:       cmp #0
@r:     rts
s_mv:   clc
        adc s_sel
        bmi @g
        cmp #NSONG
        bcs @r
        sta s_sel
        jmp draw_page
@g:     lda #F_GRID
        jmp f_go
@r:     rts

k_prev: lda #<-1
        .byte $2C
k_next: lda #1
        clc
        adc pat
        and #NPAT-1
        sta pat
pat_new:
        jsr draw_head
        jmp draw_grid

; ---------------------------------------------------------------------------
; Changing

k_plus: lda #0
        .byte $2C
k_minus:
        lda #1
        sta fdir
        ldx fsel
chg:    cpx #F_GRID
        beq @grid
        bcc @head
        cpx #F_LIST
        beq @lst
        bcs @sng
        jmp ch_snd
@head:  txa
        asl a
        tay
        lda hd_t+1,y
        pha
        lda hd_t,y
        pha
        rts
@lst:   lda #1
        ldx fdir
        beq :+
        lda #<-1
:       jmp l_mv
@grid:  jmp ch_cell
@sng:   ldx s_sel
        lda song,x
        jsr step1
        bmi @r
        cmp #NPAT+1
        bcs @r
        sta song,x
        jsr touched
        jmp draw_page
@r:     rts
; step1: A one up or down (fdir)
step1:  ldy fdir
        bne :+
        clc
        adc #1
        rts
:       sec
        sbc #1
        rts

hd_t:   .word h_pat-1, h_mtr-1, h_len-1, h_tempo-1, h_swing-1, h_kit-1, k_song-1
h_pat:  lda fdir
        beq :+
        jmp k_prev
:       jmp k_next
h_mtr:  jsr cur_pat
        ldy #PT_MTR
        lda (lp),y
        jsr step1
        bpl :+
        lda #NMETER-1
:       cmp #NMETER
        bcc :+
        lda #0
:       ldy #PT_MTR
        sta (lp),y
        tax
        lda mt_len,x            ; as many bars as there is room for
        dey
        .assert PT_LEN = PT_MTR-1, error, "h_mtr"
        sta (lp),y
        jsr touched
        jmp pat_new
h_len:  jsr cur_pat
        ldy #PT_LEN
        lda (lp),y
        jsr step1
        beq @r
        cmp #33
        bcs @r
        ldy #PT_LEN
        sta (lp),y
        jsr touched
        jmp pat_new
@r:     rts
h_tempo:
        lda tempo
        jsr step1
        cmp #40
        bcc @r
        cmp #241
        bcs @r
        sta tempo
        jsr touched
        jmp draw_head
@r:     rts
h_swing:
        lda swing
        jsr step1
        bmi @r
        cmp #6
        bcs @r
        sta swing
        jsr touched
        jmp draw_head
@r:     rts
h_kit:  lda kitn
        jsr step1
        bpl :+
        lda #NKIT-1
:       cmp #NKIT
        bcc :+
        lda #0
:       sta kitn
        jsr kit_get
        jsr touched
        jsr draw_head
        jsr draw_names
        jmp draw_page0

; kit_get: kit kitn's eight drums
kit_get:
        lda kitn                ; x 128
        lsr a
        tay
        lda #0
        ror a
        clc
        adc #<kit_tab
        sta cp
        tya
        adc #>kit_tab
        sta cp+1
        sei
        ldy #127
:       lda (cp),y
        sta kit,y
        dey
        bpl :-
        cli
        rts

; ch_snd: the chosen drum's number X-F_SND; heard at once
ch_snd: txa
        sec
        sbc #F_SND
        sta p_v
        jsr keep_snd
        jsr trk_at
        clc
        adc p_v
        tax
        lda kit,x
        jsr step1
        bmi @r
        ldy p_v
        cmp p_max,y
        beq :+
        bcs @r
:       sta kit,x
        cpy #P_IDEA
        bne :+
        jsr idea_get            ; another idea: all its numbers
:       jsr touched
        jmp heard
@r:     rts
; heard: the drum sounds (not while it plays), its numbers drawn
heard:  lda on
        bne :+
        ldx trk
        lda #2
        sei
        jsr hit
        cli
:       jsr draw_names
        jmp draw_page0
; trk_at: A, X = the chosen drum's place in kit
trk_at: lda trk
        asl a
        asl a
        asl a
        asl a
        tax
        rts
; idea_get: the chosen drum as its idea is
idea_get:
        jsr trk_at
        lda kit,x
        asl a
        asl a
        asl a
        asl a
        tay
        sei
        lda #P_N
        sta e2
:       lda id_tab,y
        sta kit,x
        inx
        iny
        dec e2
        bne :-
        cli
        rts
; keep_snd: the kit kept for U
keep_snd:
        ldx #127
:       lda kit,x
        sta u_kit,x
        dex
        bpl :-
        lda #1
        sta u_what
        rts

; k_new: a new sound of the same idea; k_vary: the one there a little
; different (three of its numbers)
k_new:  jsr keep_snd
        jsr new_one
snd_done:
        jsr touched
        jmp heard
new_one:
        jsr idea_get
        jsr trk_at
        ldy #1
@p:     inx
        lda p_var,y             ; from -var to +var
        beq @n
        sta e2
        jsr random
:       cmp e2
        bcc :+
        beq :+
        sbc e2
        sbc #0
        jmp :-
:       sta e3
        jsr random
        lsr a
        lda e3
        bcc :+
        eor #$FF
        adc #0                  ; (carry set)
:       jsr p_add
@n:     iny
        cpy #P_N
        bne @p
        rts
k_vary: jsr keep_snd
        jsr vary_one
        jmp snd_done
vary_one:
        lda #3
        sta e3+1
@v:     jsr random
        and #15
        cmp #P_N
        bcs @v
        tay
        lda p_var,y
        beq @v
        jsr trk_at
        sty e2
        clc
        adc e2
        tax
        lda kit,x               ; (what it has not stays so)
        beq :+
        jsr random
        lsr a
        lda #1
        bcc @a
        lda #<-1
@a:     jsr p_add
:       dec e3+1
        bne @v
        rts
; p_add: A more (signed) at kit+X, number Y, within 0 and p_max; a decay
; there never to 0
p_add:  sta e2+1
        lda kit,x
        beq @r                  ; (0: none of it)
        clc
        adc e2+1
        bmi @lo
        beq @lo
        cmp p_max,y
        bcc @put
        lda p_max,y
        bcs @put
@lo:    lda #1
@put:   sta kit,x
@r:     rts

random: lda rnd                 ; (a 16-bit shift register)
        lsr rnd+1
        ror a
        bcc :+
        pha
        lda rnd+1
        eor #$B4
        sta rnd+1
        pla
:       sta rnd
        eor rnd+1
        eor CIA1_TALO
        rts

; ch_cell: the cell at the cursor: off, a hit, an accent, a roll
ch_cell:
        jsr cur_pat
        ldx stp
        lda trk
        jsr cell_get
        jsr step1
        and #3
k_cell_v:
        sta p_v
        ldx stp
        jsr cell_put
        jsr touched
        lda p_v
        beq :+
        lda on
        bne :+
        ldx trk
        lda p_v
        sei
        jsr hit
        cli
:       jmp draw_grid_c
k_ret:  lda #0
        sta fdir
        ldx fsel
        cpx #F_GRID
        beq ch_cell
        cpx #F_LIST
        beq l_take
        jmp chg
k_del:  lda fsel
        cmp #F_SONG
        beq @s
        jsr cur_pat
        lda #0
        beq k_cell_v
@s:     ldx s_sel
        lda #0
        sta song,x
        jsr touched
        jmp draw_page
; k_row0: SHIFT + DEL: the pad's row empty; k_clr: the pattern
k_row0: jsr keep_pat
        lda trk
        asl a
        asl a
        asl a
        tay
        ldx #8
        bne clr_n
k_clr:  jsr keep_pat
        ldy #0
        ldx #64
clr_n:  jsr cur_pat
        lda #0
:       sta (lp),y
        iny
        dex
        bne :-
        jsr touched
        jmp draw_grid

; l_take: the ready pattern l_sel into the pattern shown; its tempo and
; swing too, unless something plays
l_take: jsr keep_pat
        ldx l_sel
        lda l_lo,x
        sta cp
        lda l_hi,x
        sta cp+1
        ldy #PAT_SZ-1
        sei
:       lda (cp),y
        sta (lp),y
        dey
        bpl :-
        cli
        lda on
        bne :+
        ldy #PT_TEMPO
        lda (lp),y
        sta tempo
        iny
        lda (lp),y
        sta swing
:       jsr touched
        jmp pat_new

; keep_pat: the pattern shown kept for U (lp: it)
keep_pat:
        jsr cur_pat
        tya
        pha
        ldy #PAT_SZ-1
:       lda (lp),y
        sta u_pat,y
        dey
        bpl :-
        pla
        tay
        lda pat
        sta u_n
        lda #2
        sta u_what
        rts
; k_undo: the last change back (once more: again)
k_undo: lda u_what
        beq @r
        lsr a
        bcs @kit
        lda u_n
        sta pat
        jsr cur_pat
        ldy #PAT_SZ-1
:       lda (lp),y
        tax
        lda u_pat,y
        sta (lp),y
        txa
        sta u_pat,y
        dey
        bpl :-
        jmp pat_new
@kit:   ldx #127
        sei
:       ldy kit,x
        lda u_kit,x
        sta kit,x
        tya
        sta u_kit,x
        dex
        bpl :-
        cli
        jmp heard
@r:     rts
k_copy: jsr cur_pat
        ldy #PAT_SZ-1
:       lda (lp),y
        sta c_pat,y
        dey
        bpl :-
        lda #<txt_copied
        ldy #>txt_copied
        jmp msg
k_paste:
        lda c_pat+PT_LEN        ; (nothing copied yet)
        beq :++
        jsr keep_pat
        ldy #PAT_SZ-1
:       lda c_pat,y
        sta (lp),y
        dey
        bpl :-
        jsr touched
        jmp pat_new
:       rts

touched:
        lda #1
        sta dirty
        rts

; cur_pat: lp = the pattern shown; pat_ptr: pattern A (Y kept)
cur_pat:
        lda pat
pat_ptr:
        tax
        lda pat_lo,x
        sta lp
        lda pat_hi,x
        sta lp+1
        rts
; cell_at: Y = the byte of step X of the row trk (A it), A = its place in it
cell_get:
        jsr cell_at
        lda (lp),y
        ldy e3
        beq :++
:       lsr a
        lsr a
        dey
        bne :-
:       and #3
        rts
cell_at:
        lda trk
cell_ar:
        asl a
        asl a
        asl a
        sta e3
        txa
        lsr a
        lsr a
        ora e3
        tay
        txa
        and #3
        sta e3
        rts
; cell_put: step X of the row trk = A
cell_put:
        pha
        jsr cell_at
        ldx e3
        pla
        cpx #0
        beq :++
:       asl a
        asl a
        dex
        bne :-
:       sta e2
        ldx e3
        lda (lp),y
        and c_msk,x
        ora e2
        sta (lp),y
        rts

; ---------------------------------------------------------------------------
; The screen

        .segment "HICODE"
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
        dex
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
        ldx #0                  ; the file's name
:       cpx olen
        bcs :+
        lda oname,x
        jsr putc
        inx
        bne :-
:       lda olen
        beq :+
        lda #' '
        jsr putc
:
.ifdef FEEDBACK
        jsr fb_icon
.endif
        ldx #3                  ; the buttons
:       stx bi
        jsr draw_bar
        ldx bi
        dex
        bpl :-
        ldx #HW_N-1             ; the header's words
:       stx bi
        lda hw_col,x
        tay
        lda hw_row,x
        tax
        jsr at
        ldx bi
        lda hw_lo,x
        ldy hw_hi,x
        jsr puts
        ldx bi
        dex
        bpl :-
        jsr draw_head
        jsr draw_names
        jsr draw_grid
        jsr draw_page
        jsr draw_modes
        lda msg_t
        beq :+
        jmp msg_draw
:       rts

; draw_head: the header's fields
draw_head:
        ldx #F_MODE
:       txa
        pha
        jsr draw_field_x
        pla
        tax
        dex
        bpl :-
        rts

; draw_field: the field A; draw_field_x: X
draw_field:
        tax
draw_field_x:
        cpx #F_GRID
        bne :+
        jmp draw_grid_c
:       bcc @go
        cpx #F_LIST
        bcc :+
        jmp draw_page
:       lda page                ; (SOUND's, only there)
        beq @go
        rts
@go:    stx d_f
        lda f_col,x
        tay
        lda f_row,x
        tax
        jsr at
        ldx d_f
        lda #COL_BTN
        cpx fsel
        bne :+
        lda #COL_SEL
:       ldy f_w,x
        dey
        pha
:       lda #CH_BLOCK
        sta (dp),y
        pla
        sta (ep),y
        pha
        dey
        bpl :-
        pla
        cpx #F_SND
        bcs @snd
        txa
        asl a
        tay
        lda dh_t+1,y
        pha
        lda dh_t,y
        pha
        rts
@snd:   txa
        sbc #F_SND              ; (carry set)
        sta p_v
        jsr trk_at
        clc
        adc p_v
        tax
        lda kit,x
        ldx p_v
        beq put_idea
        cpx #P_WAVE
        beq @wave
        cpx #P_PITCH
        beq @note
        jmp put2
@wave:  sta d_w                 ; 5 letters
        asl a
        asl a
        adc d_w
        tax
        ldy #5
:       lda wv_nm,x
        jsr putc
        inx
        dey
        bne :-
        rts
@note:  ldx #'0'                ; C-0 to C-7
        sec
:       sbc #12
        bcc :+
        inx
        bne :-
:       adc #12
        stx d_w
        asl a
        tay
        lda txt_notes,y
        jsr putc
        lda txt_notes+1,y
        jsr putc
        lda d_w
        jmp putc
; put_idea: idea A's name, 5 letters
put_idea:
        sta d_w
        asl a
        asl a
        adc d_w
        tax
        ldy #5
:       lda id_nm,x
        jsr putc
        inx
        dey
        bne :-
        rts
dh_t:   .word dh_pat-1, dh_mtr-1, dh_len-1, dh_tempo-1, dh_swing-1, dh_kit-1, dh_mode-1
dh_pat: lda pat
        clc
        adc #'A'
        jsr putc
        lda #' '
        jsr putc
        jsr cur_pat             ; its name
        ldy #PT_NAME
:       lda (lp),y
        beq :+
        jsr putc
        iny
        cpy #PT_NAME+9
        bne :-
:       rts
dh_mtr: jsr cur_pat
        ldy #PT_MTR
        lda (lp),y
        asl a
        asl a
        tax
        ldy #4
:       lda mt_nm,x
        jsr putc
        inx
        dey
        bne :-
        rts
dh_len: jsr cur_pat
        ldy #PT_LEN
        lda (lp),y
        jmp put2
dh_mode:
        lda mode
        beq :+
        lda #<txt_song
        ldy #>txt_song
        jmp puts
:       lda #<txt_patt
        ldy #>txt_patt
        jmp puts
dh_tempo:
        lda tempo
        jmp put3
dh_swing:
        ldx swing
        lda sw_n,x
        jsr put2
        lda #'%'
        jmp putc
dh_kit: lda kitn
        asl a
        asl a
        asl a
        sec
        sbc kitn
        tax
        ldy #7
:       lda kit_nm,x
        jsr putc
        inx
        dey
        bne :-
        rts

; put3: A in three digits (the first a space); put2: two
put3:   ldx #'0'-1
        sec
:       inx
        sbc #100
        bcs :-
        adc #100
        pha
        txa
        cmp #'0'
        bne :+
        lda #' '
:       jsr putc
        pla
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

; draw_names: the pads: their keys, the drums on them: the chosen one lit,
; one that sounds, a silent one on the paper
draw_names:
        ldx #7
:       jsr draw_name
        dex
        bpl :-
        rts
draw_name:
        stx d_i
        txa
        clc
        adc #G_ROW
        tax
        ldy #0
        jsr at
        ldy #0
        lda #COL_KEY
        sta (ep),y
        lda d_i
        clc
        adc #$B1                ; (1)
        jsr putc
        lda #' '
        jsr putc
        lda d_i
        asl a
        asl a
        asl a
        asl a
        tax
        lda kit,x
        jsr put_idea
        ldx d_i
        lda #COL_ON
        ldy fl_t,x
        bne @c
        lda #COL_SEL
        cpx trk
        beq @c
        lda mutes
        and bit_t,x
        beq :+
        lda #COL_PAPER
        .byte $2C
:       lda #COL_BTN
@c:     ldy #2+4
        pha
        txa
        clc
        adc #G_ROW
        tax
        ldy #2
        jsr at
        ldx d_i
        pla
        ldy #4
:       sta (ep),y
        dey
        bpl :-
        rts

; draw_grid: the beats, the 256 steps; draw_grid_c: the cursor's column
; and row only (the one before too)
draw_grid:
        jsr grid_set
        ldx #31
:       stx d_s
        jsr draw_col
        ldx d_s
        dex
        bpl :-
        rts
draw_grid_c:
        jsr grid_set
        ldx stp_o
        stx d_s
        jsr draw_col
        ldx stp
        stx stp_o
        stx d_s
        jmp draw_col
; grid_set: the pattern's length, bar and beats
grid_set:
        jsr cur_pat
        ldy #PT_LEN
        lda (lp),y
        sta g_len
        iny
        lda (lp),y
        tax
        lda mt_bar,x
        sta g_bar
        txa
        asl a
        asl a
        sta g_bt
        rts
; draw_col: step d_s: its beat's number, its eight cells
draw_col:
        lda d_s                 ; its place in the bar
:       cmp g_bar
        bcc :+
        sbc g_bar
        bcs :-
:       sta d_w
        lda #0                  ; d_n: the beats up to it, d_b: 1 on one
        sta d_n
        ldx #0
        ldy g_bt
@b:     txa
        and #7
        bne :+
        lda mt_bt,y
        sta d_m
        iny
:       lda #0
        lsr d_m
        rol a
        sta d_b
        clc
        adc d_n
        sta d_n
        cpx d_w
        inx
        bcc @b
        lda #' '                ; above: the beat's number, a dot between
        ldx d_s
        cpx g_len
        bcs :+
        lda #'.'
        ldy d_b
        beq :+
        lda d_n
        ora #'0'
:       jsr scr_rev
        sta SCREEN+BT_ROW*40+G_COL,x
        ldy #0                  ; the colour of its cells
        cpx g_len
        bcs @c
        ldy #3
        cpx s_sh                ; (it sounds)
        beq @c
        ldy d_b
        iny
@c:     lda cl_t,y
        sta d_c
        ldx #7
@r:     stx d_i
        lda g_lo,x
        clc
        adc d_s
        sta dp
        sta ep
        lda g_hi,x
        adc #0
        sta dp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta ep+1
        lda d_s
        cmp g_len
        lda #CH_BLOCK
        bcs @p
        txa
        ldx d_s
        jsr cell_ar             ; (A: the row)
        lda (lp),y
        ldy e3
        beq :++
:       lsr a
        lsr a
        dey
        bne :-
:       and #3
        tay
        lda ce_t,y
@p:     ldy #0
        sta (dp),y
        lda d_c
        ldx d_i
        cpx trk                 ; the cursor
        bne :+
        ldx d_s
        cpx stp
        bne :+
        ldx fsel
        cpx #F_GRID
        bne :+
        lda #COL_SEL
:       sta (ep),y
        ldx d_i
        dex
        bpl @r
        rts

; ---------------------------------------------------------------------------
; The page below the grid

clr_page:
        ldx #39
:       lda #CH_BLOCK
        .repeat P_ROWS, i
        sta SCREEN+(P_ROW+i)*40,x
        .endrep
        lda #COL_PAPER
        .repeat P_ROWS, i
        sta COLRAM+(P_ROW+i)*40,x
        .endrep
        dex
        bpl :-
        rts

draw_page0:                     ; (SOUND only)
        lda page
        beq draw_page
        rts
draw_page:
        lda page
        beq @snd
        cmp #PG_LIST
        beq @lst
        jmp draw_song
@snd:   ldx #P_N-1              ; SOUND: the words, the numbers
:       stx d_j
        ldy sw_col,x
        lda f_row+F_SND,x
        tax
        jsr at
        ldx d_j
        lda sw_lo,x
        ldy sw_hi,x
        jsr puts
        lda d_j
        clc
        adc #F_SND
        tax
        jsr draw_field_x
        ldx d_j
        dex
        bpl :-
        rts
@lst:   lda l_sel               ; PATTERNS: the page of the chosen one
        ldx #0
:       cmp #LP_N
        bcc :+
        sbc #LP_N
        inx
        bne :-
:       lda #0
:       dex
        bmi :+
        adc #LP_N
        bne :-
:       sta l_top
        ldx #0
@n:     stx d_j
        lda #0                  ; its place: down the columns
        sta d_w
        txa
:       cmp #P_ROWS
        bcc :+
        sbc #P_ROWS
        inc d_w
        bne :-
:       adc #P_ROW
        tax
        ldy d_w
        lda lc_col,y
        tay
        jsr at
        ldy #8
        lda d_j
        clc
        adc l_top
        sta d_w
        tax
        cpx #NLIB
        lda #COL_PAPER
        bcs :+
        lda #COL_BTN
        cpx l_sel
        bne :+
        lda #COL_SEL
:       sta (ep),y
        dey
        bpl :-
        cpx #NLIB
        lda #<txt_sp9
        ldy #>txt_sp9
        bcs :+
        lda l_lo,x
        clc
        adc #PT_NAME
        pha
        lda l_hi,x
        adc #0
        tay
        pla
:       sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        jsr putc
        iny
        cpy #9
        bne :-
        ldx d_j
        inx
        cpx #LP_N
        bne @n
        rts

; draw_song: two rows of 16 patterns, their places above
draw_song:
        ldx #NSONG-1
@s:     stx d_j
        txa
        and #15
        asl a
        adc #5
        tay
        txa
        ldx #P_ROW+1
        cmp #16
        bcc :+
        ldx #P_ROW+3
:       jsr at
        ldx d_j
        lda song,x
        beq :+
        clc
        adc #'A'-1
        .byte $2C
:       lda #'.'
        jsr scr_rev
        ldy #0
        sta (dp),y
        lda #COL_BTN
        cpx s_sel
        bne :+
        ldx fsel
        cpx #F_SONG
        bne :+
        lda #COL_SEL
:       ldx d_j
        cpx si_sh
        bne :+
        lda #COL_ON
:       sta (ep),y
        dex
        bpl @s
        ldx #P_ROW+1
        ldy #1
        jsr at
        lda #<txt_n1
        ldy #>txt_n1
        jsr puts
        ldx #P_ROW+3
        ldy #1
        jsr at
        lda #<txt_n17
        ldy #>txt_n17
        jmp puts

; draw_modes: what is lit: PLAY, REC, the page's tab
draw_modes:
        ldx #COL_BTN
        lda on
        beq :+
        ldx #COL_ON
:       txa
        ldx #PL_N-1
:       sta COLRAM+BAR2_ROW*40+PL_COL,x
        dex
        bpl :-
        ldx #COL_BTN
        lda rec
        beq :+
        ldx #COL_ON
:       txa
        sta COLRAM+BAR2_ROW*40+RC_COL+1
        sta COLRAM+BAR2_ROW*40+RC_COL+2
        lda luck
        ora #'0'+$80
        sta SCREEN+BAR3_ROW*40+LK_COL+5
        ldx #COL_BTN
        lda luck
        beq :+
        ldx #COL_ON
:       txa
        ldx #4                  ; (its key's letter stays)
:       sta COLRAM+BAR3_ROW*40+LK_COL+1,x
        dex
        bpl :-
        ldx #2
@t:     stx d_i
        lda #COL_BTN
        cpx page
        bne :+
        lda #COL_SEL
:       ldy tb_n,x
        pha
        lda tb_c,x
        tax
        pla
:       sta COLRAM+TAB_ROW*40,x
        inx
        dey
        bne :-
        ldx d_i
        dex
        bpl @t
        rts

; show: once a frame: the step that sounds, the pads that do
show:   lda msg_t
        beq :+
        dec msg_t
        bne :+
        jsr msg_blank
:       ldx #7
@p:     lda fl_n,x
        cmp fl_o,x
        beq :+
        sta fl_o,x
        lda #6
        sta fl_t,x
        bne @d
:       lda fl_t,x
        beq @n
        dec fl_t,x
        bne @n
@d:     stx d_j
        jsr draw_name
        ldx d_j
@n:     dex
        bpl @p
        ldy #$FF                ; the step: only in the pattern shown
        ldx #$FF
        lda on
        beq :+
        lda mode
        beq @m
        ldx cur_si
@m:     lda cur_p
        cmp pat
        bne :+
        ldy cur_s
:       cpx si_sh
        beq :+
        stx si_sh
        tya
        pha
        lda page
        cmp #PG_SONG
        bne @k
        jsr draw_song
@k:     pla
        tay
:       cpy s_sh
        beq @r
        lda s_sh
        sty s_sh
        pha
        jsr grid_set
        pla
        jsr @col
        lda s_sh
@col:   cmp #32
        bcs @r
        sta d_s
        jmp draw_col
@r:     rts

; draw_bar: the row of buttons X: {K the key K, the next letter in the key's
; colour; ~K the key K; a space the paper, | a space of the button
draw_bar:
        lda br_lo,x
        sta cp
        lda br_hi,x
        sta cp+1
        lda x40_t,x
        sta bko
        lda br_row,x
        tax
        ldy #0
        sty bcol
        sty key_b
        sty kcol
        sty b_i
        jsr at
@n:     ldy b_i
        lda (cp),y
        beq @rest
        inc b_i
        cmp #'{'
        bne :+
        lda #COL_KEY
        sta kcol
        bne @kb
:       cmp #'~'
        bne :+
@kb:    ldy b_i
        lda (cp),y
        sta key_b
        inc b_i
        bne @n
:       cmp #' '
        beq @sp
        cmp #'|'
        bne :+
        lda #' '
:       jsr scr_rev
        ldy bcol
        sta (dp),y
        lda #COL_PAPER
        ldx key_b
        beq @c
        lda kcol
        bne @c
        lda #COL_BTN
@c:     sta (ep),y
        lda #0
        sta kcol
        beq @k
@sp:    ldy bcol
        lda #0
        sta key_b
@k:     tya
        clc
        adc bko
        tax
        lda key_b
        sta bar_key,x
        inc bcol
        bne @n
@rest:  ldy bcol
        cpy #40
        bcs @r
        tya
        clc
        adc bko
        tax
        lda #0
        sta bar_key,x
        inc bcol
        bne @rest
@r:     rts

; msg: the text at A/Y on the status line for a while; msg_e: an error's
msg:    ldx #COL_BTN
        .byte $2C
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
        jsr at
        lda #<msg_txt
        ldy #>msg_txt
        jmp puts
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

; ---------------------------------------------------------------------------
; The mouse: carry set: A the key it stands for

mouse:  lda mdx
        ora mdy
        beq :+
        lda mouse_on
        bne :+
        inc mouse_on
        jsr pointer_on
:       jsr wheel_poll          ; the wheel: the value under the pointer
        lda wheel
        beq @nw
        ldx #0                  ; (up: more)
        asl a
        bcs :+
        inx
:       stx fdir
        jsr mouse_cell
        jsr fld_hit
        bcs @nw
        cpx #F_GRID
        beq @nw
        cpx #F_SONG
        beq @nw
        cpx #F_LIST
        bne :+
        lda fdir                ; (the list: up is back)
        eor #1
        sta fdir
:       txa
        pha
        jsr f_go
        pla
        tax
        jsr chg
@nw:    lda in_p1
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        beq @held
        txa
        bne @down
        lda #0
        sta paint
@no:    clc
        rts
@held:  txa                     ; held: the cells it goes over get the same
        beq @no
        lda paint
        beq @no
        jsr mouse_cell
        jsr cell_hit
        bcs @no
        cpx stp
        bne :+
        cpy trk
        beq @no
:       jsr cell_go
        jsr cur_pat
        lda paint
        and #3
        jsr k_cell_v
        clc
        rts
@down:  lda mouse_on
        beq @no
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col              ; the title bar: the close box, the @
        beq @close
.ifdef FEEDBACK
        cmp #39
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
:       ldx #3                  ; a row of buttons
:       cmp br_row,x
        beq @bar
        dex
        bpl :-
        jsr cell_hit
        bcs @f
        jsr cell_go             ; a step: on or off; dragged: the same
        jsr cur_pat
        ldx stp
        jsr cell_get
        tay
        lda #$81                ; (off: a hit; else off)
        cpy #0
        beq :+
        lda #$80
:       sta paint
        and #3
        jsr k_cell_v
        clc
        rts
@bar:   lda mc_col
        clc
        adc x40_t,x
        tax
        lda bar_key,x
        cmp #1
        rts
@f:     lda mc_col              ; a pad: it sounds
        cmp #7
        bcs :+
        lda mc_row
        sec
        sbc #G_ROW
        cmp #8
        bcs :+
        tax
        lda pad_k,x
        sec
        rts
:       jsr fld_hit
        bcs @n2
        cpx #F_LIST
        beq @lst
        cpx #F_SONG
        beq @sng
        cpx fsel                ; a field: chosen; again: a step more
        beq @again
        txa
        jsr f_go
@n2:    clc
        rts
@again: lda #'+'
        sec
        rts
@lst:   cmp l_sel               ; a pattern: chosen; again: taken
        php
        sta l_sel
        lda #F_LIST
        jsr f_go
        plp
        bne @n2
        lda #KEY_RETURN
        sec
        rts
@sng:   cmp s_sel
        php
        sta s_sel
        lda #F_SONG
        jsr f_go
        plp
        bne @n2
        beq @again

; cell_go: the cursor at step X of row Y
cell_go:
        sty trk
        stx stp
        lda #F_GRID
        jsr f_go
        jmp trk_new
; cell_hit: the pointer on the grid: carry clear, X its step, Y its row
cell_hit:
        lda mc_row
        sec
        sbc #G_ROW
        cmp #8
        bcs @r
        tay
        lda mc_col
        sec
        sbc #G_COL
        bcc @no
        tax
        cpx g_len
@r:     rts
@no:    sec
        rts
; fld_hit: carry clear: X the field under the pointer (A: F_LIST's, F_SONG's
; item)
fld_hit:
        ldx #F_MODE
        jsr @look
        bcc @r
        lda page
        bne @pg
        ldx #F_LIST-1
@look:  lda mc_row
        cmp f_row,x
        bne @n
        lda mc_col
        sec
        sbc f_col,x
        bcc @n
        cmp f_w,x
        bcc @r
@n:     dex
        cpx #F_SND-1
        beq @x
        cpx #<-1
        bne @look
@x:     sec
@r:     rts
@pg:    cmp #PG_SONG
        beq @song
        lda mc_row
        sec
        sbc #P_ROW
        cmp #P_ROWS
        bcs @r
        sta d_w
        ldx #LC_N-1
:       lda mc_col
        cmp lc_col,x
        bcs :+
        dex
        bpl :-
        bmi @x
:       txa                     ; x 5
        asl a
        asl a
        stx d_n
        adc d_n
        adc d_w
        adc l_top
        cmp #NLIB
        bcs @r
        ldx #F_LIST
        rts
@song:  ldx #0
        lda mc_row
        cmp #P_ROW+1
        beq :+
        cmp #P_ROW+3
        bne @x
        ldx #16
:       stx d_w
        lda mc_col
        sec
        sbc #5
        bcc @x
        lsr a
        cmp #16
        bcs @x
        ora d_w
        ldx #F_SONG
        clc
        rts

; ---------------------------------------------------------------------------
; Files

; io_begin: before a drive is used: nothing sounds, no sprites, the KERNAL's
; interrupt; io_end: ours again (then draw_screen)
io_begin:
        sei
        jsr play_off
        cli
        lda #0
        sta VIC_SPREN
        jmp irq_off
io_end: lda #COL_INK
        sta VIC_BG0
        lda #0
        sta NDX
        sta mb_prev
        jsr irq_on
        jsr wait_frame
        jsr wait_frame
        jsr mouse_init
        lda mouse_on
        beq :+
        jmp pointer_on
:       rts

k_open: jsr sure
        bcs :+
        rts
:       jsr io_begin
        lda drive
        sta ch_drive
        jsr chooser
        php
        jsr io_end
        jsr draw_screen
        plp
        bcs @r
        ldx ch_olen
        beq @r
        cpx #NAME_MAX+1
        bcs @r
        stx olen
        lda ch_drive
        sta drive
        ldy #0
:       lda #0
        cpy olen
        bcs :+
        lda ch_out,y
:       sta oname,y
        iny
        cpy #NAME_MAX
        bne :--
        jmp load
@r:     rts

; load: the file oname
load:   lda #<txt_loading
        ldy #>txt_loading
        jsr msg
        jsr io_begin
        jsr to_nbuf
        lda #<rbuf
        sta lp
        lda #>rbuf
        sta lp+1
        lda #<(rbuf+DRM_N+1)
        sta lim
        lda #>(rbuf+DRM_N+1)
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
        jsr no_name
        jsr draw_screen
        jmp status_msg
@bad:   jsr no_name
        jsr draw_screen
        lda #<txt_bad
        ldy #>txt_bad
        jmp msg_e
@read:  lda lp
        cmp #<(rbuf+DRM_N)
        bne @bad
        lda lp+1
        cmp #>(rbuf+DRM_N)
        bne @bad
        ldx #3
:       lda rbuf,x
        cmp txt_drm1,x
        bne @bad
        dex
        bpl :-
        lda #<rbuf              ; to its place
        sta cp
        lda #>rbuf
        sta cp+1
        lda #<filed
        sta dp
        lda #>filed
        sta dp+1
        ldx #>(DRM_N+255)
        ldy #0
:       lda (cp),y
        sta (dp),y
        iny
        bne :-
        inc cp+1
        inc dp+1
        dex
        bne :-
        jsr check
        jsr draw_screen
        lda #<txt_loaded
        ldy #>txt_loaded
        jmp msg
no_name:
        lda #0
        sta olen
        rts
; check: a file's numbers within their bounds
check:  lda f_pat
        and #NPAT-1
        sta pat
        lda f_mode
        and #1
        sta mode
        lda luck
        and #3
        sta luck
        lda #0
        sta dirty
        sta u_what
        lda tempo
        cmp #40
        bcc @t
        cmp #241
        bcc :+
@t:     lda #120
        sta tempo
:       lda swing
        cmp #6
        bcc :+
        lda #0
        sta swing
:       lda kitn
        cmp #NKIT
        bcc :+
        lda #0
        sta kitn
:       ldx #127
@k:     txa
        and #15
        tay
        cpy #P_N
        bcs @kn
        lda p_max,y
        cmp kit,x
        bcs @kn
        sta kit,x
@kn:    dex
        bpl @k
        ldx #NSONG-1
@s:     lda song,x
        cmp #NPAT+1
        bcc :+
        lda #0
        sta song,x
:       dex
        bpl @s
        ldx #NPAT-1
@p:     txa
        pha
        jsr pat_ptr
        ldy #PT_LEN
        lda (lp),y
        beq @l
        cmp #33
        bcc :+
@l:     lda #32
        sta (lp),y
:       iny
        lda (lp),y
        cmp #NMETER
        bcc :+
        lda #0
        sta (lp),y
:       pla
        tax
        dex
        bpl @p
        rts

; defaults: a new song: the first kit, ROCK, HOUSE, HIP HOP, SAMBA in the
; first four patterns, the rest empty
defaults:
        ldx #7
:       lda txt_drm1,x
        sta filed,x
        dex
        bpl :-
        ldx #$FF
        stx s_sh
        stx si_sh
        lda #F_GRID
        sta fsel
        lda #120
        sta tempo
        jsr kit_get
        ldx #0
@p:     stx e2
        txa
        jsr pat_ptr
        ldx e2
        ldy #PAT_SZ-1
        cpx #DEF_N
        bcs @empty
        lda def_t,x
        tax
        lda l_lo,x
        sta cp
        lda l_hi,x
        sta cp+1
:       lda (cp),y
        sta (lp),y
        dey
        bpl :-
        bmi @n
@empty: ldy #PT_LEN
        lda #32
        sta (lp),y
@n:     ldx e2
        inx
        cpx #NPAT
        bne @p
        lda #1
        sta song
        sta song+1
        rts

k_save: jsr ask_name
        bcc :+
        rts
:       lda #<txt_saving
        ldy #>txt_saving
        jsr msg
        jsr io_begin
        lda pat
        sta f_pat
        lda mode
        sta f_mode
        jsr to_nbuf
        lda #<filed
        sta lp
        lda #>filed
        sta lp+1
        lda #<(filed+DRM_N)
        sta lim
        lda #>(filed+DRM_N)
        sta lim+1
        jsr write_file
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
to_nbuf:
        ldx #NAME_MAX-1
:       lda oname,x
        sta nbuf,x
        dex
        bpl :-
        lda olen
        sta nlen
        rts

; ask_name: the name typed on the status line (oname, olen), .DRM64 after it
; when it is not there; carry set: cancelled
ask_name:
        lda #0
        sta NDX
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
        jsr at
        lda #<txt_saveas
        ldy #>txt_saveas
        jsr puts
        lda dp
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
        cmp #KEY_BACK
        beq @no
        jsr le_key
        bcc @draw
        ldx #NBADCH-1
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
@no:    jsr msg_blank
        sec
        rts
@ok:    ldx le_len
        beq @no
        cpx #TXT_EXT_N+1
        bcc @add
        ldy #TXT_EXT_N-1
:       lda ebuf-1,x
        cmp txt_ext,y
        bne @add
        dex
        dey
        bpl :-
        bmi @has
@add:   ldx le_len
        cpx #NAME_MAX-TXT_EXT_N
        bcc :+
        ldx #NAME_MAX-TXT_EXT_N
:       ldy #0
:       lda txt_ext,y
        sta ebuf,x
        inx
        iny
        cpy #TXT_EXT_N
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
        clc
        rts

; sure: carry set: no changes, or they may go
sure:   sec
        lda dirty
        beq @r
        lda #<txt_dirty
        ldy #>txt_dirty
        jsr msg_e
        lda #0
        sta NDX
@w:     jsr GETIN
        cmp #'Y'
        beq @y
        cmp #'N'
        beq @n
        cmp #KEY_STOP
        bne @w
@n:     jsr msg_blank
        clc
@r:     rts
@y:     sec
        rts
k_quit: jsr sure
        bcc :+
        sei
        jsr play_off
        cli
        jsr irq_off
        jmp sys_quit
:       rts
quit_hook:
        jsr all_off
        ldx nsid                ; the volumes too
:       lda sid_lo-1,x
        sta ip
        lda sid_hi-1,x
        sta ip+1
        ldy #$18
        lda #0
        sta (ip),y
        dex
        bne :-
        rts

; ch_mask: (chooser.inc) carry set, not listed: folders and disk images are,
; and names that end in .DRM64
ch_mask:
        ldx ch_n
        lda ch_t1,x
        cmp #'D'
        beq @keep
        cmp #'C'
        beq @keep
        ldy ch_len
        cpy #TXT_EXT_N
        bcc @drop
        ldx #TXT_EXT_N-1
:       dey
        lda (ch_p),y
        cmp txt_ext,x
        bne @drop
        dex
        bpl :-
@keep:  clc
        rts
@drop:  sec
        rts

; ---------------------------------------------------------------------------
; The tick

        .segment "CODE"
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
        sta f_busy
        cli
        rts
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
        lda phase
        clc
        adc #1
        and #3
        sta phase
        jsr engine
        lda clk                 ; the KERNAL's clock, 60 a second
        clc
        adc #60
        cmp #200
        bcc :+
        sbc #200
        pha
        jsr UDTIM
        pla
:       sta clk
        inc tk                  ; (k_tap's)
        bne :+
        inc tk+1
        bne :+
        lda #$80
        sta tk+1
:       lda phase
        bne irq_x
        lda f_busy
        bne irq_x
        inc f_busy              ; once in four, the frame's part: the
        cli                     ;  sounds may come in between
        inc frame
        jsr mouse_frame
        lda #$FF                ; the keys (not while port 1 has a line down:
        sta CIA1_PRA            ;  the mouse's buttons read as keys)
        lda CIA1_PRB
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F
        sta CIA1_PRA
        sei
        lda #0
        sta f_busy
irq_x:  pla
        tay
        pla
        tax
        pla
        rti

wait_frame:
        lda frame
:       cmp frame
        beq :-
        rts

; detect_system: ntsc = 1 on a 60 Hz machine
detect_system:
        lda #0
        sta ntsc
@w1:    lda VIC_RASTER
        bne @w1
@w2:    lda VIC_CTRL1
        bpl @w2
@w3:    lda VIC_RASTER
        cmp #$20
        bcs @pal
        lda VIC_CTRL1
        bmi @w3
        inc ntsc
@pal:   rts

        .include "drumsnd.inc"
        .segment "HICODE"
        .include "dfile.inc"
        .include "lineed.inc"
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_WHEEL = 1
PORTS_WHEEL_HI = 1
PORTS_IRQ_HI = 2
        .include "ports.inc"
        .segment "HICODE"
QUIT_HOOK  = 1
QUIT_ZP_AT = ip
QUIT_ZP_N  = 4
        .include "prefs.inc"
APP_INIT_HI = 1
APP_QUITFX = $C000
        .include "app.inc"
        .segment "HICODE"
CH_KEEP = 1
CH_STAY = 1
CH_MAX  = 92                    ; (rbuf)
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
.ifdef FEEDBACK
.define FB_ID "DRUM V", DRUM_VERSION
        .include "feedback.inc"
        .segment "HICODE"
.endif
        .include "sidfind.inc"

; ---------------------------------------------------------------------------
        .include "drumrnd.inc"

        .segment "RODATA"
        .include "drum_tab.inc"
txt_title:  .byte "DRUM V", DRUM_VERSION, " ", 0
ch_t_title: .byte "DRUM V", DRUM_VERSION, " OPEN DRM64", 0
; the fields' places: the header's, the grid (none), SOUND's
f_row:  .byte H1_ROW, H1_ROW, H1_ROW, H2_ROW, H2_ROW, H2_ROW, H2_ROW, 0
        .byte P_ROW, P_ROW+1, P_ROW, P_ROW+1, P_ROW+2, P_ROW+3, P_ROW, P_ROW+1, P_ROW+2, P_ROW+3, P_ROW+4, P_ROW+2, P_ROW+3, P_ROW+4
f_col:  .byte 9, 28, 37, 9, 19, 27, 35, 0
        .byte 8, 8, 22, 22, 22, 22, 36, 36, 36, 36, 22, 8, 8, 8
f_w:    .byte 11, 4, 2, 3, 3, 7, 4, 0
        .byte 5, 5, 3, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2
snd_o:  .byte 0, 1, 11, 12, 13, 2, 3, 4, 5, 10, 6, 7, 8, 9   ; down its columns
sw_col: .byte 1, 1, 15, 15, 15, 15, 29, 29, 29, 29, 15, 1, 1, 1
.define SWORDS w_idea, w_wave, w_pitch, w_bend, w_drop, w_decay, w_noise, w_hiss, w_snap, w_claps, w_hold, w_level, w_fat, w_det
sw_lo:  .lobytes SWORDS
sw_hi:  .hibytes SWORDS
w_idea: .byte "IDEA", 0
w_wave: .byte "WAVE", 0
w_pitch: .byte "PITCH", 0
w_bend: .byte "BEND", 0
w_drop: .byte "DROP", 0
w_decay: .byte "DECAY", 0
w_noise: .byte "NOISE", 0
w_hiss: .byte "HISS", 0
w_snap: .byte "SNAP", 0
w_claps: .byte "CLAPS", 0
w_hold: .byte "HOLD", 0
w_level: .byte "LEVEL", 0
w_fat:  .byte "FAT", 0
w_det:  .byte "DETUNE", 0
wv_nm:  .byte "TRI  SAW  PULSETHIN BELL "
hw_row: .byte H1_ROW, H1_ROW, H1_ROW, H2_ROW, H2_ROW, H2_ROW
hw_col: .byte 1, 22, 33, 1, 13, 23
HW_N = * - hw_col
.define HWORDS hw_1, hw_2, hw_3, hw_4, hw_5, hw_6
hw_lo:  .lobytes HWORDS
hw_hi:  .hibytes HWORDS
hw_1:   .byte "PATTERN", 0
hw_2:   .byte "METER", 0
hw_3:   .byte "LEN", 0
hw_4:   .byte "TEMPO", 0
hw_5:   .byte "SWING", 0
hw_6:   .byte "KIT", 0
txt_song: .byte "SONG", 0
txt_patt: .byte "LOOP", 0
txt_sp9: .byte "         "
txt_n1:  .byte " 1", 0
txt_n17: .byte "17", 0
lc_col: .byte 1, 11, 21, 31
pg_f:   .byte F_SND, F_LIST, F_SONG
; the buttons
br_row: .byte BAR1_ROW, BAR2_ROW, BAR3_ROW, TAB_ROW
x40_t:  .byte 0, 40, 80, 120
br_lo:  .lobytes bar1, bar2, bar3, bar4
br_hi:  .hibytes bar1, bar2, bar3, bar4
bar1:   .byte " C=+ {", KEY_CBM_O, "OPEN {", KEY_CBM_S, "SAVE  {CCOPY {PPASTE {UUNDO", 0
PL_COL  = 7
PL_N    = 4
bar2:   .byte " { S{ P{ A{ C{ E|PLAY {RREC {MMUTE {TTAP  {", KEY_STOP, "S{", KEY_STOP, "T{", KEY_STOP, "O{", KEY_STOP, "P", 0
RC_COL  = 12
LK_COL  = 28
bar3:   .byte " PAD: {NNEW {VVARY  {BBEAT {AALTER  {LLUCK|0  ~+", "+ ~--", 0
bar4:   .byte " {", KEY_F3, "F{", KEY_F3, "3 ~", KEY_TAB, "SOUND ~", KEY_TAB+1, "PATTERNS ~", KEY_TAB+2, "SONG  {", KEY_F5, "F{", KEY_F5, "5 ~", KEY_F5, "< ~", KEY_F7, "> {", KEY_F7, "F{", KEY_F7, "7", 0
tb_c:   .byte 4, 10, 19
tb_n:   .byte 5, 8, 4
; the cells: a dot, a hit, an accent, a roll; their colours: past the end,
; a step, a beat, what sounds
ce_t:   .byte $AE, CH_RADIO_ON, CH_SOLID, $BD
cl_t:   .byte COL_PAPER, COL_PAPER, COL_BTN, COL_ON
c_msk:  .byte $FC, $F3, $CF, $3F
g_lo:   .repeat 8, i
        .byte <(SCREEN+(G_ROW+i)*40+G_COL)
        .endrep
g_hi:   .repeat 8, i
        .byte >(SCREEN+(G_ROW+i)*40+G_COL)
        .endrep
pat_lo: .repeat NPAT, i
        .byte <(pats+i*PAT_SZ)
        .endrep
pat_hi: .repeat NPAT, i
        .byte >(pats+i*PAT_SZ)
        .endrep
def_t:  .byte 0, 7, 12, 30
DEF_N = * - def_t
txt_notes:  .byte "C-C#D-D#E-F-F#G-G#A-A#B-"
txt_copied: .byte "COPIED: P PUTS IT INTO ANOTHER", 0
txt_loading: .byte "LOADING", 0
txt_loaded: .byte "LOADED", 0
txt_saving: .byte "SAVING", 0
txt_saved:  .byte "SAVED", 0
txt_saveas: .byte "SAVE AS ", 0
txt_bad:    .byte "NOT DRUM'S SONG", 0
txt_dirty:  .byte "SONG NOT SAVED: GO ON? Y/N", 0
txt_ext:    .byte ".DRM64"
TXT_EXT_N = * - txt_ext
txt_drm1:   .byte "DRM1", 0, 0, 0, 0
txt_badch:  .byte $22, ",:*?="
NBADCH = * - txt_badch

        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $E0*8
FONT_MEM = <($10 | ((font >> 10) & $0E))

        .segment "BSS"
filed:                          ; the file, as it is on the disk
        .res 4                  ; DRM1
tempo:  .res 1
swing:  .res 1                  ; 0-5
kitn:   .res 1                  ; the kit it came from
mutes:  .res 1                  ; a bit a pad
f_pat:  .res 1                  ; (pat, mode)
f_mode: .res 1
luck:   .res 1                  ; 0-3 (drumrnd.inc)
        .res 5
kit:    .res 8*16               ; the eight drums
song:   .res NSONG              ; the song: patterns, 1-16; 0 its end
pats:   .res NPAT*PAT_SZ
DRM_N = * - filed
        .res 255                ; (load copies whole pages)
rbuf = ch_names                 ; (a file read: the chooser's list lent)
        .assert CH_MAX*16 > DRM_N, error, "rbuf"
u_what: .res 1                  ; U: 1 the kit, 2 a pattern
u_n:    .res 1
u_kit:  .res 128
u_pat:  .res PAT_SZ
c_pat:  .res PAT_SZ             ; C, P
ntsc:   .res 1
frame:  .res 1
phase:  .res 1
f_busy: .res 1
tk:     .res 2
clk:    .res 1
nsid:   .res 1
sf_v:   .res SF_VARS
rnd:    .res 2
kc:     .res 1
rec:    .res 1
page:   .res 1
fsel:   .res 1                  ; the field chosen
f_old:  .res 1
fdir:   .res 1                  ; 0 up, 1 down
trk:    .res 1                  ; the pad chosen, the step
stp:    .res 1
stp_o:  .res 1
l_sel:  .res 1
l_top:  .res 1
s_sel:  .res 1
s_sh:   .res 1                  ; the step, the song's place shown lit
si_sh:  .res 1
fl_o:   .res 8
fl_t:   .res 8
paint:  .res 1
mb_prev: .res 1
dirty:  .res 1
p_v:    .res 1
e2:     .res 2
e3:     .res 2
g_len:  .res 1
g_bar:  .res 1
g_bt:   .res 1
d_b:    .res 1
d_c:    .res 1
d_f:    .res 1
d_i:    .res 1
d_j:    .res 1
d_m:    .res 1
d_n:    .res 1
d_s:    .res 1
d_w:    .res 1
bi:     .res 1
b_i:    .res 1
bko:    .res 1
bcol:   .res 1
kcol:   .res 1
key_b:  .res 1
bar_key: .res 160
msg_t:  .res 1
msg_col: .res 1
msg_txt: .res 40
oname:  .res NAME_MAX
olen:   .res 1
ebuf:   .res NAME_MAX+1
