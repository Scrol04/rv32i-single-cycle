module pc (
  input  logic        clk,
  input  logic        rst,
  input  logic        en,
  input  logic        jump,
  input  logic [31:0] target,
  output logic [31:0] addr,
  output logic [31:0] addr4
);

  assign addr4 = addr + 32'd4;

  always_ff @(posedge clk)
    if (rst)     addr <= '0;
    else if (en) addr <= jump ? target : addr4;

endmodule
