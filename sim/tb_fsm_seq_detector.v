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
    integer j;
    integer random_seed;
    integer random_value;
    integer coverage_ok;
    integer state_hits [0:4];
    integer transition_hits [0:9];
    reg expected;
    reg reset_sampled;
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

`ifdef ENABLE_CONCURRENT_SVA
    fsm_seq_detector_sva assertions (
        .clk(clk),
        .rst(rst),
        .state(dut.state),
        .detected(detected)
    );
`endif

    always #5 clk = ~clk;

    always @(posedge clk) begin
        reset_sampled = !rst;
        #1;
        if (detected !== (dut.state == 3'b100)) begin
            $display("FAIL: detected does not match Moore state");
            $fatal(1);
        end
        if (reset_sampled && ((dut.state !== 3'b000) || (detected !== 1'b0))) begin
            $display("FAIL: reset did not clear the Moore detector");
            $fatal(1);
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            case (dut.state)
                3'b000: begin
                    state_hits[0] = state_hits[0] + 1;
                    transition_hits[in_bit ? 1 : 0] = transition_hits[in_bit ? 1 : 0] + 1;
                end
                3'b001: begin
                    state_hits[1] = state_hits[1] + 1;
                    transition_hits[in_bit ? 3 : 2] = transition_hits[in_bit ? 3 : 2] + 1;
                end
                3'b010: begin
                    state_hits[2] = state_hits[2] + 1;
                    transition_hits[in_bit ? 5 : 4] = transition_hits[in_bit ? 5 : 4] + 1;
                end
                3'b011: begin
                    state_hits[3] = state_hits[3] + 1;
                    transition_hits[in_bit ? 7 : 6] = transition_hits[in_bit ? 7 : 6] + 1;
                end
                3'b100: begin
                    state_hits[4] = state_hits[4] + 1;
                    transition_hits[in_bit ? 9 : 8] = transition_hits[in_bit ? 9 : 8] + 1;
                end
                default: begin
                end
            endcase
        end
    end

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

    task apply_prefix;
        input [2:0] prefix_length;
        integer prefix_i;
        begin
            for (prefix_i = 0; prefix_i < 4; prefix_i = prefix_i + 1) begin
                if (prefix_i < prefix_length)
                    apply_bit(PATTERN[3 - prefix_i]);
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b0;
        in_bit = 1'b0;
        history = 4'b0000;
        valid_count = 0;
        reset_sampled = 1'b1;
        random_seed = 32'h51eed;
        coverage_ok = 1;
        for (i = 0; i < 5; i = i + 1)
            state_hits[i] = 0;
        for (i = 0; i < 10; i = i + 1)
            transition_hits[i] = 0;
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

        // Exercise both inputs from every state to guarantee transition coverage.
        for (i = 0; i <= 4; i = i + 1) begin
            for (j = 0; j <= 1; j = j + 1) begin
                reset_dut();
                apply_prefix(i);
                apply_bit(j != 0);
            end
        end

        // Deterministic reference-model check over 128 pseudo-random bits.
        reset_dut();
        for (i = 0; i < 128; i = i + 1) begin
            random_value = $random(random_seed);
            apply_bit(random_value[0]);
        end

        $display("Coverage summary (state visits; transition counts for input 0 and 1):");
        for (i = 0; i < 5; i = i + 1) begin
            $display("  S%0d: visits=%0d, on 0=%0d, on 1=%0d",
                     i, state_hits[i], transition_hits[i * 2], transition_hits[i * 2 + 1]);
            if ((state_hits[i] == 0) ||
                (transition_hits[i * 2] == 0) ||
                (transition_hits[i * 2 + 1] == 0))
                coverage_ok = 0;
        end
        if (!coverage_ok) begin
            $display("FAIL: one or more state/transition coverage bins were not hit");
            $fatal(1);
        end
        $display("PASS: all Moore states and input transitions were covered");
        $display("PASS: all FSM sequence detector tests passed");
        $finish;
    end
endmodule
