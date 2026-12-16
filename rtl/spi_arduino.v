// Top Arduino (SPI Master): ghep arduino_cu voi arduino_dp
module spi_arduino #(
    parameter CLK_DIV = 6
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       start_tx,
    input  wire [7:0] data_in,
    input  wire       miso,
    output wire       mosi,
    output wire       sclk,
    output wire       ss_n,
    output wire [7:0] data_out,
    output wire       busy,
    output wire       done
);

    wire load;
    wire dp_busy;
    wire dp_done;

    arduino_cu ctrl (
        .clk(clk), .rst_n(rst_n),
        .start_tx(start_tx),
        .dp_done(dp_done),
        .load(load), .busy(busy), .done(done)
    );

    arduino_dp #(.CLK_DIV(CLK_DIV)) dp (
        .clk(clk), .rst_n(rst_n),
        .load(load), .data_in(data_in), .miso(miso),
        .mosi(mosi), .sclk(sclk), .ss_n(ss_n),
        .data_out(data_out),
        .busy(dp_busy), .done(dp_done)
    );

endmodule

