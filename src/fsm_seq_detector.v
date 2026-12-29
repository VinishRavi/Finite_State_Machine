module fsm_seq_detector #(
    parameter [3:0] PATTERN = 4'b1011
) (
    input wire clk,
    input wire rst,
    input wire in_bit,
    output reg detected
);
    localparam [2:0] S0 = 3'b000;
    localparam [2:0] S1 = 3'b001;
    localparam [2:0] S2 = 3'b010;
    localparam [2:0] S3 = 3'b011;
    localparam [2:0] S4 = 3'b100;
    localparam [2:0] BORDER_LEN =
        (PATTERN[3:1] == PATTERN[2:0]) ? 3'd3 :
        (PATTERN[3:2] == PATTERN[1:0]) ? 3'd2 :
        (PATTERN[3] == PATTERN[0]) ? 3'd1 : 3'd0;

    reg [2:0] state;
    reg [2:0] next_state;

    function [2:0] advance;
        input [2:0] current_state;
        input bit_value;
        reg [2:0] matched_len;
        reg [3:0] total_len;
        reg [2:0] candidate;
        begin
            if (current_state == S4)
                matched_len = BORDER_LEN;
            else
                matched_len = current_state;

            candidate = (PATTERN[3:1] >> (3 - matched_len)) << 1;
            candidate[0] = bit_value;
            total_len = {1'b0, matched_len} + 4'd1;

            if ((matched_len == 3'd3) && (bit_value == PATTERN[0]))
                advance = S4;
            else if ((total_len >= 4'd3) && (candidate[2:0] == PATTERN[3:1]))
                advance = S3;
            else if ((total_len >= 4'd2) && (candidate[1:0] == PATTERN[3:2]))
                advance = S2;
            else if (candidate[0] == PATTERN[3])
                advance = S1;
            else
                advance = S0;
        end
    endfunction

    always @(posedge clk) begin
        if (!rst)
            state <= S0;
        else
            state <= next_state;
    end

    always @* begin
        case (state)
            S0, S1, S2, S3, S4: next_state = advance(state, in_bit);
            default:            next_state = S0;
        endcase
    end

    always @* begin
        detected = (state == S4);
    end
endmodule
