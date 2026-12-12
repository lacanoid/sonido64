; ===========================================================================
; fakedir.inc - fake folders: separators in a directory (docs/GUI.md,
; Fake folders)
;
; A separator is a directory entry (of any type, usually an empty DEL)
; whose name starts and ends with two or more of one character of - = *
; ("----demos----", "==GAMES==", "-- games --"; not a space before or
; after the runs: a few bytes fewer). On a drive without real directories
; it heads a group: the files after it, up to the next separator, are in
; the fake folder it names. A separator with no label ("--------", only
; the runs and spaces) names no folder: it ends the one before, and the
; files after it are at the top again (so files written later, at the
; directory's end, show at the top; 2026-12-12). The list shows the files
; not in a folder, then each folder; opening one shows only its files
; (Minibench from the directory it keeps, the file chooser reads it
; again), the back button and the left arrow come back. One level; real
; directories (DIR, CBM partitions) as before. No separator: no change at
; all.
;
; fd_sep: FD_P (a zero-page pointer, set before including) -> a name, A
; its length. Carry clear: not a separator, A the length. Carry set: a
; separator, its label (the name without the runs and the spaces at its
; ends) moved to the start of the name, A its length; A = 0 (Z set): no
; label, the end of a folder.
; Needs fd_a, fd_b, fd_c (a byte each) from the program.
; ===========================================================================

fd_sep:
        sta fd_b                ; fd_b: the end
        tay
        dey                     ; the next to last character: one of
        dey                     ;  - = *
        bmi @no
        lda (FD_P),y
        ldx #2
:       cmp fd_chars,x
        beq @c
        dex
        bpl :-
@no:    lda fd_b
        clc
        rts
@c:     sta fd_c                ; the last, the first two: the same
        iny
        cmp (FD_P),y
        bne @no
        ldy #0
        cmp (FD_P),y
        bne @no
        iny
        cmp (FD_P),y
        bne @no
        ldy #$FF                ; a separator: its label from the first
@a:     iny                     ;  character neither the run's nor a
        cpy fd_b                ;  space...
        bcs @raw
        jsr fd_strip
        beq @a
        sty fd_a
        ldy fd_b                ; ...to the last one
@b:     dey
        jsr fd_strip
        beq @b
        iny
        sty fd_b
        ldx fd_a                ; moved to the start, a step at a time
        beq @len
@o:     ldy #0
@i:     iny
        lda (FD_P),y
        dey
        sta (FD_P),y
        iny
        cpy fd_b
        bcc @i
        dex
        bne @o
@len:   lda fd_b                ; (carry set)
        sec
        sbc fd_a
        rts
@raw:   lda #0                  ; no label: the end of a folder
        rts                     ; (carry set, A = 0)

fd_strip:                       ; Z set: (FD_P),Y is the run's or a space
        lda (FD_P),y
        cmp #' '
        beq :+
        cmp fd_c
:       rts

fd_chars: .byte "-=*"
