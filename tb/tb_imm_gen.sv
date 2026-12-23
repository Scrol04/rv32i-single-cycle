module tb_imm_gen;
  import rv32i_pkg::*;

  logic [31:7] instr;
  imm_sel_t    sel;
  logic [31:0] imm;
  int          errors = 0, checks = 0;

  imm_gen dut (.*);

  // Each test encodes a known value the way an assembler does, with random
  // bits in the other fields, and expects the same value back.
  task automatic check(imm_sel_t s, int v);
    logic [31:7] w = 25'($urandom);
    case (s)
      IMM_I: w[31:20] = v[11:0];
      IMM_S: begin w[31:25] = v[11:5]; w[11:7] = v[4:0]; end
      IMM_B: begin w[31] = v[12]; w[7] = v[11]; w[30:25] = v[10:5]; w[11:8] = v[4:1]; end
      IMM_U: w[31:12] = v[31:12];
      IMM_J: begin w[31] = v[20]; w[19:12] = v[19:12]; w[20] = v[11]; w[30:21] = v[10:1]; end
      default: ;
    endcase
    instr = w; sel = s;
    #1;
    checks++;
    if (imm !== v) begin
      errors++;
      $display("%s instr[31:7]=%h got=%h want=%h", s.name(), w, imm, v);
    end
  endtask

  initial begin
    for (int v = -2048; v < 2048; v++) begin
      check(IMM_I, v);
      check(IMM_S, v);
      check(IMM_B, v * 2);
    end
    for (int v = -(1 << 19); v < (1 << 19); v += 37) begin
      check(IMM_J, v * 2);
      check(IMM_U, v << 12);
    end
    check(IMM_J, (1 << 20) - 2);
    check(IMM_U, 32'hfffff000);
    if (errors != 0) $fatal(1, "FAIL imm_gen: %0d of %0d checks", errors, checks);
    $display("PASS imm_gen (%0d checks)", checks);
    $finish(0);
  end
endmodule
