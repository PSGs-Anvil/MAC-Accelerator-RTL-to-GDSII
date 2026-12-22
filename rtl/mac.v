module mac (
    input  wire               clk,
    input  wire               rst,
    input  wire               en,
    input  wire               clear,

    input  wire signed [15:0] a,
    input  wire signed [15:0] b,

    output reg  signed [39:0] result
);

    wire signed [31:0] product;
    wire signed [39:0] extended_product;

    assign product = a * b;

    assign extended_product = {
        {8{product[31]}}, product
    };

    always @(posedge clk) begin

        if (rst)
            result <= 40'sd0;

        else if (clear)
            result <= 40'sd0;

        else if (en)
            result <= result + extended_product;

    end

endmodule
