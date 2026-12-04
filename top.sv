module top (
    input logic button,
    output logic sound
);

logic clk;
logic pulse;
logic [23:0] stretch = '0;

// 48 MHz
SB_HFOSC #(
    .CLKHF_DIV("0b00")
) osc (
    .CLKHFPU(1'b1), // power up
    .CLKHFEN(1'b1), // enable
    .CLKHF(clk) // clock output
);

sync sync(.clk(clk), .in(button), .out(out));

edge_detect edge_detect(
    .clk(clk),
    .in(~out),
    .pulse(pulse)
);

always_ff @(posedge clk)
    if (pulse)            stretch <= '1;
    else if (stretch != 0) stretch <= stretch - 1;

assign sound = (stretch != 0);

endmodule