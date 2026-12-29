module fsm_seq_detector_sva (
    input logic clk,
    input logic rst,
    input logic [2:0] state,
    input logic detected
);
    // Concurrent properties for simulators with SVA support.
    property p_detected_matches_state;
        @(posedge clk) rst |-> (detected == (state == 3'b100));
    endproperty

    property p_reset_clears_detected;
        @(posedge clk) !rst |=> (state == 3'b000 && !detected);
    endproperty

    assert property (p_detected_matches_state)
        else $error("detected must match the Moore detection state");

    assert property (p_reset_clears_detected)
        else $error("synchronous active-low reset must clear the detection state");
endmodule
