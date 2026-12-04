// sync: whether a button is pressed or not

module sync (
    input logic clk,
    input logic in,
    output logic out
);

logic temp;

always_ff @(posedge clk) begin
    temp <= in;
    out <= temp;
end

endmodule