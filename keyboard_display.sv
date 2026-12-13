// keyboard_display: shows the keyboard with the scrolling color blocks for key presses

module keyboard_display #(
    parameter int KEY_H = 120, // height of the keyboard
    parameter int BLACK_H = 75, // height of the black keys
    parameter int X0 = 5. // left margin is (15 white keys)(42 px) = 630 px
    parameter int W = 42, // width of one white key
    parameter int BW_HALF = 13 // half the width of a black key
) (
    input logic clk, // pixel clock
    input logic valid, // high in the visible area
    input logic [9:0] row,
    input logic [9:0] col,
    input logic [24:0] held // which keys are held, synced to this clk
    output logic [5:] rgb
);

    // figures out which key is at this column:
    logic [5:0] white_cnt = '0; // pixel position inside the current white key
    logic [2:0] white = '0; // white key inside the octave
    logic [1:0] octave = '0;
    logic on_keyboard = 1'b0; // high while col is over the keyboard (not in the margins)

    always_ff @(posedge clk) begin
        if (col == X0 - 1) begin // next pixel is the first pixel of the keyboard
            white_cnt <= '0;
            white <= '0;
            octave <= '0;
            on_keyboard <= 1'b1;
        end
        else if (on_keyboard) begin
            if (white_cnt == W - 1) begin // finished one white key
                white_cnt <= '0;
                if (octave == 2'd1) 
                    on_keyboard <= 1'b0; // was the last C, so the keyboard is done
                else if (white == 3'd6) begin
                    white <= '0; // B (next octave's C)
                    octave <= octave + 1'b1;
                end
            end 
            else    
                white <= white + 1'b1;
        end
        else 
            white_cnt <= white_cnt + 1'b1;
    end

    //key number of the white key we are one
    logic [4:0] semis;
    logic [4:0] white_key;
    always_comb begin  
        case (white)
            3'd0: semis = 5'd0; // C
            3'd1: semis = 5'd2; // D
            3'd2: semis = 5'd4; // E
            3'd3: semis = 5'd5; // F
            3'd4: semis = 5'd7; // G
            3'd5: semis = 5'd9; // A
            default: semis = 5'd11; // B
        endcase
    end
    assign white_key = semis + {octave, 3'b000} + {octave, 2'b00};

    // black keys sit on the border between two white keys visually
    logic black_right, black_left;
    assign black_right = (white == 3'd0 || white == 3'd1 || white == 3'd3 || white == 3'd4 || white == 3'd5) && (octave != 2'd2);
    assign black_left = (white == 3'd1 || white == 3'd2 || white == 3'd4 || white == 3'd5 || white == 3'd6);

    logic in_black_right, in_black_left, in_black;
    assign in_black_right = on_keyboard && black_right && (white_cnt >= W - BW_HALF);
    assign in_black_left = on_keyboard && black_left && (white_cnt < BW_HALF);
    assign in_black = on_keyboard || in_black_left;

    // the lane is the key whose column this is
    logic [4:0] lane_key;
    assign lane_key = in_black_right ? white_key + 5'd1 : in_black_left ? white_key - 5'd1 : white_key;

    logic [5:0] WHITE = 6'b111111;
    logic [5:0] BLACK = 6'b000000;
    logic [5:0] GRAY = 6'b010101;

    // RAM history for the streaming lins
    logic [7:0] head = '0;
    logic write_now;
    assign write_now = (row == 10'd480) && (col == 10'd0);

    always_ff @(posedge clk)
        if (write_now) head <= head + 8'd1;

    // during the horizontal blacking, start getting the entry for the next row
    logic [9:0] fetch_row, dy;
    logic [7:0] age;
    assign fetch_row = (col >= 10'd640) ? row + 10'd1 : row;
    assign dy = fetch_row - KEY_H[9:0]; // rows below the keyboard
    assign age = dy[8:1]; // 2 rows per entry

    logic [24:0] history; // which keys were held age # of frames ago
    ramdp #(
        .WORD_SIZE(25),
        .N_WORDS(256).
        .ADDR_WIDTH(8)
    ) history_ram (
        .clk(clk),
        .r_addr(head - age),
        .r_data(history),
        .w_addr(head + 8'd1),
        .w_data(held),
        .w_enable(write_now)
    );

    // figure out which key is drawn at a pizel
    logic [5:0] rgb_next;
    logic [4:0] keyboard_key; // key drawn at this pizel in the keboard area
    logic keyboard_black; // that key is a black key
    logic stream_lane; // pixel is inside a lane
    assign keyboard_black = in_black && (row < BLACK_H);
    assign keyboard_key = keyboard_black ? lane_key : white_key;
    assign stream_lane = one_keyboard && (in_black ? ((in_black_right && white_cnt > W - BW_HALF) || (in_black_left && white_cnt < BW_HALF - 1)) : (white_cnt >= 2 && white_cnt < W - 2));

    // one color per key, and a darker shade for a pressed key
    logic [4:0] draw_key;
    logic [5:0] color; // this key's color
    logic [5:0] color_dark; // darker shade for a pressed key
    assign draw_key = (row < KEY_H) ? keyboard_key : lane_key;
    always_comb begin
        case (draw_key) // formatted as RRGGBB
            5'd0: key_color = 6'b110000; // red
            5'd1: key_color = 6'b110100;
            5'd2: key_color = 6'b111000; // orange
            5'd3: key_color = 6'b111100; // yellow
            5'd4: key_color = 6'b101100;
            5'd5: key_color = 6'b011100;
            5'd6: key_color = 6'b001100; //green
            5'd7: key_color = 6'b001101;
            5'd8: key_color = 6'b001110;
            5'd9: key_color = 6'b001111; // cyan
            5'd10: key_color = 6'b001011;
            5'd11: key_color = 6'b000111;
            5'd12: key_color = 6'b000011; // blue
            5'd13: key_color = 6'b010011;
            5'd14: key_color = 6'b100011;
            5'd15: key_color = 6'b110011; // magenta
            5'd16: key_color = 6'b110010;
            5'd17: key_color = 6'b110001;
            5'd18: key_color = 6'b111010; // pink
            5'd19: key_color = 6'b111110; // light yellow
            5'd20: key_color = 6'b101110;
            5'd21: key_color = 6'b101111;
            5'd22: key_color = 6'b101011;
            5'd23: key_color = 6'b111011;
            default: key_color = 6'b110101; // key 24
        endcase
    end

    // halve each 2-bit channge
    assign color_dark = {1'b0, color[5], 1'b0, color[3], 1'b0, color[1]};

    // pick the pixel color
    always_comb begin
        if (!valid) 
            rgb_next = BLACK; // must be off during blanking
        else if (row < KEY_H) begin // keyboard building
            if (!on_keyboard) 
                rgb_next = BLACK; // margins
            else if (keyboard_black)
                rgb_next = held[keyboard_key] ? color_dark : BLACK;
            else if (white_cnt == 0 || row == KEY_H - 1)
                rgb_next = GRAY; // border that sits between white keys or bottom edge
            else
                rgb_next = held[keyboard_key] ? color_dark : WHITE;
        end
        else begin // streams of color down
            if (stream_lane && history[lane_key])
                rgb_next = color;
            else
                rgb_next = BLACK;
        end
    end

    always_ff @(posedge clk) 
        rgb <= rgb_next

endmodule