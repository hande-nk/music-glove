// timing generator: col counts 0-799 and ++ every pixel clock cycle; row counts 0-524 and ++ every col
//      - hsync goes low for columns 656-751 (96 cycle sync)
//      - vsync goes low for rows 490-491 (2 line sync)
//      - valid is high for the visible area (640 x 480)

module vga (
    input logic clk, // pixel clock from PLL
    output logic hsync, // active low
    output logic vsync, // active low
    output logic valid, // high in the visible area
    output logic [9:0] row, // 0 - 799
    output logic [9:0] col // 0 - 524
);
    // horizontal timing in pixels
    logic [9:0] h_visible = 640;
    logic [9:0] h_front = 16;
    logic [9:0] h_sync = 96;
    logic [9:0] h_back = 48;
    logic [9:0] h_whole = h_visible + h_front + h_sync + h_back; //800

    // vertical timing in lines
    logic [9:0] v_visible = 480;
    logic [9:0] v_front = 10;
    logic [9:0] v_sync = 2;
    logic [9:0] v_back = 33;
    logic [9:0] v_whole = v_visible + v_front + v_sync + v_back; //525

    // col = 0, row = 0 is the first visible pixel, line combo
    initial begin
        col = 0;
        row = 0;
    end

    always_ff @(posedge clk) begin
        if (col == h_whole - 10'd1) begin
            col <= 0; // col wrap if it reaches the last pixel
            if (row == v_whole - 10'd1)
                row <= 0; // row wrap if it reaches the last line
            else 
                row <= row + 1; // if not on the last line, just ++
        end
        else begin
            col <= col + 1; // if not last pixel, just ++
        end
    end

    // sync pulses with negative polarity for visible area
    assign hsync = ~(col >= h_visible + h_front && col < h_visible + h_front + h_sync);
    assign vsync = ~(row >= v_visible + v_front && row < v_visible + v_front + v_sync);
    assign valid = col < h_visible && row < v_visible;

endmodule