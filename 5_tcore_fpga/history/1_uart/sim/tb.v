`timescale 1ns/1ps
// Decodes the UART pin at the real 115200 baud and stops after RUNS status results.
module tb;
  parameter SWSEL = 0;
  parameter RUNS = 1;
  reg clk = 0; always #10 clk = ~clk;
  reg [1:0] key = 2'b10;
  wire [3:0] led;
  wire [3:0] sw = SWSEL;
  wire [7:0] tmd;
  T_CORE_dot2 dut (.MAX10_CLK1_50(clk), .KEY(key), .SW(sw), .LED(led), .TMD_D(tmd));
  wire tx = SWSEL ? tmd[7] : tmd[2];
  wire idle_pin = SWSEL ? tmd[2] : tmd[7];
  integer i, n = 0; reg [7:0] b;
  initial begin #1000 key = 2'b11; end
  always begin
    @(negedge tx); #(8680.6*1.5);
    for (i = 0; i < 8; i = i + 1) begin b[i] = tx; #8680.6; end
    if (tx !== 1) $display("[tb] framing error");
    $write("%c", b);
  end
  always @(posedge clk) if (dut.acc && dut.is_status && dut.wr) begin
    n = n + 1;
    if (n == RUNS) begin
      #200000; $display("\n[tb] led=%b (3:fail 2:run 1:heartbeat 0:pass) other TX pin=%b", led, idle_pin); $finish;
    end
  end
  initial begin #200000000; $display("[tb] timeout"); $finish; end
endmodule
