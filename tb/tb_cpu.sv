// Runs one program until the CPU halts.
//   +hex=FILE    program image, loaded into both memories
//   +error=0|1   expected error flag (default 0)
//   +max=N       cycle limit (default 100000)
//   +trace       print one line per executed instruction
module tb_cpu;
  logic  clk = 0, rst = 1, halt, error;
  string hex;
  int    want_error = 0, max = 100000, cycles = 0;
  logic [31:0] stop_pc;

  cpu_top dut (.*);

  initial forever #5 clk = ~clk;

  always @(negedge clk) if (!rst) begin
    if (dut.stop && (dut.u_regfile.we || dut.u_dmem.wstrb != 0))
      $fatal(1, "FAIL %s: write while stopping at pc=%h", hex, dut.pc);
    if ($test$plusargs("trace") && !halt)
      $display("pc=%h instr=%h a=%h b=%h imm=%h alu=%h we=%b rd=x%0d wb=%h wstrb=%b wdata=%h redirect=%b",
               dut.pc, dut.instr, dut.alu_a, dut.alu_b, dut.imm, dut.alu_y, dut.u_regfile.we,
               dut.instr[11:7], dut.wb_data, dut.u_dmem.wstrb, dut.mem_wdata, dut.redirect);
  end

  // Reset must block writes too. The pulse ends before the next clock edge, so
  // the synchronous reset does not take effect.
  initial forever begin
    @(negedge clk);
    if (!rst) begin
      #1 rst = 1;
      #1 if (dut.u_regfile.we || dut.u_dmem.wstrb != 0)
        $fatal(1, "FAIL %s: write during reset at pc=%h", hex, dut.pc);
      rst = 0;
    end
  end

  initial begin
    if (!$value$plusargs("hex=%s", hex)) $fatal(1, "missing +hex");
    void'($value$plusargs("error=%d", want_error));
    void'($value$plusargs("max=%d", max));
    $readmemh(hex, dut.u_imem.mem);
    $readmemh(hex, dut.u_dmem.mem);

    repeat (2) @(posedge clk);
    #1 rst = 0;
    while (!halt) begin
      @(posedge clk);
      #1 cycles++;
      if (cycles > max) $fatal(1, "FAIL %s: no halt after %0d cycles, pc=%h", hex, max, dut.pc);
    end

    stop_pc = dut.pc;
    repeat (5) @(posedge clk);
    #1;
    if (!halt || dut.pc != stop_pc) $fatal(1, "FAIL %s: halt did not hold", hex);
    if (error != want_error[0])
      $fatal(1, "FAIL %s: error=%b want %0d, pc=%h", hex, error, want_error, dut.pc);
    if (dut.u_regfile.regs[3] != 1)
      $fatal(1, "FAIL %s: check %0d (gp=%h)", hex, dut.u_regfile.regs[3] >> 1, dut.u_regfile.regs[3]);
    $display("PASS %s (%0d cycles)", hex, cycles);
    $finish(0);
  end
endmodule
