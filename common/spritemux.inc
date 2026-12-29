; ===========================================================================
; spritemux.inc - the sprite multiplexer: up to 64 virtual sprites shown
; on a few hardware sprites, each used again further down the frame
; (docs/SPRITES.md). It runs in RASTER's display list (common/raster.inc,
; with RS_SOON): mux_build writes the frame's list, a program's own list
; (the template: its splits, KERNAL, END) with the multiplexer's IRQ
; points merged in, line by line.
;
; Once a frame, in the main loop (never while the list it last built is
; not yet shown: wait for rs_frame to change after rs_set):
;   the program fills mux_y, mux_xl, mux_xh (bit 8 of x), mux_col,
;   mux_ptr (0 - mux_n-1: the sprite's Y and X registers' values, its
;   colour, its pointer), mux_n (0-MUX_N) and mux_h (21, or 42 Y-expanded);
;   jsr mux_build   X/Y the template: the virtual sprites sorted by Y
;                   (insertion sort on the last frame's order), given
;                   hardware sprites round robin, the frame's list built
;                   in the other of two buffers; X/Y that list for rs_set.
;                   mux_shown, mux_dropped: how many this frame.
;   jsr mux_init    at the start (the order 0, 1, 2 ...).
;
; A hardware sprite is used again only MUX_GAP lines and more below the
; end of its last use (21 or 42 lines), and when its registers can be
; written in time: an IRQ point (a SOON and a CALL) is put MUX_LEAD lines
; before a sprite's top, the sprites due at about the same line written in
; the same IRQ (a group). A sprite that cannot be given one is dropped for
; this frame, and comes first among those within MUX_T lines of it in the
; next: in a band with more sprites than hardware ones they take turns
; (flicker, never a sprite torn). Writes per sprite: colour, pointer, X,
; Y last, so a late one is not shown rather than torn.
;
; Before the include (RS_SOON = 1 and raster.inc too):
;   MUX_N     the most virtual sprites (8-64)
;   MUX_HW0   the first hardware sprite used, MUX_HWN how many (0 and 8
;             by default: BALLS 1 and 7, the pointer on sprite 0)
;   MUX_EX    defined: each virtual sprite its own size: mux_ex, 0 as it
;             is, 1 expanded (both ways, 42 lines); mux_h is not used. The
;             hardware sprite free first is taken, not the next in turn
;   MUX_ZP    2 bytes of zero page (mux_build's list pointer)
;   MUX_SPTR  the sprite pointers (the screen + $3F8)
; The template: a list of WAIT, SOON, POKE, POKES, CALL, KERNAL entries
; and END, no JUMP; mux_build puts a POKES and CALL mux_top first (line 0)
; and goes on in a second page with a JUMP when the first is full: 2 lists
; of MUX_LIST bytes in BSS. The registers by its own names (MUX_...).
; ===========================================================================

.ifndef MUX_HW0
MUX_HW0 = 0
.endif
.ifndef MUX_HWN
MUX_HWN = 8 - MUX_HW0
.endif
.assert MUX_N >= MUX_HWN && MUX_N <= 64, error, "MUX_N: 8-64"
MUX_HWM  = ((1 << MUX_HWN) - 1) << MUX_HW0  ; the hardware sprites' bits
MUX_G    = MUX_N - MUX_HWN + 1  ; groups (IRQ points) at most, the top's too
MUX_LIST = 8 + 6 * MUX_G + 112  ; a list: the top, the groups, the template
MUX_SPX  = $D000                ; the VIC-II: sprite 0's X (then Y, 1's ...)
MUX_XMSB = $D010                ; bit 8 of each X
MUX_EN   = $D015                ; sprites on
MUX_COL  = $D027                ; sprite 0's colour
.ifndef MUX_LEAD
MUX_LEAD = 2                    ; lines: a sprite's writes done before its top
.endif
.ifdef MUX_EX
MUX_OVH  = 5                    ; lines: from the IRQ's line to the first write
MUX_YEXP = $D017
MUX_XEXP = $D01D
.else
MUX_OVH  = 4
.endif
MUX_POST = 2                    ;  from a group's last write to the next IRQ
MUX_T    = 4                    ; lines: the sort's tolerance (the turns)
.ifndef MUX_GAP
MUX_GAP  = 1                    ; lines between two uses of a sprite
.endif

; mux_init: the order 0, 1 ... (none shown yet)
mux_init:
        ldx #MUX_N-1
:       txa
        sta mux_ord,x
        lda #0
        sta mux_dr,x
        dex
        bpl :-
        lda #0
        sta mux_on
        sta mux_cur
        lda #1
        sta mux_bk
        rts

; mux_top: CALL at the frame's top (line 0): the first group, the hardware
; sprites on that are used
mux_top:
        ldx mux_cur
        lda mx_ib,x
        sta mx_i
        lda mx_gb,x
        sta mx_g
        lda MUX_EN
        and #<~MUX_HWM
        ora mux_en,x
        sta MUX_EN
        ; (on to mux_grp)

; mux_grp: CALL at a group's line: its sprites' registers
mux_grp:
        ldx mx_g
        inc mx_g
        lda MUX_XMSB
        and #<~MUX_HWM
        ora g_msb,x
        sta MUX_XMSB
.ifdef MUX_EX
        lda MUX_XEXP
        and #<~MUX_HWM
        ora g_ex,x
        sta MUX_XEXP
        sta MUX_YEXP            ; (no sprite written now is being shown)
.endif
        ldy g_n,x
        beq @r
        sty mx_c
        ldx mx_i
@l:     ldy t_h,x               ; (55 cycles a sprite)
        lda t_c,x
        sta MUX_COL,y
        lda t_p,x
        sta MUX_SPTR,y
        ldy t_h2,x
        lda t_x,x
        sta MUX_SPX,y
        lda t_y,x
        sta MUX_SPX+1,y         ; (Y last: a late one is not shown)
        inx
        dec mx_c
        bne @l
        stx mx_i
@r:     rts

; mux_build: X/Y the template -> X/Y the frame's list
mux_build:
        stx mx_tp+1
        sty mx_tp+2
        stx mx_tq+1
        sty mx_tq+2
        lda mux_bk              ; the other buffer
        eor #1
        sta mux_bk
        jsr mx_count
        jsr mx_sort
        jsr mx_assign
        jsr mx_emit
        jsr mx_turns
        lda mux_bk
        asl a
        tax
        ldy mx_lh,x
        lda mx_ll,x
        tax
        rts

; mx_count: mux_n changed: the new ones at the order's end, those gone
; taken out (the rest keeps its order)
mx_count:
        lda mux_n
        cmp mux_on
        beq @r
        bcc @less
        ldx mux_on              ; more: n_on ... n-1 at the end
:       txa
        sta mux_ord,x
        lda #0
        sta mux_dr,x
        inx
        cpx mux_n
        bcc :-
        bcs @r
@less:  ldx #0                  ; fewer: those below mux_n kept, in order
        ldy #0
:       lda mux_ord,x
        cmp mux_n
        bcs :+
        sta mux_ord,y
        iny
:       inx
        cpx mux_on
        bcc :--
@r:     lda mux_n
        sta mux_on
        rts

; mx_sort: insertion sort by mux_y, from the last frame's order (nearly
; sorted: about 45 cycles a sprite, 25 more for each place moved); one
; moves up only past those more than MUX_T lines below it, so a sprite
; put first among its neighbours (mx_turns) stays there
mx_sort:
        ldx #1
        cpx mux_n
        bcs @r
