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
    
    always_ff @(posedge clk) begin                       
        if (tick) begin                                    
            if (!recording && !playing) begin  // waiting for the first press
                if (btn != '0) recording <= 1'b1;          
                sample_counter <= '0;                     
            end                                            
            else begin    
                // first pass just hit the last address                                
                if (recording && sample_counter == '1) begin 
                    recording <= 1'b0;                     
                    playing   <= 1'b1;                    
                end        
                // next sample, overflow wraps to 0                               
                sample_counter <= sample_counter + 1'b1;   
            end                                            
        end                                                
    end  

    //RAM
    //play back at this address
    logic [N_CH-1:0] r_data;
    // dual-port RAM 
    ramdp #(                                         
        .WORD_SIZE(N_CH),                          
        .N_WORDS(2**ADDR_WIDTH),                  
        .ADDR_WIDTH(ADDR_WIDTH)                     
    ) ram (                                          
        .clk(clk),                                   
        .r_addr(sample_counter), // read the current sample
        .r_data(r_data), // recorded note comes out here
        .w_addr(sample_counter), // write back to the same sample
        .w_data((playing ? r_data : '0) | btn), // fresh take while recording
        .w_enable(last && (recording || playing)) // write once per sample
    );                          
        
    assign notes = btn | (playing ? r_data : '0); 

endmodule // end of looper                                                                 
