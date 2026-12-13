# ROM: the BASIC and KERNAL routines the programs use

Made by `make docindex` (`tools/romuse.py`) from `common/rom.inc` and the sources; do not edit. Programs may call the undocumented routines inside the BASIC and KERNAL ROMs, but we keep evidence of what we use, and of the zero page each touches, so a program knows what to save and what it need not swap in and out (the user, 2026-12-13: "it's not really well documented anywhere"). The routines, their addresses and the RAM they read and write are settled in `common/rom.inc`, section 2; "(our reading)" there marks what we took from the disassembly ourselves. Later, our own implementation of a routine can come in behind a build define (say `ROM_OWN_FOUT`), for a machine without BASIC's ROM.

45 of the 59 undocumented routines and tables are used, by 30 of the 32 programs.

## The undocumented routines used

| Name | Address | For | Reads | Writes | Used by |
|---|---|---|---|---|---|
| RESLST | $A09E | the keywords, in token order; the last letter of each with bit 7 set |  | data, no RAM | txed64 |
| ERRPTRS | $A328 | (our name) the error messages' addresses, a word each from error 1; each message's last letter with bit 7 set |  | data, no RAM | txed64 |
| NERROR | $E38B | (our name) IERROR's value after a reset: BASIC's own error handler |  | (a vector value for IERROR, not called) BASIC's state (our reading) | prefs |
| LNKPRG | $A533 | set every line's link (linkprg in the 1994 map) | TXTTAB $2B-$2C, the program | INDEX $22-$23, the links (our reading) | mb64, imon, checklist, prefs, read, run64, xdos64, kick64 |
| RUNC | $A659 | clear the variables, as RUN | TXTTAB $2B-$2C, VARTAB $2D-$2E, MEMSIZ $37-$38 | TXTPTR $7A-$7B, ARYTAB-STREND $2F-$32, FRETOP $33-$34, TEMPPT $16-$18, OLDTXT $3D-$3E, DATPTR $41-$42, SUBFLG $10; CLALL; the stack reset (our reading) | mb64, imon, checklist, prefs, read, run64, xdos64, txed64, kick64 |
| STXTPT | $A68E | the text pointer to the program's start | TXTTAB $2B-$2C | TXTPTR $7A-$7B | mb64, imon, checklist, prefs, read, run64, xdos64, txed64, kick64 |
| NEWSTT | $A7AE | run the next statement |  | (no return) runs the program; BASIC's state (our reading) | mb64, imon, checklist, prefs, read, run64, xdos64, txed64, kick64 |
| LINPRT | $BDCD | print the number X (low) A (high) | FRETOP $33-$34, MEMSIZ $37-$38 | FAC $61-$66, FACOV $70, $5D-$5E, FBUFPT $71-$72, $0100-$010B, the string stack $16-$21, INDEX $22-$23, FRESPC $35-$36 (the number is made a string below FRETOP); CHROUT (our reading) | imon, boxes, choose, info, updatedb, xdos64 |
| GIVAYF | $B391 | FAC = the signed integer A (high) Y (low) |  | FAC $61-$66, FACOV $70, VALTYP $0D | calc |
| SNGFLT | $B3A2 | FAC = Y (0-255) |  | FAC $61-$66, FACOV $70, VALTYP $0D | calc |
| FSUB | $B850 | FAC = mem - FAC | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, $56 (our reading) | calc |
| FADD | $B867 | FAC = mem + FAC | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, $56 (our reading) | calc |
| LOG | $B9EA | FAC = LOG(FAC), natural | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, TEMPF $57-$60, SGNFLG $67, POLYPT $71-$72, RESHO $26-$2A (our reading) | calc |
| FMULT | $BA28 | FAC = mem * FAC | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, RESHO $26-$2A (our reading) | calc |
| CONUPK | $BA8C | ARG = mem | FACEXP $61, FACSGN $66 | INDEX $22-$23, ARG $69-$6E, ARISGN $6F | calc |
| FDIV | $BB0F | FAC = mem / FAC | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, RESHO $26-$2A (our reading) | calc |
| MOVFM | $BBA2 | FAC = mem |  | FAC $61-$66, FACOV $70, INDEX $22-$23 | calc |
| MOVMF | $BBD4 | mem (X/Y) = FAC, rounded | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70 (rounded), INDEX $22-$23 | calc |
| ABS | $BC58 | FAC = ABS(FAC) |  | FACSGN $66 | calc |
| FCOMP | $BC5B | compare FAC with mem: A = 0, 1 (FAC greater), $FF (FAC less) | FAC $61-$66, FACOV $70 | INDEX2 $24-$25 (our reading) | calc |
| QINT | $BC9B | FAC to a 32-bit integer in FACHO.. | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, CHARAC $07 (our reading) | calc |
| INT | $BCCC | FAC = INT(FAC), the floor | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, CHARAC $07 (our reading) | calc |
| FIN | $BCF3 | the number at TXTPTR (after CHRGET) to FAC | TXTPTR $7A-$7B (CHRGET $73) | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, $5D-$60, SGNFLG $67, RESHO $26-$2A (our reading) | calc |
| SQR | $BF71 | FAC = SQR(FAC) | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, TEMPF $57-$60, SGNFLG $67, POLYPT $71-$72, RESHO $26-$2A, TEMPF3 $4E-$53, CHARAC $07 (our reading) | calc |
| FPWRT | $BF7B | FAC = ARG ^ FAC (A = FACEXP before) | FAC $61-$66, FACOV $70, ARG $69-$6E | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, TEMPF $57-$60, SGNFLG $67, POLYPT $71-$72, RESHO $26-$2A, TEMPF3 $4E-$53, CHARAC $07 (our reading) | calc |
| NEGOP | $BFB4 | FAC = -FAC | FACEXP $61 | FACSGN $66 | calc |
| EXP | $BFED | FAC = e ^ FAC | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, TEMPF $57-$60, SGNFLG $67, POLYPT $71-$72, RESHO $26-$2A, CHARAC $07 (our reading) | calc |
| RND | $E097 | FAC = RND(FAC) | FAC $61-$66, RNDX $8B-$8F; the CIA timers for RND(0) | FAC $61-$66, FACOV $70, RNDX $8B-$8F, INDEX $22-$23 (our reading) | calc |
| COS | $E264 | FAC = COS(FAC), radians | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, TEMPF $57-$60, SGNFLG $67, POLYPT $71-$72, RESHO $26-$2A, CHARAC $07 (our reading) | calc |
| SIN | $E26B | FAC = SIN(FAC) | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, TEMPF $57-$60, SGNFLG $67, POLYPT $71-$72, RESHO $26-$2A, CHARAC $07 (our reading) | calc |
| ATN | $E30E | FAC = ATN(FAC) | FAC $61-$66, FACOV $70 | FAC $61-$66, FACOV $70, INDEX $22-$23, ARG $69-$6E, ARISGN $6F, TEMPF $57-$60, SGNFLG $67, POLYPT $71-$72, RESHO $26-$2A (our reading) | calc |
| PIVAL | $AEA8 | constants (MFLPT): pi |  | data, no RAM | calc |
| FONE | $B9BC | 1 |  | data, no RAM | calc |
| FHALF | $BF11 | 0.5 |  | data, no RAM | calc |
| PI2 | $E2E0 | pi/2 |  | data, no RAM | calc |
| INITCZ | $E3BF | BASIC's RAM to start: CHRGET, the pointers (initcz in the 1994 map) | MEMBOT, MEMTOP | ADRAY1-2 $03-$06, CHANNL $13, TEMPPT $16-$18, TXTTAB-MEMSIZ $2B-$38, JMPER $54-$56, CHRGET $73-$8A, RNDX $8B-$8F, USRPOK $0310-$0312, $0800 (our reading) | mb64, kick64 |
| INITMS | $E422 | the power-on message and BYTES FREE, then NEW (initms) | TXTTAB $2B-$2C, MEMSIZ $37-$38 | as LINPRT: the string stack $16-$21, INDEX $22-$23, FAC $61-$66, $5D-$5E, FACOV $70, FBUFPT $71-$72, $0100-$010B; then NEW, as RUNC: the program, VARTAB-STREND $2D-$32, FRETOP $33-$34, OLDTXT $3D-$3E, DATPTR $41-$42, SUBFLG $10, TXTPTR $7A-$7B, the stack reset (our reading) | mb64 |
| INITV | $E453 | BASIC's vectors $0300-$030B to start (initv) |  | IERROR-IEVAL $0300-$030B | mb64, kick64 |
| CLSR | $E544 | clear the screen, cursor home | HIBASE $0288, COLOR $0286 | PNT $D1-$D2, PNTR $D3, LNMX $D5, TBLX $D6, LDTB1 $D9-$F2, USER $F3-$F4, the screen and colours (our reading) | sonido64, mb64, alarmclock, balls, boxes, calc, checklist, choose, dlist, ishowspeed, keycaps, klang, lissajous, midiplay, planets, prefs, puzzle, read, sysinfo, uilab, txed64, FORTRAN, COBOL, APL |
| KEY | $EA31 | the KERNAL's IRQ: clock, keys, cursor |  | (no return: RTI) TIME $A0-$A2, STKEY $91, BLNSW-BLNON $CC-$CF, GDCOL $0287, LSTX $C5, NDX $C6, SFDX $CB, KEYTAB $F5-$F6, PNT $D1-$D2, USER $F3-$F4, KEYD $0277-$0280, SHFLAG-LSTSHF $028D-$028E, CAS1 $C0 (our reading) | mb64 |
| KBD_NORM | $EB81 | the keys' codes by matrix place, 64 (KERNAL 3; our names) |  | data, no RAM | keycaps |
| KBD_SHIFT | $EBC2 | the same, with SHIFT |  | data, no RAM | keycaps |
| KBD_CBM | $EC03 | the same, with C= |  | data, no RAM | keycaps |
| KBD_CTRL | $EC78 | the same, with CTRL |  | data, no RAM | keycaps |
| NMI_STOP | $FE5E | (our name) the NMI after its cartridge test: RUN/STOP + RESTORE | STKEY $91 | (no return) on RUN/STOP, RESTOR, IOINIT, CINT and BASIC's warm start; the vectors $0314-$0333, the screen editor's page 0 (our reading) | mb64 |

