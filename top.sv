module top (
    input logic [4:0] buttons,
    input logic record,
    output logic speaker
);

logic clk;

// 48 MHz
SB_HFOSC #(
    .CLKHF_DIV("0b01")
) osc (
    .CLKHFPU(1'b1), // power up
    .CLKHFEN(1'b1), // enable
    .CLKHF(clk) // clock output
);


// synced[i] is 1 for as long as button i is held (buttons are low, so ~ flips them)
// no edge detector or timer: the held level goes straight to the looper

logic [4:0] synced;
// old pulse/edge_detect removed: it only gave a one-clock pulse, so notes needed a timer

//logic [4:0] pulse;
genvar i;
generate
    for (i = 0; i < 5; i++) begin : g_sync
        sync u_sync(.clk(clk), .in(~buttons[i]), .out(synced[i])); 
        //edge_detect u_edge_detect(.clk(clk), .in(synced[i]), .pulse(pulse[i])); 
    end
endgenerate

logic rec;
sync u_rec_sync(.clk(clk), .in(~record), .out(rec));



// logic [23:0] stretch = '0; // 2^23 / 24 MHz = 0.35 s
// logic [2:0] note = '0;
// always_ff @(posedge clk) begin
//     if (|pulse) begin
//         stretch <= '1;                      // any click: restart the timer
//         if      (pulse[0]) note <= 3'd1;    // and pick which note
//         else if (pulse[1]) note <= 3'd2;
//         else if (pulse[2]) note <= 3'd3;
//         else if (pulse[3]) note <= 3'd4;
//         else if (pulse[4]) note <= 3'd5;
//     end else if (stretch != 0) begin
//         stretch <= stretch - 1;             // no click: count down
//     end
// end

// logic [4:0] live;
// always_comb begin
//     live = '0;
//     if (stretch != 0 && note != 0)
//         live[note - 1] = 1'b1;
// end


// looper: 5 channels, one per note
// FAST_BITS = 18 because the clock is now 24 MHz (keeps 91.6 samples/s, 5.6 s loop)
logic [4:0] notes;
looper #(
    .N_CH(5),
    .FAST_BITS(18)
) u_looper (
    .clk(clk),
    .rec(rec),
    .btn(synced), //
    .notes(notes)   // live notes OR the recorded loop
);

// generates 880 Hz square wave
logic [15:0] half_period;
always_ff @(posedge clk) begin
    if      (notes[0]) half_period <= 16'd27273;  // 440 Hz
    else if (notes[1]) half_period <= 16'd24292;  // 494 Hz
    else if (notes[2]) half_period <= 16'd22945;  // 523 Hz
    else if (notes[3]) half_period <= 16'd20443;  // 587 Hz
    else if (notes[4]) half_period <= 16'd18210;  // 659 Hz
    else               half_period <= 16'd27273;
end
logic[15:0] tone_cnt = '0;
logic tone = 1'b0;
// flips the pulse every 54545 clock ticks
always_ff @(posedge clk)
if (tone_cnt >= half_period) begin
    tone_cnt <= '0;
    tone <= ~tone;
end else
    tone_cnt <= tone_cnt +1;

logic any_note = 1'b0;
always_ff @(posedge clk) any_note <= |notes;

// constrict the wave that is passed to the speaker to only 0.35 s
assign speaker = tone & any_note;

// TEST: speaker driven directly from a counter, ignores buttons
// logic [23:0] test_cnt = '0;
// always_ff @(posedge clk) test_cnt <= test_cnt + 1;
// assign speaker = test_cnt[16];   // ~183 Hz

endmodule