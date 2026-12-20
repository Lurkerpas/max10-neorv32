-- Blinker module for controlling LED blinking patterns.
-- Module is a slave connected via Wishbone interface compatible with NEORV32 X-Bus.
-- The following registers are available:
-- - 0x00: Control register (RW)
-- - 0x04: Blink pattern register (RW)
-- - 0x08: Blink output register (RO)
-- Control register bits:
-- - Bit 0: Enable blinking
-- - Bit 1: Invert blinking pattern
-- - Bit 2-3: Blink mode
--  -- 00: Enabled bits blink on and off (one change per period)
--  -- 01: Enabled bits shift left, wrapping (one position per period)
--  -- 10: Enabled bits shift right, wrapping (one position per period)
--  -- 11: Reserved
-- - Bit 4-10: Reserved
-- - Bit 11-15: Pattern size (number of bits of the blink pattern register that are used)
--              It affects when the pattern wraps around in shift modes.
-- - Bit 16-31: Blink period (in miliseconds)
-- Blink pattern register bits:
-- - Bit 0-31: Blink pattern
-- Blink output register bits:
-- - Bit 0-31: Current blink output (reflecting size, shifts, inversions, and blinking state)
--             In practice, it mirrors the LED output assuming that all LEDs would be connected
-- In addition to the Wishbone interface, the module provides:
-- - generic CLK_FREQ indicating clock frequency, used for converting the blink period in miliseconds to actual clock cycles
-- - generic LED_COUNT indicating the number of LEDs controlled by the module (affects the size of led_out, does not affect blink output register)
-- - signal led_out indicating the current LED output state. 

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity blinker is
  generic (
    CLK_FREQ  : natural := 10000000;
    LED_COUNT : natural := 4
  );
  port (
    clk_i   : in  std_ulogic;
    rstn_i  : in  std_ulogic;

    wb_cyc_i : in  std_ulogic;
    wb_stb_i : in  std_ulogic;
    wb_we_i  : in  std_ulogic;
    wb_sel_i : in  std_ulogic_vector(3 downto 0);
    wb_adr_i : in  std_ulogic_vector(31 downto 0);
    wb_dat_i : in  std_ulogic_vector(31 downto 0);
    wb_dat_o : out std_ulogic_vector(31 downto 0);
    wb_ack_o : out std_ulogic;

    led_out : out std_ulogic_vector(LED_COUNT-1 downto 0)
  );
end entity;

