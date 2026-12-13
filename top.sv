module top (
    input logic midi_in,
    input logic rec_n,
    input logic clk_12m, // 12 MHz oscillator (jumper from 12M to pin 20)
    output logic sound,
    output logic speaker,
    output logic hsync, 
    output logic vsync,
    output logic [5:0] rgb
);

    logic clk;
    logic out;
    logic [23:0] stretch = '0;
    logic note_on; // looper output
    logic gate;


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

    // timer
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

    // key tracking to see which of the 25 keys are held right now
    logic [24:0] held;
    key_state #(.BASE_NOTE(48)) key_state (
        .clk(clk),
        .data(data),
        .valid(valid),
        .held(held)
    );

    // vga using the 25.125 MHz pixel clock from the pll
    logic clk_px;
    logic locked;

    mypll pll (
        .clock_in(clk_12m),
        .clock_out(clk_px),
        .locked(locked)
    );

    //pass the held input through two flip flops on the pixel clock to sync everyting
    logic [24:0] held_meta = '0;
    logic [24:0] held_px = '0;
    always_ff @(posedge clk_px) begin
        held_meta <= held;
        held_px <= held_meta;
    end

    logic vga_valid;
    logic [9:0] col;
    logic [9:0] row;
    logic hsync_raw;
    logic vsync_raw;

    vga vga(.clk(clk_px), .hsync(hsync_raw), .vsync(vsync_raw), .valid(vga_valid), .col(col), .row(row));
    keyboard_display display(.clk(clk_px), .valid(vga_valid), .row(row), .col(col), .held(held_px), .rgb(rgb));

    // the display registers its output 1 clk late, so delay the sync by 1 clk
    initial begin
        hsync = 1'b1;
        vsync = 1'b1;
    end

    always_ff @(posedge clk_px) begin
        hsync <= hsync_raw;
        vsync <= vsync_raw;
    end

endmodule