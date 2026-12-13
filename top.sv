module top (
    input logic midi_in,
    output logic sound,
    output logic speaker,
    input logic rec_n
);

    logic clk;
    logic out;
    logic [23:0] stretch = '0;
    logic note_on; // looper output, pulses once per key
    logic gate; // high while the key is held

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
 

    sync sync(.clk(clk), .in(midi_in), .out(midi_rx));
    uart uart(.clk(clk), .midi_rx(midi_rx), .data(data), .valid(valid));
    midi_parser midi_parser(.clk(clk), .data(data), .valid(valid), .note(note), .note_on(note_on), .gate(gate));
    //edge_detect edge_detect(.clk(clk), .in(~out), .pulse(pulse)); // only needed for button

    //timer
    // always_ff @(posedge clk)
    //     if (note_on)            stretch <= '1;
    //     else if (stretch != 0) stretch <= stretch - 1;

    // syncing the record button
    logic rec_s;
    sync u_sync_rec (.clk(clk), .in(rec_n), .out(rec_s));

    // register stretch before the looper (know if a note is playing)
    // logic playing = 1'b0;
    // always_ff @(posedge clk) 
    //     playing <= (stretch != 0);

    // translate midi outputs to looper inputs
    logic [7:0] play;
    // one-channel RAM looper
    looper #(.N_CH(8)) looper ( 
        .clk(clk),  
        .rec(~rec_s),            
        .btn({gate, note}),   
        .notes(play)        
    );

    // register the looper output before the note lut
    logic [7:0] play_r = '0;
    always_ff @(posedge clk)
        play_r <= play;

    // translating notes to pitch
    logic [19:0] half_period;
    note_lut note_lut(.note(play_r[6:0]), .half_period(half_period));

    // also need to register the table output so that everything stays within 48 MHz
    logic [19:0] limit = 20'd54545;
    always_ff @(posedge clk)
        limit <= half_period;

    logic [19:0] tone_cnt = '0;
    logic tone = 1'b0;
    // counts down from limit to 1, then reloads and flips the wave
    always_ff @(posedge clk)
    if (tone_cnt <= 20'd1) begin // check if the curent half wave has finished
        tone_cnt <= limit;
        tone <= ~tone;
    end else
        tone_cnt <= tone_cnt - 1;

    assign sound = play_r[7];  
    // constrict the wave that is passed to the speaker to only 0.35 s
    assign speaker = tone & play_r[7];

endmodule