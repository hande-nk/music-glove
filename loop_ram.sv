// loop_ram: 16,384 words x 33 bits, stored in the FPGA's SPRAM instead of block RAM
// each SPRAM block is 16,384 x 16 bits, so three side by side hold up to 48 bits per word
// SPRAM has one address port, so it either reads or writes on a given clock

module loop_ram (
    input logic clk,
    input logic [13:0] addr,
    input logic [32:0] w_data,
    input logic w_enable, //1 = write. 0 read
    output logic [32:0] r_data
);

    logic [47:0] d_in, d_out;
    
    //pad 33 bits up to 48
    assign d_in = {15'd0, w_data}; 
    assign r_data=d_out[32:0];

    genvar i;
    generate
        for (i = 0; i < 3; i = i + 1) begin : bank
            SB_SPRAM256KA mem (
                .ADDRESS(addr),
                .DATAIN(d_in[16*i +: 16]),
                .MASKWREN(4'b1111), // write all 16 bits
                .WREN(w_enable),
                .CHIPSELECT(1'b1),
                .CLOCK(clk),
                .STANDBY(1'b0),
                .SLEEP(1'b0),
                .POWEROFF(1'b1), // active low, so 1 = powered on
                .DATAOUT(d_out[16*i +: 16])
            );
        end
    endgenerate
endmodule

