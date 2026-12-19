; ===========================================================================
; deepnote - the "deep note": many voices from a cluster of random pitches
; gliding together into a huge chord of D over six octaves; a demo on every
; SID there is (docs/DEEPNOTE.md)
;
;   DEEPNOTE          plays at once, until Q
;
; The sound (the user: "make a demo using all u64 SIDs that plays
; https://en.wikipedia.org/wiki/Deep_Note"): our own synthesis of the
; technique. Every voice of every SID found (3 a SID: 1 SID 3 voices, 4
; SIDs 12, 8 SIDs 24) plays a sawtooth. Its pitch, semitones from C1 in
; 8.8 fixed point, starts at random between G3 and G4 (196-392 Hz) and
; wanders (a random walk of its speed, kept in that band); from T_GLIDE
; it moves towards its chord tone by (target - pitch) / 2^k a tick, k
; going down from 9 to 2 (the glide speeding up, the cluster sweeping
; apart into the chord), and is the tone exactly from T_SNAP. The tones:
; D1 D3 D5 D2 D4 D6 A2 A3 A4 A5 F#6 in this order, the last voice (up
; to 11) the one F#6 on top, static: D major, only slightly (the user:
; "d major, with static f# at the top"; 3 voices: D1 D3 F#6; 6: D1 D3
; D5 A2 A4 F#6, 0.07; 9: D1-D6 A2 A3 F#6); the copies after the eleventh
; detuned a few cents up and down, never the F#; the top D a little
; sharp.
; A pitch becomes the SID's frequency through a table of the top octave
; in 1/64 semitones (tools/deepnote_tab.py, PAL or NTSC), shifted right
; for the octaves below. Each SID: the low-pass filter, its cutoff swept
; open as the chord comes and closed again as it fades; the volume up a
; step every 80 ticks, 5 to 15; the voices' attack half a second, the
; release (from T_FADE) 9 seconds. A tick is 1/50 s on PAL and NTSC (a
; frame, NTSC one in six left out), 1/33 s with SLOW: about 34 s, or 52.
;
; The SIDs (sid_find): $D400 is the first; then every $20 of $D420-$D7E0
; and $DE00-$DEE0 (not $DF00: the REU's and the Ultimate's registers;
; not $D600 on a C128: its VDC) is tried with sidfind.inc's tests
; (SYSINFO's): not a mirror of a SID found (sid_mirror_of), and a SID
; (sid_model), all at 1 MHz (0.06: a U64's turbo off for the search),
; the screen blanked. At most 8. An Ultimate 64's UltiSIDs and sockets
; wherever its menu puts them, VICE's -sidextra (with sound on: else
; OSC3 is not emulated); left and right as the machine wires them.
; With 1 SID (0.07; 1 or 2 before), from T_SNAP for 6 s, D2-D6 jump through D and
; A (arp; 0.06, the user: "If there are not many SIDs it could
; arpeggiate d and a notes a bit").
;
; In a window in the mac64 skin (docs/GUI.md): the title bar with the
; close box, the button bar, the SIDs' row (screen row 23: each address a
; toggle, lit when it plays, 0.11, the user: "make those toggles, so the
; user can select which sids to play": a click or keys 1-8; one stays lit;
; playing, played again at once with the new set), the status line (N
; SIDS, M VOICES; what is playing; PAL or NTSC). The button bar:
;   PLAY    one toggle (0.11; the user: "deepnote has "play", "stop"
;           and "again" buttons. one should be enough, lit up when
;           playing"): stopped, a play glyph and PLAY: a click, P or SPACE
;           plays a new random start; playing, lit, a stop glyph and
;           STOP: the voices let go (S too); the right button, SHIFT+P or
;           R: the same start again (REPLAY); A a new start (a key only)
;   SLOW    a toggle (L; lit when on): one and a half times as long
; (0.11: no SIDS button, no I: the SIDs' row instead)
; Q, C= + Q, RUN/STOP or the close box quits. The @ in the title bar's
; corner, C= + B or C= + @: feedback (FEEDBACK builds: do_fb). The mouse (1351, port 1):
; the pointer (sprite 7) shows when it moves.
;
; The picture: a hires bitmap (VIC bank 1) in rows 3-20, time going right
; (322 ticks to the 320 pixels), each voice's pitch drawn up (2 pixels a
; semitone, C1 at the bottom): a line from where it was a tick before,
; so the swarm draws itself and turns into straight lines, the chord.
; The colour of each cell column as it is reached, by the time: blue,
; purple, red, orange, yellow, white at the climax; then the chord's
; columns shimmer (a row a tick recoloured, white and yellow), and fade
; to brown and grey. At the climax "DEEP NOTE" in three expanded sprites
; (bank 1, the letters from chars14_mac) glowing, fading with the sound.
;
; The split (common/raster.inc, dn_list): rows 0-1 and 21-23 of SCREEN
; text (bank 0, chars14_mac), rows 3-20 the bitmap, g lines lower (0-7;
; the shake, sh_top, sh_bot: 8 lines of FLD above and below it, so the
; text rows 21-23 show as the screen's rows 22-24); rows 2 and 21 plain
; (row 2 CH_PLAIN in both banks, as BOXES), so the stores at PF_LINE
; never show. The KERNAL's IRQ below the picture. The work (the voices,
; the SIDs, the drawing, the keys and the mouse) in the main loop, once a
; frame after the list's END.
;
; Memory: the program $0801-$37FF, the font $3800-$3EFF (loaded there),
; the pointer $3FC0; bank 1: the title's sprites $4000-$40BF, the bitmap's colours
; BM_SCR $4400-$47E7 (sprite pointers $47F8-), the quit's TV $4800-$4DFF
; (lent), the frequency table FT $4E00-$53FF (copied: PAL or NTSC), the
; voices' variables VARS $5400-$54E7, BSS from $54E8 (0.07), the bitmap $6000-$7F3F, the
; pointer's copy $7FC0.
; ===========================================================================

        .include "sys.inc"
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 0                 ; chars14_mac (docs/FONT.md): the chrome
        .include "font.inc"     ;  (and glyphs.inc)

.define DEEPNOTE_VERSION "0.11"

SCREEN  = $0400                 ; the text screen (bank 0)
COLRAM  = $D800
TSPR    = $4000                 ; the title's three sprites (bank 1)
BM_SCR  = $4400                 ; the bitmap's colours (bank 1: as SCREEN)
FT      = $4E00                 ; the frequencies: lo 3 pages, hi 3 pages
BITMAP  = $6000                 ;  the bitmap ($D018's bit 3: +$2000)

; each voice's variables, in bank 1 after FT (0.06: BSS was full)
VARS    = FT + $600             ; $5400-$54BF
p_lo    = VARS                  ; each voice: its pitch (8.8, from C1)
p_hi    = p_lo + NV_MAX
t_lo    = p_hi + NV_MAX         ;  its tone
t_hi    = t_lo + NV_MAX
vel     = t_hi + NV_MAX         ;  its wandering speed (signed)
yprev   = vel + NV_MAX          ;  its line, a tick before
vr_lo   = yprev + NV_MAX        ;  its SID's registers
vr_hi   = vr_lo + NV_MAX
colfg   = vr_hi + NV_MAX        ; each cell column's colour (* 16)
        .assert colfg + 40 <= BITMAP, error, "VARS: below the bitmap"
        .import __BSS_RUN__, __BSS_SIZE__
        .assert __BSS_RUN__ >= colfg + 40, lderror, "BSS: after VARS"
        .assert __BSS_RUN__ + __BSS_SIZE__ <= BITMAP, lderror, "BSS: below the bitmap"
        .assert font_src = FONT, lderror, "the font: loaded at FONT"
FONT    = $3800                 ; chars14_mac, loaded here (bank 0; 0.07)
SPR_DATA = $3FC0                ; the pointer's sprite (ports.inc)
SPR_DATA1 = SPR_DATA + $4000    ;  its copy in bank 1
SPR_PTRS1 = BM_SCR + $3F8       ;  bank 1's sprite pointers
VIC_SP0X   = $D000              ; sprite 0's x, y (1, 2 after it)
VIC_SP0Y   = $D001
VIC_CTRL1  = $D011              ; bit 5: bitmap
VIC_CTRL2  = $D016              ; bits 0-2: the fine scroll (shake)
CTRL2_STD  = $C8                ;  40 columns, still
VIC_RASTER = $D012
VIC_SPYEXP = $D017
VIC_MEMSETUP = $D018            ; the screen, font and bitmap's places
VIC_SPPRI  = $D01B
VIC_SPMC   = $D01C
VIC_SPXEXP = $D01D
VIC_SPXHI  = $D010              ; bit 8 of the sprites' x
VIC_BORDER = $D020
VIC_BG0    = $D021
VIC_SP0COL = $D027
CIA1_PRA = $DC00                ; (ports.inc)
CIA2_PRA = $DD00                ; bits 0-1: the VIC's bank (3 - bank)
FONT_MEM = <(((SCREEN >> 6) & $F0) | ((FONT >> 10) & $0E)) ; $D018
        .assert (FONT_MEM & $08) <> 0 && ((BITMAP & $3FFF) = $2000), error, "the bitmap at $2000 of its bank"
        .assert (BM_SCR & $3FFF) = (SCREEN & $3FFF), error, "BM_SCR: SCREEN's place in bank 1"

; a SID's registers, from its base (voice n: + 7n)
SID_FLO  = $00                  ; the frequency
SID_FHI  = $01
SID_PWLO = $02
SID_PWHI = $03
SID_CTRL = $04                  ; the waveform, test, gate
SID_AD   = $05
SID_SR   = $06
SID_V3FLO = $0E                 ; voice 3's (the tests)
SID_V3FHI = $0F
SID_V3CTRL = $12
SID_FCLO = $15                  ; the filter's cutoff (bits 0-2)
SID_FCHI = $16                  ;  (bits 3-10)
SID_RESF = $17                  ; resonance, the voices filtered
SID_MODE = $18                  ; the filter's mode, the volume
SID_OSC3 = $1B                  ; voice 3's oscillator, read
SW_SAW   = $20
SW_TEST  = $08
SW_GATE  = $01
SF_CART  = $DE00                ; (a cartridge's register there: bit 7 off)

CTRL_TXT = $1B                  ; $D011: text, 25 rows
CTRL_BM  = $3B                  ;  hires bitmap
CH_BLOCK = $A0                  ; a blank cell (all paper)
CH_PLAIN = $F0 | COL_PAPER      ; solid: the plain rows (BOXES')
CH_PLAY  = $E0                  ; a play triangle (ours: font_src, 0.11)
CH_STOP  = $E1                  ; a stop square
        .assert COL_PAPER < 2, error, "CH_PLAIN: $F0-$F1"
KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_SID   = $FE                 ; (an address in the SIDs' row clicked)
BAR_ROW  = 1
PF_TOP   = 3                    ; the picture's rows in the screen
PF_ROWS  = 18                   ;  (0.08: 18, and 8 lines for the shake)
PF_H     = PF_ROWS * 8          ; 144 pixels
PLAIN_ROW = PF_TOP + PF_ROWS    ; the plain row below (screen row 22)
SID_ROW  = PLAIN_ROW + 1        ; (the screen's rows: shown a row lower,
STA_ROW  = SID_ROW + 1          ;  as rows 23 and 24, after the 8 lines)
SID_Y    = SID_ROW + 1          ; the SIDs' row on the screen (the mouse)
TOP_LINE = 40                   ; above the picture
PF_LINE  = 70                   ; in row 2 (67-74): the bitmap's
BOT_LINE = 215                  ; + g: after row 20's first line (211 + g)
GUI_LINE = 227                  ; row 21 (plain)
LOW_LINE = 251                  ; below the picture: the KERNAL
SH_G0    = 4                    ; the picture's lines down at rest (1-7: sh_top)
TITLE_Y  = 50 + 8*4 + 2         ; the title's sprites: row 4
TITLE_X  = 24 + (320 - 144) / 2

NSID_MAX = 8
NV_MAX   = NSID_MAX * 3

; the time, in ticks (1/50 s)
T_GLIDE  = 200                  ; the glide begins (4 s)
T_HOLD   = 800                  ; the chord (16 s)
T_SNAP   = 850                  ;  every voice on its tone exactly
T_FADE   = 1400                 ; the voices let go (28 s: the chord held 5 s
                                ;  after the arpeggio, so it is "inserted")
T_END    = 1700                 ; silence (34 s)
ARP_SID  = 2                    ;  (2 SIDs or more: none, 0.07; the user: "i
                                ;  guess no arpeggio for 2 sids (thus shorter)")
T_SKIP   = 1125                 ; without the arpeggio, at T_SKIP the time jumps
T_CUT    = 250                  ;  T_CUT ticks on: the hold 6 s as before the
                                ;  arpeggio was "inserted" (29 s in all)
X_STEP2  = 56                   ; (the picture's step then: 320 in T_END - T_CUT)
VOL0     = 6                    ; the volume at the start, +1 every
VOL_STEP = 80                   ;  so many ticks to 15
BAND_LO  = 31                   ; the start: G3 to G4 (semitones from C1)
BAND_N   = 12
X_STEP   = 48                   ; pixels a tick * 256 (320 in T_END)
FC0      = 12                   ; the cutoff's start (its high byte)
FILT     = $47                  ; resonance 4, voices 1-3 filtered
LP       = $10                  ; the low-pass mode

; the status line's what (st_ph)
PH_STOP  = 0
PH_WANDER = 1
PH_GLIDE = 2
PH_CHORD = 3
PH_FADE  = 4
PH_DONE  = 5

APP_DETECT = 1                  ; the C128 too, without xdos64 (app.inc)

        .segment "ZEROPAGE"
cp:     .res 2                  ; (puts: the text)
sp:     .res 2                  ; (puts: where)
vp:     .res 2                  ; a voice's SID registers (sid_find: C)
tp:     .res 2                  ; the frequency table (sid_find: F)
        .segment "ZPFREE": zeropage ; ($FB: deepnote.cfg)
RS_ZP:  .res 2                  ; (raster.inc)
bp:     .res 2                  ; the bitmap (plot)
det_p = bp                      ; (detect.inc, in sys_init only)
zc = vp                         ; (sid_find: the place tried)
zf = tp                         ;  a SID found

        .segment "LOADADDR"
        .word $0801

        .include "deepnote.r64.inc"   ; (its resource lines: DEEPNOTE.R64)
        .segment "EXEHDR"
        prog_info "+PNCEIDGKH #T"

        .segment "CODE"

start:  jsr sys_init            ; what quit gives back (app.inc)
        ldx #7                  ; CH_PLAIN solid (bank 0's font)
        lda #$FF
:       sta FONT+CH_PLAIN*8,x
        dex
        bpl :-
        lda app_caps            ; the frequencies for this machine to FT
        and #CM_PAL
        sta pal
        lda #<ft_pal
        ldy #>ft_pal
        ldx pal
        bne :+
        lda #<ft_ntsc
        ldy #>ft_ntsc
:       sta cp
        sty cp+1
        lda #<FT
        sta sp
        lda #>FT
        sta sp+1
        ldx #6
        jsr copy_pages
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE                ;  (sys_quit gives it back)
        lda #FONT_MEM
        sta VIC_MEMSETUP
        lda #COL_INK
        sta VIC_BG0
        lda CIA2_PRA            ; the banks' values for $DD00
        and #$FC
        ora #3
        sta bank0
        and #$FC
        ora #2
        sta bank1
        lda #0
        sta slow
        sta state
        sta mb_prev
        sta NDX
        jsr sid_find            ; the SIDs (all used)
        lda #$FF                ; (all the SIDs lit)
        sta smask
        jsr sids_use
        jsr set_rate
        lda VIC_RASTER          ; the seed: never 0
        ora #1
        sta seed
        lda TIME+2
        sta seed+1
        lda #$FF                ; the byte the VIC shows in idle lines
        sta SPR_DATA+63         ;  ($3FFF, bank 0; bank 1's too):
        sta SPR_DATA1+63
        sta sh_r                ;  black, as text too (the shake's 8 lines)
        lda #SH_G0
        sta sh_g
        lda #CTRL2_STD
        sta sh_x16
        jsr bm_init
        jsr title_init
        jsr mouse_init
        jsr draw_screen
        jsr set_list
        ldx #<dn_list
        ldy #>dn_list
        jsr rs_start
        jsr do_again            ; playing at once
        lda rs_frame
        sta seen

; the loop, once a frame (the list's END, below the picture)
; the loop: the frames gone since it last looked (at most 2: a tick that
; took longer than a frame is caught up, the time kept), each a tick or
; none by the rate; then the keys and the mouse
loop:   lda rs_frame
        cmp seen
        beq loop
        tax
        sec
        sbc seen
        stx seen
        cmp #3
        bcc :+
        lda #2
:       sta frames
@f:     lda state
        beq @poll
        lda rate                ; a tick this frame? (0: every frame)
        beq @tick
        clc
        adc acc
        sta acc
        bcc @next
@tick:  jsr do_tick
@next:  dec frames
        bne @f
@poll:  jsr poll
        bcc loop
        ; (on to quit)

; quit: the voices silent, the picture text (for the TV), then the
; machine as it was
quit:   jsr silence
        lda #0
        sta t_on         ; (the title off)
        sta sh_lvl              ; (the shake off)
        lda bank0
        sta l_pfb
        lda #CTRL_TXT
        sta l_pfc
        lda rs_frame            ; (a frame of it seen)
:       cmp rs_frame
        beq :-
        jmp sys_quit

; copy_pages: X pages from (cp) to (sp)
copy_pages:
        ldy #0
:       lda (cp),y
        sta (sp),y
        iny
        bne :-
        inc cp+1
        inc sp+1
        dex
        bne :-
        rts

; set_rate: the ticks a frame (acc's step; 0 every frame): PAL 1, NTSC
; 5/6; SLOW two thirds of that
set_rate:
        ldx #0
        lda pal
        bne :+
        ldx #2
:       lda slow
        beq :+
        inx
:       lda rates,x
        sta rate
        lda #0
        sta acc
        rts
rates:  .byte 0, 171, 213, 142

; ---------------------------------------------------------------------------
; The SIDs

        .scope sidfind          ; (its sid_lo/hi its own)
SID_ANY = 1                     ; (sid_mirror_of)
        .include "sidfind.inc"
        .endscope
sid_at_z = zc                   ; (sidfind.inc: the place tried)
sid_of_z = zf                   ;  a SID found

; sid_find: nsid and sid_lo/sid_hi: $D400, then each place of cand_lo/hi
; that is not a mirror of one found and answers as a SID (at most 8).
; The tests are sidfind.inc's (SYSINFO's, INFO's, MIDIPLAY's): a mirror
; by sid_mirror_of (a found SID's noise stopped by the place's test bit,
; read a raster line apart), a SID by sid_model (OSC3 read 12 cycles
; after it is let go: $0B a 6581, $0A an 8580). All at 1 MHz (0.06: a
; U64's turbo off for the search, as SYSINFO runs, a raster line or two
; for the new speed to take; then put back), the screen blank (no bad
; lines to delay a read)
sid_find:
        lda VIC_CTRL1           ; the screen blank: from the next frame's
        pha                     ;  start
        and #$EF
        sta VIC_CTRL1
:       bit VIC_CTRL1           ; (lines 256 on, then line 0)
        bpl :-
:       bit VIC_CTRL1
        bmi :-
        lda sidfind::SF_TURBO   ; 1 MHz (no U64: $FF, nothing done)
        sta sf_spd
        lda #0
        sta sidfind::SF_TURBO
        jsr sf_line             ; (the new speed taken)
        jsr sf_line
        jsr @find
        lda sf_spd              ; the speed as it was
        sta sidfind::SF_TURBO
        pla
        sta VIC_CTRL1
        rts
@find:  lda #<$D400
        sta sid_lo
        lda #>$D400
        sta sid_hi
        lda #1
        sta nsid
        ldx #0
@next:  stx sf_i
        lda cand_hi,x
        cmp #$D6                ; a C128's VDC there: not tried
        bne :+
        lda app_caps
        and #CM_C128
        bne @skip
        lda cand_hi,x
:       sta sid_at+1
        lda cand_lo,x
        sta sid_at
        php
        sei
        jsr sf_mirror
        bcs @no
        jsr sidfind::sid_model
        cmp #$0B                ; a 6581
        beq @yes
        cmp #$0A                ;  an 8580
        beq @yes
@no:    plp
        jmp @skip
@yes:   plp
        ldx nsid
        lda sid_at
        sta sid_lo,x
        lda sid_at+1
        sta sid_hi,x
        inx
        stx nsid
        cpx #NSID_MAX
        beq @r
@skip:  ldx sf_i
        inx
        cpx #CAND_N
        bne @next
@r:     rts

; sf_mirror: carry set when the place sid_at is a SID found again
; (sidfind.inc's sid_mirror_of, against each found)
sf_mirror:
        ldx nsid
@f:     dex
        bmi @no
        stx sf_m
        lda sid_lo,x
        sta zf
        lda sid_hi,x
        sta zf+1
        jsr sidfind::sid_mirror_of
        ldx sf_m
        bcc @f
        rts                     ; (carry set: still, a mirror)
@no:    clc
        rts

; sf_line: to the next raster line (A, the flags used)
sf_line:
        lda VIC_RASTER
:       cmp VIC_RASTER
        beq :-
        rts

; the places tried after $D400
cand_lo:
        .repeat 31, i
        .byte <($D420 + i*$20)
        .endrep
        .repeat 8, i
        .byte <($DE00 + i*$20)
        .endrep
cand_hi:
        .repeat 31, i
        .byte >($D420 + i*$20)
        .endrep
        .repeat 8, i
        .byte >($DE00 + i*$20)
        .endrep
CAND_N = * - cand_hi

; silence: every SID found: the gates off, released fast, the volume off
silence:
        ldx nsid
@s:     dex
        bmi @r
        lda sid_lo,x
        sta vp
        lda sid_hi,x
        sta vp+1
        ldy #SID_CTRL
        jsr @v
        ldy #SID_CTRL+7
        jsr @v
        ldy #SID_CTRL+14
        jsr @v
        ldy #SID_MODE
        lda #0
        sta (vp),y
        beq @s
@v:     lda #0
        sta (vp),y
        iny
        sta (vp),y              ; (AD, SR 0: released at once)
        iny
        sta (vp),y
        rts
@r:     rts

; let_go: the voices used let go (STOP): a short release
let_go: ldx nv
@l:     dex
        bmi @r
        jsr voice_vp
        ldy #SID_SR
        lda #$F6
        sta (vp),y
        ldy #SID_CTRL
        lda #SW_SAW
        sta (vp),y
        jmp @l
@r:     rts

; gates_off: the voices used let go (the fade: the release as set)
gates_off:
        ldx nv
@l:     dex
        bmi @r
        jsr voice_vp
        ldy #SID_CTRL
        lda #SW_SAW
        sta (vp),y
        jmp @l
@r:     rts

; voice_vp: vp = voice X's registers
voice_vp:
        lda vr_lo,x
        sta vp
        lda vr_hi,x
        sta vp+1
        rts

; sid_regs: every SID used: the filter (cutoff fc, mode, the volume)
sid_regs:
        lda fc                  ; (the cutoff's low 3 bits)
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        sta sf_t
        lda vol
        ora #LP
        sta sf_m
        ldx nuse
@s:     dex
        bmi @r
        lda u_lo,x
        sta vp
        lda u_hi,x
        sta vp+1
        ldy #SID_FCLO
        lda sf_t
        sta (vp),y
        iny
        lda fc+1
        sta (vp),y
        iny
        lda #FILT
        sta (vp),y
        iny
        lda sf_m
        sta (vp),y
        jmp @s
@r:     rts

; ---------------------------------------------------------------------------
; Playing

; do_again: a new random start, played
do_again:
        jsr rnd
        eor TIME+2
        sta seed0
        jsr rnd
        eor VIC_RASTER
        ora #1
        sta seed0+1
        ; (on to do_play)

; do_play: from the start, the start's seed again
do_play:
        jsr silence
        lda seed0
        sta seed
        lda seed0+1
        sta seed+1
        jsr sids_use            ; the voices: 3 a SID used (lit)
        lda #0                  ; voice v = SID v mod nuse, its voice v / nuse
        sta tick
        sta tick+1
        sta xpos
        sta xpos+1
        sta xacc
        sta fc
        sta shim_r
        ldx #X_STEP             ; the picture's step, the shimmer's first
        ldy #SHIM_COL           ;  column: with the arpeggio or without
        lda nuse
        cmp #ARP_SID
        bcc :+
        ldx #X_STEP2
        ldy #SHIM_COL2
:       stx x_step
        sty shim_c
        lda #0
        sta shim_p
        sta t_on
        lda #$FF
        sta col
        lda #FC0
        sta fc+1
        lda #VOL0
        sta vol
        lda #VOL_STEP
        sta vcnt
        lda #9
        sta kshift
        ldx #0                  ; X the voice, Y its SID, sf_t its voice there
        ldy #0
        sty sf_t
@v:     lda u_lo,y
        clc
        adc sf_t
        sta vr_lo,x
        lda u_hi,y
        sta vr_hi,x
        iny
        cpy nuse
        bcc :+
        ldy #0
        lda sf_t
        adc #7-1                ; (carry set)
        sta sf_t
:       inx
        cpx nv
        bcc @v
        ldx #0                  ; each voice: its arpeggio (arp_v; none
@a:     lda #$FF                ;  with 3 SIDs or more)
        ldy nuse
        cpy #ARP_SID
        bcs :+
        lda arp_v,x
:       sta arp_x,x
        inx
        cpx nv
        bcc @a
        dex                     ; the last: the F#, static
        lda #$FF
        sta arp_x,x
        lda arp_iv              ; (the first step's wait)
        sta arp_c
        lda #0
        sta arp_s
        sta arp_d
        ldx #0                  ; each voice: a start, a speed, a target
@p:     stx sf_i
        jsr rnd                 ; the start: BAND_LO + 0-12 semitones
        sta sf_t
        lda #0
        sta sf_m
        ldy #BAND_N             ; rnd * 12 (16 bits)
        lda #0
:       clc
        adc sf_t
        bcc :+
        inc sf_m
:       dey
        bne :--
        ldx sf_i
        sta p_lo,x
        lda sf_m
        clc
        adc #BAND_LO
        sta p_hi,x
        jsr rnd
        and #15
        sec
        sbc #8
        ldx sf_i
        sta vel,x
        ldy tone_of,x           ; the target: the tone, detuned
        lda nv                  ; (6 voices, 2 SIDs: tone6's, 0.07)
        cmp #6
        bne :+
        ldy tone6,x
:       lda nv                  ;  (11 voices or fewer: the last the F#,
        cmp #TONE_FS+2          ;  the one on top; more: voice 10's)
        bcs @tn
        txa
        clc
        adc #1
        cmp nv
        bne @tn
        ldy #TONE_FS
@tn:    lda #0
        sta t_lo,x
        lda tones,y
        sta t_hi,x
        lda detune,x
        clc
        adc tone_dt,y
        bpl :+
        dec t_hi,x
:       sta t_lo,x
        jsr pitch_y
        sta yprev,x
        inx
        cpx nv
        bcc @p
        jsr bm_clear
        jsr sid_regs            ; the filter and volume, then the voices
        ldx nv
@g:     dex
        bmi @on
        jsr voice_vp
        jsr freq
        ldy #SID_AD
        lda #$A0                ; attack 500 ms, decay none
        sta (vp),y
        iny
        lda #$FD                ; sustain full, release 9 s
        sta (vp),y
        ldy #SID_PWLO
        lda #0
        sta (vp),y
        iny
        lda #8
        sta (vp),y
        ldy #SID_CTRL
        lda #SW_SAW|SW_GATE
        sta (vp),y
        jmp @g
@on:    lda #1
        sta state
        lda #PH_WANDER
        sta st_ph
        jsr draw_bar
        jmp draw_status

; do_stop: the voices let go, the picture kept
do_stop:
        lda state
        beq @r
        jsr let_go
        lda #0
        sta state
        sta sh_lvl              ; (the shake off)
        sta t_on
        jsr title_show
        lda #PH_STOP
        sta st_ph
        jsr draw_bar
        jmp draw_status
@r:     rts

; do_tick: the time a tick on: the filter, the volume, the voices, the picture
do_tick:
        inc tick
        bne :+
        inc tick+1
:       lda nuse                ; no arpeggio: the time cut short
        cmp #ARP_SID
        bcc @ks
        lda tick
        cmp #<T_SKIP
        bne @ks
        lda tick+1
        cmp #>T_SKIP
        bne @ks
        lda #<(T_SKIP+T_CUT)
        sta tick
        lda #>(T_SKIP+T_CUT)
        sta tick+1
@ks:    ldx #0                  ; the phase, and the glide's k: the
@kl:    lda tick                ;  stages begun
        cmp k_tl,x
        lda tick+1
        sbc k_th,x
        bcc @k
        inx
        cpx #K_N
        bne @kl
@k:     lda k_k,x
        sta kshift
        lda k_ph,x
        cmp st_ph
        beq @same
        sta st_ph
        cmp #PH_FADE
        bne :+
        jsr gates_off
        jsr shim_end
:       lda st_ph
        cmp #PH_DONE
        bne :+
        lda #0
        sta state
        sta t_on
        jsr title_show
        jsr draw_bar
:       jsr draw_status
@same:  lda st_ph               ; the volume, every VOL_STEP ticks to 15
        cmp #PH_CHORD
        bcs @fc
        dec vcnt
        bne @fc
        lda #VOL_STEP
        sta vcnt
        lda vol
        cmp #15
        bcs @fc
        inc vol
@fc:    lda st_ph               ; the cutoff: up by 16 + tick / 8, then
        cmp #PH_FADE            ;  down a step a tick from the fade
        bcs @down
        lda tick+1
        sta sf_t
        lda tick
        lsr sf_t
        ror a
        lsr sf_t
        ror a
        lsr sf_t
        ror a
        clc
        adc #16
        bcc :+
        lda #$FF
:       adc fc
        sta fc
        bcc @regs
        inc fc+1
        bne @regs
        lda #$FF
        sta fc+1
        bne @regs
@down:  lda fc+1
        cmp #FC0+4
        bcc @regs
        dec fc+1
@regs:  jsr sid_regs
        lda st_ph               ; the title's colour
        jsr title_col
        lda xacc                ; the picture: x on
        clc
        adc x_step
        sta xacc
        bcc :+
        lda xpos
        cmp #<319
        lda xpos+1
        sbc #>319
        bcs :+
        inc xpos
        bne :+
        inc xpos+1
:       jsr plot_x
        jsr arp                 ; (1 or 2 SIDs: the arpeggio's step)
        jsr shake
        ldx nv                  ; every voice
@v:     dex
        bmi @shim
        jsr voice
        jmp @v
@shim:  lda st_ph
        cmp #PH_CHORD
        bne @r
        jmp shimmer
@r:     rts

; the glide's stages: from tick (k_th, k_tl) on, k_k (the shift) and the
; phase
k_tl:   .lobytes T_GLIDE, 400, 520, 620, 700, 760, T_HOLD, T_FADE, T_END
k_th:   .hibytes T_GLIDE, 400, 520, 620, 700, 760, T_HOLD, T_FADE, T_END
K_N = * - k_th
k_k:    .byte 0, 9, 8, 7, 6, 5, 4, 2, 2, 2
k_ph:   .byte PH_WANDER, PH_GLIDE, PH_GLIDE, PH_GLIDE, PH_GLIDE, PH_GLIDE
        .byte PH_GLIDE, PH_CHORD, PH_FADE, PH_DONE

; voice: voice X a tick on: its pitch (wandering, or towards its tone),
; its frequency, its line
voice:  lda kshift
        bne @glide
        lda vel,x               ; wandering: the speed added
        jsr add_vel
        jsr rnd                 ; now and then a new speed
        and #7
        bne @band
        jsr rnd
        and #15
        sec
        sbc #8
        clc
        adc vel,x
        cmp #<-12               ; (at most 12 either way)
        bcs :+
        cmp #12+1
        bcc :+
        lda vel,x
:       sta vel,x
@band:  lda p_hi,x              ; kept in the band
        cmp #BAND_LO
        bcs :+
        lda vel,x
        bpl @o1
        eor #$FF
        adc #1
        sta vel,x
        jmp @out
:       cmp #BAND_LO+BAND_N
        bcc @o1
        lda vel,x
        bmi @o1
        eor #$FF
        clc
        adc #1
        sta vel,x
@o1:    jmp @out
@glide: lda tick+1              ; exactly the tone from T_SNAP
        cmp #>T_SNAP
        bcc @g
        bne @snap
        lda tick
        cmp #<T_SNAP
        bcc @g
@snap:  lda t_lo,x
        sta p_lo,x
        lda t_hi,x
        sta p_hi,x
        jmp @out
@g:     lda t_lo,x              ; d = target - pitch
        sec
        sbc p_lo,x
        sta d_lo
        lda t_hi,x
        sbc p_hi,x
        sta d_hi
        ldy #0                  ; d / 2^k: d (24 bits) * 2^(8-k), its
        cmp #$80                ;  high two bytes (k 9: one right)
        bcc :+
        dey
:       sty d_x
        ldy kshift
        cpy #9
        bcc :+
        cmp #$80                ; (k 9)
        ror d_x
        ror a
        ror d_lo
        jmp @fin
:       sta d_hi
        lda sh_n-2,y            ; 8 - k shifts left
        tay
        beq @w8
:       asl d_lo
        rol d_hi
        rol d_x
        dey
        bne :-
@w8:    lda d_hi
@fin:   sta d_lo                ; (the result: d_x d_lo)
        lda d_x
        sta d_hi
@add:   lda p_lo,x
        clc
        adc d_lo
        sta p_lo,x
        lda p_hi,x
        adc d_hi
        sta p_hi,x
        lda tick                ; the wandering's speed dies away
        and #3
        bne @w
        lda vel,x
        beq @out
        bmi :+
        dec vel,x
        bpl @w
:       inc vel,x
@w:     lda vel,x
        jsr add_vel
@out:   jsr voice_vp
        jsr freq
        jmp line

sh_n:   .byte 6, 5, 4, 3, 2, 1, 0 ; (k 2-8: 8 - k)

; shake: the screen shaken while the chord plays (the user: "shake the
; screen a bit while the final part plays"; 0.07: "not enough. more
; pronounced faster, like earthquake"; 0.08: "too slow, too weak, doesn't
; seem to move right, kind of seems to get stuck"). Here, a tick: only
; how hard (sh_lvl 0-4), by the time: rising from the landing (16 s) to
; the peak (19-21.5 s), dying away to the fade's end. The moves are the
; IRQ's, a new place every frame (sh_frame; 0.07 moved it a tick, from
; the main loop, which falls behind a frame at times: the place held, and
; its random repeated in short cycles)
shake:  ldy #0
        ldx #SH_N
@f:     dex
        bmi @s
        lda tick
        cmp sh_tl,x
        lda tick+1
        sbc sh_th,x
        bcc @f
        ldy sh_lv,x
@s:     sty sh_lvl
        rts
sh_tl:  .lobytes T_HOLD, T_HOLD+60, T_HOLD+110, T_SNAP+100, T_SNAP+225, T_SNAP+325, T_FADE, T_FADE+150
sh_th:  .hibytes T_HOLD, T_HOLD+60, T_HOLD+110, T_SNAP+100, T_SNAP+225, T_SNAP+325, T_FADE, T_FADE+150
SH_N = * - sh_th
sh_lv:  .byte 1, 2, 3, 4, 3, 2, 1, 0

; The moves (0.08). y: the picture (rows 3-20, 144 lines) g lines down in
; the 152 between the plain rows 2 and 21, g 1-7 (SH_G0, 4, at rest; the
; screen's rows 0-1 and 21-24 stay): above it g lines, below it 8 - g,
; where the VIC has no bad line (FLD: YSCROLL changed a line at a time,
; never the line's own) and shows its idle byte ($3FFF, $FF: black); so
; the screen has 24 rows of text (the SIDs' row and the status line are
; rows 22 and 23 of SCREEN; 25 rows of 8 lines leave none to spare: the
; bottom ones would go into the border). Not more than 7 down: row 21
; must start at 227, and the switch to text comes in a black line below
; the picture. x: $D016's fine scroll, 0-7 pixels, 40 columns (0.10).
; The title's sprites move with it. Each frame: the direction turned (3
; times in 4, y and x on their own), the amount the level's or one less,
; and now and then a jolt (level in 32): as far as it goes, 4

; sh_frame: (sh_bot's end, line 227) the next frame's place
sh_frame:
        ldx sh_lvl
        bne @go
        lda #SH_G0              ; still
        sta sh_g
        lda #CTRL2_STD
        sta sh_x16
        lda #0
        jmp @spr
@go:    jsr sh_rnd              ; (16 bits: sh_r, sh_r+1)
        lda sh_am-1,x
        sta sh_my
        sta sh_mx
        cpx #2
        bcc @j
        lda sh_r                ; one less: y by bit 2
        and #4
        beq :+
        dec sh_my
:       lda sh_r+1              ;  x by bit 7
        bpl @j
        dec sh_mx
@j:     lda sh_r                ; a jolt: bits 3-7 below the level
        lsr a
        lsr a
        lsr a
        cmp sh_jc-1,x
        bcs @d
        lda #4
        sta sh_my
        sta sh_mx
@d:     lda sh_r                ; the directions: turned unless bits 0-1
        and #3                  ;  are 0 (y: sh_r's, x: sh_r+1's)
        beq :+
        lda sh_dir
        eor #1
        sta sh_dir
:       lda sh_r+1
        and #3
        beq :+
        lda sh_dir
        eor #2
        sta sh_dir
:       lda sh_dir              ; y: SH_G0 + or - the amount (1-7)
        and #1
        beq @up
        lda #SH_G0
        clc
        adc sh_my
        cmp #8
        bcc @y
        lda #7
        bne @y
@up:    lda #SH_G0              ; (not 0, 0.10: line 75 FLD, sh_top; 4 up
        sec                     ;  as 3, the most down)
        sbc sh_my
        bne @y
        lda #1
@y:     sta sh_g
        lda sh_dir              ; x: 4-7 or 3-0
        and #2
        beq @l
        lda #3
        clc
        adc sh_mx
        bne @x
@l:     lda #4
        sec
        sbc sh_mx
@x:     tay
        ora #CTRL2_STD          ;  (40 columns: 0.10)
        sta sh_x16
        tya
@spr:   sta sh_t                ; the title with the picture: x + A, y
        ldx #4                  ;  + g - SH_G0
        ldy #2
:       lda t_x,y
        clc
        adc sh_t
        sta VIC_SP0X,x
        lda sh_g
        adc #TITLE_Y-SH_G0      ;  (C clear)
        sta VIC_SP0Y,x
        dex
        dex
        dey
        bpl :-
        lda sh_g                ; the list's WAIT below
        clc
        adc #BOT_LINE
        sta l_botw
        rts
sh_am:  .byte 1, 2, 3, 4        ; the amount a level (one less, by chance)
sh_jc:  .byte 1, 2, 3, 4        ; its jolts' chance in 32, a frame

; sh_rnd: the shake's own random: a 16-bit xorshift (7, 9, 8: John
; Metcalf's), all bits good (0.07's r * 5 + 1: its low bits short cycles)
sh_rnd: lda sh_r+1
        lsr a
        lda sh_r
        ror a
        eor sh_r+1
        sta sh_r+1
        ror a
        eor sh_r
        sta sh_r
        eor sh_r+1
        sta sh_r+1
        rts

; sh_top: (the list, at PF_LINE, after the mode's store) row 3 at line
; 75 + g (g 1-7): FLD to line 74; at 75's start YSCROLL (3 + g) & 7, at
; its end the fine scroll (sh_hb). 0.10: line 75 black (FLD), the scroll
; changed in it: its left pixels as far as the scroll goes show the last
; colour the VIC read, the plain row's (white) after row 2, black after
; an FLD line; till 0.09 in 74, hidden by the 38 columns' border
sh_top: lda l_pfc               ; the mode (bitmap; quitting text)
        and #$F8
        sta sh_m
        lda sh_g                ; row 3's YSCROLL
        clc
        adc #3
        and #7
        ora sh_m
        tay
        lda bank1
        sta sh_bk
        ldx sh_x16
        lda #PF_LINE+5          ; 75
        jsr sh_spr
        lda #PF_LINE+4
        jsr sh_fld
        lda #PF_LINE+5
        jmp sh_hb

; sh_bot: (the list, at BOT_LINE + g) FLD below row 20 (from 211 + g)
; to line 225, black; at 226's start text, bank 0, YSCROLL 3: row 21 at
; 227 (GUI_LINE); at its end the fine scroll 0 (sh_hb)
sh_bot: lda bank0
        sta sh_bk
        ldy #CTRL_TXT
        ldx #CTRL2_STD
        lda #GUI_LINE-1         ; 226
        jsr sh_spr
        lda #GUI_LINE-2
        jsr sh_fld
        lda #GUI_LINE-1
        jsr sh_hb
        jmp sh_frame            ; (here, not below the picture: there the
                                ;  KERNAL's IRQ after it went past NTSC's
                                ;  last line, and frames lost the split)

; sh_hb: at line A's start Y to $D011 and sh_bk to $DD00; at its end, in
; the horizontal blank, X to $D016 (the fine scroll, 40 columns always,
; 0.10: after the line's last pixel, before the next line's first; till
; 0.09 also 38 or 40 columns, the side borders 8 pixels wider for the
; picture: the user, "do not shring the border in the middle section
; while shaking"). 0.09: the bad line. The next line (75 at g 0, then;
; 76 at g 1, 227) is one, and the pointer's sprite DMA (lines 71-75,
; 226-227) took cycles: the store a few cycles later came in the bad
; line, the CPU stopped to its cycle 55, and that line started with the
; old scroll (then: the left border open). Now a tight
; wait (7 cycles), the sprite's 5 cycles taken off when it is on the line,
; the store at cycles 59-65 (PAL and NTSC): before the next line's DMA
sh_hb:  cmp VIC_RASTER
        bcc @go                 ; (past it: at once)
@w:     cmp VIC_RASTER
        bne @w                  ; 0-6 cycles into the line
@go:    sty VIC_CTRL1
        lda sh_bk
        sta CIA2_PRA
        bit sh_s                ; the sprite's DMA in this line: 5 less
        bmi :+
        nop
        nop
        nop
:       nop
        lda #SH_HB
        jsr sh_dly
        stx VIC_CTRL2
        rts
SH_HB = 2

; sh_spr: sh_s bit 7 set when the pointer's sprite has its DMA in line A
; (5 cycles; lines y + 1 to y + 21, as it shows); X, Y kept
sh_spr: clc                     ; (A - y - 1)
        sbc VIC_SPRY
        cmp #21
        lda #0
        bcs :+
        lda VIC_SPREN           ;  (bit 7: on)
:       sta sh_s
        rts
        .assert PTR_BIT = $80, error, "sh_spr: the pointer is sprite 7"

; sh_fld: to line A (below 256): each line YSCROLL (line - 1) & 7, never
; its own or the next's: no bad line
sh_fld: sta sh_t
@l:     lda VIC_RASTER
        cmp sh_t
        bcs @r
        adc #7                  ; (C clear)
        and #7
        ora sh_m
        sta VIC_CTRL1
        bcc @l                  ; (always: the line below 249)
@r:     rts

; sh_dly: 7 * A + 11 cycles, the JSR's too
sh_dly: sec
        sbc #1
        bne sh_dly
        rts

; arp: with 1 SID, from T_SNAP: a step after arp_iv's ticks (the
; rate rising from 3 steps a second to 12.5, held, falling back), then,
; at its 0, each voice on its tone again, held to the end (the fade: the
; plain chord). A step: each voice with an arpeggio (arp_x: its phase p)
; to arp_w's note s + p (s the steps so far); a jump (voice: on its tone
; from T_SNAP)
arp:    lda nuse
        cmp #ARP_SID
        bcs @r
        lda tick
        cmp #<T_SNAP
        lda tick+1
        sbc #>T_SNAP
        bcc @r
        lda #1                  ; (line: dots)
        sta arp_d
        dec arp_c
        bne @r
        ldy arp_s               ; the next step's wait; 0: the end
        lda arp_iv,y
        sta arp_c
        beq :+
        lda #$FF
:       sta sf_m                ; (0: the tones, held)
        bne :+
        inc arp_c               ;  (each tick again: harmless)
:       ldx nv
@l:     dex
        bmi @n
        lda arp_x,x
        bmi @l
        ldy sf_m
        beq @tone
        clc                     ; its phase p: arp_w at s + p
        adc arp_s
        and #15
        tay
        lda arp_w,y
        bne @st                 ; (never 0)
@tone:  ldy tone_of,x           ; the end: its tone
        lda tones,y
@st:    sta t_hi,x
        jmp @l
@n:     lda sf_m
        beq @r
        inc arp_s
@r:     rts

; the arpeggio's wave (semitones from C1): D3 up to D6 and down to D2,
; D's and A's only (16 steps); every voice on it, a phase apart
arp_w:  .byte 26, 33, 38, 45, 50, 57, 62, 57, 50, 45, 38, 33, 26, 21, 14, 21
; the waits (ticks) before each step: 3 steps a second rising to 12.5
; (17-19.7 s), held (to 20.6 s), falling (to 22.9 s); 0 the end
arp_iv: .byte 25, 21, 17, 14, 11, 9, 8, 7, 6, 5        ; (the rise; it and the fall start
                                ;  and end slower, the user: "arp initial and final speed can be
                                ;  somewhat lower")
        .byte 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4, 4
                                ; (the peak a little longer: "arps should go to the max speed
                                ;  and stay there only slightly longer")
        .byte 5, 6, 7, 8, 9, 11, 14, 17, 21, 25, 0  ; (the fall)
; each voice's arpeggio (1 or 2 SIDs): $FF none (D1: the root holds
; low), else its phase on arp_w, where it is its own tone (so step 0
; moves nothing): D3 0, D5 4, D2 14, D4 10 (spread over the wave); the
; last voice is the F# (do_play), static (the user: "d major, with
; static f# at the top"). Only D's and A's move (the user: "do not
; arpegiate f#, only d and a")
        .assert ARP_SID * 3 - 3 <= 6, error, "arp_v: D's only"
arp_v:  .byte $FF, 0, 4, 14, 10, $FF

; add_vel: A (signed) added to voice X's pitch, kept in 0-71.99
add_vel:
        ldy #0
        cmp #$80
        bcc :+
        dey
:       clc
        adc p_lo,x
        sta p_lo,x
        tya
        adc p_hi,x
        bmi @lo
        cmp #72
        bcc :+
        lda #71
:       sta p_hi,x
        rts
@lo:    lda #0
        sta p_hi,x
        sta p_lo,x
        rts

; freq: voice X's pitch to its SID's frequency (at vp): the top octave's
; value (FT: C6-B6 in 64ths of a semitone) shifted right an octave a time
freq:   ldy p_hi,x
        lda p_lo,x
        lsr a
        lsr a
        ora n_lo,y
        sta tp
        lda n_hi,y
        sta tp+1
        lda n_sh,y
        sta sf_t
        ldy #0
        lda (tp),y
        sta f_lo
        lda tp+1
        clc
        adc #3
        sta tp+1
        lda (tp),y
        ldy sf_t
        beq @w
:       lsr a
        ror f_lo
        dey
        bne :-
@w:     ldy #SID_FHI
        sta (vp),y
        dey
        lda f_lo
        sta (vp),y
        rts

; pitch_y: A = the line for voice X's pitch: 143 - pitch * 2 (in
; semitones), 0-143 (0.08: the picture SH_G0 lines lower: on the screen
; where it was)
pitch_y:
        lda p_lo,x
        asl a
        lda p_hi,x
        rol a
        eor #$FF
        sec
        adc #PF_H-1
        rts

; ---------------------------------------------------------------------------
; The picture

; plot_x: the column's place (x_off, x_mask) for xpos; a new cell column
; coloured by the time
plot_x: lda xpos
        and #$F8
        sta x_off
        lda xpos+1
        sta x_off+1
        lda xpos
        and #7
        tay
        lda bits,y
        sta x_mask
        lda xpos+1              ; the cell column
        lsr a
        lda xpos
        ror a
        lsr a
        lsr a
        cmp col
        bne :+
        rts
:       sta col
        lda tick+1              ; its colour: tick / 64
        sta sf_t
        lda tick
        asl a
        rol sf_t
        asl a
        rol sf_t
        ldy sf_t
        cpy #COLS_N
        bcc :+
        ldy #COLS_N-1
:       lda cols,y
        ldy col
        ; (on to col_paint)

; col_paint: column Y of the picture's cells in colour A (on black)
col_paint:
        asl a
        asl a
        asl a
        asl a
        sta colfg,y
        sta sf_m
        tya
        clc
        adc #<(BM_SCR+PF_TOP*40)
        sta bp
        lda #>(BM_SCR+PF_TOP*40)
        adc #0
        sta bp+1
        ldx #PF_ROWS
        ldy #0
:       lda sf_m
        sta (bp),y
        lda bp
        clc
        adc #40
        sta bp
        bcc :+
        inc bp+1
:       dex
        bne :--
@r:     rts

; the columns' colours by the time (64 ticks each)
cols:   .byte 6, 6, 6, 4, 4, 4, 2, 2, 10, 8, 8, 7, 7, 1, 1, 1, 1, 1
        .byte 7, 8, 9, 11, 11, 11
COLS_N = * - cols

; line: voice X's line at x: from its last height to its new one; an
; arpeggiating voice's only a dot (arp_d; the user: "don't bother with
; lines on the graphs, just do the dots")
line:   jsr pitch_y
        ldy arp_d
        beq :+
        ldy arp_x,x
        bmi :+
        sta yprev,x             ; (from here: a dot)
:       ldy yprev,x
        sta yprev,x
        sty sf_t                ; from the lower to the higher
        cmp sf_t
        bcc :+
        sta sf_t
        tya
:       tay                     ; Y the top, sf_t the bottom
@px:    lda row_lo,y            ; a pixel at line Y
        clc
        adc x_off
        sta bp
        lda row_hi,y
        adc x_off+1
        sta bp+1
        sty sf_m
        ldy #0
        lda (bp),y
        ora x_mask
        sta (bp),y
        ldy sf_m
        cpy sf_t
        iny
        bcc @px
        rts

; shimmer: the chord's columns, a row a tick, in a glowing colour
shimmer:
        ldy shim_r
        lda mul40_lo,y
        clc
        adc #<(BM_SCR+PF_TOP*40)
        sta bp
        lda mul40_hi,y
        adc #>(BM_SCR+PF_TOP*40)
        sta bp+1
        tya
        clc
        adc shim_p
        and #7
        tax
        lda glow,x
        asl a
        asl a
        asl a
        asl a
        ldy col
:       sta (bp),y
        dey
        cpy shim_c
        bcs :-
        inc shim_r
        lda shim_r
        cmp #PF_ROWS
        bcc :+
        lda #0
        sta shim_r
        inc shim_p
:       rts
SHIM_COL = 760 * X_STEP / 256 / 8   ; from the glide's last stage on
SHIM_COL2 = 760 * X_STEP2 / 256 / 8 ;  (without the arpeggio)
glow:   .byte 1, 1, 7, 1, 15, 1, 7, 7

; shim_end: the chord's columns yellow (the fade)
shim_end:
        ldy col
:       lda #7
        sty shim_r
        jsr col_paint
        ldy shim_r
        dey
        cpy shim_c
        bcs :-
        lda #0
        sta shim_r
        rts

; bm_clear: the picture black, empty; its colours blue
bm_clear:
        lda #<(BITMAP+PF_TOP*320)
        sta bp
        lda #>(BITMAP+PF_TOP*320)
        sta bp+1
        ldx #>(PF_ROWS*320+255)
        lda #0
        tay
:       sta (bp),y
        iny
        bne :-
        inc bp+1
        dex
        bne :-
        ldy #39
:       lda #6
        sty sf_i
        jsr col_paint
        ldy sf_i
        dey
        bpl :-
        rts
        .assert (BITMAP+PF_TOP*320) + ((PF_ROWS*320+255)/256)*256 <= BITMAP+23*320, error, "bm_clear: rows 3-22"

; bm_init: the bitmap empty; CH_PLAIN in bank 1's font place solid (the
; split's first columns, before both stores)
bm_init:
        lda #<BITMAP
        sta bp
        lda #>BITMAP
        sta bp+1
        ldx #32
        lda #0
        tay
:       sta (bp),y
        iny
        bne :-
        inc bp+1
        dex
        bne :-
        ldx #7
        lda #$FF
:       sta BITMAP+$1800+CH_PLAIN*8,x
        dex
        bpl :-
        ldx #0                  ; bank 1's colours: plain
        lda #CH_PLAIN
:       sta BM_SCR,x
        sta BM_SCR+$100,x
        sta BM_SCR+$200,x
        sta BM_SCR+$2E8,x
        inx
        bne :-
        rts

; title_init: "DEEP NOTE" in sprites 0-2 (bank 1): chars14_mac's letters
; (a clear bit the ink: inverted), 3 a sprite, its rows 0-7; expanded
title_init:
        ldx #0
:       lda #0
        sta TSPR,x
        sta TSPR+$40,x
        sta TSPR+$80,x
        inx
        cpx #$40
        bne :-
        ldx #0                  ; X the letter (0-8)
@l:     lda title_txt,x
        sta sf_t                ; FONT + code * 8
        lda #0
        sta sf_m
        asl sf_t
        rol sf_m
        asl sf_t
        rol sf_m
        asl sf_t
        rol sf_m
        lda sf_t
        sta cp
        lda sf_m
        clc
        adc #>FONT
        sta cp+1
        lda t_spr,x             ; its first byte in the sprites
        sta sp
        lda #>TSPR
        sta sp+1
        ldy #0
@r:     lda (cp),y
        eor #$FF
        sty sf_i
        pha
        tya                     ; row Y: 3 bytes on
        asl a
        adc sf_i
        tay
        pla
        sta (sp),y
        ldy sf_i
        iny
        cpy #8
        bcc @r
        inx
        cpx #9
        bcc @l
        ldx #2
:       txa
        sta SPR_PTRS1,x
        dex
        bpl :-
        ldx #4
        ldy #2
:       lda #TITLE_Y
        sta VIC_SP0Y,x
        lda t_x,y
        sta VIC_SP0X,x
        dex
        dex
        dey
        bpl :-
        lda VIC_SPXHI
        and #$F8
        sta VIC_SPXHI
        lda VIC_SPYEXP
        ora #7
        sta VIC_SPYEXP
        lda VIC_SPXEXP
        ora #7
        sta VIC_SPXEXP
        lda VIC_SPMC
        and #$F8
        sta VIC_SPMC
        lda VIC_SPPRI
        and #$F8
        sta VIC_SPPRI
        lda #0
        sta t_on
        ; (on to title_show)

; title_show: sprites 0-2 on or off (t_on: 0 or 7)
title_show:
        lda VIC_SPREN
        and #$F8
        ora t_on
        sta VIC_SPREN
        rts

; title_col: A = the phase: the title on and glowing in the chord, fading
; with it
title_col:
        cmp #PH_CHORD
        bcc @r
        beq @glow
        cmp #PH_FADE
        bne @r
        lda tick                ; (tick - T_FADE) / 32
        sec
        sbc #<T_FADE
        sta sf_t
        lda tick+1
        sbc #>T_FADE
        lsr a
        ror sf_t
        lsr a
        ror sf_t
        lsr a
        ror sf_t
        lsr a
        ror sf_t
        lsr a
        ror sf_t
        ldy sf_t
        cpy #FADE_N
        bcc :+
        ldy #FADE_N-1
:       lda fade,y
        jmp @set
@glow:  lda tick
        lsr a
        lsr a
        and #7
        tay
        lda glow,y
@set:   sta VIC_SP0COL
        sta VIC_SP0COL+1
        sta VIC_SP0COL+2
        lda t_on
        bne @r
        lda #7
        sta t_on
        jmp title_show
@r:     rts
fade:   .byte 1, 7, 7, 15, 8, 8, 10, 9, 9, 11, 11, 11
FADE_N = * - fade

title_txt: fcode "DEEP NOTE"
t_spr:  .byte 0, 1, 2, $40, $41, $42, $80, $81, $82
t_x:    .byte TITLE_X, TITLE_X + 48, TITLE_X + 96

; ---------------------------------------------------------------------------
; Keys and the mouse

; poll: once a frame: RUN/STOP, a click, a key; carry set: quit
poll:   lda STKEY               ; RUN/STOP: quit
        cmp #$7F
        bne @in
:       lda STKEY               ; (let go first)
        cmp #$7F
        beq :-
@quit:  sec
        rts
@in:    jsr mouse
        bcs @key
        jsr GETIN
        bne @key
        clc
        rts
@key:   cmp #'Q'
        beq @quit
        cmp #KEY_CBM_Q
        beq @quit
        cmp #KEY_CLOSE
        beq @quit
        cmp #'1'                ; 1-8: that SID on or off (0.11)
        bcc :+
        cmp #'9'
        bcs :+
        sbc #'1'-1              ; (carry clear)
        sta sid_click
        lda #KEY_SID
:       ldx #KEYS_N-1
:       cmp key_tab,x
        beq @do
        dex
        bpl :-
        clc
        rts
@do:    jsr @call               ; the key's routine; then carry clear
        clc
        rts
@call:  lda key_hi,x            ; (RTS: there)
        pha
        lda key_lo,x
        pha
        rts

; the keys and their routines
key_tab: .byte 'P', 'S', ' ', 'A', 'L', KEY_SID, 'R', 'P'|$80
.ifdef FEEDBACK
        .byte FB_KEY, FB_KEY2   ; C= + B, C= + @ (and the @ clicked)
.endif
KEYS_N = * - key_tab
key_lo: .lobytes do_space-1, do_stop-1, do_space-1, do_again-1, do_slow-1
        .lobytes do_sidat-1, do_play-1, do_play-1
.ifdef FEEDBACK
        .lobytes do_fb-1, do_fb-1
.endif
key_hi: .hibytes do_space-1, do_stop-1, do_space-1, do_again-1, do_slow-1
        .hibytes do_sidat-1, do_play-1, do_play-1
.ifdef FEEDBACK
        .hibytes do_fb-1, do_fb-1
.endif

.ifdef FEEDBACK
; do_fb: the feedback line (common/feedback.inc, FBLINE on rows 20-24):
; stopped, the title off; meanwhile fb_list, text throughout: dn_list's
; stores to $DD00 (the bank) would also set the serial bus's lines and
; break FBLINE's LOAD and the drive's save
do_fb:  jsr do_stop
        lda #0
        sta t_on
        jsr title_show
        ldx #<fb_list
        ldy #>fb_list
        jsr rs_set
        lda rs_frame            ; (from the next frame)
:       cmp rs_frame
        beq :-
        lda CIA2_PRA            ; bank 0 (the serial lines kept), text
        ora #3
        sta CIA2_PRA
        lda #CTRL_TXT
        sta VIC_CTRL1
        jsr fb_open             ; (the screen as it was, in the record)
        ldx #<dn_list
        ldy #>dn_list
        jmp rs_set
.endif

; do_space: PLAY, P, SPACE: a new start played, or stop
do_space:
        lda state
        bne :+
        jmp do_again
:       jmp do_stop

; do_slow: L: one and a half times as long, or not
do_slow:
        lda slow
        eor #1
        sta slow
        jsr set_rate
        jmp draw_bar

; do_sidat: SID sid_click (clicked, or keys 1-8) on or off (0.11); the
; last one lit stays (said in the status line); playing: played again
; at once (the same start) with the new set, else from the next PLAY
do_sidat:
        ldx sid_click
        cpx nsid
        bcs sids_r
        jsr @flip
        bne @ok                 ; (nv: 0 when none lit)
        jsr @flip               ; none: as it was
        jsr draw_status
        lda #<txt_one
        ldy #>txt_one
        ldx #21
        jmp puts_x
@ok:    jsr draw_sids
        lda state
        beq :+
        jmp do_play
:       jmp draw_status
@flip:  ldx sid_click
        lda bits,x
        eor smask
        sta smask
        ; (on to sids_use)

; sids_use: u_lo/u_hi the SIDs lit (smask), nuse so many, nv 3 a SID
; (Z: nv 0)
sids_use:
        ldx #0                  ; X the SID found, Y the ones lit
        ldy #0
@l:     lda smask
        and bits,x
        beq :+
        lda sid_lo,x
        sta u_lo,y
        lda sid_hi,x
        sta u_hi,y
        iny
:       inx
        cpx nsid
        bcc @l
        sty nuse
        tya
        asl a
        adc nuse
        sta nv
sids_r: rts

; mouse: the pointer follows the mouse; a click: carry set, A its key
; (shifted: the right button): a button's, the close box KEY_CLOSE, an
; address in the SIDs' row KEY_SID (sid_click: which)
mouse:  jsr mouse_get
        lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
        ldx #63                 ; the same in bank 1 (the bitmap's)
:       lda SPR_DATA,x
        sta SPR_DATA1,x
        dex
        bpl :-
        lda #SPR_DATA/64 & $FF
        sta SPR_PTRS1+PTR_SPR
@move:
@still: lda in_p1               ; the buttons pressed now (not before)
        and #MB_LEFT|MB_RIGHT
        tax
        eor mb_prev
        stx mb_prev
        sta sf_t
        txa
        and sf_t
        beq @no
        sta sf_t                ; (the button)
        lda mouse_on
        beq @no
        jsr mouse_cell          ; (0.08: named labels; 0.07's ":" for the
        lda mc_row              ;  close box sent every click below the
        bne @rows               ;  title bar to the @'s, the user: "buttons
        lda mc_col              ;  are not clickable"); the close box
.ifdef FEEDBACK
        cmp #FB_COL             ;  (the @: feedback)
        beq @fb
        tax                     ;  (Z: column 0)
.endif
        bne @no
        lda #KEY_CLOSE
        sec
        rts
.ifdef FEEDBACK
@fb:    lda #FB_KEY
        sec
        rts
.endif
@rows:  cmp #BAR_ROW
        bne @sids
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        bne @shift
@no:    clc
        rts
@sids:  cmp #SID_Y
        bne @no
        lda mc_col              ; (column - 1) / 5: which address
        sec
        sbc #1
        bcc @no
        ldx #$FF
:       inx
        sbc #5
        bcs :-
        cpx nsid
        bcs @no
        stx sid_click
        lda #KEY_SID
        sec
        rts
@shift: ldx sf_t
        cpx #MB_RIGHT
        bne :+
        ora #$80                ; the right button: as shifted
:       sec
        rts

; set_list: the list's bytes: the bitmap in bank 1 between the plain rows
set_list:
        lda bank1
        sta l_pfb
        lda #CTRL_BM
        sta l_pfc
        lda bank0
        sta l_topb
        rts

; ---------------------------------------------------------------------------
; Drawing

; draw_screen: the window: the title bar, the button bar, the plain rows,
; the picture's place (black as text too), the SIDs, the status line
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
        ldx #0                  ; rows 3-20: plain, black (the TV's)
:       lda #CH_PLAIN
        sta SCREEN+PF_TOP*40,x
        sta SCREEN+PF_TOP*40+PF_ROWS*40-256,x
        lda #0
        sta COLRAM+PF_TOP*40,x
        sta COLRAM+PF_TOP*40+PF_ROWS*40-256,x
        inx
        bne :-
        ldx #(PF_ROWS*40-512)
:       lda #CH_PLAIN
        sta SCREEN+PF_TOP*40+255,x
        lda #0
        sta COLRAM+PF_TOP*40+255,x
        dex
        bne :-
        lda #COL_FRAME
        sta VIC_BORDER
        ldx #39
:       lda #CH_STRIPES
        sta SCREEN,x
        lda #CH_PLAIN           ; the plain rows (row 2 in both banks)
        sta SCREEN+2*40,x
        sta SCREEN+PLAIN_ROW*40,x
        sta BM_SCR+2*40,x
        lda #COL_PAPER
        sta COLRAM+2*40,x
        sta COLRAM+PLAIN_ROW*40,x
        dex
        bpl :-
        lda #CH_CLOSE
        sta SCREEN
        lda #CH_BLOCK
        sta SCREEN+1
        lda #<(SCREEN+2)
        sta sp
        lda #>(SCREEN+2)
        sta sp+1
        lda #<txt_title
        ldy #>txt_title
        jsr puts
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        jsr draw_sids
        jsr draw_bar
        ; (on to draw_status)

; draw_status: the status line: N SIDS, M VOICES; what is playing; PAL
; or NTSC at the right
draw_status:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+STA_ROW*40,x
        lda #COL_BTN
        sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        lda nuse
        ldx #1
        jsr put_num
        lda #<txt_sid
        ldy #>txt_sid
        jsr puts_x
        lda nuse
        cmp #2
        bcc :+
        lda #fbyte 'S'
        sta SCREEN+STA_ROW*40,x
        inx
:       lda #fbyte ','
        sta SCREEN+STA_ROW*40,x
        inx
        inx
        lda nv
        jsr put_num
        lda #<txt_voices
        ldy #>txt_voices
        jsr puts_x
        ldy st_ph
        lda ph_lo,y
        pha
        lda ph_hi,y
        tay
        pla
        ldx #21
        jsr puts_x
        lda pal
        bne :+
        ldx #35
        lda #<txt_ntsc
        ldy #>txt_ntsc
        jmp puts_x
:       ldx #36
        lda #<txt_pal
        ldy #>txt_pal
        ; (on to puts_x)

; puts_x: the text at A/Y in the status line from column X; X after it
puts_x: sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta SCREEN+STA_ROW*40,x
        inx
        iny
        bne :-
:       rts

; put_num: A (0-99) in the status line at column X; X after it
put_num:
        ldy #0
:       cmp #10
        bcc :+
        sbc #10
        iny
        bne :-
:       pha
        tya
        beq :+
        ora #CH_0
        sta SCREEN+STA_ROW*40,x
        inx
:       pla
        ora #CH_0
        sta SCREEN+STA_ROW*40,x
        inx
        rts

; draw_sids: the SIDs' row: each address, lit when used
draw_sids:
        ldx #39
:       lda #CH_BLOCK
        sta SCREEN+SID_ROW*40,x
        lda #COL_PAPER
        sta COLRAM+SID_ROW*40,x
        dex
        bpl :-
        ldx #1                  ; X the column, Y the SID
        ldy #0
@s:     sty sf_i
        lda #COL_ON             ; lit: it plays (smask)
        sta sf_m
        lda bits,y
        and smask
        bne :+
        lda #COL_BTN
        sta sf_m
:
        lda sid_hi,y
        jsr @hex
        ldy sf_i
        lda sid_lo,y
        jsr @hex
        inx
        ldy sf_i
        iny
        cpy nsid
        bcc @s
        rts
@hex:   pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @dig
        pla
        and #$0F
@dig:   cmp #10
        bcc :+
        adc #CH_A-10-1          ; (carry set) A-F
        bne :++
:       ora #CH_0
:       sta SCREEN+SID_ROW*40,x
        lda sf_m
        sta COLRAM+SID_ROW*40,x
        inx
        rts

; draw_bar: the button bar: ^ the next letter a key's (lit when on), a
; space the paper, _ a space in the button; { PLAY's start (its key P, no
; letter coloured), ~ the next letter the key's colour; SIDS' number and
; PLAY's glyph and word (STOP while playing) set first
draw_bar:
        ldx #6                  ; PLAY's glyph and word, or STOP's
        ldy state
        beq :+
        ldx #13
:       ldy #6
:       lda pl_txt,x
        sta bar_pl,y
        dex
        dey
        bpl :-
        ldx #0                  ; X: the text, Y: the column
        ldy #0
        stx key
@n:     lda bar,x
        beq @rest
        inx
        cmp #'^'
        bne :+
        lda bar,x               ; ^X: the button's key is X
        jsr bar_key1
@kc:    lda #COL_KEY
        sta kcol
        bne @n
:       cmp #'{'                ; PLAY's start: its key P
        bne :+
        lda #'P'
        jsr bar_key1
        jmp @n
:       cmp #'~'                ; the next letter: the key's colour
        beq @kc
        cmp #' '
        bne :+
        lda #CH_BLOCK           ; between buttons: the paper, no key
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta key
        sta bar_key,y
        lda #COL_BTN            ; (the next button's letters before its ^)
        sta bcol
        iny
        bne @n
:       cmp #'_'
        bne :+
        lda #' '
:       jsr scr_rev
        sta SCREEN+BAR_ROW*40,y
        lda bcol                ; lit: all of it; else the key's letter
        cmp #COL_BTN
        bne :+
        lda kcol
        bne :+
        lda bcol
:       sta COLRAM+BAR_ROW*40,y
        lda #0
        sta kcol
        lda key
        sta bar_key,y
        iny
        jmp @n
@rest:  lda #CH_BLOCK           ; the rest of the row: paper
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta bar_key,y
        iny
        cpy #40
        bcc @rest
        rts

; bar_key1: A = the button's key (draw_bar's ^, X after it): key, bcol
; (lit or not); a letter before the ^ (S^LOW) its key and colour too
; (0.11: clickable, lit)
bar_key1:
        sta key
        jsr is_lit
        sta bcol
        lda bar-2,x
        cmp #' '
        beq :+
        lda key
        sta bar_key-1,y
        lda bcol
        sta COLRAM+BAR_ROW*40-1,y
:       rts

; is_lit: A = a button's key: COL_ON when it is on, else COL_BTN (X, Y
; kept)
is_lit: cmp #'P'
        bne :+
        lda state
        jmp @c
:       cmp #'L'
        bne @off
        lda slow
@c:     beq @off
        lda #COL_ON
        rts
@off:   lda #COL_BTN
        rts

; puts: the text at A/Y (font codes, fcode; $00 at its end) at sp
puts:   sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        beq :+
        sta (sp),y
        iny
        bne :-
:       rts

; scr_rev: ASCII to a font code (the button bar's text)
scr_rev:
        cmp #CH_PLAY            ; (our glyphs: as they are)
        bcs :++
        cmp #$40
        bcc :+
        and #$3F
:       ora #$80
:       rts

; rnd: A = the next of a 16-bit xorshift (7, 9, 8) (BOXES')
rnd:    lda seed+1
        lsr a
        lda seed
        ror a
        eor seed+1
        sta seed+1
        ror a
        eor seed
        sta seed
        eor seed+1
        sta seed+1
        rts

txt_title: fcode "DEEPNOTE  V", DEEPNOTE_VERSION, " "
        .byte 0
txt_sid: fcode " SID"
        .byte 0
txt_voices: fcode " VOICES"
        .byte 0
txt_one: fcode "KEEP ONE SID"
        .byte 0
txt_pal: fcode "PAL"
        .byte 0
txt_ntsc: fcode "NTSC"
        .byte 0
ph_0:   fcode "STOPPED"
        .byte 0
ph_1:   fcode "WANDERING"
        .byte 0
ph_2:   fcode "GLIDING"
        .byte 0
ph_3:   fcode "THE CHORD: D"
        .byte 0
ph_4:   fcode "FADING"
        .byte 0
ph_5:   fcode "DONE: P OR R"
        .byte 0
ph_lo:  .lobytes ph_0, ph_1, ph_2, ph_3, ph_4, ph_5
ph_hi:  .hibytes ph_0, ph_1, ph_2, ph_3, ph_4, ph_5

; ---------------------------------------------------------------------------
; Tables

; the chord's tones (semitones from C1), in the order the voices take
; them: D1 D3 D5 D2 D4 D6 A2 A3 A4 A5, then the one F# (F#6, the highest,
; above the top D: the user's "only one f sharp"; with 11 voices or
; fewer the last voice takes it, do_play); tone_dt the top D a little
; sharp
tones:  .byte 2, 26, 50, 14, 38, 62, 21, 33, 45, 57, 66
TONE_FS = 10                    ; (tones: the F#)
tone_dt: .byte 0, 0, 0, 0, 0, 10, 0, 0, 0, 0, 0
; 6 voices (2 SIDs, no arpeggio): D1 D3 D5 A2 A4, the last the F#6 (the
; user: "voices: f#, a, a, d, d, d"); D the lowest, the D's and A's
; alternating up
tone6:  .byte 0, 1, 2, 6, 8, TONE_FS
; voice v: its tone and detune (in 256ths of a semitone): voices 0-9
; the D's and A's, voice 10 the F#, voices 11 on the D's and A's again,
; detuned up (11-20), then down (21-23); never another F#
tone_of: .repeat NV_MAX, i
        .byte (i < 11) * i + (i >= 11) * ((i - 11) .mod 10)
        .endrep
detune: .repeat NV_MAX, i
        .byte <((i >= 11) * (i < 21) * 7 - (i >= 21) * 7)
        .endrep
; a semitone s (0-71): its place in FT's top octave (n_lo the low byte
; but for the 64ths, n_hi the page), the octaves to shift down
n_lo:   .repeat 72, s
        .byte <(((s .mod 12) * 64) & $C0)
        .endrep
n_hi:   .repeat 72, s
        .byte >(FT + (s .mod 12) * 64)
        .endrep
n_sh:   .repeat 72, s
        .byte 5 - s / 12
        .endrep
; line y (0-151) of the picture: its byte in column 0 of the bitmap
row_lo: .repeat PF_H, yy
        .byte <(BITMAP + (PF_TOP + yy / 8) * 320 + (yy .mod 8))
        .endrep
row_hi: .repeat PF_H, yy
        .byte >(BITMAP + (PF_TOP + yy / 8) * 320 + (yy .mod 8))
        .endrep
mul40_lo: .repeat PF_ROWS, rr
        .byte <(rr * 40)
        .endrep
mul40_hi: .repeat PF_ROWS, rr
        .byte >(rr * 40)
        .endrep
bits:   .byte $80, $40, $20, $10, $08, $04, $02, $01

; the button bar (in RAM: the number of SIDs written in)
bar:    .byte "  {"
bar_pl: .byte CH_PLAY, "_~PLAY   S^LOW", 0
pl_txt: .byte CH_PLAY, "_~PLAY", CH_STOP, "_~STOP" ; (bar_pl's first 7)

; ---------------------------------------------------------------------------
; Quitting: the machine as it was (common/app.inc)

APP_QUITFX = $4800              ; the TV off on quitting: 6 pages lent (bank 1)
QUIT_HOOK = 1
quit_hook:
        jsr rs_stop             ; the IRQ (sys_back the VIC's registers)
        lda bank0               ; bank 0 (the list may have left bank 1)
        sta CIA2_PRA
        lda #0
        sta VIC_SPXHI
        lda VIC_SPYEXP
        and #$F8
        sta VIC_SPYEXP
        lda VIC_SPXEXP
        and #$F8
        sta VIC_SPXEXP
        jmp silence
        .include "app.inc"

PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
        .include "ports.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "DEEPNOTE V", DEEPNOTE_VERSION
        .include "feedback.inc"
.endif
        .include "raster.inc"    ; the split (docs/RASTER.md)

; dn_list: the frame: at TOP_LINE text in bank 0, at PF_LINE the bitmap
; in bank 1 (sh_top: g lines lower), below it text in bank 0 again
; (sh_bot, and the next frame's shake); at LOW_LINE the KERNAL. The bytes set
; by set_list and sh_frame (quit: text throughout)
dn_list:
        RS_WAIT TOP_LINE
        RS_POKE VIC_CTRL1, CTRL_TXT
l_topb = * + 2
        RS_POKE CIA2_PRA, 0
        RS_WAIT PF_LINE         ; (the bank first: CH_PLAIN in bank 1 too)
l_pfb = * + 2
        RS_POKE CIA2_PRA, 0
l_pfc = * + 2
        RS_POKE VIC_CTRL1, CTRL_TXT
        RS_CALL sh_top          ; (row 3 at 75 + g; x from line 76)
l_botw = *                      ; (sh_frame: BOT_LINE + g)
        RS_WAIT BOT_LINE+SH_G0
        RS_CALL sh_bot          ; (text again, row 21 at 227)
        RS_WAIT LOW_LINE
        RS_CALL mouse_frame     ; the mouse, the pointer (ports.inc)
        RS_KERNAL
        RS_END
.ifdef FEEDBACK
fb_list:                        ; (do_fb: text, $DD00 left alone)
        RS_WAIT LOW_LINE
        RS_CALL mouse_frame
        RS_KERNAL
        RS_END
.endif

; the frequency tables (copied to FT: the machine's)
        .include "deepnote_tab.inc"

; the font (chars14_mac's codes $00-$DF), loaded at FONT (0.07: was
; copied there at the start)
        .segment "FONT"
font_src: .incbin "chars14_mac.bin", 0, $E0*8
; 0.11: two glyphs of our own at its spare $E0-$E1 (a clear bit the ink),
; PLAY's: a play triangle and a stop square, the letters' height (rows 1-6)
        .assert * = FONT + CH_PLAY*8, lderror, "the glyphs at CH_PLAY"
        .byte $FF, $9F, $87, $81, $81, $87, $9F, $FF   ; CH_PLAY
        .byte $FF, $81, $81, $81, $81, $81, $81, $FF   ; CH_STOP

; the variables: in bank 1 after VARS (0.07; deepnote.cfg's BSSMEM)
        .segment "BSS"
pal:     .res 1                 ; not 0: PAL
bank0:   .res 1                 ; $DD00: bank 0
bank1:   .res 1                 ;  bank 1
nsid:    .res 1                 ; the SIDs found
nuse:    .res 1                 ;  used (lit; 0.11: any of them)
smask:   .res 1                 ;  lit: bit 7 SID 0 ... (bits)
u_lo:    .res NSID_MAX          ;  the lit ones' addresses (sids_use)
u_hi:    .res NSID_MAX
sid_lo:  .res NSID_MAX          ; their addresses
sid_hi:  .res NSID_MAX
sid_click: .res 1               ; (an address clicked)
sf_i:    .res 1                 ; (sid_find; and as a temporary)
sf_t:    .res 1
sf_m:    .res 1
sid_at:  .res 2                 ; (sidfind.inc)
sm_v:    .res 1
sf_spd:  .res 1                 ; (sid_find: the turbo as found)
state:   .res 1                 ; 1: playing
slow:    .res 1                 ; SLOW on
rate:    .res 1                 ; ticks a frame * 256 (0: every frame)
acc:     .res 1
seed:    .res 2                 ; the random numbers
seed0:   .res 2                 ;  at the start (PLAY again)
nv:      .res 1                 ; the voices used
tick:    .res 2                 ; the time, in ticks
x_step:  .res 1                 ; the picture's step (X_STEP, X_STEP2)
shim_c:  .res 1                 ; the shimmer's first column
st_ph:   .res 1                 ; the phase (PH_...)
kshift:  .res 1                 ; the glide's k (0: wandering)
vol:     .res 1                 ; the SIDs' volume
vcnt:    .res 1                 ;  ticks to its next step
fc:      .res 2                 ; the cutoff (high byte: the register)
f_lo:    .res 1                 ; (freq)
d_lo:    .res 1                 ; (voice: the distance)
d_hi:    .res 1
d_x:     .res 1                 ;  its sign, and the third byte
seen:    .res 1                 ; rs_frame, as last seen
frames:  .res 1                 ;  frames gone since
xpos:    .res 2                 ; the picture's column now (0-319)
xacc:    .res 1
x_off:   .res 2                 ;  its byte's offset in a bitmap row
x_mask:  .res 1                 ;  its bit
col:     .res 1                 ;  its cell column
shim_r:  .res 1                 ; the shimmer: the row next
shim_p:  .res 1                 ;  its phase
t_on: .res 1             ; the title's sprites: 0 off, 7 on
arp_c:   .res 1                 ; the arpeggio: ticks to its next step
arp_s:   .res 1                 ;  its steps
sh_lvl:  .res 1                 ; the shake: 0 still, 1-4 (shake)
sh_r:    .res 2                 ;  its random (sh_rnd)
sh_g:    .res 1                 ;  the picture's lines down (1-7)
sh_dir:  .res 1                 ;  bit 0 y down, bit 1 x right
sh_my:   .res 1                 ;  (sh_frame: the amounts)
sh_mx:   .res 1
sh_t:    .res 1                 ;  (the IRQ's: a line, an x)
sh_m:    .res 1                 ;  $D011's mode bits (sh_top)
sh_x16:  .res 1                 ;  $D016: x (40 columns)
sh_s:    .res 1                 ;  (sh_hb: bit 7, the pointer on the line)
sh_bk:   .res 1                 ;  (sh_hb: $DD00)
arp_d:   .res 1                 ;  not 0: the arpeggio's voices as dots
arp_x:   .res NV_MAX            ;  each voice's (arp_v; $FF none; 0.11: all
                                ;   NV_MAX, 6 overran into key ... bar_key)
key:     .res 1                 ; (draw_bar)
kcol:    .res 1
bcol:    .res 1
mb_prev: .res 1                 ; the buttons, as last seen
pc_t:    .res 1                 ; (ports.inc)
pc_w:    .res 1
bar_key: .res 40                ; the key of the button in each column
