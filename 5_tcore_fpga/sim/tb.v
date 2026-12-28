`timescale 1ns/1ps
// Listens on one TMD_D pin (LISTEN) at 115200 baud, like the USB-UART adapter, and
// sends a byte from the PC side on pin 6.
module tb;
  parameter LISTEN = 2;
  parameter RUNS = 3;
  reg clk = 0; always #10 clk = ~clk;
  reg [1:0] key = 2'b10;
  wire [3:0] led;
  wire [7:0] tmd;
  reg pc_tx = 1;
  pullup pu [7:0] (tmd);
  assign (strong0, weak1) tmd[6] = pc_tx;
  reg clk2 = 0; always #10.01 clk2 = ~clk2;     // separate, slightly different oscillator
  T_CORE_dot2 dut (.MAX10_CLK1_50(clk), .MAX10_CLK2_50(clk2), .KEY(key), .LED(led), .TMD_D(tmd));
  wire rx = tmd[LISTEN];
  integer i, n = 0, bad = 0; reg [7:0] b;
  initial begin #1000 key = 2'b11; end
  always begin
    @(negedge rx); #(8680.6*1.5);
    for (i = 0; i < 8; i = i + 1) begin b[i] = rx; #8680.6; end
    if (rx !== 1) bad = bad + 1;
    if (LISTEN != 6) $write("%c", b);
  end
  initial begin
    #3000000 if (led[3] !== 0) $display("[tb] LED3 on without PC data");
    pc_tx = 0; #8680 pc_tx = 1; #20000;
    $display("\n[tb] LED3 after PC data = %b", led[3]);
  end
  always @(posedge clk) if (dut.acc && dut.is_status && dut.wr) begin
    n = n + 1;
    if (n == RUNS) begin
      #200000 $display("\nPROBE %h %h", dut.probe, dut.timer_probe);
      $display("[tb] done, led=%b framing errors=%0d", led, bad); $finish;
    end
  end
  initial begin #300000000; $display("[tb] timeout"); $finish; end
endmodule
