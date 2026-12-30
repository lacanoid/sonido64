; ===========================================================================
; main.s - KLING (until 0.54 Sonido64): SID sound effect editor for the Commodore 64
;
; The sound driver plays the table being edited. A raster IRQ calls
; snd_frame 50 times a second (every frame on PAL; on NTSC every sixth call
; is skipped, so effects keep their 50 Hz length), then the KERNAL IRQ (keyboard scan).
;
; The character set is chars14_mac (font.inc): black ink, a paper colour
; per cell; text is written with fcode. Effect names are kept as PETSCII
; (upper case: the same as ASCII) and converted when shown.
;
; Parts: screen.inc (text output, numbers), fields.inc (the 13 fields).
; ===========================================================================

        .include "version.inc"
        .include "sys.inc"
        .include "proginfo.inc"
        .include "theme.inc"
        .include "font.inc"

        .import sound_init, sfx_play, sfx_idea, sfx_stop, snd_frame
        .import ntsc, sv_id, sv_dur, sv_fhi, sv_tab
        .import __BSS_RUN__, __BSS_SIZE__
        .export fx_tab, idea_tab

SCREEN  = $0400
COLRAM  = $D800
VIC_CTRL1 = $D011
SID3_FREQ = $D40E
SID3_CTRL = $D412
SID_OSC3 = $D41B
TB_TURBO = $D031                ; the U64's speed (common/turbo.inc's TB_REG; detect_sid)
VIC_RASTER = $D012
VIC_MEM = $D018
VIC_IRR = $D019
VIC_IMR = $D01A
VIC_BORDER = $D020
VIC_BG0 = $D021
CIA1_ICR = $DC0D
CIA1_PRA = $DC00
IRQ_LINE = 250                  ; below the text, on PAL and NTSC

MAX_FX  = 255                   ; effects 0-254; $FF means "none"
SCRATCH = 255                   ; a spare row: plays a copy (no chain, original)
LIST_TOP = 2                    ; effect list: rows 2-18
LIST_ROWS = 17
LIST_W  = 13                    ; columns 0-12


KEY_STOP = $03
KEY_RETURN = $0D
KEY_SHIFT_RET = $8D              ; SHIFT + RETURN: the pop-up menu (GUI.md)
KEY_DEL = $14
KEY_CLR = $93
ARM_NEXT = 3                    ; arm: picking the next in the chain                   ; SHIFT + CLR/HOME
KEY_DOWN = $11
KEY_UP  = $91
KEY_RIGHT = $1D
KEY_LEFT = $9D
QUIT_ZP_AT = $02                ; app.inc: BASIC's zero page kept (ours,
QUIT_ZP_N = $8E                 ;  $22-$31, and the driver's, $1E-$1F, in it)
QUIT_DATA = 1                   ;  its variables in DATA (BSS is cleared)
QUIT_HOOK = 1                   ;  quit_hook: the driver silent
APP_QUITFX = $8000              ;  the TV off on quitting: 6 pages lent (BSS, dead by then)
APP_INIT_INIT = 1               ;  sys_init in INIT (then filebuf)
KEY_SPACE = $20
SPR_DATA = $3700                ; the pointer: block $DC (SPRITES, kling.cfg)
KEY_CBM_Q = $AB                 ; C= + Q
KEY_CBM_O = $B9                 ; C= + O: as L (GUI.md)
KEY_CBM_S = $AE                 ; C= + S: as S
KEY_F1  = $85
KEY_F3  = $86
KEY_F2  = $89
KEY_F4  = $8A

; ---------------------------------------------------------------------------

        .segment "ZEROPAGE"
scr:    .res 2                  ; screen output position (text.inc)
colp:   .res 2                  ; colour RAM at scr
ptr:    .res 2                  ; a row of fx_tab / data
ptr2:   .res 2                  ; a row of orig_tab
ptr3:   .res 2                  ; names, texts

; ---------------------------------------------------------------------------
; BASIC stub: 10 SYS, and the program's letters (proginfo.inc)

        .segment "LOADADDR"
        .word $0801

        .include "kling.r64.inc"      ; (its resource lines: an app, KLING.R64)
        .segment "EXEHDR"
        prog_info "+PNCEIDAJGKH #TBEI"

; ---------------------------------------------------------------------------

        .segment "CODE"

start:
        .assert start = PI_START, error, "SYS address in the BASIC stub is wrong"
        sei
        cld
        jsr sys_init            ; what quit gives back (app.inc)
        lda #$36                ; BASIC ROM out: RAM up to $BFFF
        sta R6510
        lda FA                  ; the drive, before BSS is cleared
        jsr init                ; (INIT: then filebuf)
        jsr draw_all
        lda plen                ; a table named: load it
        beq :+
        lda #0
        sta ext_add
        jsr do_load
:

main_loop:
        lda frame               ; once a frame
@w:     cmp frame
        beq @w
        jsr scope
        jsr draw_voices
        jsr msg_tick
        jsr mouse_get
        jsr joy_poll
        jsr mouse_poll
        lda mouse_on            ; the hand while picking a target
        beq :+
        lda arm
        beq @sh
        lda #1
@sh:    jsr pointer_shape
:       jsr GETIN
.ifdef FEEDBACK
        ldx pmode               ; (not while a name is typed: it has the
        bne :+                  ;  line editor; then no key is a 0 for
        jsr fb_key              ;  prompt_key, which takes it for none)
