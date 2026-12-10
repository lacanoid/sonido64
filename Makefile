# Sonido64 and Minibench build. Needs the cc65 suite (ca65, ld65) and
# c1541 (VICE).
#   make        build/sonido64.prg, build/mb64.prg and build/mb64m.prg (Minibench,
#               its own font and the ROM font)
#   make prebuilt  copy the PRG to prebuilt/ (kept in the repository)
#   make d64    build/sonido64.d64: the program and an example table
#               file (JOUST64.SON64, a USR file: the 23 effects of the game)
#   make mbd64  build/mb64.d64: Minibench first (it boots with
#               LOAD"*",8 and RUN), then all the other programs:
#               Sonido64, umon64, CHOOSE, the joust64 table, README, HELLO and OOPS
#               (also built by make)
#   make umd64  build/umon64.d64: umon64 (the small command-line shell)
#               first, then BASIC test programs (HELLO, OOPS)
#   make run    start in VICE (x64sc, PAL);  make run-ntsc  for NTSC
#   make syscheck  common/sys.inc agrees with common/rom.inc (part of make)
#   make clean

AS      = ca65
LD      = ld65
C1541   = c1541
VICEBIN ?= $(firstword $(wildcard /Applications/vice-*/bin) /usr/local/bin)
X64     ?= $(VICEBIN)/x64sc
PETCAT  ?= $(VICEBIN)/petcat

