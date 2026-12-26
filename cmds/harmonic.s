; ===========================================================================
; harmonic - an additive organ: drawbars on every SID (docs/HARMONIC.md)
;
;   HARMONIC ["]NAME["] [/Dn]    the setups NAME (a .HAR64 file) on drive n
;
; ORGEL's source (orgel.s) with HARMONIC set: its layouts, arpeggiator,
; sequencer, drums and setups; in place of the library, 32 registrations of
; 16 drawbars (harmonic.inc), each bar a SID voice.
; ===========================================================================
HARMONIC = 1
        .include "orgel.s"