.endif
        beq main_loop
:       jsr do_key
        jmp main_loop

; ---------------------------------------------------------------------------
; Keys

; do_key: A = PETSCII key
do_key:
        ldx arm                 ; a key stops picking the next
        cpx #ARM_NEXT
        bne :+
        ldx #0
        stx arm
:       ldx pmode               ; typing a file name
        beq :+
        jmp prompt_key
:       ldx hex_on
        beq :+
        jmp hex_key
:       ldx lmode               ; the ideas page: its keys first
        beq :+
        jsr idea_keys
:       jsr slot_keys
        ldx field
        cpx #F_PITCH            ; pitch and slide: a hex digit starts typing
        beq @hex
        cpx #F_SLIDE
        bne @wave
@hex:   jsr hex_digit
        bcs @cmd
        jmp hex_start
@wave:
@cmd:   ldx #0
@k:     cmp keys,x
        beq @found
        inx
        cpx #NKEYS
        bne @k
        rts
@found: txa
        asl a
        tax
        lda acts+1,x
        pha
        lda acts,x
        pha
        rts

keys:   .byte KEY_DOWN, KEY_UP, KEY_RIGHT, KEY_LEFT, '+', '-'
        .byte KEY_F1, KEY_F3, KEY_F2, KEY_F4
        .byte KEY_SPACE, KEY_RETURN, KEY_STOP, 'O', 'R', 'N'
        .byte 'L', 'S', 'X', 'V', 'I', 'M', 'P', KEY_CBM_Q
        .byte KEY_CBM_O, KEY_CBM_S, KEY_SHIFT_RET
NKEYS = * - keys
acts:   .word k_down-1, k_up-1, k_right-1, k_left-1, k_plus-1, k_minus-1
        .word k_prev-1, k_next-1, k_pgup-1, k_pgdn-1
        .word k_play-1, k_chain_play-1, stop_all-1, play_orig-1, k_revert-1, k_chain-1
        .word k_load-1, k_save-1, k_export-1, k_vary-1, k_ideas-1
        .word k_rename-1, k_copy-1, k_quit-1
        .word k_load-1, k_save-1, k_menu-1

k_load: jmp choose_load
k_save: lda #2
        jmp prompt_start
k_export:
        lda #3
        jmp prompt_start

k_down: ldx field
        inx
        cpx #NFIELDS
        bcs :+
        stx field
        jmp draw_fields
:       rts

k_up:   lda field
        beq :+
        dec field
        jmp draw_fields
:       rts

k_right: lda #0
        jmp adjust
k_left: lda #1
        jmp adjust
k_plus: lda #2
        jmp adjust
k_minus: lda #3
        jmp adjust

k_prev: lda #$FF                ; -1
        bne go_rel
k_next: lda #1
        bne go_rel
k_pgup: lda #256-LIST_ROWS
        bne go_rel
k_pgdn: lda #LIST_ROWS
; go_rel: choose the effect A (signed) away from this one, within the list
; (on the ideas page: the idea)
go_rel:
        pha
        ldx lmode
        pla
        clc
        bmi @back
        adc sel,x
        bcs @last
        cmp fx_count,x
        bcc @set
@last:  ldy fx_count,x
        dey
        tya
        jmp @set
@back:  adc sel,x
        bcs @set                ; still >= 0
        lda #0
@set:   cmp sel,x
        beq @r
        sta sel,x
        jsr show_sel_x
        jmp draw_effect         ; (the effect or the idea)
@r:     rts

; show_sel: scroll the list so the chosen effect is on it; show_sel_x:
; X = 0 the effects, 1 the ideas
show_sel:
        ldx #0
show_sel_x:
        lda sel,x
        cmp ltop,x
        bcs :+
        sta ltop,x
        rts
:       sec
        sbc ltop,x
        cmp #LIST_ROWS
        bcc :+
        lda sel,x
        sec
        sbc #LIST_ROWS-1
        sta ltop,x
:       rts

k_play: ldx chain
        jmp play_sel
k_chain_play:
        ldx #1
        jmp play_sel

k_chain:
        lda chain
        eor #1
        sta chain
        jmp draw_status

; R: the chosen effect back to the loaded version
k_revert:
        lda lmode               ; (effects only)
        bne @r
        lda sel
        cmp orig_count
        bcs @r
        jsr orig_addr
        jsr fx_row
        ldy #11
@c:     lda (ptr2),y
        sta (ptr),y
        dey
        bpl @c
        jmp changed
@r:     rts

; changed: the chosen effect was edited: show it and play it
changed:
        jsr draw_effect
        ldx chain
        jmp play_sel

; ---------------------------------------------------------------------------
; Typing a hex value (pitch, slide)

; hex_digit: A = PETSCII; a hex digit: carry clear, A = 0-15; else carry set
hex_digit:
        cmp #'0'
        bcc @no
        cmp #'9'+1
        bcc @dig
        cmp #'A'
        bcc @no
        cmp #'F'+1
        bcs @no
        sbc #'A'-10-1           ; carry clear: A - "A" + 10
        clc
        rts
@dig:   sbc #'0'-1              ; carry clear: A - "0"
        clc
        rts
@no:    sec
        rts

