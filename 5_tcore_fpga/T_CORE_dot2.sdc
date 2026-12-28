create_clock -name clk50 -period 20 [get_ports MAX10_CLK1_50]
create_clock -name clk50_timer -period 20 [get_ports MAX10_CLK2_50]
derive_clock_uncertainty
# Buttons, switches, LEDs and UART are asynchronous to the clock.
set_false_path -from [get_ports {KEY[*] TMD_D[*]}]
set_false_path -to [get_ports {LED[*] TMD_D[*]}]
# JTAG clock used by the result probe
create_clock -name altera_reserved_tck -period 100 [get_ports altera_reserved_tck]
set_clock_groups -asynchronous -group {clk50} -group {clk50_timer} -group {altera_reserved_tck}
