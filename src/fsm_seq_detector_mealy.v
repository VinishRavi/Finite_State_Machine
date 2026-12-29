module fsm_seq_detector_mealy #(
    parameter [3:0] PATTERN = 4'b1011
) (
    input wire clk,
    input wire rst,
    input wire in_bit,
    output wire detected
);
    localparam [1:0] S0 = 2'b00;
    localparam [1:0] S1 = 2'b01;
    localparam [1:0] S2 = 2'b10;
    localparam [1:0] S3 = 2'b11;
    localparam [2:0] COMPLETE = 3'd4;
    localparam [2:0] BORDER_LEN =
        (PATTERN[3:1] == PATTERN[2:0]) ? 3'd3 :
        (PATTERN[3:2] == PATTERN[1:0]) ? 3'd2 :
        (PATTERN[3] == PATTERN[0]) ? 3'd1 : 3'd0;

    reg [1:0] state;
    reg [1:0] next_state;
    reg [2:0] advanced_state;

    function [2:0] advance;
        input [2:0] current_state;
        input bit_value;
        reg [2:0] matched_len;
        reg [3:0] total_len;
        reg [2:0] candidate;
        begin
            if (current_state == COMPLETE)
                matched_len = BORDER_LEN;
            else
                matched_len = current_state;

            candidate = (PATTERN[3:1] >> (3 - matched_len)) << 1;
            candidate[0] = bit_value;
            total_len = {1'b0, matched_len} + 4'd1;

            if ((matched_len == 3'd3) && (bit_value == PATTERN[0]))
                advance = COMPLETE;
            else if ((total_len >= 4'd3) && (candidate[2:0] == PATTERN[3:1]))
                advance = {1'b0, S3};
            else if ((total_len >= 4'd2) && (candidate[1:0] == PATTERN[3:2]))
                advance = {1'b0, S2};
            else if (candidate[0] == PATTERN[3])
                advance = {1'b0, S1};
            else
                advance = {1'b0, S0};
        end
    endfunction

    assign detected = (state == S3) && (in_bit == PATTERN[0]);

    always @(posedge clk) begin
        if (!rst)
            state <= S0;
        else
            state <= next_state;
    end

    always @* begin
        advanced_state = advance({1'b0, state}, in_bit);
        case (state)
            S0, S1, S2, S3:
                next_state = (advanced_state == COMPLETE) ?
                             BORDER_LEN[1:0] : advanced_state[1:0];
            default:
                next_state = S0;
        endcase
    end
endmodule
