# Sonido64 build. Needs the cc65 suite (ca65, ld65) and c1541 (VICE).
#   make        build/sonido64.prg
#   make prebuilt  copy the PRG to prebuilt/ (kept in the repository)
#   make d64    build/sonido64.d64 (the program; the JOUST64 table file
#               is added once the table format exists, step 4)
#   make run    start in VICE (x64sc, PAL);  make run-ntsc  for NTSC
#   make clean

AS      = ca65
LD      = ld65
C1541   = c1541
VICEBIN ?= $(firstword $(wildcard /Applications/vice-*/bin) /usr/local/bin)
X64     ?= $(VICEBIN)/x64sc

BUILD   = build
PRG     = $(BUILD)/sonido64.prg
D64     = $(BUILD)/sonido64.d64
CFG     = src/sonido64.cfg
SRCS    = src/main.s src/sound.s src/sound_env.s
OBJS    = $(SRCS:src/%.s=$(BUILD)/%.o) $(BUILD)/j64.o
INCS    = $(wildcard src/*.inc)
FONTS   = data/fonts/chars14_mac.bin

.PHONY: all d64 prebuilt run run-ntsc clean

all: $(PRG)

$(BUILD):
	mkdir -p $@

$(BUILD)/%.o: src/%.s $(INCS) $(FONTS) | $(BUILD)
	$(AS) -I src --bin-include-dir data/fonts -g -o $@ -l $(BUILD)/$*.lst $<

# the default table, rows and names, from data/joust64_fx.s: the JOUST64
# effects without the ones with a digit in the name (except chain targets)
$(BUILD)/j64.s: data/joust64_fx.s tools/fxtable.py | $(BUILD)
	python3 tools/fxtable.py --drop-digit-names $< j64 > $@

$(BUILD)/j64.o: $(BUILD)/j64.s
	$(AS) -g -o $@ $<

$(PRG): $(OBJS) $(CFG)
	$(LD) -C $(CFG) -m $(BUILD)/sonido64.map -Ln $(BUILD)/sonido64.lbl -o $@ $(OBJS)

d64: $(D64)

$(BUILD)/joust64.prg: data/joust64_fx.s tools/fxtable.py | $(BUILD)
	python3 tools/fxtable.py --prg $< $@

$(D64): $(PRG) $(BUILD)/joust64.prg
	rm -f $@
	$(C1541) -format "sonido64,s6" d64 $@ -write $(PRG) sonido64 \
	    -write $(BUILD)/joust64.prg joust64 >/dev/null

prebuilt: $(PRG)
	mkdir -p prebuilt
	cp $(PRG) prebuilt/sonido64.prg

run: $(PRG)
	$(X64) -pal -autostart $(PRG)

run-ntsc: $(PRG)
	$(X64) -ntsc -autostart $(PRG)

clean:
	rm -rf $(BUILD)
