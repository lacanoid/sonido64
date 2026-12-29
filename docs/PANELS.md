# PANELS: describing a program's screen instead of programming it

**A design, nothing built.** The user, 2026-12-29: "could we design some language, perhaps as a part of clay which could help with making GUI programs?", "with resources and all that, perhaps".

## Why

Every program of ours does the same four things by hand: draws its controls, moves the focus, finds what a click hit, changes a value and draws it again. UILAB's page of the sound programs' controls (0.30, `cmds/uiwidg.inc`) shows the price: **eight controls, 2171 bytes, about 900 lines of assembler**, and most of it says nothing about the sound. A mistake in one program (a click a column off, a value not drawn) is fixed there and stays in the others.

## The idea

A **panel** is a list of controls. It is written as text, kept as a **resource**, and drawn and run by one small **engine** that every program shares. The program only says what a value means.

```python
panel MAIN "MY SYNTH":
    slider  VOL    at 4,1   "VOLUME"  0..15 = 10      keys + -
    waves   WAVE   at 7,1   "WAVES"   = SAW
    number  PITCH  at 12,1  "PITCH"   0..12  names NOTES
    pick    NEXT   at 15,1  "NEXT"    from SOUNDS     # the hand
    bars    BAR[3] at 5,28  "DRAWBARS" 0..8 = 8,4,2
    toggle  PLAY   at 20,1  "▶ PLAY"                  key SPACE

@on(VOL, WAVE, PITCH, BAR, PLAY)
def sound():
    sid.volume = VOL
    ...
```

- **The upper half is data.** `VOL` is a byte in the program as well as a control; the program reads it, and `VOL = 3` changes it and draws it again.
- **The lower half is CLAY64**: `@on(...)` is called when one of them changes, by a key, the mouse, a joystick or the program.
- **What needs no word in the program**: focus and CRSR keys, clicks, dragging, the wheel, `+` and `-`, greying what cannot be used, light and dark, the status line's hint, C= + Q, the transitions. They follow [GUI.md](GUI.md), so a rule changed there changes every program.

## The controls

From UILAB and the programs, not new: `label button toggle check radio slider number select waves bars pick list text tabs menu`, and `own`: a rectangle the program draws itself (ORGEL's piano, a staff, a grid), which gets its clicks with the place in it.

## As a resource

One control is one REMX line, so a panel is seen and changed with `LIST` or in txed64 like every other [resource](RESOURCES.md):

```
200 REMX (MAIN,MY SYNTH
201 REMX /4,1,VOLUME,0,15,10,+-
202 REMX ~7,1,WAVES,2
```

(The kinds' characters are only an example.) The build turns the lines into a table of about 8 bytes a control and its text, as UILAB's `items` are now. Two ways to use it:

- **In the program** (a plain C64): the table is in the program; nothing is read.
- **From the REU or the disk**: a dialog or an [accessory](ACCESSORIES.md) loaded when it is opened. Texts in another language are another resource.

## The engine

`common/panel.inc`, later a library CLAY64 takes with `use panel`. Only the kinds a program uses are built in. It would replace UILAB's own item code, `options.inc`'s and most of PREFS's.

## What it is not for

- Screens that are one picture: ORGEL's keys, a staff, BALLS. They can still have a panel around them.
- The sound itself, or anything in an interrupt.
- KLING and Bench soon: they are full and work.

## In order

1. **A trial, as CLAY64 had**: UILAB's WIDGETS page again as a panel, beside the one in assembler. It is worth it if the engine and the page together are not much larger than the 2171 bytes, and a second page costs only its table and its own code.
2. PREFS and SYSINFO, which are nearly all controls.
3. A new sound program from the start; the panel editor (place the controls with the mouse, save the lines) only when two programs use panels.

## To decide

| | Proposed |
| --- | --- |
| A part of CLAY64, or a language of its own | a part: `panel` is one more block in a `.clay` file; assembler programs use the same table through `panel.inc` |
| Where a control is | row and column, given; no automatic layout: 40 x 25 is small, and every column counts |
| Who may change a panel | the user too, in txed64: words and places, not what they do |
| When | in the design session after 0.86, with the libraries and the sound handling |
