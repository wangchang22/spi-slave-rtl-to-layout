// Top SPI: Arduino (Master) va SPI Slave trong cung mot chip,
// noi chung sclk, ss_n, mosi, miso; dung chung clk, rst_n.
module spi_top #(
    parameter CLK_DIV = 6
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start_tx,
    input  wire [7:0] master_tx_byte,   // byte Arduino gui
    input  wire [7:0] slave_tx_byte,    // byte Slave gui lai
    output wire [7:0] master_rx_byte,   // byte Arduino nhan
    output wire [7:0] slave_rx_byte,    // byte Slave nhan
    output wire       master_busy,
    output wire       master_done,
    output wire       slave_busy,
    output wire       slave_done,
    output wire       slave_err
);

    wire sclk, ss_n, mosi, miso;
    wire miso_oe;
    wire [1:0] slave_state;

    spi_arduino #(.CLK_DIV(CLK_DIV)) arduino_inst (
        .clk(clk), .rst_n(rst_n),
        .start_tx(start_tx),
        .data_in(master_tx_byte),
        .miso(miso),
        .mosi(mosi), .sclk(sclk), .ss_n(ss_n),
        .data_out(master_rx_byte),
        .busy(master_busy), .done(master_done)
    );

    spi_slave slave_inst (
        .clk(clk), .rst_n(rst_n),
        .sclk(sclk), .ss_n(ss_n), .mosi(mosi),
        .data_in(slave_tx_byte),
        .miso(miso), .miso_oe(miso_oe),
        .data_out(slave_rx_byte),
        .busy(slave_busy), .done(slave_done),
        .frame_err(slave_err),
        .state(slave_state)
    );

endmodule

