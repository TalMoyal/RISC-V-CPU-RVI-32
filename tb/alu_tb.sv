module alu_tb;

    logic [31:0] a;
    logic [31:0] b;
    logic [2:0]  alu_control;

    logic [31:0] result;
    logic        zero;

    alu dut (
        .a(a),
        .b(b),
        .alu_control(alu_control),
        .result(result),
        .zero(zero)
    );

    initial begin

        // -------------------------
        // ADD: 7 + 5 = 12
        // -------------------------

        a = 32'd7;
        b = 32'd5;
        alu_control = 3'b000;
        #1;

        if (result == 32'd12 && zero == 0)
            $display("ADD PASSED");
        else
            $display("ADD FAILED: result = %0d, zero = %0d", result, zero);


        // -------------------------
        // SUB: 12 - 7 = 5
        // -------------------------

        a = 32'd12;
        b = 32'd7;
        alu_control = 3'b001;
        #1;

        if (result == 32'd5 && zero == 0)
            $display("SUB PASSED");
        else
            $display("SUB FAILED: result = %0d, zero = %0d", result, zero);


        // -------------------------
        // SUB negative: 3 - 5 = -2
        // -------------------------

        a = 32'd3;
        b = 32'd5;
        alu_control = 3'b001;
        #1;

        if (result == 32'hFFFFFFFE)
            $display("SUB NEGATIVE PASSED");
        else
            $display("SUB NEGATIVE FAILED: result = %h", result);


        // -------------------------
        // SUB equal: 5 - 5 = 0 -> zero = 1 (used by BEQ)
        // -------------------------

        a = 32'd5;
        b = 32'd5;
        alu_control = 3'b001;
        #1;

        if (result == 32'd0 && zero == 1)
            $display("ZERO FLAG PASSED");
        else
            $display("ZERO FLAG FAILED: result = %0d, zero = %0d", result, zero);


        // -------------------------
        // AND: 1100 & 1010 = 1000
        // -------------------------

        a = 32'b1100;
        b = 32'b1010;
        alu_control = 3'b010;
        #1;

        if (result == 32'b1000)
            $display("AND PASSED");
        else
            $display("AND FAILED: result = %b", result);


        // -------------------------
        // OR: 1100 | 1010 = 1110
        // -------------------------

        a = 32'b1100;
        b = 32'b1010;
        alu_control = 3'b011;
        #1;

        if (result == 32'b1110)
            $display("OR PASSED");
        else
            $display("OR FAILED: result = %b", result);


        // -------------------------
        // Invalid control -> result = 0
        // -------------------------

        a = 32'd7;
        b = 32'd5;
        alu_control = 3'b100;
        #1;

        if (result == 32'd0)
            $display("DEFAULT PASSED");
        else
            $display("DEFAULT FAILED: result = %0d", result);


        $display("ALU tests completed.");

        $finish;

    end

endmodule
