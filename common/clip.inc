; ===========================================================================
; clip.inc - the clipboard (docs/CLIPBOARD.md): copy and paste between
; programs. Two stores, the same bytes in each: the RAM clip, one page
; under the I/O (MEM_CLIP, $DD00-$DDFF, every machine), and with xdos64
; and an REU the REU clip (CB_PAGES pages in XDOS's partition, RX_CLIP).
; A put writes both (the RAM clip as much as fits: the `cut` flag); a get
; reads the newer by its serial.
;
; A program (the calls; one block, cb_blk, CB_BLK bytes, holds their
; arguments and answers):
;
;   clip_put   A the type ('T' text first), X/Y the bytes, cb_len their
;              length: a new clipboard's first flavour (not written yet)
;   clip_add   the same: one more flavour (3 at most)
;   clip_done  written; carry set: cut (the last store's: the REU's when
;              there)
;   clip_clear the clipboard emptied
;   clip_get   A the type, X/Y the buffer, cb_max its room, cb_off where in
;              the flavour to start (0): cb_len the bytes that came; carry
;              set: not there (cb_len 0). The header read (cb_hdr: CH_N
;              flavours, CH_TAB their types and lengths, CH_FLAG) whether
;              or not the type is there; cb_max 0: only that
;   clip_g0    (CLIP_GET0 = 1) A: cb_max = A, cb_off = 0, before a get
;
; With xdos64 there ("XU" at XSIG) and an REU, its cb_ask does it (both
; stores, in the REU's window: RXLIB); without them (carry set, A = 0),
; this file's own copy of the same code (the RAM clip alone) unless
; CLIP_XDOS_ONLY = 1 (then: carry set, no clipboard). CLIP_PUT = 1 for
; the put calls (a program that only pastes leaves them out). The
; includer may give CB_ZP (2 bytes of zero page, kept: ZP_FREE by default)
; and may give CB_BLK_AT, where the block is (else BSS). Needs sys.inc
; ultapi.inc's names when there (else its own copy). Buffers anywhere in RAM but under the I/O.
;
; xdos64 (CLIP_LIB = 1, in RXLIB): cbc, the core, with the REU clip
; (CB_REU), on its own copy of the caller's block; cb_ask.
;
; The core runs with the interrupts off; the RAM clip with $01 = $34 (all
; RAM, the I/O out) for the moment of each copy; the REU's DMA with $35.
; ===========================================================================

CB_VER    = 1
CBA_GET   = 0                   ; cb_ask's actions (A)
CBA_PUT   = 1                   ;  (clip_clear: a put of no flavours)
CBE_NONE  = 1                   ; carry set: A (the stub's 0: no library)

CB_HDR    = 0                   ; the block: the header read or made (20)
CB_TYPE   = 20                  ; get: the type
CB_ADR    = 21                  ;  the buffer
CB_MAX    = 23                  ;  its room
CB_OFF    = 25                  ;  from where in the flavour
CB_LEN    = 27                  ;  the bytes that came (put: clip_add's in)
CB_N      = 29                  ; put: the flavours, 0-3
CB_TAB    = 30                  ;  each: the type, the address, the length
CB_BLK    = CB_TAB + 3*5

CH_SER    = 3                   ; the header: "CB", CB_VER, the serial (2),
CH_LEN    = 5                   ;  the flavours' bytes (2), their sum (2),
CH_SUM    = 7                   ;  the flags, how many, then a type and its
CH_FLAG   = 9                   ;  length (2) each
CH_N      = 10
CH_TAB    = 11
CHF_CUT   = 1                   ; a flavour shortened to fit

.ifndef CLIP_LIB
CLIP_LIB = 0
.endif
.ifndef CLIP_PUT
CLIP_PUT = CLIP_LIB
.endif
.ifndef CLIP_XDOS_ONLY
CLIP_XDOS_ONLY = 0
.endif
CB_REU = CLIP_LIB
.ifdef ULT_API                  ; xdos64's names (ultapi.inc), else ours
CB_XSTUB  = XSTUB               ;  (as turbo.inc's TB_XSIG: a program
CB_XSIG   = XSIG                ;  without ultapi.inc, whose names may
CB_XFN    = XFN                 ;  clash with its own)
CB_FN     = uf_cb_ask
        .assert XSTUB = $CE00 .and XSIG = $CDFE .and XFN = $CC0E .and uf_cb_ask = 36, error, "clip.inc: its copy of ultapi.inc's names"
.else
CB_XSTUB  = $CE00               ; ultapi.inc's XSTUB
CB_XSIG   = $CDFE               ;  XSIG
CB_XFN    = $CC0E               ;  XFN
CB_FN     = 36                  ;  uf_cb_ask
.endif
.ifndef CB_ZP
CB_ZP = ZP_FREE                 ; (kept by the program's copy; the library
.endif                          ;  gives its own)
        .assert <MEM_CLIP = 0, error, "MEM_CLIP: on a page"

; ---------------------------------------------------------------------------
; The program's side: the calls

.if !CLIP_LIB
  .ifdef CB_BLK_AT
cb_blk  = CB_BLK_AT
  .else
        .pushseg
        .segment "BSS"
  .if CLIP_PUT
cb_blk: .res CB_BLK
  .else
cb_blk: .res CB_TAB             ; (no put list)
  .endif
        .popseg
  .endif
cb_type = cb_blk + CB_TYPE
cb_max  = cb_blk + CB_MAX
cb_off  = cb_blk + CB_OFF
cb_len  = cb_blk + CB_LEN
cb_hdr  = cb_blk + CB_HDR
cbk     = cb_blk

  .if CLIP_PUT
clip_clear:
        lda #0
        sta cb_blk+CB_N
        beq clip_done
clip_put:
        pha
        lda #0
        sta cb_blk+CB_N
        pla
clip_add:
        pha
        txa
        pha
        lda cb_blk+CB_N         ; (5 bytes an entry)
        asl a
        asl a
        adc cb_blk+CB_N
        tax
        pla
        sta cb_blk+CB_TAB+1,x
        pla
        sta cb_blk+CB_TAB,x
        tya
        sta cb_blk+CB_TAB+2,x
        lda cb_len
        sta cb_blk+CB_TAB+3,x
        lda cb_len+1
        sta cb_blk+CB_TAB+4,x
        inc cb_blk+CB_N
        rts
clip_done:
        lda #CBA_PUT
        bne clip_call
  .endif

  .ifdef CLIP_GET0
; clip_g0: cb_max = A, cb_off = 0: a get from the start (a program that
; never reads from the middle, CLIP_GET0 = 1)
clip_g0:
        sta cb_max
        lda #0
        sta cb_max+1
        sta cb_off
        sta cb_off+1
        rts
  .endif
clip_get:
        sta cb_type
        stx cb_blk+CB_ADR
        sty cb_blk+CB_ADR+1
        lda #CBA_GET
; clip_call: A the action, on cb_blk: the library's, else our own
clip_call:
        ldx CB_XSIG
        cpx #'X'
        bne @own
        ldx CB_XSIG+1
        cpx #'U'
        bne @own
        pha
        lda #CB_FN
        sta CB_XFN
        pla
        pha
        ldx #<cb_blk
        ldy #>cb_blk
        jsr CB_XSTUB
        tax                     ; (0: no library there, or an older one)
        pla
        bcc @r
        cpx #0                  ; (carry stays set)
        bne @r
@own:
  .if CLIP_XDOS_ONLY
        sec
@r:     rts
  .else
        jmp cbc
@r:     rts
  .endif
.endif

; ---------------------------------------------------------------------------
; The library's side: cb_ask, A the action, cb_bp the caller's block (put
; there by xdos64's xb_ask from X/Y; the stub: the interrupts off, $35,
; uci_ptr kept)

.if CLIP_LIB
        .pushseg
        .segment "CBVARS"
cbk:    .res CB_BLK             ; the caller's block, a copy
cb_bp:  .res 2                  ; where it is
        .popseg
cb_ask: pha
        clc
        jsr cb_cp
        pla
        jsr cbc
        php
        sec
        jsr cb_cp
        plp
        lda #CBE_NONE           ; (for carry set: not 0, the stub's)
        rts
; cb_cp: carry clear the caller's block to cbk; set its answers back
; (up to CB_TAB: a program that only pastes has no more)
cb_cp:  ldx cb_bp
        stx CB_ZP
        ldx cb_bp+1
        stx CB_ZP+1
        bcs @o
        ldy #CB_BLK-1
:       lda (CB_ZP),y
        sta cbk,y
        dey
        bpl :-
        rts
@o:     ldy #CB_TAB-1
:       lda cbk,y
        sta (CB_ZP),y
        dey
        bpl :-
        rts
.endif

; ---------------------------------------------------------------------------
; The core: cbc, A the action on the block cbk; carry set: not there
; (get) or cut (put). One code for both stores: cbc_mv moves bytes
; between the C64's memory and the store cb_st (0 the RAM clip, a CPU
; copy with $01 = $34; 1 the REU clip, a DMA, the library's only)

.if CLIP_LIB .or (CLIP_PUT .and (.not CLIP_XDOS_ONLY))
cb_h = cbk + CB_HDR

cbc:    sta cb_a
  .if !CLIP_LIB
        php                     ; (the interrupts as they were, at the end)
        pla
        sta cb_p
        sei
        lda R6510
        sta cb_01
        lda CB_ZP               ; CB_ZP kept for the program
        sta cb_z
        lda CB_ZP+1
        sta cb_z+1
  .endif
        jsr cbc_pick
        lda cb_a
        beq :+
        jmp cbc_put
:

; get: the flavour cb_type, from cb_off, at most cb_max bytes
        bcc :+
        lda #0                  ; (none: no flavours in cb_hdr)
        sta cb_h+CH_N
        beq cbc_none
:
        jsr cbc_hpos            ; its place: after the header and the ones
        ldy #CH_TAB             ;  before it
        ldx cb_h+CH_N
@f:     lda cb_h,y
        cmp cbk+CB_TYPE
        beq cbc_hit
        jsr cbc_pl
        iny
        iny
        iny
        dex
        bne @f
cbc_none:
        lda #0
        sta cbk+CB_LEN
        sta cbk+CB_LEN+1
        sec
  .if CLIP_LIB
        rts
  .else
        bcs cbc_end
  .endif
cbc_hit:
        lda cb_h+1,y            ; its length; from cb_off: the rest
        sec
        sbc cbk+CB_OFF
        sta cb_cnt
        lda cb_h+2,y
        sbc cbk+CB_OFF+1
        bcs :+
        lda #0                  ; (past its end: nothing)
        sta cb_cnt
:       sta cb_cnt+1
        lda cbk+CB_MAX          ; at most cb_max
        cmp cb_cnt
        lda cbk+CB_MAX+1
        sbc cb_cnt+1
        bcs :+
        lda cbk+CB_MAX
        sta cb_cnt
        lda cbk+CB_MAX+1
        sta cb_cnt+1
:       lda cb_cnt
        sta cbk+CB_LEN
        lda cb_cnt+1
        sta cbk+CB_LEN+1
        ldy #CB_OFF-CB_HDR-1    ; (cbc_pl: + cb_off)
        jsr cbc_pl
        lda cbk+CB_ADR
        sta CB_ZP
        lda cbk+CB_ADR+1
        sta CB_ZP+1
        lda #$91                ; (from the store)
        jsr cbc_mv
        clc
cbc_end:
  .if !CLIP_LIB
        lda cb_z                ; (carry kept)
        sta CB_ZP
        lda cb_z+1
        sta CB_ZP+1
        lda cb_p
        and #$04
        bne :+
        cli
:
  .endif
        rts

; put: a serial one more than the newest's; the RAM clip, then the REU's
cbc_put:
  .if CLIP_PUT
        inc cb_h+CH_SER         ; (none: from what was there)
        bne :+
        inc cb_h+CH_SER+1
:       lda #0
@st:    sta cb_st
        jsr cbc_wr
    .if CB_REU
        lda rxc_ok
        beq :+
        lda cb_st
        eor #1
        bne @st
:
    .endif
        lda cb_h+CH_FLAG        ; (the cut flag to carry)
        lsr a
  .endif
  .if CLIP_LIB
        rts
  .else
        jmp cbc_end
  .endif

  .if CLIP_PUT
; cbc_wr: the put's flavours to the store cb_st, each as much as fits after
; the ones before (cut), and their sum; the header last
cbc_wr: ldx #2
:       lda cb_sig,x
        sta cb_h,x
        dex
        bpl :-
        lda cbk+CB_N
        sta cb_h+CH_N
        sta cb_i
        lda #0
        sta cb_sum
        sta cb_sum+1
        ldx #4
:       sta cb_h+CH_LEN,x       ; (CH_LEN, CH_SUM, CH_FLAG)
        dex
        bpl :-
        jsr cbc_hpos            ; the room: the store's less 1 and the header
        eor #$FF
        sta cb_av
        jsr cbc_room
        sbc #0                  ; (carry clear: less 1)
        sta cb_av+1
        ldx #0                  ; X the put's entry, Y the header's
        ldy #CH_TAB
@f:     dec cb_i
        bmi @h
        lda cbk+CB_TAB,x
        sta cb_h,y
        lda cbk+CB_TAB+1,x
        sta CB_ZP
        lda cbk+CB_TAB+2,x
        sta CB_ZP+1
        lda cb_av               ; the room left >= its length: whole
        cmp cbk+CB_TAB+3,x
        lda cb_av+1
        sbc cbk+CB_TAB+4,x
        lda cbk+CB_TAB+3,x
        sta cb_cnt
        lda cbk+CB_TAB+4,x
        bcs :+
        lda #CHF_CUT            ; else what is left, cut
        sta cb_h+CH_FLAG
        lda cb_av
        sta cb_cnt
        lda cb_av+1
:       sta cb_cnt+1
        sta cb_h+2,y
        lda cb_cnt
        sta cb_h+1,y
        clc                     ; the length, the room left
        adc cb_h+CH_LEN
        sta cb_h+CH_LEN
        lda cb_cnt+1
        adc cb_h+CH_LEN+1
        sta cb_h+CH_LEN+1
        lda cb_av
        sec
        sbc cb_cnt
        sta cb_av
        lda cb_av+1
        sbc cb_cnt+1
        sta cb_av+1
        lda #$90                ; the bytes, then their sum
        jsr cbc_mv
        jsr cbc_sum
        txa
        adc #5                  ; (carry clear: cbc_sum)
        tax
        iny
        iny
        iny
        bne @f
@h:     lda cb_sum
        sta cb_h+CH_SUM
        lda cb_sum+1
        sta cb_h+CH_SUM+1
        jsr cbc_hlen
        lda #$90
        jmp cbc_mvh
  .endif

; cbc_pick: the newer store's header to cb_h, cb_st it; carry set: none
cbc_pick:
        lda #0
        sta cb_st
        jsr cbc_rd
  .if CB_REU
        lda rxc_ok              ; (carry kept)
        beq @r
        ror cb_v                ; (bit 7: the RAM clip not there)
        lda cb_h+CH_SER
        sta cb_s
        lda cb_h+CH_SER+1
        sta cb_s+1
        inc cb_st
        jsr cbc_rd
        bcs @ram1
        bit cb_v
        bmi @ok
        lda cb_h+CH_SER         ; the REU's when as new or newer: whole
        cmp cb_s
        lda cb_h+CH_SER+1
        sbc cb_s+1
        bcs @ok
@ram1:  dec cb_st               ; (the RAM clip's header again)
        jmp cbc_rd
@ok:    clc
@r:
  .endif
        rts

; cbc_rd: the store's header to cb_h, checked: the mark, 1-3 flavours, the
; end inside the store; the RAM clip's sum too. Carry set: none
cbc_rd: lda #20
        jsr cbc_h0
        lda #$91
        jsr cbc_mvh
        ldx #2
:       lda cb_h,x
        cmp cb_sig,x
        bne @no
        dex
        bpl :-
        ldx cb_h+CH_N
        dex
        cpx #3
        bcs @r
        jsr cbc_hpos            ; (cb_pos: the flavours' first byte)
        adc cb_h+CH_LEN
        lda cb_h+CH_LEN+1
        adc #0
        sta cb_t
        jsr cbc_room            ; (A > cb_t: inside)
        sbc cb_t
        bcc @no
        lda cb_st               ; the RAM clip: its sum
        bne @ok
        lda cb_pos
        sta CB_ZP
        lda #>MEM_CLIP
        sta CB_ZP+1
        lda cb_h+CH_LEN
        sta cb_cnt
        lda cb_h+CH_LEN+1
        sta cb_cnt+1
        sta cb_sum
        sta cb_sum+1            ; (0: the length < 256)
        jsr cbc_sum
        lda cb_sum
        cmp cb_h+CH_SUM
        bne @no
        lda cb_sum+1
        cmp cb_h+CH_SUM+1
        beq @ok
@no:    sec
@r:     rts
@ok:    clc
        rts

; cbc_hpos: cb_pos = A = the header's length (CH_TAB + 3 a flavour), carry
; clear; cbc_hlen: cb_cnt the same and cb_pos 0 (the DMA's for cb_h)
cbc_hpos:
        lda cb_h+CH_N
        sta cb_t
        asl a
        adc cb_t
        adc #CH_TAB
        sta cb_pos
        ldx #0
        stx cb_pos+1
        rts
cbc_hlen:
        jsr cbc_hpos
cbc_h0: sta cb_cnt
        lda #0
        sta cb_cnt+1
        sta cb_pos
        sta cb_pos+1
        rts

; cbc_room: A = the store's pages (1 or CB_PAGES), carry clear
cbc_room:
        lda #1
  .if CB_REU
        ldx cb_st
        beq :+
        lda #CB_PAGES
:
  .endif
        clc
        rts

; cbc_pl: cb_pos + the length at cb_h+1,Y
cbc_pl: lda cb_pos
        clc
        adc cb_h+1,y
        sta cb_pos
        lda cb_pos+1
        adc cb_h+2,y
        sta cb_pos+1
        rts

; cbc_sum: cb_sum + the cb_cnt bytes at CB_ZP (both changed), all RAM;
; X, Y kept, carry clear
cbc_sum:
        tya
        pha
        jsr cbc_in
        ldy #0
@l:     lda cb_cnt
        ora cb_cnt+1
        beq @e
        lda (CB_ZP),y
        clc
        adc cb_sum
        sta cb_sum
        bcc :+
        inc cb_sum+1
:       iny
        bne :+
        inc CB_ZP+1
:       lda cb_cnt
        bne :+
        dec cb_cnt+1
:       dec cb_cnt
        jmp @l
@e:     jsr cbc_out
        pla
        tay
        clc
        rts

; cbc_mv: A the way ($90 to the store, $91 from it), cb_cnt bytes, the
; C64's at CB_ZP, the store's at cb_pos; cb_pos then past them. X and Y
; kept. cbc_mvh: the same for cb_h
cbc_mvh:
        ldx #<cb_h
        stx CB_ZP
        ldx #>cb_h
        stx CB_ZP+1
cbc_mv: sta cb_dir
        txa
        pha
        tya
        pha
        lda cb_cnt
        ora cb_cnt+1
        beq @adv
  .if CB_REU
        lda cb_st
        beq @ram
        lda CB_ZP               ; the REU clip: one DMA
        sta REU_C64
        lda CB_ZP+1
        sta REU_C64+1
        lda cb_pos
        sta REU_ADDR
        lda rxc_pg
        clc
        adc #RX_CLIP
        adc cb_pos+1
        sta REU_ADDR+1
        lda rxc_pg+1
        sta REU_BANK
        lda cb_cnt
        sta REU_LEN
        lda cb_cnt+1
        sta REU_LEN+1
        lda #0
        sta REU_ACR
        lda cb_dir
        sta REU_CMD
        jmp @adv
@ram:
  .endif
        jsr cbc_in              ; the RAM clip: less than a page
        ldx cb_pos
        ldy #0
        lsr cb_dir
        bcc @w
@r:     lda MEM_CLIP,x
        sta (CB_ZP),y
        inx
        iny
        cpy cb_cnt
        bne @r
        beq @o
@w:     lda (CB_ZP),y
        sta MEM_CLIP,x
        inx
        iny
        cpy cb_cnt
        bne @w
@o:     jsr cbc_out
@adv:   lda cb_pos
        clc
        adc cb_cnt
        sta cb_pos
        lda cb_pos+1
        adc cb_cnt+1
        sta cb_pos+1
        pla
        tay
        pla
        tax
        rts

; cbc_in: all RAM ($34: the RAM clip seen); cbc_out: $01 as it was
cbc_in: lda #$34
  .if CLIP_LIB
        .byte $2C               ; (skips the lda)
cbc_out:
        lda #$35
  .endif
        sta R6510
        rts
  .if !CLIP_LIB
cbc_out:
        lda cb_01
        sta R6510
        rts
  .endif

cb_sig: .byte "CB", CB_VER

  .if CLIP_LIB
        .pushseg                ; (the library's: over ult_cbuf, used only
        .segment "CBVARS"       ;  inside an Ultimate call)
  .else
        .pushseg
        .segment "BSS"
  .endif
cb_a:   .res 1                  ; the action
cb_st:  .res 1                  ; the store: 0 the RAM clip, 1 the REU's
cb_dir: .res 1                  ; $90 to the store, $91 from it
cb_t:   .res 1
cb_i:   .res 1
cb_pos: .res 2                  ; in the store
cb_cnt: .res 2                  ; bytes to move, to sum
cb_av:  .res 2                  ; the room left (put)
cb_sum: .res 2
  .if CB_REU
cb_v:   .res 1                  ; bit 7: the RAM clip not there
cb_s:   .res 2                  ;  its serial
  .else
cb_p:   .res 1                  ; the flags at the call (I)
cb_01:  .res 1                  ; $01 at the call
cb_z:   .res 2                  ; CB_ZP at the call
  .endif
        .popseg

.elseif .not CLIP_XDOS_ONLY
; ---------------------------------------------------------------------------
; The small core: a program that only pastes (no CLIP_PUT), without an REU
; clip: the RAM clip's get alone, in 8 bits (it is a page). The same
; checks as the core's: the mark, 1-3 flavours, the length, the sum.
cb_h = cbk + CB_HDR

cbc:    php
        sei
        lda R6510
        pha
        lda cbk+CB_ADR          ; the buffer (in the code: no zero page)
        sta @st+1
        lda cbk+CB_ADR+1
        sta @st+2
        lda #$34                ; all RAM: the clip seen
        sta R6510
        ldx #CB_TYPE-CB_HDR-1   ; the header (its most) to cb_hdr
:       lda MEM_CLIP,x
        sta cb_h,x
        dex
        bpl :-
        ldx #2                  ; the mark
:       lda cb_h,x
        cmp cb_sig,x
        bne @no
        dex
        bpl :-
        lda cb_h+CH_N           ; 1-3 flavours
        tax
        dex
        cpx #3
        bcs @no
        sta cb_n
        asl a                   ; the header's length, 11 + 3n
        adc cb_n
        adc #CH_TAB
        sta cb_n                ; (now: where the flavours start)
        ldy cb_h+CH_LEN+1       ; and all of it in the page
        bne @no
        adc cb_h+CH_LEN
        bcs @no
        sta cb_e
        lda #0                  ; the sum
        sta cb_s
        sta cb_s+1
        ldx cb_n
:       cpx cb_e
        beq :+
        clc
        lda MEM_CLIP,x
        adc cb_s
        sta cb_s
        bcc @s
        inc cb_s+1
@s:     inx
        bne :-
:       lda cb_s
        cmp cb_h+CH_SUM
        bne @no
        lda cb_s+1
        cmp cb_h+CH_SUM+1
        bne @no
        ldx cb_n                ; the type: its place
        ldy #CH_TAB
@f:     lda cb_h,y
        cmp cbk+CB_TYPE
        beq @hit
        txa
        clc
        adc cb_h+1,y
        tax
        iny
        iny
        iny
        cpy cb_n
        bcc @f
@no:    lda #0
        sta cbk+CB_LEN
        sta cbk+CB_LEN+1
        sec
        bcs @end
@hit:   lda cbk+CB_OFF+1        ; from cb_off: the rest, at most cb_max
        bne @no0
        lda cb_h+1,y
        sec
        sbc cbk+CB_OFF
        bcs :+
@no0:   lda #0
:       ldy cbk+CB_MAX+1
        bne :+
        cmp cbk+CB_MAX
        bcc :+
        lda cbk+CB_MAX
:       sta cbk+CB_LEN
        lda #0
        sta cbk+CB_LEN+1
        txa
        clc
        adc cbk+CB_OFF
        tax
        ldy #0
:       cpy cbk+CB_LEN
        beq :+
        lda MEM_CLIP,x
@st:    sta $FFFF,y
        inx
        iny
        bne :-
:       clc
@end:   pla
        sta R6510
        ror cb_n                ; (the carry through plp)
        plp
        rol cb_n
        rts

cb_sig: .byte "CB", CB_VER
        .pushseg
        .segment "BSS"
cb_n:   .res 1
cb_e:   .res 1
cb_s:   .res 2
        .popseg
.endif
