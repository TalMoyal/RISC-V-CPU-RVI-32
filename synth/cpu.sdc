# Timing constraint for both CPUs: one clock on the clk pin.
# 10 ns = 100 MHz target. The Timing Analyzer reports the real Fmax anyway.
create_clock -name clk -period 10.000 [get_ports clk]
derive_clock_uncertainty