; hex_start: A = the first digit
hex_start:
        pha
        lda #1
        sta hex_on
        lda #0
        sta hex_len
        sta hex_neg
        lda field               ; a slide keeps its sign
        cmp #F_SLIDE
        bne @d
        jsr sel_row
        ldy #5
        lda (ptr),y
        bpl @d
        inc hex_neg
@d:     pla
hex_add:
        ldx hex_len
        cpx #4
        bcs :+
        sta hex_d,x
        inc hex_len
:       jmp draw_fields

; hex_key: A = a key while typing
hex_key:
        jsr hex_digit
        bcc hex_add
        cmp #KEY_DEL
        bne @n1
        lda hex_len
        beq hex_cancel
        dec hex_len
        jmp draw_fields
@n1:    cmp #'-'
        bne @n2
        ldx field
        cpx #F_SLIDE
        bne @r
        lda hex_neg
        eor #1
        sta hex_neg
        jmp draw_fields
@n2:    cmp #KEY_RETURN
        bne hex_cancel
        lda hex_len
        beq hex_cancel
        lda #0
        sta nv
        sta nv+1
        ldx #0
@v:     ldy #4
@sh:    asl nv
        rol nv+1
        dey
        bne @sh
        lda nv
        ora hex_d,x
        sta nv
        inx
        cpx hex_len
        bne @v
        lda #0
        sta hex_on
        lda field
        cmp #F_SLIDE
        bne @set
        lda hex_neg
        beq @set
        lda #0
        sec
        sbc nv
        sta nv
        lda #0
        sbc nv+1
        sta nv+1
@set:   ldx field
        jsr get_field           ; ptr = the row
        jsr set_field
        jmp changed
@r:     rts

hex_cancel:
        lda #0
        sta hex_on
        jmp draw_fields

; ---------------------------------------------------------------------------
; Playing

; play_sel: the chosen effect; X = 1: with its chain, 0: this one only
play_sel:
        stx pl_chain
        cpx #0
        beq :+
        lda lmode               ; with its chain: from its own table
        bne @i
        lda sel
        jmp sfx_play
@i:     lda isel
        jmp sfx_idea
:       jsr sel_row             ; a copy without the chain, in the spare row
        lda ptr
        sta ptr2
        lda ptr+1
        sta ptr2+1
        jmp play_scratch

; O: the loaded version of the chosen effect (chain as set)
play_orig:
        lda lmode               ; (effects only)
        beq :+
        rts
:       ldx chain
        lda sel
        cmp orig_count
        bcs play_sel            ; an added effect has no original
        stx pl_chain
        jsr orig_addr
; play_scratch: play a copy of the row at ptr2 (its chain only if pl_chain)
play_scratch:
        lda #SCRATCH
        jsr row_addr
        ldy #11
@c:     lda (ptr2),y
        sta (ptr),y
        dey
        bpl @c
        lda pl_chain
        bne :+
        ldy #11
        lda #$FF
        sta (ptr),y
:       ldx lmode               ; the voices show its name
        stx scratch_idea
        lda sel,x               ; (sel or isel)
        sta scratch_of
        lda #SCRATCH
        jmp sfx_play

; ---------------------------------------------------------------------------
; Joystick in port 2 (or port 1 while no mouse has been seen): up/down
; choose the field, left/right change the value, fire plays. With fire held, up/down choose the effect. A held direction
; acts at once, again after 16 frames, then every 4 frames.

JOY_UP  = $01
JOY_DOWN = $02
JOY_LEFT = $04
JOY_RIGHT = $08
JOY_FIRE = $10

joy_poll:
        lda in_p1               ; port 1 too, until a mouse is seen
        ldx mouse_on
        beq :+
        lda #0
:       ora in_p2
        sta joy_now
        and #JOY_FIRE           ; fire just pressed: play (on the ideas
        beq @dirs               ; page: the idea)
        and joy_prev
        bne @dirs
        jsr joy_cancel
        jsr play_any
@dirs:  lda joy_now
        and #$0F
        bne :+
        sta joy_dir             ; let go
        beq @done
:       cmp joy_dir
        beq @held
        sta joy_dir             ; a new direction: now, then wait 16
        lda #16
        sta joy_rep
        bne @act
@held:  dec joy_rep
        bne @done
        lda #4
        sta joy_rep
@act:   jsr joy_cancel
        lda joy_dir
        ldx joy_now             ; fire held: up/down choose the effect
        cpx #JOY_FIRE
        bcc @fld
        lsr a
        bcc :+
        jsr k_prev
        jmp @done
:       lsr a
        bcc @lr
        jsr k_next
        jmp @done
@fld:   lsr a
        bcc :+
        jsr k_up
        jmp @done
:       lsr a
        bcc @lr
        jsr k_down
        jmp @done
@lr:    lsr a
        bcc :+
        jsr k_left
        jmp @done
:       lsr a
        bcc @done
        jsr k_right
@done:  lda joy_now
        sta joy_prev
        rts

; joy_cancel: the joystick stops any hex typing
joy_cancel:
        lda hex_on
        beq :+
        jmp hex_cancel
:       rts

stop_all:
        ldx #2
@l:     txa
        jsr sfx_stop            ; keeps X
        dex
        bpl @l
        rts

; ---------------------------------------------------------------------------
; Rows