architecture blinker_rtl of blinker is

  constant CONTROL_REGISTER  : natural := 0;
  constant PATTERN_REGISTER  : natural := 1;
  constant OUTPUT_REGISTER   : natural := 2;

  constant WORD_WIDTH            : natural := 32;
  constant ADDRESS_REGISTER_LOW  : natural := 2;
  constant ADDRESS_REGISTER_HIGH : natural := 31;
  constant BYTE_LOW              : natural := 0;
  constant BYTE_HIGH             : natural := 7;
  constant BYTE_1_LOW            : natural := 8;
  constant BYTE_1_HIGH           : natural := 15;
  constant BYTE_2_LOW            : natural := 16;
  constant BYTE_2_HIGH           : natural := 23;
  constant BYTE_3_LOW            : natural := 24;
  constant BYTE_3_HIGH           : natural := 31;

  constant BLINK_ENABLE_BIT      : natural := 0;
  constant INVERT_PATTERN_BIT    : natural := 1;
  constant BLINK_MODE_LOW_BIT    : natural := 2;
  constant BLINK_MODE_HIGH_BIT   : natural := 3;
  constant PATTERN_SIZE_LOW_BIT  : natural := 11;
  constant PATTERN_SIZE_HIGH_BIT : natural := 15;
  constant BLINK_PERIOD_LOW_BIT  : natural := 16;
  constant BLINK_PERIOD_HIGH_BIT : natural := 31;
  constant DEFAULT_PATTERN_SIZE  : natural := 32;
  constant WORD_HIGH             : natural := 31;
  constant MILLISECONDS_PER_SECOND : natural := 1000;

  constant BLINK_PATTERN_ON_OFF : std_ulogic_vector(1 downto 0) := "00";
  constant BLINK_SHIFT_LEFT     : std_ulogic_vector(1 downto 0) := "01";
  constant BLINK_SHIFT_RIGHT    : std_ulogic_vector(1 downto 0) := "10";

  signal control_reg : std_ulogic_vector(31 downto 0);
  signal pattern_reg : std_ulogic_vector(31 downto 0);
  signal shift_state : std_ulogic_vector(31 downto 0);
  signal blink_output : std_ulogic_vector(31 downto 0);
  signal blink_phase  : std_ulogic;
  signal period_cnt   : natural;

  function register_index(address : std_ulogic_vector(31 downto 0)) return integer is
  begin
    if address(ADDRESS_REGISTER_HIGH downto ADDRESS_REGISTER_LOW) =
       std_ulogic_vector(to_unsigned(CONTROL_REGISTER, ADDRESS_REGISTER_HIGH-ADDRESS_REGISTER_LOW+1)) then
      return CONTROL_REGISTER;
    elsif address(ADDRESS_REGISTER_HIGH downto ADDRESS_REGISTER_LOW) =
          std_ulogic_vector(to_unsigned(PATTERN_REGISTER, ADDRESS_REGISTER_HIGH-ADDRESS_REGISTER_LOW+1)) then
      return PATTERN_REGISTER;
    elsif address(ADDRESS_REGISTER_HIGH downto ADDRESS_REGISTER_LOW) =
          std_ulogic_vector(to_unsigned(OUTPUT_REGISTER, ADDRESS_REGISTER_HIGH-ADDRESS_REGISTER_LOW+1)) then
      return OUTPUT_REGISTER;
    else
      return -1;
    end if;
  end function;

  function update_selected_bytes(
    old_value : std_ulogic_vector(31 downto 0);
    new_value : std_ulogic_vector(31 downto 0);
    byte_enable : std_ulogic_vector(3 downto 0)
  ) return std_ulogic_vector is
    variable result : std_ulogic_vector(31 downto 0);
  begin
    result := old_value;
    if byte_enable(0) = '1' then
      result(BYTE_HIGH downto BYTE_LOW) := new_value(BYTE_HIGH downto BYTE_LOW);
    end if;
    if byte_enable(1) = '1' then
      result(BYTE_1_HIGH downto BYTE_1_LOW) := new_value(BYTE_1_HIGH downto BYTE_1_LOW);
    end if;
    if byte_enable(2) = '1' then
      result(BYTE_2_HIGH downto BYTE_2_LOW) := new_value(BYTE_2_HIGH downto BYTE_2_LOW);
    end if;
    if byte_enable(3) = '1' then
      result(BYTE_3_HIGH downto BYTE_3_LOW) := new_value(BYTE_3_HIGH downto BYTE_3_LOW);
    end if;
    return result;
  end function;

  function get_pattern_size(control : std_ulogic_vector(31 downto 0)) return integer is
    variable size_value : integer;
  begin
    size_value := to_integer(unsigned(control(PATTERN_SIZE_HIGH_BIT downto PATTERN_SIZE_LOW_BIT)));
    if size_value = 0 then
      return DEFAULT_PATTERN_SIZE;
    else
      return size_value;
    end if;
  end function;

  function period_cycles(period_ms : natural) return natural is
  begin
    if period_ms = 0 then
      return 0;
    end if;
    return (period_ms * CLK_FREQ) / MILLISECONDS_PER_SECOND;
  end function;

  function shift_left(
    value : std_ulogic_vector(31 downto 0);
    size_value : integer
  ) return std_ulogic_vector is
    variable result : std_ulogic_vector(31 downto 0) := (others => '0');
  begin
    for i in 0 to WORD_HIGH loop
      if i < size_value then
        if i = 0 then
          result(i) := value(size_value-1);
        else
          result(i) := value(i-1);
        end if;
      end if;
    end loop;
    return result;
  end function;

  function shift_right(
    value : std_ulogic_vector(31 downto 0);
    size_value : integer
  ) return std_ulogic_vector is
    variable result : std_ulogic_vector(31 downto 0) := (others => '0');
  begin
    for i in 0 to 30 loop
      if i < size_value then
        if i = size_value-1 then
          result(i) := value(0);
        else
          result(i) := value(i+1);
        end if;
      end if;
    end loop;
    if size_value = WORD_WIDTH then
      result(WORD_HIGH) := value(0);
    end if;
    return result;
  end function;

  function calculate_blink_output(
    control : std_ulogic_vector(31 downto 0);
    pattern : std_ulogic_vector(31 downto 0);
    shifted : std_ulogic_vector(31 downto 0);
    phase : std_ulogic
  ) return std_ulogic_vector is
    variable result : std_ulogic_vector(31 downto 0) := (others => '0');
  begin
    if control(BLINK_ENABLE_BIT) = '1' then
      if control(BLINK_MODE_HIGH_BIT downto BLINK_MODE_LOW_BIT) = BLINK_PATTERN_ON_OFF then
        if phase = '1' then
          result := pattern;
        end if;
      elsif control(BLINK_MODE_HIGH_BIT downto BLINK_MODE_LOW_BIT) = BLINK_SHIFT_LEFT
         or control(BLINK_MODE_HIGH_BIT downto BLINK_MODE_LOW_BIT) = BLINK_SHIFT_RIGHT then
        result := shifted;
      end if;

      if control(INVERT_PATTERN_BIT) = '1' then
        result := not result;
      end if;
    end if;

    for i in 0 to WORD_HIGH loop
      if i >= get_pattern_size(control) then
        result(i) := '0';
      end if;
    end loop;

    return result;
  end function;

