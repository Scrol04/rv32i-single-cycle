module tb_decoder;
  import rv32i_pkg::*;

  logic [31:0] instr;
  alu_op_t     alu_op;
  imm_sel_t    imm_sel;
  wb_sel_t     wb_sel;
  logic        alu_a_pc, alu_b_imm, reg_we, mem_re, mem_we, branch, jump, halt, illegal;
  int          errors = 0, checks = 0, legal = 0;

  decoder dut (.*);

  // flags = {alu_a_pc, alu_b_imm, reg_we, mem_re, mem_we, branch, jump, halt}
  typedef struct {
    string       name;
    logic [31:0] mask, value;
    alu_op_t     op;
    imm_sel_t    imm;
    wb_sel_t     wb;
    logic [7:0]  flags;
  } row_t;

  localparam logic [31:0] M_OP = 32'h0000007f, M_F3 = 32'h0000707f, M_F7 = 32'hfe00707f, M_ALL = '1;

  row_t rows [40] = '{
    '{"lui",    M_OP,  32'h00000037, ALU_B,    IMM_U, WB_ALU, 8'b0110_0000},
    '{"auipc",  M_OP,  32'h00000017, ALU_ADD,  IMM_U, WB_ALU, 8'b1110_0000},
    '{"jal",    M_OP,  32'h0000006f, ALU_ADD,  IMM_J, WB_PC4, 8'b1110_0010},
    '{"jalr",   M_F3,  32'h00000067, ALU_ADD,  IMM_I, WB_PC4, 8'b0110_0010},
    '{"beq",    M_F3,  32'h00000063, ALU_ADD,  IMM_B, WB_ALU, 8'b1100_0100},
    '{"bne",    M_F3,  32'h00001063, ALU_ADD,  IMM_B, WB_ALU, 8'b1100_0100},
    '{"blt",    M_F3,  32'h00004063, ALU_ADD,  IMM_B, WB_ALU, 8'b1100_0100},
    '{"bge",    M_F3,  32'h00005063, ALU_ADD,  IMM_B, WB_ALU, 8'b1100_0100},
    '{"bltu",   M_F3,  32'h00006063, ALU_ADD,  IMM_B, WB_ALU, 8'b1100_0100},
    '{"bgeu",   M_F3,  32'h00007063, ALU_ADD,  IMM_B, WB_ALU, 8'b1100_0100},
    '{"lb",     M_F3,  32'h00000003, ALU_ADD,  IMM_I, WB_MEM, 8'b0111_0000},
    '{"lh",     M_F3,  32'h00001003, ALU_ADD,  IMM_I, WB_MEM, 8'b0111_0000},
    '{"lw",     M_F3,  32'h00002003, ALU_ADD,  IMM_I, WB_MEM, 8'b0111_0000},
    '{"lbu",    M_F3,  32'h00004003, ALU_ADD,  IMM_I, WB_MEM, 8'b0111_0000},
    '{"lhu",    M_F3,  32'h00005003, ALU_ADD,  IMM_I, WB_MEM, 8'b0111_0000},
    '{"sb",     M_F3,  32'h00000023, ALU_ADD,  IMM_S, WB_ALU, 8'b0100_1000},
    '{"sh",     M_F3,  32'h00001023, ALU_ADD,  IMM_S, WB_ALU, 8'b0100_1000},
    '{"sw",     M_F3,  32'h00002023, ALU_ADD,  IMM_S, WB_ALU, 8'b0100_1000},
    '{"addi",   M_F3,  32'h00000013, ALU_ADD,  IMM_I, WB_ALU, 8'b0110_0000},
    '{"slti",   M_F3,  32'h00002013, ALU_SLT,  IMM_I, WB_ALU, 8'b0110_0000},
    '{"sltiu",  M_F3,  32'h00003013, ALU_SLTU, IMM_I, WB_ALU, 8'b0110_0000},
    '{"xori",   M_F3,  32'h00004013, ALU_XOR,  IMM_I, WB_ALU, 8'b0110_0000},
    '{"ori",    M_F3,  32'h00006013, ALU_OR,   IMM_I, WB_ALU, 8'b0110_0000},
    '{"andi",   M_F3,  32'h00007013, ALU_AND,  IMM_I, WB_ALU, 8'b0110_0000},
    '{"slli",   M_F7,  32'h00001013, ALU_SLL,  IMM_I, WB_ALU, 8'b0110_0000},
    '{"srli",   M_F7,  32'h00005013, ALU_SRL,  IMM_I, WB_ALU, 8'b0110_0000},
    '{"srai",   M_F7,  32'h40005013, ALU_SRA,  IMM_I, WB_ALU, 8'b0110_0000},
    '{"add",    M_F7,  32'h00000033, ALU_ADD,  IMM_I, WB_ALU, 8'b0010_0000},
    '{"sub",    M_F7,  32'h40000033, ALU_SUB,  IMM_I, WB_ALU, 8'b0010_0000},
    '{"sll",    M_F7,  32'h00001033, ALU_SLL,  IMM_I, WB_ALU, 8'b0010_0000},
    '{"slt",    M_F7,  32'h00002033, ALU_SLT,  IMM_I, WB_ALU, 8'b0010_0000},
    '{"sltu",   M_F7,  32'h00003033, ALU_SLTU, IMM_I, WB_ALU, 8'b0010_0000},
    '{"xor",    M_F7,  32'h00004033, ALU_XOR,  IMM_I, WB_ALU, 8'b0010_0000},
    '{"srl",    M_F7,  32'h00005033, ALU_SRL,  IMM_I, WB_ALU, 8'b0010_0000},
    '{"sra",    M_F7,  32'h40005033, ALU_SRA,  IMM_I, WB_ALU, 8'b0010_0000},
    '{"or",     M_F7,  32'h00006033, ALU_OR,   IMM_I, WB_ALU, 8'b0010_0000},
    '{"and",    M_F7,  32'h00007033, ALU_AND,  IMM_I, WB_ALU, 8'b0010_0000},
    '{"fence",  M_F3,  32'h0000000f, ALU_ADD,  IMM_I, WB_ALU, 8'b0000_0000},
    '{"ecall",  M_ALL, 32'h00000073, ALU_ADD,  IMM_I, WB_ALU, 8'b0000_0001},
    '{"ebreak", M_ALL, 32'h00100073, ALU_ADD,  IMM_I, WB_ALU, 8'b0000_0001}
  };

  task automatic check(logic [31:0] w);
    int         hit = -1;
    logic [7:0] flags;
    bit         ok, uses_alu;
    foreach (rows[i]) if ((w & rows[i].mask) == rows[i].value) hit = i;
    instr = w;
    #1;
    checks++;
    flags = {alu_a_pc, alu_b_imm, reg_we, mem_re, mem_we, branch, jump, halt};
    if (hit < 0) ok = illegal;
    else begin
      legal++;
      // FENCE, ECALL and EBREAK do not use the ALU, so its controls are free.
      uses_alu = |rows[hit].flags[6:1];
      ok = !illegal && flags[5:0] == rows[hit].flags[5:0];
      if (uses_alu) ok &= alu_op == rows[hit].op && flags[7:6] == rows[hit].flags[7:6];
      if (rows[hit].flags[6]) ok &= imm_sel == rows[hit].imm;
      if (rows[hit].flags[5]) ok &= wb_sel == rows[hit].wb;
    end
    if (!ok) begin
      errors++;
      if (errors <= 10)
        $display("instr=%h expected %s", w, hit < 0 ? "illegal" : rows[hit].name);
    end
  endtask

  initial begin
    // Every opcode, funct3 and funct7 combination, other fields random.
    for (int i = 0; i < (1 << 17); i++)
      check({i[16:10], 10'($urandom), i[9:7], 5'($urandom), i[6:0]});
    check(32'h00000073);
    check(32'h00100073);
    for (int b = 0; b < 32; b++) begin
      check(32'h00000073 ^ (32'd1 << b));
      check(32'h00100073 ^ (32'd1 << b));
    end
    if (errors != 0) $fatal(1, "FAIL decoder: %0d of %0d checks", errors, checks);
    $display("PASS decoder (%0d checks, %0d legal)", checks, legal);
    $finish(0);
  end
endmodule
