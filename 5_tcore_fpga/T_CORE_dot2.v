// PicoRV32 + custom dot2 instruction on the Terasic T-Core (MAX 10, 10M50DAF484C7G).
// Clock 50 MHz, UART 115200 8N1.
//
// Memory map:
//   0x00000000 - 0x0001ffff  128 KB block RAM (fw0..fw3.hex, one file per byte lane)
//   0x10000000               UART transmit (write stalls while the previous byte is sent)
//   0x10000004               number of the TMD_D pin that carries the UART output
//   0x20000000               status: bit 0 = PASS, bit 1 = FAIL
//   0x30000000 - 0x3000003c  sixteen result words, readable over JTAG (read_result.bat)
//   0x40000000               timer in microseconds, driven by the second clock input
module T_CORE_dot2 #(parameter CLKDIV = 434) (   // 50,000,000 / 115,200
  input        MAX10_CLK1_50,  // CPU clock
  input        MAX10_CLK2_50,  // timer clock
  input  [1:0] KEY,            // KEY[0] = reset, active low
  output [3:0] LED,            // active high
  inout  [7:0] TMD_D,
  output       EX_LED_RGB_D,
  output       OB_LED_RGB_D
);
  wire clk = MAX10_CLK1_50;

  // ---------------------------------------------------------------- reset
  reg [1:0] key_sync = 2'b00;
  reg [7:0] rcnt = 0;
  reg       resetn = 0;
  always @(posedge clk) begin
    key_sync <= {key_sync[0], KEY[0]};
    if (!key_sync[1]) begin
      rcnt <= 0; resetn <= 0;
    end else if (rcnt != 8'hff) rcnt <= rcnt + 1'b1;
    else resetn <= 1;
  end

  // ---------------------------------------------------------------- CPU
  wire        mem_valid, mem_instr, trap;
  wire [31:0] mem_addr, mem_wdata, mem_rdata, ram_rdata;
  wire [3:0]  mem_wstrb;
  reg         mem_ready = 0;
  wire        pcpi_valid, pcpi_wr, pcpi_wait, pcpi_ready;
  wire [31:0] pcpi_insn, pcpi_rs1, pcpi_rs2, pcpi_rd;

  picorv32 #(.ENABLE_FAST_MUL(1), .ENABLE_DIV(1), .ENABLE_PCPI(1), .PROGADDR_RESET(32'h0)) cpu (
    .clk(clk), .resetn(resetn), .trap(trap),
    .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
    .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb), .mem_rdata(mem_rdata),
    .pcpi_valid(pcpi_valid), .pcpi_insn(pcpi_insn), .pcpi_rs1(pcpi_rs1), .pcpi_rs2(pcpi_rs2),
    .pcpi_wr(pcpi_wr), .pcpi_rd(pcpi_rd), .pcpi_wait(pcpi_wait), .pcpi_ready(pcpi_ready),
    .irq(32'b0));

  // our custom instruction
  pcpi_dot2 dot2_unit (
    .clk(clk), .resetn(resetn),
    .pcpi_valid(pcpi_valid), .pcpi_insn(pcpi_insn), .pcpi_rs1(pcpi_rs1), .pcpi_rs2(pcpi_rs2),
    .pcpi_wr(pcpi_wr), .pcpi_rd(pcpi_rd), .pcpi_wait(pcpi_wait), .pcpi_ready(pcpi_ready));

  wire is_ram    = mem_addr < 32'h0002_0000;
  wire is_uart   = mem_addr == 32'h1000_0000;
  wire is_pinsel = mem_addr == 32'h1000_0004;
  wire is_result = mem_addr[31:6] == 26'h0C0_0000;
  wire is_timer  = mem_addr == 32'h4000_0000;
  wire is_status = mem_addr == 32'h2000_0000;
  wire wr        = |mem_wstrb;
  wire acc       = mem_valid && !mem_ready;

  // ---------------------------------------------------------------- RAM
  // One 8-bit RAM per byte lane, a form Quartus maps onto M9K blocks.
  wire [3:0] we = (acc && is_ram) ? mem_wstrb : 4'b0000;
  ram_lane #(.INIT("fw0.hex")) ram0 (.clk(clk), .we(we[0]), .addr(mem_addr[16:2]), .d(mem_wdata[ 7: 0]), .q(ram_rdata[ 7: 0]));
  ram_lane #(.INIT("fw1.hex")) ram1 (.clk(clk), .we(we[1]), .addr(mem_addr[16:2]), .d(mem_wdata[15: 8]), .q(ram_rdata[15: 8]));
  ram_lane #(.INIT("fw2.hex")) ram2 (.clk(clk), .we(we[2]), .addr(mem_addr[16:2]), .d(mem_wdata[23:16]), .q(ram_rdata[23:16]));
  ram_lane #(.INIT("fw3.hex")) ram3 (.clk(clk), .we(we[3]), .addr(mem_addr[16:2]), .d(mem_wdata[31:24]), .q(ram_rdata[31:24]));

  // ---------------------------------------------------------------- timer
  // The timer counts microseconds of MAX10_CLK2_50, so it does not depend on the CPU
  // clock or its cycle counter.
  reg [5:0] us_div = 0;
  reg       us_toggle = 0;
  always @(posedge MAX10_CLK2_50)
    if (us_div == 6'd49) begin us_div <= 0; us_toggle <= ~us_toggle; end
    else us_div <= us_div + 1'b1;

  reg [2:0]  us_sync = 0;
  reg [31:0] timer = 0;
  reg [31:0] timer_rdata = 0;
  reg        timer_sel = 0;
  always @(posedge clk) begin
    us_sync <= {us_sync[1:0], us_toggle};
    if (us_sync[2] != us_sync[1]) timer <= timer + 1'b1;
    timer_rdata <= timer;
    timer_sel <= is_timer;
  end
  assign mem_rdata = timer_sel ? timer_rdata : ram_rdata;

  // ---------------------------------------------------------------- UART TX
  reg [9:0]  sh = 10'h3ff;
  reg [15:0] bc = 0;
  reg [3:0]  nb = 0;
  wire       busy = (nb != 0);
  wire       uart_tx = sh[0];
  always @(posedge clk) begin
    if (busy) begin
      if (bc == CLKDIV-1) begin
        bc <= 0; sh <= {1'b1, sh[9:1]}; nb <= nb - 1'b1;
      end else bc <= bc + 1'b1;
    end else if (acc && is_uart && wr) begin
      sh <= {1'b1, mem_wdata[7:0], 1'b0}; nb <= 4'd10; bc <= 0;
    end
  end

  // The firmware sends its report on TMD_D[0], then TMD_D[1], ... so the report shows up
  // whichever pin the USB-UART adapter listens on. Pins are only ever pulled low (a weak
  // pull-up makes the high level), so a pin driven by the adapter is not fought hard.
  reg [2:0] pinsel = 0;
  always @(posedge clk) if (acc && is_pinsel && wr && !busy) pinsel <= mem_wdata[2:0];

  // A low level of 5 us or more on a pin we are not using means data from the PC.
  wire [7:0] rx_seen;
  genvar i;
  generate for (i = 0; i < 8; i = i + 1) begin : tmd
    assign TMD_D[i] = (pinsel == i && !uart_tx) ? 1'b0 : 1'bz;
    reg [1:0] sync = 2'b11;
    reg [7:0] low = 0;
    always @(posedge clk) begin
      sync <= {sync[0], TMD_D[i]};
      if (sync[1] || pinsel == i) low <= 0;
      else if (low != 8'hff) low <= low + 1'b1;
    end
    assign rx_seen[i] = (low == 8'd250);
  end endgenerate
  reg [23:0] rx_led = 0;     // keeps the LED on for about 0.3 s
  always @(posedge clk)
    if (|rx_seen) rx_led <= 24'hffffff;
    else if (rx_led != 0) rx_led <= rx_led - 1'b1;

  // ---------------------------------------------------------------- results over JTAG
  // Quartus "In-System Sources and Probes": the PC reads these bits through the USB-Blaster.
  reg [31:0] result [0:15];
  always @(posedge clk) if (acc && is_result && wr) result[mem_addr[5:2]] <= mem_wdata;

  reg [7:0] rx_pins = 0;     // TMD_D pins that have received PC data since reset
  always @(posedge clk) if (!resetn) rx_pins <= 0; else rx_pins <= rx_pins | rx_seen;

  wire [287:0] probe = {
    8'hD2, rx_pins, 12'b0, trap, resetn, status,
    result[7], result[6], result[5], result[4], result[3], result[2], result[1], result[0]};
  altsource_probe #(
    .enable_metastability("NO"), .instance_id("DOT2"), .probe_width(288),
    .sld_auto_instance_index("YES"), .sld_instance_index(0),
    .source_initial_value("0"), .source_width(1)
  ) jtag_probe (.probe(probe), .source(), .source_clk(1'b0), .source_ena(1'b1));

  wire [287:0] timer_probe = {
    32'h7100_0000,
    result[15], result[14], result[13], result[12], result[11], result[10], result[9], result[8]};
  altsource_probe #(
    .enable_metastability("NO"), .instance_id("TIMR"), .probe_width(288),
    .sld_auto_instance_index("YES"), .sld_instance_index(1),
    .source_initial_value("0"), .source_width(1)
  ) jtag_timer_probe (.probe(timer_probe), .source(), .source_clk(1'b0), .source_ena(1'b1));

  // ---------------------------------------------------------------- bus reply, status, LEDs
  reg [1:0]  status = 0;
  reg [24:0] hb = 0;
  always @(posedge clk) begin
    hb <= hb + 1'b1;
    if (!resetn) begin
      mem_ready <= 0; status <= 0;
    end else begin
      mem_ready <= acc && !((is_uart || is_pinsel) && wr && busy);
      if (acc && is_status && wr) status <= mem_wdata[1:0];
    end
  end

  assign LED[0] = status[0];          // PASS
  assign LED[1] = hb[24];             // heartbeat, about 1.5 Hz
  assign LED[2] = resetn;             // CPU running
  assign LED[3] = (rx_led != 0);      // data arriving from the PC
  assign EX_LED_RGB_D = 1'b0;
  assign OB_LED_RGB_D = 1'b0;
endmodule

module ram_lane #(parameter INIT = "fw0.hex") (
  input clk, input we, input [14:0] addr, input [7:0] d, output reg [7:0] q
);
  (* ramstyle = "M9K" *) reg [7:0] mem [0:32767];
  initial $readmemh(INIT, mem);
  always @(posedge clk) begin
    if (we) mem[addr] <= d;
    q <= mem[addr];
  end
endmodule