@i:     ldy mux_ord,x
        sty ms_v
        lda mux_y,y
        clc
        adc #MUX_T
        bcc :+
        lda #$FF
:       sta ms_k
        stx ms_i
@j:     ldy mux_ord-1,x
        lda ms_k
        cmp mux_y,y
        bcs @put
        tya
        sta mux_ord,x
        dex
        bne @j
@put:   lda ms_v
        sta mux_ord,x
        ldx ms_i
        inx
        cpx mux_n
        bcc @i
@r:     rts

; mx_assign: down the order, each sprite the next hardware one (round
; robin: the one free the longest), in the group being built or a new one
; at a later line; or dropped. Times in raster lines (8 bits, at most 255)
mx_assign:
        ldx mux_bk
        lda mx_ib,x
        sta ma_t                ; the next sprite's place in the tables
        lda mx_gb,x
        sta ma_g                ; the group's
        tax
        lda #0
        sta g_n,x               ; the top group: written at line 0
        sta g_msb,x
.ifdef MUX_EX
        sta g_ex,x
        sta ma_ex
.endif
        sta ma_n
        sta ma_ring
        sta ma_msb
        sta ma_en
        sta mux_shown
        sta mux_dropped
        sta ma_i
        lda #MUX_OVH
        sta ma_s                ; its writes start then
        ldx #MUX_HWN-1
