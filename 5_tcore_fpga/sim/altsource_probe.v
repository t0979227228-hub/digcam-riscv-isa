// Simulation stand-in for the Quartus altsource_probe block.
module altsource_probe #(
  parameter enable_metastability = "NO", instance_id = "UNUSED", probe_width = 1,
  sld_auto_instance_index = "YES", sld_instance_index = 0, source_initial_value = "0", source_width = 1
) (input [probe_width-1:0] probe, output [source_width-1:0] source, input source_clk, input source_ena);
  assign source = 0;
endmodule
