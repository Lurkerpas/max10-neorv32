-- Top-level entity for MAX10 NEORV32 with bootloader setup
-- Derived from neorv32/rtl/test_setups/neorv32_test_setup_bootloader.vhd
-- Adapted for Maximator MAX10 FPGA board

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library neorv32;
use neorv32.neorv32_package.all;

entity max10neorv32 is
  generic (
    CLOCK_FREQUENCY : natural := 10000000; -- 10 MHz
    IMEM_SIZE       : natural := 16*1024;  -- 16 kB of instruction memory
    DMEM_SIZE       : natural := 16*1024   -- 16 kB of data memory
  );
  port (
    clk_i       : in  std_ulogic; -- global clock, rising edge
    rstn_i      : in  std_ulogic; -- global reset, low-active, async
    
    led_o      : out std_ulogic_vector(3 downto 0); -- 4 status LEDs of the board
    
    -- UART0 --
    uart0_txd_o : out std_ulogic; -- UART0 send data
    uart0_rxd_i : in  std_ulogic  -- UART0 receive data
  );
end entity;

architecture max10neorv32_rtl of max10neorv32 is

  constant BLINKER_BASE : std_ulogic_vector(31 downto 0) := x"F0000000";

  signal xbus_adr : std_ulogic_vector(31 downto 0);
  signal xbus_dat_out : std_ulogic_vector(31 downto 0);
  signal xbus_dat_in : std_ulogic_vector(31 downto 0);
  signal xbus_we : std_ulogic;
  signal xbus_sel : std_ulogic_vector(3 downto 0);
  signal xbus_stb : std_ulogic;
  signal xbus_cyc : std_ulogic;
  signal xbus_ack : std_ulogic;

  signal blinker_selected : std_ulogic;
  signal blinker_ack : std_ulogic;
  signal blinker_dat_out : std_ulogic_vector(31 downto 0);
  signal blinker_led_out : std_ulogic_vector(3 downto 0);

begin

  -- The Core Of The Problem ----------------------------------------------------------------
  -- -------------------------------------------------------------------------------------------
  neorv32_top_inst: neorv32_top
  generic map (
    -- Clocking --
    CLOCK_FREQUENCY  => CLOCK_FREQUENCY,   -- clock frequency of clk_i in Hz
    -- Boot Configuration --
    BOOT_MODE_SELECT => 2,                 -- boot from pre-initialized IMEM-ROM
    -- RISC-V CPU Extensions --
    RISCV_ISA_C      => true,              -- implement compressed extension?
    RISCV_ISA_M      => true,              -- implement mul/div extension?
    RISCV_ISA_Zicntr => true,              -- implement base counters?
    -- Internal Instruction memory --
    IMEM_EN          => true,              -- implement processor-internal instruction memory
    IMEM_SIZE        => IMEM_SIZE, -- size of processor-internal instruction memory in bytes
    -- Internal Data memory --
    DMEM_EN          => true,              -- implement processor-internal data memory
    DMEM_SIZE        => DMEM_SIZE, -- size of processor-internal data memory in bytes
    -- Processor peripherals --
    IO_GPIO_NUM      => 4,                 -- number of GPIO input/output pairs (0..32)
                                           -- GPIO peripheral enabled but not used for LEDs
    XBUS_EN          => true,               -- external bus for the blinker peripheral
    XBUS_TIMEOUT     => 2048,
    IO_CLINT_EN      => true,              -- implement core local interruptor (CLINT)?
    IO_UART0_EN      => true               -- implement primary universal asynchronous receiver/transmitter (UART0)?
  )
  port map (
    -- Global control --
    clk_i       => clk_i,        -- global clock, rising edge
    rstn_i      => rstn_i,       -- global reset, low-active, async
    -- External bus interface --
    xbus_adr_o  => xbus_adr,
    xbus_dat_o  => xbus_dat_out,
    xbus_we_o   => xbus_we,
    xbus_sel_o  => xbus_sel,
    xbus_stb_o  => xbus_stb,
    xbus_cyc_o  => xbus_cyc,
    xbus_dat_i  => xbus_dat_in,
    xbus_ack_i  => xbus_ack,
    xbus_err_i  => '0',
    -- primary UART0 (available if IO_UART0_EN = true) --
    uart0_txd_o => uart0_txd_o,  -- UART0 send data
    uart0_rxd_i => uart0_rxd_i   -- UART0 receive data
  );

  blinker_selected <= '1' when
    (xbus_cyc = '1') and
    (xbus_stb = '1') and
    (xbus_adr(31 downto 8) = BLINKER_BASE(31 downto 8))
    else '0';

  blinker_inst: entity work.blinker
  generic map (
    CLK_FREQ  => CLOCK_FREQUENCY,
    LED_COUNT => 4
  )
  port map (
    clk_i    => clk_i,
    rstn_i   => rstn_i,
    wb_cyc_i => blinker_selected,
    wb_stb_i => blinker_selected,
    wb_we_i  => xbus_we,
    wb_sel_i => xbus_sel,
    wb_adr_i => x"0000" & xbus_adr(15 downto 0),
    wb_dat_i => xbus_dat_out,
    wb_dat_o => blinker_dat_out,
    wb_ack_o => blinker_ack,
    led_out  => blinker_led_out
  );

  xbus_dat_in <= blinker_dat_out when blinker_selected = '1'
                  else (others => '0');
  xbus_ack <= blinker_ack when blinker_selected = '1'
              else '0';

  -- User LEDs, active high
  led_o <= blinker_led_out;

end architecture;
