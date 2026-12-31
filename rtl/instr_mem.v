`timescale 1ns / 1ps

module instr_mem (
    input  wire [3:0] addr,
    output reg  [7:0] instr
);

    always @(*) begin
        case (addr)
            4'd0:    instr = 8'h13; // LOAD 3   -> ACC = 3
            4'd1:    instr = 8'h25; // ADD  5   -> ACC = 8
            4'd2:    instr = 8'h38; // SUB  8   -> ACC = 0, Zero = 1
            4'd3:    instr = 8'h76; // JZ   6   -> Jump to Addr 6 (skip trap)
            4'd4:    instr = 8'h1F; // LOAD 15  -> TRAP! Should never execute
            4'd5:    instr = 8'hF0; // HALT     -> Trap halt
            4'd6:    instr = 8'h1A; // LOAD 10  -> ACC = 10 (Expected final ACC)
            4'd7:    instr = 8'hF0; // HALT     -> Expected final PC = 7
            default: instr = 8'h00; // NOP
        endcase
    end

endmodule
