MAKEFILE_PATH := $(abspath $(lastword $(MAKEFILE_LIST)))
NEORV32_HOME := $(abspath $(dir $(MAKEFILE_PATH))/../../neorv32)

RISCV_PREFIX ?= riscv32-unknown-elf-
# Hardware multiplication and division are disabled in the CPU; keep the
# compiled ISA free of the M extension so multiply/divide uses compiler helpers.
MARCH := rv32i_zicsr_zifencei
MABI := ilp32

USER_FLAGS += -Wl,--defsym,__neorv32_rom_size=16k
USER_FLAGS += -Wl,--defsym,__neorv32_ram_size=16k

APP_SRC := main.c blinker.c
APP_INC := -I .
BUILD_DIR := build/
APP_ELF := $(BUILD_DIR)/neorv32_imem_image
APP_FLT := $(BUILD_DIR)/neorv32_imem_image.bin
APP_VHD := $(BUILD_DIR)/neorv32_imem_image.vhd

SW := $(APP_ELF)
SW_VHDL := $(APP_VHD)

include $(NEORV32_HOME)/sw/common/common.mk
