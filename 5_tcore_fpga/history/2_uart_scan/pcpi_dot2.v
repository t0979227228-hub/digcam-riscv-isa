// dot2: rd = rs1[15:0]*rs2[15:0] + rs1[31:16]*rs2[31:16]  (signed int16 lanes)
// encoding: custom-0 opcode 0001011, funct3 = 001, funct7 = 0000000 (R-type)
module pcpi_dot2 (
    input clk, input resetn,
    input pcpi_valid, input [31:0] pcpi_insn, input [31:0] pcpi_rs1, input [31:0] pcpi_rs2,
    output reg pcpi_wr, output reg [31:0] pcpi_rd, output pcpi_wait, output reg pcpi_ready
);
    wire instr_dot2 = resetn && pcpi_valid && pcpi_insn[6:0] == 7'b0001011 &&
                      pcpi_insn[14:12] == 3'b001 && pcpi_insn[31:25] == 7'b0000000;
    wire signed [15:0] a0 = pcpi_rs1[15:0];
    wire signed [15:0] a1 = pcpi_rs1[31:16];
    wire signed [15:0] b0 = pcpi_rs2[15:0];
    wire signed [15:0] b1 = pcpi_rs2[31:16];
    wire signed [31:0] p0 = a0 * b0;
    wire signed [31:0] p1 = a1 * b1;
    assign pcpi_wait = 1'b0;
    always @(posedge clk) begin
        pcpi_wr <= 0;
        pcpi_ready <= 0;
        pcpi_rd <= 32'b0;
        if (instr_dot2 && !pcpi_ready) begin
            pcpi_wr <= 1;
            pcpi_ready <= 1;
            pcpi_rd <= p0 + p1;
        end
    end
endmodule
