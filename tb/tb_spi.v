`timescale 1ns/1ps
// Testbench tu kiem tra: Arduino (Master) <-> SPI Slave
module tb_spi;

    reg        clk;
    reg        rst_n;
    reg        start_tx;
    reg  [7:0] master_tx_byte;
    reg  [7:0] slave_tx_byte;
    wire [7:0] master_rx_byte;
    wire [7:0] slave_rx_byte;
    wire       master_busy, master_done, slave_busy, slave_done, slave_err;

    integer    pass_count, fail_count;
    integer    i;
    reg  [7:0] m_data, s_data;

    spi_top #(.CLK_DIV(6)) dut (
        .clk(clk), .rst_n(rst_n), .start_tx(start_tx),
        .master_tx_byte(master_tx_byte), .slave_tx_byte(slave_tx_byte),
        .master_rx_byte(master_rx_byte), .slave_rx_byte(slave_rx_byte),
        .master_busy(master_busy), .master_done(master_done),
        .slave_busy(slave_busy), .slave_done(slave_done),
        .slave_err(slave_err)
    );

    // Clock 100 MHz
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Xung start 1 chu ky, doi tai canh xuong clk de tranh race
    task pulse_start;
        begin
            @(negedge clk);
            start_tx = 1'b1;
            @(negedge clk);
            start_tx = 1'b0;
        end
    endtask

    // Cho master_done hoac het thoi gian. timed_out = 1 neu timeout.
    task wait_done;
        input  integer timeout_cycles;
        output         timed_out;
        integer cnt;
        begin
            cnt = 0;
            while (master_done !== 1'b1 && cnt < timeout_cycles) begin
                @(posedge clk);
                cnt = cnt + 1;
            end
            timed_out = (master_done !== 1'b1);
            repeat (2) @(posedge clk);
            #1;
        end
    endtask

    // Truyen 1 byte, so sanh voi gia tri mong doi
    //   exp_m_rx: byte Arduino (Master) phai nhan
    //   exp_s_rx: byte Slave phai nhan
    task check_expect;
        input [8*32-1:0] tag;
        input [7:0]      m_tx;
        input [7:0]      s_tx;
        input [7:0]      exp_m_rx;
        input [7:0]      exp_s_rx;
        reg              timed_out;
        begin
            @(negedge clk);
            master_tx_byte = m_tx;
            slave_tx_byte  = s_tx;
            pulse_start;
            wait_done(400, timed_out);
            if (timed_out) begin
                $display("%0s: FAIL - TIMEOUT (master_busy=%b slave_busy=%b)",
                         tag, master_busy, slave_busy);
                fail_count = fail_count + 1;
            end else if (master_rx_byte === exp_m_rx && slave_rx_byte === exp_s_rx) begin
                $display("%0s: PASS M_tx=%02h S_tx=%02h -> M_rx=%02h S_rx=%02h",
                         tag, m_tx, s_tx, master_rx_byte, slave_rx_byte);
                pass_count = pass_count + 1;
            end else begin
                $display("%0s: FAIL M_rx=%02h (exp %02h) S_rx=%02h (exp %02h)",
                         tag, master_rx_byte, exp_m_rx, slave_rx_byte, exp_s_rx);
                fail_count = fail_count + 1;
            end
            repeat (8) @(negedge clk);
        end
    endtask

    // Truyen binh thuong: Arduino phai nhan s_tx, Slave phai nhan m_tx
    task check_transfer;
        input [8*32-1:0] tag;
        input [7:0]      m_tx;
        input [7:0]      s_tx;
        begin
            check_expect(tag, m_tx, s_tx, s_tx, m_tx);
        end
    endtask

    // Kiem tra bus SPI dang nghi
    task check_idle;
        input [8*32-1:0] tag;
        begin
            if (master_busy === 1'b0 && slave_busy === 1'b0 &&
                dut.ss_n === 1'b1 && dut.sclk === 1'b0 &&
                dut.miso === 1'b0 && slave_err === 1'b0) begin
                $display("%0s: PASS bus o trang thai IDLE", tag);
                pass_count = pass_count + 1;
            end else begin
                $display("%0s: FAIL master_busy=%b slave_busy=%b ss_n=%b sclk=%b miso=%b err=%b",
                         tag, master_busy, slave_busy, dut.ss_n, dut.sclk, dut.miso, slave_err);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        pass_count     = 0;
        fail_count     = 0;
        rst_n          = 1'b0;
        start_tx       = 1'b0;
        master_tx_byte = 8'h00;
        slave_tx_byte  = 8'h00;
        repeat (5) @(negedge clk);
        rst_n = 1'b1;
        repeat (5) @(negedge clk);

        $display("========== SPI SLAVE <-> ARDUINO TEST ==========");
        check_idle("T0_IDLE_AFTER_RESET");

        // T1: Arduino gui, Slave tra 0 -> kiem tra chieu MOSI
        check_transfer("T1_M_TO_S", 8'hC5, 8'h00);

        // T2: Slave gui, Arduino gui 0 -> kiem tra chieu MISO
        check_transfer("T2_S_TO_M", 8'h00, 8'h4B);

        // T3: hai ben gui cung luc, bit doi xung
        check_transfer("T3_FULL_DUPLEX", 8'hF0, 8'h0F);

        // T4: MSB va LSB khac nhau de kiem tra thu tu bit
        check_transfer("T4_MSB_LSB", 8'h81, 8'h7E);

        // T5: walking-zero tren Arduino, walking-one tren Slave
        for (i = 0; i < 8; i = i + 1) begin
            m_data = ~(8'h01 << i);
            s_data =  (8'h01 << i);
            check_transfer("T5_WALKING", m_data, s_data);
        end

        // T6: 4 khung lien tiep, Slave tra ve byte dao
        for (i = 0; i < 4; i = i + 1) begin
            m_data = 8'h3A + (i * 8'h25);
            check_transfer("T6_BURST", m_data, ~m_data);
        end

        // T7: reset giua luc dang truyen
        $display("--- T7: reset giua luc truyen ---");
        @(negedge clk);
        master_tx_byte = 8'hA7;
        slave_tx_byte  = 8'h58;
        pulse_start;
        repeat (40) @(negedge clk);       // dang o giua khung
        rst_n = 1'b0;
        repeat (4) @(negedge clk);
        rst_n = 1'b1;
        repeat (5) @(negedge clk);
        check_idle("T7_IDLE_AFTER_MID_RESET");

        // T8: truyen lai sau reset
        check_transfer("T8_AFTER_RESET", 8'h69, 8'h96);

        // T9: TRUONG HOP FAIL CO CHU Y
        // Thiet ke truyen dung (M_rx=C3, S_rx=3C) nhung gia tri mong doi
        // dat SAI (FF, 00) de chung minh testbench phat hien sai khac.
        check_expect("T9_FAIL_DEMO", 8'h3C, 8'hC3, 8'hFF, 8'h00);

        $display("========== KET QUA: PASS=%0d FAIL=%0d ==========", pass_count, fail_count);
        if (fail_count == 0) $display("TAT CA TEST DEU PASS");
        else                 $display("CO TEST FAIL - xem log o tren");
        #50;
        $finish;
    end

    // Chong treo mo phong
    initial begin
        #500000;
        $display("GLOBAL TIMEOUT");
        $finish;
    end

endmodule

