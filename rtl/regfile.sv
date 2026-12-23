module regfile (
  input  logic        clk,
  input  logic        we,
  input  logic [4:0]  rs1,
  input  logic [4:0]  rs2,
  input  logic [4:0]  rd,
  input  logic [31:0] wdata,
  output logic [31:0] rdata1,
  output logic [31:0] rdata2
);

  // No reset: a reset would stop FPGA tools from using distributed RAM.
  logic [31:0] regs [32];

  always_ff @(posedge clk)
    if (we) regs[rd] <= wdata;

  // x0 is forced on read, so its storage may hold anything.
  assign rdata1 = (rs1 == 5'd0) ? '0 : regs[rs1];
  assign rdata2 = (rs2 == 5'd0) ? '0 : regs[rs2];

endmodule
