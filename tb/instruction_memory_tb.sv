module instruction_memory_tb;

    logic [31:0] address;
    logic [31:0] instruction;

    instruction_memory dut (
        .address(address),
        .instruction(instruction)
    );

    initial begin

        // load the program from file into instruction memory
        $readmemh("programs/prog_alu_mem.hex", dut.memory);


        // Test first instruction (word 0)
        address = 32'd0;
        #1;

        if (instruction == 32'h00700193)        // ADDI x3, x0, 7
            $display("ADDRESS 0 PASSED");
        else
            $display("ADDRESS 0 FAILED: %h", instruction);


        // Test a middle instruction (word 2)
        address = 32'd8;
        #1;

        if (instruction == 32'h004182b3)        // ADD x5, x3, x4
            $display("ADDRESS 8 PASSED");
        else
            $display("ADDRESS 8 FAILED: %h", instruction);


        // Test last instruction in the program (word 8)
        address = 32'd32;
        #1;

        if (instruction == 32'hffd00513)        // ADDI x10, x0, -3
            $display("ADDRESS 32 PASSED");
        else
            $display("ADDRESS 32 FAILED: %h", instruction);


        // Address bits [1:0] are ignored: address 33 reads word 8
        address = 32'd33;
        #1;

        if (instruction == 32'hffd00513)
            $display("WORD ALIGN PASSED");
        else
            $display("WORD ALIGN FAILED: %h", instruction);


        $display("Instruction Memory tests completed.");

        $finish;

    end

endmodule
