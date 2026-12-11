module top (
    input logic [4:0] buttons,
    input logic record,
    output logic speaker
);

logic clk;
logic [23:0] stretch = '0;

// 48 MHz
SB_HFOSC #(
    .CLKHF_DIV("0b01")
) osc (
    .CLKHFPU(1'b1), // power up
    .CLKHFEN(1'b1), // enable
    .CLKHF(clk) // clock output
);

logic [4:0] synced;
logic [4:0] pulse;
genvar i;
generate
    for (i = 0; i < 5; i++) begin : g_sync
        sync u_sync(.clk(clk), .in(~buttons[i]), .out(synced[i])); 
        edge_detect u_edge_detect(.clk(clk), .in(synced[i]), .pulse(pulse[i])); 
    end
endgenerate

logic [2:0] note = '0;
always_ff @(posedge clk) begin
    if (|pulse) begin
        stretch <= '1;                      // any click: restart the timer
        if      (pulse[0]) note <= 3'd1;    // and pick which note
        else if (pulse[1]) note <= 3'd2;
        else if (pulse[2]) note <= 3'd3;
        else if (pulse[3]) note <= 3'd4;
        else if (pulse[4]) note <= 3'd5;
    end else if (stretch != 0) begin
        stretch <= stretch - 1;             // no click: count down
    end
end

// generates 880 Hz square wave
logic [15:0] half_period;
always_comb begin
    case (note)
        3'd1:    half_period = 16'd27273;   // one branch per value
        3'd2:    half_period = 16'd24292;
        3'd3:    half_period = 16'd22945;
        3'd4:    half_period = 16'd20443;
        3'd5:    half_period = 16'd18210;
        default: half_period = 16'd27273;   // any other value
    endcase
end
logic[15:0] tone_cnt = '0;
logic tone = 1'b0;
// flips the pulse every 54545 clock ticks
always_ff @(posedge clk)
if (|pulse) begin
    tone_cnt <= '0;
    tone     <= 1'b0;
end else if (tone_cnt >= half_period - 1) begin
    tone_cnt <= '0;
    tone <= ~tone;
end else
tone_cnt <= tone_cnt +1;

// constrict the wave that is passed to the speaker to only 0.35 s
assign speaker = tone & (stretch != 0);

// TEST: speaker driven directly from a counter, ignores buttons
// logic [23:0] test_cnt = '0;
// always_ff @(posedge clk) test_cnt <= test_cnt + 1;
// assign speaker = test_cnt[16];   // ~183 Hz

endmodule