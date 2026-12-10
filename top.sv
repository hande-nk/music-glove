module top (
    input logic midi_in,
    output logic sound,
    output logic speaker,
    input logic rec_n
);

logic clk;
logic pulse;
logic out;
logic [23:0] stretch = '0;
logic note_on; // looper output


// 48 MHz
SB_HFOSC #(
    .CLKHF_DIV("0b00")
) osc (
    .CLKHFPU(1'b1), // power up
    .CLKHFEN(1'b1), // enable
    .CLKHF(clk) // clock output
);

// midi inputs
logic midi_rx;
logic [7:0] data;
logic valid;
logic[6:0] note;
logic note_on;

sync sync(.clk(clk), .in(midi_in), .out(midi_rx));
uart uart(.clk(clk), .midi_rx(midi_rx), .data(data), .valid(valid));
midi_parser midi_parser(.clk(clk), .data(data), .valid(valid), .note(note), .note_on(note_on));
//edge_detect edge_detect(.clk(clk), .in(~out), .pulse(pulse)); // only needed for button

// timer
always_ff @(posedge clk)
    if (pulse)            stretch <= '1;
    else if (stretch != 0) stretch <= stretch - 1;

// syncing the record button
logic rec_s;
sync u_sync_rec (.clk(clk), .in(rec_n), .out(rec_s));

// translate midi outputs to looper inputs
logic [7:0] play;
// one-channel RAM looper
looper #(.N_CH(1)) looper ( 
    .clk(clk),  
    .rec(~rec_s),            
    .btn(stretch != 0),    
    .notes(note_on)        
);

// translating notes to pitch
logic [19:0] half_period;
note_lut note_lut(.note(play[6:0]), .half_period(half_period));

logic[19:0] tone_cnt = '0;
logic tone = 1'b0;
// flips the pulse every 54545 clock ticks
always_ff @(posedge clk)
if (tone_cnt >= hald_period - 1) begin
    tone_cnt <= '0;
    tone <= ~tone;
end else
tone_cnt <= tone_cnt +1;

assign sound = play[7];  
// constrict the wave that is passed to the speaker to only 0.35 s
assign speaker = tone & play[7];


endmodule