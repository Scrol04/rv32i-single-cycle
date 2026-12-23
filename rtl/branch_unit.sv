module branch_unit (
  input  logic [2:0]  funct3,
  input  logic [31:0] a,
  input  logic [31:0] b,
  output logic        taken
);

  logic cond;

  always_comb begin
    unique case (funct3[2:1])
      2'b00:   cond = (a == b);
      2'b10:   cond = ($signed(a) < $signed(b));
      2'b11:   cond = (a < b);
      default: cond = 1'b0;
    endcase
  end

  // funct3[0] selects the inverted condition: BNE, BGE, BGEU.
  assign taken = cond ^ funct3[0];

endmodule
