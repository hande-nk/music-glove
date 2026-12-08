module top (
    input logic button,
    output logic sound,
    output logic speaker,
    input logic rec_n // record button
);

logic clk;
logic pulse;
logic out;
logic [23:0] stretch = '0;
logic note_on; 

// 48 MHz
SB_HFOSC #(
    .CLKHF_DIV("0b00")
) osc (
    .CLKHFPU(1'b1), // power up
    .CLKHFEN(1'b1), // enable
    .CLKHF(clk) // clock output
);

sync sync(.clk(clk), .in(button), .out(out));

edge_detect edge_detect(
    .clk(clk),
    .in(~out),
    .pulse(pulse)
);

// timer
always_ff @(posedge clk)
    if (pulse)            stretch <= '1;
    else if (stretch != 0) stretch <= stretch - 1;

// generates 440 Hz square wave
localparam int HALF_PERIOD = 48_000_000 / (2*880); //54545 clocks; changing the denominator changes the sound
logic[15:0] tone_cnt = '0;
logic tone = 1'b0;
// flips the pulse every 54545 clock ticks
always_ff @(posedge clk)
if (tone_cnt == HALF_PERIOD - 1) begin
    tone_cnt <= '0;
    tone <= ~tone;
end else
tone_cnt <= tone_cnt +1;

 // one-channel RAM looper
looper #(.N_CH(1)) looper (  
    .clk(clk),                
    .rec(~rec_n),             
    .btn(stretch != 0),       
    .notes(note_on)           
);
assign sound = (stretch != 0);
// constrict the wave that is passed to the speaker to only 0.35 s
assign speaker = tone & (stretch != 0);

endmodule