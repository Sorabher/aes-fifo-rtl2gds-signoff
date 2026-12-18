`timescale 1ns/1ps

module clk_div2 (
    input  wire clk_in,
    input  wire rst_n,
    output reg  clk_div2
);

    always @(posedge clk_in or negedge rst_n) begin
        if (!rst_n) begin
            clk_div2 <= 1'b0;
        end else begin
            clk_div2 <= ~clk_div2;
        end
    end

endmodule
