// Slave Datapath - SPI mode 0 (CPOL=0, CPHA=0), 8 bit, MSB first
// - Dong bo 2 tang FF cho sclk, mosi, ss_n (Slave nhan tin hieu tu Master)
// - Phat hien canh len / canh xuong cua SCLK
// - tx_shift: byte Slave gui, bit 7 dua ra MISO
// - rx_shift: byte Slave nhan, MOSI vao LSB
// Datapath khong tu quyet dinh, moi thao tac do slave_ctrl ra lenh.
module slave_datapath (
    input  wire       clk,
    input  wire       rst_n,
    // chan SPI tu Master
    input  wire       sclk,
    input  wire       mosi,
    input  wire       ss_n,
    output wire       miso_bit,     // bit dang dat len MISO
    // du lieu
    input  wire [7:0] data_in,      // byte Slave gui lai Master
    output reg  [7:0] data_out,     // byte Slave nhan duoc tu Master
    output reg        done,         // xung 1 chu ky khi nhan du 8 bit
    output reg        frame_err,    // SS_n len 1 khi chua du 8 bit
    // dieu khien tu slave_ctrl
    input  wire       ld_tx,        // nap data_in vao tx_shift
    input  wire       clr_cnt,      // xoa bo dem bit
    input  wire       sh_rx,        // lay mau MOSI (canh len SCLK)
    input  wire       sh_tx,        // dich bit ke tiep ra MISO (canh xuong SCLK)
    input  wire       latch_rx,     // chot byte nhan
    input  wire       set_err,      // bao loi khung
    // trang thai gui ve slave_ctrl
    output wire       ss_act,       // ss_n da dong bo = 0
    output wire       sclk_rise,    // canh len SCLK
    output wire       sclk_fall,    // canh xuong SCLK
    output wire       last_bit,     // dang o bit thu 8 (bit_cnt == 7)
    output wire       cnt_zero      // bit_cnt == 0
);

    // Dong bo 2 tang FF; sclk_sync[2] dung de phat hien canh
    (* ASYNC_REG = "TRUE" *) reg [2:0] sclk_sync;
    (* ASYNC_REG = "TRUE" *) reg [1:0] mosi_sync;
    (* ASYNC_REG = "TRUE" *) reg [1:0] ss_sync;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sclk_sync <= 3'b000;          // SCLK nghi = 0
            mosi_sync <= 2'b00;
            ss_sync   <= 2'b11;           // SS_n nghi = 1
        end else begin
            sclk_sync <= {sclk_sync[1:0], sclk};
            mosi_sync <= {mosi_sync[0], mosi};
            ss_sync   <= {ss_sync[0], ss_n};
        end
    end

    wire mosi_s = mosi_sync[1];           // tre 2 chu ky, thang hang voi sclk_sync[1]

    assign ss_act    = ~ss_sync[1];
    assign sclk_rise =  sclk_sync[1] & ~sclk_sync[2];
    assign sclk_fall = ~sclk_sync[1] &  sclk_sync[2];

    // Thanh ghi dich phat: nap khi ld_tx, dich trai khi sh_tx
    reg [7:0] tx_shift;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)      tx_shift <= 8'h00;
        else if (ld_tx)  tx_shift <= data_in;
        else if (sh_tx)  tx_shift <= {tx_shift[6:0], 1'b0};
    end
    assign miso_bit = tx_shift[7];

    // Thanh ghi dich thu: MOSI vao LSB
    reg [7:0] rx_shift;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)      rx_shift <= 8'h00;
        else if (ld_tx)  rx_shift <= 8'h00;               // xoa khi mo khung moi
        else if (sh_rx)  rx_shift <= {rx_shift[6:0], mosi_s};
    end

    // Bo dem bit
    reg [2:0] bit_cnt;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)        bit_cnt <= 3'd0;
        else if (clr_cnt)  bit_cnt <= 3'd0;
        else if (sh_rx)    bit_cnt <= bit_cnt + 3'd1;
    end
    assign last_bit = (bit_cnt == 3'd7);
    assign cnt_zero = (bit_cnt == 3'd0);

    // Chot byte nhan, xung done, co loi khung
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_out  <= 8'h00;
            done      <= 1'b0;
            frame_err <= 1'b0;
        end else begin
            done <= latch_rx;
            if (latch_rx) data_out  <= {rx_shift[6:0], mosi_s};  // bit thu 8 ghep truc tiep
            if (set_err)  frame_err <= 1'b1;
        end
    end

endmodule