; row_off: off = A * 12
row_off:
        sta off
        lda #0
        sta off+1
        asl off
        rol off+1
        asl off
        rol off+1
        lda off                 ; * 4
        sta off2
        lda off+1
        sta off2+1
        asl off
        rol off+1               ; * 8
        lda off
        clc
        adc off2
        sta off
        lda off+1
        adc off2+1
        sta off+1
        rts

; row_addr: A = effect -> ptr = its row. Keeps X.
row_addr:
        jsr row_off
        lda off
        clc
        adc #<fx_tab
        sta ptr
        lda off+1
        adc #>fx_tab
        sta ptr+1
        rts

; sel_row: ptr = the row being edited: the chosen effect, or on the ideas
; page the chosen idea. fx_row: always the chosen effect. Keep X.
sel_row:
        lda lmode
        beq fx_row
        stx sr_x
        lda isel
        jsr mul12
        clc
        adc #<idea_tab
        sta ptr
        txa
        adc #>idea_tab
        sta ptr+1
        ldx sr_x
        rts
fx_row: lda sel
        jmp row_addr

; orig_addr: A = effect -> ptr2 = its loaded version. Keeps X.
orig_addr:
        jsr row_off
        lda off
        clc
        adc #<orig_tab
        sta ptr2
        lda off+1
        adc #>orig_tab
        sta ptr2+1
        rts

; is_changed: A = effect; carry set if it differs from its loaded version
is_changed:
        cmp orig_count
        bcs @r                  ; added: carry set
        pha
        jsr orig_addr
        pla
        jsr row_addr
        ldy #11
@l:     lda (ptr),y
        cmp (ptr2),y
        bne @y
        dey
        bpl @l
        clc
        rts
@y:     sec
@r:     rts

; ---------------------------------------------------------------------------
; Raster IRQ: once per video frame (irq_init: INIT).

irq:    lda #1
        sta VIC_IRR             ; acknowledge
        inc frame
        jsr mouse_frame         ; the mouse, the pointer (ports.inc)
        lda ntsc
        beq @play
        inc ntsc_cnt            ; NTSC: skip every sixth call -> 50 a second
        lda ntsc_cnt
        cmp #6
        bne @play
        lda #0
        sta ntsc_cnt
        beq @skip
@play:  jsr snd_frame
@skip:  jsr UDTIM               ; clock (and the STOP flag)
        lda #$FF                ; anything pressed in port 1 (mouse button,
        sta CIA1_PRA            ; joystick)? It would read as keys: then
        lda CIA1_PRB            ; no keyboard scan this frame
        cmp #$FF
        bne :+
        jsr SCNKEY
:       lda #$7F                ; port 1 for the POT registers
        sta CIA1_PRA
        lda CIA1_ICR
        pla                     ; as the KERNAL IRQ ends
        tay
        pla
        tax
        pla
        rti

; copy_mem: copy A (low) / X (high) bytes from (ptr) to (dst)
copy_mem:
        sta cnt
        stx cnt+1
        lda dst                 ; (dst) through scr (free here)
        sta scr
        lda dst+1
        sta scr+1
        ldy #0
@l:     lda cnt
        ora cnt+1
        beq @d
        lda (ptr),y
        sta (scr),y
        iny
        bne :+
        inc ptr+1
        inc scr+1
:       lda cnt
        bne :+
        dec cnt+1
:       dec cnt
        jmp @l
@d:     rts

; ---------------------------------------------------------------------------
; The screen
;
;  row 0      title
;  rows 1-19  effect list (columns 0-12) | the chosen effect: header, 13
;             fields (rows 2-14), a hint (15), the three voices (16-19)
;  row 20     the 12 bytes of the row
;  rows 21-23 keys
;  row 24     status

draw_all:
        jsr clear_screen
        jsr draw_static
.ifdef FEEDBACK
        jsr fb_icon             ; the @ in the title bar's corner
.endif
        jsr draw_buttons
        jsr draw_effect
        jmp draw_status

; draw_effect: everything about the chosen effect
draw_effect:
        jsr draw_list
        jsr draw_fields
        jsr draw_slots
        jmp draw_bytes

draw_static:
        ldx #39                 ; title bar: stripes, the title in the middle
        lda #CH_STRIPES
@t:     sta SCREEN,x
        dex
        bpl @t
        lda #CH_CLOSE           ; the close box (quit), a space, the
        sta SCREEN              ; title, stripes to the end
        lda #CH_SPACE
        sta SCREEN+1
        ldx #19                 ; the line between list and fields
@v:     lda row_lo,x
        sta scr
        lda row_hi,x
        sta scr+1
        ldy #LIST_W
        lda #CH_VLINE
        sta (scr),y
        dex
        bne @v

        lda #<texts
        sta ptr
        lda #>texts
        sta ptr+1
        jmp print_texts

; draw_list: the effects (or ideas) from ltop, the chosen one in cyan,
; "*" = edited
draw_list:
        lda #0
        sta li
@l:     lda li
        clc
        adc #LIST_TOP
        tax
        lda #0
        jsr set_pos
        lda li
        clc
        ldx lmode
        adc ltop,x
        bcs @blank
        sta pc_w
        cmp fx_count,x
        bcs @blank
        ldy #COL_PAPER
        cmp sel,x
        bne :+
        ldy #COL_SEL
:       sty pcolor
        jsr print_dec3
        jsr put_space
        lda pc_w
        ldx lmode
        bne @idea
        jsr print_name
        lda pc_w
        jsr is_changed
        lda #CH_SPACE
        bcc :+
        lda #CH_STAR
