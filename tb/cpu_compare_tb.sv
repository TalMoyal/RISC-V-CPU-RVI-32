// Compare test: runs the same program on the single-cycle CPU and on the
// pipelined CPU, then compares all registers and the first data-memory words.
//
// Run:
//   iverilog -g2012 -o sim_cmp.out rtl/*.sv tb/cpu_compare_tb.sv
//   vvp sim_cmp.out +prog=programs/prog_beq.hex

module cpu_compare_tb;

    logic clk;
    logic reset;

    string  prog;          // program file name
    integer i;
    integer mismatches;

    // Single-cycle CPU
    cpu single (
        .clk(clk),
        .reset(reset)
    );

    // Pipelined CPU
    cpu_pipelined pipe (
        .clk(clk),
        .reset(reset)
    );

    // Clock
    always #5 clk = ~clk;

    initial begin

        clk        = 0;
        reset      = 1;
        mismatches = 0;

        // program name from the command line: +prog=programs/xxx.hex
        if (!$value$plusargs("prog=%s", prog))
            prog = "programs/prog_alu_mem.hex";

        $display("Program: %s", prog);

        // load the same program into both instruction memories
        $readmemh(prog, single.instruction_memory_inst.memory);
        $readmemh(prog, pipe.instruction_memory_inst.memory);

        // --------------------------------
        // Reset
        // --------------------------------

        @(posedge clk);
        #1;
        reset = 0;

        // --------------------------------
        // Run
        // --------------------------------

        // 30 cycles: enough for the pipeline (N + 4 + stalls + 2 per taken branch)
        // on all our programs. Extra cycles do not change the single-cycle result.
        repeat (30) @(posedge clk);
        #1;

        // --------------------------------
        // Compare registers x1..x31
        // --------------------------------

        for (i = 1; i < 32; i = i + 1) begin
            if (single.datapath_inst.register_file_inst.registers[i] !==
                pipe.register_file_inst.registers[i]) begin
                $display("x%0d MISMATCH: single = %0d, pipeline = %0d", i,
                         single.datapath_inst.register_file_inst.registers[i],
                         pipe.register_file_inst.registers[i]);
                mismatches = mismatches + 1;
            end
        end

        // --------------------------------
        // Compare data memory words 0..15
        // !== also compares x values (unwritten words are x in both)
        // --------------------------------

        for (i = 0; i < 16; i = i + 1) begin
            if (single.datapath_inst.data_memory_inst.memory[i] !==
                pipe.data_memory_inst.memory[i]) begin
                $display("memory[%0d] MISMATCH: single = %0d, pipeline = %0d", i,
                         single.datapath_inst.data_memory_inst.memory[i],
                         pipe.data_memory_inst.memory[i]);
                mismatches = mismatches + 1;
            end
        end

        // --------------------------------
        // Result
        // --------------------------------

        if (mismatches == 0)
            $display("MATCH: single-cycle and pipeline agree");
        else
            $display("MISMATCH: %0d differences", mismatches);

        $finish;

    end

endmodule
