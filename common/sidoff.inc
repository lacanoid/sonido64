; ===========================================================================
; sidoff.inc - sid_off: every SID silent, for a shell coming back from a
; program that may have left one sounding (Minibench at its start, 0.74:
; the user, "spurious sounds which sometimes appear from nowhere in
; bench"). The places a SID is found at ($D400, a second at $D420 or $D500,
; as sidfind.inc's; $DE00 is left alone, a cartridge's register there):
; each voice's gate and waveform off, its envelope zeroed (the fastest
; release: silent within milliseconds), its pitch and pulse 0, the filter
; off and routed nowhere. The volume: $D418 15, as the sound drivers keep
; it (no click when it was so); the others' 0. On a plain C64 $D420 and
; $D500 are mirrors of $D400 (written before it, so $D400's values stay).
; A, X changed; about 30 bytes.
; ===========================================================================

SO_SID1 = $D400
SO_SID2 = $D420
SO_SID3 = $D500
SO_VOL  = $18                   ; the volume and the filter's modes

sid_off:
        ldx #SO_VOL
@l:     lda #0
        sta SO_SID2,x
        sta SO_SID3,x
        cpx #SO_VOL
        bne :+
        lda #$0F
:       sta SO_SID1,x
        dex
        bpl @l
        rts
