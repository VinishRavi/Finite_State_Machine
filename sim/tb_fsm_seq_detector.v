`timescale 1ns/1ps

module tb_fsm_seq_detector;
    reg clk;
    reg rst;
    reg in_bit;
    wire detected;

    fsm_seq_detector dut (
        .clk(clk),
        .rst(rst),
        .in_bit(in_bit),
        .detected(detected)
    );

    always #5 clk = ~clk;

    task reset_dut;
        begin
            rst = 1'b0;
            in_bit = 1'b0;
            @(posedge clk);
            #1;
            rst = 1'b1;
        end
    endtask

    task apply_bit;
        input bit_value;
        input expected;
        begin
            @(negedge clk);
            in_bit = bit_value;
            @(posedge clk);
            #1;
            if (detected !== expected) begin
                $display("FAIL at time %0t: input=%b expected=%b got=%b",
                         $time, bit_value, expected, detected);
                $fatal(1);
            end
        end
    endtask

    task run_vector;
        input [7:0] bits;
        input [7:0] expected;
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1)
                apply_bit(bits[i], expected[i]);
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b0;
        in_bit = 1'b0;
        $dumpfile("docs/fsm_seq_detector.vcd");
        $dumpvars(0, tb_fsm_seq_detector);
        reset_dut();

        // Single match with leading noise.
        run_vector(8'b00010110, 8'b00000010);

        // 10110110 detects overlapping matches ending at bits 3 and 6.
        reset_dut();
        run_vector(8'b10110110, 8'b00010010);

        // False starts, then a match followed by an unmatched zero.
        reset_dut();
        run_vector(8'b11010110, 8'b00000010);

        // Reset after prefix 101; the next 1 must not complete stale state.
        reset_dut();
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        reset_dut();
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b1, 1'b1);

        $display("PASS: all FSM sequence detector tests passed");
        $finish;
    end
endmodule
