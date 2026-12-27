module dmem #(
  parameter INIT_FILE = ""
) (
  input  logic        clk,
  input  logic [3:0]  wstrb,
  input  logic [13:2] addr,
  input  logic [31:0] wdata,
  output logic [31:0] rdata
);

  logic [31:0] mem [4096];

  initial if (INIT_FILE != "") $readmemh(INIT_FILE, mem);

  always @(posedge clk)  // not always_ff: $readmemh writes mem too
    for (int i = 0; i < 4; i++)
      if (wstrb[i]) mem[addr][8*i +: 8] <= wdata[8*i +: 8];

  assign rdata = mem[addr];

endmodule
