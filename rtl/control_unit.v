`timescale 1ns / 1ps

module control_unit (
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] opcode,
    input  wire       zero_flag,
    output reg        ir_load,
    output reg        pc_inc,
    output reg        pc_load,
    output reg        acc_load,
    output reg        flag_en,
    output reg  [2:0] alu_op,
    output reg        halted,
    output wire [1:0] state_out
);

    // FSM States
    localparam FETCH   = 2'b00;
    localparam DECODE  = 2'b01;
    localparam EXECUTE = 2'b10;
    localparam HALTED  = 2'b11;

    // Opcodes
    localparam OPC_NOP  = 4'b0000;
    localparam OPC_LOAD = 4'b0001;
    localparam OPC_ADD  = 4'b0010;
    localparam OPC_SUB  = 4'b0011;
    localparam OPC_AND  = 4'b0100;
    localparam OPC_OR   = 4'b0101;
    localparam OPC_JMP  = 4'b0110;
    localparam OPC_JZ   = 4'b0111;
    localparam OPC_HALT = 4'b1111;

    // ALU Ops
    localparam ALU_PASS_B = 3'b000;
    localparam ALU_ADD    = 3'b001;
    localparam ALU_SUB    = 3'b010;
    localparam ALU_AND    = 3'b011;
    localparam ALU_OR     = 3'b100;

    reg [1:0] state, next_state;

    assign state_out = state;

    // 1. State Register (Synchronous Active-High Reset)
    always @(posedge clk) begin
        if (rst)
            state <= FETCH;
        else
            state <= next_state;
    end

    // 2. Next-State & Output Logic (Combinational)
    always @(*) begin
        // Safe defaults (zero latches)
        next_state = state;
        ir_load    = 1'b0;
        pc_inc     = 1'b0;
        pc_load    = 1'b0;
        acc_load   = 1'b0;
        flag_en    = 1'b0;
        alu_op     = ALU_PASS_B;
        halted     = 1'b0;

        case (state)
            FETCH: begin
                ir_load    = 1'b1;
                next_state = DECODE;
            end

            DECODE: begin
                next_state = EXECUTE;
            end

            EXECUTE: begin
                case (opcode)
                    OPC_NOP: begin
                        pc_inc     = 1'b1;
                        next_state = FETCH;
                    end
                    OPC_LOAD: begin
                        alu_op     = ALU_PASS_B;
                        acc_load   = 1'b1;
                        pc_inc     = 1'b1;
                        next_state = FETCH;
                    end
                    OPC_ADD: begin
                        alu_op     = ALU_ADD;
                        acc_load   = 1'b1;
                        flag_en    = 1'b1;
                        pc_inc     = 1'b1;
                        next_state = FETCH;
                    end
                    OPC_SUB: begin
                        alu_op     = ALU_SUB;
                        acc_load   = 1'b1;
                        flag_en    = 1'b1;
                        pc_inc     = 1'b1;
                        next_state = FETCH;
                    end
                    OPC_AND: begin
                        alu_op     = ALU_AND;
                        acc_load   = 1'b1;
                        flag_en    = 1'b1;
                        pc_inc     = 1'b1;
                        next_state = FETCH;
                    end
                    OPC_OR: begin
                        alu_op     = ALU_OR;
                        acc_load   = 1'b1;
                        flag_en    = 1'b1;
                        pc_inc     = 1'b1;
                        next_state = FETCH;
                    end
                    OPC_JMP: begin
                        pc_load    = 1'b1;
                        next_state = FETCH;
                    end
                    OPC_JZ: begin
                        if (zero_flag)
                            pc_load = 1'b1;
                        else
                            pc_inc  = 1'b1;
                        next_state = FETCH;
                    end
                    OPC_HALT: begin
                        next_state = HALTED; // Freeze PC
                    end
                    default: begin
                        pc_inc     = 1'b1;
                        next_state = FETCH;
                    end
                endcase
            end

            HALTED: begin
                halted     = 1'b1;
                next_state = HALTED;
            end

            default: begin
                next_state = FETCH;
            end
        endcase
    end

endmodule
