module decoder
  import rv32i_pkg::*;
(
  input  logic [31:0] instr,
  output alu_op_t     alu_op,
  output logic        alu_a_pc,
  output logic        alu_b_imm,
  output imm_sel_t    imm_sel,
  output wb_sel_t     wb_sel,
  output logic        reg_we,
  output logic        mem_re,
  output logic        mem_we,
  output logic        branch,
  output logic        jump,
  output logic        halt,
  output logic        illegal
);

  logic [2:0] funct3;
  logic [6:0] funct7;

  assign funct3 = instr[14:12];
  assign funct7 = instr[31:25];

  always_comb begin
    alu_op    = ALU_ADD;
    alu_a_pc  = 1'b0;
    alu_b_imm = 1'b1;
    imm_sel   = IMM_I;
    wb_sel    = WB_ALU;
    reg_we    = 1'b0;
    mem_re    = 1'b0;
    mem_we    = 1'b0;
    branch    = 1'b0;
    jump      = 1'b0;
    halt      = 1'b0;
    illegal   = 1'b0;

    unique case (instr[6:0])
      7'b0110111: begin // LUI
        reg_we  = 1'b1;
        imm_sel = IMM_U;
        alu_op  = ALU_B;
      end
      7'b0010111: begin // AUIPC
        reg_we   = 1'b1;
        imm_sel  = IMM_U;
        alu_a_pc = 1'b1;
      end
      7'b1101111: begin // JAL
        reg_we   = 1'b1;
        jump     = 1'b1;
        imm_sel  = IMM_J;
        alu_a_pc = 1'b1;
        wb_sel   = WB_PC4;
      end
      7'b1100111: begin // JALR
        reg_we  = 1'b1;
        jump    = 1'b1;
        wb_sel  = WB_PC4;
        illegal = (funct3 != 3'b000);
      end
      7'b1100011: begin // BRANCH
        branch   = 1'b1;
        imm_sel  = IMM_B;
        alu_a_pc = 1'b1;
        illegal  = (funct3[2:1] == 2'b01);
      end
      7'b0000011: begin // LOAD
        reg_we  = 1'b1;
        mem_re  = 1'b1;
        wb_sel  = WB_MEM;
        illegal = (funct3 == 3'b011) || (funct3[2:1] == 2'b11);
      end
      7'b0100011: begin // STORE
        mem_we  = 1'b1;
        imm_sel = IMM_S;
        illegal = (funct3 > 3'b010);
      end
      7'b0010011: begin // OP-IMM
        reg_we = 1'b1;
        unique case (funct3)
          3'b000: alu_op = ALU_ADD;
          3'b001: begin
            alu_op  = ALU_SLL;
            illegal = (funct7 != 7'b0000000);
          end
          3'b010: alu_op = ALU_SLT;
          3'b011: alu_op = ALU_SLTU;
          3'b100: alu_op = ALU_XOR;
          3'b101: begin
            alu_op  = funct7[5] ? ALU_SRA : ALU_SRL;
            illegal = ({funct7[6], funct7[4:0]} != 6'b0);
          end
          3'b110: alu_op = ALU_OR;
          3'b111: alu_op = ALU_AND;
        endcase
      end
      7'b0110011: begin // OP
        reg_we    = 1'b1;
        alu_b_imm = 1'b0;
        unique case ({funct7, funct3})
          {7'b0000000, 3'b000}: alu_op = ALU_ADD;
          {7'b0100000, 3'b000}: alu_op = ALU_SUB;
          {7'b0000000, 3'b001}: alu_op = ALU_SLL;
          {7'b0000000, 3'b010}: alu_op = ALU_SLT;
          {7'b0000000, 3'b011}: alu_op = ALU_SLTU;
          {7'b0000000, 3'b100}: alu_op = ALU_XOR;
          {7'b0000000, 3'b101}: alu_op = ALU_SRL;
          {7'b0100000, 3'b101}: alu_op = ALU_SRA;
          {7'b0000000, 3'b110}: alu_op = ALU_OR;
          {7'b0000000, 3'b111}: alu_op = ALU_AND;
          default:              illegal = 1'b1;
        endcase
      end
      // FENCE is a NOP: one hart, and memory accesses already happen in order.
      7'b0001111: illegal = (funct3 != 3'b000);
      7'b1110011: begin // SYSTEM
        halt    = (instr == 32'h0000_0073) || (instr == 32'h0010_0073);
        illegal = !halt;
      end
      default: illegal = 1'b1;
    endcase
  end

endmodule
