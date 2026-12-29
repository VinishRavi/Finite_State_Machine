`timescale 1ns/1ps

module tb_sequence_detector_1011;
    reg clk;
    reg reset_n;
    reg data_in;
    wire detected;

    sequence_detector_1011 dut (
        .clk(clk),
        .reset_n(reset_n),
        .data_in(data_in),
        .detected(detected)
    );

    always #5 clk = ~clk;

    task reset_dut;
        begin
            reset_n = 1'b0;
            data_in = 1'b0;
            @(posedge clk);
            #1;
            reset_n = 1'b1;
        end
    endtask

    task apply_bit;
        input bit_value;
        input expected;
        begin
            @(negedge clk);
            data_in = bit_value;
            #1;
            if (detected !== expected) begin
                $display("FAIL at time %0t: input=%b expected=%b got=%b",
                         $time, bit_value, expected, detected);
                $fatal(1);
            end
            @(posedge clk);
            #1;
        end
    endtask

    initial begin
        clk = 1'b0;
        reset_n = 1'b0;
        data_in = 1'b0;
        reset_dut();

        // A single occurrence, preceded by noise.
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b1, 1'b1);

        // 1011011 contains overlapping occurrences at bits 0-3 and 3-6.
        reset_dut();
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b1, 1'b1);
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b1, 1'b1);

        // False starts and a match followed by an unmatched zero.
        reset_dut();
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b1, 1'b1);
        apply_bit(1'b0, 1'b0);

        // Reset partway through a prefix; the old prefix must not complete.
        reset_dut();
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        reset_dut();
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b1, 1'b1);

        $display("PASS: all sequence detector tests passed");
        $finish;
    end
endmodule