:       sta ma_free,x           ; (free from the start)
        dex
        bpl :-
        lda mux_n
        bne @next
        ldx mux_bk              ; none: the last ones off
        sta mux_en,x
        rts
@next:  ldx ma_i
        ldy mux_ord,x
        sty ma_v
.ifdef MUX_EX
        ldx ma_ring             ; the next in turn, if well free; else the
        lda ma_free,x           ;  one free first
        adc #8                  ; (C either way)
        bcs @f0
        cmp mux_y,y
        bcc @f2
@f0:    ldx #MUX_HWN-1
@f:     stx ma_ring
        lda ma_free,x
@f1:    dex
        bmi @f2
        cmp ma_free,x
        bcc @f1
        beq @f1
        bcs @f
@f2:
.endif
        ldx ma_ring
        ; join the group? free by its writes' start, and written in time:
        ; s + m + m/2 + 1 + MUX_LEAD <= y
        lda ma_free,x
        cmp ma_s
        beq :+
        bcs @new
:       ldx ma_g
        lda g_n,x
        lsr a
        clc
        adc g_n,x
        adc ma_s
        bcs @new
        adc #1 + MUX_LEAD
        bcs @new
        cmp mux_y,y
        beq @join
        bcc @join
        ; a new group: as late as it can (y - MUX_LEAD - 1 the writes'
        ; start), not before the last one is done
@new:   ldx ma_g
        lda g_n,x               ; the last group done: s + m + m/2 + POST
        lsr a
        clc
        adc g_n,x
        adc ma_s
        bcs @drop
        adc #MUX_POST + MUX_OVH ; (the next writes' start, at the earliest)
        bcs @drop
        sta ma_dn
        lda mux_y,y
        sec
        sbc #MUX_LEAD + 1
        bcc @drop
        cmp ma_dn
        bcs :+
        lda ma_dn                ; (later: when the last group is done)
:       sta ma_w                ; the writes' start
        sec                     ; written in time: start + 1 + LEAD <= y
        adc #MUX_LEAD           ;  (C set: + 1)
        bcs @drop
        cmp mux_y,y
        beq :+
        bcs @drop
:       ldx ma_ring             ; and free by then
        lda ma_free,x
        cmp ma_w
        beq :+
        bcs @drop
