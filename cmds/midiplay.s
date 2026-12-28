; ===========================================================================
; midiplay - a MIDI file player on one SID to eight (docs/MIDI.md)
;
;   MIDIPLAY ["]NAME["]   play the file NAME (a standard MIDI file)
;   MIDIPLAY              the window; O opens a file
;
; Plays standard MIDI files of type 0 and type 1 (up to 16 tracks) on the
; SID's three voices, and three more on each SID found at the start
; (sidfind.inc: 8 at most, 24 voices; shown as SIDS); type 2 and SMPTE time are
; refused with a message.
; The file is read from the drive byte by byte and each track converted as
; it comes into a compact form (MBUF, below), keeping only what is played;
; then played from a raster IRQ once a frame. With xdos64 and a REU the
; events are kept there too (0.10: the cache, below), and the same file
; comes back from it the next time. BASIC's ROM is switched out
; for the whole run (R6510's LORAM bit: BASIC is never called, the KERNAL
; and I/O stay in): MBUF and the library run on into $A000-$BFFF, and QUIT
; switches it back. (RUN/STOP + RESTORE: the KERNAL's IOINIT puts $01 back
; before it goes to BASIC.) The sounds come from an instrument library (docs/SOUND.md,
; Instrument libraries): GM.IN64 from the drive at the start, another with
; LIB; without one, a small set built in (a sound for each General MIDI
; family, and the drums).
;
; In the button bar: OPEN (O, C= + O: the file chooser), PLAY (P; from
; where it stopped, from the start after the end; a lit STOP while it plays,
; 0.35), REWIND (W, HOME), LIB (L: an instrument library chosen), QUIT (Q,
; C= + Q, the close box). SPACE and RETURN (fire in port 2) play and stop,
; S and RUN/STOP stop, twice: to the start. The mouse (1351, port 1) clicks the buttons.
;
; Timing, exact: the IRQ adds FRAME_US x TPQ (the frame in microseconds:
; 19950 PAL, 16716 NTSC, times the file's ticks a quarter note) to a 32-bit
; sum each frame; while the sum is at least the tempo (microseconds a
; quarter note) it takes the tempo off and counts a tick (now). Then each
; track plays its events whose tick has come (t_next <= now). A tick is
; tempo / TPQ microseconds, nothing lost; a tempo change counts from the
; next frame.
;
; Voices (docs/SOUND.md): a note on takes the voice already playing its
; channel and key, else the free voice let go longest ago, else the
; oldest held note's. A note off only clears the gate (the release
; sounds). Hard restart, one frame: a note on writes the pitch, the pulse
; width, AD $0F and SR $00 (the release fastest) and the test bit with the
; gate off ($08); at the next frame the instrument's AD, SR and its
; waveform with the gate. Of an instrument 0.01 uses the waveform, AD, SR,
; the pulse width, transpose and detune; channel 10 the drum map (an
; instrument and the note it sounds at).
;
; The screen (docs/GUI.md): the title bar, the buttons on row 1, the file,
; its format, the tempo, the time, the library, a bar of how far, the
; voices, a piano keyboard lit by the held notes (a colour a voice),
; the tab bar (VOICES, TRACKS: the track list, below), the status line.
; Drawn by the main loop once a frame; the IRQ only plays.
;
; The compact events (docs/MIDI.md), a stream a track: items, each a wait
; and an event, on the track's channel (set by an escape):
;   D $00-$E3         wait D ticks, then a note byte
;   $E4-$E8           (0.36) the last wait again, then 1-5 note bytes
;   $E9, $EA          (0.36) no wait, 2 or 3 note bytes
;   D $F0-$FD, L      wait (D-$F0) x 256 + L ticks, then a note byte
;   $FE, L, H         wait H x 256 + L ticks, no event
;   $FF, K, ...       an escape, no wait: K $00-$0F the channel; $10 P a
;                     program; $11 V, $12 V bank select (CC 0, CC 32); $13
;                     all notes off (CC 120, 123); $14 L M H the tempo; $15
;                     the track's end
;   the note byte     $00-$7F a note on of that key, $80-$FF a note off
; The rest of a file (velocities, other controllers, pitch bend, sysex, the
; other meta events) is left out as it is read; the waits of what is left
; out added to the next item's.
; ===========================================================================

        .include "sys.inc"
ULT_XDOS = 1                    ; (0.33: XSIG, XSTUB for the file API)
        .include "ultapi.inc"
        .import __BSS_RUN__, __BSS_SIZE__, __BSS2_RUN__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define MIDIPLAY_VERSION "0.37"
.macro ov_init_seg              ; (0.33) code run once at the start: with
.if MP_VIS                      ;  MP_VIS in OVINIT (st_init), else where
        .pushseg                ;  it is
        .segment "OVINIT"
.endif
.endmacro
.macro ov_init_end
.if MP_VIS
        .popseg
.endif
.endmacro
.ifndef MP_VIS                  ; (0.30) the visualizers (G, GFX: BARS,
MP_VIS = 1                      ;  ROLL, SPARKS) and the staff: 1; 0 none
.endif                         ;  (the Makefile's MP_VIS: the plain disk's)
MP_HOME = MP_VIS                ; GM.IN64 from run64's folder too (home.inc): the
                                ;  plain disk is never installed in one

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
CIA1_PRA   = $DC00              ; (ports.inc)
CIA1_ICR   = $DC0D
CIA1_TALO  = $DC04              ; timer A: the slots (0.27), the KERNAL's
CIA1_TAHI  = $DC05              ;  jiffy IRQ outside MIDIPLAY's own
CIA1_CRA   = $DC0E
INSTR_CHIPS = 8                 ; (instr.inc: every SID found, 24 voices; 0.36)
INSTR_SLOTS = 1                 ; (instr.inc: the gates at their slots)
INSTR_PCUT  = 1                 ; (instr.inc: a cut counted at the frame's end, cut_add)
NCUTP       = 6                 ; the cuts waiting for their note off (cut_add)
NT_PAL_ONLY = 1                 ; (notes_tab.inc: PAL's table, made NTSC's
                                ;  at the start: nt_conv; 256 bytes less)
NSLOT_SH   = 2                  ; slots a frame: 1 << NSLOT_SH (1-3: 2, 4, 8;
NSLOTS     = 1 << NSLOT_SH      ;  0.29: 4, was 8: docs/MIDI.md, Timing)
        .assert NSLOT_SH >= 1 .and NSLOT_SH <= 3, error, "NSLOT_SH: 1-3"
SLOT_PAL   = (19656-320)/NSLOTS ; a slot in cycles: the last underflow
SLOT_NTSC  = (17095-320)/NSLOTS ;  well before the next frame's IRQ
JIFFY_PAL  = $4025              ; the KERNAL's timer A (IOINIT's), PAL
JIFFY_NTSC = $4295              ;  and NTSC
SPR_DATA   = $3FC0              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a reversed space: the cell all colour
CH_LIT     = $20                ; a space: the cell all ink (a mark)
IRQ_LINE   = 251                ; below the text (PAL and NTSC)

MBUF     = $6600 + (MP_VIS = 0)*$200 ; (MP_MBUF, midiplay.cfg) the compact events, up to MBUF_END (0.36: the sounds' banks, the chord, seeking; $6200, 0.36: 24 voices' variables below; 0.28: $5A92, not a page: the pointer in the IRQ; 0.27: $5A00, room for the visualizers; 0.26: $5800, the TV off)
MBUF_END = $A600                ;  (16896 bytes, 19310 in 0.28, 19456 in 0.27, 19.75 KB in 0.26; $A000- under BASIC's ROM;
                                ;  from $5600 until 0.24's wheel, $5500
                                ;  until the tiny preferences; to
                                ;  $AA00 until 2026-12-13: a KB more for
                                ;  the library, the new sounds)
LIB      = MBUF_END+$100        ; the instrument library, up to LIB_END
LIB_END  = MEM_UNDERBASIC_END+1 ;  (6.25 KB; 6.5 before 0.27: a page
                                ;  for variables, VARS2)
P_LORAM  = $01                  ; R6510: BASIC's ROM in (with HIRAM, $02:
                                ;  the KERNAL's; out: RAM at $A000-$BFFF)

FRAME_PAL  = 19950              ; a frame in microseconds: 312 x 63 /
FRAME_NTSC = 16715              ;  985248 Hz, 263 x 65 / 1022727 Hz (16716
                                ;  before 0.27: 53 ppm fast)
.assert FRAME_PAL .mod 5 = 0 .and FRAME_NTSC .mod 5 = 0, error, "frame5"
FRAC_PAL   = 79                 ; the rest, in 256ths of a microsecond
FRAC_NTSC  = 30                 ;  (19950.307, 16715.116: 0.1 ppm left)
MAX_TICKS  = 200                ; ticks counted in one frame, at most
MAX_TRK    = 16                 ; tracks
DRUM_CH    = 9                  ; MIDI channel 10
BI_N       = 17                 ; the built-in sounds (bi_ins)


KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_O = $B9                 ; C= + O
KEY_STOP  = $03                 ; RUN/STOP
KEY_CLOSE = $FF                 ; (the close box clicked)
KEY_HOME  = $13                 ; HOME: REWIND
KEY_F3    = $86                 ; the list of sounds: a page up, down
KEY_F5    = $87
KEY_UP    = $91                 ; CRSR up, down
KEY_DOWN  = $11
KEY_SEEK  = $F6                 ; (the bar clicked: sk_c its cell)
KEY_RIGHT = $1D                 ; CRSR right, left
KEY_LEFT  = $9D
KEY_BACK  = $5F                 ; <-
BAR_ROW  = 1
STA_ROW  = 24
R_FILE   = 3                    ; the rows of the information
R_INFO   = 4
R_TEMPO  = 5
R_TIME   = 6
R_LIB    = 7
R_SIDS   = 8                    ; the SIDs found
R_PROG   = 9                    ; the bar: how far in the song
PROG_COL = 1
.if MP_VIS
PROG_W   = 33                   ; (the staff past it, columns 35-37)
.else
PROG_W   = 38
.endif
KB_W     = 38                   ; the keyboard's columns (38 white keys)
R_LAYS   = 10                   ; layers dropped (out of voices)
LAYS_COL = 22                   ;  (MP_VIS: after the chord's name)
R_VHEAD  = 11
R_VOICE  = 12                   ; six rows (the last three: a second SID)
VAL_COL  = 8                    ; where the values start
KB_ROW   = 19                   ; the keyboard: rows 19-21
KB_COL   = 1                    ;  38 white keys from column 1
KB_LOW   = 36                   ;  C2 (MIDI 36) to E7 (100)
KB_HIGH  = 100
TAB_ROW  = 23                   ; the tab bar: VOICES, TRACKS
TL_HEAD  = 3                    ; the track list (the TRACKS tab): its head,
TL_ROW   = 4                    ;  a row a channel in use (rows 4-19),
TL_HELP  = 21                   ;  the keys
NM_LEN   = 10                   ; a track's name: its first 10 letters
TL_SCOL  = 15                   ;  the sound's column; the voices'
TL_VCOL  = 32                   ;  then M (muted) or S (alone), column 39
PK_ROW   = 4                    ; the list of sounds (I): a panel beside the
PK_H     = 16                   ;  tracks (0.35): 16 names, columns 21-39
PK_W     = NM_LMAX+3
PK_HC    = PK_COL+3             ;  (its banks' letters)
PK_COL   = 21                   ;  (0.36: a bank A-O: "01 GRAND PIANO")
RT_COL   = 20                   ; the raster's lines: in the title bar

RC_SLOT  = 86                   ; the REU's cache: a slot's pages (a head,
RC_SIG   = $BB                  ;  then MBUF's 85); the head's first byte
                                ;  ($B2: the track list's names in it; $B3,
                                ;  0.23: ch_used the track's number; $B4,
                                ;  0.24: MBUF from $5700, its pointers;
                                ;  $B5, 0.26: from $5800; $B6, 0.27: $5A00;
                                ;  $B7, 0.28: $5A92; $B8, 0.36: 24 voices;
                                ;  $B9: from $6300; $BA: $6400)
REU_CMD  = $DF01                ; the REU: command, C64 address, REU
REU_C64  = $DF02                ;  address and bank, length, the address
REU_ADDR = $DF04                ;  control
REU_BANK = $DF06
REU_LEN  = $DF07
REU_ACR  = $DF0A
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
lp = ch_t                       ; (read_file: where the next byte goes)
ip = ch_c                       ; (the library: building, names)

        .segment "ZPFREE": zeropage ; $FB-$FE: the player's (the IRQ's)
rp:     .res 2                  ; the next byte of the track
zt:     .res 2                  ; (skip; the instrument)
wp = rp                         ; (wt_row: the row; rp kept)

        .segment "ZPSID": zeropage ; $57-$58: BASIC's (its ROM is out)
sidp:   .res 2                  ; (instr.inc: a voice's registers;
sid_at_z = sidp                 ;  sidfind.inc before)
tq:     .res 2                  ; (the timer IRQ's: a voice's registers)

        .segment "LOADADDR"
        .word $0801

        .include "midiplay.r64.inc"      ; (its resource lines: an app, MIDIPLAY.R64)
        .segment "EXEHDR"               ; 10 SYS ..., then the letters
        prog_info "+PNCEIDAGKJH #TEBRI"

        .segment "CODE"

start:
.if MP_VIS
        jsr ov_put              ; (0.30: the overlay at its place: the
.endif                          ;  visualizers, the staff)
        jsr st_init
        lda flen                ; a name given: load it and play
        beq :+
        jsr load_file
:       jmp loop

; st_init: the start, once (0.33: with MP_VIS in OVINIT, run where it is
; loaded, past the overlay's image: over MBUF, empty until the first
; file; so the CODE has room for VOL and SPEED)
        ov_init_seg
st_init:
        lda #0                  ; the variables 0 (the BSS holds what the
        sta cp                  ;  last program left): from __BSS_RUN__ to
        lda #>__BSS_RUN__       ;  its last page's end (0.28: into MBUF, empty)
        sta cp+1
        ldx #BSS_PAGES
        ldy #<__BSS_RUN__
        lda #0
:       sta (cp),y
        iny
        bne :-
        inc cp+1
        dex
        bne :-
:       sta __BSS2_RUN__,y      ; (0.27: VARS2's page too; written under
        iny                     ;  BASIC's ROM: RAM)
        bne :-
        jsr sys_init            ; (app.inc: the machine kept, given back
                                ;  by sys_quit)
        inc qu_sp               ; (st_init is called: the stack as at the
        inc qu_sp               ;  SYS is 2 higher. Without it quit returned
                                ;  to what was left there, itself: the TV
                                ;  switched off twice, 0.33)
        lda R6510               ; BASIC's ROM out: RAM to $BFFF (sys_quit
        and #<~P_LORAM          ;  puts it back)
        sta R6510
        lda FA                  ; the drive we came from, 8 if lower
        cmp #8
        bcs :+
        lda #8
:       sta drive
        jsr fc_find             ; (0.33) xdos64's files library: the reads
        bcs :+                  ;  through it, 256 bytes a call (fb_get),
        lda #<fb_get            ;  else by CHRIN as before
        sta rd_b+1
        lda #>fb_get
        sta rd_b+2
:       jsr take_args           ; (BUF first: nothing else has used it)
        lda #$80                ; SHIFT + C= does not switch the font
        sta MODE
        lda #0                  ; (loaded, playing ... 0 with the BSS)
        sta NDX
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #COL_INK            ; the ink: reversed cells
        sta VIC_BG0
        lda #0
        sta VIC_SPREN
        jsr detect_system
        jsr nt_conv
        lda KEEP_PREFS          ; (0.29) "activity on the border": the
        and #KP_ACT             ;  raster's lines (R) on from the start,
        beq :+                  ;  the player's time a band on the border
        jsr k_raster
:
        ldx #<(FRAME_PAL/5)     ; (0.33, the speed: a fifth of the frame,
        ldy #>(FRAME_PAL/5)     ;  spd_apply)
        lda ntsc
        beq :+
        ldx #<(FRAME_NTSC/5)
        ldy #>(FRAME_NTSC/5)
:       stx frame5
        sty frame5+1
        ldx #<SLOT_PAL          ; (0.27: the slots, the fraction)
        ldy #>SLOT_PAL
        lda #FRAC_PAL
        sta ffrac_c
        lda ntsc
        beq :+
        ldx #<SLOT_NTSC
        ldy #>SLOT_NTSC
        lda #FRAC_NTSC
        sta ffrac_c
:       stx slot_p
        sty slot_p+1
        lda app_caps            ; the SIDs (sidfind.inc, as DEEPNOTE): the
        and #CM_C128
        jsr sid_find            ;  one at $D400 first; all play (0.36)
        ldx nsid
        dex
:       lda sid_lo,x
        sta chip_lo,x
        lda sid_hi,x
        sta chip_hi,x
        dex
        bpl :-
        ldx nsid
        jsr voices_setup        ; 3 voices each
        ldy #20                 ; the voices' columns (dv_more)
        lda nchips
        cmp #5
        bcc :+
        ldy #10
:       sty dv_w
        jsr sid_init
        jsr lib_builtin         ; (until GM.IN64 is read)
        jsr voices_reset
        jsr irq_on
        lda frame               ; a frame later: the POT values settled
:       cmp frame
        beq :-
        jsr mouse_init
        jsr draw_screen
        ldx #txt_gm_len         ; GM.IN64, the default library
        stx dlen
:       lda txt_gm-1,x
        sta dname-1,x
        dex
        bne :-
        lda drive               ; (from our own drive)
        sta ddrive
        jsr def_load
        lda adrive              ; /Dn given: the file's drive
        beq :+
        sta drive
:       rts
        ov_init_end

; the main loop, once a frame: the screen, the mouse, the keys
loop:   lda frame
:       cmp frame
        beq :-
        jsr mouse_get
        jsr joy_keys
        jsr draw_all            ; (the raster's lines, then draw_play)
da_back:                        ; (tests: draw_all's time)
        lda ended               ; the end reached: say so once
        beq :+
        lda end_shown
        bne :+
        inc end_shown
        lda #<txt_end
        ldy #>txt_end
        jsr msg
:       jsr mouse               ; a click: as its key
        bcs @key
        jsr GETIN
.ifdef FEEDBACK
        jsr fb_key              ; C= + B, a click on the @: feedback
.endif
        beq loop
@key:   jsr key_pre             ; R; I and the list of sounds: done
        bcs loop
        cmp #'0'                ; 1-9, 0: channel 1-9, 10 muted or not
        bcc :+                  ;  (the track list)
        cmp #'9'+1
        bcs :+
        jmp k_digit
:       ldx #NKEYS-1
:       cmp keys,x
        beq @do
        dex
        bpl :-
@no:    jmp loop                ; not ours (the 1351's button may read as
@do:    cpx #NK_ALL             ;  a key): nothing. The track list's keys:
        bcc :+                  ;  in its tab only
        ldy view
        beq @no
:       txa
        asl a
        tax
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
        rts                     ; (the action returns to the loop)

keys:   .byte 'O', KEY_CBM_O, 'P', 'S', ' ', $0D, KEY_STOP
        .byte 'L', 'Q', KEY_CBM_Q, KEY_CLOSE, 'V', 'T', 'G', 'W', KEY_HOME
        .byte '+', '-', ',', '.', '<', '>'      ; (0.33: VOL, SPEED)
        .byte KEY_SEEK, ':', ';'     ; (0.36: the bar; a cell back, on)
        .byte KEY_RIGHT         ; (0.36: on to TRACKS; there, key_pre: to its
NK_ALL = * - keys               ;  panel)
        .byte KEY_LEFT, KEY_UP, KEY_DOWN, 'M', 'X', 'F'
NKEYS = * - keys
key_acts:
        .word k_open-1, k_open-1, k_pp-1, k_stop-1, k_toggle-1
        .word k_toggle-1, k_stop-1, k_lib-1, quit-1, quit-1, quit-1
        .word k_voices-1, k_tracks-1, k_vis-1, k_rewind-1, k_rewind-1
        .word k_plus-1, k_minus-1, k_slow-1, k_fast-1, k_slow-1, k_fast-1
        .word k_seek-1, k_sback-1, k_son-1
        .word k_tracks-1, k_voices-1
        .word k_up-1, k_down-1, k_mute-1, k_solo-1, k_file-1

k_open: jsr choose
        bcs k_none
        jsr chosen_name
        jsr load_file
        jmp loop
k_lib:  jsr choose
        bcs k_none
        ldx ch_olen             ; its name
        stx dlen                ; (0.25: the default from now on, for
:       dex                     ;  the files without their own)
        bmi :+
        lda ch_out,x
        sta dname,x
        jmp :-
:       lda ch_drive
        sta drive
        sta ddrive
        jsr def_load
        jmp loop
k_none: lda #<txt_help
        ldy #>txt_help
        jsr msg
        jmp loop
k_play: jsr play
        jmp loop
.if MP_VIS
k_vis:  inc vis                 ; (0.27) the next visualizer, or none
        lda vis
        cmp #VIS_N
        bcc :+
        lda #0
        sta vis
:       lda #0                  ; (VOICES' keys while one is on)
        sta view
        jsr draw_screen
        jmp loop
.else
k_vis = loop                    ; (MP_VIS 0: G does nothing)
.endif
k_stop: jsr stop
        jmp loop
k_toggle:
        lda view                ; (the track list: mute)
        beq k_pp
        jmp k_mute
k_pp:   lda playing             ; P, PLAY: one toggle (0.35, the user:
        bne k_stop              ;  "play button should work like in
        beq k_play              ;  deepnote")
k_rewind:                       ; W, HOME, REWIND: from the start, played
        lda loaded              ;  on if it plays (0.35)
        beq k_play              ; (no file: PLAY says so)
        lda playing
        pha
        jsr halt
        jsr rewind
        pla
        bne k_play
        jsr stop                ; (AT THE START)
        jmp loop

; ---------------------------------------------------------------------------
; Playing and stopping (the main loop's side)

; play: from where it stopped, or from the start after the end
play:   lda loaded
        bne :+
        jmp no_song
:       lda playing
        bne @r
        lda ended
        beq :+
        jsr rewind
:       lda #1
        sta playing
        lda #<txt_playing
        ldy #>txt_playing
        jmp msg
@r:     rts

; stop: the gates off; stopped already: back to the start
stop:   lda loaded
        beq @r
        lda playing
        bne :+
        jsr rewind
        lda #<txt_start
        ldy #>txt_start
        jmp msg
:       sei
        lda #0
        sta playing
        jsr gates_off
        cli
        lda #<txt_stopped
        ldy #>txt_stopped
        jmp msg
@r:     rts

; rewind: every track from its start, the tempo 120 bpm, the time 0
rewind: sei
        lda #0
        sta playing
        sta ended
        sta end_shown
        sta cap_hit
        sta ndone
        ldx #3
:       sta acc,x
        sta now,x
        sta pframes,x
        dex
        bpl :-
        sta tus
        sta tus+1
        sta tus+2
        sta secs
        sta secs+1
        sta non_count
        sta non_count+1
        lda #<500000            ; the default: 120 bpm
        sta tempo
        lda #>500000
        sta tempo+1
        lda #^500000
        sta tempo+2
        jsr t8_set
        inc tempo_new
        jsr voices_reset
        ldx #0                  ; each track: its first wait
@trk:   stx trk
        lda t_beg_lo,x
        sta t_ptr_lo,x
        lda t_beg_hi,x
        sta t_ptr_hi,x
        lda #0
        sta t_done,x
        sta t_ch,x
        sta t_n2,x
        sta t_n3,x
        sta t_run,x
        jsr trk_in
        jsr read_delta
        ldx trk
        lda delta
        sta t_n0,x
        lda delta+1
        sta t_n1,x
        jsr trk_out
        ldx trk
        inx
        cpx ntracks
        bcc @trk
        cli
        rts

; ---------------------------------------------------------------------------
; The IRQ: once a frame, at IRQ_LINE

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
        jsr ta_jiffy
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

irq:    lda CIA1_ICR            ; timer A (a slot)? Else the raster's
        bpl :+
        jmp tirq
:       lda #1
        sta VIC_IRR             ; acknowledged
        jsr tflush              ; (the last frame's gates all written)
        lda slot_p              ; (0.27) the slots from now: timer A
        sta CIA1_TALO           ;  started anew, an underflow each eighth
        lda slot_p+1            ;  of the frame
        sta CIA1_TAHI
        lda #$11                ; (started, loaded, continuous)
        sta CIA1_CRA
        lda CIA1_ICR            ; (the old count's last underflow: away)
        lda #$81                ; its IRQ on
        sta CIA1_ICR
        lda #0
        sta t_slot
        sta VIC_IMR             ; (no raster IRQ inside this one; the
        cli                     ;  timer's may come: its gates on time)
        inc frame
        jsr mouse_frame         ; the mouse, the pointer (ports.inc)
        jsr irq_play            ; the gates waiting, the frame's events
        jsr UDTIM               ; the clock (and the STOP flag)
        lda #$FF                ; anything pressed in port 1 (the mouse's
        sta CIA1_PRA            ;  buttons, a joystick)? It would read as
        lda CIA1_PRB            ;  keys: no keyboard scan this frame
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F                ; port 1 for the POT registers
        sta CIA1_PRA
        sei
        lda #1
        sta VIC_IMR
irq_end:
        pla                     ; as the KERNAL's IRQ ends
        tay
        pla
        tax
        pla
        rti

; read_delta: track trk's next item: its wait (delta, 16 bits) and kind
read_delta:
        lda #0
        sta delta
        sta delta+1
        sta kind                ; (EK_NOTE)
        ldx trk
        lda t_run,x             ; (0.36) a chord's next note: at once
        beq :+
        dec t_run,x
        rts
:       jsr getb
        cmp #RUN_S
        bcc @one
        cmp #$F0
        bcs @esc
        sbc #RUN_Z-1            ; (carry clear: A - RUN_Z)
        bcs @z
        adc #RUN_Z-RUN_S        ; RUN_S: the wait before, again
        sta t_run,x
        lda t_lw0,x
        sta delta
        lda t_lw1,x
        sta delta+1
        rts
@z:     adc #0                  ; RUN_Z: none, two notes or three (carry
        sta t_run,x             ;  set)
        rts
@esc:   cmp #$FE
        bcc @two
        bne @x
        inc kind                ; $FE L H: a wait alone (EK_WAIT)
        jsr getb
        sta delta
        jsr getb
        sta delta+1
        rts
@two:   and #$0F                ; $F0-$FD L
        sta delta+1
        jsr getb
@one:   sta delta
        tay                     ; (none: not kept)
        bne :+
        lda delta+1
        beq @r
:       tya
        sta t_lw0,x
        lda delta+1
        sta t_lw1,x
@r:     rts
@x:     lda #EK_ESC             ; $FF: no wait
        sta kind
        rts

; play_frame: the time, the ticks of this frame, each track's events
; that are due
play_frame:
        inc pframes             ; (frames played: for tests)
        bne :+
        inc pframes+1
        bne :+
        inc pframes+2
:       lda tus                 ; the time: microseconds to a second
        clc                     ;  (0.33: the piece's, fus, a frame x the
pf_fus = * + 1                  ;  speed: spd_apply)
        adc #0
        sta tus
        lda tus+1
pf_fus_hi = * + 1
        adc #0
        sta tus+1
        lda tus+2
        adc #0
        sta tus+2
        lda tus                 ; a second full?
        cmp #<1000000
        lda tus+1
        sbc #>1000000
        lda tus+2
        sbc #^1000000
        bcc :+
        lda tus
        sbc #<1000000
        sta tus
        lda tus+1
        sbc #>1000000
        sta tus+1
        lda tus+2
        sbc #^1000000
        sta tus+2
        inc secs
        bne :+
        inc secs+1
:       lda ffrac               ; (0.27) the frame's fraction of a
        clc                     ;  microsecond: one more now and then
        adc ffrac_c             ;  (acc += 8 x TPQ)
        sta ffrac
        bcc :+
        ldx #0
        jsr acc_add
:       lda now                 ; the ticks in eighths of the frame: each
        sta sb0                 ;  eighth acc += FRAME_US x TPQ, a tick
        ldx #MAX_TICKS          ;  each 8 x tempo (tempo8); sb the tick
        stx pf_x                ;  reached by each (eslot)
        ldy #0
@sub:   sty pf_y
        ldx #fstep-tpq8
        jsr acc_add
        ldx pf_x
        beq @sd                 ; (too many ticks for one frame: the rest
@tick:  lda acc                 ;  next frame) acc >= tempo8: a tick
        cmp tempo8
        lda acc+1
        sbc tempo8+1
        lda acc+2
        sbc tempo8+2
        lda acc+3
        sbc tempo8+3
        bcc @sd
        ldy #0
        ldx #4
:       lda acc,y
        sbc tempo8,y
        sta acc,y
        iny
        dex
        bne :-
        inc now
        bne :+
        inc now+1
        bne :+
        inc now+2
        bne :+
        inc now+3
:       dec pf_x
        bne @tick
        inc cap_hit
@sd:    ldy pf_y
        lda now
        sta sb,y
        iny
        cpy #NSLOTS
        bcc @sub
        .assert >@tick = >@sd, ldwarning, "play_frame: the tick loop crosses a page (a cycle more a tick)"
pf_trks = *                     ; (k_seek: the events up to now)
@trks:  ldx #0
@trk:   stx trk
        lda t_done,x
        bne @next
        jsr due
        bcc @next
        jsr trk_in
@ev:    jsr event
        lda teof
        bne @end
        jsr read_delta
        ldx trk                 ; t_next += the wait (16 bits)
        lda t_n0,x
        clc
        adc delta
        sta t_n0,x
        lda t_n1,x
        adc delta+1
        sta t_n1,x
        bcc :+
        inc t_n2,x
        bne :+
        inc t_n3,x
:       jsr due
        bcs @ev
        jsr trk_out
        jmp @next
@end:   ldx trk                 ; the track's end
        lda #1
        sta t_done,x
        inc ndone
@next:  ldx trk
        inx
        cpx ntracks
        bcc @trk
        lda ndone               ; every track ended: the song
        cmp ntracks
        bcc @r
        lda #0
        sta playing
        lda #1
        sta ended
        jmp gates_off
@r:     rts
.if MP_VIS                      ; (the plain build's crossed before 0.33 too)
        .assert >@trk = >@next, ldwarning, "play_frame: the tracks' loop crosses a page"
.endif

; due: carry set when track trk's next event is due (t_next <= now)
due:    ldx trk
        lda now
        cmp t_n0,x
        lda now+1
        sbc t_n1,x
        lda now+2
        sbc t_n2,x
        lda now+3
        sbc t_n3,x
        rts

; trk_in, trk_out: track trk's place, its next item's kind and its
; channel to and from rp, kind, chan (and teof cleared)
trk_in: ldx trk
        lda t_ptr_lo,x
        sta rp
        lda t_ptr_hi,x
        sta rp+1
        lda t_kind,x
        sta kind
        lda t_ch,x
        sta chan
        lda #0
        sta teof
        rts
trk_out:
        ldx trk
        lda rp
        sta t_ptr_lo,x
        lda rp+1
        sta t_ptr_hi,x
        lda kind
        sta t_kind,x
        lda chan
        sta t_ch,x
        rts

; ---------------------------------------------------------------------------
; Playing a track's compact events (from the IRQ, or with the player
; stopped; written by the conversion, so always ended by $FF $15)

EK_NOTE = 0                     ; kind: a note byte comes,
EK_WAIT = 1                     ;  nothing (a wait alone),
EK_ESC  = 2                     ;  an escape
RUN_S   = $E4                   ; (0.36) $E4-$E8: the wait before again, 1-5
RUN_Z   = $E9                   ;  notes at once; $E9, $EA: no wait, 2, 3 notes
RUN_END = $EB                   ;  (waits of $E4-$EF: $F0 L)
ESC_CHAN  = $00                 ; the escapes ($FF, then): the channel
ESC_PROG  = $10                 ;  ($00-$0F), the others
ESC_BMSB  = $11
ESC_BLSB  = $12
ESC_OFF   = $13
ESC_TEMPO = $14
ESC_END   = $15

; getb: A = the next byte (Y and the flags its)
getb:   ldy rl_on               ; (a long song: in the REU)
        bne @reu
        lda (rp),y
@n:     inc rp
        bne :+
        inc rp+1
:       tay
        rts
@reu:   jsr getb_r
        jmp @n

; event: the item's event (kind); the track's end: teof
event:  ldx kind
        bne @nn
        jsr ev_slot             ; (0.27: the eighth of the frame it came in)
        jsr getb                ; a note: on, or off ($80 + the key)
        bmi @off
        sta d1
        inc non_count
        bne :+
        inc non_count+1
:       jmp note_on
@off:   and #$7F
        sta d1
        jmp note_off
@nn:    dex
        beq @r                  ; (EK_WAIT: nothing)
        jsr getb                ; an escape
        cmp #ESC_PROG
        bcs @k
        sta chan                ; the channel
@r:     rts
@k:     sbc #ESC_PROG
        cmp #ESC_END-ESC_PROG+1
        bcs @r
        asl a
        tax
        lda esc_acts+1,x
        pha
        lda esc_acts,x
        pha
        rts
esc_acts:
        .word es_prog-1, es_bmsb-1, es_blsb-1, es_off-1, es_tempo-1
        .word es_end-1
es_prog:
        jsr getb                ; the channel's program, in its bank
        ldx chan
        sta prog,x
        jmp chan_resolve
es_bmsb:
        jsr getb                ; bank select (taken at the next program
        ldx chan                ;  change)
        sta bank_msb,x
        rts
es_blsb:
        jsr getb
        ldx chan
        sta bank_lsb,x
        rts
es_tempo:
        lda playing             ; (seeking: the time at the old tempo)
        bne :+
        jsr sk_add
:
        jsr getb                ; low, middle, high
        sta tempo
        jsr getb
        sta tempo+1
        jsr getb
        sta tempo+2
        inc tempo_new
        jmp t8_set
es_end: lda #1
        sta teof
        rts
es_off: jsr cut_any             ; all notes off: the channel's held voices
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

; ---------------------------------------------------------------------------
; Voices: v_state 0 free, 1 held, 2 released; v_age a stamp, bigger later

; note_on: chan, d1 the key. The instrument and the note first (the drum
; map, or the program map), then the voices (instr.inc's note_play: the
; note's, its layers')
note_on:
        ldx chan
        lda ch_mute,x           ; muted (the track list): not started
        beq :+
        rts
:       cpx #DRUM_CH
        bne @prog
        lda p_dins              ; the drums: an instrument and a note a key
        sta zt
        lda p_dins+1
        sta zt+1
        ldy d1
        lda (zt),y
        cmp #$FF                ; none: silent
        bne :+
        rts
:       sta vins
        lda p_dnote
        sta zt
        lda p_dnote+1
        sta zt+1
        lda (zt),y
        sta vnote
        jmp @ins
@prog:  ldx chan                ; the channel's instrument (chan_resolve)
        lda ch_ins,x
        sta vins
        lda d1
        sta vnote
.if MP_VIS
        tay                     ; (heard: the chord's name, hn_tick)
        lda hn_t,y
        and #$80
        ora hn_win
        sta hn_t,y
.endif
@ins:   ; (on: the voices)
        .include "instr.inc"         ; (note_play, the engine; voices_reset
                                ;  goes on here)
        lda #0
        ldx #15
:       sta prog,x
        sta bank_msb,x
        sta bank_lsb,x
        dex
        bpl :-
        jmp chans_resolve

; chans_resolve: each channel's instrument, and the drum kit
chans_resolve:
        ldx #15
:       jsr chan_resolve
        dex
        bpl :-
        rts

; chan_resolve: channel X's instrument (ch_ins): its program in its bank,
; else in bank 0 (the first); channel 10: the kit of its program, else
; kit 0 (the first). X kept
chan_resolve:
        cpx #DRUM_CH
        bne @mel
        lda p_kits              ; the kits: 257 bytes each
        sta zt
        lda p_kits+1
        sta zt+1
        lda lib_k
        sta rcnt
@k:     ldy #0
        lda (zt),y
        cmp prog,x
        beq @kit
        inc zt+1                ; (+256
        inc zt                  ;  +1)
        bne :+
        inc zt+1
:       dec rcnt
        bne @k
        lda p_kits              ; none such: the first
        sta zt
        lda p_kits+1
        sta zt+1
@kit:   lda zt                  ; its instruments, then its notes
        clc
        adc #1
        sta p_dins
        lda zt+1
        adc #0
        sta p_dins+1
        lda p_dins
        clc
        adc #128
        sta p_dnote
        lda p_dins+1
        adc #0
        sta p_dnote+1
        rts
@mel:   lda p_banks             ; the banks: 130 bytes each
        sta zt
        lda p_banks+1
        sta zt+1
        lda lib_b
        sta rcnt
@b:     ldy #0
        lda (zt),y
        cmp bank_msb,x
        bne @nb
        iny
        lda (zt),y
        cmp bank_lsb,x
        beq @bank
@nb:    lda zt
        clc
        adc #130
        sta zt
        bcc :+
        inc zt+1
:       dec rcnt
        bne @b
        lda p_banks             ; none such: bank 0
        sta zt
        lda p_banks+1
        sta zt+1
@bank:  lda prog,x
        and #$7F
        clc
        adc #2
        tay
        lda (zt),y
        cmp lib_n               ; ($FF, or none such: instrument 0)
        bcc :+
        lda #0
:       ldy ch_ovr,x            ; one chosen in the track list instead
        beq :+
        dey
        tya
:       sta ch_ins,x
        rts

; sid_init: the SIDs' registers 0, the volume up
sid_init:
        lda instr_vol           ; (0.33: VOL's)
        jmp sids_clear


; ---------------------------------------------------------------------------
; The instrument library (docs/SOUND.md, Instrument libraries)

; def_load (0.25): the default library (dname: GM.IN64, or LIB's) from
; its drive into LIB, as load_lib
def_load:
        lda #0
        sta lib_own
        ldx dlen
        stx llen
:       dex
        bmi :+
        lda dname,x
        sta lname,x
        jmp :-
:       lda drive
        pha
        lda ddrive
        sta drive
        jsr load_lib
        pla
        sta drive
        rts

; load_lib: the library lname read into LIB and checked; else the
; built-in sounds
load_lib:
        jsr halt
        lda #0                  ; (the track list's choices: of the old one)
        ldx #15
:       sta ch_ovr,x
        dex
        bpl :-
        inc tl_dirty
        ldx llen
:       lda lname-1,x
        sta nbuf-1,x
        dex
        bne :-
        lda llen
        sta nlen
        jsr lib_rd
.if MP_HOME
        bcc :+
        jsr stop_q              ; (stopped: no other tried)
        bne @none
        lda drive               ; not there: in run64's folder (home.inc)
        jsr hm_ok
        bcs @none
        inc hm_f                ; (set_name: its path)
        jsr lib_rd
        dec hm_f                ; (carry kept)
        bcs @none
:
.else
        bcs @none
.endif
        jsr lib_check
        bcs @bad
        jsr draw_lib
        lda #<txt_libok
        ldy #>txt_libok
        jmp msg
@bad:   jsr lib_builtin
        lda #<txt_libbad
        ldy #>txt_libbad
        jmp msg_e
@none:  jsr lib_builtin
        jsr stop_q
        bne status_msg_j
        lda #<txt_nolib
        ldy #>txt_nolib
        jmp msg_e
status_msg_j: jmp status_msg
; own_ok: own_lib's NAME.IN64 in LIB: its name shown (0.25)
own_ok: ldx nlen
        stx llen
        stx lib_own
:       lda nbuf-1,x
        sta lname-1,x
        dex
        bne :-
        jmp draw_lib

        .segment "HICODE"       ; (past the tables: the library's code)
; own_lib (0.25, docs/MIDI.md): the file's own sounds, NAME.IN64 beside
; NAME.MID (fname without ".MID", cut to 11 letters: 16 with ".IN64"),
; read into LIB in place of the default; one OPEN when it is not there
; (the drive's 62 read, nothing shown). Without it the default, read
; again only when another was in LIB
own_lib:
        ldx flen                ; NAME: without ".MID"
        ldy #3
:       dex
        bmi @all
        lda fname,x
        cmp txt_mid,y
        bne @all
        dey
        bpl :-
        bcs @cut                ; (always: equal)
@all:   ldx flen
@cut:   cpx #NAME_MAX-4         ; 12 and more: 11
        bcc :+
        ldx #NAME_MAX-5
:       ldy #0
:       dex
        bmi :+
        lda fname,y
        sta nbuf,y
        iny
        bne :-
:       ldx #0                  ; ".IN64"
:       lda txt_gm+2,x
        sta nbuf,y
        iny
        inx
        cpx #5
        bcc :-
        sty nlen
        lda lib_own             ; in LIB already (the same piece again)?
        beq @rd
        cpy llen
        bne @rd
:       dey
        bmi @r
        lda nbuf,y
        cmp lname,y
        beq :-
@rd:    jsr lib_rd
        bcs @no
        jsr lib_check
        bcs @def                ; (not a library: the default)
        jmp own_ok              ; ours: its name shown
@no:    lda lp                  ; not there: LIB as it was
        bne @def                ;  (.assert: LIB a page)
        lda lp+1
        cmp #>LIB
        bne @def
        lda lib_own             ; another in LIB: the default again
        beq @r
@def:   jmp def_load
@r:     rts
        .assert <LIB = 0, error, "own_lib: LIB a page"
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
        lda ip                  ; the banks: b x 130
        sta p_banks
        lda ip+1
        sta p_banks+1
        ldx lib_b
@bk:    lda #130
        jsr @add
        bcs @bad
        dex
        bne @bk
        lda ip                  ; the kits: k x 257
        sta p_kits
        lda ip+1
        sta p_kits+1
        ldx lib_k
@kt:    inc ip+1
        lda #1
        jsr @add
        bcs @bad
        dex
        bne @kt
        lda lp                  ; the names; their index after the data
        cmp #<(nm_ix+1)
        lda lp+1
        sbc #>(nm_ix+1)
        bcs @bad
        lda LIB+4
        jsr lib_names
        bcs @bad
        lda LIB+4               ; the layers (version 3), the chains (4)
        jsr lib_layers
        bcs @bad
        jsr chans_resolve       ; the channels' instruments in it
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
nm_ix = LIB_END-32              ; (libnames.inc)
        .include "libnames.inc"

; lib_builtin: the built-in library in LIB: a sound for each General MIDI
; family (program / 8), the drums (instrument 16, a key 12 up)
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
        jmp draw_lib

        .segment "CODE"

BI_W  = LIB+8+BI_N*16           ; the built-in library: its wave table,
BI_B  = BI_W+1                  ;  its bank,
BI_K  = BI_B+130                ;  its kit,
BI_NM = BI_K+257                ;  its names

; the built-in sounds: AD, SR, waveform, wave table, pulse width (low,
; high), pulse sweep, vibrato, its delay, glide, transpose, detune,
; filter, cutoff, its sweep, restart (docs/SOUND.md); with the tables
; (0.13: CODE was full, with MIDIPLAY.R64's resource lines)
        .segment "RODATA"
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
        .segment "RODATA"       ; (the tables: past the sprite)
bi_names:
        .byte "PIANO       CHROM. PERC.ORGAN       GUITAR      "
        .byte "BASS        STRINGS     ENSEMBLE    BRASS       "
        .byte "REED        PIPE        SYNTH LEAD  SYNTH PAD   "
        .byte "SYNTH FX    ETHNIC      PERCUSSIVE  SOUND FX    "
        .byte "DRUMS       "
        .assert * - bi_names = BI_N*12, error, "bi_names: 12 each"
        .segment "CODE"

; ---------------------------------------------------------------------------
; Files

; take_args: the command line (SHELL.md, Arguments): MIDIPLAY ["]NAME["]
; [,U] [/Dn] -> fname, flen (0: none); /Dn the drive (Minibench gives it
; for a file on another drive than its own)
        ov_init_seg             ; (0.33: once, at the start)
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
        sta vtmp
        txa                     ; X x 10 + the digit
        asl a
        sta d1
        asl a
        asl a
        clc
        adc d1
        adc vtmp
        tax
        iny
        bne @dig
@dn:    cpx #8                  ; 8-30
        bcc @r
        cpx #31
        bcs @r
        stx adrive              ; (taken after GM.IN64 is read)
@r:     rts
@add:   cpx #NAME_MAX
        bcs :+
        sta fname,x
        inx
:       rts
        ov_init_end

; choose: the file chooser (playing stopped: it has its own IRQ); carry
; set: cancelled. The screen drawn again
choose: jsr halt
        jsr irq_off
        lda drive
        sta ch_drive
.if MP_VIS
        jsr ov_save             ; (0.30: the overlay under the I/O meanwhile)
.endif
        jsr chooser
        php
        lda ch_n                ; (cancelled: the drive browsed, when it
        beq :+                  ;  is there)
        lda ch_drive
        sta drive
:
.if MP_VIS
        jsr ov_back
.endif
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
        jsr draw_screen
        plp
        rts

; load_file: fname read and converted into MBUF (convert); played
load_file:
        jsr halt
        lda #0
        sta loaded
        sta ended
        sta fmt_shown
        sta ntracks
        sta solo                ; the track list anew: no names, no mutes,
        sta tl_sel              ;  the file's instruments
        sta tl_n
        ldx #TL_CLR
:       sta ch_used-1,x
        dex
        bne :-
        inc tl_dirty
        jsr draw_info
        lda #<txt_loading
        ldy #>txt_loading
        jsr msg
        ldx #NAME_MAX           ; (0s after the name: the REU's key)
        lda #0
:       sta nbuf-1,x
        dex
        bne :-
        ldx flen
        stx nlen
:       lda fname-1,x
        sta nbuf-1,x
        dex
        bne :-
        jsr file_open
        bcc :+
        jmp status_msg          ; (62, FILE NOT FOUND ...)
:       jsr convert
        bcs @err
        jsr close_file
        bcs @st
        jsr rc_keep             ; (the REU: kept for the next time)
        jsr own_lib             ; (0.25: NAME.IN64, else the default)
        jsr tl_build
        jsr draw_info
        jsr spd_apply           ; FRAME_US x TPQ x the speed (0.33)
        ldx #0                  ; (0.27) NSLOTS x TPQ: a microsecond more
        stx tpq8+2
        stx tpq8+3
        lda tpq
        sta tpq8
        lda tpq+1
        ldx #NSLOT_SH
:       asl tpq8
        rol a
        rol tpq8+2
        dex
        bne :-
        sta tpq8+1
        jsr rewind
        inc tempo_new
        lda #1
        sta loaded
        jmp play
@err:   sta cv_msg              ; (0: a read error, the drive's message)
        sty cv_msg+1
        jsr close_file
        lda ferr
        bne @st
        lda cv_msg
        ldy cv_msg+1
        jmp msg_e
@st:    jmp status_msg

; lib_rd: the file nbuf (nlen) read into LIB (read_file, next)
lib_rd: lda #<LIB
        sta lp
        lda #>LIB
        sta lp+1
        lda #>LIB_END
        sta lim
; read_file: the file nbuf (nlen) read from lp up to the page lim; carry
; clear: read, lp past its end. Carry set: A = 0 the drive's error
; (stbuf), 1 too long
read_file:
        jsr file_open
        bcc @rd
        lda #0
        rts
@rd:    lda lp+1                ; full: too long
        cmp lim
        beq @long
        jsr rd_b
        ldy #0
        sta (lp),y
        inc lp
        bne :+
        inc lp+1
        jsr activity            ; (0.29) the border, each page
:       jsr READST
        beq @rd
        and #$BF                ; anything but the end: an error
        bne file_err
        jsr close_file
        lda #0
        rts                     ; (carry from close_file)
@long:  jsr close_file
        lda #1
        sec
        rts

; file_open: the command channel and the file nbuf (nlen) opened, the file
; the input; carry set: not (the drive's answer in stbuf, all closed)
file_open:
        lda #0                  ; the command channel
        sta fb_st               ; (not FE_STOP: status_msg)
        jsr SETNAM
        jsr cmd_open
        bcc :+
        rts
:       lda #0                  ; as named (PRG, SEQ), then as a USR file
        sta try_usr
@open:  jsr set_name
        lda #LF_FILE
        ldx drive
        ldy #LF_FILE
        jsr SETLFS
        jsr OPEN
        bcs file_err
        jsr read_status         ; there? (62: not found)
        bcc @found
        cmp #64                 ; 64, FILE TYPE MISMATCH: USR
        bne file_bad
        lda try_usr
        bne file_bad
        inc try_usr
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jmp @open
@found: bit fc_lib              ; (0.33) the library's calls take the
        bmi @fb                 ;  input themselves (a CHKIN of ours
        ldx #LF_FILE            ;  left open: the turbo's guard would
        jsr CHKIN               ;  end slow)
        bcs file_err
@fb:    lda #LF_FILE            ; (rd_b's blocks: a new file)
        ldx drive
        jmp fb_init
file_err:
        jsr read_status
file_bad:
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr cmd_close
        lda #0
        sec
        rts

; close_file: the file closed, the drive's answer read; carry set when
; it is an error
close_file:
        jsr border_back         ; (0.29: after activity)
        jsr CLRCHN
        lda #LF_FILE
        jsr CLOSE
        jsr read_status
        php
        jsr cmd_close
        plp
        rts

; set_name: SETNAM with "0:" (unless the name has a colon: a path), the
; name, and ",U" on the second try
.if MP_HOME
        .include "home.inc"     ; (hm_ok)
hm_f:   .byte 0                 ; 1: load_lib's second try, home's
.endif
set_name:
        ldy #0
:       cpy nlen
        beq :+
        lda nbuf,y
        iny
        cmp #':'
        bne :-
        ldx #0                  ; (a colon: as it is)
        ldy #0
        beq @name
:       ldx #2
        ldy #0
.if MP_HOME
        lda hm_f
        beq @own
        lda #'/'                ; GM.IN64 in run64's folder: //RUN64/:
        sta cmdbuf
        sta cmdbuf+1
:       lda HM_PATH,y
        sta cmdbuf,x
        inx
        iny
        cpy HM_LEN
        bne :-
        lda #':'
        sta cmdbuf,x
        inx
        ldy #0
        beq @name
@own:
.endif
        lda #'0'
        sta cmdbuf
        lda #':'
        sta cmdbuf+1
@name:  cpy nlen
        beq :+
        lda nbuf,y
        sta cmdbuf,x
        inx
        iny
        bne @name
:       lda try_usr
        beq :+
        lda #','
        sta cmdbuf,x
        inx
        lda #'U'
        sta cmdbuf,x
        inx
:       txa
        ldx #<cmdbuf
        ldy #>cmdbuf
        jmp SETNAM

; cmd_open: channel 15 opened (the name set before); carry set: no drive.
; The sprites off until cmd_close (0.32, as KLANG 0.28): three on a
; badline (the staff) take so many cycles that the KERNAL's ACPTR misses
; a bit of the drive's (bad bytes, or a wait for ever: docs/SPEED.md).
; Every file read goes through here: the .MID, GM.IN64, NAME.IN64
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
        asl a
        bcs nodev               ; (bit 7: no drive)
        bpl @rd                 ; (bit 6: the end of the line)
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

; status_msg: the drive's status line on the status line; STOPPED when
; RUN/STOP ended the read (xdos64's f_read)
.if MP_VIS
        .pushseg
        .segment "VISOV"        ; (room)
.endif
status_msg:
        jsr stop_q
        beq :+
        lda #<txt_stopd
        ldy #>txt_stopd
        jmp msg_e
:       ldy stlen
        lda #0
        sta stbuf,y
        lda #<stbuf
        ldy #>stbuf
        jmp msg_e
; stop_q: Z clear: RUN/STOP ended the last file's read
stop_q: lda fb_st
        and #FE_STOP
        rts
txt_stopd: .byte "STOPPED", 0
.if MP_VIS
        .popseg
.endif

        .segment "HICODE"       ; (0.10: past the tables, as the library's)

; rd_b: CHRIN, or (0.33) fb_get when xdos64's files library is there
; (docs/FILEAPI.md: the bus at 1 MHz inside its calls only; no room for
; the stub, so without xdos64 CHRIN as before); fb_get's block FB_BUF in
; LOADOV past OVBSS (over the chooser's answer, copied before loading)
rd_b:   jmp CHRIN
FS_FNLEN = FNLEN
FS_NOCODE = 1
        .include "fstub.inc"
        .include "fcall.inc"
FB_BUF  = $C100
FB_NOPUT = 1
        .include "fbuf.inc"

; ---------------------------------------------------------------------------
; Converting: the file read from the drive byte by byte (CHRIN), each MTrk
; chunk converted into compact events as it comes (the format at the top)

; convert: the open file's header ("MThd", 6 bytes or more: the format,
; the tracks, the division) and its tracks ("MTrk" chunks; others skipped)
; into MBUF; slen the longest track's length in ticks. Carry set: A/Y the
; message (ferr: a read error, the drive's)
cv_nomidi:
        lda #<txt_nomidi
        ldy #>txt_nomidi
        sec
        rts
convert:
        lda #0
        sta fpos
        sta fpos+1
        sta rl_ok
        sta rl_pg
        sta rl_on
        sta fend
        sta ferr
        sta toolong
        lda #>MBUF_END
        sta put_end
        jsr chunk_head          ; the header
        bcs cv_nomidi
        ldx #3
:       lda hbuf,x
        cmp txt_mthd,x
        bne cv_nomidi
        dex
        bpl :-
        lda crem+3              ; its length: under 256, 6 or more
        ora crem+2
        ora crem+1
        bne cv_nomidi
        lda crem
        cmp #6
        bcc cv_nomidi
        ldx #0
:       stx cv_x
        jsr cgetb
        ldx cv_x
        sta hbuf,x
        inx
        cpx #6
        bcc :-
        lda teof
        bne cv_nomidi
        jsr skip_chunk
        lda hbuf+1              ; the format
        sta fmt
        lda hbuf
        bne cv_nomidi
        lda hbuf+2              ; the tracks (high first)
        sta ntrk+1
        lda hbuf+3
        sta ntrk
        lda hbuf+4              ; the division: ticks a quarter note
        sta tpq+1
        lda hbuf+5
        sta tpq
        inc fmt_shown
        jsr draw_info
        lda tpq+1
        bmi cv_smpte
        ora tpq
        bne :+
        jmp cv_nomidi           ; (no division)
:       lda #0
        ldx #3
:       sta slen,x
        dex
        bpl :-
        lda #<MBUF
        sta lp
        lda #>MBUF
        sta lp+1
        lda fmt
        cmp #2
        bcc cv_chunk
cv_smpte: lda #<txt_type2
        ldy #>txt_type2
        sec
        rts
cv_many:  lda #<txt_many
        ldy #>txt_many
        sec
        rts
cv_long:  lda #<txt_long
        ldy #>txt_long
        sec
        rts
cv_rderr: lda #0
        tay
        sec
        rts
cv_chunk:
        lda ferr
        bne cv_rderr
        jsr chunk_head          ; the next chunk (none: the end)
        bcs @done
        ldy #3
:       lda hbuf,y
        cmp txt_mtrk,y
        bne @other
        dey
        bpl :-
        lda ntracks             ; a track
        bne :+
        jsr rc_look             ; the first: in the REU already?
        bcc :+
        clc                     ; yes: all there (rc_look)
        rts
:       lda ntracks
        cmp #MAX_TRK
        bcs cv_many
        jsr cv_track
        lda toolong
        bne cv_long
        inc ntracks
        bne cv_chunk
@other: jsr skip_chunk
        jmp cv_chunk
@done:  lda ferr
        bne cv_rderr
        lda ntracks
        bne :+
        lda #<txt_notrk
        ldy #>txt_notrk
        sec
        rts
:       jsr rl_end
        clc
        rts

; chunk_head: a chunk's 8 bytes into hbuf, its length into crem; carry
; set: the file ended first
chunk_head:
        ldx #0
:       stx cv_x
        jsr fgetb
        bcs @r
        ldx cv_x
        sta hbuf,x
        inx
        cpx #8
        bcc :-
        ldx #3                  ; the length, high first
        ldy #4
:       lda hbuf,y
        sta crem,x
        iny
        dex
        bpl :-
        lda #0
        sta teof
        clc
@r:     rts

; skip_chunk: the rest of the chunk read past
skip_chunk:
        lda #0
        sta teof
:       jsr cgetb
        lda teof
        beq :-
        rts

; fgetb: A = the file's next byte, carry clear; carry set: none (the
; file's end was read, or an error: ferr). X, Y lost. The status is read
; from STATUS, as READST does for a drive (0.10: READST's call cost more
; than the rest of the byte's way)
fgetb:  lda fend
        bne fg_none
        jsr rd_b
        ldx STATUS
        bne fg_st
        clc
        rts
fg_st:  sta fbyte               ; the end (this byte the last), or an
        inc fend                ;  error
        txa
        and #$BF
        bne fg_err
        lda fbyte
        clc
        rts
fg_err: inc ferr
fg_none:
        lda #0
        sec
        rts

; cgetb: A = the chunk's next byte (the flags its); past its end (crem
; bytes) or the file's: 0, and teof set. X, Y lost. The way of most
; bytes (0.10): crem's low byte not 0, one DEC; CHRIN, STATUS 0
cgetb:  lda crem
        beq @borrow
@dec:   dec crem
        lda fend
        bne @end
        jsr rd_b
        ldx STATUS
        bne @st
        tay
        rts
@borrow:
        lda crem+1              ; crem - 1 over the high bytes; 0: the end
        bne @b1
        lda crem+2
        bne @b2
        lda crem+3
        beq @end
        dec crem+3
@b2:    dec crem+2
@b1:    dec crem+1
        jsr cv_page             ; (256 bytes more of the chunk)
        jmp @dec
@st:    jsr fg_st               ; (the end, or an error)
        bcs @end
        tay
        rts
@end:   lda #1
        sta teof
        lda #0
        rts

; cv_page: 256 bytes of a chunk read (fpos: their count, the bytes before
; a chunk's first 256 not counted); each 4 shown on the status line, as
; the KB read, after LOADING (0.10). A kept
cv_page:
        inc fpos
        bne :+
        inc fpos+1
:       lda fpos
        and #3
        bne activity
        ldx #STA_ROW
        ldy #9                  ; (after " LOADING ")
        jsr at
        lda fpos+1
        lsr a
        sta m1
        lda fpos
        ror a
        lsr m1
        ror a
        ldx m1
        jsr putnum
        lda #<txt_kb
        ldy #>txt_kb
        jsr puts
; activity: the border's colour up one when the preference "activity on
; the border" is set (KEEP_PREFS's KP_ACT: common/prefs.inc's ACTIVITY,
; here before it is included); 0.29, each page read. A lost
activity:
        lda KEEP_PREFS
        and #KP_ACT
        beq @r
        inc VIC_BORDER
@r:     rts

; cvlq: vq = a variable length number (up to 4 bytes) from the chunk;
; more: teof (a broken track). Carry clear: one byte (vq+1-3 0), the
; most deltas; set: longer
cvlq:   jsr cgetb
        bmi @long
        sta vq
        lda #0
        sta vq+1
        sta vq+2
        sta vq+3
        clc
        rts
@long:  and #$7F
        sta vq
        lda #0
        sta vq+1
        sta vq+2
        sta vq+3
        lda #3
        sta vcnt
@more:  jsr cgetb
        sta fbyte
        lda vq+2                ; vq x 128: a byte up, then a bit down
        sta vq+3
        lda vq+1
        sta vq+2
        lda vq
        sta vq+1
        lda #0
        sta vq
        lsr vq+3
        ror vq+2
        ror vq+1
        ror vq
        lda fbyte
        and #$7F
        ora vq
        sta vq
        lda fbyte
        bpl @r
        dec vcnt
        bne @more
        lda #1                  ; a fifth byte: broken
        sta teof
@r:     sec
        rts

; cskip: vq bytes of the chunk read past
cskip:
@l:     lda vq
        ora vq+1
        ora vq+2
        ora vq+3
        beq @r
        lda teof
        bne @r
        jsr cgetb
        ldx #0                  ; vq - 1
:       lda vq,x
        dec vq,x
        tay
        bne @l
        inx
        bne :-
@r:     rts

; cv_track: the chunk (a track) converted at lp; its start in t_beg (at
; ntracks); slen the longer of it and its length in ticks; toolong set
; when MBUF is full. The chunk read to its end
cv_track:
        ldx ntracks
        lda lp
        sta t_beg_lo,x
        lda lp+1
        clc
        adc rl_pg               ; (a long song's pages in the REU before)
        sta t_beg_hi,x
        lda #$FF                ; no channel yet
        sta cur_ch
        lda #0
        sta e_run               ; (put_note: no item, no wait before)
        sta e_lw
        sta e_lw+1
        sta running
        sta tn_len              ; (no name yet)
        sta tn_src
        ldx #3
:       sta wait,x
        sta tick,x
        dex
        bpl :-
@ev:    jsr cvlq                ; the delta
        ldx teof
        bne @end
        bcs @long
        lda vq                  ; one byte: 0 (a chord's), or added
        beq @add0               ;  with the carry carried on
        adc wait                ; (carry clear)
        sta wait
        bcc :+
        inc wait+1
        bne :+
        inc wait+2
        bne :+
        inc wait+3
:       lda vq
        clc
        adc tick
        sta tick
        bcc @add0
        inc tick+1
        bne @add0
        inc tick+2
        bne @add0
        inc tick+3
        jmp @add0
@long:  ldy #4                  ; wait and tick += it, 32 bits (X 0)
        clc
:       lda wait,x
        adc vq,x
        sta wait,x
        inx
        dey
        bne :-
        ldx #0
        ldy #4
        clc
:       lda tick,x
        adc vq,x
        sta tick,x
        inx
        dey
        bne :-
@add0:  jsr cv_event
        lda toolong
        bne @r
        lda teof
        beq @ev
@end:   ldx ntracks             ; nothing in it (a text's, a name's): no
        lda lp                  ;  track (0.36, the user's CHRONO6.MID:
        cmp t_beg_lo,x          ;  18, 9 of them only text)
        bne @put
        lda lp+1
        clc
        adc rl_pg
        cmp t_beg_hi,x
        bne @put
        dec ntracks             ; (cv_chunk adds 1; 0: it reads past the
        jmp skip_chunk          ;  chunk again, which is at its end)
@put:   lda #ESC_END            ; the end, after the waits left
        jsr put_esc
        lda slen                ; the longest so far?
        cmp tick
        lda slen+1
        sbc tick+1
        lda slen+2
        sbc tick+2
        lda slen+3
        sbc tick+3
        bcs :+
        ldx #3
@cp:    lda tick,x
        sta slen,x
        dex
        bpl @cp
:       jmp skip_chunk          ; (the rest of a broken track)
@r:     rts

; cv_name: a track's name (meta type d2, vq bytes) in a type 1 file,
; before the track's first note: its Track Name ($03), else its
; Instrument Name ($04), else its first Text ($01; 0.23, the user: "some
; midi files contain text in tracks, which shows up in sequencers"); not
; empty. Its first NM_LEN letters kept (tname), the rest read past. Lower
; case made upper, what is not a letter a space
cv_name:
        lda tn_len
        bmi @sk                 ; (given to its channel already)
        lda fmt                 ; (type 0: the song's name, not a part's)
        beq @sk
        lda vq+1
        ora vq+2
        ora vq+3
        bne @sk
        lda vq
        beq @sk                 ; (empty: as none)
        ldx d2
        lda tn_rank,x           ; better than the one it has?
        cmp tn_src
        beq @sk
        bcc @sk
        sta tn_src
        lda #0
        sta tn_len
@c:     lda vq
        beq @sk
        ldx tn_len
        cpx #NM_LEN
        bcs @sk
        jsr cgetb
        dec vq
        cmp #$20
        bcc @sp
        cmp #$80
        bcs @sp
        cmp #$60
        bcc :+
        and #$DF
        .byte $2C               ; (skips the space)
@sp:    lda #' '
:       ldx tn_len
        sta tname,x
        inc tn_len
        bne @c
@sk:    jmp cskip
tn_rank: .byte 0, 1, 0, 3, 2    ; meta $00-$04: $03 first, $04, $01

; tn_give: the track's name (tname), if it has one not given yet, to its
; channel cur_ch, if that has none yet; at the first note: names after it
; are not taken
tn_give:
        lda tn_len
        bmi @r
        beq @done
        lda cur_ch
        asl a                   ; x NM_LEN (10)
        sta tl_d
        asl a
        asl a
        adc tl_d
        tax
        lda ch_name,x
        bne @done
        ldy #0
:       lda tname,y
        sta ch_name,x
        inx
        iny
        cpy tn_len
        bcc :-
@done:  lda #$FF
        sta tn_len
@r:     rts

        .segment "CODE"         ; (the events and their writing: in the
                                ;  program, as much as fits below the sprite)

; cv_event: one event converted. Running status for the channel
; messages; sysex and meta events cancel it. The track's end (or a broken
; track): teof
cv_event:
        jsr cgetb
        ldx teof
        bne @r
        cmp #$80
        bcs @status
        ldx running             ; a data byte: the status before
        beq @bad
        sta d1
        stx status
        jmp @chan
@status:
        cmp #$F0
        bcs @sys
        sta status
        sta running
        jsr cgetb
        sta d1
@chan:  lda status
        and #$0F
        sta chan
        lda status
        lsr a
        lsr a
        lsr a
        lsr a
        sec
        sbc #8
        asl a
        tax
        lda cv_acts+1,x
        pha
        lda cv_acts,x
        pha
@r:     rts
@bad:   lda #1                  ; data with no status: broken, the end
        sta teof
        rts
@sys:   ldx #0
        stx running
        cmp #$FF
        beq @meta
        cmp #$F0
        beq @sysex
        cmp #$F7
        bne @bad                ; (F1-F6, F8-FE: not in a file)
@sysex: jsr cvlq
        jmp cskip
@meta:  jsr cgetb               ; its type, its length
        sta d2
        jsr cvlq
        lda teof
        bne @r
        lda d2
        cmp #$2F                ; the end of the track
        beq @bad
        cmp #$05                ; the track's name (the track list: $03,
        bcs :+                  ;  else $04 or $01; cv_name sorts them)
        jmp cv_name
:       cmp #$51
        bne @skip
        lda vq                  ; the tempo: 3 bytes, high first
        cmp #3
        bne @skip
        lda vq+1
        ora vq+2
        ora vq+3
        bne @skip
        jsr cgetb
        sta tp+2
        jsr cgetb
        sta tp+1
        jsr cgetb
        sta tp
        lda tp+2                ; under 512 microseconds: not taken
        bne :+
        lda tp+1
        cmp #2
        bcc @r
:       lda #ESC_TEMPO
        jsr put_esc
        lda tp
        jsr put
        lda tp+1
        jsr put
        lda tp+2
        jmp put
@skip:  jmp cskip

cv_acts:
        .word cv_off-1, cv_on-1, cv_d2-1, cv_ctrl-1
        .word cv_prog-1, cv_d1-1, cv_d2-1

cv_d2:  jsr cgetb               ; An, En: a second data byte, left out
cv_d1:  rts                     ; Dn: one byte only
cv_off: jsr cgetb               ; 8n: note off (the velocity left out)
cv_off2:
        lda d1
        ora #$80
        jmp put_note
cv_on:  jsr cgetb               ; 9n: note on; velocity 0 is off
        beq cv_off2
        lda d1
        and #$7F
        jmp put_note
cv_prog:
        jsr put_chan            ; Cn: the program
        lda #ESC_PROG
        jsr put_esc
        lda d1
        jmp put
cv_ctrl:
        jsr cgetb               ; Bn: CC 0 and 32 (bank select), 120 and
        sta d2                  ;  123 (all notes off); the others left
        lda d1                  ;  out
        ldx #ESC_BMSB
        cmp #0
        beq @v
        ldx #ESC_BLSB
        cmp #32
        beq @v
        cmp #120
        beq @off
        cmp #123
        bne @r
@off:   jsr put_chan
        lda #ESC_OFF
        jmp put_esc
@v:     stx cv_x
        jsr put_chan
        lda cv_x
        jsr put_esc
        lda d2
        jmp put
@r:     rts

; put_chan: the channel escape when chan is not the track's channel now
put_chan:
        lda chan
        cmp cur_ch
        beq @r
        sta cur_ch
        lda #0                  ; (the item before: no more notes)
        sta e_run
        lda #$FF
        jsr put
        lda cur_ch
        jmp put
@r:     rts

        .segment "HICODE"
; put_note: the note byte A, after the wait (and on chan). (0.36) A note
; with no wait joins the item before it when that is one of notes
; alone (RUN_S, RUN_Z); a wait as the one before is not written again
e_hp = ip                       ; the item's first byte
put_note:
        sta nbyte
        ldx chan                ; (the track list: a channel with notes,
        lda ch_used,x           ;  the number of the first track playing
        bne :+                  ;  it, 1-16, as sequencers count: 0.23)
        ldy ntracks
        iny
        tya
        sta ch_used,x
:       txa
        cmp cur_ch
        beq :+
        jsr put_chan
:       jsr tn_give             ; (the track's name: to the channel of its
                                ;  first note; 0.23: names after a program
                                ;  change taken too)
@l:     lda wait+2
        ora wait+3
        bne @fe
        lda wait+1
        cmp #$0E                ; 3584 or more: waits alone first
        bcc @ok
@fe:    jsr put_fe
        jmp @l
@ok:    ora wait
        bne @w
        ldx e_run               ; none: one more note to the item before?
        beq @z                  ;  (0.36; its first byte the next code)
        cpx #RUN_Z-1            ;  (five, or three: full)
        beq @z
        cpx #RUN_END-1
        beq @z
        inx
        cpx #2                  ; (1: a wait of 0, a note)
        bne :+
        ldx #RUN_Z
:       stx e_run
        ldy #0
        txa
        sta (e_hp),y
        bne @nb                 ; (always: a code)
@z:     ldx #1
        lda #0
        beq @hd
@w:     lda wait                ; the wait before, again?
        cmp e_lw
        bne @new
        lda wait+1
        cmp e_lw+1
        bne @new
        lda #RUN_S
        tax
@hd:    stx e_run               ; an item more notes may join
        ldy lp
        sty e_hp
        ldy lp+1
        sty e_hp+1
        jsr put
        jmp @nb
@new:   ldx #0
        stx e_run
        lda wait
        sta e_lw
        ldx wait+1
        stx e_lw+1
        bne @two
        cmp #RUN_S
        bcs @two
        jsr put                 ; D: the wait
        jmp @nb
@two:   txa                     ; $F0 + H, L
        ora #$F0
        jsr put
        lda wait
        jsr put
@nb:    lda #0
        sta wait
        sta wait+1
        lda nbyte
        jmp put

        .segment "CODE"
; put_esc: the escape A after the wait (as waits alone)
put_esc:
        sta nbyte
        lda #0
        sta e_run
@l:     lda wait
        ora wait+1
        ora wait+2
        ora wait+3
        beq :+
        jsr put_fe
        jmp @l
:       lda #$FF
        jsr put
        lda nbyte
        jmp put

        .segment "HICODE"
; no_song: PLAY with nothing loaded: the file named is tried again, so the
; reason it did not load is said again (0.36), else NO FILE
no_song:
        lda flen
        beq :+
        jmp load_file
:       lda #<txt_nofile
        ldy #>txt_nofile
        jmp msg

; put_fe: a wait alone ($FE L H), as much of wait as 16 bits hold
put_fe: lda #0
        sta e_run
        lda #$FE
        jsr put
        lda wait+2
        ora wait+3
        bne @max
        lda wait
        jsr put
        lda wait+1
        jsr put
        lda #0
        sta wait
        sta wait+1
        rts
@max:   lda #$FF                ; 65535
        jsr put
        jsr put
        lda wait                ; wait - 65535
        sec
        sbc #$FF
        sta wait
        lda wait+1
        sbc #$FF
        sta wait+1
        lda wait+2
        sbc #0
        sta wait+2
        lda wait+3
        sbc #0
        sta wait+3
        rts

        .segment "CODE"
; put: A into MBUF at lp; full: MBUF to the REU (put_full), else toolong
; set, nothing written (A kept)
put:    ldy lp+1
        cpy put_end
        bcs @full
        ldy #0
        sta (lp),y
        inc lp
        bne :+
        inc lp+1
:       rts
@full:  jmp put_full

        .segment "HICODE"
; A long song (0.36, the user: "can we support longer song in midiplay with
; reu?"): MBUF full, its bytes go to the cache's bank, from page 1 on, and
; it is filled again; the song is then played from there, a byte at a time
; (getb_r). The bank whole ours: rl_ok. rl_pg: the pages gone before MBUF's
RL_STEP = >(MBUF_END-MBUF)-1    ; MBUF's pages, its last one kept
put_full:
        ldy rl_ok
        beq @no
        ldy put_end             ; (the bank's end)
        cpy #>MBUF_END
        bne @no
        pha
        txa
        pha
        lda rl_pg
        bne :+
        sta rq_page             ; the first: slot 0's head there no more
        sta rq_len+1
        lda #1
        sta rq_len
        lda #$90
        ldx #<rl_pg             ; (a 0)
        ldy #>rl_pg
        jsr rq_dma
:       jsr rl_flush
        ldy #0                  ; its last page the first now: put_note may
:       lda MBUF_END-$100,y     ;  write to the item before
        sta MBUF,y
        iny
        bne :-
        ldx #>MBUF+1
        stx lp+1
        lda e_hp+1
        sec
        sbc #RL_STEP
        sta e_hp+1
        lda rl_pg
        clc
        adc #RL_STEP
        sta rl_pg
        eor #$FF                ; 255 - it: the pages left
        cmp #RL_STEP+1
        bcs :+
        adc #>MBUF
        sta put_end
:       pla
        tax
        pla
        jmp put
@no:    inc toolong
        rts

; rl_flush: MBUF up to lp to the REU at page rl_pg + 1
rl_flush:
        lda lp
        sta rc_lp
        lda lp+1
        sta rc_lp+1
        lda rl_pg
        sta rq_page
        jsr rq_size
        lda #$90
        jmp rq_data

; rl_end: (converted) a long song's rest there too, its tracks' places in
; the bank (from page 1), rl_on its bank + 1
rl_end: lda rl_pg
        beq rl_r
        jsr rl_flush
        ldx ntracks
:       lda t_beg_hi-1,x
        sec
        sbc #>MBUF-1
        sta t_beg_hi-1,x
        dex
        bne :-
rl_here:
        ldx rq_bank
        inx
        stx rl_on
rl_r:   rts

; getb_r: (Y rl_on) A = the byte at rp in the REU
getb_r: dey
        sty REU_BANK
        lda #<gb
        sta REU_C64
        lda #>gb
        sta REU_C64+1
        lda rp
        sta REU_ADDR
        lda rp+1
        sta REU_ADDR+1
        lda #0
        sta REU_LEN+1
        sta REU_ACR
        lda #1
        sta REU_LEN
        lda #$91
        sta REU_CMD
        lda gb
        rts
        .segment "CODE"

; ---------------------------------------------------------------------------
; The cache (0.10, docs/MIDI.md): a file converted is kept in the REU, so
; the next time it comes back in a moment. Only with xdos64 (its
; capabilities, its EBR: the partitions): a partition named MIDIPLAY, else
; the REU's first bank when no partition has it (an REU of 128 KB or
; more). Two slots of RC_SLOT pages in the bank: a head (rc_key ...
; RC_LEN) and MBUF's bytes. A file's key: the drive, the name, the
; header (format, tracks, division) and the first track's length. SHIFT
; (or SHIFT LOCK) held: read from the disk, and kept anew

; rc_look: the first track's head read (crem). Carry set: the file was in
; the REU, and ntracks, t_beg, slen, MBUF and lp are as converted then
rc_look:
        lda #0
        sta rc_on
        sta rc_hit
        sta rc_taken
        sta rc_big
        lda app_xd              ; the core's: a REU, the EBR in its last
        beq @no               ;  bank's last page
        lda app_caps
        and #CM_REU
        beq @no
        lda CAP_REU
        beq @no               ; (64 KB: no bank for us)
        sta rq_bank
        lda #$FF
        sta rq_page
        lda #0                  ; (a page)
        sta rq_len
        lda #1
        sta rq_len+1
        jsr rq_mbuf
        ldx #3                  ; "XEBR"
:       lda MBUF,x
        cmp txt_xebr,x
        bne @no
        dex
        bpl :-
        lda #<(MBUF+16)         ; the partitions: 4 of 16 bytes at 16
        sta cp
        lda #>(MBUF+16)
        sta cp+1
        lda #0
        sta rq_bank             ; (bank 0, unless taken)
        lda #4
        sta rc_n
@p:     ldy #0
        lda (cp),y
        beq @nx                 ; (none)
        ldy #13                 ; its first bank 0: bank 0 taken
        lda (cp),y
        bne :+
        inc rc_taken
:       ldy #8                  ; "MIDIPLAY", 0: ours
@c:     lda (cp),y
        cmp txt_rcpart,y
        bne @nx
        dey
        bpl @c
        ldy #12                 ; from a bank's start, with room for the
        lda (cp),y              ;  slots in that bank
        bne @no
        iny
        lda (cp),y
        sta rq_bank
        ldy #15
        cmp (cp),y
        bcc @all                ; (it goes on into the next bank)
        dey
        lda (cp),y
        cmp #$FF
        beq @all
        cmp #2*RC_SLOT-1
        bcs @on
@no:    clc
        rts
@nx:    lda cp
        clc
        adc #16
        sta cp
        dec rc_n
        bne @p
        lda rc_taken
        bne @no
@all:   inc rl_ok
@on:    inc rc_on
        lda #RC_SIG             ; the key
        sta rc_sig
        ldx #3
:       lda crem,x
        sta rc_crem,x
        dex
        bpl :-
        lda #$FF
        sta rc_slot
        sta rc_empty
        lda #<RC_LEN
        sta rq_len
        lda #0
        sta rq_len+1
        sta rc_s
@s:     ldx rc_s                ; each slot's head
        lda rc_pg,x
        sta rq_page
        jsr rq_mbuf
        ldx rc_s
        lda MBUF+rc_stamp-rc_key
        sta rc_stamps,x
        lda MBUF
        cmp #RC_SIG
        beq :+
        stx rc_empty
        bne @kl                 ; (always)
:       lda MBUF+rl_on-rc_key
        ora rc_big
        sta rc_big
@kl:    ldy #RC_KEYLEN-1
@k:     lda MBUF,y
        cmp rc_key,y
        bne @nk
        dey
        bpl @k
        stx rc_slot             ; this file
@nk:    inc rc_s
        lda rc_s
        cmp #2
        bcc @s
        ldx rc_slot
        bmi @no2                ; not kept
        lda SHFLAG              ; SHIFT: read again
        lsr a
        bcs @no2
        lda rc_pg,x             ; the head: ntracks ... rc_lp
        sta rq_page
        inc rq_page
        lda #$91
        ldx #<rc_key
        ldy #>rc_key
        jsr rq_head
        lda rl_on
        beq :+
        jsr rl_here             ; (a long one: it stays there)
        bne @hit
:       jsr rq_size             ; MBUF's bytes
        lda #$91
        jsr rq_data
        lda rc_lp
        sta lp
        lda rc_lp+1
        sta lp+1
@hit:   inc rc_hit
        sec
        rts
@no2:   clc
        rts

; rc_keep: the file just converted kept in the REU (a slot: its own, an
; empty one, else the one used longer ago); one that came from there gets
; only its head again, with a new stamp (the slot used last kept longest)
rc_keep:
        lda rc_on
        beq @r
        ldx #0                  ; a long song: slot 0, over both
        lda rl_on
        bne @k
        ldx rc_slot             ; its own
        bpl @k
        ldx #0                  ; over a long one
        lda rc_big
        bne @k
        ldx rc_empty            ; an empty one
        bpl @k
        ldx #0                  ; the older (stamps: one byte, wrapping)
        lda rc_stamps
        sec
        sbc rc_stamps+1
        bmi @k
        inx
@k:     txa                     ; the stamp: the other's + 1
        eor #1
        tay
        lda rc_stamps,y
        clc
        adc #1
        sta rc_stamp
        lda rc_pg,x
        sta rq_page
        lda rc_hit
        ora rl_on               ; (its bytes there already)
        bne @hd
        lda lp
        sta rc_lp
        lda lp+1
        sta rc_lp+1
        jsr rq_size
        lda #$90
        jsr rq_data
        dec rq_page
@hd:    lda #<RC_LEN
        sta rq_len
        lda #0
        sta rq_len+1
        lda #$90
        ldx #<rc_key
        ldy #>rc_key
        jmp rq_dma
@r:     rts

; rq_size: rq_len = rc_lp - MBUF; rq_page + 1 (the data after the head)
rq_size:
        lda rc_lp
        sec
        sbc #<MBUF              ; (0.28: MBUF not a page)
        sta rq_len
        lda rc_lp+1
        sbc #>MBUF
        sta rq_len+1
        inc rq_page
        rts

; rq_mbuf: rq_len bytes from the REU (rq_bank, rq_page) to MBUF
rq_mbuf:
        lda #$91
rq_data:
        ldx #<MBUF
        ldy #>MBUF
; rq_dma: the REU's command A ($90 C64 -> REU, $91 REU -> C64), the C64's
; X/Y, the REU's rq_bank and rq_page, rq_len bytes (rq_head: rq_page - 1)
rq_dma: stx REU_C64
        sty REU_C64+1
        ldx #0
        stx REU_ADDR
        stx REU_ACR
        ldx rq_page
        stx REU_ADDR+1
        ldx rq_bank
        stx REU_BANK
        ldx rq_len
        stx REU_LEN
        ldx rq_len+1
        stx REU_LEN+1
        sta REU_CMD
        rts
rq_head:
        dec rq_page
        jmp rq_dma

; ---------------------------------------------------------------------------
; Arithmetic (the main loop's)

.if MP_VIS
        .segment "VISOV"        ; (0.30: the overlay, below: BARS' and
                                ;  SPARKS' frames, the drawing's helpers)
; BARS: a bar a channel (2 columns, from column 4), up to the top at its
; note on, falling a row every second frame (drawn then only: half the
; time)
bars_fr:                        ; each bar a row lower
        lda #0
        sta vcol
        ldx #15
@f:     lda lev,x
        beq :+
        dec lev,x
        jsr bar_put
:       dex
        bpl @f
        rts

; SPARKS: a note on throws 2 sparks up from its pitch (the column), in
; its channel's colour; they fall back and fade (* then .)
spk_on: lda #2
        sta vf_t
@s:     ldx #NSPK-1             ; a free one
:       lda sl,x
        beq @f
        dex
        bpl :-
        rts
@f:     lda #34                 ; its life, in frames
        sta sl,x
        lda vf_k                ; x in half columns: the pitch
        sec
        sbc #22
        bcs :+
        lda #0
:       cmp #74
        bcc :+
        lda #74
:       sta sx,x
        lda #VS_N*8-1           ; y in eighths of a row: the bottom
        sta sy,x
        jsr vrnd                ; up 10-17 eighths a frame, sideways -1..1
        and #7
        ora #8
        adc #2
        eor #$FF
        sta sdy,x
        jsr vrnd
        and #3
        sbc #1
        bpl :+
        lda #$FF
:       sta sdx,x
        lda vcol
        sta sc,x
        dec vf_t
        bne @s
        rts
spk_fr: ldx #NSPK-1
@s:     lda sl,x
        beq @n
        stx vf_x
        jsr spk_at              ; the old place cleared
        lda #CH_LIT
        sta (dp),y
        ldx vf_x
        dec sl,x
        beq @n
        lda sx,x                ; moved
        clc
        adc sdx,x
        cmp #76
        bcs @x
        sta sx,x
        lda sy,x
        clc
        adc sdy,x
        cmp #VS_N*8
        bcs @x
        sta sy,x
        inc sdy,x               ; (falling)
        lda sc,x
        sta vcol
        jsr spk_at
        lda #'*'
        ldx vf_x
        ldy sl,x
        cpy #12
        bcs :+
        lda #'.'
:       ldy vf_t
        jsr vput
        ldx vf_x
        jmp @n
@x:     lda #0
        sta sl,x
@n:     dex
        bpl @s
        rts
spk_at: lda sy,x                ; dp/lp its row, Y (and vf_t) its column
        lsr a
        lsr a
        lsr a
        pha
        lda sx,x
        lsr a
        clc
        adc #1
        sta vf_t
        pla
        tax
        jsr vrow
        ldy vf_t
        rts

vrnd:   lda vseed               ; (x 5 + 1 + the raster)
        asl a
        asl a
        adc vseed
        adc VIC_RASTER
        sta vseed
        rts

; vrow: dp the screen's row X, lp its colours
vrow:   lda row_lo,x
        sta dp
        sta lp
        lda row_hi,x
        sta dp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta lp+1
        rts

; vput: A at column Y of dp's row, in vcol
vput:   sta (dp),y
        pha
        lda vcol
        sta (lp),y
        pla
        rts

; The staff (docs/MIDI.md: The staff; the user: "these staff images are
; cool! you should put them into midiplay as well, instead of oscilloscopes"):
; common/staff.inc in sprites 4-6 at the right of the information (rows
; 3-10, columns 35-37). Its notes: the voices held, without layers and
; drums. The main loop's (staff_tick from draw_all), in the overlay
ST_COL   = 35
ST_ROW   = R_FILE
ST_SN    = 4                    ; sprites 4-6 (the pointer: 7)
ST_SPR   = st_spr
st_buf   = FB_BUF               ; (256: the picture as it is made; fb_get's
                                ;  block, loading: never at once)
.define ST_CODE "VISOV"
.define ST_CODE2 "VISOV"
.define ST_RODATA "VISOV"
.define ST_BSS "OVVARS"
        .pushseg
        .include "staff.inc"
        .segment "VISOV"
; staff_on: (draw_screen) the staff shown, the voices' rows drawn again
staff_on:
        ldx #INSTR_NV-1
        lda #0
:       sta dv_ok,x
        dex
        bpl :-
        ldx #127                ; the chord: none heard yet
:       sta hn_t,x
        dex
        bpl :-
        sta hn_keep
        stx hn_c                ; ($FF: none)
        stx hn_s
        ldx #R_LAYS
        ldy #1
        jsr at
        lda #<txt_l_chord
        ldy #>txt_l_chord
        jsr puts
        jmp st_on

; hn_tick: (docs/MIDI.md, The chord; the user: "can we make playmidi show
; the harmony currently being played (chord name)?") every fourth frame:
; the name of what is heard: the notes held and those begun since the last
; time, when they make a chord of ours; else with the ones of the last beat
; or so (a broken chord). Twice the same: shown; none for two beats: away.
; The notes come from note_on (hn_t, a count each), so those without a
; voice too; no drums, no muted channels
HN_COL  = VAL_COL
HN_W    = 12                    ; C#MINMAJ7/G#
hn_tick:
        lda frame
        sec
        sbc hn_fr
        cmp #4
        bcs :+
        rts
:       lda frame
        sta hn_fr
        ldx tempo+2             ; a beat: tempo / 65536 of these times (66
        inx                     ;  ms for 67 or 80), 3 to 16
        cpx #3
        bcs :+
        ldx #3
:       cpx #16
        bcc :+
        ldx #16
:       stx hn_win
        ldx vlast               ; the notes held stay
:       ldy st_v,x
        bmi :+
        lda hn_win
        ora #$80
        sta hn_t,y
:       dex
        bpl :--
        lda hn_win
        jsr hn_try
        bcc @got
        lda #1
        jsr hn_try
        bcc @got
        lda hn_keep             ; no chord: the last one a while
        beq @dec
        dec hn_keep
        bne @dec
        jsr hn_blank
        ldx #$FF
        stx hn_s
        bne @dec
@got:   ldy #0                  ; as the last time?
        ldx #2
:       lda crd_bass,x
        cmp hn_c,x
        beq :+
        sta hn_c,x
        iny
:       dex
        bpl :--
        tya
        bne @dec
        lda hn_win
        asl a
        sta hn_keep
        ldx #2                  ; not the one shown: it is now
:       lda hn_c,x
        cmp hn_s,x
        bne @new
        dex
        bpl :-
        bmi @dec
@new:   jsr hn_show
@dec:   ldx #127                ; the notes a time older
:       lda hn_t,x
        and #$7F
        beq :+
        dec hn_t,x
:       dex
        bpl :--
        rts

; hn_try: the chord of the notes counted A or more: carry clear: crd_
hn_try: sta hn_th
        jsr crd_clear
        ldx #127
:       lda hn_t,x
        and #$7F
        cmp hn_th
        bcc :+
        txa
        jsr crd_add
:       dex
        bpl :--
        jmp crd_find

hn_blank:
        jsr hn_at
        lda #CH_BLOCK
        ldy #HN_W-1
:       sta (dp),y
        dey
        bpl :-
        rts
hn_at:  ldx #R_LAYS
        ldy #HN_COL
        jmp at

hn_show:
        jsr hn_blank
        ldx #2
:       lda hn_c,x
        sta hn_s,x
        dex
        bpl :-
        lda crd_root
        jsr @note
        ldx crd_type
        lda crd_txt_lo,x
        ldy crd_txt_hi,x
        jsr puts
        lda crd_bass
        cmp crd_root
        beq @r
        lda #'/'
        jsr putc
        lda crd_bass
@note:  asl a
        tay
        lda txt_notes,y
        jsr putc
        lda txt_notes+1,y
        cmp #'#'
        bne @r
        jmp putc
@r:     rts
        .assert crd_root = crd_bass+1 .and crd_type = crd_bass+2, error, "hn_c"
txt_l_chord: .byte "CHORD", 0
CRD_OV = 1
CRD_UPPER = 1
        .include "chordname.inc"

; staff_tick: once a frame: which note each voice plays ($FF none); not as
; the last time: the staff again
staff_tick:
        ldx vlast
@v:     lda v_state,x
        cmp #1
        bne @no
        lda v_lay,x
        ora v_drum,x
        bne @no
        ldy v_ch,x
        cpy #9
        beq @no
        lda v_key,x
        bpl :+
@no:    lda #$FF
:       cmp st_v,x
        beq :+
        sta st_v,x
        inc st_chg
:       dex
        bpl @v
        lda st_chg
        beq @r
        ldx #127                ; the notes held: bit 7 of hn_t's
:       asl hn_t,x              ; (the IRQ writes there too)
        lsr hn_t,x
        dex
        bpl :-
        ldx vlast
:       ldy st_v,x
        bmi :+
        lda hn_win
        ora #$80
        sta hn_t,y
:       dex
        bpl :--
        jmp staff
@r:     rts

st_has: ldx st_n                ; (staff.inc)
        lda hn_t,x
        and #$80
        rts
        .segment "BSS"
hn_t:   .res 128                ; each note: held (bit 7), the chord's times left
hn_win: .res 1                  ;  a beat of them
hn_th:  .res 1
hn_fr:  .res 1
hn_keep: .res 1
hn_c:   .res 3                  ; bass, root, type: found last
hn_s:   .res 3                  ;  shown
st_v:   .res INSTR_NV
        .popseg

; dv_next: (draw_voices, 0.31) the next voice whose row changed: X;
; carry set: none. A row's sum: its state, note, channel, instrument,
; layer and chain step, each turned a bit further (one of them changed:
; the sum too)
dv_next:
        ldy nvoices
@n:     ldx dv_i
        inx
        cpx nvoices
        bcc :+
        ldx #0
:       stx dv_i
        lda v_ins,x
        cmp #$80
        rol a
        eor v_key,x
        cmp #$80
        rol a
        eor v_ch,x
        cmp #$80
        rol a
        eor v_state,x
        cmp #$80
        rol a
        eor v_lay,x
        cmp #$80
        rol a
        eor v_cs,x
        cmp dv_h,x
        sta dv_h,x              ; (kept: as drawn)
        bne @ch
        lda dv_ok,x
        beq @ch
        dey
        bne @n
        sec
        rts
@ch:    lda #1
        sta dv_ok,x
        clc
        rts
        .pushseg
        .segment "OVVARS"
dv_i:   .res 1
        .popseg

        .segment "STAFF"        ; (midiplay.cfg: $3F00-$3FBF, below the
st_spr: .res 192                ;  pointer's) the three sprites

; ---------------------------------------------------------------------------
; The overlay (0.29, 0.30): the visualizers and the staff (VISOV) run at
; $C200, over the chooser's variables, their variables after them
; (OVVARS). The program loads them past the tables (over the variables and
; MBUF, both empty then): ov_put (the start) puts them at their place.
; While the chooser runs they wait under the I/O (FBLINE's keep, $D000:
; not in use then): ov_save before it, ov_back after (choose)
OV_KEEP  = $D000
OV_RAM   = $34                  ; (R6510: all RAM)
        .import __VISOV_LOAD__, __VISOV_RUN__, __VISOV_SIZE__
        .import __OVVARS_RUN__, __OVVARS_SIZE__
OV_END   = __OVVARS_RUN__ + __OVVARS_SIZE__
OV_N     = (OV_END - __VISOV_RUN__ + 15) / 16   ; 16-byte pieces
        .assert OV_END <= dname, lderror, "the overlay runs into the chooser's live variables"
        .assert OV_END - __VISOV_RUN__ <= $0B00, lderror, "the overlay: more than FBLINE's keep"
        .assert __OVVARS_RUN__ = __VISOV_RUN__ + __VISOV_SIZE__, lderror, "OVVARS: right after VISOV"
        .segment "CODE"
staff_off:                      ; the staff's sprites off
        lda #<~ST_BITS
        and VIC_SPREN
        sta VIC_SPREN
        rts
ov_save:
        jsr staff_off
        ldx #3
        .byte $2C               ; (BIT: past the LDX)
ov_back:
        ldx #7
        ldy #3
:       lda ov_ad,x             ; cp from, dp to
        sta cp,y
        dex
        dey
        bpl :-
        ldx #<OV_N               ; (at most 176: asserted)
        iny
@p:     php                     ; 16 bytes with the interrupts off, the
        sei                     ;  RAM under the I/O in
        lda R6510
        pha
        lda #OV_RAM
        sta R6510
:       lda (cp),y
        sta (dp),y
        iny
        tya
        and #15
        bne :-
        pla
        sta R6510
        plp
        tya
        bne :+
        inc cp+1
        inc dp+1
:       dex
        bne @p
        rts
ov_ad:  .word __VISOV_RUN__, OV_KEEP, OV_KEEP, __VISOV_RUN__

        .segment "OVINIT"       ; (run where it is loaded, once: the
ov_put: ldx #>(__VISOV_SIZE__+255)      ;  variables' place after)
        ldy #0
@p:     lda __VISOV_LOAD__,y
@d:     sta __VISOV_RUN__,y
        iny
        bne @p
        inc @p+2
        inc @d+2
        dex
        bne @p
        rts
        .segment "CODE"

.endif

; (0.33: chosen_name and halt here, after play_frame: its tick loop and
; its tracks' loop each in a page, as before, no branch a page off)
; chosen_name: the chooser's answer as fname (CH_STAY: a name, 16 at most)
chosen_name:
        ldx ch_olen
        stx flen
:       dex
        bmi :+
        lda ch_out,x
        sta fname,x
        jmp :-
:       lda ch_drive
        sta drive
        rts

; halt: playing stopped, the gates off (before the chooser, a load)
halt:   sei
        lda #0
        sta playing
        jsr gates_off
        cli
        rts

; acc_add: acc += 4 bytes at tpq8 + X (0: tpq8, 1 us more; fstep - tpq8)
acc_add:
        ldy #0
        clc
:       lda tpq8,x
        adc acc,y
        sta acc,y
        inx
        iny
        tya                     ; (EOR: the carry kept)
        eor #4
        bne :-
        rts

; nt_conv: (0.27) on NTSC the note table (PAL's) made NTSC's: each x
; 985248 / 1022727 (63134 / 65536), rounded: the same or one step off
        ov_init_seg             ; (0.33: once, at the start)
nt_conv:
        lda ntsc
        beq @r
        ldy #127
:       lda nt_pal_lo,y
        sta m1
        lda nt_pal_hi,y
        sta m1+1
        lda #<63134
        sta m2
        lda #>63134
        sta m2+1
        sty pf_y
        jsr mul16
        ldy pf_y
        lda prod+1
        asl a
        lda prod+2
        adc #0
        sta nt_pal_lo,y
        lda prod+3
        adc #0
        sta nt_pal_hi,y
        dey
        bpl :-
@r:     rts
        ov_init_end

; mul16: prod (32 bits) = m1 x m2 (16 bits each; m2 is lost)
mul16:  lda #0
        sta prod+2
        sta prod+3
        ldx #16
@l:     lsr m2+1
        ror m2
        bcc :+
        lda prod+2
        clc
        adc m1
        sta prod+2
        lda prod+3
        adc m1+1
        sta prod+3
:       ror prod+3
        ror prod+2
        ror prod+1
        ror prod
        dex
        bne @l
        rts

; div32: quot (32 bits, the dividend) / dvs (24 bits) -> quot, rem
div32:  lda #0
        sta rem
        sta rem+1
        sta rem+2
        sta rem+3
        ldx #32
@l:     asl quot
        rol quot+1
        rol quot+2
        rol quot+3
        rol rem
        rol rem+1
        rol rem+2
        rol rem+3
        lda rem
        sec
        sbc dvs
        tay
        lda rem+1
        sbc dvs+1
        sta dt
        lda rem+2
        sbc dvs+2
        sta dt+1
        lda rem+3
        sbc #0
        bcc :+
        sta rem+3
        lda dt+1
        sta rem+2
        lda dt
        sta rem+1
        sty rem
        inc quot
:       dex
        bne @l
        rts

; ---------------------------------------------------------------------------
; The screen

; draw_screen: the paper, the title bar, the buttons, the labels, the
; keyboard
; scr_fill: every cell CH_BLOCK, in the colour Y
scr_fill:
        ldx #0
:       lda #CH_BLOCK
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2E8,x
        tya
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2E8,x
        inx
        bne :-
        rts

draw_screen:
.if MP_VIS
        lda vis                 ; (0.35) a visualizer: all of it
        beq :+
        jmp vis_init
:       lda #COL_INK            ; (black while one was on)
        sta VIC_BG0
.endif
        ldy #COL_PAPER
        jsr scr_fill
        lda #COL_FRAME
        sta VIC_BORDER
        sta border_back+1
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
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        ldx #39                 ; the status line
        lda #COL_BTN
:       sta COLRAM+STA_ROW*40,x
        dex
        bpl :-
        jsr draw_bar
        jsr draw_pp
        jsr draw_tabs
.if MP_VIS
        jsr staff_off           ; (the staff in VOICES only)
.endif
        lda view                ; the tab: the track list, or the voices
        beq :+
        jsr tl_screen
        jmp @msg
:       ldx #NLABELS-1          ; the labels
@lab:   stx lab_i
        lda lab_lo,x
        sta lab_p
        lda lab_hi,x
        sta lab_p+1
        lda lab_row,x
        tax
        ldy #1
        jsr at
        lda lab_p
        ldy lab_p+1
        jsr puts
        ldx lab_i
        dex
        bpl @lab
        lda nchips              ; (0.36) more than two SIDs: in columns
        cmp #3
        bcc :+
        jsr dv_head
        jmp :++
:       .repeat 6, i            ; the voices' numbers, in their colours
        .if i = 3
        lda vlast
        cmp #5
        bcc :+
        .endif
        lda #('1'+i) | $80
        sta SCREEN+(R_VOICE+i)*40+1
        lda v_lit_col+i
        sta COLRAM+(R_VOICE+i)*40+1
        .endrep
:       jsr draw_sids
        jsr draw_info
        jsr draw_lib
        jsr kb_draw
.if MP_VIS
        jsr staff_on
.endif
@msg:   inc tempo_new
        lda msg_len             ; the message again
        beq :+
        jsr msg_draw
:       rts

NLABELS = 7
lab_row: .byte R_FILE, R_INFO, R_TEMPO, R_TIME, R_LIB, R_SIDS, R_VHEAD
lab_lo:  .byte <txt_l_file, <txt_l_info, <txt_l_tempo, <txt_l_time, <txt_l_lib, <txt_l_sids, <txt_l_voices
lab_hi:  .byte >txt_l_file, >txt_l_info, >txt_l_tempo, >txt_l_time, >txt_l_lib, >txt_l_sids, >txt_l_voices

; draw_play: what changes while playing: the tempo, the time, the bar,
; the voices, the keyboard
draw_play:
        lda view                ; the track list's tab
        beq :+
        jmp draw_tracks
:       lda tempo_new           ; the tempo: 60000000 / tempo, rounded
        beq @time
.if MP_VIS
        ldx #0                  ; (0.31: the time and the bar again too)
        stx tempo_new
        dex
        stx dp_secs
.else
        lda #0
        sta tempo_new
.endif
        jsr draw_ctl            ; (0.33: SPEED, VOL; the row cleared)
        lda loaded
        beq @time
        sei
        lda tempo
        sta dvs
        lda tempo+1
        sta dvs+1
        lda tempo+2
        sta dvs+2
        cli
        lsr a                   ; + tempo / 2
        sta quot+2
        lda dvs+1
        ror a
        sta quot+1
        lda dvs
        ror a
        clc
        adc #<60000000
        sta quot
        lda quot+1
        adc #>60000000
        sta quot+1
        lda quot+2
        adc #^60000000
        sta quot+2
        lda #0
        adc #<(60000000 >> 24)
        sta quot+3
        jsr div32
        lda quot
        ldx quot+1
        jsr putnum
        lda #<txt_bpm
        ldy #>txt_bpm
        jsr puts
@time:
.if MP_VIS
        lda secs                ; (0.31) the time, the bar: only when a
        cmp dp_secs             ;  second has gone (their sums cost the
        bne :+                  ;  main loop a frame)
        jmp @vo
:       sta dp_secs
.endif
        ldx #R_TIME             ; the time: mm:ss
        ldy #VAL_COL
        jsr at
        sei
        lda secs
        sta quot
        lda secs+1
        sta quot+1
        cli
        lda #0
        sta quot+2
        sta quot+3
        sta dvs+1
        sta dvs+2
        lda #60
        sta dvs
        jsr div32
        lda quot
        jsr put2
        lda #':'
        jsr putc
        lda rem
        jsr put2
        lda ncut                ; notes cut short (out of voices), if any
        ora ncut+1
        beq :+
        lda #<txt_cut
        ldy #>txt_cut
        jsr puts
        sei
        lda ncut
        ldx ncut+1
        cli
        jsr putnum
:       ldx #R_LAYS             ; layers dropped, if any
.if MP_VIS
        ldy #LAYS_COL
.else
        ldy #1
.endif
        jsr at
        sei
        lda ldrop
        ldx ldrop+1
        cli
        sta quot
        stx quot+1
        ora quot+1
        bne :+
.if MP_VIS
        ldy #12                 ; (the chord's name before it)
.else
        ldy #38
.endif
        lda #CH_BLOCK
@cl:    sta (dp),y
        dey
        bpl @cl
        bmi @lay
:
.if .not MP_VIS
        lda #<txt_l_lays
        ldy #>txt_l_lays
        jsr puts
        ldx #R_LAYS
        ldy #VAL_COL
        jsr at
.endif
        lda quot
        ldx quot+1
        jsr putnum
        lda #<txt_lays
        ldy #>txt_lays
        jsr puts
@lay:   jsr draw_prog
@vo:
        jsr draw_voices
        jmp kb_update

; Seeking (0.36; the user: "can we also add seeking to playmidi, for example
; when clicking on a progress bar"; docs/MIDI.md): k_seek: to the middle of
; the bar's cell sk_c (the first: the start). From the start again with the
; clock (now) already there: every track plays its events up to it at once,
; the notes left out (note_on and note_off an RTS meanwhile), so programs,
; banks and the tempo are right. The time: the ticks at each tempo, summed
; (sk_add) as ticks x tempo / 256; / TPQ / 3906 the seconds
        .pushseg
.if MP_VIS
        .segment "VISOV"
.else
        .segment "HICODE"
.endif
wh_bar:                         ; (wh_ctl's: the wheel on the bar)
        lda mc_col
        sec
        sbc #PROG_COL
        cmp #PROG_W
        bcs @no
        lda #':'
        bit wheel
        bpl :+
        lda #';'
:       sec
        rts
@no:    clc
        rts
k_sback:
        ldx sk_p                ; : and ; a cell back, on
        dex
        bpl sk_to
sk_no:  jmp loop
k_son:  ldx sk_p
        inx
        cpx #PROG_W
        bcs sk_no
sk_to:  lda view                ; (the bar is VOICES')
        bne sk_no
        stx sk_c
k_seek: lda loaded
        beq sk_no
        ldx #15                 ; (sk_sum, sk_l, sk_d, sk_e)
        lda #0
        sta dvs+1
        sta dvs+2
:       sta sk_sum,x
        dex
        bpl :-
        ldx #3
:       sta quot,x
        dex
        bpl :-
        lda sk_c                ; the length x (2 x the cell + 1) / 2 x W
        beq @at
        asl a
        ora #1
        tay
@m:     clc
        ldx #0
:       lda quot,x
        adc slen,x
        sta quot,x
        inx
        txa
        eor #4
        bne :-
        dey
        bne @m
        lda #2*PROG_W
        sta dvs
        jsr div32
@at:    lda playing
        pha
        ldx #3
:       lda quot,x
        pha
        dex
        bpl :-
        jsr halt
        jsr rewind
        ldx #0
:       pla
        sta now,x
        inx
        cpx #4
        bcc :-
        lda note_on
        pha
        lda note_off
        pha
        lda #$60                ; RTS
        sta note_on
        sta note_off
        jsr pf_trks
        pla
        sta note_off
        pla
        sta note_on
        ldx #3
:       lda now,x
        sta sk_d,x
        dex
        bpl :-
        jsr sk_add2
        ldx #3
:       lda sk_sum,x
        sta quot,x
        dex
        bpl :-
        lda tpq
        ldx tpq+1
        jsr sk_div
        lda #<3906
        ldx #>3906
        jsr sk_div
        lda quot
        sta secs
        lda quot+1
        sta secs+1
        lda rem
        sta tus+1
        lda rem+1
        sta tus+2
        pla                     ; on, if it played
        beq sk_r
        lda ended
        bne sk_r
        inc playing
sk_r:   jmp loop
sk_div: sta dvs
        stx dvs+1
        lda #0
        sta dvs+2
        jmp div32

        .segment "BSS"
sk_sum:    .res 4               ; (k_seek) the time so far
sk_l:      .res 4               ; the tick it is up to; the next; between
sk_d:      .res 4
sk_e:      .res 4
sk_c:      .res 1               ; the bar's cell to go to
sk_p:      .res 1               ;  and the one now
        .segment "HICODE"
; sk_add: a tempo event of track trk: the time up to it
sk_add: ldx trk
        lda t_n0,x
        sta sk_d
        lda t_n1,x
        sta sk_d+1
        lda t_n2,x
        sta sk_d+2
        lda t_n3,x
        sta sk_d+3
sk_add2:                        ; up to tick sk_d, from sk_l
        ldy #4
        ldx #0
        sec
:       lda sk_d,x
        sbc sk_l,x
        sta sk_e,x
        inx
        dey
        bne :-
        bcc @r                  ; (an earlier one, of another track)
        ldx #3
:       lda sk_d,x
        sta sk_l,x
        dex
        bpl :-
        lda sk_e
        ldx sk_e+1
        jsr @mul
        ldx #0
        ldy #4
        jsr @sum
        lda sk_e+2
        ldx sk_e+3
        jsr @mul
        lda prod+1              ; (x 65536)
        sta prod+3
        lda prod
        sta prod+2
        ldx #2
        ldy #2
@sum:   clc
:       lda sk_sum,x
        adc prod,x
        sta sk_sum,x
        inx
        dey
        bne :-
@r:     rts
@mul:   sta m1
        stx m1+1
        lda tempo+1
        sta m2
        lda tempo+2
        sta m2+1
        jmp mul16
        .popseg

; draw_prog: the bar: now x PROG_W / slen cells full (both made 16 bits)
draw_prog:
        lda #0
        sta quot
        lda loaded
        bne :+
        jmp @draw
:
        sei
        ldx #3
:       lda now,x
        sta prod,x
        lda slen,x
        sta rem,x
        dex
        bpl :-
        cli
@sh:    lda rem+2               ; the length under 65536: both halved
        ora rem+3
        beq :+
        lsr rem+3
        ror rem+2
        ror rem+1
        ror rem
        lsr prod+3
        ror prod+2
        ror prod+1
        ror prod
        jmp @sh
:       lda rem
        ora rem+1
        bne :+
        jmp @draw
:
        lda prod+2              ; past the end: full
        ora prod+3
        bne @full
        lda prod
        cmp rem
        lda prod+1
        sbc rem+1
        bcs @full
        lda prod
        sta m1
        lda prod+1
        sta m1+1
        lda rem
        sta dvs
        lda rem+1
        sta dvs+1
        lda #0
        sta dvs+2
        lda #PROG_W
        sta m2
        lda #0
        sta m2+1
        jsr mul16
        ldx #3
:       lda prod,x
        sta quot,x
        dex
        bpl :-
        jsr div32
        jmp @draw
@full:  lda #PROG_W
        sta quot
@draw:  lda quot
        sta sk_p
        ldx #R_PROG
        ldy #PROG_COL
        jsr at
        ldy #0
:       lda #CH_SB_TRACK
        cpy quot
        bcs :+
        lda #CH_SB_THUMB
:       sta (dp),y
        iny
        cpy #PROG_W
        bcc :--
        rts

; draw_voices: a row each: the voice, its note, its channel, its state,
; its instrument's name
draw_voices:
.if MP_VIS
        lda nchips              ; (0.36) more than two SIDs: three a frame
        cmp #3
        bcc :++
        lda #3
        sta dv_k
:       jsr dv_next
        bcs dv_r
        jsr dv_more
        dec dv_k
        bne :-
dv_r:   rts
:
        jsr dv_next             ; (0.31: a row a frame, one that changed:
        bcc @v                  ;  three or six cost the main
        rts                     ;  loop frames)
.else
        ldx #0
.endif
@v:     stx vi
.if !MP_VIS
        lda nchips
        cmp #3
        bcc :+
        jsr dv_more
        jmp @nn
:
.endif
        txa
        clc
        adc #R_VOICE
        tax
        ldy #3
        jsr at
        ldx vi
        lda v_state,x
        bne @note
        lda #<txt_vnone
        ldy #>txt_vnone
        jsr puts
        jmp @state
@note:  jsr dv_note
        lda #CH_BLOCK
        jsr putc
        jsr putc
        ldx vi
        lda v_ch,x              ; the channel, 1-16
        clc
        adc #1
        jsr put2
        lda #CH_BLOCK
        jsr putc
@state: ldx vi
        lda v_state,x
        asl a
        asl a
        adc #<txt_states
        ldy #>txt_states
        bcc :+
        iny
:       jsr puts4
        lda #CH_BLOCK
        jsr putc
        jsr putc
        ldx vi                  ; the instrument's name
        lda v_state,x
        bne :+
        lda #<txt_blank16
        ldy #>txt_blank16
        jsr puts
        jmp @nx
:       lda v_ins,x
        jsr put_iname
@nx:    lda #CH_BLOCK           ; a layer: Ln, n the note's voice
        jsr putc
        ldx vi
        lda v_state,x
        beq :+
        lda v_lay,x
        beq :+
        lda #<txt_layer
        ldy #>txt_layer
        jsr puts
        ldx vi
        lda v_lay,x
        ora #'0'
        jsr putc
        jmp @nv
:       lda #<(txt_blank16+14)
        ldy #>(txt_blank16+14)
        jsr puts
@nv:    lda #CH_BLOCK
        jsr putc
        ldx vi                  ; a chain's step reached: >1, >2 (0.09)
        lda v_state,x
        beq @nc
        lda v_cs,x
        beq @nc
        lda #'>'
        jsr putc
        ldx vi
        lda v_cs,x
        ora #'0'
        jsr putc
        jmp @nn
@nc:    lda #CH_BLOCK
        jsr putc
        jsr putc
@nn:
.if MP_VIS
        rts
.else
        ldx vi
        inx
        cpx nvoices
        bcs :+
        jmp @v
:       rts
.endif

        .segment "HICODE"       ; (0.36)
; dv_note: voice X's note: C-4, F#3 (60 is C-4)
dv_note:
        lda v_key,x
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
        jmp putc
:       lda #'-'
        jmp putc
; vnum: voice A's number: 1-9, A-O
vnum:   clc
        adc #'1'
        cmp #'1'+9
        bcc :+
        adc #'A'-'1'-9-1        ; (carry set)
:       rts
; dv_head: (draw_screen) more than two SIDs: the columns' heads, over the
; one of six rows
dv_head:
        ldx #R_VHEAD
        ldy #1
        jsr at
        ldy #26
:       lda #CH_BLOCK
        jsr putc
        dey
        bne :-
        sty dv_k                ; (the column's first voice)
        iny
@c:     sty tmp
        ldx #R_VHEAD
        jsr at
        lda #<txt_l_vmore
        ldy #>txt_l_vmore
        jsr puts
        lda tmp
        clc
        adc dv_w
        tay
        lda dv_k
        adc #6
        sta dv_k
        cmp nvoices
        bcc @c
        rts
; dv_more: (more than two SIDs) voice X in its column, six a column: its
; number in its colour, its note (held: lit), its channel; in two columns
; its sound too (9 letters)
dv_more:
        stx vi
        lda #COL_PAPER
        ldy v_state,x
        dey
        bne :+
        lda #COL_ON
:       sta dv_c
        txa
        ldy #1
:       cmp #6
        bcc :+
        sbc #6
        pha
        tya
        clc
        adc dv_w
        tay
        pla
        bcc :-
:       adc #R_VOICE            ; (carry clear)
        tax
        jsr at_lp
        ldy dv_w
        dey
        dey
        dey
        lda dv_c
:       sta (lp),y
        dey
        bne :-
        ldx vi                  ; (the number: X)
        lda v_lit_col,x
        sta (lp),y
        txa
        jsr vnum
        jsr putc
        lda #CH_BLOCK
        jsr putc
        ldx vi
        lda v_state,x
        beq @free
        jsr dv_note
        lda #CH_BLOCK
        jsr putc
        ldx vi
        lda v_ch,x
        clc
        adc #1
        jsr put2
        lda dv_w
        cmp #20
        bcc @r
        lda #CH_BLOCK
        jsr putc
        ldx vi
        lda v_ins,x
        ldy #9
        jmp put_in
@free:  ldy dv_w                ; (blank: 6 cells, or 16)
        dey
        dey
        dey
        dey
        sty dv_c
:       lda #CH_BLOCK
        jsr putc
        dec dv_c
        bne :-
@r:     rts
        .segment "CODE"

; put_iname: the name of instrument A, 16 cells; put_in: Y cells
put_iname:
        ldy #NM_LMAX
put_in: jmp nm_show

; puts4: 4 characters at A/Y
puts4:  sta cp
        sty cp+1
        ldy #0
:       lda (cp),y
        jsr putc
        iny
        cpy #4
        bcc :-
        rts

; ---------------------------------------------------------------------------
; The keyboard: 38 white keys, C2-E7, a column each, rows KB_ROW to +2.
; The black keys in the top two rows, in the right half of the cell of
; the white key below them (CH_HALF_INK_R: the white key's top the left
; half). A held note lights its key in its voice's colour: a white key
; its cells' paper, a black key the right half of its cells
; (CH_HALF_INK_L, the left half then ink).

; kb_draw: the keyboard, nothing lit
kb_draw:
        ldx #INSTR_NV-1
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
        lda #COL_PAPER          ; the white key's colour, the black key's
        sta kb_wc
        lda #0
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

kb_white: .byte 0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6     ; a key's white key
kb_black: .byte 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0     ; 1: a black key
kb_col_top:                     ; each column's top: a black key, or none
        .repeat KB_W, i
        .if (i .mod 7) = 2 || (i .mod 7) = 6
        .byte CH_EDGE_L
        .else
        .byte CH_HALF_INK_R
        .endif
        .endrep
v_lit_col: .byte COL_SEL, COL_ON, COL_VOICE3  ; the voices' colours (the
        .byte COL_POINTER, COL_BTN, COL_TRACE ;  second SID's: 4-6; then the
        .repeat INSTR_CHIPS/2-1               ;  same six again)
        .byte COL_SEL, COL_ON, COL_VOICE3, COL_POINTER, COL_BTN, COL_TRACE
        .endrep

; at: dp = the screen at row X, column Y
at:     tya
        clc
        adc row_lo,x
        sta dp
        lda row_hi,x
        adc #0
        sta dp+1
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

; putnum: A (low) X (high) in decimal, no leading zeros
putnum: sta quot
        stx quot+1
        lda #0
        sta quot+2
        sta quot+3
        sta dvs+1
        sta dvs+2
        lda #10
        sta dvs
        ldx #0
:       stx nd
        jsr div32               ; the digits, last first
        ldx nd
        lda rem
        pha
        inx
        lda quot
        ora quot+1
        bne :-
:       pla
        ora #'0'
        stx nd
        jsr putc
        ldx nd
        dex
        bne :-
        rts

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
.if MP_VIS
        lda vis                 ; (0.35: kept, shown when the window is back)
        bne msg_r
.endif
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
.if MP_VIS
msg_r:  rts
.endif

; ---------------------------------------------------------------------------
; The mouse; quitting; the machine

; mouse: the pointer follows the mouse; a click on a button: carry set, A
; its key; on the close box KEY_CLOSE
mouse:  lda mdx                 ; (mouse_get: the IRQ moved the pointer)
        ora mdy
        beq @still
        lda mouse_on
        bne @move
        inc mouse_on
        jsr pointer_on
@move:
@still: jsr wheel_poll           ; the wheel: as CRSR up/down (the lists
        lda wheel               ;  fit the screen: it moves the choice,
        beq @btn                ;  a row a notch); over the panel of
        jsr mouse_cell          ;  sounds: those; over VOL, SPEED: + and -
        ldx view
        beq @wc
        cpx #3
        bcc @wv
        lda mc_col
        cmp #PK_COL
        bcc @wv
        lda #1
        bit wheel
        bpl @ws
        lda #<-1
@ws:    jsr pk_move
        clc
        rts
@wc:    jsr wh_ctl
        bcs @wk
@wv:    lda #KEY_DOWN
        bit wheel
        bpl @wk
        lda #KEY_UP
@wk:    sec
        rts
@btn:   lda in_p1               ; the left button pressed now (not before)
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        sta tmp
        txa
        and tmp
        beq @no
.if MP_VIS
        lda #KEY_BACK           ; (0.35: a visualizer: the window back)
        ldx vis
        bne @wk
.endif
        lda mouse_on
        beq @no
        jsr mouse_cell
        lda mc_row
        bne :+
        lda mc_col              ; the close box
        bne @no
        lda #KEY_CLOSE
        sec
        rts
:       cmp #BAR_ROW
        beq @bar
        ldx view                ; (0.33) the voices' tab: VOL's and
        bne @tl                 ;  SPEED's - and + (the cell after too)
        cmp #R_SIDS
        beq @ctl
        cmp #R_PROG
        beq @prog
        ldx #2
        cmp #R_TEMPO
        beq @ctl
@tl:    jmp tl_click            ; (the tabs, the track list's rows)
@ctl:   lda mc_col
        sec
        sbc #CTL_COL+6
        cmp #2
        bcc :+
        inx
        sbc #7                  ; (carry set)
        cmp #2
        bcs @no
:       lda ctl_keys,x
        sec
        rts
@prog:  lda mc_col              ; the bar: go there
        sec
        sbc #PROG_COL
        cmp #PROG_W
        bcs @no
        sta sk_c
        lda #KEY_SEEK
        sec
        rts
@bar:   ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        beq @no
        sec
        rts
@no:    clc
        rts

; quit: the machine as it was; back to BASIC (and the shell)
quit:   jmp sys_quit            ; (app.inc: the keys let go, the machine
                                ;  given back, to the caller)

; quit_hook: (sys_back) both SIDs silent, timer A the KERNAL's again
quit_hook:
.if MP_VIS
        jsr staff_off           ; (0.30)
.endif
        jsr ta_jiffy
        lda #0
        jmp sids_clear

; detect_system: ntsc = 1 on a 60 Hz machine (262 or 263 raster lines,
; as KLING finds it)
        ov_init_seg             ; (0.33: once, at the start)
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
        ov_init_end

        .segment "HICODE"
; ---------------------------------------------------------------------------
; The timing (0.27, docs/MIDI.md: Timing): the timer IRQ, the slots

; tirq: timer A's IRQ, a slot (0.27): the gates ready for it (or late)
; written: AD, the waveform and the gate, SR; nothing else.
; After the frame's last slot: timer A's IRQ off (the raster's IRQ turns
; it on: on from the frame's start, so the slots are counted from there)
tirq:   jsr tslots
        jmp irq_end
; tflush: (the raster's IRQ, before the new frame's slots) the gates of
; the last frame not yet written (its last slot late: the IRQ held up)
tflush: lda t_slot
        cmp #NSLOTS
        bcs :+
        lda #NSLOTS-1
        sta t_slot
        bne tslots
:       rts
tslots: inc t_slot
        lda v_qany              ; (0.36: no gate waits: nothing to look
        beq @end                ;  through)
        lda #0
        sta v_qany
        ldx vlast
@v:     lda v_qon,x             ; a gate on: its slot come?
        beq @f
        cmp t_slot
        beq :+
        bcc :+
        sta v_qany              ; (not yet)
        bcs @f
:       jsr tvoice
        iny                     ; (SID_AD)
        lda v_ad,x
        sta (tq),y
        lda v_wave,x
        ora #1
        dey                     ; (SID_CTRL)
        sta (tq),y
        sta sh_ctrl,x
        lda v_sr,x              ; (after the gate: instr.inc, live_gate)
        iny
        iny                     ; (SID_SR)
        sta (tq),y
        lda #0
        sta v_qon,x
@f:     lda v_qoff,x            ; a gate off
        beq @n
        cmp t_slot
        beq :+
        bcc :+
        sta v_qany
        bcs @n
:       jsr tvoice
        lda v_wave,x
        sta (tq),y
        sta sh_ctrl,x
        lda #0
        sta v_qoff,x
@n:     dex
        bpl @v
@end:   lda t_slot              ; the last: no more
        cmp #NSLOTS
        bcc :+
        lda #$01
        sta CIA1_ICR
:       rts
tvoice: lda vb_lo,x
        sta tq
        lda vb_hi,x
        sta tq+1
        ldy #SID_CTRL
        rts

; ta_jiffy: timer A as the KERNAL's (IOINIT's), its IRQ off (irq_off,
; quitting: CIA 1's IRQ is turned on after it)
ta_jiffy:
        lda #$01
        sta CIA1_ICR
        ldx #<JIFFY_PAL
        ldy #>JIFFY_PAL
        lda ntsc
        beq :+
        ldx #<JIFFY_NTSC
        ldy #>JIFFY_NTSC
:       stx CIA1_TALO
        sty CIA1_TAHI
        lda #$11
        sta CIA1_CRA
        rts

; draw_sids: how many SIDs were found, and the one or two that play:
; "1 $D400", "2 $D400 $D420", "8  24 VOICES"
draw_sids:
        ldx #R_SIDS
        jsr clear_val
        lda nsid
        ora #'0'
        jsr putc
        lda nchips
        cmp #3
        bcc :+
        lda #CH_BLOCK
        jsr putc
        jsr putc
        lda nvoices
        ldx #0
        jsr putnum
        lda #<txt_nvoi
        ldy #>txt_nvoi
        jmp puts
:       lda #>SID
        ldx #<SID
        jsr puthex4
        lda nchips
        cmp #2
        bcc @r
        lda chip_hi+1
        ldx chip_lo+1
        jmp puthex4
@r:     rts

; puthex4: a space and $ and A (high) X (low) in hex
puthex4:
        pha
        lda #CH_BLOCK
        jsr putc
        lda #'$'
        jsr putc
        pla
        jsr puthex2
        txa
puthex2:
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        jsr @dig
        pla
        and #$0F
@dig:   cmp #10
        bcc :+
        adc #'A'-'0'-10-1
:       adc #'0'
        jmp putc

; draw_bar: the buttons: ^ the next letter a key's, a space the paper
draw_bar:
        ldx #0                  ; X: the text, Y: the column
        ldy #0
        stx key
        stx kcol
@n:     lda bar,x
        beq @rest
        inx
        cmp #'^'
        bne :+
        lda bar,x               ; ^X: the button's key is X
        sta key
        lda #COL_KEY
        sta kcol
        bne @n
:       cmp #' '
        bne :+
        lda #CH_BLOCK           ; between buttons: the paper, no key
        sta SCREEN+BAR_ROW*40,y
        lda #COL_PAPER
        sta COLRAM+BAR_ROW*40,y
        lda #0
        sta key
        sta bar_key,y
        iny
        bne @n
:       jsr scr_rev
        sta SCREEN+BAR_ROW*40,y
        lda kcol                ; a key's letter, or the button
        bne :+
        lda #COL_BTN
:       sta COLRAM+BAR_ROW*40,y
        lda #0
        sta kcol
        lda key
        sta bar_key,y
        iny
        bne @n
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

; clear_val: the row X from VAL_COL blank; dp there
clear_val:
        ldy #VAL_COL
        jsr at
        ldy #40-VAL_COL-1
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
        rts

; draw_info: the file's name, format, tracks, TPQ (as far as known)
draw_info:
        lda view                ; (the voices' tab only)
        bne @r
        ldx #R_FILE
        jsr clear_val
        ldy #0
:       cpy flen
        beq :+
        lda fname,y
        jsr scr_rev
        sta (dp),y
        iny
        bne :-
:       ldx #R_INFO
        jsr clear_val
        lda fmt_shown
        beq @r
        lda #<txt_fmt
        ldy #>txt_fmt
        jsr puts
        lda fmt
        ldx #0
        jsr putnum
        lda #<txt_trk
        ldy #>txt_trk
        jsr puts
        lda ntrk
        ldx ntrk+1
        jsr putnum
        lda #<txt_tpq
        ldy #>txt_tpq
        jsr puts
        lda tpq+1
        bmi @r
        lda tpq
        ldx tpq+1
        jsr putnum
@r:     rts

; draw_lib: the library's name (none: built in)
draw_lib:
        lda view                ; (the voices' tab only)
        bne dl_r
        ldx #R_LIB
        jsr clear_val
        lda llen
        bne :+
        lda #<txt_builtin
        ldy #>txt_builtin
        jmp puts
:       ldy #0
:       cpy llen
        beq :+
        lda lname,y
        jsr scr_rev
        sta (dp),y
        iny
        bne :-
dl_r:
:       rts

; t8_set: tempo8 = tempo x 8 (play_frame's ticks are in eighths)
t8_set: lda tempo
        asl a
        sta tempo8
        lda tempo+1
        rol a
        sta tempo8+1
        lda tempo+2
        rol a
        sta tempo8+2
        lda #0
        rol a
        sta tempo8+3
.if NSLOT_SH > 1                ; (NSLOTS x tempo)
        ldx #NSLOT_SH-1
:       asl tempo8
        rol tempo8+1
        rol tempo8+2
        rol tempo8+3
        dex
        bne :-
.endif
        rts

; ev_slot: eslot = 1 + the eighth of the last frame in which track
; trk's tick (t_next) came: the first whose ticks (sb) reach it
ev_slot:
        ldx trk
        lda t_n0,x
        sec
        sbc sb0
        sta pf_n                ; (its tick, from the frame's first)
        ldy #0
:       lda sb,y
        sec
        sbc sb0
        cmp pf_n
        bcs :+
        iny
        cpy #NSLOTS-1
        bcc :-
:       iny
        sty eslot
        rts

; ---------------------------------------------------------------------------
.if MP_VIS
        .segment "VISOV"        ; (0.30: in the overlay)
; The visualizers (0.27, docs/MIDI.md: Visualizers): G (or GFX) shows the
; next, on the whole screen: OFF (the window), BARS, ROLL, SPARKS. Drawn
; by the main loop from the voices' state (v_state, v_ch, v_key, v_age):
; a voice sounding whose stamp changed is a note on (vis_on); the IRQ is not
; touched
VIS_N   = 4
VS_N    = 25                    ; the stage: the whole screen (0.35, the
                                ;  user: "gfx should run full screen")
NSPK    = 16                    ; sparks

; vis_init: (draw_screen, vis not 0) the stage: black cells, the ink black
; too; the pointer off until the mouse moves; the visualizers' variables
; 0 (they are over the chooser's)
vis_init:
        ldx #vis_d_n
        lda #0
:       sta vis_d-1,x
        dex
        bne :-
        stx VIC_BORDER
        stx border_back+1
        stx VIC_BG0
        stx VIC_SPREN
        stx mouse_on
        ldy #0                  ; (black)
        jmp scr_fill

; vis_frame: (draw_play, VOICES) the notes on since the last frame, then
; the frame of the one shown
vis_frame:
        inc vf_n
        ldx vlast
@v:     lda v_state,x           ; (0.29: released too, a drum's short
        beq @n                  ;  note seen)
        lda v_age,x
        cmp vl_age,x
        beq @n
        sta vl_age,x
        stx vf_x
        lda v_key,x
        sta vf_k
        ldy v_ch,x
        sty vf_c
        lda chcol,y
        sta vcol
        lda #2
        jsr vis_go
        ldx vf_x
@n:     dex
        bpl @v
        lda #0
vis_go: sta vf_t                ; A: 0 the frame, 2 a note on
        lda vis
        asl a
        asl a
        ora vf_t
        tax
        lda vis_t-3,x
        pha
        lda vis_t-4,x
        pha
vis_rts:
        rts
vis_t:  .word bars_fr-1, bars_on-1, roll_fr-1, vis_rts-1
        .word spk_fr-1, spk_on-1

bars_on:                        ; the channel's bar up to the top
        ldx vf_c
        lda lev,x
        cmp #VS_N
        bcs vis_rts
        jsr bar_put
        inc lev,x
        bne bars_on
; bar_put: channel X's bar at its row lev,x from the bottom, in vcol (X kept)
bar_put:
        stx vf_k
        txa
        asl a
        adc #4
        sta vf_t
        lda #VS_N-1
        sec
        sbc lev,x
        tax
        jsr vrow
        ldy vf_t
        lda vcol
        sta (lp),y
        iny
        sta (lp),y
        ldx vf_k
        rts
; ROLL: every second frame the screen's colours one column left (all cells
; are CH_BLOCK: about 11000 cycles), then in the last column each voice held
; at its pitch (a row 2 semitones, from C2), in its channel's colour
roll_fr:
        lda vf_n
        lsr a
        bcs @r
        ldx #0
@s:                             ; (five rows each: the last column, taken
        .repeat 5, i            ;  from the next row, is written below)
        lda COLRAM+200*i+1,x
        sta COLRAM+200*i,x
        .endrep
        inx
        cpx #200
        bcc @s
        ldx #VS_N-1
:       jsr vrow
        ldy #39
        lda #0
        sta (lp),y
        dex
        bpl :-
        ldx vlast
@v:     lda v_state,x
        cmp #1
        bne @n
        stx vf_x
        ldy v_ch,x
        lda chcol,y
        sta vcol
        lda v_key,x
        jsr vpitch
        ldy #39
        lda vcol
        sta (lp),y
        ldx vf_x
@n:     dex
        bpl @v
@r:     rts

; vpitch: A the key: X its row on the stage (2 semitones a row, from
; key 36), dp/lp set
vpitch: sec
        sbc #36
        bcs :+
        lda #0
:       lsr a
        cmp #VS_N
        bcc :+
        lda #VS_N-1
:       eor #$FF                ; (the bottom row the lowest)
        sec
        adc #VS_N-1
        tax
        jmp vrow

chcol:  .byte 3, 5, 14, 7, 10, 13, 4, 8, 15, 12, 6, 2, 9, 11, 3, 5
        .segment "HICODE"
.endif

; ---------------------------------------------------------------------------
; The tabs, and the track list (the TRACKS tab): a row a MIDI channel with
; notes in the file (a channel, not an SMF track: muting acts on what is
; played), lit while a note sounds on it: its number, its track's name,
; its instrument (* one chosen here, + and -; F the file's again), MUTE or
; SOLO. The IRQ's part: note_on starts no note on a channel in ch_mute;
; chan_resolve takes ch_ovr's instrument

; draw_tabs: the tab bar, VOICES and TRACKS (the one shown cyan)
draw_tabs:
        lda view                ; (the list of sounds: TRACKS's)
        beq :+
        lda #1
:       sta tl_d
        ldx #1
@t:     stx tl_i
        lda #COL_BTN
        cpx tl_d
        bne :+
        lda #COL_SEL
:       ldy tab_col,x
        ldx #12
:       sta COLRAM+TAB_ROW*40,y
        iny
        dex
        bne :-
        lda #COL_KEY            ; the key's letter
        sta COLRAM+TAB_ROW*40-9,y
        ldx tl_i
        ldy tab_col,x
        ldx #TAB_ROW
        jsr at
        ldx tl_i
        lda tab_lo,x
        ldy tab_hi,x
        jsr puts
        ldx tl_i
        dex
        bpl @t
        rts
tab_col: .byte 7, 20            ; 12 cells each, one between
tab_lo:  .byte <txt_tab_v, <txt_tab_t
tab_hi:  .byte >txt_tab_v, >txt_tab_t

; tl_screen: the track list's head and keys (draw_screen's part)
tl_screen:
        ldx #TL_HEAD
        ldy #1
        jsr at
        lda #<txt_tl_head
        ldy #>txt_tl_head
        jsr puts
tl_help:                        ; the keys: the tracks', or the panel's
        inc tl_dirty
        ldx #TL_HELP
        ldy #1
        jsr at
        lda #<txt_tl_help
        ldy #>txt_tl_help
        ldx view
        cpx #2
        bne :+
        lda #<txt_pk2
        ldy #>txt_pk2
:       jmp puts

; draw_tracks: once a frame in the TRACKS tab (draw_play's place): the
; voices on each row's channel (0.19; a mark before); the rows all again
; after a change, and every 8 frames (the file's program changes)
draw_tracks:
        lda tl_dirty
        beq :+
        jsr pk_draw             ; (0.35: the panel, if it is there)
        jmp @all
:       lda frame
        and #7
        bne @lit
@all:   lda #0
        sta tl_dirty
        jsr tl_rows
@lit:   lda view                ; (the panel over the voices)
        cmp #2
        bcs @r
        ldx tl_n                ; each row: the voices on its channel
@l:     dex
        bmi @r
        stx tl_i
        lda tl_ch,x
        sta tl_c
        txa
        clc
        adc #TL_ROW
        tax
        ldy #TL_VCOL
        jsr at_lp               ; (lp: their colours)
        ldy #6                  ; the row's colour (the cell after them)
        lda (lp),y
        sta tl_d
        ldy #0
        ldx #0
@vc:    lda tl_d                ; X the voice, Y the cell
        sta tl_k
        cpx nvoices
        bcs @bl
        lda v_state,x           ; on this channel: its number; held: in
        beq @no                 ;  its colour (as on the keyboard)
        lda v_ch,x
        cmp tl_c
        beq @yes
@no:    lda nvoices             ; (0.36) more than six voices: only this
        cmp #7                  ;  channel's, side by side, six at most
        bcc @bl
        inx
        bne @vc
@yes:   lda v_state,x
        cmp #1
        bne :+
        lda v_lit_col,x
        sta tl_k
:       txa
        jsr vnum
        jsr scr_rev
        .byte $2C
@bl:    lda #CH_BLOCK
        sta (dp),y
        lda tl_k
        sta (lp),y
        inx
        iny
        cpy #6
        bcc @vc
        ldx tl_i
        bpl @l
@r:     rts

; tl_rows: the list's 16 rows (those past tl_n blank): the row chosen
; cyan, a muted one grey
tl_rows:
        ldx #15
@r:     stx tl_i
        txa
        clc
        adc #TL_ROW
        tax
        ldy #0
        jsr at_lp               ; (lp: the row's colours)
        ldx tl_i
        lda #COL_PAPER
        cpx tl_n
        bcs @col
        ldy tl_ch,x
        sty tl_c
        lda ch_mute,y
        beq :+
        lda #COL_BTN
        .byte $2C
:       lda #COL_PAPER
        cpx tl_sel
        bne @col
        lda #COL_SEL
@col:   ldy view                ; (to the panel, if it is there)
        cpy #2
        ldy #39
        bcc :+
        ldy #PK_COL-2
:       sty tl_w
:       sta (lp),y
        dey
        bne :-
        cpx tl_n                ; (a row in use: each cell written over,
        bcc :++                 ;  none blank between: no flicker)
        lda #CH_BLOCK
        ldy tl_w
:       sta (dp),y
        dey
        bne :-
        jmp @nx
:       txa                     ; the channel, 01-16
        clc
        adc #TL_ROW
        tax
        ldy #1
        jsr at
        lda tl_c
        clc
        adc #1
        jsr put2
        lda #CH_BLOCK
        jsr putc
        lda tl_c                ; its name: ch_name + 10 x it
        asl a
        sta tl_d
        asl a
        asl a
        adc tl_d
        tax
        lda ch_name,x           ; none: TRACK n, its number (0.23)
        bne @nm0
        lda #<txt_trackn
        ldy #>txt_trackn
        jsr puts
        ldx tl_c
        lda ch_used,x
        jsr put2
        lda #CH_BLOCK
        jsr putc
        jsr putc
        jmp @nmd
@nm0:   ldy #NM_LEN
@nm:    lda ch_name,x
        bne :+
        lda #CH_BLOCK
:       jsr putc
        inx
        dey
        bne @nm
@nmd:        ldx tl_c                ; chosen here: * (before it)
        lda ch_ovr,x
        beq :+
        lda #'*'
        .byte $2C
:       lda #CH_BLOCK
        jsr putc
        ldx tl_c                ; its instrument (the drums: their kit's)
        lda view
        cmp #2
        bcs @code
        cpx #DRUM_CH
        bne :+
        lda #<txt_drums
        ldy #>txt_drums
        jsr puts
        jmp @fl
@code:  lda #<txt_kit           ; beside the panel: its number, C05
        ldy #>txt_kit
        cpx #DRUM_CH
        beq @kit
        lda ch_ins,x
        pha
        lsr a
        lsr a
        lsr a
        lsr a
        clc
        adc #'A'
        jsr putc
        pla
        jsr pk_num
        jmp @nx
@kit:   jsr puts
        jmp @nx
:       lda ch_ins,x
        jsr put_iname
@fl:    lda dp                  ; the voices' 6 cells skipped (draw_tracks')
        clc
        adc #8
        sta dp
        bcc :+
        inc dp+1
:       ldx tl_c                ; SOLO, MUTE, or none
        inx
        lda #<txt_solo
        cpx solo
        beq :+
        lda #<txt_mute
        ldy ch_mute-1,x
        bne :+
        lda #<txt_none4
:       ldy #>txt_solo
        jsr puts
@nx:    ldx tl_i
        dex
        bmi :+
        jmp @r
:       rts

; at_lp: at (dp), and lp its colours
at_lp:  jsr at
        lda dp
        sta lp
        lda dp+1
        clc
        adc #>(COLRAM-SCREEN)
        sta lp+1
        rts

; tl_click: a click on the row A (not the button bar): the tabs; a row of
; the list (chosen, and muted or not: as SPACE). Carry set: A the key
tl_click:
        cmp #TAB_ROW
        bne @l
        lda mc_col
        sec
        sbc #7
        cmp #12
        lda #'V'
        bcc @k
        lda mc_col
        sec
        sbc #20
        cmp #12
        lda #'T'
        bcc @k
@no:    clc
        rts
@k:     sec
        rts
@l:     ldx view
        beq @no
        sec
        sbc #TL_ROW
        bcs :+
        cmp #<-1                ; the panel's head: a bank's letter
        bne @no
        cpx #2
        bcc @no
        lda mc_col
        sbc #PK_HC
        bcc @close              ; its close box, or left of it (0.36)
        cmp #15                 ; (A-O)
        bcs @no
        asl a
        asl a
        asl a
        asl a
        jmp pk_bank
:
        cpx #2                  ; the panel (0.35)
        bcc :+
        ldy mc_col
        cpy #PK_COL-1
        bcs pk_click
:       cmp tl_n
        bcs @no
        cpx #2                  ; (the panel there: the row chosen, no
        bcc :+                  ;  more; chosen already: the panel closed)
        cmp tl_sel
        beq @close
        sta tl_sel
        jsr pk_tracks
        clc
        rts
@close: jsr pk_close
        clc
        rts
:       sta tl_sel
:       lda mc_col              ; on its sound: the list of sounds
        cmp #TL_SCOL
        bcc :+
        cmp #TL_SCOL+NM_LMAX
        bcs :+
        lda #'I'
        .byte $2C
:       lda #' '
        bne @k

; pk_bank: a click on the bank from sound A on: the same place in it
pk_bank:
        cmp lib_n
        bcs pc_no
        sta tl_d
        jsr pk_sync
        bcs pc_no
        lda pk_i
        and #PK_H-1
        ora tl_d
        cmp lib_n               ; (the last bank may be shorter)
        bcc :+
        lda lib_n
        sbc #1
:       sta pk_i
        jsr pk_set
        inc tl_dirty
        clc
        rts

; pk_click: a click on the panel's row A: the sound there taken
pk_click:
        cmp #PK_H
        bcs pc_no
        adc pk_top
        cmp lib_n
        bcs pc_no
        pha
        jsr pk_sync             ; (the row's channel; drums: none)
        pla
        bcs pc_no
        sta pk_i
        jsr pk_set
        jsr pk_tracks
pc_no:  clc
        rts

; tl_build: the list's rows: the channels with notes (after a load)
tl_build:
        ldx #0
        ldy #0
@c:     lda ch_used,x
        beq :+
        txa
        sta tl_ch,y
        iny
:       inx
        cpx #16
        bcc @c
        sty tl_n
        rts

; tl_cur: X = the channel of the row chosen; carry set: none
tl_cur: ldx tl_sel
        cpx tl_n
        bcs :+
        lda tl_ch,x
        tax
        clc
:       rts

; mute_apply: ch_mute from the mutes and the solo (one alone: the others
; muted); a channel muted lets go of its held notes at once
mute_apply:
        ldx #15
@c:     lda ch_m,x
        ldy solo
        beq @s                  ; no solo: the mutes
        inx
        cpx solo
        php
        dex
        lda #0
        plp
        beq @s                  ; the one played alone
        lda #1
@s:     sei
        sta ch_mute,x
        tay
        beq @n
        stx chan                ; (es_off: the channel's held voices off)
        stx tl_c
        jsr es_off
        ldx tl_c
@n:     cli
        dex
        bpl @c
        rts

; The keys of the tabs and the track list (from the main loop's table)
k_voices:
        lda #0
        .byte $2C
k_tracks:
        lda #1
        sta view
        jsr draw_screen
        jmp loop
k_up:   lda tl_sel
        beq k_back
        dec tl_sel
        jmp k_dirty
k_down: ldx tl_sel
        inx
        cpx tl_n
        bcs k_back
        stx tl_sel
        bcc k_dirty
k_digit:                        ; 1-9: channel 1-9, 0: 10
        sec
        sbc #'1'
        bcs :+
        lda #DRUM_CH
:       tax
        bpl km_x
k_mute: jsr tl_cur
        bcs k_back
km_x:   lda ch_m,x
        eor #1
        sta ch_m,x
        jmp k_apply
k_solo: jsr tl_cur              ; alone, or no more
        bcs k_back
        inx
        cpx solo
        bne :+
        ldx #0
:       stx solo
k_apply:
        jsr mute_apply
k_dirty:
        inc tl_dirty
k_back: jmp loop
k_minus:
        lda #$FF
        .byte $2C
k_plus: lda #1
        sta tl_d
        ldx view                ; (0.33) the voices' tab: the volume
        beq k_vol
        jsr tl_cur
        bcs k_back
        cpx #DRUM_CH            ; (the drums: their kit's, not chosen here)
        beq k_back
        lda ch_ins,x            ; the next instrument of the library
        clc
        adc tl_d
        cmp #$FF                ; before the first: the last
        bne :+
        lda lib_n
        sbc #1
:       cmp lib_n               ; past the last: the first
        bcc :+
        lda #0
:       clc
        adc #1
k_ovr:  sta ch_ovr,x
        sei
        jsr chan_resolve
        cli
        jmp k_dirty
k_file: jsr tl_cur              ; the file's own instrument again
        bcs k_back
        lda #0
        beq k_ovr

; ---------------------------------------------------------------------------
; VOL and SPEED (0.33; the user: "two controls to midiplay, one for volume
; and one for playback speed (0.5 - 2.0)"): + and - (the voices' tab), and
; , and . (< >) the speed, or a click on their - and +. Kept while
; MIDIPLAY runs (in the code: instr_vol, spd_i)

; k_vol: the volume A (+1 or -1) further, 0-15: every SID's at once
k_vol:  clc
        adc instr_vol
        cmp #16
        bcs k_back              ; (below 0, past 15: as it is)
        sta instr_vol
        jsr vol_put
        jmp k_ctl
k_slow: lda #$FF                ; the speed a step down, or up
        .byte $2C
k_fast: lda #1
        clc
        adc spd_i
        cmp #NSPD
        bcs k_back
        sta spd_i
        jsr spd_apply
k_ctl:  inc tempo_new           ; (drawn again: draw_ctl)
        jmp loop

; vol_put: the volume (instr_vol) to the SIDs now, their filters' bits
; kept (instr.inc's filt_write, as the engine writes it)
vol_put:
        sei
        ldy nchips
:       dey
        tya
        pha
        jsr filt_write
        pla
        tay
        bne :-
        cli
        rts

        .pushseg                ; (CODE: room since st_init's move; not in
.if MP_VIS                      ;  the plain disk's build)
        .segment "CODE"
.endif
NSPD    = 11                    ; the speeds: 0.50 to 2.00, in twentieths
SPD_ONE = 5                     ;  (1.00: as before, to the bit)
spd_m:  .byte 10, 12, 14, 16, 18, 20, 22, 25, 30, 35, 40
        .assert spd_m+SPD_ONE < spd_m+NSPD, error, "SPD_ONE"

; spd_apply: the speed (step spd_i: m twentieths) to the timing: fus,
; the piece's microseconds a frame (FRAME_US x m / 20 = frame5 x m / 4:
; the time shown is the piece's), and fstep = fus x TPQ, the ticks'
; sum a slot (play_frame). The ticks' remainder (acc) is kept: a new
; speed goes on from where it is, no jump. (m2's high byte is 0 after
; every mul16)
spd_apply:
spd_i = * + 1
        ldx #SPD_ONE
        lda spd_m,x
        sta m2
        lda frame5
        sta m1
        lda frame5+1
        sta m1+1
        jsr mul16               ; frame5 x m (at most 18 bits)
        ldx #2
:       lsr prod+2              ; / 4: fus
        ror prod+1
        ror prod
        dex
        bne :-
        lda prod
        sta m1
        lda prod+1
        sta m1+1
        lda tpq
        sta m2
        lda tpq+1
        sta m2+1
        jsr mul16               ; fus x TPQ
        sei
        lda m1
        sta pf_fus
        lda m1+1
        sta pf_fus_hi
        ldx #3
:       lda prod,x
        sta fstep,x
        dex
        bpl :-
        cli
        rts

; draw_ctl: SPEED - 1.00 + on the tempo's row (the row cleared first),
; VOL - 15 + on the SIDs'; dp then at the tempo's value
CTL_COL = 20                    ; SPEED's column: its - 6 on, its + 13 on
draw_ctl:
        lda #COL_BTN            ; the buttons - and +
        sta COLRAM+R_TEMPO*40+CTL_COL+6
        sta COLRAM+R_TEMPO*40+CTL_COL+13
        sta COLRAM+R_SIDS*40+CTL_COL+6
        sta COLRAM+R_SIDS*40+CTL_COL+13
        ldx #R_SIDS
        ldy #CTL_COL+2
        jsr at
        lda #<txt_vol
        ldy #>txt_vol
        jsr puts
        lda instr_vol           ; (0-9: a blank, the digit)
        cmp #10
        bcs :+
        pha
        lda #CH_BLOCK
        jsr putc
        pla
        ora #'0'
        jsr putc
        bcc @vp                 ; (putc: carry clear)
:       jsr put2
@vp:    jsr @plus
        ldx #R_TEMPO
        jsr clear_val
        ldy #CTL_COL
        jsr at
        lda #<txt_spd
        ldy #>txt_spd
        jsr puts
        ldx spd_i               ; the speed: m x 5 hundredths
        lda spd_m,x
        asl a
        asl a
        adc spd_m,x
        ldx #'0'-1
        sec
:       inx
        sbc #100
        bcs :-
        adc #100
        pha
        txa
        jsr putc
        lda #'.'
        jsr putc
        pla
        jsr put2
        jsr @plus
        ldx #R_TEMPO
        ldy #VAL_COL
        jmp at
@plus:  lda #<txt_plus
        ldy #>txt_plus
        jmp puts
txt_vol:  .byte "VOL -   ", 0
txt_spd:  .byte "SPEED - ", 0
txt_plus: .byte " +", 0
ctl_keys: .byte '-', '+', ',', '.'      ; (mouse: VOL's - +, SPEED's)
        .pushseg
        .segment "HICODE"
; wh_ctl: (X 0) the wheel on VOL's or SPEED's row, or the bar: carry set, A its key
wh_ctl: lda mc_row              ; the bar: up on, down back
        cmp #R_PROG
        bne :+
        jmp wh_bar
:       lda mc_col
        cmp #CTL_COL
        bcc @r
        lda mc_row
        cmp #R_SIDS
        beq :+
        ldx #2
        cmp #R_TEMPO
        clc
        bne @r
:       bit wheel               ; (up: more)
        bpl :+
        inx
:       lda ctl_keys,x
        sec
@r:     rts
        .popseg
        .popseg

; ---------------------------------------------------------------------------
; The raster's lines (R, 0.19): the player's time in a frame, seen. While
; on, the IRQ's part (the voices, the frame's events) colours the border,
; a band from line IRQ_LINE down; and counts the lines it took (the most
; in 16 frames shown in the title bar)

; irq_play: the IRQ's part (voices_frame, play_frame), timed
irq_play:
        lda rt_on
        beq :+
        lda #COL_ON             ; the band
        sta VIC_BORDER
:       jsr voices_frame        ; the gates waiting since the last frame
        lda playing
        beq :+
        jsr play_frame
        jsr cut_end             ; (the cuts whose note off did not come)
:       lda rt_on
        beq ip_r
:       lda VIC_RASTER          ; the line now (its bit 8 with it)
        ldx VIC_CTRL1
        cmp VIC_RASTER
        bne :-
        cpx #$80
        bcc @lo
        adc #256-IRQ_LINE-1     ; (carry set) 256 and on
        bcc @got
@lo:    cmp #IRQ_LINE
        bcs @hi
        adc rt_wrap             ; past the frame's last line
        .byte $2C
@hi:    sbc #IRQ_LINE
@got:   cmp rt_peak
        bcc :+
        sta rt_peak
:
border_back:                    ; (0.29: the loading's border put back)
        lda #COL_FRAME          ; (vis_init, draw_screen: written here)
        sta VIC_BORDER
ip_r:   rts

; A held note cut short (out of voices, instr.inc's note_play) is counted
; (ncut) only if its note off does not come in the same frame: a file may
; send a chord's next notes before the last one's offs, on the same tick
; (EMPACOTATRON, AMERICAN); played in the file's order, a voice is taken
; from a note ending anyway. cut_add keeps voice X's channel
; and key (cp_ch, cp_key; cp_ch $FF: none), or counts it now if NCUTP wait;
; cut_drop (note_off: chan, d1) and cut_any (es_off: chan) take them back;
; cut_end (the frame's events done) counts what is left. X: not kept
cut_add:                        ; (X kept: below, the cuts)
        ldy #NCUTP-1
:       lda cp_ch,y
        bmi cut_put
        dey
        bpl :-
cut_inc:
        inc ncut                ; (all waiting: counted now)
        bne :+
        inc ncut+1
:       rts
cut_put: lda v_key,x
        sta cp_key,y
        lda v_ch,x
        sta cp_ch,y
        rts
cut_any:
        ldx #0                  ; any key
        .byte $2C
cut_drop:
        ldx #$FF                ; d1's
        ldy #NCUTP-1
@l:     lda cp_ch,y
        cmp chan
        bne @n
        txa
        beq @m
        lda cp_key,y
        cmp d1
        bne @n
@m:     lda #$FF
        sta cp_ch,y
@n:     dey
        bpl @l
        rts
cut_end:
        ldy #NCUTP-1
@l:     lda #$FF
        cmp cp_ch,y
        beq @n
        sta cp_ch,y
        jsr cut_inc
@n:     dey
        bpl @l
        rts
cp_ch:  .res NCUTP, $FF         ; (loaded $FF: none; again at each frame's end)

; draw_pp: PLAY, or lit STOP while it plays (0.35)
PP_COL = 7
draw_pp:
        ldy #7                  ; (txt_pp's: STOP, PLAY)
        ldx #COL_BTN
        lda playing
        sta pp_shown
        beq :+
        ldy #3
        ldx #COL_ON
:       stx pp_c+1
        ldx #3
:       lda txt_pp,y
        sta SCREEN+BAR_ROW*40+PP_COL,x
pp_c:   lda #0
        sta COLRAM+BAR_ROW*40+PP_COL,x
        dey
        dex
        bpl :-
        lda #COL_KEY            ; (P, S: its key's letter)
        sta COLRAM+BAR_ROW*40+PP_COL
        rts
txt_pp: .byte 'S'&$3F|$80, 'T'&$3F|$80, 'O'&$3F|$80, 'P'&$3F|$80
        .byte 'P'&$3F|$80, 'L'&$3F|$80, 'A'&$3F|$80, 'Y'&$3F|$80

; draw_all: once a frame (the main loop): the raster's lines, every 16
; frames, then draw_play
draw_all:
.if MP_VIS
        lda vis                 ; (0.35) a visualizer: the whole screen its
        beq :+
        jmp vis_frame
:
.endif
        lda playing             ; PLAY's look (0.35)
        cmp pp_shown
        beq :+
        jsr draw_pp
:
.if MP_VIS
        lda view                ; the staff: its notes
        bne :+
        jsr staff_tick
        jsr hn_tick
:
.endif
        lda rt_on
        beq @d
        lda frame               ; (the IRQ's frames: whatever the loop's
        and #$F0                ;  pace)
        cmp rt_last
        beq @d
        sta rt_last
        ldx #0
        ldy #RT_COL
        jsr at
        lda #<txt_rt
        ldy #>txt_rt
        jsr puts
        lda rt_peak             ; (1-3 digits, then blanks: to column 38)
        ldx #0
        stx rt_peak
        jsr putnum
        lda #CH_BLOCK
        jsr putc
        jsr putc
@d:     jmp draw_play

; key_pre: a key, before the main loop's table: R; I in the track list;
; the list of sounds' keys (another key closes it, then as usual).
; Carry set: done
key_pre:
.if MP_VIS
        ldx vis                 ; (0.35) a visualizer: its keys and the
        beq @w                  ;  player's; any other, a click, the wheel:
        ldx #VK_N-1             ;  the window back, then as usual
:       cmp vk_keys,x
        beq @no
        dex
        bpl :-
        pha
        lda #0
        sta vis
        jsr draw_screen
        pla
        cmp #KEY_BACK
        bne @w
        sec
        rts
@w:
.endif
        cmp #'R'
        bne :+
        jmp k_raster
:
        ldx view
        beq @no
        cpx #2
        beq @pk
        cmp #'I'
        beq @in
        cmp #KEY_RIGHT          ; (0.35: into the panel; <- closes it)
        beq @in
        cmp #KEY_BACK
        bne :+
        jmp pk_close
:       cpx #3                  ; the panel beside the tracks: F3, F5 its
        bne @no                 ;  banks
        cmp #KEY_F3
        beq @pk
        cmp #KEY_F5
        bne @no
@pk:    ldx #PK_NK-1
:       cmp pk_keys,x
        beq @do
        dex
        bpl :-
        pha                     ; another: the tracks', the panel stays
        jsr pk_tracks
        pla
@no:    clc
        rts
@in:    jmp pk_open
@do:    cpx #PK_NMOVE
        bcc @mv
        txa
        asl a
        tax
        lda pk_acts-2*PK_NMOVE+1,x
        pha
        lda pk_acts-2*PK_NMOVE,x
        pha
        rts
@mv:    lda pk_delta,x          ; (on to pk_move)

; pk_move: the row's sound A (signed) further, within the library (a bank
; back from the first: none)
pk_move:
        sta tl_d
        jsr pk_sync             ; (the drums: none)
        bcs @r
        lda tl_d
        clc
        adc pk_i
        tax
        lda tl_d
        bmi @neg
        bcs @hi
        cpx lib_n
        bcc @ok
@hi:    ldx lib_n
        dex
        jmp @ok
@neg:   bcc @r
@ok:    stx pk_i
        jsr pk_set
        inc tl_dirty
@r:     sec
        rts

pk_keys: .byte KEY_DOWN, '+', KEY_UP, '-', KEY_F5, KEY_F3
PK_NMOVE = * - pk_keys
        .byte $0D, ' ', KEY_LEFT, KEY_STOP, KEY_BACK, 'F'
PK_NK = * - pk_keys
pk_delta: .byte 1, 1, <-1, <-1, PK_H, <-PK_H
pk_acts: .word pk_take-1, pk_take-1, pk_take-1, pk_back-1, pk_back-1, pk_file-1

.if MP_VIS
vk_keys: .byte 'G', 'P', 'S', 'W', ' ', $0D, KEY_STOP, KEY_HOME
        .byte ',', '.', '<', '>', 'R', KEY_CBM_Q, KEY_CLOSE
VK_N = * - vk_keys
.endif

; k_raster: R, the raster's lines on or off
k_raster:
        lda rt_on
        eor #1
        sta rt_on
        beq @off
        lda #312-IRQ_LINE       ; the lines past IRQ_LINE in a frame
        ldx ntsc
        beq :+
        lda #263-IRQ_LINE
:       sta rt_wrap
        lda #0
        sta rt_peak
        beq @r
@off:   jsr draw_screen         ; the title bar, the border as they were
@r:     sec
        rts

; ---------------------------------------------------------------------------
; The list of sounds (I in the track list, or a click on a row's sound;
; 0.19; a panel at the right of the tracks, 0.35, the user: "two panel mode
; where on the right one selects instrument(s) from the list"): 16 names;
; view 2: CRSR in it (F3, F5 a page), each sound chosen heard at once;
; RETURN, SPACE or a click on one takes it, RUN/STOP or <- gives the one
; before back, F the file's own. CRSR left: view 3, the panel stays and
; CRSR is the tracks', the panel showing the row's; right, I: back in it

; pk_open: into the panel, for the row chosen (not the drums)
pk_open:
        jsr pk_sync
        bcs pk_r1
        lda ch_ovr,x
        sta pk_old
        ldy view
        lda #2
pk_view:                        ; the view A; Y the one before: 1, all drawn
        sta view
        cpy #2
        bcc pk_all
        jsr tl_help
pk_r1:  sec
        rts

; pk_tracks: the keys the tracks' again, the panel staying
pk_tracks:
        ldy view
        lda #3
        bne pk_view

; pk_set: the channel's instrument the one chosen
pk_set: lda pk_i
        clc
        adc #1
pk_ovr: ldx pk_ch               ; (A: ch_ovr's)
        sta ch_ovr,x
        sei
        jsr chan_resolve
        cli
        rts

pk_back:
        lda pk_old              ; the one before
        .byte $2C
pk_file:
        lda #0                  ; the file's own
        jsr pk_ovr
pk_take:
        jmp pk_tracks

; pk_close: the panel gone
pk_close:
        lda #1
        sta view
pk_all: jsr draw_screen
        sec
        rts

        .segment "CODE"
; pk_num: instrument A's number in its bank, 01-16
pk_num: and #PK_H-1
        clc
        adc #1
        jmp put2

; pk_sync: X, pk_ch the channel of the row chosen, pk_i its sound; carry
; set: none, or the drums
pk_sync:
        jsr tl_cur
        bcs :+
        stx pk_ch
        lda ch_ins,x
        sta pk_i
        cpx #DRUM_CH
        sec
        beq :+
        clc
:       rts

.if MP_VIS
        .segment "HICODE"
.endif
.if MP_VIS
        .segment "VISOV"
.endif
pk_head:
        lda #CH_CLOSE           ; (0.36, the user: "perhaps a close box?")
        sta SCREEN+TL_HEAD*40+PK_COL
        lda #COL_CLOSE
        sta COLRAM+TL_HEAD*40+PK_COL
        ldx #14                 ; the head: the library's banks, A to O
@b:     txa
        asl a
        asl a
        asl a
        asl a
        cmp lib_n
        lda #CH_BLOCK
        ldy #COL_PAPER
        bcs :+
        txa
        adc #$81                ; ("A" reversed)
        ldy #COL_BTN
:       sta SCREEN+TL_HEAD*40+PK_HC,x
        lda pk_i
        lsr a
        lsr a
        lsr a
        lsr a
        sta pk_r
        cpx pk_r
        bne :+
        ldy pk_c
:       tya
        sta COLRAM+TL_HEAD*40+PK_HC,x
        dex
        bpl @b
        rts
        .segment "HICODE"
; pk_draw: the panel, if it is there: the page with the sound chosen
; (cyan; the keys the tracks': as a button lit; the drums: none)
pk_draw:
        lda view
        cmp #2
        bcs :+
        rts
:       lda #COL_SEL
        sta pk_c
        lda view
        lsr a                   ; (3: the row's own)
        bcc @pg
        lda #COL_ON
        sta pk_c
        jsr pk_sync
        bcc @pg
        lda #COL_PAPER
        sta pk_c
        lda #0
        sta pk_i
@pg:    jsr pk_head
        lda pk_i                ; the bank: PK_H names
        and #<~(PK_H-1)
        .assert PK_H = 16, error, "pk_draw: PK_H a power of 2"
        sta pk_top
        sta pk_k
        jsr nm_at
        lda #PK_ROW
        sta pk_r
@n:     ldx pk_r
        ldy #PK_COL
        jsr at_lp
        lda #COL_PAPER
        ldx pk_k
        cpx pk_i
        bne :+
        lda pk_c
:       ldy #PK_W-1
:       sta (lp),y
        dey
        bpl :-
        lda pk_k
        cmp lib_n
        bcs :+
        jsr pk_num
        lda #CH_BLOCK
        jsr putc
        ldy #NM_LMAX
        jsr nm_next             ; (one after the other: ip)
        jmp @nx
:       ldy #PK_W-1
        lda #CH_BLOCK
:       sta (dp),y
        dey
        bpl :-
@nx:    inc pk_k
        inc pk_r
        lda pk_r
        cmp #PK_ROW+PK_H
        bcc @n
@r:     rts
        .segment "HICODE"

txt_solo:   .byte "S", 0     ; (the three in one page: txt_solo's)
txt_mute:   .byte "M", 0
txt_none4:  .byte " ", 0
txt_rt:     .byte " RASTER LINES ", 0
txt_pk2:    .byte "CRSR F3 F5 BANK RETURN TAKE STOP BACK ", 0

txt_tab_v:  .byte "   VOICES   ", 0
txt_tab_t:  .byte "   TRACKS   ", 0
txt_tl_head: .byte "CH TRACK      SOUND            VOICES", 0
txt_tl_help: .byte "SPACE MUTE X SOLO  I + - SOUND  F FILE", 0
txt_kit:    .byte "KIT", 0
txt_drums:  .byte "DRUMS           ", 0
        .assert >txt_solo = >txt_none4, error, "txt_solo, txt_mute, txt_none4: one page"
        .segment "CODE"

; ---------------------------------------------------------------------------
; Texts

txt_title:  .byte "MIDIPLAY  V", MIDIPLAY_VERSION, " ", 0
ch_t_title: .byte "MIDIPLAY  V", MIDIPLAY_VERSION, 0
.if MP_VIS
bar:        .byte " ^OPEN  ^PLAY  RE^WIND  ^LIB  ^QUIT  ^GFX", 0
.else
bar:        .byte " ^OPEN  ^PLAY  RE^WIND  ^LIB  ^QUIT", 0
.endif
txt_help:   .byte "O OPEN  SPACE PLAY/STOP  Q QUIT", 0
txt_l_file: .byte "FILE", 0
txt_l_info: .byte "FORMAT", 0
txt_l_tempo: .byte "TEMPO", 0
txt_l_time: .byte "TIME", 0
txt_l_lib:  .byte "SOUNDS", 0
txt_l_sids: .byte "SIDS", 0
txt_l_voices: .byte "  NOTE CH STATE INSTRUMENT", 0
txt_l_vmore: .byte "  KEY CH", 0
txt_nvoi:   .byte " VOICES", 0
txt_fmt:    .byte "TYPE ", 0
txt_trk:    .byte "  TRACKS ", 0
txt_tpq:    .byte "  TPQ ", 0
txt_bpm:    .byte " BPM", 0
txt_cut:    .byte "  OUT OF VOICES: ", 0
.if .not MP_VIS
txt_l_lays: .byte "LAYERS", 0
.endif
.if MP_VIS
txt_lays:   .byte " DROPPED", 0
.else
txt_lays:   .byte " DROPPED (OUT OF VOICES)", 0
.endif
txt_builtin: .byte "BUILT IN", 0
txt_vnone:  .byte "---", $A0, $A0, "--", $A0, 0
txt_layer:  .byte "L", 0
txt_blank16: .byte $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, 0
txt_states: .byte "FREEHELDOFF "
txt_notes:  .byte "C-C#D-D#E-F-F#G-G#A-A#B-"
txt_loading: .byte "LOADING", 0
txt_kb:     .byte " KB", 0
txt_xebr:   .byte "XEBR"
txt_rcpart: .byte "MIDIPLAY", 0
rc_pg:      .byte 0, RC_SLOT     ; the slots' first pages
        .pushseg                ; (past the tables: CODE is full; from
        .segment "HICODE"       ;  here since 0.24)
txt_playing: .byte "PLAYING", 0
txt_stopped: .byte "STOPPED", 0
txt_start:  .byte "AT THE START", 0
txt_end:    .byte "END", 0
txt_nofile: .byte "NO FILE: O TO OPEN ONE", 0
txt_long:   .byte "OVER 16 KB, 63 WITH A REU", 0
txt_nomidi: .byte "NOT A MIDI FILE", 0
txt_notrk:  .byte "NO TRACKS", 0
txt_many:   .byte "OVER 16 TRACKS", 0
txt_type2:  .byte "TYPE 2 OR SMPTE: NOT PLAYED", 0
txt_libok:  .byte "SOUNDS LOADED", 0
txt_trackn: .byte "TRACK ", 0
txt_nolib:  .byte "NO GM.IN64: BUILT-IN SOUNDS", 0
txt_libbad: .byte "NOT A LIBRARY: BUILT-IN SOUNDS", 0
        .popseg
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
txt_mthd:   .byte "MThd"
txt_mtrk:   .byte "MTrk"
txt_in64:   .byte "IN64", 3
txt_gm:     .byte "GM.IN64"
txt_gm_len = * - txt_gm
txt_mid:    .byte ".MID"

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

        .include "notes_tab.inc"
        .pushseg                ; the tiny preferences (the pointer's and
        .segment "HICODE"       ;  sys_back's colours: common/prefs.inc),
        .include "prefs.inc"    ;  past the tables
        .popseg
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
PORTS_WHEEL = 1                 ; the wheel
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_HI = 1                ;  (the IRQ's code in HICODE: CODE is full)
PORTS_SHAPE_HI = 1              ;  (pointer_shape in HICODE too, 0.79)
        .include "ports.inc"
CH_KEEP = 1                     ; opened again where it was, after a cancel
CH_KEEPC = 1                    ;  too
CH_STAY = 1                     ; the drive left in the file's directory (0.36:
                                ;  a path over 16 letters was not loaded)
CH_SEGS = 1                     ; (its variables in CHBSS: at $C000, EDITOR,
CH_MAX  = 128                   ;  since the track list; 128 entries fit
                                ;  there, 144 did not)
CH_FAKEHI = 1                   ; (the fake folders' code in HICODE: past the tables)
        .include "chooser.inc"
sid_of_z = zt                   ; (sidfind.inc: a SID found)
sf_v = $C000                    ;  (its work: read at the start only, over
                                ;  loading's and the chooser's variables)
        .include "sidfind.inc"
QUIT_HOOK  = 1                  ; (app.inc: quit_hook)
QUIT_ZP_AT = $FB                ; (rp, zt: the player's)
QUIT_ZP_N  = 4
APP_INIT_HI = 1                 ; (0.26: sys_init in HICODE, CODE was full)
APP_QUITFX = $8000              ; the TV off on quitting: 6 pages lent (the song, dead by then)
        .include "app.inc"
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "MIDIPLAY V", MIDIPLAY_VERSION
        .segment "HICODE"
        .include "feedback.inc"
.endif

        .segment "CHBSS"        ; (0.25: set at the start, not cleared)
dname:     .res NAME_MAX        ; the default library (GM.IN64, or LIB's),
dlen:      .res 1               ;  its drive
ddrive:    .res 1
lib_own:   .res 1               ; not 0: LIB holds a file's own (def_load)
stbuf:     .res 40              ; (0.28: from BSS2, room for the cuts; set
                                ;  before used, the main loop's)
cmdbuf     = BUF                ; (0.34: home's path in it too; the arguments
                                ;  are read first thing)
kb_v:      .res 1
kb_c:      .res 1
kb_y:      .res 1
kb_wc:     .res 1
kb_bc:     .res 1
kb_t:      .res 1
kb_tc:     .res 1
pc_y:      .res 1
pc_y2:     .res 1
vi:        .res 1
voct:      .res 1
lab_i:     .res 1
lab_p:     .res 2
kcol:      .res 1
tmp:       .res 1
        .import __CHBSS_RUN__, __CHBSS_SIZE__
        .assert __CHBSS_RUN__ + __CHBSS_SIZE__ <= MEM_EDITOR_END+1, lderror, "the chooser's variables run past EDITOR"
BSS_PAGES = >(<__BSS_RUN__ + __BSS_SIZE__ - 1) + 1
        .assert __BSS_RUN__ + __BSS_SIZE__ <= MBUF, lderror, "the variables run into MBUF"
                                ; (start's clear runs on to the page's end,
                                ;  into MBUF: empty then, filled by loading)
        .assert (MBUF_END & $FF) = 0, error, "put: MBUF_END a page"

        .segment "BSS"
; the REU's copy of a file converted (0.10, docs/MIDI.md: The cache): a
; slot's head is these bytes, its key first
rc_key:
rc_sig:    .res 1               ; RC_SIG
drive:     .res 1
nlen:      .res 1
nbuf:      .res NAME_MAX        ; (read_file's name; 0s after it)
fmt:       .res 1
ntrk:      .res 2
tpq:       .res 2
rc_crem:   .res 4               ; the first track's length
RC_KEYLEN = * - rc_key
rc_stamp:  .res 1               ; the order kept in (the older replaced)
ntracks:   .res 1
t_beg_lo:  .res MAX_TRK
t_beg_hi:  .res MAX_TRK
slen:      .res 4               ; the song's length in ticks
rl_on:     .res 1               ; a long song: its bank in the REU + 1
rc_lp:     .res 2               ; MBUF's end
ch_used:   .res 16              ; the track list: a channel with notes (its first track, 1-16),
ch_name:   .res 16*NM_LEN       ;  the name of its track (0s: none)
RC_LEN = * - rc_key
        .assert RC_LEN < 256, error, "the REU's head: a page"
ch_m:      .res 16              ; the channels muted (by the user)
ch_mute:   .res 16              ;  muted now (the mutes and the solo)
ch_ovr:    .res 16              ;  1 + the instrument chosen (0: the file's)
TL_CLR = * - ch_used            ; (cleared at a load)
gb:        .res 1               ; (getb_r)
rc_on:     .res 1               ; 1: a place in the REU (rq_bank)
ntsc:      .res 1
frame:     .res 1               ; frames (the IRQ counts)
fname:     .res NAME_MAX        ; the MIDI file
flen:      .res 1
; the conversion
; the library
lib_n:     .res 1
p_ins:     .res 2
lib_b:     .res 1               ; banks
lib_w:     .res 1               ; the wave table's rows
p_waves:   .res 2               ;  its first row
lib_k:     .res 1               ; kits
p_banks:   .res 2
p_kits:    .res 2
p_dins:    .res 2
p_dnote:   .res 2
; the tracks
t_ptr_lo:  .res MAX_TRK         ; (at the next item's event)
t_ptr_hi:  .res MAX_TRK
t_run:     .res MAX_TRK         ; (0.36) its notes left at once (a chord),
t_lw0:     .res MAX_TRK         ;  its last wait (read_delta)
t_lw1:     .res MAX_TRK
t_kind:    .res MAX_TRK         ; the next item's kind (EK_)
t_ch:      .res MAX_TRK         ; the channel
t_done:    .res MAX_TRK
t_n0:      .res MAX_TRK         ; the tick of its next event
t_n1:      .res MAX_TRK
t_n2:      .res MAX_TRK
t_n3:      .res MAX_TRK
kind:      .res 1               ; the track being played: its item's kind
teof:      .res 1               ;  1: ended (or broken, converting)
; the player (the IRQ's)
playing:   .res 1
ended:     .res 1               ; 1: the song's end
end_shown: .res 1
tpq8:      .res 4               ; 8 x TPQ (acc_add: fstep follows)
fstep:     .res 4               ; FRAME_US x TPQ (x the speed: spd_apply)
tempo8:    .res 4               ; 8 x tempo: a tick in eighths (0.27)
acc:       .res 4               ; microseconds x TPQ, not yet ticks
tempo:     .res 3               ; microseconds a quarter note
now:       .res 4               ; ticks played
delta:     .res 2               ; (a wait)
chan:      .res 1
d1:        .res 1
; the voices
        instr_vars
dv_h:      .res INSTR_NV        ; (dv_next) the voices' sums as drawn
dv_ok:     .res INSTR_NV        ;  0: to be drawn (staff_on)
kb_lit:    .res INSTR_NV        ; each voice's key lit ($FF: none)
dv_w:      .res 1               ; (dv_more) a column's width: 20, 10
dv_c:      .res 1
dv_k:      .res 1

        .segment "BSS2"         ; (0.27: $A600, between MBUF and LIB; cleared at the start)
prog:      .res 16              ; the channels' programs
bank_msb:  .res 16              ;  their banks (CC 0, CC 32)
bank_lsb:  .res 16
ch_ins:    .res 16              ;  their instruments (chan_resolve)
msg_txt:   .res 40
bar_key:   .res 40
cp_key:    .res NCUTP           ; (cut_add's; cp_ch: HICODE)

key:       .res 1
tl_i:      .res 1
tl_c:      .res 1
tl_d:      .res 1
tl_w:      .res 1               ; a row's last column (tl_rows)
tl_k:      .res 1
pk_k:      .res 1
pk_r:      .res 1
pk_c:      .res 1               ; the chosen one's colour

pf_x:      .res 1               ; (play_frame, ev_slot)
pf_y:      .res 1
pf_n:      .res 1
eslot:     .res 1               ; a note's slot (instr.inc)
t_slot:    .res 1               ; the timer IRQ: the slot now (1-8)
.if MP_VIS
dp_secs:   .res 1               ; (0.31) draw_play: the time drawn last
.endif
ffrac:     .res 1               ; the frame's fraction of a microsecond,

; (0.28: from BSS, room for the cuts' code and sidfind.inc's turbo)
sb0:       .res 1               ; the tick (low) at the frame's start, and
sb:        .res NSLOTS          ;  after each eighth
slot_p:    .res 2               ; a slot in cycles (SLOT_PAL, SLOT_NTSC)
ffrac_c:   .res 1               ;  summed; a frame's (FRAC_PAL, FRAC_NTSC)
frame5:    .res 2               ; a frame in microseconds / 5 (spd_apply)
tus:       .res 3               ; microseconds into the second
secs:      .res 2               ; seconds played
vcnt:      .res 1
adrive:    .res 1               ; the file's drive from /Dn (0: none)
d2:        .res 1
stlen:     .res 1
st_y:      .res 1
spr_save:  .res 1               ; (cmd_open: the sprites that were on)
fmt_shown: .res 1               ; 1: fmt, ntrk, tpq known
loaded:    .res 1               ; 1: tracks ready
ndone:     .res 1               ; tracks ended
trk:       .res 1               ; the track being read
pframes:   .res 4               ; frames played (for tests)
non_count: .res 2               ; notes on played (for tests)
lname:     .res NAME_MAX        ; the library (llen 0: built in)
llen:      .res 1
tempo_new: .res 1               ; (the screen: shown again)
cap_hit:   .res 1               ; (frames with more than MAX_TICKS)
; the main loop's
mb_prev:   .res 1
msg_col:   .res 1
msg_len:   .res 1
tl_ch:     .res 16              ;  its rows' channels
tl_n:      .res 1               ;  rows
tl_sel:    .res 1               ;  the row chosen
pp_shown:  .res 1               ; playing, as PLAY shows it
tl_dirty:  .res 1               ;  not 0: all drawn again
.if MP_VIS
vis:       .res 1               ; the visualizer shown (0.27; 0: none)
.endif
solo:      .res 1               ; 1 + the channel played alone (0: none)
view:      .res 1               ; the tab: 0 VOICES, 1 TRACKS; its panel of
                                ;  sounds there: 2 the keys its, 3 not
pk_ch:     .res 1               ; the list of sounds: the channel,
pk_old:    .res 1               ;  its ch_ovr before
pk_i:      .res 1               ;  the instrument chosen
pk_top:    .res 1               ;  the page's first
rt_on:     .res 1               ; the raster's lines (R): on,
rt_peak:   .res 1               ;  the most since shown,
rt_wrap:   .res 1               ;  the lines past IRQ_LINE in a frame
rt_last:   .res 1               ;  the frames (/ 16) last shown

        .segment "OVBSS"        ; (0.27: over the chooser's, at $C000: loading's, set before used)
hbuf:      .res 8               ; a chunk's head; the header
crem:      .res 4               ; the chunk's bytes left
fend:      .res 1               ; 1: the file's end read
ferr:      .res 1               ; 1: a read error
fbyte:     .res 1
toolong:   .res 1               ; not 0: MBUF full
cv_x:      .res 1
cv_msg:    .res 2
vq:        .res 4               ; a number read (a delta, a length)
wait:      .res 4               ; the wait before the next item
tick:      .res 4               ; the track's ticks so far
e_run:     .res 1               ; (put_note) the item before's code: 0 none,
e_lw:      .res 2               ;  1 a wait of 0; the wait before
cur_ch:    .res 1               ; the track's channel as written ($FF none)
nbyte:     .res 1
tp:        .res 3               ; a tempo
running:   .res 1               ; the running status (0: none)
status:    .res 1
rcnt:      .res 1
tname:     .res NM_LEN          ; the track's name (converting)
tn_src:    .res 1               ;  (where tname is from: tn_rank's)
tn_len:    .res 1               ;  its length ($FF: given to its channel)
try_usr:   .res 1
lim:       .res 1
rc_s:      .res 1
rc_n:      .res 1
rc_taken:  .res 1
rc_big:    .res 1               ; not 0: slot 0 has a long song
rl_ok:     .res 1               ; not 0: the bank whole ours
rl_pg:     .res 1               ; (put_full)
put_end:   .res 1               ; MBUF's end page (put)
rc_stamps: .res 2
fpos:      .res 2               ; 256 bytes read (the progress shown)
rq_bank:   .res 1               ; (rdma)
rq_page:   .res 1
rq_len:    .res 2
; (0.28: from VARS2 and VARS, set before used: the main loop's arithmetic, the REU's lookup)
m1:        .res 2
m2:        .res 2
prod:      .res 4
quot:      .res 4
rem:       .res 4
dvs:       .res 3
dt:        .res 2
nd:        .res 1
rc_hit:    .res 1               ; 1: the file came from the REU
rc_slot:   .res 1               ; the slot with the key ($FF: none)
rc_empty:  .res 1               ; a slot never written ($FF: none)
nsid:      .res 1               ; the SIDs found
.if MP_VIS
vis_d:                          ; (the visualizers': vis_init clears them)
vl_age:    .res INSTR_NV        ; each voice's stamp as last seen
lev:       .res 16              ; BARS: each channel's bar
sx:        .res NSPK            ; SPARKS: x (half columns), y (eighths of
sy:        .res NSPK            ;  a row), their steps, frames left, the
sdx:       .res NSPK            ;  colour
sdy:       .res NSPK
sl:        .res NSPK
sc:        .res NSPK
vf_n:      .res 1               ; (frames)
vf_x:      .res 1
vf_k:      .res 1
vf_c:      .res 1
vf_t:      .res 1
vseed:     .res 1
vcol:      .res 1
vis_d_n = * - vis_d
        .import __OVBSS_RUN__, __OVBSS_SIZE__
        .assert __OVBSS_RUN__ + __OVBSS_SIZE__ <= FB_BUF, lderror, "OVBSS runs into FB_BUF"
        .assert FB_BUF + $100 <= $C200, error, "FB_BUF: LOADOV's"
        .assert __OVBSS_RUN__ + __OVBSS_SIZE__ <= ch_olen, lderror, "OVBSS runs into the chooser's answer (vis_init clears it before it is read)"
.endif
        .import __HICODE_RUN__, __HICODE_SIZE__
        .assert __HICODE_RUN__ + __HICODE_SIZE__ <= __BSS_RUN__, lderror, "the tables run into the variables"
