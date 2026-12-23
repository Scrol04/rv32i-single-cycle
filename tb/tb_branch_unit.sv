module tb_branch_unit;
  logic [2:0]  funct3;
  logic [31:0] a, b;
  logic        taken, want;
  int          errors = 0, checks = 0;

  branch_unit dut (.*);

  task automatic check(logic [2:0] f, logic [31:0] x, logic [31:0] z);
    longint sd = longint'($signed(x)) - longint'($signed(z));
    longint ud = longint'({32'b0, x}) - longint'({32'b0, z});
    funct3 = f; a = x; b = z;
    case (f)
      3'b000:  want = (ud == 0);
      3'b001:  want = (ud != 0);
      3'b100:  want = (sd < 0);
      3'b101:  want = (sd >= 0);
      3'b110:  want = (ud < 0);
      default: want = (ud >= 0);
    endcase
    #1;
    checks++;
    if (taken !== want) begin
      errors++;
      $display("funct3=%b a=%h b=%h got=%b want=%b", f, x, z, taken, want);
    end
  endtask

  logic [31:0] corner [6] = '{32'h0, 32'h1, 32'h7fffffff, 32'h80000000, 32'hfffffffe, 32'hffffffff};
  logic [2:0]  ops    [6] = '{3'b000, 3'b001, 3'b100, 3'b101, 3'b110, 3'b111};
  logic [31:0] r;

  initial begin
    foreach (ops[k]) begin
      foreach (corner[i]) foreach (corner[j]) check(ops[k], corner[i], corner[j]);
      repeat (2000) begin
        r = $urandom;
        check(ops[k], r, $urandom);
        check(ops[k], r, r);
      end
    end
    if (errors != 0) $fatal(1, "FAIL branch_unit: %0d of %0d checks", errors, checks);
    $display("PASS branch_unit (%0d checks)", checks);
    $finish(0);
  end
endmodule
