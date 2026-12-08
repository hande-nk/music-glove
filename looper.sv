// looper records 4s of button presses, then plays them back on repeat

module looper #(
    parameter N_CH = 1,  // number of channels 
    parameter FAST_BITS = 19, // 48 MHz / 2^19 = 91.6 samples per second
    parameter ADDR_WIDTH = 9   // 2^9 = 512 samples = 5.6 s loop
) (
    input  logic clk,   // 48 MHz clock from SB_HFOSC 
    input  logic [N_CH-1:0] btn, // 1 while a note is on 
    output logic [N_CH-1:0] notes  // 1 when that note should sound
);
    // counts every clock, wraps every 2^19 clocks
    logic [FAST_BITS-1:0] fastcounter = '0; 
    logic tick; //high at start                            
    logic last; //high at end                         
    always_ff @(posedge clk) // every clock edge
        fastcounter <= fastcounter + 1'b1;  // count up, overflow wraps to 0 by itself
    assign tick = (fastcounter == '0); // all zeros = start of a sample
    assign last = (fastcounter == '1); // all ones = end of a sample

    //Register 
    logic [ADDR_WIDTH-1:0] sample_counter = '0; // current RAM address
    logic recording = 1'b0;                     
    logic playing   = 1'b0;         
    
    
