// looper: hold rec to record, release rec to loop the take forever
// with midi addition, each sample now stores W bits

module looper #(
    parameter N_CH = 8,  // number of channels 
    parameter FAST_BITS = 19, // 48 MHz / 2^19 = 91.6 samples per second
    parameter ADDR_WIDTH = 9   // 2^9 = 512 samples = 5.6 s loop
) (
    input logic clk,  
    input logic rec,
    input logic [N_CH-1:0] btn, 
    output logic [N_CH-1:0] notes, // live input if the top (gate) bit is set
    output logic [N_CH-1:0] loop // just the recording (0 while recording) 
);
    // counts every clock, wraps every 2^19 clocks
    logic [FAST_BITS-1:0] fastcounter = '0; 
    logic tick; //high at start                                             
    always_ff @(posedge clk) // every clock edge
        fastcounter <= fastcounter + 1'b1;  
    assign tick = (fastcounter == '0); 

    //Register 
    logic [ADDR_WIDTH-1:0] sample_counter = '0; // current RAM address
    logic [ADDR_WIDTH-1:0] length = '0; // length of the reco// looper: hold rec to record, release rec to loop the take forever
    logic rec_prev = 1'b0; // record button at the last tick 

    // register to compare this ahead of time, which will be fine with timing because sample_counter only changes on a tick
    logic at_end = 1'b0;
    always_ff @(posedge clk)
        at_end <= (sample_counter == length);
    
    always_ff @(posedge clk) begin                       
        if (tick) begin 
            rec_prev <= rec;    
            if (rec && !rec_prev)                                                             
                sample_counter <= '0;                     
            else if (!rec && rec_prev) begin
                length <= sample_counter;
                sample_counter <= '0;
            end   
            else if (!rec && at_end)
                sample_counter <= '0;                                         
            else                              
                sample_counter <= sample_counter + 1'b1;                                               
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
        .w_data(btn), // fresh take while recording
        .w_enable(rec_prev) // write once per sample
    );                          
        
    assign loop = rec_prev ? '0 : r_data; // the recording (silent while recording)
    assign notes = btn[N_CH-1] ? btn : loop; // live input wins over the recording

endmodule // end of looper                                                                 
