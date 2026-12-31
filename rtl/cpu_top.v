`timescale 1ns / 1ps

module cpu_top (
    input  wire       clk,
    input  wire       rst,
    output wire [3:0] pc_out,
    output wire [3:0] acc_out,
    output wire       zero_out,
    output wire       carry_out,
    output wire       halted,
    output wire [1:0] state_out
);

    // Datapath Registers
    reg [3:0] pc;
    reg [7:0] ir;
    reg [3:0] acc;
    reg       zero_flag;
    reg       carry_flag;

    // Internal Wires
    wire [7:0] rom_data;
    wire [3:0] opcode   = ir[7:4];
    wire [3:0] imm_addr = ir[3:0];

    wire [3:0] alu_result;
    wire       alu_carry;
    wire       alu_zero;

    // Control Signals
    wire       ir_load;
    wire       pc_inc;
    wire       pc_load;
    wire       acc_load;
    wire       flag_en;
    wire [2:0] alu_op;

    // Submodule Instantiations
    instr_mem u_rom (
        .addr  (pc),
        .instr (rom_data)
    );

    alu u_alu (
        .a         (acc),
        .b         (imm_addr),
        .alu_op    (alu_op),
        .result    (alu_result),
        .carry_out (alu_carry),
        .zero_flag (alu_zero)
    );

    control_unit u_cu (
        .clk       (clk),
        .rst       (rst),
        .opcode    (opcode),
        .zero_flag (zero_flag),
        .ir_load   (ir_load),
        .pc_inc    (pc_inc),
        .pc_load   (pc_load),
        .acc_load  (acc_load),
        .flag_en   (flag_en),
        .alu_op    (alu_op),
        .halted    (halted),
        .state_out (state_out)
    );

    // Datapath Sequential Logic (Synchronous Active-High Reset)
    always @(posedge clk) begin
        if (rst) begin
            pc         <= 4'd0;
            ir         <= 8'd0;
            acc        <= 4'd0;
            zero_flag  <= 1'b0;
            carry_flag <= 1'b0;
        end else begin
            if (ir_load)
                ir <= rom_data;

            if (pc_load)
                pc <= imm_addr;
            else if (pc_inc)
                pc <= pc + 4'd1;

            if (acc_load)
                acc <= alu_result;

            if (flag_en) begin
                zero_flag  <= alu_zero;
                carry_flag <= alu_carry;
            end
        end
    end

    // Top-level Observability Outputs
    assign pc_out    = pc;
    assign acc_out   = acc;
    assign zero_out  = zero_flag;
    assign carry_out = carry_flag;

endmodule
