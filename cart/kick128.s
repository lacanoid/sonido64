; ===========================================================================
; kick128 - KICK64 as a C128 function ROM (docs/CARTRIDGE.md, KICK128):
; a front at $8000 in C128 mode, KICK64's own 8 KB image (build/
; kick64.bin, the same bytes as kick64.crt's) at $8100, and KICK64's
; source built for C128 mode (cart/kick64.s with C128: its screen, its
; drives, the boot of CLI128) after it, at $A100.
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
; The front: the KERNAL back at $C000; ALT held: back to the KERNAL at
; once (PHOENIX boots the disk: the 128's own BOOT); else KICK128's screen
; in C128 mode (kick64.s's cold). From there: go64 (C64 MODE: KICK64's
; image to RAM bank 0 at $8000-$9FFF, "CBM80" with it, and C64MODE: the
; C64 KERNAL's reset finds "CBM80" in that RAM and KICK64 runs as from a
; cartridge; its $DE00 write goes to nothing; it wipes $8000-$9FFF before
; the program), or stay (the 128's own boot of the disk).
; ===========================================================================

        .include "sys.inc"      ; c128/sys.inc (-I c128)
        .import cold            ; (kick64.s built with C128: the screen)
        .export go64, stay

CIA1_PRA = $DC00                ; keyboard columns
CIA1_PRB = $DC01                ; keyboard rows
VIC_KBD  = $D02F                ; (128) the keypad's three rows (bits 0-2)
KR_ALT   = $FB                  ; ALT: row K2 ($D02F bit 2), $DC01 bit 0
src      = $FC                  ; the copy's pointers (C64 mode next:
dst      = $FE                  ;  nothing of C128 mode is kept)

        .segment "FRONT"
        jmp front               ; $8000 cold start
        jmp done                ; $8003 warm start (not used by the KERNAL)
        .byte 2                 ; $8006 the ID: called by PHOENIX
        .byte "CBM"             ; $8007

front:  sei
        lda MMU_CR              ; the KERNAL at $C000 (this ROM stays at
        and #$0F                ;  $8000, the I/O in), RAM bank 0
        sta MMU_CR
        lda #$FF                ; ALT held? (bit 0 low with row K2 on,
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
:       jmp cold                ; KICK128's screen (kick64.s)

; go64: C64 MODE: KICK64 to RAM bank 0 at $8000 (a write under a ROM goes
; to the RAM), then C64 mode, whose reset finds "CBM80"
go64:   sei
        lda #<image
        sta src
        lda #>image
        sta src+1
        ldy #0
        sty dst
        lda #$80
        sta dst+1
        ldx #$20
        jsr @copy
        lda #$60                ; (image2 follows: to $6000)
        sta dst+1
        ldx #>MENU_N
        jsr @copy
        jmp C64MODE
@copy:  lda (src),y
        sta (dst),y
        iny
        bne @copy
        inc src+1
        inc dst+1
        dex
        bne @copy
        rts

; stay: back to PHOENIX (the stack as it called us): the disk's boot
stay:   sei
        lda #13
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

        .segment "IMAGE"
image:  .incbin "kick64.bin", 0, $2000
MENU_N = $0D00                  ; (kick64.s: its second bank, at $6000)
MENU_B = $0C80                  ; (what of it is used: kickmenu.inc)
image2: .incbin "kick64.bin", $2000, MENU_B

        .segment "VECS"         ; $BFFA (a 16 KB chip, mirrored)
        .word nmi, front, irq
        .segment "VECSHI"       ; $FFFA (a 32 KB chip)
        .word nmi, front, irq
