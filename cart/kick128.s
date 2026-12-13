; ===========================================================================
; kick128 - KICK64 as a C128 function ROM (docs/CARTRIDGE.md, KICK128):
; a front at $8000 in C128 mode, then KICK64's own 8 KB image (build/
; kick64.bin, the same bytes as kick64.crt's) at $8100.
;
; The 128's KERNAL (318020-05, read from the ROM): at reset it looks at
; $8000 and $C000 of the external and the internal function ROM for "CBM"
; at $8007 and stores the ID ($8006) in PAT ($0AC1-$0AC4; CURBNK $0AC0 the
; one being looked at). ID 1 is called at once, before IOINIT, the screen
; and the C= (GO64) and RUN/STOP (monitor) checks; any ID not 0 is called
; by PHOENIX at the end of BASIC 7's cold start, just before the disk's
; boot sector. Ours is 2: called by PHOENIX, so C= and RUN/STOP held at
; reset do what they do on every 128, and the screen (40 or 80 columns)
; and the KERNAL are ready. Called through JSRFAR, whose RTI may enable
; interrupts with the function ROM at $C000-$FFFF too: the image's vectors
; ($BFFA and $FFFA, for a 16 KB chip that mirrors or a 32 KB one) set I
; and return.
;
; The front: a line ("KICK128 0.71  ALT: C128 MODE") and 0.5 s to hold
; ALT. ALT: back to the KERNAL (PHOENIX boots the disk: the 128's own
; BOOT, BASIC 7). Else KICK64's image to RAM bank 0 at $8000-$9FFF
; ("CBM80" with it) and C64MODE: the C64 KERNAL's reset finds "CBM80" in
; that RAM and KICK64 runs as from a cartridge (its $DE00 write goes to
; nothing; it wipes $8000-$9FFF before the program).
; ===========================================================================

        .include "sys.inc"      ; c128/sys.inc (-I c128)
        .include "release.inc"  ; RUN64_RELEASE

CIA1_PRA = $DC00                ; keyboard columns
CIA1_PRB = $DC01                ; keyboard rows
VIC_KBD  = $D02F                ; (128) the keypad's three rows (bits 0-2)
VIC_RAST = $D012
KR_ALT   = $FB                  ; ALT: row K2 ($D02F bit 2), $DC01 bit 0
WAITF    = 30                   ; frames to hold ALT (0.6 s PAL, 0.5 NTSC)
src      = $FB                  ; the copy's pointers (C64 mode next:
dst      = $FD                  ;  nothing of C128 mode is kept)

        .segment "FRONT"
        jmp cold                ; $8000 cold start
        jmp done                ; $8003 warm start (not used by the KERNAL)
        .byte 2                 ; $8006 the ID: called by PHOENIX
        .byte "CBM"             ; $8007

cold:   sei
        lda MMU_CR              ; the KERNAL at $C000 (this ROM stays at
        and #$0F                ;  $8000, the I/O in), RAM bank 0
        sta MMU_CR
        ldx #0
:       lda t_line,x
        beq :+
        jsr CHROUT
        inx
        bne :-
:       ldx #WAITF
@frame: lda #$FF                ; ALT held? (bit 0 low with row K2 on,
        sta CIA1_PRA            ;  high without it: not a joystick in
        lda #KR_ALT             ;  port 1 pushed up)
        sta VIC_KBD
        lda CIA1_PRB
        ldy #$FF
        sty VIC_KBD
        lsr a
        bcs :+
        lda CIA1_PRB
        lsr a
        bcs stay
:       lda VIC_RAST            ; a frame: raster line 248 (PAL and NTSC)
        cmp #248
        bne :-
:       lda VIC_RAST
        cmp #248
        beq :-
        dex
        bne @frame

go64:   lda #<image             ; KICK64 to RAM bank 0 at $8000 (a write
        sta src                 ;  under a ROM goes to the RAM)
        lda #>image
        sta src+1
        ldy #0
        sty dst
        lda #$80
        sta dst+1
        ldx #$20
:       lda (src),y
        sta (dst),y
        iny
        bne :-
        inc src+1
        inc dst+1
        dex
        bne :-
        jmp C64MODE             ; C64 mode; its reset finds "CBM80"

stay:   lda #13
        jsr CHROUT
        ldx CURBNK              ; a 16 KB chip mirrored at $C000 would be
        txa                     ;  called again from there: not now
        lsr a
        bcc done
        lda #0
        sta PAT-1,x
done:   rts

; an interrupt while the KERNAL is away: back with I set
irq:    pha
        txa
        pha
        tsx
        lda $0103,x             ; the status pushed
        ora #$04
        sta $0103,x
        pla
        tax
        pla
nmi:    rti

t_line: .byte 13, "KICK128 ", RUN64_RELEASE, "  ALT: C128 MODE", 13, 0

        .segment "IMAGE"
image:  .incbin "kick64.bin"
        .assert * - image = $2000, error, "kick64.bin is not 8 KB"

        .segment "VECS"         ; $BFFA (a 16 KB chip, mirrored)
        .word nmi, cold, irq
        .segment "VECSHI"       ; $FFFA (a 32 KB chip)
        .word nmi, cold, irq
