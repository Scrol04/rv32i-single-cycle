module load_store_unit (
  input  logic        re,
  input  logic        we,
  input  logic [2:0]  funct3,
  input  logic [1:0]  offset,
  input  logic [31:0] store_data,
  input  logic [31:0] mem_rdata,
  output logic [3:0]  wstrb,
  output logic [31:0] mem_wdata,
  output logic [31:0] load_data,
  output logic        misaligned
);

  logic [7:0]  rbyte;
  logic [15:0] rhalf;
  logic        sign;

  assign rbyte = mem_rdata[8*offset +: 8];
  assign rhalf = offset[1] ? mem_rdata[31:16] : mem_rdata[15:0];
  assign sign  = !funct3[2];

  always_comb begin
    unique case (funct3[1:0])
      2'b00: begin
        misaligned = 1'b0;
        wstrb      = 4'b0001 << offset;
        mem_wdata  = {4{store_data[7:0]}};
        load_data  = {{24{sign & rbyte[7]}}, rbyte};
      end
      2'b01: begin
        misaligned = (re | we) & offset[0];
        wstrb      = offset[1] ? 4'b1100 : 4'b0011;
        mem_wdata  = {2{store_data[15:0]}};
        load_data  = {{16{sign & rhalf[15]}}, rhalf};
      end
      default: begin
        misaligned = (re | we) & (offset != 2'b00);
        wstrb      = 4'b1111;
        mem_wdata  = store_data;
        load_data  = mem_rdata;
      end
    endcase
    if (!we) wstrb = 4'b0000;
  end

endmodule
