library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library neorv32;
use neorv32.neorv32_package.all;

entity basic_tb is
end entity;

architecture basic_tb_rtl of basic_tb is

  signal clk   : std_ulogic := '0';
  signal rstn  : std_ulogic := '0';
  signal led   : std_ulogic_vector(3 downto 0);
  signal uart0_txd : std_ulogic;
  signal uart0_rxd : std_ulogic;

begin

  -- Clock generation --
  clk <= not clk after 50 ns; -- 10 MHz clock

  -- DUT instantiation --
  dut: entity work.max10neorv32
    port map (
      clk_i       => clk,
      rstn_i      => rstn,
      led_o       => led,
      uart0_txd_o => uart0_txd,
      uart0_rxd_i => uart0_rxd
    );

  test_process: process
  begin
    rstn <= '0';
    wait for 100 ns;
    rstn <= '1';
    wait;

    
  end process;

end architecture;