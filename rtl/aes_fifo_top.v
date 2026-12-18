`timescale 1ns/1ps

module aes_fifo_top (
    // Clock Domain 1: External Input Interface (100 MHz, 10ns)
    input  wire        clk_in,
    input  wire        rst_n,
    input  wire        din_valid,
    input  wire [31:0] din,
    output wire        din_ready,

    // Clock Domain 2: Internal High-Speed AES Core (250 MHz, 4ns)
    input  wire        clk_core,
    input  wire        key_load,
    input  wire [1:0]  key_word_idx,
    input  wire [31:0] key_word_data,

    // Clock Domain 3: Internal Generated Divide-by-2 Clock (125 MHz, 8ns)
    output wire        clk_out,
    output reg         dout_valid,
    output reg  [31:0] dout
);

    // ---------------------------------------------------------
    // 1. Internal Divide-by-2 Generated Clock (Synchronous to clk_core)
    // ---------------------------------------------------------
    wire clk_div2;
    clk_div2 u_clk_div (
        .clk_in   (clk_core),
        .rst_n    (rst_n),
        .clk_div2 (clk_div2)
    );
    assign clk_out = clk_div2;

    // ---------------------------------------------------------
    // 2. Input Async FIFO (clk_in -> clk_core)
    // ---------------------------------------------------------
    wire        fifo_full;
    wire        fifo_empty;
    wire        fifo_rd_en;
    wire [31:0] fifo_rd_data;

    assign din_ready = !fifo_full;

    async_fifo #(
        .DATA_WIDTH (32),
        .ADDR_WIDTH (4)
    ) u_in_fifo (
        .wr_clk   (clk_in),
        .wr_rst_n (rst_n),
        .wr_en    (din_valid),
        .wr_data  (din),
        .wr_full  (fifo_full),
        .rd_clk   (clk_core),
        .rd_rst_n (rst_n),
        .rd_en    (fifo_rd_en),
        .rd_data  (fifo_rd_data),
        .rd_empty (fifo_empty)
    );

    // ---------------------------------------------------------
    // 3. Key Register Bank & 4-Word Plaintext Assembler (clk_core)
    // ---------------------------------------------------------
    reg [127:0] key_reg;
    always @(posedge clk_core or negedge rst_n) begin
        if (!rst_n) begin
            key_reg <= 128'h2b7e1516_28aed2a6_abf71588_09cf4f3c;
        end else if (key_load) begin
            case (key_word_idx)
                2'd0: key_reg[127:96] <= key_word_data;
                2'd1: key_reg[95:64]  <= key_word_data;
                2'd2: key_reg[63:32]  <= key_word_data;
                2'd3: key_reg[31:0]   <= key_word_data;
            endcase
        end
    end

    wire        aes_busy;
    wire        aes_done;
    wire [127:0] aes_cipher;

    reg [127:0] pt_buf;
    reg [2:0]   in_word_cnt;
    reg         fifo_rd_d1;
    reg         aes_start;

    // Handshake flags between clk_core and synchronous clk_div2
    reg [127:0] out_buf_core;
    reg         out_pending_core;
    reg         out_toggle_core;
    reg         out_toggle_div2;
    wire        out_stage_free = (out_toggle_core == out_toggle_div2) && !out_pending_core;

    // Pop 4 words from input FIFO when AES is idle and output buffer is free
    wire can_fetch = !aes_busy && !aes_start && out_stage_free && (in_word_cnt < 3'd4) && !fifo_rd_d1;
    assign fifo_rd_en = can_fetch && !fifo_empty;

    always @(posedge clk_core or negedge rst_n) begin
        if (!rst_n) begin
            pt_buf      <= 128'h0;
            in_word_cnt <= 3'd0;
            fifo_rd_d1  <= 1'b0;
            aes_start   <= 1'b0;
        end else begin
            fifo_rd_d1 <= fifo_rd_en;
            aes_start  <= 1'b0;

            if (fifo_rd_d1) begin
                case (in_word_cnt[1:0])
                    2'd0: pt_buf[127:96] <= fifo_rd_data;
                    2'd1: pt_buf[95:64]  <= fifo_rd_data;
                    2'd2: pt_buf[63:32]  <= fifo_rd_data;
                    2'd3: pt_buf[31:0]   <= fifo_rd_data;
                endcase
                if (in_word_cnt == 3'd3) begin
                    in_word_cnt <= 3'd0;
                    aes_start   <= 1'b1;
                end else begin
                    in_word_cnt <= in_word_cnt + 3'd1;
                end
            end
        end
    end

    // ---------------------------------------------------------
    // 4. AES-128 Encryption Core (clk_core)
    // ---------------------------------------------------------
    aes_core u_aes_core (
        .clk        (clk_core),
        .rst_n      (rst_n),
        .start      (aes_start),
        .plaintext  (pt_buf),
        .key        (key_reg),
        .busy       (aes_busy),
        .done       (aes_done),
        .ciphertext (aes_cipher)
    );

    // Pure data-domain phase tracker mirroring clk_div2 (avoids clock-as-data warning in STA/CTS)
    reg div2_phase;
    always @(posedge clk_core or negedge rst_n) begin
        if (!rst_n) begin
            div2_phase <= 1'b0;
        end else begin
            div2_phase <= ~div2_phase;
        end
    end

    // Transfer ciphertext safely on the clk_core cycle where div2_phase == 1
    // (guarantees full 1 clk_core cycle setup margin before next posedge clk_div2)
    always @(posedge clk_core or negedge rst_n) begin
        if (!rst_n) begin
            out_buf_core     <= 128'h0;
            out_pending_core <= 1'b0;
            out_toggle_core  <= 1'b0;
        end else begin
            if (aes_done) begin
                out_buf_core     <= aes_cipher;
                out_pending_core <= 1'b1;
            end
            if (out_pending_core && div2_phase) begin
                out_toggle_core  <= ~out_toggle_core;
                out_pending_core <= 1'b0;
            end
        end
    end

    // ---------------------------------------------------------
    // 5. Synchronous Output Serializer (clk_div2 domain)
    // ---------------------------------------------------------
    reg [127:0] out_shift_div2;
    reg [2:0]   out_rem_div2;

    always @(posedge clk_div2 or negedge rst_n) begin
        if (!rst_n) begin
            out_toggle_div2 <= 1'b0;
            out_shift_div2  <= 128'h0;
            out_rem_div2    <= 3'd0;
            dout_valid      <= 1'b0;
            dout            <= 32'h0;
        end else begin
            if (out_rem_div2 != 3'd0) begin
                dout_valid     <= 1'b1;
                dout           <= out_shift_div2[127:96];
                out_shift_div2 <= {out_shift_div2[95:0], 32'h0};
                out_rem_div2   <= out_rem_div2 - 3'd1;
            end else if (out_toggle_core != out_toggle_div2) begin
                out_toggle_div2 <= out_toggle_core;
                dout_valid      <= 1'b1;
                dout            <= out_buf_core[127:96];
                out_shift_div2  <= {out_buf_core[95:0], 32'h0};
                out_rem_div2    <= 3'd3;
            end else begin
                dout_valid <= 1'b0;
            end
        end
    end

endmodule
