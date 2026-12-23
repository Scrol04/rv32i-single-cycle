module imem #(
  parameter INIT_FILE = ""
) (
  input  logic [13:2] addr,
  output logic [31:0] rdata
);

  logic [31:0] mem [4096];

  initial if (INIT_FILE != "") $readmemh(INIT_FILE, mem);

  assign rdata = mem[addr];

endmodule
