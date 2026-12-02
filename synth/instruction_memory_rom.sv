// Instruction memory for SYNTHESIS only (Quartus).
// Same module name and ports as rtl/instruction_memory.sv, but here the
// program is loaded inside the module, so the ROM has real content in hardware.
// For simulation keep using rtl/instruction_memory.sv (the testbench loads the program).
//
// The path is relative to the Quartus project folder (quartus_pipe / quartus_single).

module instruction_memory (
    input  logic [31:0] address,
    output logic [31:0] instruction
);

    // 256 words, each 32 bits wide
    logic [31:0] memory [0:255];

    initial begin
        $readmemh("../synth/prog_synth.hex", memory);
    end

    assign instruction = memory[address[9:2]];

endmodule