:       jsr put_char
        jmp @n
@idea:  jsr print_iname
        jsr put_space
        jmp @n
@blank: lda #LIST_W
        jsr put_spaces
@n:     lda #COL_PAPER
        sta pcolor
        inc li
        lda li
        cmp #LIST_ROWS
        bne @l
        ldx #1                  ; the table's name, 11 characters
        lda #0
        jsr set_pos
        lda lmode
        beq :+
        jsr ideas_head          ; (the ideas page: "IDEAS:KIND ")
        jmp @nm
:       ldx #0                  ; (up to its extension: .SN64)
:       cpx flen
        beq :+
        lda fname,x
        cmp #'.'
        beq :+
        inx
        bne :-
:       stx nshow
        ldx #0
:       cpx #LIST_W-2
        beq @nm
        lda #CH_SPACE
        cpx nshow
        bcs :+
        lda fname,x
        jsr ascii_to_font
:       jsr put_char
        inx
        bne :--
@nm:    ldx #1                  ; scrolled: an arrow at the top
        lda #LIST_W-1
        jsr set_pos
        ldx lmode
        lda #CH_SPACE
        ldy ltop,x
        beq :+
        lda #CH_UP
:       jsr put_char
        ldx #LIST_TOP+LIST_ROWS ; more below: an arrow at the bottom
        lda #LIST_W-1
        jsr set_pos
        ldx lmode
        lda ltop,x
        clc
        adc #LIST_ROWS
        bcs @nomore
        cmp fx_count,x
        bcs @nomore
        lda #CH_DOWN
        jmp put_char
@nomore:
        jmp put_space

; print_iname: A = idea: its name
print_iname:
        jsr idea_addr
        ldy #0
:       lda (ptr3),y
        sty pc_y
        jsr ascii_to_font
        jsr put_char
        ldy pc_y
        iny
        cpy #8
        bne :-
        rts

; ideas_head: "IDEAS:SHORT" (the kind M makes)
ideas_head:
        lda #<txt_ideas
        ldx #>txt_ideas
        jsr print_txt
        lda kind
        asl a
        asl a
        adc kind
        tax
        lda #5
        sta br_len
:       lda kind_names,x
        jsr put_char
        inx
        dec br_len
        bne :-
        rts

; draw_bytes: the row's 12 bytes (row 20)
draw_bytes:
        ldx #20
        lda #4
        jsr set_pos
        lda #0
        sta li
@b:     jsr sel_row
        ldy li
        lda (ptr),y
        jsr print_hex
        jsr put_space
        inc li
        lda li
        cmp #12
        bne @b
        rts

; draw_status: chain, drive, free rows, SID model, PAL/NTSC (row 24)
draw_status:
        ldx #24
        lda #0
        jsr set_pos
        lda #40
        jsr put_spaces
        ldx #24
        lda #0
        jsr set_pos
        lda #<txt_chain_on
        ldx #>txt_chain_on
        ldy chain
        bne :+
        lda #<txt_chain_off
        ldx #>txt_chain_off
:       jsr print_txt
        lda #COL_KEY            ; the N: a key
        sta COLRAM+24*40
        lda #12
        jsr at_col
        lda #<txt_drive
        ldx #>txt_drive
        jsr print_txt
        lda drive
        sta num
        lda #0
        sta num+1
        ldx #2
        jsr print_u16w
        lda #21
        jsr at_col
        lda #MAX_FX
        sec
        sbc fx_count
        jsr print_dec3
        lda #<txt_free
        ldx #>txt_free
        jsr print_txt
        lda #31                 ; the SID model
        jsr at_col
        lda #<txt_6581
        ldx #>txt_6581
        ldy sid8580
        beq :+
        lda #<txt_8580
        ldx #>txt_8580
:       jsr print_txt
        lda #36
        jsr at_col
        lda #<txt_pal
        ldx #>txt_pal
        ldy ntsc
        beq :+
        lda #<txt_ntsc
        ldx #>txt_ntsc
:       jmp print_txt

; draw_voices: what each SID voice is playing (rows 17-19)
draw_voices:
        lda #0
        sta vi
@l:     lda vi
        clc
        adc #17
        tax
        lda #FCOL+2
        jsr set_pos
        lda vi
        clc
        adc #CH_0+1             ; "1"-"3"
        jsr put_char
        jsr put_space
        ldx vi
        lda sv_dur,x
        beq @idle
        lda sv_id,x
        ldy sv_tab,x            ; from the ideas table: an idea
        bne @iid
        cmp #SCRATCH
        bne @fx
        lda scratch_idea        ; an idea is playing: its name
        beq @sfx
        lda scratch_of
@iid:   sta pc_v
        jsr print_dec3
        jsr put_space
        lda pc_v
        jsr print_iname
        jmp @dur
@sfx:   lda scratch_of
@fx:    sta pc_v
        jsr print_dec3
        jsr put_space
        lda pc_v
        jsr print_name
@dur:
        jsr put_space
        ldx vi
        lda sv_dur,x
        jsr print_dec3
        jmp @n
@idle:  lda #16
        jsr put_spaces
