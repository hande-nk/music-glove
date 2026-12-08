// looper records 4s of button presses, then plays them back on repeat

module looper (
    input  logic clk, //48 MHz clock from the oscillator in top
    input  logic in,  //1 while the beep is on (live input)
    output logic out  //1 when the speaker should play (live or recorded)
);

//Constants
// clocks per sample: 48 MHz / 480,000 = 100 samples per second
localparam int TICK = 480_000; 
// samples in one loop: 400 x 10 ms = 4 seconds
localparam int LEN = 400; 

//The three states
typedef enum logic [1:0] {IDLE, RECORD, PLAY} state_t; 
// start out waiting for the first press
state_t state = IDLE;

//Registers
logic [18:0] tick_cnt = '0; // counts clocks up to TICK
logic tick;  // 1 for one clock every 10 ms
logic [8:0] idx = '0; / which of the 400 slots we are on
logic [LEN-1:0] mem = '0; // the loop itself: 1 bit per slot, 1 = beep

//100 Hz tick
assign tick = (tick_cnt == TICK - 1); // tick is high on the last count only

always_ff @(posedge clk) begin        // runs every clock edge
    if (tick) tick_cnt <= '0;         // reached the top, start over
    else      tick_cnt <= tick_cnt + 1; // otherwise keep counting
end