module midi_parser (
    input logic clk,
    input logic [7:0] data,
    input logic valid,
    output logic [6:0] note,
    output logic note_on = 1'b0 // pulses high for one clock when a key is pressed
);

logic [7:0] status = '0;
logic [6:0] data1 = '0;
logic have_data1 = 1'b0;

always_ff @(posedge clk) begin
    note_on <= 1'b0;
    if (valid) begin // begin parsing if we know a valid key press is passed by uart
        if (data[7]) begin // if the seventh bit of data is 1, then we are in the status byte
            if (data < 8'hF8) begin
                status <= data;
                have_data1 <= 1'b0;
            end
        end
        else if (!have_data1) begin
            data1 <= data[6:0];
            have_data1 <= 1'b1;
        end
        else begin 
            have_data1 <= 1'b0;
            if (status[7:4] == 4'h9 || data[7:4] != 8'd0) begin
                note <= data1;
                note_on <= 1'b1; // a key was just pressed
            end
        end
    end
end

endmodule