@n:     inc vi
        lda vi
        cmp #3
        bne @l
        rts

        .include "text.inc"
        .pushseg                ; the tiny preferences (ports.inc's pointer,
        .segment "CHCODE"       ;  app.inc's sys_back): in HIGH, MAIN is full
        .include "prefs.inc"
        .popseg
PORTS_IRQ = 1                   ; the pointer moved by the IRQ (mouse_frame)
PORTS_IRQ_HI = 1                ;  (its code in HICODE, BASIC's ROM out: MAIN is full)
PORTS_WHEEL = 1                 ; the wheel (0.59)
PORTS_WHEEL_HI = 1
PORTS_BUSY = 1                  ; the busy cloud while the chooser reads
PORTS_BUSY_HI = 1               ;  (its code in HICODE: MAIN is full)
PORTS_SHAPE_HI = 1              ;  (pointer_shape in HICODE too, 0.79)
        .include "ports.inc"
        .include "screen.inc"
        .include "fields.inc"
        .include "mouse.inc"
        .include "menu.inc"
        .include "disk.inc"
        .include "vary.inc"
        .include "scope.inc"

; the file chooser (common/chooser.inc) for LOAD: its code in CHCODE, its
; variables over filebuf (idle while choosing), in our skin (chars14_mac,
; font.inc's GLYPHS_FONT 0)
ch_p    = scr                   ; its pointers: ours, kept (choose_load)
ch_q    = colp
ch_t    = ptr
ch_c    = ptr2
        .segment "CHCODE"
ch_t_title: .byte "KLING  V", VERSION, " LOAD", 0
CH_VARS = filebuf
CH_KEEP = 1                     ; (0.85) opened again where it was
CH_STAY = 1                     ; the drive left in the file's directory
        .include "chooser.inc"
        .assert CH_VARS_SIZE <= FILE_MAX, error, "the chooser's variables: in filebuf"

        .segment "CHCODE"       ; (in HIGH: MAIN is full)
CLIP_XDOS_ONLY = 1              ; the clipboard (docs/CLIPBOARD.md): xdos64's,
CLIP_PUT = 1                    ;  with an REU, only (no room for the own
CLIP_GET0 = 1                   ;  copy): COPY, PASTE (menu.inc), C= V
CB_BLK_AT = filebuf + FILE_MAX - CB_BLK ; (its block: filebuf's end, idle
                                ;  while a name is typed or a menu acts)
        .include "clip.inc"
LE_CLIP = 2                     ; (names of 8: one fill of 10)
        .include "lineed.inc"   ; typing a name (disk.inc), the feedback line
.ifdef FEEDBACK                 ; the feedback line (common/feedback.inc)
.define FB_ID "KLING V", VERSION
        .include "feedback.inc"
.endif

; ---------------------------------------------------------------------------

        .segment "RODATA"


.macro text row, col, str       ; on white paper
        .byte row, col, COL_PAPER
        fcode str
        .byte $FF
.endmacro
.macro btext row, col, str      ; a button: grey paper
        .byte row, col, COL_BTN
        fcode str
        .byte $FF
.endmacro

texts:
        text  0, 2, .concat("KLING  SID EFFECT EDITOR  V", VERSION, " ")
        text 16, FCOL, "VOICE  PLAYING  LEFT"
        text 20, 0, "ROW"
        .byte $FF

def_name:      .byte "DEFAULT"
def_name_len = * - def_name
txt_ideas:     stext "IDEAS:"
txt_chain_on:  stext "N CHAIN ON "
txt_chain_off: stext "N CHAIN OFF"
txt_6581:      stext "6581"
txt_8580:      stext "8580"
txt_drive:     stext "DRIVE "
txt_free:      stext " FREE"
txt_pal:       stext " PAL"
txt_ntsc:      stext "NTSC"

; ---------------------------------------------------------------------------
; INIT: what only the start needs, the built-in table with it; then the
; first bytes of filebuf (FBUF the rest). A = the drive it came from.

        .segment "INIT"
        .import __INIT_RUN__, __INIT_SIZE__
filebuf = __INIT_RUN__          ; (INIT's pieces in disk.inc, vary.inc, scope.inc too)
init:   pha
        jsr clear_bss
        jsr ideas_init
        jsr rand_seed
        lda #0
        sta pu_hook+1           ; (popup.inc: HIBSS, not cleared)
        pla
        cmp #8
        bcs :+
        lda #8
:       sta drive
        jsr take_args           ; a table named on the command line
        lda #$80                ; disable SHIFT+C= charset switch
        sta MODE
        lda #1
        sta BLNSW               ; no cursor
        sta chain               ; follow the chain
        lda #<($10 | ((font >> 10) & $0E))  ; screen $0400, the font
        sta VIC_MEM
        lda #COL_FRAME
        sta VIC_BORDER
        lda #COL_INK            ; the ink
        sta VIC_BG0

        jsr detect_system
        jsr detect_sid
        jsr sound_init
        jsr load_builtin
        jsr irq_init            ; ends with CLI
        lda frame               ; a frame later: the POT values are settled
:       cmp frame
        beq :-
        jsr mouse_init
        jmp scope_init

; load_builtin: the built-in table (GAME), as loaded and as the working copy

load_builtin:
        ldx #def_name_len-1     ; the table's name
        stx flen
        inc flen
:       lda def_name,x
        sta fname,x
        dex
        bpl :-
        lda #<bi_count
        sta fx_count
        sta orig_count
        lda #<fx_tab
        ldx #>fx_tab
        jsr @rows
        lda #<orig_tab
        ldx #>orig_tab
        jsr @rows
        lda #<bi_names
        sta ptr
        lda #>bi_names
        sta ptr+1
        lda #<fx_names
        sta dst
        lda #>fx_names
        sta dst+1
        lda #<(bi_count*8)
        ldx #>(bi_count*8)
        jmp copy_mem
@rows:  sta dst
        stx dst+1
        lda #<bi_rows
        sta ptr
        lda #>bi_rows
        sta ptr+1
        lda #<(bi_count*12)
        ldx #>(bi_count*12)
        jmp copy_mem


irq_init:
        sei
        lda #$7F                ; CIA 1 timer IRQ off: the raster drives all
        sta CIA1_ICR
        lda CIA1_ICR
        lda #<irq
        sta CINV
        lda #>irq
        sta CINV+1
        lda #IRQ_LINE
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$7F                ; raster line bit 8 = 0
        sta VIC_CTRL1
        lda #1
        sta VIC_IMR
        sta VIC_IRR
        cli
        rts

; clear_bss: zero all BSS (driver state included)
clear_bss:
        lda #<__BSS_RUN__
        sta ptr
        lda #>__BSS_RUN__
        sta ptr+1
        ldx #>__BSS_SIZE__
        ldy #0
        tya
@pg:    cpx #0
        beq @rest
@l:     sta (ptr),y
        iny
        bne @l
        inc ptr+1
        dex
        jmp @pg
@rest:  cpy #<__BSS_SIZE__
        beq @d
        sta (ptr),y
        iny
        jmp @rest
@d:     .import __BSS2_RUN__    ; BSS2 ($C000-$CBFF): orig_tab
        ldx #0
:       .repeat 12, i
        sta __BSS2_RUN__ + i*256, x
        .endrepeat
        inx
        bne :-
        rts

; detect_system: ntsc = 1 on a 60 Hz machine (262 or 263 raster lines),
; 0 on PAL (312 lines): PAL gets past line $120, NTSC wraps to 0 before.

detect_system:
        lda #0
        sta ntsc
@w1:    lda VIC_RASTER
        bne @w1
@w2:    lda VIC_CTRL1
        bpl @w2                 ; wait until line >= 256
@w3:    lda VIC_RASTER
        cmp #$20
        bcs @pal
        lda VIC_CTRL1
        bmi @w3
        inc ntsc
@pal:   rts

; detect_sid: sid8580 = 1 on an 8580, 0 on a 6581. Voice 3 is held by
; the test bit at frequency $FFFF, then let go with the sawtooth; 12
; cycles later its output ($D41B) is $0B on a 6581, $0A on an 8580 (the
; 8580's waveform output comes a cycle later): bit 0 tells them apart.
; At 1 MHz: a U64's turbo ($D031, TB_TURBO) is set to 0 for the test and
; put back (0.52; no U64, or its turbo registers off: reads $FF, writes
; do nothing)
detect_sid:
        ldx TB_TURBO            ; (X: the speed, put back)
        lda #0
        sta TB_TURBO
        lda #$FF
        sta SID3_CTRL           ; test bit (and the rest) on
        sta SID3_FREQ
        sta SID3_FREQ+1
        lda #$20                ; sawtooth, test off
        sta SID3_CTRL
        nop
        nop
        nop
        nop
        lda SID_OSC3
        and #1
        eor #1
        sta sid8580
        lda #0
        sta SID3_CTRL
        stx TB_TURBO
        rts

        .include "builtin_init.s" ; (bi_rows, bi_names, bi_count: INIT)
.ifdef FEEDBACK                 ; INIT's bytes (sys_init's in them since 0.81;
INIT_MAX = $5B1                 ;  the plain disk's, no feedback line: 11 less)
.else
INIT_MAX = $5A6
.endif                          ; (filebuf's first part; FBUF the rest)
        .assert __INIT_SIZE__ >= INIT_MAX, lderror, "INIT: less than INIT_MAX (filebuf short)"
        .segment "FBUF"
        .res FILE_MAX - INIT_MAX

; ---------------------------------------------------------------------------
        .segment "SPRITES"
        .res $C0                ; the pointer, the scope, the envelope
; the fourth block is spare: a table here makes the file shorter (0.49)
pw_pct: .byte 0, 6, 13, 19, 25, 31, 38, 44, 50, 56, 63, 69, 75, 81, 88, 94
spr_spare:
; menu.inc's cl_cap and cl_get (0.81: the shared clipboard)
; cl_get: E from the shared clipboard to clip_row (as a COPY there)
cl_get: lda #12
        jsr clip_g0
        lda #'E'
        ldx #<clip_row
        ldy #>clip_row
        jsr clip_get
        bcs :+
        lda #$FF
        sta clip_ok
:       rts
; cl_cap: CHROUT's byte A to filebuf (X, Y kept)
cl_cap: stx cl_x
        ldx cl_n
        cmp #'a'
        bcc :+
        and #$DF
:       sta filebuf,x
        inc cl_n
        ldx cl_x
        clc
        rts
        .res $40 - 16 - (* - spr_spare)
        .assert * = $3800, error, "sprites must end at the font (cl_pe, cl_cap: in the spare block)"

; The font: at $3800 (kling.cfg), where the VIC-II sees RAM

        .segment "FONT"
font:   .incbin "chars14_mac.bin", 0, $E0*8
        ; $E0-$E3 (unused in chars14_mac): the waveforms, ink on paper
        .byte $FF, $E7, $DB, $DB, $BD, $BD, $7E, $FF   ; $E0: triangle
        .byte $FF, $FD, $F9, $F5, $ED, $DD, $BC, $FF   ; $E1: sawtooth
        .byte $FF, $87, $B7, $B7, $B7, $B7, $30, $FF   ; $E2: pulse
        .byte $FF, $BD, $AD, $29, $45, $6C, $EE, $FF   ; $E3: noise
        .incbin "chars14_mac.bin", $E4*8
        .assert font = $3800, error, "the font must be at $3800"

; ---------------------------------------------------------------------------

        .segment "BSS"

fx_count:   .res 1              ; effects in the table
idea_n:     .res 1              ; ideas (fx_count,x with X = lmode)
orig_count: .res 1              ; effects in the loaded table
fx_tab:     .res 256*12         ; the table being edited (the driver reads
                                ; it); row 255 is the spare (SCRATCH)
        .segment "BSS2"         ; ($C000: EDITOR)
orig_tab:   .res MAX_FX*12      ; the table as loaded
        .segment "BSS"
fx_names:   .res 256*8          ; names, PETSCII

frame:    .res 1                ; + 1 every video frame
ntsc_cnt: .res 1
drive:    .res 1
chain:    .res 1                ; 1: play the chain too
sel:      .res 1                ; the chosen effect
isel:     .res 1                ; the chosen idea (sel,x)
ltop:     .res 1                ; first effect on the list
itop:     .res 1                ; first idea on it (ltop,x)
sid8580:  .res 1
cp_to:    .res 1
sr_x:     .res 1
quit_after: .res 1              ; 1: quit once the save is done
q_go:     .res 1
qi:       .res 1
names_dirty: .res 1             ; a name changed since the load or save
cp_new:   .res 1
sbuf:     .res 24               ; scope samples
sc_gap:   .res 1
sc_env:   .res 1
sc_prev:  .res 1
sc_to:    .res 1
sc_y:     .res 1
bt_i:     .res 1
bt_k0:    .res 1
bt_k1:    .res 1                ; the SID: 1 an 8580, 0 a 6581
lmode:    .res 1                ; the list shows 0: effects, 1: ideas
kind:     .res 1                ; the kind of ideas M makes
arm:      .res 1                ; 1: STORE, 2: RECALL clicked, 3: NEXT
rnd:      .res 2
rx:       .res 1
pm_n:     .res 2
r_lo:     .res 1
vt:       .res 2
ibuf:     .res 12
nbuf:     .res 8
nk:       .res 1
mi:       .res 1
mj:       .res 1
nkind:    .res 1
nwave:    .res 1
nph:      .res 1
ndur:     .res 1
ndir:     .res 1
ngrp:     .res 1
nlen:     .res 1
nd:       .res 2
ndig:     .res 1
dv:       .res 2
dvs:      .res 1
br_row:   .res 1
br_len:   .res 1
idea_tab:   .res IDEA_MAX*12
idea_names: .res IDEA_MAX*8
slot_used:  .res 256            ; bits 0-3: slots A-D hold something
slots:      .res MAX_FX*48      ; 4 slots of 12 bytes per effect
field:    .res 1                ; the chosen field
scratch_of: .res 1              ; the effect copied to the spare row
scratch_idea: .res 1            ; 1: scratch_of is an idea
pl_chain: .res 1
joy_now:  .res 1                ; joystick lines pressed this frame
joy_prev: .res 1
joy_dir:  .res 1                ; the direction held
joy_rep:  .res 1                ; frames to the next repeat
mb_now:   .res 1                ; mouse buttons
mb_prev:  .res 1
mb_edge:  .res 1
drag_on:  .res 1
drag_acc: .res 1
drag_dist: .res 2
ds_dir:   .res 1
scroll_dir: .res 1
scroll_rep: .res 1
hex_on:   .res 1                ; typing a hex value
hex_len:  .res 1
hex_neg:  .res 1
hex_d:    .res 4
pmode:    .res 1                ; typing a file name: 1 load, 2 save, 3 export
pname:    .res NAME_MAX         ; the name typed (PETSCII)
plen = le_len                   ; its length (lineed.inc)
arg_n:    .res 1                ; take_args: the drive's number
ext_add:  .res 1                ; 1: add_ext added the extension
fname:    .res NAME_MAX         ; the table's name
nshow:    .res 1                ; its length shown (without the extension)
flen:     .res 1
stbuf:    .res 40               ; the drive status line
stlen:    .res 1
st_y:     .res 1
cmdbuf:   .res 32               ; a file name or command with prefix, suffix
suf_lo:   .res 1
suf_hi:   .res 1
nfx:      .res 1
cnt2:     .res 2
od_pad:   .res 1
msg_t:    .res 1                ; frames until the status line comes back
li:       .res 1
vi:       .res 1
fi:       .res 1
adj:      .res 1
addp:     .res 1
cnt:      .res 2
dst:      .res 2
off:      .res 2
off2:     .res 2
fv:       .res 2
nv:       .res 2
dl:       .res 2
mx:       .res 2
sgn:      .res 1
m_a:      .res 2
m_b:      .res 2
m_r:      .res 4
obuf:     .res 7
pc_v:     .res 1
