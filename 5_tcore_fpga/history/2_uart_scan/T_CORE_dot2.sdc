create_clock -name clk50 -period 20 [get_ports MAX10_CLK1_50]
derive_clock_uncertainty
# Buttons, switches, LEDs and UART are asynchronous to the clock.
set_false_path -from [get_ports {KEY[*] TMD_D[*]}]
set_false_path -to [get_ports {LED[*] TMD_D[*]}]
