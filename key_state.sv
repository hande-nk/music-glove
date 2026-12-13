//key_state: keeps track of which of the 25 keys are held down right now
// TODO: check the base note of the midi keyboard

module key_state #(
    parameter int BASE_NOTE = 48 // midi note number of the leftmost key 
) (
    input logic clk, 
    input logic [7:0] data, // from uart
    input logic valid, // high for one clk when data is a new byte
    output logic [24:0] held = '0
);

    logic [7:0] status = '0;
    logic [6:0] data1 = '0;
    logic have_data1 = 1'b0;

    // which key the stored note number belongs to
    logic [6:0] key_num;
    logic on_keyboard;
    assign key_num = data1 - BASE_NOTE[6:0];
    assign on_keyboard = (data1 >= BASE_NOTE) && (data1 < BASE_NOTE + 25);

    always_ff @(posedge clk) begin
        if (valid) begin
            if (data == 8'hFF) begin // system reset key
                held <= '0;
                have_data1 <= 1'b0;
            end
            else if (data[7]) begin // status byte
                if (data < 8'hF8) begin // ignore real time bytes
                    status <= data;
                    have_data1 <= 1'b0;
                end
            end
            else if (!have_data1) begin // first data byte (note number)
                data1 <= data[6:0];
                have_data1 <= 1'b1;
            end
            else begin // second data byte
                have_data1 <= 1'b0;
                if (on_keyboard) begin
                    if (status[7:4] == 4'h9 && data != 8'd0)
                        held[key_num[4:0]] <= 1'b1; // key is pressed
                    else if (status[7:4] == 4'h8 || status[7:4] == 4'h9)
                        held[key_num[4:0]] <= 1'b0; // key is released
                end
            end
        end
    end

endmodule