begin

  -- Wishbone bus
  wb_dat_o <= control_reg  when (wb_cyc_i and wb_stb_i) = '1'
                             and wb_we_i = '0'
                             and register_index(wb_adr_i) = CONTROL_REGISTER
                             else
              pattern_reg  when (wb_cyc_i and wb_stb_i) = '1'
                             and wb_we_i = '0'
                             and register_index(wb_adr_i) = PATTERN_REGISTER
                             else
              blink_output when (wb_cyc_i and wb_stb_i) = '1'
                             and wb_we_i = '0'
                             and register_index(wb_adr_i) = OUTPUT_REGISTER
                             else (others => '0');

  wb_ack_o <= wb_cyc_i and wb_stb_i;

  led_output_process: process(all)
  begin
    led_out <= (others => '0');
    for i in 0 to LED_COUNT-1 loop
      if i < WORD_WIDTH then
        led_out(i) <= blink_output(i);
      end if;
    end loop;
  end process;

  blink_process: process(clk_i, rstn_i)
    variable target_cycles : natural;
    variable size_value : integer;
  begin
    if rstn_i = '0' then
      control_reg <= (others => '0');
      pattern_reg <= (others => '0');
      shift_state <= (others => '0');
      blink_phase <= '0';
      period_cnt <= 0;

    elsif rising_edge(clk_i) then

      -- Register writes
      if (wb_cyc_i = '1') and (wb_stb_i = '1') and (wb_we_i = '1') then
        if register_index(wb_adr_i) = CONTROL_REGISTER then
          control_reg <= update_selected_bytes(control_reg, wb_dat_i, wb_sel_i);
          period_cnt <= 0;

        elsif register_index(wb_adr_i) = PATTERN_REGISTER then
          pattern_reg <= update_selected_bytes(pattern_reg, wb_dat_i, wb_sel_i);
          shift_state <= update_selected_bytes(shift_state, wb_dat_i, wb_sel_i);
          blink_phase <= '0';
          period_cnt <= 0;
        end if;
      end if;

      -- Period and blink state
      if control_reg(BLINK_ENABLE_BIT) = '1' then
        target_cycles := period_cycles(to_integer(unsigned(
          control_reg(BLINK_PERIOD_HIGH_BIT downto BLINK_PERIOD_LOW_BIT)
        )));

        if target_cycles > 0 then
          if period_cnt + 1 >= target_cycles then
            period_cnt <= 0;

            if control_reg(BLINK_MODE_HIGH_BIT downto BLINK_MODE_LOW_BIT) = BLINK_PATTERN_ON_OFF then
              blink_phase <= not blink_phase;
            elsif control_reg(BLINK_MODE_HIGH_BIT downto BLINK_MODE_LOW_BIT) = BLINK_SHIFT_LEFT then
              size_value := get_pattern_size(control_reg);
              shift_state <= shift_left(shift_state, size_value);
            elsif control_reg(BLINK_MODE_HIGH_BIT downto BLINK_MODE_LOW_BIT) = BLINK_SHIFT_RIGHT then
              size_value := get_pattern_size(control_reg);
              shift_state <= shift_right(shift_state, size_value);
            end if;
          else
            period_cnt <= period_cnt + 1;
          end if;
        end if;
      else
        period_cnt <= 0;
      end if;
    end if;
  end process;

  blink_output_process: process(all)
  begin
    blink_output <= calculate_blink_output(
      control_reg,
      pattern_reg,
      shift_state,
      blink_phase
    );
  end process;

end architecture;

