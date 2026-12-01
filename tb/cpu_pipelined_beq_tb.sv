module cpu_pipelined_beq_tb;
 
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
        $dumpfile("cpu_pipelined_beq_tb.vcd");
        $dumpvars(0, cpu_pipelined_beq_tb);
    end
 
    initial begin
 
        clk   = 0;
        reset = 1;
 
         // load the program from file into instruction memory
        $readmemh("programs/prog_beq.hex", dut.instruction_memory_inst.memory);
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
 
        // 10 = 5+4+1
        repeat (10) @(posedge clk);
        #1;
 
 
        // --------------------------------
        // Register checks
        // --------------------------------
 

        // ADDI x1, x0, 5  -> x1 = 5
        if (dut.register_file_inst.registers[1] == 32'd5)
            $display("x1 = 5 PASSED");

        else
            $display("x1 FAILED: %0d",dut.register_file_inst.registers[1]) ;
                     
        // ADDI x2, x0, 5  -> x2 = 5
        if (dut.register_file_inst.registers[2] == 32'd5)
            $display("x2 = 5 PASSED");

        else
            $display("x2 FAILED: %0d",
                     dut.register_file_inst.registers[2]) ;
 

         // beq x1, x2, 8  -> x2 = 5
        if (dut.register_file_inst.registers[2] == dut.register_file_inst.registers[1])
            $display("equal PASSED");

        else
            $display("equal FAILED: %0d", dut.register_file_inst.registers[2]) ;
 
 
        // ADDI x5, x0, 99  -> x5= 0 -- jump over
        if (dut.register_file_inst.registers[5] == 32'd0)
            $display("x5 = 0 PASSED");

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
 
        // 10 cycle * 4 bytes = 40 -4 (addi x6 happend twice) =36
        if (dut.pc_inst.pc == 32'd36)
            $display("FINAL PC PASSED");
        else
            $display("FINAL PC FAILED: %0d", dut.pc_inst.pc);
 
 
        $display("instruction pipelined CPU integration test completed.");
 
        $finish;
 
    end
 
endmodule
 