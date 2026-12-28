// PicoRV32 + custom dot2 instruction on the Terasic T-Core (MAX 10, 10M50DAF484C7G).
// Clock 50 MHz, UART 115200 8N1.
//
// Memory map:
//   0x00000000 - 0x0001ffff  128 KB block RAM (fw0..fw3.hex, one file per byte lane)
//   0x10000000               UART transmit (write stalls while the previous byte is sent)
//   0x20000000               status: bit 0 = PASS, bit 1 = FAIL
module T_CORE_dot2 #(parameter CLKDIV = 434) (   // 50,000,000 / 115,200
  input        MAX10_CLK1_50,
  input  [1:0] KEY,            // KEY[0] = reset, active low
  input  [3:0] SW,             // SW[0] picks the UART output pin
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
  wire [31:0] mem_addr, mem_wdata, mem_rdata;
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
  wire is_status = mem_addr == 32'h2000_0000;
  wire wr        = |mem_wstrb;
  wire acc       = mem_valid && !mem_ready;

  // ---------------------------------------------------------------- RAM
  // One 8-bit RAM per byte lane, a form Quartus maps onto M9K blocks.
  wire [3:0] we = (acc && is_ram) ? mem_wstrb : 4'b0000;
  ram_lane #(.INIT("fw0.hex")) ram0 (.clk(clk), .we(we[0]), .addr(mem_addr[16:2]), .d(mem_wdata[ 7: 0]), .q(mem_rdata[ 7: 0]));
  ram_lane #(.INIT("fw1.hex")) ram1 (.clk(clk), .we(we[1]), .addr(mem_addr[16:2]), .d(mem_wdata[15: 8]), .q(mem_rdata[15: 8]));
  ram_lane #(.INIT("fw2.hex")) ram2 (.clk(clk), .we(we[2]), .addr(mem_addr[16:2]), .d(mem_wdata[23:16]), .q(mem_rdata[23:16]));
  ram_lane #(.INIT("fw3.hex")) ram3 (.clk(clk), .we(we[3]), .addr(mem_addr[16:2]), .d(mem_wdata[31:24]), .q(mem_rdata[31:24]));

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

  // The teacher's Lab4 T_CORE.v sends UART out on TMD_D[2]; Terasic's original uses
  // TMD_D[7]. SW[0]=0 selects TMD_D[2], SW[0]=1 selects TMD_D[7]; the other pin floats.
  assign TMD_D[2]   = SW[0] ? 1'bz : uart_tx;
  assign TMD_D[7]   = SW[0] ? uart_tx : 1'bz;
  assign TMD_D[1:0] = 2'bzz;
  assign TMD_D[6:3] = 4'bzzzz;

  // ---------------------------------------------------------------- bus reply, status, LEDs
  reg [1:0]  status = 0;
  reg [24:0] hb = 0;
  always @(posedge clk) begin
    hb <= hb + 1'b1;
    if (!resetn) begin
      mem_ready <= 0; status <= 0;
    end else begin
      mem_ready <= acc && !(is_uart && wr && busy);
      if (acc && is_status && wr) status <= mem_wdata[1:0];
    end
  end

  assign LED[0] = status[0];          // PASS
  assign LED[1] = hb[24];             // heartbeat, about 1.5 Hz
  assign LED[2] = resetn;             // CPU running
  assign LED[3] = status[1] | trap;   // FAIL or CPU trap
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
