module cpu_top
  import rv32i_pkg::*;
#(
  parameter INIT_FILE = ""
) (
  input  logic clk,
  input  logic rst,
  output logic halt,
  output logic error
);

  logic [31:0] pc, pc4, instr, imm;
  logic [31:0] rs1_data, rs2_data, wb_data;
  logic [31:0] alu_a, alu_b, alu_y;
  logic [31:0] mem_rdata, mem_wdata, load_data;
  logic [3:0]  wstrb;

  alu_op_t  alu_op;
  imm_sel_t imm_sel;
  wb_sel_t  wb_sel;
  logic     alu_a_pc, alu_b_imm, reg_we, mem_re, mem_we;
  logic     branch, jump, dec_halt, illegal;
  logic     taken, redirect, data_misaligned, fault, stop;

  pc u_pc (
    .clk, .rst,
    .en     (!stop),
    .jump   (redirect),
    // JALR must clear bit 0. For branches and JAL it is already 0.
    .target ({alu_y[31:1], 1'b0}),
    .addr   (pc),
    .addr4  (pc4)
  );

  imem #(.INIT_FILE(INIT_FILE)) u_imem (
    .addr  (pc[13:2]),
    .rdata (instr)
  );

  decoder u_decoder (
    .instr, .alu_op, .alu_a_pc, .alu_b_imm, .imm_sel, .wb_sel,
    .reg_we, .mem_re, .mem_we, .branch, .jump,
    .halt (dec_halt),
    .illegal
  );

  imm_gen u_imm_gen (
    .instr (instr[31:7]),
    .sel   (imm_sel),
    .imm
  );

  regfile u_regfile (
    .clk,
    .we     (reg_we && !stop && !rst),
    .rs1    (instr[19:15]),
    .rs2    (instr[24:20]),
    .rd     (instr[11:7]),
    .wdata  (wb_data),
    .rdata1 (rs1_data),
    .rdata2 (rs2_data)
  );

  assign alu_a = alu_a_pc  ? pc  : rs1_data;
  assign alu_b = alu_b_imm ? imm : rs2_data;

  alu u_alu (
    .op (alu_op),
    .a  (alu_a),
    .b  (alu_b),
    .y  (alu_y)
  );

  branch_unit u_branch_unit (
    .funct3 (instr[14:12]),
    .a      (rs1_data),
    .b      (rs2_data),
    .taken
  );

  load_store_unit u_lsu (
    .re         (mem_re),
    .we         (mem_we),
    .funct3     (instr[14:12]),
    .offset     (alu_y[1:0]),
    .store_data (rs2_data),
    .mem_rdata,
    .wstrb, .mem_wdata, .load_data,
    .misaligned (data_misaligned)
  );

  dmem #(.INIT_FILE(INIT_FILE)) u_dmem (
    .clk,
    .wstrb (wstrb & {4{!stop && !rst}}),
    .addr  (alu_y[13:2]),
    .wdata (mem_wdata),
    .rdata (mem_rdata)
  );

  always_comb begin
    unique case (wb_sel)
      WB_MEM:  wb_data = load_data;
      WB_PC4:  wb_data = pc4;
      default: wb_data = alu_y;
    endcase
  end

  assign redirect = jump || (branch && taken);

  // A misaligned jump target faults on the jump itself, before it writes rd.
  assign fault = illegal || data_misaligned || (redirect && alu_y[1]);

  // stop freezes the PC and blocks all writes, so the same instruction keeps
  // stop high until reset.
  assign stop = dec_halt || fault;

  always_ff @(posedge clk)
    if (rst) begin
      halt  <= 1'b0;
      error <= 1'b0;
    end else begin
      halt  <= stop;
      error <= fault;
    end

endmodule