:       lda ma_w                ; the group: its line, empty
        sta ma_s
        ldx ma_n
        sec
        sbc #MUX_OVH
        sta mx_ge,x             ; (the line, by group: mx_emit's)
        inc ma_n
        inc ma_g
        ldx ma_g
        lda #0
        sta g_n,x
        beq @join
@drop:  lda #1
        sta mux_dr,y
        inc mux_dropped
        jmp @n
@join:  ldx ma_g                ; sprite v into the group
        inc g_n,x
        ldx ma_ring
        lda mux_y,y             ; free from y + h + 1 + gap
        clc
.ifdef MUX_EX
        pha
        lda mux_ex,y
        lsr a                   ; (C: expanded)
        pla
        bcc @h1
        clc
        adc #21
        bcs @hf
@h1:    adc #21
        bcs @hf
.else
        adc mux_h
        bcs @hf
.endif
        adc #1 + MUX_GAP
        bcc :+
@hf:    lda #$FF
:       sta ma_free,x
        lda #0
        sta mux_dr,y
        lda mx_hwb,x            ; its bit: X msb, on
        ora ma_en
        sta ma_en
        lda mx_hwb,x
        eor #$FF
        and ma_msb
        sta ma_msb
        lda mux_xh,y
        lsr a
        bcc :+
        lda mx_hwb,x
        ora ma_msb
        sta ma_msb
:
.ifdef MUX_EX
        lda mx_hwb,x            ; its bit: expanded
        eor #$FF
        and ma_ex
        sta ma_ex
        lda mux_ex,y
        beq :+
        lda mx_hwb,x
        ora ma_ex
        sta ma_ex
:       ldx ma_g
        lda ma_ex
        sta g_ex,x
.endif
        ldx ma_g
        lda ma_msb
        sta g_msb,x
        ldx ma_t                ; the tables
        lda ma_ring
        clc
        adc #MUX_HW0
        sta t_h,x
        asl a
        sta t_h2,x
        lda mux_xl,y
        sta t_x,x
        lda mux_y,y
        sta t_y,x
        lda mux_col,y
        sta t_c,x
        lda mux_ptr,y
        sta t_p,x
        inc ma_t
        inc mux_shown
        ldx ma_ring             ; the next hardware sprite
        inx
        cpx #MUX_HWN
        bcc :+
        ldx #0
:       stx ma_ring
@n:     inc ma_i
        lda ma_i
        cmp mux_n
        bcs :+
        jmp @next
:       ldx mux_bk
        lda ma_en
        sta mux_en,x
        rts

; mx_emit: the list: POKES mux_cur, CALL mux_top, then the template's
; entries with a SOON and a CALL mux_grp for each group before the first
; WAIT or SOON below its line (or the END)
mx_emit:
        lda mux_bk
        asl a
        tax
        lda mx_ll,x
        sta MUX_ZP
        lda mx_ll+1,x
        sta MUX_ZP+1
        ldy #7                  ; POKES mux_cur, 1, k; CALL mux_top
:       lda mx_head,y
        sta (MUX_ZP),y
        dey
        bpl :-
        ldy #5
        lda mux_bk
        sta (MUX_ZP),y
        ldy #8
        lda #0
        sta me_g                ; the groups emitted
        sta me_t                ; the template's place
@e:     ldx me_t                ; the entry: its length, and a line?
        jsr mx_tb
        sta me_lo
        inx
        jsr mx_tb
        sta me_hi
        cmp #2
        bcc @wait               ; WAIT: a line
        bne @lcall
        lda me_lo               ; an op
        beq @end
        cmp #RSOP_SOON
        beq @soon
        cmp #RSOP_POKES
        bne @l4                 ; (KERNAL 2: 4 for AT, LATE, the rest)
        inx                     ; POKES: 5 + n
        inx
        inx
        jsr mx_tb
        clc
        adc #5
        bne @len
@l4:    cmp #RSOP_KERNAL
        beq @lcall
        lda #4
        bne @len
@lcall: lda me_hi               ; CALL 2, POKE 3
        cmp #$D0
        lda #2
        bcc @len
        lda #3
        bne @len
@soon:  ldx me_t                ; its line
        inx
        inx
        jsr mx_tb
        sta me_lo
        inx
        jsr mx_tb
        sta me_hi
        lda #4
        pha
        bne @lin
@wait:  lda #2
        pha
@lin:   lda me_hi               ; the groups above that line first
        bne :+
        lda me_lo
        jsr mx_groups
        jmp :++
:       lda #$FF
        jsr mx_groups
:       pla
@len:   sta me_n                ; the entry copied (a new page if need be)
        jsr mx_room
        jsr mx_copy
        jmp @e
@end:   lda #$FF                ; the rest, then END
        sec
        jsr mx_grp1
        lda #2
        sta me_n
        jsr mx_room
        lda #RSOP_END
        jsr mx_put
        lda #2
        jmp mx_put

; mx_groups: the groups not yet emitted whose line is below A (A $FF:
; all)
mx_groups:
        clc
mx_grp1:
        sta me_w
        php
@g:     lda me_g
        cmp ma_n
        bcs @r
        tax
        lda me_w
        plp
        php
        bcs :+                  ; (all)
        lda mx_ge,x
        cmp me_w
        bcs @r
:       lda #6
        sta me_n
        jsr mx_room
        lda #RSOP_SOON          ; SOON line, CALL mux_grp
        sta (MUX_ZP),y
        iny
        lda #2
        sta (MUX_ZP),y
        iny
        ldx me_g
        lda mx_ge,x
        sta (MUX_ZP),y
        iny
        lda #0
        sta (MUX_ZP),y
        iny
        lda #<mux_grp
        sta (MUX_ZP),y
        iny
        lda #>mux_grp
        sta (MUX_ZP),y
        iny
        inc me_g
        bne @g
@r:     plp
        rts

; mx_copy: me_n bytes of the template from me_t to the list
mx_copy:
        ldx me_t
mx_tq:  lda $FFFF,x
        sta (MUX_ZP),y
        iny
        inx
        dec me_n
        bne mx_tq
        stx me_t
        rts

; mx_tb: A = the template's byte X
mx_tb:
mx_tp:  lda $FFFF,x
        rts

; mx_put: A at (MUX_ZP),Y, Y on
mx_put: sta (MUX_ZP),y
        iny
        rts

; mx_room: me_n bytes in this page of the list, else a JUMP to the next
; byte, there from 0
mx_room:
        tya
        clc
        adc me_n
        bcs :+
        cmp #256 - 4
        bcc @r
:       tya                     ; the JUMP's target: MUX_ZP + Y + 4
        clc
        adc #4
        sta me_lo
        lda MUX_ZP+1
        adc #0
        sta me_hi
        lda me_lo
        clc
        adc MUX_ZP
        sta me_lo
        bcc :+
        inc me_hi
:       lda #RSOP_JUMP
        jsr mx_put
        lda #2
        jsr mx_put
        lda me_lo
        jsr mx_put
        lda me_hi
        jsr mx_put
        lda me_lo
        sta MUX_ZP
        lda me_hi
        sta MUX_ZP+1
        ldy #0
@r:     rts

; mx_turns: each sprite dropped put first among those just before it
; within MUX_T lines of it that were shown: shown first in the next frame
mx_turns:
        lda mux_dropped
        beq @r
        ldx #1
@i:     cpx mux_n
        bcs @r
        ldy mux_ord,x
        lda mux_dr,y
        beq @n
        sty ms_v
        stx ms_i
        lda mux_y,y
        sec
        sbc #MUX_T
        bcs :+
        lda #0
:       sta ms_k
@j:     ldy mux_ord-1,x
        lda mux_dr,y
        bne @put
        lda mux_y,y
        cmp ms_k
        bcc @put
        tya
        sta mux_ord,x
        dex
        bne @j
@put:   lda ms_v
        sta mux_ord,x
        ldx ms_i
@n:     inx
        bne @i
@r:     rts

mx_head: .byte RSOP_POKES, 2, <mux_cur, >mux_cur, 1, 0, <mux_top, >mux_top
mx_ib:  .byte 0, MUX_N          ; the tables' halves, by buffer
mx_gb:  .byte 0, MUX_G
mx_ll:  .byte <mux_l0, >mux_l0, <mux_l1, >mux_l1
mx_lh = mx_ll + 1
mx_hwb: .repeat MUX_HWN, i
        .byte 1 << (MUX_HW0 + i)
        .endrepeat

        .segment "BSS"
mux_y:    .res MUX_N            ; the virtual sprites (the program's)
mux_xl:   .res MUX_N
mux_xh:   .res MUX_N
mux_col:  .res MUX_N
mux_ptr:  .res MUX_N
mux_n:    .res 1
mux_h:    .res 1
mux_shown: .res 1
mux_dropped: .res 1
mux_ord:  .res MUX_N            ; the order, by Y
mux_dr:   .res MUX_N            ; 1: dropped this frame
mux_on:   .res 1                ; mux_n as last built
mux_cur:  .res 1                ; the buffer shown (the list's POKES)
mux_bk:   .res 1                ; the buffer last built
mux_en:   .res 2                ; the hardware sprites on, by buffer
mx_i:     .res 1                ; (the IRQ: the next sprite, group, count)
mx_g:     .res 1
mx_c:     .res 1
t_h:      .res 2*MUX_N          ; by buffer, in the order written: the
t_h2:     .res 2*MUX_N          ;  hardware sprite (and x 2), X, Y,
t_x:      .res 2*MUX_N          ;  colour, pointer
t_y:      .res 2*MUX_N
t_c:      .res 2*MUX_N
t_p:      .res 2*MUX_N
g_n:      .res 2*MUX_G          ; by buffer, the groups: sprites, X msb
g_msb:    .res 2*MUX_G
.ifdef MUX_EX
mux_ex:   .res MUX_N            ; 1: expanded (the program's)
g_ex:     .res 2*MUX_G          ; by buffer, the groups: expanded
ma_ex:    .res 1
.endif
mx_ge:    .res MUX_G            ; (mux_build: each group's line)
ma_free:  .res 8                ; each hardware sprite free from
ma_t:     .res 1
ma_g:     .res 1
ma_n:     .res 1
ma_i:     .res 1
ma_v:     .res 1
ma_s:     .res 1
ma_dn:     .res 1
ma_w:     .res 1
ma_ring:  .res 1
ma_msb:   .res 1
ma_en:    .res 1
ms_v:     .res 1
ms_k:     .res 1
ms_i:     .res 1
me_g:     .res 1
me_t:     .res 1
me_lo:    .res 1
me_hi:    .res 1
me_n:     .res 1
me_w:     .res 1
mux_l0:   .res MUX_LIST         ; the two lists
mux_l1:   .res MUX_LIST
        .segment "CODE"
