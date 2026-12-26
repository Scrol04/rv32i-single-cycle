module tb_regfile;
  logic        clk = 0, we = 0;
  logic [4:0]  rs1 = 0, rs2 = 0, rd = 0;
  logic [31:0] wdata = 0, rdata1, rdata2;
  logic [31:0] model [32];
  int          errors = 0, checks = 0;
  bit          model_valid = 0;

  regfile dut (.*);

  initial forever #5 clk = ~clk;

  task automatic check(logic [4:0] r1, logic [4:0] r2);
    rs1 = r1; rs2 = r2;
    #1;
    checks += 2;
    if (rdata1 !== model[r1] || rdata2 !== model[r2]) begin
      errors++;
      $display("x%0d=%h want %h, x%0d=%h want %h", r1, rdata1, model[r1], r2, rdata2, model[r2]);
    end
  endtask

  task automatic write(logic en, logic [4:0] r, logic [31:0] d);
    @(negedge clk);
    we = en; rd = r; wdata = d;
    // The old value must stay visible until the clock edge.
    if (model_valid) check(r, r);
    @(posedge clk);
    if (en && r != 0) model[r] = d;
    #1;
    we = 0;
  endtask

  initial begin
    model[0] = 0;
    for (int i = 0; i < 32; i++) write(1, 5'(i), 32'hA5A5_0000 + i);
    model_valid = 1;
    for (int i = 0; i < 32; i++) check(5'(i), 5'(31 - i));
    repeat (5000) begin
      write(1'($urandom), 5'($urandom), $urandom);
      check(5'($urandom), 5'($urandom));
    end
    if (errors != 0) $fatal(1, "FAIL regfile: %0d errors in %0d checks", errors, checks);
    $display("PASS regfile (%0d checks)", checks);
    $finish(0);
  end
endmodule