BUILD   = build
PRG     = $(BUILD)/sonido64.prg
D64     = $(BUILD)/sonido64.d64
CFG     = src/sonido64.cfg
SRCS    = src/main.s src/sound.s src/sound_env.s
OBJS    = $(SRCS:src/%.s=$(BUILD)/%.o) $(BUILD)/j64.o
INCS    = $(wildcard src/*.inc common/*.inc)
FONTS   = data/fonts/chars14_mac.bin

MB_PRG  = $(BUILD)/mb64.prg
MB_PRG_M = $(BUILD)/mb64m.prg
MB_D64  = $(BUILD)/mb64.d64
MB_CFG  = mb/mb64.cfg
MB_INCS = $(wildcard mb/*.inc common/*.inc)

UM_PRG  = $(BUILD)/umon64.prg
UM_D64  = $(BUILD)/umon64.d64
UM_CFG  = umon/umon64.cfg
UM_INCS = $(wildcard umon/*.inc common/*.inc)

# small commands (cmds/): CHOOSE, the file chooser example
CMD_PRGS = $(BUILD)/choose.prg

# xdos64, the core for a start (xdos/)
XD_PRG = $(BUILD)/xdos64.prg

.PHONY: all d64 mbd64 umd64 prebuilt run run-ntsc run-mb clean syscheck

all: syscheck $(PRG) $(MB_PRG) $(MB_PRG_M) $(UM_PRG) $(CMD_PRGS) $(XD_PRG) $(MB_D64)

# common/sys.inc must agree with common/rom.inc (and say what is unused)
syscheck:
	@python3 tools/syscheck.py common/rom.inc common/sys.inc \
	    $(filter-out common/rom.inc common/sys.inc, $(wildcard src/*.s src/*.inc mb/*.s mb/*.inc umon/*.s umon/*.inc cmds/*.s xdos/*.s common/*.inc))

$(BUILD):
	mkdir -p $@

$(BUILD)/%.o: src/%.s $(INCS) $(FONTS) | $(BUILD)
	$(AS) -I src -I common --bin-include-dir data/fonts -g -o $@ -l $(BUILD)/$*.lst $<

# the built-in table, rows and names, from data/joust64_fx.s: the
# effects without the ones with a digit in the name (except chain targets)
$(BUILD)/j64.s: data/joust64_fx.s tools/fxtable.py | $(BUILD)
	python3 tools/fxtable.py --drop-digit-names $< j64 > $@

$(BUILD)/j64.o: $(BUILD)/j64.s
	$(AS) -g -o $@ $<

$(PRG): $(OBJS) $(CFG)
	$(LD) -C $(CFG) -m $(BUILD)/sonido64.map -Ln $(BUILD)/sonido64.lbl -o $@ $(OBJS)

d64: $(D64)

$(BUILD)/mb64.o: mb/mb64.s $(MB_INCS) $(FONTS) | $(BUILD)
	$(AS) -I mb -I common --bin-include-dir data/fonts -g -o $@ -l $(BUILD)/mb64.lst $<

$(MB_PRG): $(BUILD)/mb64.o $(MB_CFG)
	$(LD) -C $(MB_CFG) -m $(BUILD)/mb64.map -Ln $(BUILD)/mb64.lbl -o $@ $(BUILD)/mb64.o

# mb64m: Minibench in the ROM font (MB_ROMFONT, mb/config.inc)
$(BUILD)/mb64m.o: mb/mb64.s $(MB_INCS) | $(BUILD)
	$(AS) -I mb -I common -D MB_ROMFONT=1 -g -o $@ -l $(BUILD)/mb64m.lst $<

$(MB_PRG_M): $(BUILD)/mb64m.o $(MB_CFG)
	$(LD) -C $(MB_CFG) -m $(BUILD)/mb64m.map -Ln $(BUILD)/mb64m.lbl -o $@ $(BUILD)/mb64m.o

mbd64: $(MB_D64)

$(MB_D64): $(MB_PRG) $(MB_PRG_M) $(PRG) $(UM_PRG) $(CMD_PRGS) $(XD_PRG) $(BUILD)/joust64.son64 $(BUILD)/readme.pet $(BUILD)/hello.prg $(BUILD)/oops.prg $(BUILD)/tbuf.prg
	rm -f $@
	$(C1541) -format "minibench,mb" d64 $@ -write $(MB_PRG) mb64 \
	    -write $(MB_PRG_M) mb64m \
	    -write $(PRG) sonido64 -write $(UM_PRG) umon64 \
	    -write $(BUILD)/choose.prg choose \
	    -write $(XD_PRG) xdos64 \
	    -write $(BUILD)/joust64.son64 "joust64.son64,u" \
	    -write $(BUILD)/readme.pet "readme,u" \
	    -write $(BUILD)/hello.prg hello -write $(BUILD)/oops.prg oops \
	    -write $(BUILD)/tbuf.prg tbuf >/dev/null

$(BUILD)/umon64.o: umon/umon64.s $(UM_INCS) | $(BUILD)
	$(AS) -I umon -I common -g -o $@ -l $(BUILD)/umon64.lst $<

$(UM_PRG): $(BUILD)/umon64.o $(UM_CFG)
	$(LD) -C $(UM_CFG) -m $(BUILD)/umon64.map -Ln $(BUILD)/umon64.lbl -o $@ $(BUILD)/umon64.o

# xdos64: the core, for a start (the nucleus at $CF00)
$(BUILD)/xdos64.o: xdos/xdos64.s $(wildcard common/*.inc) | $(BUILD)
	$(AS) -I xdos -I common -g -o $@ -l $(BUILD)/xdos64.lst $<

$(XD_PRG): $(BUILD)/xdos64.o xdos/xdos64.cfg
	$(LD) -C xdos/xdos64.cfg -m $(BUILD)/xdos64.map -Ln $(BUILD)/xdos64.lbl -o $@ $<

$(BUILD)/%.o: cmds/%.s $(wildcard common/*.inc) | $(BUILD)
	$(AS) -I cmds -I common -g -o $@ -l $(BUILD)/$*.lst $<

$(CMD_PRGS): $(BUILD)/%.prg: $(BUILD)/%.o cmds/cmds.cfg
	$(LD) -C cmds/cmds.cfg -m $(BUILD)/$*.map -Ln $(BUILD)/$*.lbl -o $@ $<

$(BUILD)/%.prg: umon/%.bas | $(BUILD)
	$(PETCAT) -w2 -o $@ -- $<

umd64: $(UM_D64)

$(UM_D64): $(UM_PRG) $(CMD_PRGS) $(XD_PRG) $(BUILD)/readme.pet $(BUILD)/hello.prg $(BUILD)/oops.prg $(BUILD)/tbuf.prg
	rm -f $@
	$(C1541) -format "umon64,um" d64 $@ -write $(UM_PRG) umon64 \
	    -write $(BUILD)/choose.prg choose \
	    -write $(XD_PRG) xdos64 \
	    -write $(BUILD)/readme.pet "readme,u" \
	    -write $(BUILD)/hello.prg hello -write $(BUILD)/oops.prg oops \
	    -write $(BUILD)/tbuf.prg tbuf >/dev/null

# the example text file (for the editor): ASCII in data/examples, PETSCII
# on the disks, as a user file
$(BUILD)/readme.pet: data/examples/readme.txt tools/asc2pet.py | $(BUILD)
	python3 tools/asc2pet.py $< $@

$(BUILD)/joust64.son64: data/joust64_fx.s tools/fxtable.py | $(BUILD)
	python3 tools/fxtable.py --prg $< $@

$(D64): $(PRG) $(BUILD)/joust64.son64
	rm -f $@
	$(C1541) -format "sonido64,s6" d64 $@ -write $(PRG) sonido64 \
	    -write $(BUILD)/joust64.son64 "joust64.son64,u" >/dev/null

prebuilt: $(PRG)
	mkdir -p prebuilt
	cp $(PRG) prebuilt/sonido64.prg

run: $(PRG)
	$(X64) -pal -autostart $(PRG)

run-ntsc: $(PRG)
	$(X64) -ntsc -autostart $(PRG)

run-mb: $(MB_D64)
	$(X64) -pal -autostart $(MB_D64)

clean:
	rm -rf $(BUILD)
