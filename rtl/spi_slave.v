// Top Slave: ghep slave_ctrl voi slave_datapath
// Trong chip, MISO = 0 khi Slave khong duoc chon (miso_oe = 0).
// Khi dua MISO ra chan FPGA: pin = miso_oe ? miso : 1'bz
module spi_slave (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       sclk,
    input  wire       ss_n,
    input  wire       mosi,
    input  wire [7:0] data_in,
    output wire       miso,
    output wire       miso_oe,
    output wire [7:0] data_out,
    output wire       busy,
    output wire       done,
    output wire       frame_err,
    output wire [1:0] state
);

    wire ld_tx, clr_cnt, sh_rx, sh_tx, latch_rx, set_err;
    wire ss_act, sclk_rise, sclk_fall, last_bit, cnt_zero;
    wire miso_bit;

    slave_ctrl ctrl (
        .clk(clk), .rst_n(rst_n),
        .ss_act(ss_act), .sclk_rise(sclk_rise), .sclk_fall(sclk_fall),
        .last_bit(last_bit), .cnt_zero(cnt_zero),
        .ld_tx(ld_tx), .clr_cnt(clr_cnt), .sh_rx(sh_rx), .sh_tx(sh_tx),
        .latch_rx(latch_rx), .set_err(set_err),
        .busy(busy), .miso_oe(miso_oe), .state_o(state)
    );

    slave_datapath dp (
        .clk(clk), .rst_n(rst_n),
        .sclk(sclk), .mosi(mosi), .ss_n(ss_n),
        .miso_bit(miso_bit),
        .data_in(data_in), .data_out(data_out),
        .done(done), .frame_err(frame_err),
        .ld_tx(ld_tx), .clr_cnt(clr_cnt), .sh_rx(sh_rx), .sh_tx(sh_tx),
        .latch_rx(latch_rx), .set_err(set_err),
        .ss_act(ss_act), .sclk_rise(sclk_rise), .sclk_fall(sclk_fall),
        .last_bit(last_bit), .cnt_zero(cnt_zero)
    );

    assign miso = miso_oe & miso_bit;

endmodule

