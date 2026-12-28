`timescale 1ns/1ps
module tb;
  reg clk = 0, resetn = 0;
  always #5 clk = ~clk;
  wire mem_valid, mem_instr;
  reg  mem_ready;
  wire [31:0] mem_addr, mem_wdata;
  wire [3:0]  mem_wstrb;
  reg  [31:0] mem_rdata;
  wire pcpi_valid, pcpi_wr, pcpi_wait, pcpi_ready;
  wire [31:0] pcpi_insn, pcpi_rs1, pcpi_rs2, pcpi_rd;
  pcpi_dot2 dot2_unit (.clk(clk), .resetn(resetn), .pcpi_valid(pcpi_valid), .pcpi_insn(pcpi_insn),
    .pcpi_rs1(pcpi_rs1), .pcpi_rs2(pcpi_rs2), .pcpi_wr(pcpi_wr), .pcpi_rd(pcpi_rd),
    .pcpi_wait(pcpi_wait), .pcpi_ready(pcpi_ready));
  picorv32 #(.ENABLE_FAST_MUL(1), .ENABLE_DIV(1), .ENABLE_PCPI(1), .PROGADDR_RESET(32'h0)) cpu (
    .clk(clk), .resetn(resetn),
    .mem_valid(mem_valid), .mem_instr(mem_instr), .mem_ready(mem_ready),
    .mem_addr(mem_addr), .mem_wdata(mem_wdata), .mem_wstrb(mem_wstrb), .mem_rdata(mem_rdata),
    .pcpi_valid(pcpi_valid), .pcpi_insn(pcpi_insn), .pcpi_rs1(pcpi_rs1), .pcpi_rs2(pcpi_rs2), .pcpi_wr(pcpi_wr), .pcpi_rd(pcpi_rd), .pcpi_wait(pcpi_wait), .pcpi_ready(pcpi_ready),
    .irq(32'b0));
  reg [31:0] mem [0:32767];
  integer cycles = 0;
  initial begin
    $readmemh("fw.hex", mem);
    repeat (10) @(posedge clk);
    resetn = 1;
  end
  always @(posedge clk) begin
    cycles <= cycles + 1;
    mem_ready <= 0;
    if (resetn && mem_valid && !mem_ready) begin
      mem_ready <= 1;
      if (mem_addr < 32'h20000) begin
        mem_rdata <= mem[mem_addr >> 2];
        if (mem_wstrb[0]) mem[mem_addr >> 2][7:0]   <= mem_wdata[7:0];
        if (mem_wstrb[1]) mem[mem_addr >> 2][15:8]  <= mem_wdata[15:8];
        if (mem_wstrb[2]) mem[mem_addr >> 2][23:16] <= mem_wdata[23:16];
        if (mem_wstrb[3]) mem[mem_addr >> 2][31:24] <= mem_wdata[31:24];
      end else if (mem_addr == 32'h10000000 && |mem_wstrb) begin
        $write("%c", mem_wdata[7:0]);
      end else if (mem_addr == 32'h20000000 && |mem_wstrb) begin
        $display("[sim] finished after %0d cycles", cycles);
        $finish;
      end
    end
    if (cycles > 5000000) begin $display("[sim] timeout"); $finish; end
  end
endmodule
