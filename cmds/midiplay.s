; ===========================================================================
; midiplay - a MIDI file player on one SID (docs/MIDI.md)
;
;   MIDIPLAY ["]NAME["]   play the file NAME (a standard MIDI file)
;   MIDIPLAY              the window; O opens a file
;
; Plays standard MIDI files of type 0 and type 1 (up to 16 tracks) on the
; SID's three voices; type 2 and SMPTE time are refused with a message.
; The file is read whole into memory (MBUF), then played from a raster IRQ
; once a frame. The sounds come from an instrument library (docs/SOUND.md,
; Instrument libraries): GM.IN64 from the drive at the start, another with
; LIB; without one, a small set built in (a sound for each General MIDI
; family, and the drums).
;
; In the button bar: OPEN (O, C= + O: the file chooser), PLAY (P; from
; where it stopped, from the start after the end), STOP (S; a second STOP
; goes back to the start), LIB (L: an instrument library chosen), QUIT (Q,
; C= + Q, the close box). SPACE and RETURN (fire in port 2) play and stop,
; RUN/STOP stops. The mouse (1351, port 1) clicks the buttons.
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
; three voices, a piano keyboard lit by the held notes (a colour a voice),
; the status line. Drawn by the main loop once a frame; the IRQ only plays.
; ===========================================================================

        .include "sys.inc"
        .import __BSS_RUN__, __BSS_SIZE__
        .include "proginfo.inc"
THEME_MODES = 3                 ; light and dark (theme.inc)
        .include "theme.inc"
GLYPHS_FONT = 1                 ; the ROM's upper case and graphics set
        .include "glyphs.inc"

.define MIDIPLAY_VERSION "0.02"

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
SID        = $D400              ; voice n's registers at SID + 7 n:
SID_FLO    = 0                  ;  frequency
SID_FHI    = 1
SID_PLO    = 2                  ;  pulse width
SID_PHI    = 3
SID_CTRL   = 4                  ;  waveform, test, gate
SID_AD     = 5
SID_SR     = 6
SID_VOL    = $D418              ; the filter's mode and the volume
CIA1_PRA   = $DC00              ; (ports.inc)
CIA1_ICR   = $DC0D
SPR_DATA   = $3800              ; the pointer's sprite (ports.inc)
CH_BLOCK   = $A0                ; a reversed space: the cell all colour
IRQ_LINE   = 251                ; below the text (PAL and NTSC)

MBUF     = $4800                ; the MIDI file, up to MBUF_END (16 KB)
MBUF_END = $8800
LIB      = $8800                ; the instrument library, up to LIB_END
LIB_END  = $A000                ;  (6 KB)

FRAME_PAL  = 19950              ; a frame in microseconds: 312 x 63 /
FRAME_NTSC = 16716              ;  985248 Hz, 263 x 65 / 1022727 Hz
MAX_TICKS  = 200                ; ticks counted in one frame, at most
MAX_TRK    = 16                 ; tracks
DRUM_CH    = 9                  ; MIDI channel 10
BI_N       = 17                 ; the built-in sounds (bi_ins)

; an instrument (docs/SOUND.md: 16 bytes)
I_AD = 0
I_SR = 1
I_WAVE = 2
I_PWL = 4
I_PWH = 5
I_TRANS = 10
I_DETUNE = 11

KEY_CBM_Q = $AB                 ; C= + Q, as GETIN gives it
KEY_CBM_O = $B9                 ; C= + O
KEY_STOP  = $03                 ; RUN/STOP
KEY_CLOSE = $FF                 ; (the close box clicked)
BAR_ROW  = 1
STA_ROW  = 24
R_FILE   = 3                    ; the rows of the information
R_INFO   = 4
R_TEMPO  = 5
R_TIME   = 6
R_LIB    = 7
R_PROG   = 9                    ; the bar: how far in the song
PROG_COL = 1
PROG_W   = 38
R_VHEAD  = 11
R_VOICE  = 12                   ; three rows
VAL_COL  = 8                    ; where the values start
KB_ROW   = 17                   ; the keyboard: rows 17-19
KB_COL   = 1                    ;  38 white keys from column 1
KB_LOW   = 36                   ;  C2 (MIDI 36) to E7 (100)
KB_HIGH  = 100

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
:       lda rp,x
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
        sta loaded
        sta playing
        sta ended
        sta end_shown
        sta mb_prev
        sta fmt_shown
        sta msg_len
        sta llen
        sta ntracks
        lda VIC_MEMSETUP        ; the ROM's upper case and graphics set
        and #$F1
        ora #$04
        sta VIC_MEMSETUP
        lda #COL_INK            ; the ink: reversed cells
        sta VIC_BG0
        lda #0
        sta VIC_SPREN
        jsr detect_system
        ldx #<FRAME_PAL
        ldy #>FRAME_PAL
        lda ntsc
        beq :+
        ldx #<FRAME_NTSC
        ldy #>FRAME_NTSC
:       stx frame_us
        sty frame_us+1
        jsr sid_init
        jsr lib_builtin         ; (until GM.IN64 is read)
        jsr voices_reset
        jsr irq_on
        lda frame               ; a frame later: the POT values settled
