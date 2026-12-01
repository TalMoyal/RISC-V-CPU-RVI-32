module cpu_pipelined_beq_not_taken_tb;
 
    logic clk;
    logic reset;
 
    cpu_pipelined dut (
        .clk(clk),
        .reset(reset)
    );
 
    // Clock
    always #5 clk = ~clk;
 
    // Waveform dump
    initial begin
        $dumpfile("cpu_pipelined_beq_not_taken_tb.vcd");
        $dumpvars(0, cpu_pipelined_beq_not_taken_tb);
    end
 
    initial begin
 
        clk   = 0;
        reset = 1;
 
         // load the program from file into instruction memory
        $readmemh("programs/prog_beq_not_taken.hex", dut.instruction_memory_inst.memory);
        // --------------------------------
        // Reset
        // --------------------------------
 
        @(posedge clk);
        #1;
 
        if (dut.pc_inst.pc == 32'd0)
            $display("RESET PASSED");
        else
            $display("RESET FAILED: PC = %0d", dut.pc_inst.pc);
 
 
        // --------------------------------
        // Start CPU
        // --------------------------------
 
        reset = 0;
 
        // 9 = 5+4
        repeat (9) @(posedge clk);
        #1;
 
 
        // --------------------------------
        // Register checks
        // --------------------------------
 

        // ADDI x1, x0, 5  -> x1 = 5
        if (dut.register_file_inst.registers[1] == 32'd5)
            $display("x1 = 5 PASSED");

        else
            $display("x1 FAILED: %0d",dut.register_file_inst.registers[1]) ;
                     
        // ADDI x2, x0, 3  -> x2 = 3
        if (dut.register_file_inst.registers[2] == 32'd3)
            $display("x2 = 3 PASSED");

        else
            $display("x2 FAILED: %0d",
                     dut.register_file_inst.registers[2]) ;
 
        // BEQ x1, x2, +8 -> 5 != 3 -> no jump
        if (dut.register_file_inst.registers[2] != dut.register_file_inst.registers[1])
            $display("not equal - PASSED");

        else
            $display("equal - FAILED: %0d", dut.register_file_inst.registers[2]) ;
 
 
        // ADDI x5, x0, 99  -> x5=99
        if (dut.register_file_inst.registers[5] == 32'd99)
            $display("x5 = 99 PASSED");

        else
            $display("x5 FAILED: %0d",dut.register_file_inst.registers[5]) ;
                     
        // ADDI x6, x0, 42  -> x6 = 42
        if (dut.register_file_inst.registers[6] == 32'd42)
            $display("x6 =  42 PASSED");

        else
            $display("x6 FAILED: %0d",
                     dut.register_file_inst.registers[6]) ;

        
        // --------------------------------
        // Final PC
        // --------------------------------
 
        // 9 cycle * 4 bytes  =36
        if (dut.pc_inst.pc == 32'd36)
            $display("FINAL PC PASSED");
        else
            $display("FINAL PC FAILED: %0d", dut.pc_inst.pc);
 
 
        $display("instruction pipelined CPU integration test completed.");
 
        $finish;
 
    end
 
endmodule
 