`timescale 1ns / 1ps

module alu (
    input  wire [3:0] a,          // Operand A (from ACC)
    input  wire [3:0] b,          // Operand B (Immediate from IR)
    input  wire [2:0] alu_op,     // Operation select from Control Unit
    output reg  [3:0] result,
    output reg        carry_out,
    output wire       zero_flag
);

    // ALU Operation Encodings
    localparam OP_PASS_B = 3'b000;
    localparam OP_ADD    = 3'b001;
    localparam OP_SUB    = 3'b010;
    localparam OP_AND    = 3'b011;
    localparam OP_OR     = 3'b100;

    always @(*) begin
        // Default assignments prevent unintended latches
        result    = 4'b0000;
        carry_out = 1'b0;

        case (alu_op)
            OP_PASS_B: begin
                result = b;
            end
            OP_ADD: begin
                {carry_out, result} = a + b;
            end
            OP_SUB: begin
                {carry_out, result} = a - b;
            end
            OP_AND: begin
                result = a & b;
            end
            OP_OR: begin
                result = a | b;
            end
            default: begin
                result    = 4'b0000;
                carry_out = 1'b0;
            end
        endcase
    end

    assign zero_flag = (result == 4'b0000);

endmodule