Not used: READY, CRUNCH, FNDLIN, QPLOP, LINGET, MUL10, DIV10, MOVFA, MOVAF, SIGN, FOUT, TAN, BASSFT, IRQ_END.

## By program

The zero page and low RAM (below $0400) the program's undocumented routines read or write, together.

| Program | Routines | Zero page and low RAM |
|---|---|---|
| sonido64 | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| mb64 | LNKPRG, RUNC, STXTPT, NEWSTT, INITCZ, INITMS, INITV, CLSR, KEY, NMI_STOP | $03-$06, $10, $13, $16-$23, $2B-$38, $3D-$3E, $41-$42, $54-$56, $5D-$5E, $61-$66, $70-$8F, $91, $A0-$A2, $C0, $C5-$C6, $CB-$CF, $D1-$D3, $D5-$D6, $D9-$F6, $0100-$010B, $0277-$0280, $0286-$0288, $028D-$028E, $0300-$030B, $0310-$0312, $0314-$0333 |
| imon | LNKPRG, RUNC, STXTPT, NEWSTT, LINPRT | $10, $16-$23, $2B-$38, $3D-$3E, $41-$42, $5D-$5E, $61-$66, $70-$72, $7A-$7B, $0100-$010B |
| alarmclock | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| balls | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| boxes | LINPRT, CLSR | $16-$23, $33-$38, $5D-$5E, $61-$66, $70-$72, $D1-$D3, $D5-$D6, $D9-$F4, $0100-$010B, $0286, $0288 |
| calc | GIVAYF, SNGFLT, FSUB, FADD, LOG, FMULT, CONUPK, FDIV, MOVFM, MOVMF, ABS, FCOMP, QINT, INT, FIN, SQR, FPWRT, NEGOP, EXP, RND, COS, SIN, ATN, PIVAL, FONE, FHALF, PI2, CLSR | $07, $0D, $22-$2A, $4E-$53, $56-$67, $69-$73, $7A-$7B, $8B-$8F, $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| checklist | LNKPRG, RUNC, STXTPT, NEWSTT, CLSR | $10, $16-$18, $22-$23, $2B-$34, $37-$38, $3D-$3E, $41-$42, $7A-$7B, $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| choose | LINPRT, CLSR | $16-$23, $33-$38, $5D-$5E, $61-$66, $70-$72, $D1-$D3, $D5-$D6, $D9-$F4, $0100-$010B, $0286, $0288 |
| dlist | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| info | LINPRT | $16-$23, $33-$38, $5D-$5E, $61-$66, $70-$72, $0100-$010B |
| ishowspeed | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| keycaps | CLSR, KBD_NORM, KBD_SHIFT, KBD_CBM, KBD_CTRL | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| klang | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| lissajous | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| midiplay | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| planets | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| prefs | NERROR, LNKPRG, RUNC, STXTPT, NEWSTT, CLSR | $10, $16-$18, $22-$23, $2B-$34, $37-$38, $3D-$3E, $41-$42, $7A-$7B, $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| puzzle | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| read | LNKPRG, RUNC, STXTPT, NEWSTT, CLSR | $10, $16-$18, $22-$23, $2B-$34, $37-$38, $3D-$3E, $41-$42, $7A-$7B, $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| run64 | LNKPRG, RUNC, STXTPT, NEWSTT | $10, $16-$18, $22-$23, $2B-$34, $37-$38, $3D-$3E, $41-$42, $7A-$7B |
| sysinfo | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| uilab | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| updatedb | LINPRT | $16-$23, $33-$38, $5D-$5E, $61-$66, $70-$72, $0100-$010B |
| xdos64 | LNKPRG, RUNC, STXTPT, NEWSTT, LINPRT | $10, $16-$23, $2B-$38, $3D-$3E, $41-$42, $5D-$5E, $61-$66, $70-$72, $7A-$7B, $0100-$010B |
| txed64 | RESLST, ERRPTRS, RUNC, STXTPT, NEWSTT, CLSR | $10, $16-$18, $2B-$34, $37-$38, $3D-$3E, $41-$42, $7A-$7B, $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| kick64 | LNKPRG, RUNC, STXTPT, NEWSTT, INITCZ, INITV | $03-$06, $10, $13, $16-$18, $22-$23, $2B-$38, $3D-$3E, $41-$42, $54-$56, $73-$8F, $0300-$030B, $0310-$0312 |
| FORTRAN | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| COBOL | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |
| APL | CLSR | $D1-$D3, $D5-$D6, $D9-$F4, $0286, $0288 |

