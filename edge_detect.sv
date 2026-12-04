// edge_detect: checks for the event of a button press

module edge_detect (
    input logic clk,
    input logic in,
    output logic pulse
);

// checks if the button has been held down previously
logic prev = 1'b0;
always_ff @(posedge clk) begin
    prev <= in;
end

// pulse is like a button press (do not include button holds)
assign pulse = ~prev & in;

endmodule