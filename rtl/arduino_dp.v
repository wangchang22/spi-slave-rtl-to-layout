// Arduino Datapath (SPI Master) - SPI mode 0 (CPOL=0, CPHA=0), 8 bit, MSB first
// Tao SCLK, keo SS_n, dua bit ra MOSI, lay mau MISO.
// Khung ket thuc o canh xuong SCLK thu 8: SCLK da ve 0 roi moi nha SS_n.
module arduino_dp #(
    parameter CLK_DIV = 6           // so chu ky clk trong nua chu ky SCLK (>= 2)
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       load,
    input  wire [7:0] data_in,      // byte Arduino gui cho Slave
    input  wire       miso,
    output reg        mosi,
    output reg        sclk,
    output reg        ss_n,
    output reg  [7:0] data_out,     // byte Arduino nhan tu Slave
    output reg        busy,
    output reg        done
);

    reg [7:0]  tx_shift;
    reg [7:0]  rx_shift;
    reg [3:0]  bit_cnt;
    reg [15:0] div_cnt;
    reg        sclk_en;
    reg        prev_sclk;

    // Tao SCLK: canh dau tien cach luc keo SS_n xuong CLK_DIV chu ky
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            div_cnt <= CLK_DIV - 1;
            sclk    <= 1'b0;
        end else if (sclk_en) begin
            if (div_cnt == 0) begin
                div_cnt <= CLK_DIV - 1;
                sclk    <= ~sclk;
            end else
                div_cnt <= div_cnt - 1;
        end else begin
            div_cnt <= CLK_DIV - 1;
            sclk    <= 1'b0;
        end
    end

    // Dich bit va lay mau
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_shift  <= 8'h00;
            rx_shift  <= 8'h00;
            bit_cnt   <= 4'd0;
            ss_n      <= 1'b1;
            sclk_en   <= 1'b0;
            mosi      <= 1'b0;
            busy      <= 1'b0;
            done      <= 1'b0;
            data_out  <= 8'h00;
            prev_sclk <= 1'b0;
        end else begin
            prev_sclk <= sclk;
            done      <= 1'b0;
            if (load) begin
                tx_shift <= data_in;
                rx_shift <= 8'h00;
                bit_cnt  <= 4'd0;
                ss_n     <= 1'b0;
                sclk_en  <= 1'b1;
                busy     <= 1'b1;
                mosi     <= data_in[7];         // bit 7 san sang truoc canh len dau
            end else if (busy) begin
                // Canh len: lay mau MISO
                if (prev_sclk == 1'b0 && sclk == 1'b1) begin
                    rx_shift <= {rx_shift[6:0], miso};
                    bit_cnt  <= bit_cnt + 1'b1;
                end
                // Canh xuong
                if (prev_sclk == 1'b1 && sclk == 1'b0) begin
                    if (bit_cnt == 4'd8) begin
                        // canh xuong thu 8: SCLK da o muc 0, ket thuc khung
                        sclk_en  <= 1'b0;
                        ss_n     <= 1'b1;
                        busy     <= 1'b0;
                        data_out <= rx_shift;
                        done     <= 1'b1;
                        mosi     <= 1'b0;
                    end else begin
                        tx_shift <= {tx_shift[6:0], 1'b0};
                        mosi     <= tx_shift[6];
                    end
                end
            end
        end
    end

endmodule

