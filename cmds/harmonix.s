; ===========================================================================
; harmonic - an additive organ: drawbars on every SID (docs/HARMONIX.md)
;
;   HARMONIX ["]NAME["] [/Dn]    the setups NAME (a .HAR64 file) on drive n
;
; ORGEL's source (orgel.s) with HARMONIX set: its layouts, arpeggiator,
; sequencer, drums and setups; in place of the library, 128 instruments of
; 16 drawbars (harmonix.inc), each bar a SID voice.
; ===========================================================================
HARMONIX = 1
        .include "orgel.s"
