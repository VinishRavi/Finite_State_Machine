`timescale 1ns/1ps

module tb_fsm_seq_detector #(
    parameter [3:0] PATTERN = 4'b1011
);
    reg clk;
    reg rst;
    reg in_bit;
    wire detected;
    reg [3:0] history;
    integer valid_count;
    integer i;
    reg expected;
    localparam [2:0] BORDER_LEN =
        (PATTERN[3:1] == PATTERN[2:0]) ? 3'd3 :
        (PATTERN[3:2] == PATTERN[1:0]) ? 3'd2 :
        (PATTERN[3] == PATTERN[0]) ? 3'd1 : 3'd0;

    fsm_seq_detector #(
        .PATTERN(PATTERN)
    ) dut (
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
            history = 4'b0000;
            valid_count = 0;
            @(posedge clk);
            #1;
            rst = 1'b1;
        end
    endtask

    task apply_bit;
        input bit_value;
        begin
            @(negedge clk);
            in_bit = bit_value;
            history = {history[2:0], bit_value};
            if (valid_count < 4)
                valid_count = valid_count + 1;
            expected = (valid_count >= 4) && (history == PATTERN);
            @(posedge clk);
            #1;
            if (detected !== expected) begin
                $display("FAIL at time %0t: input=%b expected=%b got=%b",
                         $time, bit_value, expected, detected);
                $fatal(1);
            end
        end
    endtask

    task apply_pattern;
        begin
            for (i = 3; i >= 0; i = i - 1)
                apply_bit(PATTERN[i]);
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b0;
        in_bit = 1'b0;
        history = 4'b0000;
        valid_count = 0;
        $dumpfile("docs/fsm_seq_detector.vcd");
        $dumpvars(0, tb_fsm_seq_detector);
        reset_dut();

        // Single match with leading noise.
        for (i = 0; i < 3; i = i + 1)
            apply_bit(1'b0);
        apply_pattern();
        apply_bit(1'b0);

        // Complete the longest available overlap, or send a second pattern.
        reset_dut();
        apply_pattern();
        if (BORDER_LEN > 0) begin
            for (i = 3 - BORDER_LEN; i >= 0; i = i - 1)
                apply_bit(PATTERN[i]);
        end else begin
            apply_pattern();
        end
        apply_bit(1'b0);

        // Near match with the final bit inverted, followed by the true bit.
        reset_dut();
        for (i = 3; i >= 1; i = i - 1)
            apply_bit(PATTERN[i]);
        apply_bit(~PATTERN[0]);
        apply_bit(PATTERN[0]);

        // Reset after the first three pattern bits; stale state must not match.
        reset_dut();
        for (i = 3; i >= 1; i = i - 1)
            apply_bit(PATTERN[i]);
        reset_dut();
        apply_pattern();

        $display("PASS: all FSM sequence detector tests passed");
        $finish;
    end
endmodule
