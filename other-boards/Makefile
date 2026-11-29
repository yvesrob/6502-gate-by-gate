# Not in the book: the computer of chapter 23 on other boards and screens.
# Nothing here is written twice: make copies chapter 23 into build/<name>/,
# lays the files of common/ over it, then those of the board, and builds
# there. Chapter 23 itself is never touched.
#
#   make 9k              Tang Nano 9K, HDMI screen              build/9k.fs
#   make 9k-lcd          Tang Nano 9K, Sipeed's 7-inch LCD      build/9k-lcd.fs
#   make 20k             Tang Nano 20K, HDMI screen             build/20k.fs
#   make 20k-lcd         Tang Nano 20K, Sipeed's 4.3-inch LCD   build/20k-lcd.fs
#   make 20k-lcd7        Tang Nano 20K, Sipeed's 7-inch LCD     build/20k-lcd7.fs
#   make flash-9k        send one of them to the board (flash-20k-lcd, ...)
#   make keep-9k         write it into the board's permanent memory instead
#   make term            talk to the computer from the Mac (or PC)
#   make test            chapter 23's fifteen test benches, with the files of common/
#
# On every board the keyboard starts with the US layout. Ctrl+P switches to
# the Portuguese one, Ctrl+U back to US (common/typing.s).
BUILD ?= build
CH23   = ../23-running-the-basic-bill-gates-wrote

# Where each one takes its files from, its chip, and what to tell Yosys.
DIR_9k        = tang-nano-9k
DIR_9k-lcd    = tang-nano-9k-lcd
DIR_20k       =
DIR_20k-lcd   = tang-nano-20k-lcd
DIR_20k-lcd7  = tang-nano-20k-lcd

# The 9K's LCD circuit uses the 9K's pll.v as well.
EXTRA_9k-lcd  = tang-nano-9k/pll.v

COMPUTER = timer.v rom.v ram.v picture_ram.v alu.v cpu.v receiver.v transmitter.v queue.v computer.v palette.v pll.v
HDMI     = raster.v display.v tmds.v serializer.v
FILES_9k       = board.v $(COMPUTER) $(HDMI)
FILES_20k      = board.v $(COMPUTER) $(HDMI)
FILES_9k-lcd   = board.v lcd7.v $(COMPUTER)
FILES_20k-lcd  = board.v lcd.v lcd7.v $(COMPUTER)
FILES_20k-lcd7 = board.v lcd.v lcd7.v $(COMPUTER)

# The 7-inch LCD on the 20K: the same board.v, told which panel. 640 x 400
# shows our picture as the HDMI screen does, between two black bars;
# WIDTH=800 HEIGHT=480 fills the panel.
PARAMS_20k-lcd7 = chparam -set PANEL 7 -set WIDTH 640 -set HEIGHT 400 top;

CHIP_9k = GW1NR-LV9QN88PC6/I5
FAM_9k  = GW1N-9C
LOAD_9k = tangnano9k
CHIP_20k = GW2AR-LV18QN88C8/I7
FAM_20k  = GW2A-18C
LOAD_20k = tangnano20k
# 9k-lcd is a 9K; 20k-lcd and 20k-lcd7 are 20Ks.
board_of = $(firstword $(subst -, ,$1))

NAMES = 9k 9k-lcd 20k 20k-lcd 20k-lcd7

$(NAMES): %: $(BUILD)/%.fs

# The sources: chapter 23, then common/, then the board's own files.
$(BUILD)/%/board.v: $(wildcard common/* tang-nano-*/*)
	rm -rf $(BUILD)/$*
	mkdir -p $(BUILD)/$*
	cp $(CH23)/*.* $(CH23)/Makefile $(BUILD)/$*/
	cp -R $(CH23)/tools $(BUILD)/$*/
	rm -f $(BUILD)/$*/rom.hex
	cp common/* $(BUILD)/$*/
	$(if $(EXTRA_$*),cp $(EXTRA_$*) $(BUILD)/$*/)
	$(if $(DIR_$*),cp $(DIR_$*)/* $(BUILD)/$*/)

# The ROM, made by chapter 23's Makefile, with common/typing.s in it; then
# the same three tools as in the book, for this board's chip.
$(BUILD)/%.fs: $(BUILD)/%/board.v
	$(MAKE) -C $(BUILD)/$* BUILD=build program
	cd $(BUILD)/$* && yosys -q -p "read_verilog $(FILES_$*); $(PARAMS_$*) synth_gowin -top top -json top.json"
	cd $(BUILD)/$* && nextpnr-himbaechel --json top.json --write top_pnr.json \
		--device $(CHIP_$(call board_of,$*)) --vopt family=$(FAM_$(call board_of,$*)) \
		--vopt cst=board.cst --freq 25.2
	gowin_pack -d $(FAM_$(call board_of,$*)) -o $@ $(BUILD)/$*/top_pnr.json

flash-%: $(BUILD)/%.fs
	openFPGALoader -b $(LOAD_$(call board_of,$*)) $<

keep-%: $(BUILD)/%.fs
	openFPGALoader -b $(LOAD_$(call board_of,$*)) -f $<

term:
	python3 $(CH23)/tools/term.py

# The test benches of chapter 23 run on the 20K's sources, which hold every
# file of common/ that a test bench reads.
test: $(BUILD)/20k/board.v
	$(MAKE) -C $(BUILD)/20k BUILD=build test

clean:
	rm -rf $(BUILD)

.PHONY: $(NAMES) term test clean
.PRECIOUS: $(BUILD)/%/board.v
