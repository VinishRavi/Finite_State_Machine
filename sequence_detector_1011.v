module sequence_detector_1011 (
    input wire clk,
    input wire reset_n,
    input wire data_in,
    output wire detected
);
    localparam [1:0] IDLE = 2'b00;
    localparam [1:0] SEEN_1 = 2'b01;
    localparam [1:0] SEEN_10 = 2'b10;
    localparam [1:0] SEEN_101 = 2'b11;

    reg [1:0] state;
    reg [1:0] next_state;

    assign detected = (state == SEEN_101) && data_in;

    always @* begin
        case (state)
            IDLE:     next_state = data_in ? SEEN_1 : IDLE;
            SEEN_1:   next_state = data_in ? SEEN_1 : SEEN_10;
            SEEN_10:  next_state = data_in ? SEEN_101 : IDLE;
            SEEN_101: next_state = data_in ? SEEN_1 : SEEN_10;
            default:  next_state = IDLE;
        endcase
    end

    always @(posedge clk) begin
        if (!reset_n)
            state <= IDLE;
        else
            state <= next_state;
    end
endmodule
