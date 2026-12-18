`timescale 1ns/1ps

module aes_key_expand (
    input  wire [127:0] rk_in,
    input  wire [3:0]   round_num,
    output wire [127:0] rk_out
);

    wire [31:0] w0 = rk_in[127:96];
    wire [31:0] w1 = rk_in[95:64];
    wire [31:0] w2 = rk_in[63:32];
    wire [31:0] w3 = rk_in[31:0];

    wire [31:0] rot_w = {w3[23:0], w3[31:24]};
    wire [31:0] sub_w;

    aes_sbox u_ksb0 (.in_byte(rot_w[31:24]), .out_byte(sub_w[31:24]));
    aes_sbox u_ksb1 (.in_byte(rot_w[23:16]), .out_byte(sub_w[23:16]));
    aes_sbox u_ksb2 (.in_byte(rot_w[15:8]),  .out_byte(sub_w[15:8]));
    aes_sbox u_ksb3 (.in_byte(rot_w[7:0]),   .out_byte(sub_w[7:0]));

    reg [7:0] rcon;
    always @(*) begin
        case (round_num)
            4'd1:    rcon = 8'h01;
            4'd2:    rcon = 8'h02;
            4'd3:    rcon = 8'h04;
            4'd4:    rcon = 8'h08;
            4'd5:    rcon = 8'h10;
            4'd6:    rcon = 8'h20;
            4'd7:    rcon = 8'h40;
            4'd8:    rcon = 8'h80;
            4'd9:    rcon = 8'h1b;
            4'd10:   rcon = 8'h36;
            default: rcon = 8'h00;
        endcase
    end

    wire [31:0] nw0 = w0 ^ sub_w ^ {rcon, 24'h000000};
    wire [31:0] nw1 = w1 ^ nw0;
    wire [31:0] nw2 = w2 ^ nw1;
    wire [31:0] nw3 = w3 ^ nw2;

    assign rk_out = {nw0, nw1, nw2, nw3};

endmodule