None: fbline, fxpart.

## The KERNAL jump table, by program

- **sonido64**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **mb64**: CINT IOINIT RAMTAS RESTOR SETMSG READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD SAVE GETIN CLALL
- **imon**: SECOND TKSA ACPTR CIOUT UNTLK UNLSN LISTEN TALK READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD STOP GETIN
- **alarmclock**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **balls**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **boxes**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **calc**: SCNKEY READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **checklist**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **choose**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **dlist**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **fbline**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **info**: SECOND CIOUT UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT
- **ishowspeed**: SETMSG SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD SAVE GETIN UDTIM
- **keycaps**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **klang**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **lissajous**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **midiplay**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **planets**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT GETIN
- **prefs**: SETMSG READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD STOP GETIN
- **puzzle**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **read**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **run64**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD
- **sysinfo**: SECOND SCNKEY UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN UDTIM
- **uilab**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **updatedb**: SECOND UNLSN LISTEN SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD STOP
- **xdos64**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD
- **txed64**: SECOND UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **kick64**: CINT IOINIT RESTOR SETMSG SECOND MEMTOP MEMBOT UNLSN LISTEN READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT LOAD GETIN
- **FORTRAN**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT SAVE STOP GETIN CLALL PLOT
- **COBOL**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT SAVE STOP GETIN CLALL PLOT
- **APL**: READST SETLFS SETNAM OPEN CLOSE CHKIN CHKOUT CLRCHN CHRIN CHROUT SAVE STOP GETIN CLALL PLOT

## The languages' sources

Their assembler takes plain addresses; JSR and JMP into $A000-$BFFF, $E000-$E4FF or an undocumented routine of rom.inc:

- **FORTRAN** (languages/comp.asm, languages/rt.asm): CLSR $E544 (languages/rt.asm:788)
- **COBOL** (languages/comp.asm, languages/rt.asm, languages/cobol/cob.asm): CLSR $E544 (languages/rt.asm:788)
- **APL** (languages/comp.asm, languages/rt.asm, languages/cobol/cob.asm, languages/apl/apl1.asm, languages/apl/apl2.asm, languages/apl/apl3.asm, languages/apl/apl4.asm): CLSR $E544 (languages/rt.asm:788)
