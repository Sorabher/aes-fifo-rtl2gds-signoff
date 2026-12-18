`timescale 1ns/1ps

module aes_core (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         start,
    input  wire [127:0] plaintext,
    input  wire [127:0] key,
    output wire         busy,
    output reg          done,
    output reg  [127:0] ciphertext
);

    reg [127:0] state_reg;
    reg [127:0] rk_reg;
    reg [3:0]   round_cnt;
    reg         active;

    assign busy = active;

    // 1. SubBytes (16 parallel S-Boxes)
    wire [127:0] sub_state;
    genvar i;
    generate
        for (i = 0; i < 16; i = i + 1) begin : gen_sbox
            aes_sbox u_sb (
                .in_byte  (state_reg[8*i +: 8]),
                .out_byte (sub_state[8*i +: 8])
            );
        end
    endgenerate

    // 2. ShiftRows
    wire [7:0] sb0  = sub_state[127:120];
    wire [7:0] sb1  = sub_state[119:112];
    wire [7:0] sb2  = sub_state[111:104];
    wire [7:0] sb3  = sub_state[103:96];
    wire [7:0] sb4  = sub_state[95:88];
    wire [7:0] sb5  = sub_state[87:80];
    wire [7:0] sb6  = sub_state[79:72];
    wire [7:0] sb7  = sub_state[71:64];
    wire [7:0] sb8  = sub_state[63:56];
    wire [7:0] sb9  = sub_state[55:48];
    wire [7:0] sb10 = sub_state[47:40];
    wire [7:0] sb11 = sub_state[39:32];
    wire [7:0] sb12 = sub_state[31:24];
    wire [7:0] sb13 = sub_state[23:16];
    wire [7:0] sb14 = sub_state[15:8];
    wire [7:0] sb15 = sub_state[7:0];

    wire [127:0] shift_state = {
        sb0,  sb5,  sb10, sb15,
        sb4,  sb9,  sb14, sb3,
        sb8,  sb13, sb2,  sb7,
        sb12, sb1,  sb6,  sb11
    };

    // 3. MixColumns
    function [7:0] xtime;
        input [7:0] x;
        begin
            xtime = {x[6:0], 1'b0} ^ (x[7] ? 8'h1b : 8'h00);
        end
    endfunction

    function [31:0] mix_single_col;
        input [31:0] col;
        reg [7:0] a0, a1, a2, a3;
        reg [7:0] o0, o1, o2, o3;
        begin
            a0 = col[31:24];
            a1 = col[23:16];
            a2 = col[15:8];
            a3 = col[7:0];
            o0 = xtime(a0) ^ (xtime(a1) ^ a1) ^ a2 ^ a3;
            o1 = a0 ^ xtime(a1) ^ (xtime(a2) ^ a2) ^ a3;
            o2 = a0 ^ a1 ^ xtime(a2) ^ (xtime(a3) ^ a3);
            o3 = (xtime(a0) ^ a0) ^ a1 ^ a2 ^ xtime(a3);
            mix_single_col = {o0, o1, o2, o3};
        end
    endfunction

    wire [127:0] mix_state = {
        mix_single_col(shift_state[127:96]),
        mix_single_col(shift_state[95:64]),
        mix_single_col(shift_state[63:32]),
        mix_single_col(shift_state[31:0])
    };

    // 4. On-the-fly Key Expansion + AddRoundKey
    wire [127:0] next_rk;
    aes_key_expand u_key_exp (
        .rk_in     (rk_reg),
        .round_num (round_cnt),
        .rk_out    (next_rk)
    );

    wire [127:0] round_out = (round_cnt == 4'd10) ? (shift_state ^ next_rk) : (mix_state ^ next_rk);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state_reg  <= 128'h0;
            rk_reg     <= 128'h0;
            round_cnt  <= 4'd0;
            active     <= 1'b0;
            done       <= 1'b0;
            ciphertext <= 128'h0;
        end else begin
            done <= 1'b0;
            if (!active) begin
                if (start) begin
                    state_reg <= plaintext ^ key;
                    rk_reg    <= key;
                    round_cnt <= 4'd1;
                    active    <= 1'b1;
                end
            end else begin
                state_reg <= round_out;
                rk_reg    <= next_rk;
                if (round_cnt == 4'd10) begin
                    ciphertext <= round_out;
                    done       <= 1'b1;
                    active     <= 1'b0;
                    round_cnt  <= 4'd0;
                end else begin
                    round_cnt  <= round_cnt + 4'd1;
                end
            end
        end
    end

endmodule
