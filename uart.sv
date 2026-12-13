module uart #(
    parameter int CLK_PER_BIT = 1536 // because (48 MHz)/(31,250 bits per second set by midi keyboard)
) (
    input logic clk,
    input logic midi_rx,
    output logic [7:0] data,
    output logic valid // since the keyboard does not keep sending when no keys are pressed
);

typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
state_t state = IDLE;

logic [10:0] count = '0; // number of clocks in one bit (up to 1536); measures time since the last event
logic [2:0] bit_index = '0; // the bit we are on within the data bit
logic [7:0] shift = '0; // shift register that holds the byte

always_ff @(posedge clk) begin 
    valid <= 1'b0;
    case (state)
        // idle: starts off high, changes to low when key is pressed (start)
        IDLE: if (!midi_rx) begin 
            count <= CLK_PER_BIT/2; // start halfway so we only have to count up the other half in START
            state <= START;
        end
        
        // start: wait half a bit so we read high or low of current bit being read
        START: if (count == CLK_PER_BIT - 1) begin // takes us to half a bit
            count <= '0;
            if (!midi_rx) begin
                bit_index <= '0;
                state <= DATA;
            end
            else state <= IDLE;
        end
        else count <= count + 1;
        
        // data: read each bit and put the LSB first
        DATA: if (count == CLK_PER_BIT - 1) begin
            count <= '0;
            shift <= {midi_rx, shift[7:1]};
            if (bit_index == 3'd7) begin 
                state <= STOP;
            end
            else bit_index <= bit_index + 1;
        end
        else count <= count + 1;
        
        // stop: the stop bit must be high
        STOP: if (count == CLK_PER_BIT - 1) begin
            count <= '0;
            state <= IDLE;

            if(midi_rx) begin
                data <= shift;
                valid <= 1'b1;
            end
        end
        else count <= count + 1;
        
        default: state <= IDLE;
    endcase
end

endmodule