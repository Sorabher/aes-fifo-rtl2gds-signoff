`timescale 1ns/1ps

module tb_aes_fifo_top;

    reg         clk_in;
    reg         clk_core;
    reg         rst_n;
    reg         din_valid;
    reg  [31:0] din;
    wire        din_ready;

    reg         key_load;
    reg  [1:0]  key_word_idx;
    reg  [31:0] key_word_data;

    wire        clk_out;
    wire        dout_valid;
    wire [31:0] dout;

    aes_fifo_top u_dut (
        .clk_in        (clk_in),
        .rst_n         (rst_n),
        .din_valid     (din_valid),
        .din           (din),
        .din_ready     (din_ready),
        .clk_core      (clk_core),
        .key_load      (key_load),
        .key_word_idx  (key_word_idx),
        .key_word_data (key_word_data),
        .clk_out       (clk_out),
        .dout_valid    (dout_valid),
        .dout          (dout)
    );

    // clk_in = 100 MHz (10ns period), clk_core = 250 MHz (4ns period)
    initial clk_in   = 1'b0;
    always #5.0 clk_in = ~clk_in;

    initial clk_core = 1'b0;
    always #2.0 clk_core = ~clk_core;

    reg [127:0] recv_cipher;
    integer     recv_cnt;

    // Official FIPS-197 Appendix B test vector:
    // Key        = 2b7e1516 28aed2a6 abf71588 09cf4f3c (default reset key)
    // Plaintext  = 3243f6a8 885a308d 313198a2 e0370734
    // Ciphertext = 3925841d 02dc09fb dc118597 196a0b32
    localparam [127:0] EXP_CIPHER_1 = 128'h3925841d_02dc09fb_dc118597_196a0b32;

    task send_word;
        input [31:0] w;
        begin
            @(negedge clk_in);
            din       = w;
            din_valid = 1'b1;
            @(posedge clk_in);
            while (!din_ready) @(posedge clk_in);
            @(negedge clk_in);
            din_valid = 1'b0;
        end
    endtask

    initial begin
        rst_n         = 1'b0;
        din_valid     = 1'b0;
        din           = 32'h0;
        key_load      = 1'b0;
        key_word_idx  = 2'd0;
        key_word_data = 32'h0;
        recv_cipher   = 128'h0;
        recv_cnt      = 0;

        #35;
        rst_n = 1'b1;
        #20;

        // Send FIPS-197 Appendix B plaintext (4 x 32-bit words on clk_in)
        send_word(32'h3243f6a8);
        send_word(32'h885a308d);
        send_word(32'h313198a2);
        send_word(32'he0370734);

        // Wait for 4 output words on clk_out
        while (recv_cnt < 4) begin
            @(posedge clk_out);
            if (dout_valid) begin
                recv_cipher = {recv_cipher[95:0], dout};
                recv_cnt    = recv_cnt + 1;
            end
        end

        #40;
        if (recv_cipher === EXP_CIPHER_1) begin
            $display("=============================================");
            $display("PASS! AES-128 Ciphertext = %032h", recv_cipher);
            $display("=============================================");
        end else begin
            $display("=============================================");
            $display("FAIL! Got = %032h, Exp = %032h", recv_cipher, EXP_CIPHER_1);
            $display("=============================================");
        end
        $finish;
    end

endmodule
