.PHONY: all build verify view clean

NEORV_SRC = neorv32/rtl/core
NEORV_SRCS = $(shell sed 's|\$$NEORV32_HOME|neorv32|g' neorv32/rtl/file_list_core.f)

MAX10_SRC = src
MAX10_SRCS = $(wildcard $(MAX10_SRC)/*.vhd)

SRCS = ${NEORV_SRCS} ${MAX10_SRCS}

GHDL_FLAGS = --std=08 --work=neorv32 --ieee=standard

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

clean:
	rm -rf build test/build/basic_tb