:       cmp frame
        beq :-
        jsr mouse_init
        jsr draw_screen
        ldx #txt_gm_len         ; GM.IN64
        stx llen
:       lda txt_gm-1,x
        sta lname-1,x
        dex
        bne :-
        jsr load_lib
        lda flen                ; a name given: load it and play
        beq loop
        jsr load_file

; the main loop, once a frame: the screen, the mouse, the keys
loop:   lda frame
:       cmp frame
        beq :-
        jsr read_ports
        jsr joy_keys
        jsr draw_play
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
        beq loop
@key:   ldx #NKEYS-1
:       cmp keys,x
        beq @do
        dex
        bpl :-
        jmp loop                ; not ours (the 1351's button may read as
@do:    txa                     ;  a key): nothing
        asl a
        tax
        lda key_acts+1,x
        pha
        lda key_acts,x
        pha
        rts                     ; (the action returns to the loop)

keys:   .byte 'O', KEY_CBM_O, 'P', 'S', ' ', $0D, KEY_STOP
        .byte 'L', 'Q', KEY_CBM_Q, KEY_CLOSE
NKEYS = * - keys
key_acts:
        .word k_open-1, k_open-1, k_play-1, k_stop-1, k_toggle-1
        .word k_toggle-1, k_stop-1, k_lib-1, quit-1, quit-1, quit-1

k_open: jsr choose
        bcs k_none
        jsr chosen_name
        lda fname_ok
        beq k_none
        jsr load_file
        jmp loop
k_lib:  jsr choose
        bcs k_none
        ldx ch_olen             ; its name
        cpx #NAME_MAX+1
        bcs k_none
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
k_none: lda #<txt_help
        ldy #>txt_help
        jsr msg
        jmp loop
k_play: jsr play
        jmp loop
k_stop: jsr stop
        jmp loop
k_toggle:
        lda playing
        bne k_stop
        beq k_play

; chosen_name: the chooser's answer as fname (fname_ok 0: too long)
chosen_name:
        lda #0
        sta fname_ok
        ldx ch_olen
        cpx #NAME_MAX+1
        bcs @r
        inc fname_ok
        stx flen
:       dex
        bmi :+
        lda ch_out,x
        sta fname,x
        jmp :-
:       lda ch_drive
        sta drive
@r:     rts

