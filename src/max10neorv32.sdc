# maXimator on-board 10 MHz oscillator
create_clock -name clk_i -period 100.000 [get_ports clk_i]
derive_clock_uncertainty