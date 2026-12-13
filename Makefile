.PHONY: all build verify view clean quartus_synth_check quartus_config quartus_synth quartus_program quartus_flash

NEORV_SRC = neorv32/rtl/core
NEORV_SRCS = $(shell sed 's|\$$NEORV32_HOME|neorv32|g' src/file_list_core.f)

MAX10_SRC = src
MAX10_SRCS = $(wildcard $(MAX10_SRC)/*.vhd)

SRCS = ${NEORV_SRCS} ${MAX10_SRCS}

GHDL_FLAGS = --std=08 --work=neorv32 --ieee=standard

PROJECT = max10neorv32
QUARTUS_QSF := $(MAX10_SRC)/$(PROJECT).qsf
QMAP ?= $(QUARTUS_BIN)/quartus_map
QFIT ?= $(QUARTUS_BIN)/quartus_fit
QASM ?= $(QUARTUS_BIN)/quartus_asm
QSTA ?= $(QUARTUS_BIN)/quartus_sta
QPGM ?= $(QUARTUS_BIN)/quartus_pgm
QFAMILY ?= "MAX 10"
QDEVICE ?= 10M08DAF256I7G
CABLE ?= USB-Blaster

Q_OUT_DIR := output_files
Q_SOF := $(Q_OUT_DIR)/$(PROJECT).sof
Q_POF := $(Q_OUT_DIR)/$(PROJECT).pof
Q_HOST_OUT_DIR := src/$(Q_OUT_DIR)

all: verify

verify: verify_basic

build: ${SRCS}
	mkdir -p build
	ghdl -a ${GHDL_FLAGS} --workdir=build ${SRCS}

verify_basic: ${SRCS} test/basic_tb.vhd
	mkdir -p test/build/basic_tb
	ghdl -a ${GHDL_FLAGS} --workdir=test/build/basic_tb ${SRCS} test/basic_tb.vhd
	ghdl -e ${GHDL_FLAGS} --workdir=test/build/basic_tb basic_tb
	ghdl -r ${GHDL_FLAGS} --workdir=test/build/basic_tb basic_tb \
		--assert-level=error \
		--ieee-asserts=disable \
		--backtrace-severity=error \
		--vcd=test/build/basic_tb/trace.vcd \
		--stop-time=10ms

quartus_update_qsf: ${SRCS}
	@set -e; \
	for file in $(NEORV_SRCS); do \
		relative_file="../$$file"; \
		assignment="set_global_assignment -name VHDL_FILE \"$$relative_file\" -library neorv32"; \
		grep -Fqx "$$assignment" "$(QUARTUS_QSF)" || printf '%s\n' "$$assignment" >> "$(QUARTUS_QSF)"; \
	done

quartus_synth_check: quartus_update_qsf
	cd src && $(QMAP) --read_settings_files=on \
	--write_settings_files=off \
	--analysis_and_elaboration \
	$(PROJECT)

quartus_synth: quartus_update_qsf
	cd src && $(QMAP) $(PROJECT)
	cd src && $(QFIT) $(PROJECT)
	cd src && $(QASM) $(PROJECT)
	cd src && $(QSTA) $(PROJECT)

quartus_program: quartus_synth
	cd src && $(QPGM) -c "$(CABLE)" -m jtag -o "p;$(Q_SOF)@1"

# Writes the on-chip flash so the design loads at every power-up. MAX 10 flash is
# written in real-time ISP mode, which requires user mode, so the SOF goes first.
quartus_flash: quartus_synth
	@test -f "$(Q_HOST_OUT_DIR)/$(PROJECT).pof" || { echo "$(Q_POF) was not generated"; exit 1; }
	cd src && $(QPGM) -c "$(CABLE)" -m jtag -o "p;$(Q_SOF)@1"
	cd src && $(QPGM) --bgp -c "$(CABLE)" -m jtag -o "pv;$(Q_POF)@1"

# This file is included via src/file_list_core.f, which is sourced from the neorv32 build system
# and modified to include this image instead of the original.
# The image must be generated from the custom SW included in the sources.
src/sw/build/neorv32_imem_image.vhd:
	make -C src/sw image

clean:
	rm -rf build test/build/basic_tb db src/db src/incremental_db src/output_files
	make -C src/sw clean_all
