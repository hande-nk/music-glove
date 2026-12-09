module uart #(
    parametery int CLK_PER_BIT = 1536 // because (48 MHz)/(31,250 bits per second set by midi keyboard)
) (
    input logic clk,
    input logic midi_in,
    output logic [7:0] data,
    output logic valid // since the keyboard does not keep sending when no keys are pressed
);

typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
state_t state = IDLE;

logic [10:0] count = '0; // number of clocks in one bit (up to 1536)
logic [2:0] bit_index = '0; // the bit we are on within the data bit
logic [7:0] shift = '0; // shift register that holds the byte

always_ff @(posedge clk) begin 
    valid <= 2'b0;
    case (state)
        // idle: starts off high, changes to low when key is pressed (start)
        IDLE: 
        // start: wait half a bit so we read high or low of current bit being read
        START: 
        // data: read each bit and put the LSB first
        DATA: 
        // stop: the stop bit must be high
        STOP: 
        default: state <= IDLE;
    endcase
end

endmodule