; ---------------------------------------------------------------------------
; Playing and stopping (the main loop's side)

; play: from where it stopped, or from the start after the end
play:   lda loaded
        bne :+
        lda #<txt_nofile
        ldy #>txt_nofile
        jmp msg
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

; halt: playing stopped, the gates off (before the chooser, a load)
halt:   sei
        lda #0
        sta playing
        jsr gates_off
        cli
        rts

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
        inc tempo_new
        jsr voices_reset
        ldx #0                  ; each track: its first delta
@trk:   stx trk
        lda t_beg_lo,x
        sta t_ptr_lo,x
        lda t_beg_hi,x
        sta t_ptr_hi,x
        lda #0
        sta t_run,x
        sta t_done,x
        jsr trk_in
        jsr read_vlq
        ldx trk
        lda delta
        sta t_n0,x
        lda delta+1
        sta t_n1,x
        lda delta+2
        sta t_n2,x
        lda delta+3
        sta t_n3,x
        lda teof
        beq :+
        sta t_done,x
        inc ndone
:       jsr trk_out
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
        jsr voices_frame        ; the gates waiting since the last frame
        lda playing
        beq :+
        jsr play_frame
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
        pla                     ; as the KERNAL's IRQ ends
        tay
        pla
        tax
        pla
        rti

; play_frame: the time, the ticks of this frame, each track's events
; that are due
play_frame:
        inc pframes             ; (frames played: for tests)
        bne :+
        inc pframes+1
        bne :+
        inc pframes+2
:       lda tus                 ; the time: microseconds to a second
        clc
        adc frame_us
        sta tus
        lda tus+1
        adc frame_us+1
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
:       lda acc                 ; acc += FRAME_US x TPQ
        clc
        adc fstep
        sta acc
        lda acc+1
        adc fstep+1
        sta acc+1
        lda acc+2
        adc fstep+2
        sta acc+2
        lda acc+3
        adc fstep+3
        sta acc+3
        ldx #MAX_TICKS
@tick:  lda acc                 ; acc >= tempo: a tick
        cmp tempo
        lda acc+1
        sbc tempo+1
        lda acc+2
        sbc tempo+2
        lda acc+3
        sbc #0
        bcc @trks
        lda acc
        sbc tempo
        sta acc
        lda acc+1
        sbc tempo+1
        sta acc+1
        lda acc+2
        sbc tempo+2
        sta acc+2
        lda acc+3
        sbc #0
        sta acc+3
        inc now
        bne :+
        inc now+1
        bne :+
        inc now+2
        bne :+
        inc now+3
:       dex
        bne @tick
        inc cap_hit             ; (too many ticks for one frame: the rest
                                ;  next frame)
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
        jsr read_vlq
        lda teof
        bne @end
        ldx trk                 ; t_next += delta
        lda t_n0,x
        clc
        adc delta
        sta t_n0,x
        lda t_n1,x
        adc delta+1
        sta t_n1,x
        lda t_n2,x
        adc delta+2
        sta t_n2,x
        lda t_n3,x
        adc delta+3
        sta t_n3,x
        jsr due
        bcs @ev
        jsr trk_out
        jmp @next
@end:   ldx trk                 ; the track's end
        lda #1
        sta t_done,x
        inc ndone
        jsr trk_out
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

; trk_in, trk_out: track trk's place, end and running status to and from
; rp, tend, running (and teof cleared)
trk_in: ldx trk
        lda t_ptr_lo,x
        sta rp
        lda t_ptr_hi,x
        sta rp+1
        lda t_end_lo,x
        sta tend
        lda t_end_hi,x
        sta tend+1
        lda t_run,x
        sta running
        lda #0
        sta teof
        rts
trk_out:
        ldx trk
        lda rp
        sta t_ptr_lo,x
        lda rp+1
        sta t_ptr_hi,x
        lda running
        sta t_run,x
        rts

; ---------------------------------------------------------------------------
; Reading a track (from the IRQ, or with the player stopped)

; getb: A = the next byte of the track; past its end: 0, and teof set
getb:   lda rp+1
        cmp tend+1
        bcc @ok
        bne @past
        lda rp
        cmp tend
        bcs @past
@ok:    ldy #0
        lda (rp),y
        inc rp
        bne :+
        inc rp+1
:       tay                     ; (the flags: the byte's)
        rts
@past:  lda #1
        sta teof
        lda #0
        rts

; read_vlq: delta = a variable length number (up to 4 bytes); more:
; teof (a broken file)
read_vlq:
        lda #0
        sta delta+1
        sta delta+2
        sta delta+3
        jsr getb
        sta delta
        bpl @r                  ; (one byte: the usual)
        lda #3
        sta vcnt
@more:  lda delta               ; the 7 bits so far, then 7 more
        and #$7F
        sta delta
        ldx #7
:       asl delta
        rol delta+1
        rol delta+2
        rol delta+3
        dex
        bne :-
        jsr getb
        tax
        and #$7F
        ora delta
        sta delta
        txa
        bpl @r
        dec vcnt
        bne @more
        lda #1                  ; a fifth byte: not a MIDI file
        sta teof
@r:     rts

; skip: rp += delta (a length just read), not past the track's end
skip:   lda delta+2
        ora delta+3
        bne @past
        lda tend                ; zt = what is left
        sec
        sbc rp
        sta zt
        lda tend+1
        sbc rp+1
        sta zt+1
        lda zt                  ; left < delta: past the end
        cmp delta
        lda zt+1
        sbc delta+1
        bcc @past
        lda rp
        clc
        adc delta
        sta rp
        lda rp+1
        adc delta+1
        sta rp+1
        rts
@past:  lda #1
        sta teof
        rts

; event: one event. Running status for the channel messages; sysex and
; meta events cancel it. With scan set (at loading) only read past.
event:  jsr getb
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
        jsr getb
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
        tax
        lda scan
        beq :+
        lda ev_len,x            ; scanning: the second byte, if any
        beq @r
        jmp getb
:       txa
        asl a
        tax
        lda ev_acts+1,x
        pha
        lda ev_acts,x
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
@sysex: jsr read_vlq
        jmp skip
@meta:  jsr getb
        sta d1
        jsr read_vlq
        lda d1
        cmp #$2F                ; the end of the track
        beq @bad
        cmp #$51
        bne @skip
        lda scan
        bne @skip
        lda delta               ; the tempo: 3 bytes, high first
        cmp #3
        bne @skip
        lda delta+1
        bne @skip
        jsr getb
        sta d2
        jsr getb
        tax
        jsr getb
        ldy d2                  ; under 512 microseconds: not taken
        bne :+
        cpx #2
        bcc @r2
:       sta tempo
        stx tempo+1
        sty tempo+2
        inc tempo_new
@r2:    rts
@skip:  jmp skip

ev_len: .byte 1, 1, 1, 1, 0, 0, 1        ; 8n-En: a second data byte
ev_acts:
        .word ev_off-1, ev_on-1, ev_d2-1, ev_ctrl-1
        .word ev_prog-1, ev_d1-1, ev_d2-1

ev_d2:  jsr getb                ; An, En: a second data byte, nothing done
ev_d1:  rts                     ; Dn: one byte only
ev_prog:
        lda d1                  ; Cn: the channel's program, in its bank
        ldx chan
        sta prog,x
        jmp chan_resolve
ev_ctrl:
        jsr getb                ; Bn: CC 0 and 32, bank select (taken at
        sta d2                  ;  the next program change); CC 120 and
        ldx chan                ;  123, all notes off
        lda d1
        bne :+
        lda d2
        sta bank_msb,x
        rts
:       cmp #32
        bne :+
        lda d2
        sta bank_lsb,x
        rts
:       cmp #120
        beq :+
        cmp #123
        bne @r
:       ldx #2
@v:     lda v_state,x
        cmp #1
        bne @n
        lda v_ch,x
        cmp chan
        bne @n
        jsr voice_off
@n:     dex
        bpl @v
@r:     rts
ev_off: jsr getb                ; 8n: note off
        jmp note_off
ev_on:  jsr getb                ; 9n: note on; velocity 0 is off
        cmp #0
        bne :+
        jmp note_off
:       inc non_count
        bne note_on
        inc non_count+1
        ; (on)

; ---------------------------------------------------------------------------
; Voices: v_state 0 free, 1 held, 2 released; v_age a stamp, bigger later

; note_on: chan, d1 the key. The instrument and the note first (the drum
; map, or the program map), then the voice
note_on:
        lda chan
        cmp #DRUM_CH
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
@ins:   lda vins                ; zt = the instrument: p_ins + 16 x it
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
        ldx #2                  ; the voice: the same channel and key
:       lda v_state,x
        beq @n
        lda v_ch,x
        cmp chan
        bne @n
        lda v_key,x
        cmp d1
        beq @take
@n:     dex
        bpl :-
        lda #0                  ; else not held: the one let go longest ago
        jsr oldest
        bpl @take
        lda #1                  ; else held: the oldest
        jsr oldest
@take:  stx vx
        lda #1
        sta v_state,x
        lda chan
        sta v_ch,x
        lda d1
        sta v_key,x
        jsr stamp
        lda vins
        sta v_ins,x
        ldy #I_AD               ; what the gate needs at the next frame
        lda (zt),y
        sta v_ad,x
        ldy #I_SR
        lda (zt),y
        sta v_sr,x
        ldy #I_WAVE
        lda (zt),y
        and #$FE
        sta v_wave,x
        ldy #I_TRANS            ; the note transposed: 0-127
        lda (zt),y
        ldx #0
        ora #0
        bpl :+
        dex
:       stx vf+1
        clc
        adc vnote
        sta vnote
        lda vf+1
        adc #0
        bmi @low
        bne @high
        lda vnote
        bpl @pitch
@high:  lda #127
        bne :+
@low:   lda #0
:       sta vnote
@pitch: ldx vnote               ; its frequency, detuned
        lda ntsc
        bne :+
        lda nt_pal_lo,x
        sta vf
        lda nt_pal_hi,x
        sta vf+1
        jmp :++
:       lda nt_ntsc_lo,x
        sta vf
        lda nt_ntsc_hi,x
        sta vf+1
:       ldy #I_DETUNE
        lda (zt),y
        ldx #0
        ora #0
        bpl :+
        dex
:       clc
        adc vf
        sta vf
        txa
        adc vf+1
        sta vf+1
        ldx vx
        lda vf
        sta sh_flo,x
        lda vf+1
        sta sh_fhi,x
        ldy voff,x
        sta SID+SID_FHI,y
        lda vf
        sta SID+SID_FLO,y
        sty vo
        ldy #I_PWL
        lda (zt),y
        ldx vo
        sta SID+SID_PLO,x
        ldy #I_PWH
        lda (zt),y
        sta SID+SID_PHI,x
        lda #$0F                ; the hard restart: the release at its
        sta SID+SID_AD,x        ;  fastest, the test bit, no gate; the gate
        lda #$00                ;  at the next frame
        sta SID+SID_SR,x
        lda #$08
        sta SID+SID_CTRL,x
        ldx vx
        sta sh_ctrl,x
        lda #1
        sta v_pend,x
        lda chan                ; a drum: let go at once (its note off is
        cmp #DRUM_CH            ;  not waited for: the gate stays on, the
        bne :+                  ;  sound ends with its decay)
        lda #2
        sta v_state,x
:       rts

; oldest: X = the voice with the smallest stamp of those held (A = 1)
; or not held (A = 0: free or let go; a free one's stamp is 0); N set:
; none
oldest: sta vst
        lda #$FF
        sta vbest
        sta vbest+1
        sta vbest+2
        ldx #2
@v:     ldy #0                  ; Y: 1 held
        lda v_state,x
        cmp #1
        bne :+
        iny
:       cpy vst
        bne @n
        lda v_age,x             ; older than the best so far?
        cmp vbest
        lda v_age+3,x
        sbc vbest+1
        bcs @n
        lda v_age,x
        sta vbest
        lda v_age+3,x
        sta vbest+1
        stx vbest+2
@n:     dex
        bpl @v
        ldx vbest+2
        rts

; stamp: voice X's stamp the newest
stamp:  inc age
        bne :+
        inc age+1
:       lda age
        sta v_age,x
        lda age+1
        sta v_age+3,x
        rts

; note_off: chan, d1 the key: that voice let go
note_off:
        ldx #2
:       lda v_state,x
        cmp #1
        bne @n
        lda v_ch,x
        cmp chan
        bne @n
        lda v_key,x
        cmp d1
        beq voice_off
@n:     dex
        bpl :-
        rts

; voice_off: voice X let go: the gate off (its gate still waiting: on
; for a frame, then off)
voice_off:
        lda #2
        sta v_state,x
        jsr stamp
        lda v_pend,x
        beq :+
        lda #2
        sta v_pend,x
        rts
:       lda v_wave,x
        sta sh_ctrl,x
        ldy voff,x
        sta SID+SID_CTRL,y
        rts

; voices_frame: at the start of each frame, the gates that wait: on
; (pend 1), on and off the frame after (2), off (3)
voices_frame:
        ldx #2
@v:     lda v_pend,x
        beq @n
        ldy voff,x
        cmp #3
        beq @off
        lda v_ad,x
        sta SID+SID_AD,y
        lda v_sr,x
        sta SID+SID_SR,y
        lda v_wave,x
        ora #1
        sta SID+SID_CTRL,y
        sta sh_ctrl,x
        lda v_pend,x
        cmp #2
        bne :+
        lda #3                  ; (let go already: off next frame)
        sta v_pend,x
        bne @n
:       lda #0
        sta v_pend,x
        beq @n
@off:   lda v_wave,x
        sta SID+SID_CTRL,y
        sta sh_ctrl,x
        lda #0
        sta v_pend,x
@n:     dex
        bpl @v
        rts

; gates_off: every voice let go (STOP, the end); interrupts off or from
; the IRQ
gates_off:
        ldx #2
@v:     lda #0
        sta v_pend,x
        lda v_state,x
        beq @n
        lda #2
        sta v_state,x
        lda v_wave,x
        sta sh_ctrl,x
        ldy voff,x
        sta SID+SID_CTRL,y
@n:     dex
        bpl @v
        rts

; voices_reset: all free, silent; the channels' programs 0
voices_reset:
        lda #0
        sta age
        sta age+1
        ldx #2
:       sta v_state,x
        sta v_pend,x
        sta v_age,x
        sta v_age+3,x
        sta v_wave,x
        sta sh_ctrl,x
        sta sh_flo,x
        sta sh_fhi,x
        ldy voff,x
        sta SID+SID_CTRL,y
        dex
        bpl :-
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
:       sta ch_ins,x
        rts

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
; The instrument library (docs/SOUND.md, Instrument libraries)

; load_lib: the library lname read into LIB and checked; else the
; built-in sounds
load_lib:
        jsr halt
        ldx llen
:       lda lname-1,x
        sta nbuf-1,x
        dex
        bne :-
        lda llen
        sta nlen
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
        jsr draw_lib
        lda #<txt_libok
        ldy #>txt_libok
        jmp msg
@bad:   jsr lib_builtin
        lda #<txt_libbad
        ldy #>txt_libbad
        jmp msg_e
@none:  jsr lib_builtin
        lda #<txt_nolib
        ldy #>txt_nolib
        jmp msg_e

; lib_check: LIB holds a library (as far as lp): the pointers set, carry
; clear; else carry set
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
        lda ip                  ; the names: 12 n bytes
        sta p_names
        lda ip+1
        sta p_names+1
        lda lib_n               ; their end: 12 n = 8 n + 4 n
        sta m1
        lda #0
        sta m1+1
        lda #12
        sta m2
        lda #0
        sta m2+1
        jsr mul16
        lda p_names
        clc
        adc prod
        sta ip
        lda p_names+1
        adc prod+1
        sta ip+1
        jsr @inside2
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
        lda #<(BI_NM+BI_N*12)
        sta lp
        lda #>(BI_NM+BI_N*12)
        sta lp+1
        jsr lib_check           ; (the pointers)
        lda #0
        sta llen
        jmp draw_lib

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

; ---------------------------------------------------------------------------
; Files

; take_args: the command line (SHELL.md, Arguments): MIDIPLAY ["]NAME["]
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

; choose: the file chooser (playing stopped: it has its own IRQ); carry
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
        jsr draw_screen
        plp
        rts

; load_file: fname read into MBUF and checked; played
load_file:
        jsr halt
        lda #0
        sta loaded
        sta ended
        sta fmt_shown
        sta ntracks
        jsr draw_info
        lda #<txt_loading
        ldy #>txt_loading
        jsr msg
        ldx flen
        stx nlen
:       lda fname-1,x
        sta nbuf-1,x
        dex
        bne :-
        lda #<MBUF
        sta lp
        lda #>MBUF
        sta lp+1
        lda #>MBUF_END
        sta lim
        jsr read_file
        bcc :+
        cmp #1
        beq @long
        jmp status_msg
:       lda lp
        sta mend
        lda lp+1
        sta mend+1
        jmp check_file
@long:  lda #<txt_long
        ldy #>txt_long
        jmp msg_e

; read_file: the file nbuf (nlen) read from lp up to the page lim; carry
; clear: read, lp past its end. Carry set: A = 0 the drive's error
; (stbuf), 1 too long
read_file:
        lda #0                  ; the command channel
        jsr SETNAM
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
; name, and ",U" on the second try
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
:       lda #'0'
        sta cmdbuf
        lda #':'
        sta cmdbuf+1
        ldx #2
        ldy #0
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

; check_file: the header ("MThd", 6 bytes or more: the format, the
; tracks, the division); the tracks found ("MTrk" chunks), their lengths
; in ticks; played
check_file:
        ldx #3
:       lda MBUF,x
        cmp txt_mthd,x
        bne @nomidi
        dex
        bpl :-
        lda MBUF+4              ; the header's length: under 256, 6+
        ora MBUF+5
        ora MBUF+6
        bne @nomidi
        lda MBUF+7
        cmp #6
        bcc @nomidi
        lda MBUF+9              ; the format
        sta fmt
        lda MBUF+8
        bne @nomidi
        lda MBUF+10             ; the tracks (high first)
        sta ntrk+1
        lda MBUF+11
        sta ntrk
        lda MBUF+12             ; the division: ticks a quarter note
        sta tpq+1
        lda MBUF+13
        sta tpq
        inc fmt_shown
        jsr draw_info
        lda tpq+1
        bmi @smpte
        ora tpq
        beq @nomidi
        lda fmt
        cmp #2
        bcc @chunks
        lda #<txt_type2
        ldy #>txt_type2
        jmp msg_e
@smpte: lda #<txt_smpte
        ldy #>txt_smpte
        jmp msg_e
@nomidi:
        lda #<txt_nomidi
        ldy #>txt_nomidi
        jmp msg_e
@many:  lda #<txt_many
        ldy #>txt_many
        jmp msg_e
@chunks:
        lda #<(MBUF+8)          ; the chunks after the header
        clc
        adc MBUF+7
        sta cp
        lda #>(MBUF+8)
        adc #0
        sta cp+1
        lda #0
        sta ntracks
@chunk: lda cp                  ; 8 bytes left at least?
        clc
        adc #8
        tax
        lda cp+1
        adc #0
        cmp mend+1
        bcc :+
        beq @eq
@donej: jmp @done
@eq:    cpx mend
        beq :+
        bcs @donej
:       jsr chunk_len           ; tlen: its length (clamped)
        ldy #3
:       lda (cp),y
        cmp txt_mtrk,y
        bne @other
        dey
        bpl :-
        ldx ntracks             ; a track
        cpx #MAX_TRK
        bcs @many
        lda cp
        clc
        adc #8
        sta t_beg_lo,x
        lda cp+1
        adc #0
        sta t_beg_hi,x
        lda t_beg_lo,x          ; its end: no further than the file's
        clc
        adc tlen
        sta t_end_lo,x
        lda t_beg_hi,x
        adc tlen+1
        sta t_end_hi,x
        bcs @cut
        cmp mend+1
        bcc @in
        bne @cut
        lda t_end_lo,x
        cmp mend
        bcc @in
@cut:   lda mend
        sta t_end_lo,x
        lda mend+1
        sta t_end_hi,x
@in:    inc ntracks
@other: lda tlen+1              ; the next chunk (65535 or more: the end)
        and tlen
        cmp #$FF
        beq @done
        lda cp
        clc
        adc #8
        sta cp
        bcc :+
        inc cp+1
:       lda cp
        clc
        adc tlen
        sta cp
        lda cp+1
        adc tlen+1
        sta cp+1
        bcs @done
        jmp @chunk
@done:  lda ntracks
        bne :+
        lda #<txt_notrk
        ldy #>txt_notrk
        jmp msg_e
:       jsr song_length
        lda frame_us            ; FRAME_US x TPQ
        sta m1
        lda frame_us+1
        sta m1+1
        lda tpq
        sta m2
        lda tpq+1
        sta m2+1
        jsr mul16
        ldx #3
:       lda prod,x
        sta fstep,x
        dex
        bpl :-
        jsr rewind
        inc tempo_new
        lda #1
        sta loaded
        jmp play

; chunk_len: tlen = the length of the chunk at cp, 65535 when more
chunk_len:
        ldy #4
        lda (cp),y
        iny
        ora (cp),y
        bne @max
        iny
        lda (cp),y
        sta tlen+1
        iny
        lda (cp),y
        sta tlen
        rts
@max:   lda #$FF
        sta tlen
        sta tlen+1
        rts

; song_length: slen = the longest track's end, in ticks (each track read
; once through, its events skipped)
song_length:
        lda #0
        ldx #3
:       sta slen,x
        dex
        bpl :-
        inc scan
        ldx #0
@trk:   stx trk
        lda t_beg_lo,x
        sta t_ptr_lo,x
        lda t_beg_hi,x
        sta t_ptr_hi,x
        lda #0
        sta t_run,x
        sta now
        sta now+1
        sta now+2
        sta now+3
        jsr trk_in
@ev:    jsr read_vlq
        lda teof
        bne @end
        lda now                 ; (now: the tick reached)
        clc
        adc delta
        sta now
        lda now+1
        adc delta+1
        sta now+1
        lda now+2
        adc delta+2
        sta now+2
        lda now+3
        adc delta+3
        sta now+3
        jsr event
        lda teof
        beq @ev
@end:   lda slen                ; the longest so far?
        cmp now
        lda slen+1
        sbc now+1
        lda slen+2
        sbc now+2
        lda slen+3
        sbc now+3
        bcs :+
        ldx #3
@cp:    lda now,x
        sta slen,x
        dex
        bpl @cp
:       ldx trk
        inx
        cpx ntracks
        bcs :+
        jmp @trk
:       dec scan
        rts

; ---------------------------------------------------------------------------
; Arithmetic (the main loop's)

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
        ldx #NLABELS-1          ; the labels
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
        .repeat 3, i            ; the voices' numbers, in their colours
        lda #('1'+i) | $80
        sta SCREEN+(R_VOICE+i)*40+1
        lda v_lit_col+i
        sta COLRAM+(R_VOICE+i)*40+1
        .endrep
        jsr draw_bar
        jsr draw_info
        jsr draw_lib
        jsr kb_draw
        inc tempo_new
        lda msg_len             ; the message again
        beq :+
        jsr msg_draw
:       rts

NLABELS = 6
lab_row: .byte R_FILE, R_INFO, R_TEMPO, R_TIME, R_LIB, R_VHEAD
lab_lo:  .byte <txt_l_file, <txt_l_info, <txt_l_tempo, <txt_l_time, <txt_l_lib, <txt_l_voices
lab_hi:  .byte >txt_l_file, >txt_l_info, >txt_l_tempo, >txt_l_time, >txt_l_lib, >txt_l_voices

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
:       rts

; draw_play: what changes while playing: the tempo, the time, the bar,
; the voices, the keyboard
draw_play:
        lda tempo_new           ; the tempo: 60000000 / tempo, rounded
        beq @time
        lda #0
        sta tempo_new
        ldx #R_TEMPO
        jsr clear_val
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
@time:  ldx #R_TIME             ; the time: mm:ss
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
        jsr draw_prog
        jsr draw_voices
        jmp kb_update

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
@draw:  ldx #R_PROG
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
        ldx #0
@v:     stx vi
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
        jmp :++
:       lda #'-'
        jsr putc
:       lda #CH_BLOCK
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
        lda #<txt_blank12
        ldy #>txt_blank12
        jsr puts
        jmp @nx
:       lda v_ins,x             ; p_names + 12 x it
        sta m1
        lda #0
        sta m1+1
        sta m2+1
        lda #12
        sta m2
        jsr mul16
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
@nx:    ldx vi
        inx
        cpx #3
        bcs :+
        jmp @v
:       rts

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
        ldx #2
        lda #$FF
:       sta kb_lit,x
        dex
        bpl :-
        ldx #PROG_W-1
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

kb_white: .byte 0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6     ; a key's white key
kb_black: .byte 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0     ; 1: a black key
kb_col_top:                     ; each column's top: a black key, or none
        .repeat PROG_W, i
        .if (i .mod 7) = 2 || (i .mod 7) = 6
        .byte CH_EDGE_L
        .else
        .byte CH_HALF_INK_R
        .endif
        .endrep
v_lit_col: .byte COL_SEL, COL_ON, COL_KEY  ; the voices' colours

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
; The mouse; quitting; the machine

; mouse: the pointer follows the mouse; a click on a button: carry set, A
; its key; on the close box KEY_CLOSE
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
@still: lda in_p1               ; the left button pressed now (not before)
        and #MB_LEFT
        tax
        eor mb_prev
        stx mb_prev
        sta tmp
        txa
        and tmp
        beq @no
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
        bne @no
        ldx mc_col
        lda bar_key,x           ; the button there (0: none)
        beq @no
        sec
        rts
@no:    clc
        rts

; quit: the machine as it was; back to BASIC (and the shell)
quit:   ldx #0                  ; first the keys let go (C= + Q), at most
        ldy #0                  ;  about a second: none typed into the
@k:     lda #0                  ;  shell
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
        jsr irq_off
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
        sta rp,x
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

txt_title:  .byte "MIDIPLAY  V", MIDIPLAY_VERSION, " ", 0
ch_t_title: .byte "MIDIPLAY  V", MIDIPLAY_VERSION, "               DRIVE", 0
        .assert .strlen("MIDIPLAY  V") + .strlen(MIDIPLAY_VERSION) + 15 + 5 = 35, error, "ch_t_title: DRIVE not at 35"
bar:        .byte " ^OPEN  ^PLAY  ^STOP  ^LIB  ^QUIT", 0
txt_help:   .byte "O OPEN  SPACE PLAY/STOP  Q QUIT", 0
txt_l_file: .byte "FILE", 0
txt_l_info: .byte "FORMAT", 0
txt_l_tempo: .byte "TEMPO", 0
txt_l_time: .byte "TIME", 0
txt_l_lib:  .byte "SOUNDS", 0
txt_l_voices: .byte "  NOTE CH STATE INSTRUMENT", 0
txt_fmt:    .byte "TYPE ", 0
txt_trk:    .byte "  TRACKS ", 0
txt_tpq:    .byte "  TPQ ", 0
txt_bpm:    .byte " BPM", 0
txt_builtin: .byte "BUILT IN", 0
txt_vnone:  .byte "---", $A0, $A0, "--", $A0, 0
txt_blank12: .byte $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, $A0, 0
txt_states: .byte "FREEHELDOFF "
txt_notes:  .byte "C-C#D-D#E-F-F#G-G#A-A#B-"
txt_loading: .byte "LOADING", 0
txt_playing: .byte "PLAYING", 0
txt_stopped: .byte "STOPPED", 0
txt_start:  .byte "AT THE START", 0
txt_end:    .byte "END", 0
txt_nofile: .byte "NO FILE: O TO OPEN ONE", 0
txt_long:   .byte "TOO LONG: 16 KB AT MOST", 0
txt_nomidi: .byte "NOT A MIDI FILE", 0
txt_notrk:  .byte "NO TRACK IN THE FILE", 0
txt_many:   .byte "TOO MANY TRACKS: 16 AT MOST", 0
txt_type2:  .byte "TYPE 2: NOT PLAYED", 0
txt_smpte:  .byte "SMPTE TIME: NOT YET", 0
txt_libok:  .byte "SOUNDS LOADED", 0
txt_nolib:  .byte "NO GM.IN64: BUILT-IN SOUNDS", 0
txt_libbad: .byte "NOT AN IN64 LIBRARY: BUILT-IN SOUNDS", 0
txt_nodrive: .byte "NO DRIVE"
txt_nodrive_len = * - txt_nodrive
txt_mthd:   .byte "MThd"
txt_mtrk:   .byte "MTrk"
txt_in64:   .byte "IN64", 2
txt_gm:     .byte "GM.IN64"
txt_gm_len = * - txt_gm

row_lo: .repeat 25, i
        .byte <(SCREEN + i*40)
        .endrep
row_hi: .repeat 25, i
        .byte >(SCREEN + i*40)
        .endrep

        .include "midiplay_tab.inc"
PORTS_JOY = 1                   ; joy_keys: fire is RETURN
        .include "ports.inc"
        .include "chooser.inc"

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
frame_us:  .res 2               ; a frame in microseconds
fname:     .res NAME_MAX        ; the MIDI file
flen:      .res 1
fname_ok:  .res 1
lname:     .res NAME_MAX        ; the library (llen 0: built in)
llen:      .res 1
nbuf:      .res NAME_MAX        ; (read_file's name)
nlen:      .res 1
lim:       .res 1
cmdbuf:    .res NAME_MAX+4
try_usr:   .res 1
stbuf:     .res 40
stlen:     .res 1
st_y:      .res 1
mend:      .res 2               ; the file's end in MBUF
fmt:       .res 1
fmt_shown: .res 1               ; 1: fmt, ntrk, tpq known
ntrk:      .res 2
tpq:       .res 2
tlen:      .res 2
loaded:    .res 1               ; 1: tracks ready
slen:      .res 4               ; the song's length in ticks
scan:      .res 1               ; 1: events only read past (song_length)
; the library
lib_n:     .res 1
p_ins:     .res 2
lib_b:     .res 1               ; banks
lib_k:     .res 1               ; kits
p_banks:   .res 2
p_kits:    .res 2
rcnt:      .res 1
p_dins:    .res 2
p_dnote:   .res 2
p_names:   .res 2
; the tracks
ntracks:   .res 1
ndone:     .res 1               ; tracks ended
trk:       .res 1               ; the track being read
t_beg_lo:  .res MAX_TRK
t_beg_hi:  .res MAX_TRK
t_end_lo:  .res MAX_TRK
t_end_hi:  .res MAX_TRK
t_ptr_lo:  .res MAX_TRK
t_ptr_hi:  .res MAX_TRK
t_run:     .res MAX_TRK         ; running status
t_done:    .res MAX_TRK
t_n0:      .res MAX_TRK         ; the tick of its next event
t_n1:      .res MAX_TRK
t_n2:      .res MAX_TRK
t_n3:      .res MAX_TRK
tend:      .res 2               ; the track being read: its end
teof:      .res 1               ;  1: ended (or broken)
running:   .res 1               ;  its running status (0: none)
; the player (the IRQ's)
playing:   .res 1
ended:     .res 1               ; 1: the song's end
end_shown: .res 1
fstep:     .res 4               ; FRAME_US x TPQ
acc:       .res 4               ; microseconds x TPQ, not yet ticks
tempo:     .res 3               ; microseconds a quarter note
tempo_new: .res 1               ; (the screen: shown again)
now:       .res 4               ; ticks played
delta:     .res 4
pframes:   .res 4               ; frames played (for tests)
tus:       .res 3               ; microseconds into the second
secs:      .res 2               ; seconds played
cap_hit:   .res 1               ; (frames with more than MAX_TICKS)
vcnt:      .res 1
status:    .res 1
chan:      .res 1
d1:        .res 1
d2:        .res 1
non_count: .res 2               ; notes on played (for tests)
prog:      .res 16              ; the channels' programs
bank_msb:  .res 16              ;  their banks (CC 0, CC 32)
bank_lsb:  .res 16
ch_ins:    .res 16              ;  their instruments (chan_resolve)
; the voices
v_state:   .res 3               ; 0 free, 1 held, 2 released
v_ch:      .res 3
v_key:     .res 3
v_ins:     .res 3
v_ad:      .res 3               ; the instrument's, for the gate
v_sr:      .res 3
v_wave:    .res 3
v_pend:    .res 3               ; the gate at the next frame (voices_frame)
v_age:     .res 6               ; stamps: low bytes, then high bytes
age:       .res 2
sh_ctrl:   .res 3               ; the SID's registers as written
sh_flo:    .res 3
sh_fhi:    .res 3
vins:      .res 1
vnote:     .res 1
vo:        .res 1
vx:        .res 1
vf:        .res 2
vst:       .res 1
vbest:     .res 3
; the main loop's
m1:        .res 2
m2:        .res 2
prod:      .res 4
quot:      .res 4
rem:       .res 4
dvs:       .res 3
dt:        .res 2
nd:        .res 1
pc_y:      .res 1
pc_y2:     .res 1
vi:        .res 1
voct:      .res 1
lab_i:     .res 1
lab_p:     .res 2
key:       .res 1
kcol:      .res 1
tmp:       .res 1
mb_prev:   .res 1
msg_col:   .res 1
msg_len:   .res 1
msg_txt:   .res 40
bar_key:   .res 40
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
