module tb_alu;
  import rv32i_pkg::*;

  alu_op_t     op;
  logic [31:0] a, b, y;
  int          errors = 0, checks = 0;

  alu dut (.*);

  // Reference results use 64-bit arithmetic and bit loops instead of the
  // operators used in the RTL.
  function automatic logic [31:0] ref_alu(alu_op_t o, logic [31:0] x, logic [31:0] z);
    longint      sx = longint'($signed(x)), sz = longint'($signed(z));
    longint      ux = longint'({32'b0, x}), uz = longint'({32'b0, z});
    int          n  = int'(z[4:0]);
    logic [31:0] r  = '0;
    case (o)
      ALU_ADD:  r = 32'(ux + uz);
      ALU_SUB:  r = 32'(ux + (64'h1_0000_0000 - uz));
      ALU_SLT:  r = (sx - sz < 0) ? 32'd1 : 32'd0;
      ALU_SLTU: r = (ux - uz < 0) ? 32'd1 : 32'd0;
      ALU_SLL:  for (int i = 0; i < 32; i++) r[i] = (i >= n) ? x[i-n] : 1'b0;
      ALU_SRL:  for (int i = 0; i < 32; i++) r[i] = (i + n < 32) ? x[i+n] : 1'b0;
      ALU_SRA:  for (int i = 0; i < 32; i++) r[i] = (i + n < 32) ? x[i+n] : x[31];
      ALU_XOR:  for (int i = 0; i < 32; i++) r[i] = (x[i] != z[i]);
      ALU_OR:   for (int i = 0; i < 32; i++) r[i] = (x[i] || z[i]);
      ALU_AND:  for (int i = 0; i < 32; i++) r[i] = (x[i] && z[i]);
      ALU_B:    r = z;
      default:  r = '0;
    endcase
    return r;
  endfunction

  task automatic check(alu_op_t o, logic [31:0] x, logic [31:0] z);
    op = o; a = x; b = z;
    #1;
    checks++;
    if (y !== ref_alu(o, x, z)) begin
      errors++;
      $display("%s a=%h b=%h got=%h want=%h", o.name(), x, z, y, ref_alu(o, x, z));
    end
  endtask

  logic [31:0] corner [8] = '{32'h0, 32'h1, 32'h1f, 32'h20, 32'h7fffffff,
                              32'h80000000, 32'hfffffffe, 32'hffffffff};

  initial begin
    for (alu_op_t o = o.first(); ; o = o.next()) begin
      foreach (corner[i]) foreach (corner[j]) check(o, corner[i], corner[j]);
      for (int n = 0; n < 32; n++) check(o, 32'h8000_0001, n);
      repeat (2000) check(o, $urandom, $urandom);
      if (o == o.last()) break;
    end
    if (errors != 0) $fatal(1, "FAIL alu: %0d of %0d checks", errors, checks);
    $display("PASS alu (%0d checks)", checks);
    $finish(0);
  end
endmodule
